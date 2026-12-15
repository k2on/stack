# hotswift

Hot reload Swift/SwiftUI in a dev build of your app. Edit a file on your laptop,
save, and the app on your phone, Simulator or Mac swaps in the new code in about a second.

```
your editor ──save──▶ hotswift (laptop) ──swiftc──▶ HotN.dylib ──TCP──▶ app (dev build)
                                                                     dlopen → swap root view
```

## Setup

This folder has three parts:

- `cli/`: the `hotswift` command for your laptop (Rust).
- `client/`: the `HotReload` Swift package your app uses.
- `app/`: a ready-made dev-build app (`HotApp`) that GitHub Actions builds on macOS.
  See [Getting the app on your phone](#getting-the-app-on-your-phone).

To use it in your own app instead, follow steps 1–5.

### 1. Laptop: build the CLI

```bash
cargo install --path hotswift/cli
```

Or download `hotswift-macos-arm64` from the latest "iOS app" workflow run.

### 2. App: add the client package

In Xcode: File → Add Package Dependencies → Add Local… → choose `client/`.
Add the `HotReload` library to your app target.

### 3. App: wrap your root view

```swift
import SwiftUI
import HotReload

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            HotReloadView { HotRoot() }
        }
    }
}
```

Put the files you want to hot reload in a folder (e.g. `hot/`) that is **also** in
your app target. Release builds use those files directly, and `HotReloadView`
compiles down to just `HotRoot()`: no networking, no code loading.
The folder must define `struct HotRoot: View` (or pass `--root`). See `app/hot/HotRoot.swift`.

### 4. Physical device only: Info.plist

Add these to your app's Info.plist (only needed for Debug, but harmless in Release):

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>Connects to hotswift on your Mac for hot reload during development.</string>
<key>NSBonjourServices</key>
<array><string>_hotswift._tcp</string></array>
```

### 5. Run

```bash
hotswift --dir hot --target sim       # iOS Simulator
```

```bash
hotswift --dir hot --target device    # iPhone on the same Wi-Fi as the Mac
```

```bash
hotswift --dir hot --target mac       # macOS app
```

Run the app from Xcode. It finds the laptop over Bonjour and loads the latest build.
After that, every save reloads. Compile errors show as a red overlay in the app.
If Bonjour can't find the laptop, pass its IP: `HotReloadView(host: "192.168.1.20") { HotRoot() }`.

`--min-os` must be ≤ your app's deployment target (default 17.0 for iOS, 14.0 for macOS).

## Getting the app on your phone

The "iOS app" workflow (`.github/workflows/ios.yml`) builds `HotApp` on a macOS runner
on every push that touches `hotswift/`, or by hand from the Actions tab. Download the
`.ipa` from the run's artifacts. TestFlight is not needed.

**With a paid Apple Developer account (recommended; hot reload works on the device):**

1. In the developer portal, register your iPhone's UDID, create an App ID
   (e.g. `dev.hotswift.app`) and a **Development** provisioning profile for it that
   includes your iPhone.
2. Export your "Apple Development" certificate from Keychain Access as a `.p12`.
3. Add these repository secrets (Settings → Secrets and variables → Actions):
   - `IOS_CERTIFICATE_P12`: `base64 -i cert.p12`
   - `IOS_CERTIFICATE_PASSWORD`: the `.p12` password
   - `IOS_PROFILE`: `base64 -i profile.mobileprovision`
4. Run the workflow and download `HotApp-signed`. Install it over USB with any of:
   Xcode (Window → Devices and Simulators → drag the `.ipa` in), Apple Configurator,
   `xcrun devicectl device install app --device <id> HotApp.ipa`, or on Linux
   `ideviceinstaller -i HotApp.ipa` (libimobiledevice).

The bundle ID is taken from the profile. Builds expire with the profile (about a year).

**With a free Apple ID:** with no secrets the workflow builds `HotApp-unsigned`.
Sideloadly, AltStore or SideStore can sign it with your Apple ID and install it;
it expires after 7 days. Hot reload on the device won't work this way, because
`hotswift` can't sign builds with the certificate those tools create. The Simulator
works without any account.

## Limits (by design, to keep it simple)

- **Only the watched folder is reloaded.** Code in it can use SwiftUI, Foundation
  and other system frameworks, but not types from the rest of your app. Move what
  you're iterating on into the folder.
- **`@State` resets on each reload.** Keep state you care about in the app.
- **Old builds stay loaded** until the app restarts; that's normal for dev builds.
- **Never ship it.** Loading code at runtime is not allowed on the App Store; the
  `#if DEBUG` guard keeps it out of release builds.
- **Mac target:** the app needs library validation disabled for Debug
  (Signing & Capabilities → Hardened Runtime → Disable Library Validation),
  since builds are ad-hoc signed.
- **Physical device:** builds are signed with your first "Apple Development"
  identity (`--sign` to choose). It must be the team the app is signed with.
- **The laptop needs Xcode.** Compiling for iOS needs Apple's SDK, so the laptop
  running `hotswift` must be a Mac (CI only builds the app, not the reloads).

## Speed

`hotswift` listens for file-system events (FSEvents on macOS, inotify on Linux),
so a save starts a build immediately. Several events from one save produce one build.

Measured on Linux with the `--target linux` test mode (no SwiftUI): 0.40–0.45 s
from save to new code running, almost all of it `swiftc` (~0.38 s). Expect roughly
0.5–1.2 s for a SwiftUI file on an Apple Silicon Mac, a bit more on a device.
The first build after starting `hotswift` is slower while the module cache warms up.
