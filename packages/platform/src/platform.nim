## What a platform is, for the tools and pages that work with every one without naming any: the code its views are
## written as, and the devices an app runs on there, each with its size and how a person works it, as plain data;
## how a view is written as its code; and, for a tool, how to build and start an app on its devices (its driver).
## Each platform's own package says what it is (platform_apple's apple, platform_android's android, platform_web's
## web), which compiles to JavaScript too, so a page can list them, and has no driver there or in an app. How a tool
## reaches a running app is platform/protocol; the screenshot package takes screenshots of one on each device.
import std/tables
import ui
export tables

const stackApp* {.strdefine.} = ""
  ## Which platform's app this build is, by its id, as its build says: -d:stackApp=web (the web's app.js),
  ## -d:stackApp=apple (an Apple app's core), -d:stackApp=android (an Android app's core), -d:stackApp=terminal.
  ## "" for none: natively, the app is its own command line, which builds it and takes its screenshots. Code shared by every platform tests this, and never names a
  ## platform: `when stackApp == ""` for the command line's commands, tools and drivers; a platform's own package
  ## tests for its id, for what its app does (`when stackApp == "web"`: start the pages).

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

  Fact* = tuple[a, v: string]
    ## An attribute of the app's and its value, as a tool sends it (see platform/protocol).
  Driver* = object
    ## How a tool builds and starts an app on the platform's devices.
    build*: proc (device: Device)  ## builds the app for the device
    launch*: proc (device: Device, port: int, facts: seq[Fact])
      ## starts it, its fact server on the port (see platform/protocol), with the facts applied before it draws
    stop*: proc (device: Device)   ## stops what launch started

  Platform* = object
    id*: string                         ## apple, web
    name*: string                       ## Apple, Web
    language*: string                   ## the code its views are written as: swift, html
    languageName*: string               ## as people read it: SwiftUI, HTML
    systemImage*: string                ## its symbol, by its SF Symbols name: globe, apple.logo
    devices*: seq[Device]
    code*: proc (view: View, shape: Shape): string
      ## The view as the platform's code, as its views are drawn (a component's shape is its view's structure)
    driver*: proc (options: Table[string, string]): Driver
      ## Its driver, with the options its package names; nil in JavaScript and in an app
    options*: Table[string, string]
      ## The options its driver starts from, the app's own (its name, its folders), as plain data a tool can print

proc device*(p: Platform, id: string): Device =
  ## The platform's device with the id, or its first.
  for d in p.devices:
    if d.id == id: return d
  p.devices[0]

proc withOptions*(p: Platform, defaults: openArray[(string, string)]): Platform =
  ## The platform with its driver's options defaulting to these, an app's own (its name, its folders).
  result = p
  for (k, v) in defaults: result.options[k] = v

proc driverFor*(p: Platform, given: Table[string, string]): Driver =
  ## The platform's driver, with its options and the ones a tool is given, which win.
  var all = p.options
  for k, v in given: all[k] = v
  p.driver(all)
