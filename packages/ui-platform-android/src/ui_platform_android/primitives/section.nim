## section(header, content): its header, in Material's small title style, over its content; in a sidebar, a
## navigation drawer's section header over its rows.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  if v.env.get("sidebar") != "":
    let header = call("Text", [v.props.prop("header"),
      "modifier = Modifier.padding(horizontal = 16.dp, vertical = 12.dp)",
      "color = MaterialTheme.colorScheme.onSurfaceVariant", "style = MaterialTheme.typography.titleSmall"])
    if v.modifier == "": header & "\n" & v.content
    else: trailing(call("Column", [arg("modifier", v.modifier)]), header & "\n" & v.content)
  else:
    trailing(call("Column", [arg("modifier", v.modifier)]),
      call("Text", [v.props.prop("header"), "color = MaterialTheme.colorScheme.onSurfaceVariant",
                    "style = MaterialTheme.typography.titleSmall"]) & "\n" & v.content)
