## Apple's platform: views as SwiftUI, drawn by router_platform_apple's rules (ui's primitives and the router's), on
## a Mac and an iPhone. As part of an app (see app): apple(), which compiled as its core (-d:appleCore) exports the
## core, and natively is the command `build apple`, its Swift package, which builds the core from the app's main.
## Its driver, for tools, is platform_apple/driver; an app (JavaScript, or an Apple app's core) has none.
import ui, router_platform_apple, ui_platform_apple
import platform, app
export platform
when not defined(js) and not defined(appleCore):
  import platform_apple/driver

const
  mac* = Device(id: "mac", name: "Mac", compact: false, inputs: {cursor, keyboard})
    ## a window the app sizes itself
  iphone* = Device(id: "iphone", name: "iPhone", size: (393, 852), compact: true, inputs: {touch})
    ## an iPhone 15's screen, or whichever iPhone the simulator has booted

let applePlatform* = Platform(id: "apple", name: "Apple", language: "swift", languageName: "SwiftUI",
  devices: @[mac, iphone],
  code: proc (view: View, shape: Shape): string = swiftView(shape, router_platform_apple.rules),
  driver: when declared(appleDriver): appleDriver else: nil)

type Apple* = object
  dir*: string  ## where `build apple` writes its Swift package

proc apple*(dir = "build/apple"): Apple = Apple(dir: dir)

template use*(a: App, p: Apple) =
  a.register(applePlatform, defined(appleCore))
  when defined(appleCore):
    exportApp(a.router)
  elif not defined(js):
    a.command("build apple", "", "its Swift package, into " & p.dir, proc (args: seq[string]) =
      writeApp(a.router, p.dir, a.router.themes, title = a.name, site = a.site, main = a.main))
