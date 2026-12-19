## An app, and what it is made of, in one list, in its main file:
##
##   routePages("app")
##   app("Stack").with(
##     router(),
##     themes(mono),
##     web(site = "https://example.com/", kind = spa),
##     apple(bundle = "com.example.app"),
##     screenshots())
##
## Each part's package says what it adds (its `use`): the router, the app's pages; themes, the app's, the first its
## default and the others ones it can switch to, which every platform builds in; a platform, what the app is in
## each build: the web's, compiled with nim js, the app.js that runs the pages, and natively the command `build
## web`, its pages; Apple's, compiled as its core, the core, and natively `build apple`, its Swift package;
## Android's, compiled as its core, the core, and natively `build android`, its Gradle project; screenshots,
## natively `screenshot <platform> <folder>`. So natively the app is its own command line:
##
##   nim r src/main.nim build web
##
## Which build it is, is platform's stackApp: a platform's app build passes -d:stackApp=<its id> (the web's
## -d:stackApp=web, Apple's core -d:stackApp=apple, Android's -d:stackApp=android), which makes that platform the
## current one; without it, the build is the command line.
##
## The app's platforms, and the one this build is for, and its themes, are its pages' to read too (platforms,
## current, appThemes): which code to show, what they draw themselves, which themes to offer.
import std/macros
import ui, router, platform

when not defined(js):
  import std/[os, strutils]

type
  Command* = object
    name*: string    ## the words that run it: build web
    args*: string    ## what follows them: <platform> <folder>
    about*: string   ## what it does
    run*: proc (args: seq[string])
  App* = ref object
    name*: string
    main*: string      ## its main file, which its platforms build, each with -d:stackApp=<its id> (see platform)
    router*: Router
    themes*: Themes    ## the platform's own look, Themes(), unless its `with` names others
    site*: string      ## the URL of its site on the web, if it has one, which an Apple app's relative URLs are on
    commands*: seq[Command]
    starts*: seq[proc ()]  ## what runs once every part is in: the web's app, in JavaScript

var
  chosenThemes: Themes
  appPlatforms: seq[Platform]
  currentPlatform: Platform
  named = false  # whether a platform has said this build is for it

proc platforms*(): seq[Platform] = appPlatforms
  ## The app's platforms, in the order its `with` names them.

proc current*(): Platform = currentPlatform
  ## The platform this build is for, the one stackApp names, and natively the first.

proc appThemes*(): Themes = chosenThemes
  ## The app's themes: the default, then the others it can switch to.

proc app*(name: string): App = App(name: name)

proc register*(a: App, p: Platform) =
  ## A platform of the app's: the current one if this build is its app (stackApp is its id).
  appPlatforms.add p
  if p.id == stackApp: (currentPlatform, named) = (p, true)
  elif not named and appPlatforms.len == 1: currentPlatform = p

proc use*(a: App, r: Router) = a.router = r
  ## The app's pages.

proc use*(a: App, t: Themes) =
  ## The app's themes.
  a.themes = t
  chosenThemes = t

proc command*(a: App, name, args, about: string, run: proc (args: seq[string])) =
  ## A command of the app's, natively: `<app> name <args>`.
  a.commands.add Command(name: name, args: args, about: about, run: run)

proc run*(a: App) =
  ## Once every part is in: what they start, as a platform's app; natively, the command the command line names.
  for start in a.starts: start()
  when stackApp == "":
    let args = commandLineParams()
    for c in a.commands:
      let words = c.name.splitWhitespace
      if args.len >= words.len and args[0 ..< words.len] == words:
        c.run(args[words.len .. ^1])
        return
    var usage = a.name & ", natively, does one of:\n"
    for c in a.commands:
      usage.add "  " & (c.name & " " & c.args).strip & "\n      " & c.about & "\n"
    quit usage

macro useOf(a: App, part: typed): untyped =
  ## The part's use: app's, for the router and themes, else the one in the module its type is from, so the app's
  ## main file needn't import it.
  let own = bindSym"use"
  let module = ident(part.getTypeInst.owner.strVal)
  result = nnkWhenStmt.newTree(
    nnkElifBranch.newTree(newCall(ident"compiles", newCall(own, a, part)), newCall(own, a, part)),
    nnkElse.newTree(newCall(newDotExpr(module, ident"use"), a, part)))

macro with*(a: App, parts: varargs[untyped]): untyped =
  ## The app made of the parts, in order: the router first, as the rest use its pages.
  result = newStmtList()
  let it = genSym(nskLet, "app")
  result.add newLetStmt(it, a)
  result.add newAssignment(newDotExpr(it, ident"main"), newLit(a.lineInfoObj.filename))
  for part in parts:
    let p = genSym(nskLet, "part")
    result.add newLetStmt(p, part)
    result.add newCall(bindSym"useOf", it, p)
  result.add newCall(bindSym"run", it)
