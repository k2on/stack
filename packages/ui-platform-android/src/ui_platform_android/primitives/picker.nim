## picker(label, selection, value, options): Material's own for each style, showing the value from the model;
## choosing sends the core the message that sets the selection. Automatic or menu: a TextButton of the chosen
## option, opening a DropdownMenu of them all; segmented: a SingleChoiceSegmentedButtonRow; tabs: a
## PrimaryScrollableTabRow, each option its label and its icon (a LeadingIconTab).
import std/[sequtils, strutils]
import ../kotlin

proc each(choices: seq[Choice], indexed: bool, item: proc (c: Choice, index: string): string): string =
  ## The code for each choice, one given in the view as it is, each list's in a loop over it; with indexed, each
  ## told its index among them all.
  var lines: seq[string]
  var before: seq[string]  # the count of those before, as Kotlin
  var i = 0
  while i < choices.len:
    let c = choices[i]
    let at = if before.len == 0: "0" else: before.join(" + ")
    if c.list == "":
      lines.add item(c, (if at == "0": "" else: at & " + ") & "0")
      before.add "1"
    else:
      var j = i
      var body: seq[string]
      while j < choices.len and choices[j].list == c.list:
        body.add item(choices[j], (if at == "0": "" else: at & " + ") & "index")
        inc j
      lines.add (if indexed: c.list & ".forEachIndexed { index, " & c.item & " ->\n"
                 else: "for (" & c.item & " in " & c.list & ") {\n") & body.join("\n").indent(4) & "\n}"
      before.add c.list & ".size"
      i = j - 1
    inc i
  lines.join("\n")

proc count(choices: seq[Choice]): string =
  var literals = 0
  var lists: seq[string]
  for c in choices:
    if c.list == "": inc literals
    elif c.list notin lists: lists.add c.list
  ((if literals > 0 or lists.len == 0: @[$literals] else: @[]) & lists.mapIt(it & ".size")).join(" + ")

proc simplified(index: string): string =
  ## 0 + 1 + 0 as 1, where the index is a sum of numbers.
  var sum = 0
  for part in index.split(" + "):
    try: sum += parseInt(part)
    except ValueError: return index
  $sum

proc values(choices: seq[Choice], field: proc (c: Choice): string): string =
  ## A list of each choice's field, a value or a label, the lists' mapped.
  var parts: seq[string]
  var literals: seq[string]
  var lists: seq[string]
  for c in choices:
    if c.list == "": literals.add field(c)
    elif c.list notin lists:
      if literals.len > 0: parts.add "listOf(" & literals.join(", ") & ")"
      literals = @[]
      lists.add c.list
      parts.add c.list & ".map { " & c.item & " -> " & field(c) & " }"
  if literals.len > 0: parts.add "listOf(" & literals.join(", ") & ")"
  parts.join(" + ")

proc icon(c: Choice): string =
  if c.symbol in ["", "\"\""]: "" else: "Icon(systemImage(" & c.symbol & "), contentDescription = null)"

proc kotlin*(v: ComposeView): string =
  let (selection, value) = (v.props.prop("selection"), v.props.prop("value"))
  let choices = v.choices
  proc choose(c: Choice): string = "core.set(" & selection & ", " & c.value & ")"
  case v.props.prop("pickerStyle.style", "")
  of ".segmented":
    trailing(call("SingleChoiceSegmentedButtonRow", [arg("modifier", v.modifier)]),
      choices.each(true, proc (c: Choice, index: string): string =
        trailing(call("SegmentedButton", ["selected = " & equals(value, c.value), "onClick = { " & choose(c) & " }",
          "shape = SegmentedButtonDefaults.itemShape(index = " & simplified(index) & ", count = " & count(choices) & ")",
          if icon(c) == "": "" else: "icon = { " & icon(c) & " }"]), "Text(" & c.label & ")")))
  of ".tabs":
    let index = if value.isLiteral and choices.allIt(it.list == "" and it.value.isLiteral):
                  $max(0, choices.mapIt(it.value).find(value))
                elif choices.allIt(it.list == ""):
                  "listOf(" & choices.mapIt(it.value).join(", ") & ").indexOf(" & value & ").coerceAtLeast(0)"
                else: "(" & values(choices, proc (c: Choice): string = c.value) & ").indexOf(" & value &
                      ").coerceAtLeast(0)"
    trailing(call("PrimaryScrollableTabRow", ["selectedTabIndex = " & index,
                                           arg("modifier", v.modifier), "edgePadding = 0.dp"]),
      choices.each(false, proc (c: Choice, index: string): string =
        if icon(c) == "":
          call("Tab", ["selected = " & equals(value, c.value), "onClick = { " & choose(c) & " }",
                       "text = { Text(" & c.label & ") }"])
        else:
          call("LeadingIconTab", ["selected = " & equals(value, c.value), "onClick = { " & choose(c) & " }",
                                  "text = { Text(" & c.label & ") }", "icon = { " & icon(c) & " }"])))
  else:
    # the chosen option's label: from the options given, or the lists'
    var shown = ""
    for c in choices:
      if c.list == "" and equals(value, c.value) == "true": shown = c.label
    if shown == "": shown = if choices.allIt(it.list == ""):
                  "when (" & value & ") {\n" & choices.mapIt("    " & it.value & " -> " & it.label).join("\n") &
                    "\n    else -> " & value & "\n}"
                else:
                  "(" & values(choices, proc (c: Choice): string = c.value & " to " & c.label) & ").toMap()[" & value &
                    "] ?: " & value
    let e = v.name
    "var " & e & " by remember { mutableStateOf(false) }\n" &
      trailing(call("Box", [arg("modifier", v.modifier)]),
        trailing("TextButton(onClick = { " & e & " = true })",
              "Text(" & shown.replace("\n", "\n    ") & ")\nIcon(systemImage(\"chevron.down\"), contentDescription = null)") &
        "\n" &
        trailing(call("DropdownMenu", ["expanded = " & e, "onDismissRequest = { " & e & " = false }"]),
          choices.each(false, proc (c: Choice, index: string): string =
            call("DropdownMenuItem", ["text = { Text(" & c.label & ") }",
              "onClick = {\n    " & choose(c) & "\n    " & e & " = false\n}",
              if icon(c) == "": "" else: "leadingIcon = { " & icon(c) & " }",
              case equals(value, c.value)
              of "true": "trailingIcon = { Icon(systemImage(\"checkmark\"), contentDescription = null) }"
              of "false": ""
              else: "trailingIcon = if (" & value & " == " & c.value & ") {\n" &
                    "    { Icon(systemImage(\"checkmark\"), contentDescription = null) }\n} else null"]))))
