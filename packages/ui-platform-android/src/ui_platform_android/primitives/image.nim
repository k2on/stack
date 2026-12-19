## image(source, label, contentMode, alignment, dark): Coil's AsyncImage of the source (a relative one is the app's
## site's, as a page's is: see image.kt), fitting its room, or with contentMode fill filling it, cropped, at its
## alignment; the dark source when the app is dark; the label as what TalkBack reads.
import std/strutils
import ../kotlin

proc kotlin*(v: ComposeView): string =
  let (source, dark) = (v.props.prop("source"), v.props.prop("dark", ""))
  let model = if dark == "": source
              elif dark.startsWith("\""): "if (isSystemInDarkTheme()) " & dark & " else " & source
              else: "if (isSystemInDarkTheme()) " & dark & ".ifEmpty { " & source & " } else " & source
  let fill = v.props.prop("contentMode", "") == ".fill"
  let a = v.props.prop("alignment", "")
  call("AsyncImage", ["model = " & model, "contentDescription = " & v.props.prop("label"),
    arg("modifier", if not fill: v.modifier
                    elif v.modifier.endsWith("fillMaxSize().wrapContentSize()"): v.modifier[0 .. ^19]
                    else: (if v.modifier == "": "Modifier" else: v.modifier) & ".fillMaxSize()"),
    if a in ["", ".center"]: "" else: "alignment = " & alignment(a),
    if fill: "contentScale = ContentScale.Crop" else: ""])
