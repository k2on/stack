//! hotswift: watch a folder of Swift files, compile them into a dylib on every
//! save, and push the dylib to a connected dev build of your app.
//!
//! Wire protocol (laptop -> app), one frame per build:
//!   [kind: u8][len: u32 big-endian][payload]
//!   kind 0 = dylib bytes, kind 1 = compiler error text (UTF-8)

use std::io::Write;
use std::net::{TcpListener, TcpStream};
use std::path::{Path, PathBuf};
use std::process::{Child, Command};
use std::sync::{Arc, Mutex};
use std::sync::mpsc;
use std::time::{Duration, Instant};

use notify::{EventKind, RecursiveMode, Watcher};
use std::{env, fs, thread};

const USAGE: &str = "\
usage: hotswift [options]

Watches DIR for .swift files. They must define a `struct HotRoot: View`
(or the name given with --root). Every save rebuilds and reloads the app.

options:
  --dir DIR          folder of Swift files to watch          (default: hot)
  --target TARGET    device | sim | mac | linux               (default: sim)
  --min-os VERSION   deployment target, <= your app's         (default: 17.0 for iOS, 14.0 for mac)
  --port PORT        TCP port the app connects to             (default: 8899)
  --root NAME        root view type                           (default: HotRoot)
  --sign IDENTITY    macOS: codesigning identity for --target device
                     (default: first \"Apple Development\")
  --sdk PATH         Linux: iPhoneOS.sdk for --target device  (default: $HOTSWIFT_IOS_SDK)
  --p12 FILE         Linux: your Apple Development certificate as .p12, to sign
                     builds for a phone (password in $HOTSWIFT_P12_PASSWORD)
  --once             build once, print the dylib's path and exit

On Linux, --target device compiles with swiftc from PATH (or $HOTSWIFT_SWIFTC),
links with LLVM's ld64.lld 18+ (or $HOTSWIFT_LD) and signs with rcodesign.
";

#[derive(Clone, Copy, PartialEq, Debug)]
enum Target {
    Device,
    Sim,
    Mac,
    /// Only for testing the pipeline on Linux; builds a .so with no SwiftUI.
    Linux,
}

#[derive(Debug)]
struct Config {
    dir: PathBuf,
    target: Target,
    min_os: String,
    port: u16,
    root: String,
    sign: Option<String>,
    sdk: Option<PathBuf>,
    p12: Option<PathBuf>,
    once: bool,
}

const ON_MAC: bool = cfg!(target_os = "macos");

fn parse_args(args: &[String]) -> Result<Config, String> {
    let mut cfg = Config {
        dir: PathBuf::from("hot"),
        target: Target::Sim,
        min_os: String::new(),
        port: 8899,
        root: "HotRoot".into(),
        sign: None,
        sdk: env::var_os("HOTSWIFT_IOS_SDK").map(PathBuf::from),
        p12: None,
        once: false,
    };
    let mut it = args.iter();
    while let Some(a) = it.next() {
        let mut val = || it.next().cloned().ok_or_else(|| format!("{a} needs a value"));
        match a.as_str() {
            "--dir" => cfg.dir = PathBuf::from(val()?),
            "--target" => {
                cfg.target = match val()?.as_str() {
                    "device" => Target::Device,
                    "sim" => Target::Sim,
                    "mac" => Target::Mac,
                    "linux" => Target::Linux,
                    t => return Err(format!("unknown target `{t}`")),
                }
            }
            "--min-os" => cfg.min_os = val()?,
            "--port" => cfg.port = val()?.parse().map_err(|_| "invalid --port".to_string())?,
            "--root" => cfg.root = val()?,
            "--sign" => cfg.sign = Some(val()?),
            "--sdk" => cfg.sdk = Some(PathBuf::from(val()?)),
            "--p12" => cfg.p12 = Some(PathBuf::from(val()?)),
            "--once" => cfg.once = true,
            "-h" | "--help" => return Err(String::new()),
            other => return Err(format!("unknown option `{other}`")),
        }
    }
    if cfg.min_os.is_empty() {
        cfg.min_os = if cfg.target == Target::Mac { "14.0" } else { "17.0" }.into();
    }
    Ok(cfg)
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let mut cfg = match parse_args(&args) {
        Ok(c) => c,
        Err(e) => {
            if !e.is_empty() {
                eprintln!("error: {e}\n");
            }
            eprint!("{USAGE}");
            std::process::exit(2);
        }
    };
    if !cfg.dir.is_dir() {
        eprintln!("error: watch folder `{}` does not exist", cfg.dir.display());
        std::process::exit(1);
    }
    if !ON_MAC && matches!(cfg.target, Target::Sim | Target::Mac) {
        eprintln!("error: --target sim and --target mac need a Mac; on Linux use --target device");
        std::process::exit(1);
    }
    if !ON_MAC && cfg.target == Target::Device {
        match &cfg.sdk {
            Some(sdk) if sdk.join("SDKSettings.json").is_file() => {}
            Some(sdk) => {
                eprintln!("error: {} is not an iPhoneOS.sdk (no SDKSettings.json)", sdk.display());
                std::process::exit(1);
            }
            None => {
                eprintln!("error: --target device on Linux needs Apple's iOS SDK: pass --sdk or set HOTSWIFT_IOS_SDK");
                std::process::exit(1);
            }
        }
        if cfg.p12.is_none() && !cfg.once {
            eprintln!("warning: no --p12, so builds are not signed and a phone will refuse to load them");
        }
    }
    if ON_MAC && cfg.target == Target::Device && cfg.sign.is_none() {
        match find_signing_identity() {
            Some(id) => cfg.sign = Some(id),
            None => {
                eprintln!("error: no \"Apple Development\" signing identity found; pass --sign");
                std::process::exit(1);
            }
        }
    }

    let build_dir = PathBuf::from(".hotswift");
    fs::create_dir_all(&build_dir).expect("create .hotswift");

    if cfg.once {
        let t = Instant::now();
        match compile(&cfg, &build_dir, 1) {
            Ok(dylib) => {
                eprintln!("built in {:.2}s", t.elapsed().as_secs_f64());
                println!("{}", dylib.display());
                return;
            }
            Err(err) => {
                eprintln!("{err}");
                std::process::exit(1);
            }
        }
    }
    let hub = Hub::default();
    let listener = TcpListener::bind(("0.0.0.0", cfg.port)).unwrap_or_else(|e| {
        eprintln!("error: cannot listen on port {}: {e}", cfg.port);
        std::process::exit(1);
    });
    {
        let hub = hub.clone();
        thread::spawn(move || accept_loop(listener, hub));
    }
    let _bonjour = advertise(cfg.port);

    // File-system events (FSEvents on macOS, inotify on Linux) instead of polling.
    let (tx, rx) = mpsc::channel();
    let mut watcher = notify::recommended_watcher(move |res: notify::Result<notify::Event>| {
        if let Ok(ev) = res {
            let touches_swift = ev.paths.iter().any(|p| p.extension().is_some_and(|x| x == "swift"));
            let changes = !matches!(ev.kind, EventKind::Access(_));
            if touches_swift && changes {
                let _ = tx.send(());
            }
        }
    })
    .unwrap_or_else(|e| {
        eprintln!("error: cannot watch files: {e}");
        std::process::exit(1);
    });
    watcher.watch(&cfg.dir, RecursiveMode::Recursive).unwrap_or_else(|e| {
        eprintln!("error: cannot watch {}: {e}", cfg.dir.display());
        std::process::exit(1);
    });

    println!("hotswift: watching {} for {:?}, port {}", cfg.dir.display(), cfg.target, cfg.port);
    let mut build = 0u32;
    loop {
        build += 1;
        let t = Instant::now();
        let frame = match compile(&cfg, &build_dir, build) {
            Ok(dylib) => {
                let bytes = fs::read(&dylib).expect("read dylib");
                println!("build {build}: ok in {:.2}s, {} KB", t.elapsed().as_secs_f64(), bytes.len() / 1024);
                frame(0, &bytes)
            }
            Err(err) => {
                println!("build {build}: failed\n{err}");
                frame(1, err.as_bytes())
            }
        };
        let sent = hub.publish(frame);
        if sent > 0 {
            println!("  sent to {sent} app(s)");
        }

        // Block until the next change. Saves made during the build are already
        // queued, so they trigger the next build right away.
        if rx.recv().is_err() {
            return;
        }
        // One save is often several events (write, rename, metadata); take them
        // all, waiting only until the burst goes quiet for a few milliseconds.
        while rx.recv_timeout(Duration::from_millis(10)).is_ok() {}
    }
}

fn swift_files(dir: &Path) -> Vec<PathBuf> {
    let mut out = Vec::new();
    let Ok(rd) = fs::read_dir(dir) else { return out };
    for e in rd.flatten() {
        let p = e.path();
        if p.is_dir() {
            out.extend(swift_files(&p));
        } else if p.extension().is_some_and(|x| x == "swift") {
            out.push(p);
        }
    }
    out.sort();
    out
}

fn entry_source(cfg: &Config) -> String {
    let root = &cfg.root;
    if cfg.target == Target::Linux {
        // Test-only: no SwiftUI on Linux, so HotRoot().body is a String.
        format!(
            "@_cdecl(\"hotswift_root\")\npublic func hotswift_root() -> UnsafeMutableRawPointer {{\n    \
             Unmanaged.passRetained({root}().body as AnyObject).toOpaque()\n}}\n"
        )
    } else {
        format!(
            "import SwiftUI\n\n@_cdecl(\"hotswift_root\")\npublic func hotswift_root() -> UnsafeMutableRawPointer {{\n    \
             Unmanaged.passRetained(AnyView({root}()) as AnyObject).toOpaque()\n}}\n"
        )
    }
}

/// Compiles the watched files into `.hotswift/HotN.dylib` and returns its path.
/// Every build gets a new module and file name so the app can load it next to
/// the previous ones.
fn compile(cfg: &Config, build_dir: &Path, n: u32) -> Result<PathBuf, String> {
    let sources = swift_files(&cfg.dir);
    if sources.is_empty() {
        return Err(format!("no .swift files in {}", cfg.dir.display()));
    }
    let entry = build_dir.join("HotEntry.swift");
    fs::write(&entry, entry_source(cfg)).map_err(|e| e.to_string())?;

    // Remove old builds; the app already has its own copies.
    if let Ok(rd) = fs::read_dir(build_dir) {
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            if name.starts_with("Hot") && (name.ends_with(".dylib") || name.ends_with(".so")) {
                let _ = fs::remove_file(e.path());
            }
        }
    }

    let module = format!("Hot{n}");
    let ext = if cfg.target == Target::Linux { "so" } else { "dylib" };
    let out = build_dir.join(format!("{module}.{ext}"));
    let arch = if env::consts::ARCH == "x86_64" { "x86_64" } else { "arm64" };
    let v = &cfg.min_os;

    let mut cmd;
    match cfg.target {
        Target::Linux => {
            cmd = Command::new("swiftc");
        }
        Target::Device if !ON_MAC => {
            // Cross-compile from Linux: swift.org's compiler, Apple's SDK, LLVM's Mach-O linker.
            let swiftc = env::var("HOTSWIFT_SWIFTC").unwrap_or_else(|_| "swiftc".into());
            let resource_dir = darwin_resource_dir(&swiftc, build_dir)?;
            cmd = Command::new(swiftc);
            cmd.arg("-resource-dir").arg(resource_dir);
            // Swift 6.1's bundled lld refuses iOS; use LLVM's own (e.g. Ubuntu's lld-18).
            let ld = find_ios_linker()?;
            cmd.args(["-use-ld=lld", "-Xclang-linker", &format!("--ld-path={}", ld.display())]);
            cmd.args(["-target", &format!("arm64-apple-ios{v}"), "-sdk"]);
            cmd.arg(cfg.sdk.as_ref().expect("checked in main"));
            // SwiftUI and the other system modules are compiled from the SDK's interfaces
            // on the first build (slow), then reused from this cache.
            cmd.arg("-module-cache-path").arg(build_dir.join("ModuleCache"));
            cmd.args(["-Xlinker", "-install_name", "-Xlinker", &format!("@rpath/{module}.dylib")]);
        }
        t => {
            let (sdk, triple) = match t {
                Target::Device => ("iphoneos", format!("arm64-apple-ios{v}")),
                Target::Sim => ("iphonesimulator", format!("{arch}-apple-ios{v}-simulator")),
                _ => ("macosx", format!("{arch}-apple-macos{v}")),
            };
            cmd = Command::new("xcrun");
            cmd.args(["--sdk", sdk, "swiftc", "-target", &triple]);
            cmd.args(["-Xlinker", "-install_name", "-Xlinker", &format!("@rpath/{module}.dylib")]);
        }
    }
    cmd.args(["-emit-library", "-parse-as-library", "-Onone", "-gnone", "-module-name", &module, "-o"]);
    cmd.arg(&out);
    cmd.args(&sources);
    cmd.arg(&entry);
    let output = cmd.output().map_err(|e| format!("failed to run the Swift compiler: {e}"))?;
    if !output.status.success() {
        let mut msg = String::from_utf8_lossy(&output.stderr).into_owned();
        msg.push_str(&String::from_utf8_lossy(&output.stdout));
        return Err(msg.trim().to_string());
    }

    if let Some(p12) = &cfg.p12 {
        let mut sign = Command::new("rcodesign");
        sign.arg("sign").arg("--p12-file").arg(p12);
        if let Ok(pw) = env::var("HOTSWIFT_P12_PASSWORD") {
            sign.arg("--p12-password").arg(pw);
        }
        let s = sign.arg(&out).output().map_err(|e| format!("failed to run rcodesign (is it installed?): {e}"))?;
        if !s.status.success() {
            return Err(format!("rcodesign failed:\n{}", String::from_utf8_lossy(&s.stderr)));
        }
    }
    if let Some(id) = &cfg.sign {
        let s = Command::new("codesign")
            .args(["--force", "--sign", id, "--timestamp=none"])
            .arg(&out)
            .output()
            .map_err(|e| format!("failed to run codesign: {e}"))?;
        if !s.status.success() {
            return Err(format!("codesign failed:\n{}", String::from_utf8_lossy(&s.stderr)));
        }
    }
    Ok(out)
}

/// The Linux toolchain's resource folder also holds Linux builds of Dispatch, CoreFoundation
/// and others, which clash with the real ones in the iOS SDK. For iOS, use a folder with only
/// the compiler's own parts, linked from the toolchain.
fn darwin_resource_dir(swiftc: &str, build_dir: &Path) -> Result<PathBuf, String> {
    let exe = if swiftc.contains('/') {
        PathBuf::from(swiftc)
    } else {
        env::var_os("PATH")
            .and_then(|paths| env::split_paths(&paths).map(|d| d.join(swiftc)).find(|p| p.is_file()))
            .ok_or_else(|| format!("`{swiftc}` not found on PATH; install Swift from swift.org"))?
    };
    let exe = fs::canonicalize(&exe).map_err(|e| format!("{}: {e}", exe.display()))?;
    let toolchain_lib = exe
        .parent()
        .and_then(Path::parent)
        .map(|usr| usr.join("lib/swift"))
        .filter(|p| p.join("shims").is_dir())
        .ok_or_else(|| format!("can't find lib/swift next to {}", exe.display()))?;

    let dir = build_dir.join("ios-resource-dir");
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    // Empty: the iOS runtime comes from the SDK, but the driver adds this to the library path.
    fs::create_dir_all(dir.join("iphoneos")).map_err(|e| e.to_string())?;
    for part in ["shims", "clang", "apinotes", "host", "swiftToCxx"] {
        let src = toolchain_lib.join(part);
        if src.exists() {
            symlink(&src, &dir.join(part)).map_err(|e| format!("link {}: {e}", src.display()))?;
        }
    }
    fs::canonicalize(&dir).map_err(|e| e.to_string())
}

/// LLVM's Mach-O linker for iOS: $HOTSWIFT_LD, else the newest `ld64.lld-NN` (NN >= 18) on
/// PATH or in /usr/lib/llvm-NN/bin.
fn find_ios_linker() -> Result<PathBuf, String> {
    if let Some(ld) = env::var_os("HOTSWIFT_LD") {
        return Ok(PathBuf::from(ld));
    }
    let path_dirs: Vec<PathBuf> = env::var_os("PATH").map(|p| env::split_paths(&p).collect()).unwrap_or_default();
    for version in (18..=30).rev() {
        let name = format!("ld64.lld-{version}");
        let candidates = path_dirs
            .iter()
            .map(|d| d.join(&name))
            .chain([PathBuf::from(format!("/usr/lib/llvm-{version}/bin/ld64.lld"))]);
        for c in candidates {
            if c.is_file() {
                return Ok(c);
            }
        }
    }
    Err("no LLVM linker for iOS found: install lld 18 or newer (e.g. `apt install lld-18`) or set HOTSWIFT_LD".into())
}

#[cfg(unix)]
fn symlink(src: &Path, dst: &Path) -> std::io::Result<()> {
    std::os::unix::fs::symlink(src, dst)
}

#[cfg(not(unix))]
fn symlink(_: &Path, _: &Path) -> std::io::Result<()> {
    Err(std::io::Error::other("building for iOS from this OS is not supported"))
}

fn find_signing_identity() -> Option<String> {
    let out = Command::new("security").args(["find-identity", "-v", "-p", "codesigning"]).output().ok()?;
    let text = String::from_utf8_lossy(&out.stdout);
    // Lines look like:  1) ABCDEF0123... "Apple Development: Name (TEAMID)"
    text.lines()
        .filter(|l| l.contains("\"Apple Development"))
        .find_map(|l| l.split_whitespace().nth(1).map(str::to_string))
}

/// Advertises the server over Bonjour so the app finds the laptop without an IP.
/// Uses macOS's built-in `dns-sd`, or Avahi's `avahi-publish-service` on Linux.
/// Without either, the app needs the laptop's IP.
fn advertise(port: u16) -> Option<ChildGuard> {
    let port = port.to_string();
    let mut cmd = if ON_MAC {
        let mut c = Command::new("dns-sd");
        c.args(["-R", "hotswift", "_hotswift._tcp", "local", &port]);
        c
    } else {
        let mut c = Command::new("avahi-publish-service");
        c.args(["hotswift", "_hotswift._tcp", &port]);
        c
    };
    let child = cmd.stdout(std::process::Stdio::null()).stderr(std::process::Stdio::null()).spawn();
    if child.is_err() && !ON_MAC {
        println!("note: avahi-publish-service not found, so the app can't find this laptop by itself;");
        println!("      install avahi-utils or pass the laptop's IP to HotReloadView(host:)");
    }
    child.ok().map(ChildGuard)
}

struct ChildGuard(Child);
impl Drop for ChildGuard {
    fn drop(&mut self) {
        let _ = self.0.kill();
    }
}

fn frame(kind: u8, payload: &[u8]) -> Vec<u8> {
    let mut f = Vec::with_capacity(5 + payload.len());
    f.push(kind);
    f.extend_from_slice(&(payload.len() as u32).to_be_bytes());
    f.extend_from_slice(payload);
    f
}

/// Connected apps plus the latest frame, which new connections get right away.
#[derive(Clone, Default)]
struct Hub(Arc<Mutex<(Vec<TcpStream>, Option<Vec<u8>>)>>);

impl Hub {
    fn publish(&self, frame: Vec<u8>) -> usize {
        let mut g = self.0.lock().unwrap();
        g.0.retain_mut(|s| s.write_all(&frame).is_ok());
        g.1 = Some(frame);
        g.0.len()
    }

    fn add(&self, mut s: TcpStream) {
        let mut g = self.0.lock().unwrap();
        if let Some(f) = &g.1 {
            if s.write_all(f).is_err() {
                return;
            }
        }
        g.0.push(s);
    }
}

fn accept_loop(listener: TcpListener, hub: Hub) {
    for s in listener.incoming().flatten() {
        let _ = s.set_nodelay(true);
        println!("app connected from {}", s.peer_addr().map(|a| a.to_string()).unwrap_or_default());
        hub.add(s);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn frame_layout() {
        assert_eq!(frame(1, b"hi"), vec![1, 0, 0, 0, 2, b'h', b'i']);
    }

    #[test]
    fn args() {
        let a: Vec<String> = ["--target", "device", "--port", "9000"].iter().map(|s| s.to_string()).collect();
        let c = parse_args(&a).unwrap();
        assert_eq!(c.target, Target::Device);
        assert_eq!(c.port, 9000);
        assert_eq!(c.min_os, "17.0");
        assert!(parse_args(&["--bogus".to_string()]).is_err());
    }
}
