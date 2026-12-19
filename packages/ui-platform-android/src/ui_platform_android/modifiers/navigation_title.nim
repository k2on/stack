## .navigationTitle(title): the title of the screen's top app bar (a split view's pane's: see
## router_platform_android).
import ../kotlin

proc kotlin*(props: Props): Applied = Applied(kind: title, code: props.prop("title"))
