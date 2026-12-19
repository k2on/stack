## spacer(): a Spacer that takes the room its Row or Column has left.
import std/strutils
import ../kotlin

proc kotlin*(v: ComposeView): string =
  "Spacer(" & (if v.modifier == "": "Modifier" else: v.modifier.replace("\n", "")) & ".weight(1f))"
