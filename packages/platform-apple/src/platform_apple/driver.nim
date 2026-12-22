## Apple's driver: builds an app's Swift package (as router_platform_apple's swiftPackage makes it) for a Mac and for
## the iOS simulator, bundles each as an app with its own id, so a copy of the app someone is running is left as it
## is, and starts it with its fact server on a port (see platform/protocol): on the Mac, as a process of the tool's;
## on an iPhone, in the simulator, the iPhone it has booted, which stays booted, or its first, booted now. It needs
## Xcode. On a Mac whose screen is locked, a Mac app's screenshots are blank.
##
## Its options (an app's platform_apple gives its own: see apple):
##   name          the package's product, its executable; required
##   bundle        the apps' bundle id; required
##   package       the Swift package's folder: build/apple
##   work          where the apps are bundled, and the Mac app's log is: <the system's temporary folder>/<bundle>
##   derivedData   Xcode's, kept between builds, so they are incremental: build/derived-data
import std/[json, os, osproc, strtabs, strutils, tables]
import platform, platform/protocol

type AppleOptions = object
  package, work, derivedData, bundle, name: string

proc run(command: string, folder = "", env: StringTableRef = nil) =
  let (output, code) = execCmdEx(command, workingDir = folder, env = env)
  if code != 0: raise newException(OSError, command & " failed:\n" & output)

proc environment(extra: openArray[(string, string)]): StringTableRef =
  result = newStringTable()
  for k, v in envPairs(): result[k] = v
  for (k, v) in extra: result[k] = v

proc plist(entries: string): string =
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<plist version=\"1.0\"><dict>\n" & entries & "</dict></plist>\n"

proc booted(): string =
  ## The simulator's booted iPhone, or its first, booted now: its id.
  proc first(list: string): string =
    for _, devices in parseJson(execProcess("xcrun simctl list devices " & list & " -j"))["devices"]:
      for d in devices:
        if d["name"].getStr.startsWith("iPhone"): return d["udid"].getStr
  result = first("booted")
  if result == "":
    result = first("available")
    run "xcrun simctl boot " & result
  run "xcrun simctl bootstatus " & result & " -b"

proc appleDriver*(options: Table[string, string]): Driver =
  for required in ["name", "bundle"]:
    if options.getOrDefault(required) == "": quit "Apple's driver needs --" & required & ":<value>"
  let o = AppleOptions(package: absolutePath(options.getOrDefault("package", "build/apple")),
                       work: absolutePath(options.getOrDefault("work", getTempDir() / options["bundle"])),
                       derivedData: absolutePath(options.getOrDefault("derivedData", "build/derived-data")),
                       bundle: options["bundle"], name: options["name"])
  createDir(o.work)
  var app: Process
  var phone: string
  let macApp = o.work / "mac" / o.name & ".app"
  let phoneApp = o.work / "ios" / o.name & ".app"
  result.build = proc (d: Device) =
    if not d.compact:
      run "swift build", o.package
      createDir(macApp / "Contents" / "MacOS")
      copyFileWithPermissions(o.package / ".build" / "debug" / o.name, macApp / "Contents" / "MacOS" / o.name)
      writeFile(macApp / "Contents" / "Info.plist", plist(
        "<key>CFBundleExecutable</key><string>" & o.name & "</string>\n" &
        "<key>CFBundleIdentifier</key><string>" & o.bundle & "</string>\n" &
        "<key>CFBundlePackageType</key><string>APPL</string>\n"))
    else:
      run "xcodebuild -scheme " & o.name & " -destination 'generic/platform=iOS Simulator' -derivedDataPath " &
          quoteShell(o.derivedData) & " ARCHS=arm64 ONLY_ACTIVE_ARCH=NO -quiet build", o.package
      # an iOS app is its executable and an Info.plist in a folder, which the simulator takes signed ad hoc
      createDir(phoneApp)
      copyFileWithPermissions(o.derivedData / "Build" / "Products" / "Debug-iphonesimulator" / o.name, phoneApp / o.name)
      writeFile(phoneApp / "Info.plist", plist(
        "<key>CFBundleExecutable</key><string>" & o.name & "</string>\n" &
        "<key>CFBundleIdentifier</key><string>" & o.bundle & "</string>\n" &
        "<key>CFBundleName</key><string>" & o.name & "</string>\n" &
        "<key>CFBundlePackageType</key><string>APPL</string>\n" &
        "<key>CFBundleVersion</key><string>1</string>\n" &
        "<key>CFBundleShortVersionString</key><string>1.0</string>\n" &
        "<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>\n" &
        "<key>MinimumOSVersion</key><string>17.0</string>\n" &
        "<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>\n" &
        "<key>UILaunchScreen</key><dict/>\n"))
      run "codesign --force -s - " & quoteShell(phoneApp)
  result.launch = proc (d: Device, port: int, facts: seq[Fact]) =
    if not d.compact:
      # this copy alone, by its process, its output in mac.log
      # its saved windows ignored, so it opens as a screenshot wants it, whatever state it was last left in
      app = startProcess("/bin/sh", args = ["-c", "exec \"$0\" -ApplePersistenceIgnoreState YES > \"$1\" 2>&1",
                         macApp / "Contents" / "MacOS" / o.name, o.work / "mac.log"],
                         env = environment([("STACK_FACTS_PORT", $port), ("STACK_FACTS", json(facts)),
                                           ("STACK_WINDOW_SIZE", $d.size.width & "x" & $d.size.height)]))
    else:
      phone = booted()
      run "xcrun simctl install " & phone & " " & quoteShell(phoneApp)
      run "xcrun simctl launch --terminate-running-process " & phone & " " & o.bundle,
          env = environment([("SIMCTL_CHILD_STACK_FACTS_PORT", $port), ("SIMCTL_CHILD_STACK_FACTS", json(facts))])
  result.stop = proc (d: Device) =
    if not d.compact:
      if app != nil:
        app.terminate()
        discard app.waitForExit()
        app.close()
        app = nil
        let log = if fileExists(o.work / "mac.log"): readFile(o.work / "mac.log").strip.splitLines else: @[]
        if log.len > 0: echo "the Mac app said:\n", log[max(0, log.len - 20) .. ^1].join("\n")
    elif phone != "":
      discard execCmdEx("xcrun simctl terminate " & phone & " " & o.bundle)
