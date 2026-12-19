## State without JavaScript: what a page's pickers and toggles switch, drawn so CSS follows them.
##
## A picker is a <select> or radio buttons and a toggle a checkbox, and the browser keeps which option is chosen and
## whether a box is checked, which CSS can read anywhere on the page (:has(option:checked)). So the page is drawn for
## each state its controls can set, the values of all of them together (a picker's options, a toggle's on and off;
## a control that only shows in some states, as one under another's choice, counts too), and merged into one page
## that CSS turns into the one chosen:
##
## - where the states draw a view alike but for its modifiers' values, as a theme's, the view is drawn once, as the
##   data has it, with a class of its own (a switch-...), and the CSS of the classes another state gives it applies
##   to that class in that state;
## - where they draw it otherwise, as a text's words, it is drawn once for each way they draw it, each with a class
##   (a when-...) that CSS hides it by in the states that draw it otherwise.
##
## The app, with JavaScript, draws the same, so what it shows and the page it starts from are the same views: a
## control's change still goes to the core as a fact, and the core's new view only confirms what CSS already shows.
## Without it, the choice lasts until the page is left, as a form's does. A control that changes nothing is left
## out, and one that would be drawn twice, in two of the ways a view is drawn, is left to the app.
import std/[algorithm, sequtils, strutils]
import data, ui, ui_platform_web

type
  Control = object
    attribute: string
    values: seq[string]      ## in the control's order
    current: int             ## the data's
    conditions: seq[string]  ## a CSS selector for each value, matching the control while it's chosen
  Switched* = object
    ## A page drawn for its controls: the view to draw, and what its CSS needs.
    view*: View
    hidden: seq[(string, string)]                  ## (a when- class, the :root selector of the states it shows in)
    restyled: seq[(string, string, seq[string])]   ## (a switch- class, a :root selector, the classes it has then)
  Merge = object
    controls: seq[Control]
    combos: seq[seq[int]]    ## each state: a value's index for each control
    current: seq[int]        ## the data's state
    hidden: seq[(string, string)]
    restyled: seq[(string, string, seq[string])]

proc digest(s: string): string =
  ## A short name for s, the same natively and in JavaScript.
  var h = 5381'u32
  for c in s: h = h * 33 + uint32(ord(c))
  $(h mod 1_000_000)

proc cssString(s: string): string = "\"" & s.multiReplace(("\\", "\\\\"), ("\"", "\\\"")) & "\""

proc each(v: View, f: proc (v: View)) =
  f(v)
  for c in v.children: each(c, f)
  for m in v.modifiers:
    for c in m.children: each(c, f)

proc controlsIn(v: View): seq[Control] =
  ## The pickers and toggles in the view that set an attribute, the first of each attribute's.
  var found: seq[Control]
  each(v, proc (x: View) =
    let a = x.textOf("selection")
    if a == "" or found.anyIt(it.attribute == a): return
    var c = Control(attribute: a)
    if x.kind == "picker":
      let radios = x.modifiers.anyIt(it.name == "pickerStyle" and it.enumOf("style") in ["segmented", "tabs"])
      for o in x.children:
        c.values.add o.textOf("value")
        c.conditions.add(
          if radios: "input[type=radio][data-selection=" & cssString(a) & "][value=" & cssString(o.textOf("value")) & "]:checked"
          else: "select[data-selection=" & cssString(a) & "] option[value=" & cssString(o.textOf("value")) & "]:checked")
    elif x.kind == "toggle":
      let box = "input[type=checkbox][data-selection=" & cssString(a) & "]"
      c.values = @[x.textOf("on", "true"), x.textOf("off", "false")]
      c.conditions = @[box & ":checked", box & ":not(:checked)"]
    else: return
    c.current = max(0, c.values.find(x.textOf("value")))
    found.add c)
  found

proc plain(v: View, attributes: seq[string]): View =
  ## The view without its controls' values for the attributes: what they show chosen is the browser's.
  result = v
  if v.kind in ["picker", "toggle"] and v.textOf("selection") in attributes:
    result.props = v.props.filterIt(it[0] != "value")
  result.children = v.children.mapIt(plain(it, attributes))
  for m in result.modifiers.mitems: m.children = m.children.mapIt(plain(it, attributes))

proc spelled(props: seq[(string, PropValue)]): string = $props.mapIt((it[0], $it[1]))
  ## The props as text, each value as a class spells it.

proc shape(v: View): string =
  ## What two views must share to be merged as one: all but their modifiers' values, except a title's and a box's
  ## (a frame's, a toolbar's), which are drawn as more than a class.
  result = v.kind & spelled(v.props) & "|" & $v.children.len
  for m in v.modifiers:
    result.add "|" & m.name & ":" & $m.children.len
    if m.name == "navigationTitle" or isBox(m): result.add spelled(m.props)

proc condition(m: Merge, states: seq[int]): string =
  ## A :root selector matching in the states given and only them: a :has() for each control they don't leave free,
  ## or, where they aren't every mix of their values, a :has() of each control's value for each state. Each list
  ## in it sorted, so it is the same, and so its class's name, whatever order the data's state found the values in
  ## (the app draws from its own state, the page from none, and both need the page's rules).
  var sets = newSeq[seq[int]](m.controls.len)
  for s in states:
    for k, i in m.combos[s]:
      if i notin sets[k]: sets[k].add i
  var count = 1
  for s in sets: count *= s.len
  result = ":root"
  if count == states.len:
    var parts: seq[string]
    for k, s in sets:
      if s.len < m.controls[k].values.len:
        parts.add ":has(" & s.mapIt(m.controls[k].conditions[it]).sorted.join(", ") & ")"
    result.add parts.sorted.join("")
  else:
    var each: seq[string]
    for s in states:
      var parts: seq[string]
      for k, i in m.combos[s]: parts.add ":has(" & m.controls[k].conditions[i] & ")"
      let one = parts.sorted.join("")
      if one notin each: each.add one
    result.add ":is(" & each.sorted.join(", ") & ")"

proc merge(m: var Merge, views, plains: seq[View], states: seq[int]): seq[View]

proc mergeKids(m: var Merge, kids, plainKids: seq[seq[View]], states: seq[int]): seq[View] =
  ## Children the states have alike in number, each merged across them.
  if kids.len == 0: return
  for i in 0 ..< kids[0].len:
    result.add merge(m, kids.mapIt(it[i]), plainKids.mapIt(it[i]), states)

proc nearest(m: Merge, states: seq[int]): int =
  ## Which of the states is most like the data's: the one each view is drawn as, the others switched to by CSS. The
  ## order of what's drawn is the controls', whatever the data's state, so the app's view of another state changes
  ## only what it must of the page.
  var best = -1
  for i, s in states:
    let alike = toSeq(0 ..< m.current.len).countIt(m.combos[s][it] == m.current[it])
    if best < 0 or alike > best:
      best = alike
      result = i

proc merge(m: var Merge, views, plains: seq[View], states: seq[int]): seq[View] =
  ## The view each state draws (views; plains, without their controls' values) as the views of one page.
  if plains.allIt(it == plains[0]): return @[views[m.nearest(states)]]
  # the ways the states draw it, in the order of the states that first do
  var ways: seq[(string, seq[int])]
  for i, p in plains:
    let s = shape(p)
    var found = false
    for w in ways.mitems:
      if w[0] == s:
        w[1].add i
        found = true
    if not found: ways.add (s, @[i])
  if ways.len > 1:
    for (_, at) in ways:
      let state = m.condition(at.mapIt(states[it]))
      let cls = "when-" & digest(state)
      if (cls, state) notin m.hidden: m.hidden.add (cls, state)
      for v in merge(m, at.mapIt(views[it]), at.mapIt(plains[it]), at.mapIt(states[it])):
        var tagged = v
        tagged.modifiers.add Modifier(name: "when", props: @[("value", textValue(cls["when-".len .. ^1]))])
        result.add tagged
    return
  # one way: the view as the state most like the data's draws it, its modifiers' classes switched for the others
  let r = m.nearest(states)
  var v = views[r]
  v.children = mergeKids(m, views.mapIt(it.children), plains.mapIt(it.children), states)
  for k in 0 ..< v.modifiers.len:
    v.modifiers[k].children = mergeKids(m, views.mapIt(it.modifiers[k].children),
                                        plains.mapIt(it.modifiers[k].children), states)
  var changed: seq[int]
  for k in 0 ..< v.modifiers.len:
    if views.anyIt(it.modifiers[k].props != views[r].modifiers[k].props or
                   it.modifiers[k].inherited != views[r].modifiers[k].inherited): changed.add k
  if changed.len > 0:
    let mark = "switch-" & digest(shape(plains[0]) & $changed & $states)
    let first = changed.mapIt(class(views[r].modifiers[it])).filterIt(it != "")
    # the states that give it other classes, each set of classes once
    var groups: seq[(seq[string], seq[int])]
    for i, x in views:
      let classes = changed.mapIt(class(x.modifiers[it])).filterIt(it != "")
      if classes == first: continue
      var found = false
      for g in groups.mitems:
        if g[0] == classes:
          g[1].add states[i]
          found = true
      if not found: groups.add (classes, @[states[i]])
    for (classes, at) in groups: m.restyled.add (mark, m.condition(at), classes)
    v.modifiers.insert(Modifier(name: "switch", props: @[("value", textValue(mark["switch-".len .. ^1]))]), changed[^1] + 1)
  @[v]

proc switched*(show: proc (db: Db): View, db: Db): Switched =
  ## The view the data shows, drawn for its controls (see the top of this file).
  let base = show(db)
  proc set(d: Db, c: Control, i: int): Db = d.update(attributeNamed[string](c.attribute).msg(c.values[i]))
  proc others(c: Control): seq[int] = toSeq(0 ..< c.values.len).filterIt(it != c.current)
  # the controls: the data's view's, and those a state of one of them shows that it doesn't; a picker's options
  # those of every state that shows it, which may offer others (a device picker's, under the code it's for)
  let inBase = controlsIn(base)
  var controls = inBase
  for c in inBase:
    for i in others(c):
      for d in controlsIn(show(set(db, c, i))):
        let at = controls.mapIt(it.attribute).find(d.attribute)
        if at < 0: controls.add d
        else:
          for k, v in d.values:
            if v notin controls[at].values:
              controls[at].values.add v
              controls[at].conditions.add d.conditions[k]
  # those that change something: alone, or, for one the data's view doesn't show, under the one that shows it
  var kept: seq[Control]
  for c in controls:
    if not inBase.anyIt(it.attribute == c.attribute): kept.add c
    else:
      let p = plain(base, @[c.attribute])
      for i in others(c):
        if plain(show(set(db, c, i)), @[c.attribute]) != p:
          kept.add c
          break
  if kept.len == 0: return Switched(view: base)
  # every state, merged, until no control is drawn twice
  while true:
    var m = Merge(controls: kept, combos: @[newSeq[int]()], current: kept.mapIt(it.current))
    for c in kept:
      var next: seq[seq[int]]
      for combo in m.combos:
        for i in 0 ..< c.values.len: next.add combo & i
      m.combos = next
    let attributes = kept.mapIt(it.attribute)
    var views, plains: seq[View]
    for combo in m.combos:
      var d = db
      for k, i in combo:
        if i != kept[k].current: d = set(d, kept[k], i)
      let v = show(d)
      views.add v
      plains.add plain(v, attributes)
    let merged = merge(m, views, plains, toSeq(0 ..< m.combos.len))
    var twice: seq[string]
    if merged.len == 1:
      var seen: seq[string]
      each(merged[0], proc (x: View) =
        let a = x.textOf("selection")
        if x.kind in ["picker", "toggle"] and a in attributes:
          if a in seen: twice.add a else: seen.add a)
    else: twice = attributes  # the page itself drawn more than once: none of it
    if twice.len == 0: return Switched(view: merged[0], hidden: m.hidden, restyled: m.restyled)
    kept = kept.filterIt(it.attribute notin twice)
    if kept.len == 0: return Switched(view: base)

proc classes*(s: Switched): seq[string] =
  ## The classes the page has in another state, for its stylesheet to have their rules.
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

proc restyle(sel, cls, state, mark: string): string =
  ## A selector that matches what sel does, with the switch- class in the state (a :root selector) in place of the
  ## class: :root:has(.c), the page's, is the state's; .c is the element's. "" for any other place of .c, as inside
  ## another :has(), which can't hold one.
  result = sel.replace(":root:has(." & cls & ")", state)
  var i = classAt(result, cls, 0)
  while i >= 0:
    if result[0 ..< i].count("(") != result[0 ..< i].count(")"): return ""
    let by = ":is(" & state & " ." & mark & ")"
    result = result[0 ..< i] & by & result[i + cls.len + 1 .. ^1]
    i = classAt(result, cls, i + by.len)

proc restyled(css, cls, state, mark: string): string =
  ## css's rules for the class, as they apply to the switch- class in the state.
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
      let inner = restyled(css[open + 1 ..< close - 1], cls, state, mark)
      if inner.strip != "": result.add prelude & " {\n" & inner.indent(2) & "}\n"
      i = close
    else:
      let close = css.find('}', open)
      var selectors: seq[string]
      for s in splitTop(prelude):
        if classAt(s, cls, 0) >= 0:
          let r = restyle(s, cls, state, mark)
          if r != "": selectors.add r
      if selectors.len > 0: result.add selectors.join(", ") & " " & css[open .. close].strip & "\n"
      i = close + 1

proc stylesheet*(s: Switched, css: string): string =
  ## The rules that make the page follow its controls: css is the rest of its stylesheet, whose rules for the
  ## classes a state gives are applied to the switch- class in that state.
  for (cls, state) in s.hidden:
    if state != ":root": result.add ":root:not(" & state & ") ." & cls & " { display: none !important }\n"
  for (mark, state, classes) in s.restyled:
    for cls in classes: result.add restyled(css, cls, state, mark)
