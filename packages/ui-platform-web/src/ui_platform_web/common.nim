## Drawing views as HTML elements with classes, which the platform's primitives share. Each modifier's class is
## its own file's to say (see base's plainClass), so this knows no modifier by name but the two that are boxes of
## their own around a view, frame and toolbar.
import std/[sequtils, strutils]
import ui
import base
export base

importFolder("modifiers")

type ClassOf = proc (m: Modifier): string {.nimcall.}

let classes = eachFile("modifiers", (kind, ClassOf(when compiles(file.class(Modifier())): file.class else: nil)))
  ## Each modifier with a class of its own, by its file's `class`.

proc class*(m: Modifier): string =
  ## The modifier's class: its file's, or base's plainClass.
  for (kind, classOf) in classes:
    if kind == m.name and classOf != nil: return classOf(m)
  plainClass(m)

proc render*(rules: openArray[Rule], view: View): string =
  ## The HTML for a view, by the rule for its kind. A frame, as in SwiftUI, is a box of its own around the view:
  ## the view goes in it with the modifiers before the frame, and the box has the frame and those after. A
  ## toolbar is too, with its items in a bar above the view.
  var last = -1
  for i, m in view.modifiers:
    if m.name in ["frame", "toolbar"]: last = i
  if last >= 0:
    var inside = view
    inside.modifiers = view.modifiers[0 ..< last]
    let box = view.modifiers[last]
    let classes = (if box.name == "frame": @["frame"] else: @[]) &
                  view.modifiers[last .. ^1].mapIt(class(it)).filterIt(it != "")
    # a toolbar's bar has the title of what it's around, leading, as a Mac's title bar does, then its items
    let title = if box.name == "toolbar": navigationTitle(inside) else: ""
    let bar = if box.name == "toolbar":
                "<div class=\"toolbarItems\">" &
                  (if title == "": "" else: "<span class=\"navigationTitle\">" & escapeHtml(title) & "</span>") &
                  box.children.mapIt(render(rules, it)).join("") & "</div>"
              else: ""
    return "<div class=\"" & classes.join(" ") & "\">" & bar & render(rules, inside) & "</div>"
  let all = @rules
  proc inner(child: View): string = render(all, child)
  for r in rules:
    if r.kind == view.kind: return r.html(view, inner)
  raise newException(ValueError, "no HTML for " & view.kind)

proc attributes*(view: View, base = ""): string =
  ## The class attribute for an element showing this view: its base class (the primitive's, e.g. vstack) then one
  ## per modifier, which `stylesheet` styles.
  let classes = (@[base] & view.modifiers.mapIt(class(it))).filterIt(it != "")
  if classes.len > 0: " class=\"" & escapeAttribute(classes.join(" ")) & "\"" else: ""

proc element*(tag: string, view: View, inner: string, base = ""): string =
  "<" & tag & attributes(view, base) & ">" & inner & "</" & tag & ">"

proc box*(view: View, render: Render): string =
  ## A primitive with no HTML of its own: a div with its kind as class, holding its children.
  element("div", view, view.children.mapIt(render(it)).join(""), view.kind)

proc stack*(tag: string, view: View, render: Render, kind: string): string =
  ## A stack's element: its kind's class and its alignment's, and its spacing, when it has one, as its gap.
  var classes = kind
  if view.prop("alignment") notin ["", "center"]: classes.add " align-" & view.prop("alignment")
  let spacing = view.prop("spacing")
  let gap = if spacing == "": "" else: " style=\"gap: " & rem(parseInt(spacing)) & "\""
  "<" & tag & attributes(view, classes) & gap & ">" & view.children.mapIt(render(it)).join("") & "</" & tag & ">"
