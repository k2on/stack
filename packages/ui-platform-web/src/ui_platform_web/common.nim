## Drawing views as HTML elements with classes, which the platform's primitives share. Each modifier's class is
## its own file's to say (see base's plainClass), and so is whether it is a box of its own around the view, as a
## frame is (its file's `box`), so this knows no modifier by name.
import std/[sequtils, strutils]
import ui
import base
export base

importFolder("modifiers")

type
  ClassOf = proc (m: Modifier): string {.nimcall.}
  BoxOf = proc (m: Modifier, inside: View, render: Render): Box {.nimcall.}

let classes = eachFile("modifiers", (kind, ClassOf(when compiles(file.class(Modifier())): file.class else: nil)))
  ## Each modifier with a class of its own, by its file's `class`.

proc class*(m: Modifier): string =
  ## The modifier's class: its file's, or base's plainClass.
  for (kind, classOf) in classes:
    if kind == m.name and classOf != nil: return classOf(m)
  plainClass(m)

let boxes = eachFile("modifiers", (kind, BoxOf(when compiles(file.box(Modifier(), View(), nil)): file.box else: nil)))
  ## Each modifier that is a box of its own around its view, by its file's `box`.

proc boxOf(m: Modifier): BoxOf =
  for (kind, boxOf) in boxes:
    if kind == m.name: return boxOf

proc isBox*(m: Modifier): bool = boxOf(m) != nil
  ## Whether the modifier is a box of its own around its view, drawn as more than a class.

proc render*(rules: openArray[Rule], view: View): string =
  ## The HTML for a view, by the rule for its kind. A modifier that is a box of its own around the view, as a
  ## SwiftUI frame is, splits its modifiers: the view goes in the box with those before it, and the box has the
  ## classes of it and those after. The outermost box is drawn first, so a view with several is boxes in boxes.
  let all = @rules
  proc inner(child: View): string = render(all, child)
  for at in countdown(view.modifiers.high, 0):
    let boxOf = boxOf(view.modifiers[at])
    if boxOf != nil:
      var inside = view
      inside.modifiers = view.modifiers[0 ..< at]
      let box = boxOf(view.modifiers[at], inside, inner)
      let classes = box.classes & view.modifiers[at .. ^1].mapIt(class(it)).filterIt(it != "")
      return "<div class=\"" & classes.join(" ") & "\">" & box.before & inner(inside) & "</div>"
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
  if view.enumOf("alignment", "center") != "center": classes.add " align-" & view.enumOf("alignment")
  let gap = if not view.has("spacing"): "" else: " style=\"gap: " & rem(view.intOf("spacing")) & "\""
  "<" & tag & attributes(view, classes) & gap & ">" & view.children.mapIt(render(it)).join("") & "</" & tag & ">"
