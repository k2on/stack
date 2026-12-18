## Apple's platform: views as SwiftUI, on a Mac and an iPhone. Plain data, for pages and tools; how a tool builds
## and starts the app on each is platform_apple/driver.
import platform
export platform

const
  mac* = Device(id: "mac", name: "Mac", compact: false, inputs: {cursor, keyboard})
    ## a window the app sizes itself
  iphone* = Device(id: "iphone", name: "iPhone", size: (393, 852), compact: true, inputs: {touch})
    ## an iPhone 15's screen, or whichever iPhone the simulator has booted

let apple* = Platform(id: "apple", name: "Apple", language: "swift", languageName: "SwiftUI",
                      devices: @[mac, iphone])
