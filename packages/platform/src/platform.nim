## What a platform is, for the tools and pages that work with every one without naming any: the code its views are
## written as, and the devices an app runs on there, each with its size and how a person works it. Each platform's
## own package says what it is (platform_apple, platform_web) as plain data, which compiles to JavaScript too, so a
## page can list them. How a tool reaches a running app is in platform/protocol, and how it builds and starts one,
## each platform's driver, is in platform/driver.
type
  Input* = enum
    ## How a person works a device: a cursor (a mouse or trackpad, which hovers), touch, a keyboard.
    cursor, touch, keyboard

  Device* = object
    id*: string                         ## for files and facts: mac, iphone
    name*: string                       ## as people read it: Mac, iPhone
    size*: tuple[width, height: int]    ## its screen or window, in points; 0 for a window the app sizes itself
    compact*: bool                      ## a split view there is one column at a time, as on a phone
    inputs*: set[Input]

  Platform* = object
    id*: string                         ## apple, web
    name*: string                       ## Apple, the web
    language*: string                   ## the code its views are written as: swift, html
    languageName*: string               ## as people read it: SwiftUI, HTML
    devices*: seq[Device]

proc device*(p: Platform, id: string): Device =
  ## The platform's device with the id, or its first.
  for d in p.devices:
    if d.id == id: return d
  p.devices[0]
