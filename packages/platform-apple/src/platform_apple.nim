## Apple's platform: views as SwiftUI, drawn by router_platform_apple's rules (ui's primitives and the router's), on
## a Mac and an iPhone. As part of an app (see app): apple(bundle), which compiled as its core (-d:appleCore) exports the
## core, and natively is the command `build apple`, its Swift package, which builds the core from the app's main.
## Its driver, for tools, is platform_apple/driver; an app (JavaScript, or an Apple app's core) has none.
import ui, router_platform_apple, ui_platform_apple
import platform, app
export platform
when not defined(js) and not defined(appleCore):
  import platform_apple/driver

const
  mac* = Device(id: "mac", name: "Mac", size: (900, 450), compact: false, inputs: {cursor, keyboard})
    ## a window of that size, whatever size the app's window was last left at
  iphone* = Device(id: "iphone", name: "iPhone", size: (393, 852), compact: true, inputs: {touch})
    ## an iPhone 15's screen, or whichever iPhone the simulator has booted
  mac26* = Device(id: "mac-26", name: "macOS 26", size: (900, 450), compact: false, inputs: {cursor, keyboard})
    ## a Mac on macOS 26, the app built with its SDK, so drawn in its Liquid Glass: taken on a Mac that has it
  iphone26* = Device(id: "iphone-26", name: "iOS 26", size: (402, 874), compact: true, inputs: {touch})
    ## an iPhone on iOS 26, in Liquid Glass: an iPhone 17's screen, or whichever iPhone the simulator has booted

let applePlatform* = Platform(id: "apple", name: "Apple", language: "swift", languageName: "SwiftUI",
  systemImage: "apple.logo",
  devices: @[mac, iphone, mac26, iphone26],
  code: proc (view: View, shape: Shape): string = swiftView(shape, router_platform_apple.rules),
  driver: when declared(appleDriver): appleDriver else: nil)

type Apple* = object
  bundle*: string  ## the app's bundle id, reverse DNS: com.example.app
  dir*: string     ## where `build apple` writes its Swift package

proc apple*(bundle: string, dir = "build/apple"): Apple = Apple(bundle: bundle, dir: dir)

template use*(a: App, p: Apple) =
  # its driver builds this app: its package, named after it, with its bundle id
  a.register(applePlatform.withOptions({"name": a.name, "bundle": p.bundle, "package": p.dir}),
             defined(appleCore))
  when defined(appleCore):
    exportApp(a.router)
  elif not defined(js):
    a.command("build apple", "", "its Swift package, into " & p.dir, proc (args: seq[string]) =
      writeApp(a.router, p.dir, a.themes, title = a.name, site = a.site, main = a.main))
