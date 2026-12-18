## The web's platform: views as HTML, drawn by router_platform_web's rules (ui's primitives and the router's), in a
## browser. Its driver, for tools, is platform_web/driver; an app (JavaScript, or an Apple app's core) has none.
import ui, ui_platform_web, router_platform_web
import platform
export platform
when not defined(js) and not defined(appleCore):
  import platform_web/driver

const browser* = Device(id: "browser", name: "Browser", size: (1000, 500), compact: false, inputs: {cursor, keyboard})
  ## a desktop browser's window, 2:1 as the docs' screenshots are

let web* = Platform(id: "web", name: "the web", language: "html", languageName: "HTML", devices: @[browser],
  code: proc (view: View, shape: Shape): string = pretty(html(view, "/")),
  driver: when declared(webDriver): webDriver else: nil)
