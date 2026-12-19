## .toolbar(items...): the actions of the screen's top app bar (a split view's pane's: see router_platform_android).
## A picker there is a menu, as Material's are.
import ../kotlin

proc kotlin*(props: Props, children: seq[string]): Applied = Applied(kind: actions, items: children)
