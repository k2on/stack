## The router in SwiftUI: how router's primitives are drawn, for ui_platform_apple. One file each in
## router_platform_apple/primitives, as in ui_platform_apple.
import ui, ui_platform_apple

importFolder("router_platform_apple/primitives")

let rules*: seq[SwiftRule] = eachFile("router_platform_apple/primitives", (kind, SwiftView(file.swift)))
  ## The router's primitives: swiftApp(..., rules = router_platform_apple.rules & ui_platform_apple.rules).
