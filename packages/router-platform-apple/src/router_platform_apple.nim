## The router in SwiftUI: how router's primitives are drawn, for ui_platform_apple. One file each in
## router_platform_apple/primitives.
import std/options
import router_platform_apple/primitives/link

proc primitives*(view: string, props: seq[(string, string)], children: string): Option[string] =
  ## The router's primitives.
  linkSwift(view, props, children)
