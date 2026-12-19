## Android's platform: views as Jetpack Compose, in Material 3, drawn by router_platform_android's rules (ui's
## primitives and the router's), on a phone and a tablet. As part of an app (see app): android(bundle), which compiled
## as its core (-d:androidCore) exports the core, and natively is the command `build android`, its Gradle project,
## which builds the core from the app's main. Its driver, for tools, is platform_android/driver; an app (JavaScript,
## or an Android app's core) has none.
import ui, router_platform_android, ui_platform_android
import platform, app
export platform
when not defined(js) and not defined(androidCore) and not defined(appleCore):
  import platform_android/driver

const
  phone* = Device(id: "phone", name: "Phone", size: (412, 915), compact: true, inputs: {touch})
    ## a phone's screen, a Pixel 8's, at 2 pixels to a dp
  tablet* = Device(id: "tablet", name: "Tablet", size: (1280, 800), compact: false, inputs: {touch})
    ## a tablet's screen, a Pixel Tablet's, landscape

let androidPlatform* = Platform(id: "android", name: "Android", language: "kotlin", languageName: "Jetpack Compose",
  systemImage: "android",
  devices: @[phone, tablet],
  code: proc (view: View, shape: Shape): string = kotlinView(shape, router_platform_android.rules),
  driver: when declared(androidDriver): androidDriver else: nil)

type Android* = object
  bundle*: string  ## the app's application id, reverse DNS: com.example.app
  dir*: string     ## where `build android` writes its Gradle project

proc android*(bundle: string, dir = "build/android"): Android = Android(bundle: bundle, dir: dir)

template use*(a: App, p: Android) =
  # its driver builds this app: its project, with its application id
  a.register(androidPlatform.withOptions({"name": a.name, "bundle": p.bundle, "project": p.dir}),
             defined(androidCore))
  when defined(androidCore):
    exportApp(a.router)
  elif not defined(js) and not defined(appleCore):
    a.command("build android", "", "its Gradle project, into " & p.dir, proc (args: seq[string]) =
      writeApp(a.router, p.dir, p.bundle, title = a.name, site = a.site, main = a.main))
