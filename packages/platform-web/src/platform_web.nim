## The web's platform: views as HTML, in a browser. Plain data, for pages and tools; how a tool starts a browser
## showing a site is platform_web/driver.
import platform
export platform

const browser* = Device(id: "browser", name: "Browser", size: (1000, 500), compact: false, inputs: {cursor, keyboard})
  ## a desktop browser's window, 2:1 as the docs' pictures are

let web* = Platform(id: "web", name: "the web", language: "html", languageName: "HTML", devices: @[browser])
