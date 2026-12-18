## .toolbar(items...): SwiftUI's own, each item a ToolbarItem. A picker in a toolbar is a Menu, as SwiftUI apps put a
## choice there: its label the chosen option's, the picker inside it, its options checked. A picker of its own lays
## out as a row of its label and its value, which in a toolbar takes the bar's room (on iOS) with nothing in it.
import std/[sequtils, strutils]
import ../swift

proc between(s, a, b: string, start = 0): (string, int) =
  ## The text in s after a and before the b after it, and where b is; ("", -1) when either isn't there.
  let i = s.find(a, start)
  if i < 0: return ("", -1)
  let j = s.find(b, i + a.len)
  if j < 0: return ("", -1)
  (s[i + a.len ..< j], j)

proc menu(picker: string): string =
  ## A picker (see primitives/picker and option) as a Menu. Its label is the chosen option's label, from the
  ## options written out (Text(verbatim: label).tag(value)); with options from the model, or any from a loop, the
  ## picker's own label.
  let (title, _) = picker.between("Picker(", ", selection: core.selection(")
  let (args, _) = picker.between(", selection: core.selection(", ")) {")
  let value = args[args.find(", ") + 2 .. ^1]
  var options: seq[string]
  var at = 0
  while true:
    let (label, j) = picker.between("Text(verbatim: ", ").tag(", at)
    if j < 0: break
    let (tag, k) = picker.between(").tag(", ")", j)
    options.add tag & ": " & label
    at = k
  let shown = if options.len == 0 or "ForEach(" in picker: title  # a loop's options are the model's
              else: "([" & options.join(", ") & "] as [String: String])[" & value & "] ?? " & value
  "Menu {\n" & (picker & "\n.pickerStyle(.inline)").indent(4) &
    "\n} label: {\n    Text(verbatim: " & shown & ")\n}"

proc swift*(props: Props, children: seq[string]): string =
  let items = children.mapIt(if it.startsWith("Picker("): menu(it) else: it)
  ".toolbar {\n" & items.mapIt("ToolbarItem {\n" & it.indent(4) & "\n}").join("\n").indent(4) & "\n}"
