## link(to, child): a button that sends the core the message to show the page at `to` (router's navigate), so the
## page shown is the core's, as on the web.
import router, ui_platform_apple

proc swift*(props: Props, children: string): string =
  "Button {\n    core.update(.set(" & swiftString(toProp(location)) & ", " & props.prop("to") & "))\n} label: {\n" &
    children & "\n}\n.buttonStyle(.plain)\n.foregroundStyle(.tint)"
