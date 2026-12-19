## splitView(sidebar, detail): Material's ListDetailPaneScaffold, the sidebar its list pane and the page its detail
## pane, each in a Scaffold with a TopAppBar, which the .navigationTitle and the .toolbar inside it give its title and
## actions (the page's title, if it gives none: Model.title). Its panes are those the data says (see split_view.kt):
## on a tablet both, or with router/sidebarVisibility detailOnly the page alone, and on a phone the one
## router/compactColumn names, whose back button, and the system's back, show the list. The page scrolls where it's
## taller than its pane, its content inset from the pane's edges.
import std/strutils
import ui_platform_android

proc bar(b: Bars, title: string, back: bool): string =
  let title = if b.title != "": b.title else: title
  call("TopAppBar", [
    "title = " & (if title == "": "{}" else: "{ Text(" & title & ") }"),
    if back: "navigationIcon = {\n" &
             ("if (navigator.scaffoldValue[ListDetailPaneScaffoldRole.List] == PaneAdaptedValue.Hidden) {\n" &
              ("IconButton(onClick = { core.showSidebar() }) {\n" &
               "    Icon(systemImage(\"arrow.left\"), contentDescription = \"Back\")\n}").indent(4) & "\n}").indent(4) &
             "\n}"
    else: "",
    if b.actions.len == 0: "" else: "actions = " & lambda(b.actions.join("\n"))])

proc pane(bar, content: string): string =
  trailing("AnimatedPane", "Scaffold(topBar = " & lambda(bar) & ") { padding ->\n" & content.indent(4) & "\n}")

proc kotlin*(v: ComposeView): string =
  "val navigator = rememberSplitViewNavigator()\n" &
    call("ListDetailPaneScaffold", ["directive = navigator.scaffoldDirective", "value = navigator.scaffoldValue",
      "listPane = " & lambda(pane(bar(v.bars[0], "", false), trailing("Box(Modifier.padding(padding))", v.children[0]))),
      "detailPane = " & lambda(pane(bar(v.bars[1], "core.model.title", true),
        trailing("Column(Modifier.padding(padding).verticalScroll(rememberScrollState()).padding(16.dp))",
                 v.children[1]))),
      arg("modifier", v.modifier)])

const takes* = @["bars"]
