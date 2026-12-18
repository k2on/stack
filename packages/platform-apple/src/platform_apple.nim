## Apple's platform: views as SwiftUI, drawn by router_platform_apple's rules (ui's primitives and the router's), on
## a Mac and an iPhone. Its driver, for tools, is platform_apple/driver; an app (JavaScript, or an Apple app's core)
## has none.
import ui, router_platform_apple, ui_platform_apple
import platform
export platform
when not defined(js) and not defined(appleCore):
  import platform_apple/driver

const
  mac* = Device(id: "mac", name: "Mac", compact: false, inputs: {cursor, keyboard})
    ## a window the app sizes itself
  iphone* = Device(id: "iphone", name: "iPhone", size: (393, 852), compact: true, inputs: {touch})
    ## an iPhone 15's screen, or whichever iPhone the simulator has booted

let apple* = Platform(id: "apple", name: "Apple", language: "swift", languageName: "SwiftUI",
  devices: @[mac, iphone],
  code: proc (view: View, shape: Shape): string = swiftView(shape, router_platform_apple.rules),
  driver: when declared(appleDriver): appleDriver else: nil)
