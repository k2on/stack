## Views as data: a kind, string props and children. Platforms render them with rules, tried in order; the first
## that knows a view's kind renders it.
import std/options

type
  View* = object
    kind*: string
    props*: seq[(string, string)]
    children*: seq[View]
  Render* = proc (view: View): string
  Rule* = proc (view: View, render: Render): Option[string]

proc prop*(v: View, key: string): string =
  for (k, value) in v.props:
    if k == key: return value
  ""

proc text*(s: string): View = View(kind: "text", props: @[("value", s)])
proc vstack*(children: varargs[View]): View = View(kind: "vstack", children: @children)
proc hstack*(children: varargs[View]): View = View(kind: "hstack", children: @children)

proc render*(rules: openArray[Rule], view: View): string =
  let all = @rules
  proc renderChild(child: View): string = render(all, child)
  for rule in rules:
    let html = rule(view, renderChild)
    if html.isSome: return html.get
  raise newException(ValueError, "no renderer for " & view.kind)
