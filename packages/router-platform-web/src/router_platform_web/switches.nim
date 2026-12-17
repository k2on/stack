## State without JavaScript: what a page's pickers and toggles switch, drawn so CSS follows them.
##
## A picker is a <select> and a toggle a checkbox, and the browser keeps which option is chosen and whether a box is
## checked, which CSS can read anywhere on the page (:has(option:checked)). So the page is drawn once for each value
## each of its controls can set (a picker's options, a toggle's on and off), the data otherwise the same, and the
## views that differ are drawn so CSS shows the right one:
##
## - a view whose modifiers differ only in their values, as a theme's, is drawn once, with a class of its own (a
##   switch-...), and the CSS of the classes the other values give it applies to that class while that value is
##   chosen;
## - a view that differs otherwise, as a text's words, is drawn once for each value, in the options' order, each with
##   a class saying which (a when-...), and CSS hides each while its value isn't chosen.
##
## The app, with JavaScript, draws the same, so what it shows and the page it starts from are the same views: a
## control's change still goes to the core as a fact, and the core's new view only confirms what CSS already shows.
## Without it, the choice lasts until the page is left, as a form's does.
##
## Each attribute is drawn on its own, the others as the data has them; one that changes what another already
## changes, or that would draw its own control more than once, is left to the app.
import std/[algorithm, sequtils, strutils, tables]
import data, ui, ui_platform_web

type
  Step = tuple[modifier, child: int]
    ## A way down the tree: a child (modifier -1), or a child of a modifier, as a toolbar's item.
  Path = seq[Step]
  Change = object
    path: Path
    structural: bool
    classes: seq[string]  ## for a change of values: the classes the changed modifiers give
    at: int               ## and the last of them, which the view's switch class goes after
  Control = object
    attribute, current: string
    values: seq[string]
    conditions: seq[string]  ## a CSS selector for each value, matching while it's chosen
  Switched* = object
    ## A page drawn for its controls: the view to draw, and what its CSS needs.
    view*: View
    hidden: seq[(string, string)]       ## (a when- class, the condition its view shows on)
    restyled: seq[(string, string, seq[string])]  ## (a switch- class, a condition, the classes it then has)

proc digest(s: string): string =
  ## A short name for s, the same natively and in JavaScript.
  var h = 5381'u32
  for c in s: h = h * 33 + uint32(ord(c))
  $(h mod 1_000_000)

proc token(s: string): string =
  ## s as part of a class name.
  for c in s: result.add (if c in IdentChars or c == '-': c else: '_')

proc cssString(s: string): string = "\"" & s.multiReplace(("\\", "\\\\"), ("\"", "\\\"")) & "\""

proc at(v: View, path: Path): View =
  result = v
  for (m, c) in path: result = if m < 0: result.children[c] else: result.modifiers[m].children[c]

proc each(v: View, path: Path, f: proc (v: View, path: Path)) =
  f(v, path)
  for i, c in v.children: each(c, path & (-1, i), f)
  for m, md in v.modifiers:
    for i, c in md.children: each(c, path & (m, i), f)

proc controls(v: View): seq[Control] =
  ## The pickers and toggles in the view that set an attribute, the first of each attribute's.
  var seen: seq[string]
  var found: seq[Control]
  each(v, @[], proc (x: View, path: Path) =
    let a = x.prop("selection")
    if a == "" or a in seen: return
    if x.kind == "picker":
      seen.add a
      var c = Control(attribute: a, current: x.prop("value"))
      for o in x.children:
        c.values.add o.prop("value")
        c.conditions.add "select[data-selection=" & cssString(a) & "] option[value=" & cssString(o.prop("value")) &
                         "]:checked"
      found.add c
    elif x.kind == "toggle":
      seen.add a
      let on = if x.prop("on") == "": "true" else: x.prop("on")
      let off = if x.prop("off") == "": "false" else: x.prop("off")
      let box = "input[type=checkbox][data-selection=" & cssString(a) & "]"
      found.add Control(attribute: a, current: x.prop("value"), values: @[on, off],
                        conditions: @[box & ":checked", box & ":not(:checked)"]))
  found

proc controlFor(v: View, attribute: string): bool =
  v.kind in ["picker", "toggle"] and v.prop("selection") == attribute

proc diff(a, b: View, attribute: string, path: Path, changes: var seq[Change]) =
  ## Where b differs from a, a's control for the attribute aside: what it shows chosen is the browser's.
  if a == b or (controlFor(a, attribute) and controlFor(b, attribute)): return
  var same = a.kind == b.kind and a.props == b.props and a.children.len == b.children.len and
             a.modifiers.len == b.modifiers.len
  if same:
    for i in 0 ..< a.modifiers.len:
      if a.modifiers[i].name != b.modifiers[i].name or a.modifiers[i].children.len != b.modifiers[i].children.len:
        same = false
  var changed: seq[int]
  if same:
    for i in 0 ..< a.modifiers.len:
      if a.modifiers[i].props != b.modifiers[i].props or a.modifiers[i].inherited != b.modifiers[i].inherited:
        # a title, a frame's or a toolbar's box: drawn as more than a class
        if a.modifiers[i].name in ["navigationTitle", "frame", "toolbar"]: same = false
        else: changed.add i
  if not same:
    changes.add Change(path: path, structural: true)
    return
  if changed.len > 0:
    changes.add Change(path: path, classes: changed.mapIt(class(b.modifiers[it])).filterIt(it != ""), at: changed[^1])
  for i in 0 ..< a.children.len: diff(a.children[i], b.children[i], attribute, path & (-1, i), changes)
  for m in 0 ..< a.modifiers.len:
    for i in 0 ..< a.modifiers[m].children.len:
      diff(a.modifiers[m].children[i], b.modifiers[m].children[i], attribute, path & (m, i), changes)

proc within(p, q: Path): bool =
  ## Whether p is q or inside it.
  p.len >= q.len and p[0 ..< q.len] == q

type Plan = object
  base: View
  alternatives: Table[seq[Step], (string, seq[View])]  ## a structural change's path: (its attribute, a view each)
  marks: Table[seq[Step], seq[(int, string)]]          ## a view's switch classes: (after which modifier, class)

proc build(plan: Plan, v: View, path: Path): View

proc kids(plan: Plan, views: seq[View], path: Path, m: int): seq[View] =
  ## The views given, a structural change's as its views side by side, each with its when- class.
  for i, k in views:
    let p = path & (m, i)
    if p in plan.alternatives:
      let (attribute, alts) = plan.alternatives[p]
      let ctl = controls(plan.base).filterIt(it.attribute == attribute)[0]
      for j, alt in alts:
        var a = alt
        a.modifiers.add Modifier(name: "when", props: @[("value", token(attribute) & "-" & token(ctl.values[j]))])
        result.add a
    else: result.add build(plan, k, p)

proc build(plan: Plan, v: View, path: Path): View =
  ## The view with its changes drawn: its children's, and its switch classes, each after the modifiers it changes.
  result = v
  result.children = kids(plan, v.children, path, -1)
  for m in 0 ..< result.modifiers.len:
    result.modifiers[m].children = kids(plan, v.modifiers[m].children, path, m)
  if path in plan.marks:
    for (after, mark) in plan.marks[path].sortedByIt(-it[0]):
      result.modifiers.insert(Modifier(name: "switch", props: @[("value", mark["switch-".len .. ^1])]), after + 1)

proc switched*(show: proc (db: Db): View, db: Db): Switched =
  ## The view the data shows, drawn for its controls (see the top of this file).
  let base = show(db)
  # each control's views for its values, and where they differ from the data's
  var alternatives: Table[seq[Step], (string, seq[View])]  # a structural change's path: (attribute, a view each)
  var marks: Table[seq[Step], seq[(int, string)]]           # a view's switch classes: (after which modifier, class)
  var taken: seq[Path]                                       # the structural changes so far
  var classTaken: seq[Path]
  for c in controls(base):
    var views: seq[View]
    var changes: seq[seq[Change]]
    for v in c.values:
      let view = if v == c.current: base else: show(db.update(attributeNamed[string](c.attribute).msg(v)))
      views.add view
      var found: seq[Change]
      if v != c.current: diff(base, view, c.attribute, @[], found)
      changes.add found
    let all = changes.concat
    # what the attribute changes, if it's its own: a view drawn once for each value isn't the root, holds no control
    # and is in no other such view and holds none, nor a view another switches the classes of, as those would be
    # drawn in one of its views only; a view whose classes it switches is in none
    var own = true
    for ch in all:
      if ch.structural:
        if ch.path.len == 0 or controls(base.at(ch.path)).len > 0 or
           taken.anyIt(within(it, ch.path) or within(ch.path, it)) or classTaken.anyIt(within(it, ch.path)):
          own = false
      elif taken.anyIt(within(ch.path, it)): own = false
    if not own: continue
    for i, found in changes:
      for ch in found:
        if ch.structural:
          if ch.path notin alternatives:
            alternatives[ch.path] = (c.attribute, views.mapIt(it.at(ch.path)))
            taken.add ch.path
            for j, v in c.values:
              let hide = ("when-" & token(c.attribute) & "-" & token(v), c.conditions[j])
              if hide notin result.hidden: result.hidden.add hide
        else:
          let mark = "switch-" & token(c.attribute) & "-" & digest($ch.path & ch.classes.join(" "))
          marks.mgetOrPut(ch.path, @[]).add (ch.at, mark)
          classTaken.add ch.path
          result.restyled.add (mark, c.conditions[i], ch.classes)
  result.view = build(Plan(base: base, alternatives: alternatives, marks: marks), base, @[])

proc classes*(s: Switched): seq[string] =
  ## The classes the page has once a control is switched, for its stylesheet to have their rules.
  for (_, _, cs) in s.restyled:
    for c in cs:
      if c notin result: result.add c

# ---- the CSS ----

proc splitTop(s: string): seq[string] =
  ## A selector list's selectors: split at its commas, not those inside parentheses.
  var depth, start = 0
  for i, c in s:
    if c == '(': inc depth
    elif c == ')': dec depth
    elif c == ',' and depth == 0:
      result.add s[start ..< i].strip
      start = i + 1
  result.add s[start .. ^1].strip

proc classAt(sel, cls: string, start: int): int =
  ## Where the class's selector is in sel, from start, or -1.
  var i = sel.find("." & cls, start)
  while i >= 0:
    let after = i + cls.len + 1
    if after >= sel.len or sel[after] notin IdentChars + {'-'}: return i
    i = sel.find("." & cls, i + 1)
  -1

proc restyle(sel, cls, condition, mark: string): string =
  ## A selector that matches what sel does, with the switch- class while the condition holds in place of the
  ## class: :root:has(.c), the page's, holds with it; .c is the element's. "" for any other place of .c, as inside
  ## another :has(), which can't hold one.
  result = sel.replace(":root:has(." & cls & ")", ":root:has(" & condition & ")")
  var i = classAt(result, cls, 0)
  while i >= 0:
    if result[0 ..< i].count("(") != result[0 ..< i].count(")"): return ""
    let by = ":is(:root:has(" & condition & ") ." & mark & ")"
    result = result[0 ..< i] & by & result[i + cls.len + 1 .. ^1]
    i = classAt(result, cls, i + by.len)

proc restyled(css, cls, condition, mark: string): string =
  ## css's rules for the class, as they apply to the switch- class while the condition holds.
  var i = 0
  while i < css.len:
    while i < css.len and css[i] in Whitespace: inc i
    if i >= css.len: break
    let open = css.find('{', i)
    if open < 0: break
    let prelude = css[i ..< open].strip
    if prelude.startsWith("@"):
      var depth = 1
      var close = open + 1
      while close < css.len and depth > 0:
        if css[close] == '{': inc depth
        elif css[close] == '}': dec depth
        inc close
      let inner = restyled(css[open + 1 ..< close - 1], cls, condition, mark)
      if inner.strip != "": result.add prelude & " {\n" & inner.indent(2) & "}\n"
      i = close
    else:
      let close = css.find('}', open)
      var selectors: seq[string]
      for s in splitTop(prelude):
        if classAt(s, cls, 0) >= 0:
          let r = restyle(s, cls, condition, mark)
          if r != "": selectors.add r
      if selectors.len > 0: result.add selectors.join(", ") & " " & css[open .. close].strip & "\n"
      i = close + 1

proc stylesheet*(s: Switched, css: string): string =
  ## The rules that make the page follow its controls: css is the rest of its stylesheet, whose rules for the
  ## classes a switch gives are applied to its switch- class while it's chosen.
  for (cls, condition) in s.hidden:
    result.add ":root:not(:has(" & condition & ")) ." & cls & " { display: none !important }\n"
  for (mark, condition, classes) in s.restyled:
    for cls in classes: result.add restyled(css, cls, condition, mark)
