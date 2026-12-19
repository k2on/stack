## sidebar(rows...): a Column of navigation drawer items, scrolling, as Material's navigation drawer's sheet is. A
## link in it is a NavigationDrawerItem, with the link's label, selected when its page is shown, which
## shows its page (Core.navigate), on a phone over the list; a section is the drawer's section header over its rows.
import std/strutils
import ui_platform_android

proc kotlin*(v: ComposeView): string =
  trailing(call("Column", ["modifier = " & (if v.modifier == "": "Modifier" else: v.modifier) &
                        ".verticalScroll(rememberScrollState()).padding(horizontal = 12.dp)"]), v.content)

const gives* = @[("sidebar", "true")]

proc row*(v: ComposeView): string =
  ## A link in a sidebar: a NavigationDrawerItem, its label the link's; outside one, "", the link as it is.
  if v.env.get("sidebar") == "": return ""
  let path = v.props.prop("model") & ".toValue"
  call("NavigationDrawerItem", ["label = " & lambda(v.children.join("\n")), "selected = core.model.path == " & path,
                                "onClick = { core.navigate(" & path & ") }", arg("modifier", v.modifier)])
