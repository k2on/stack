## .toggleStyle(style): how its toggles are drawn, a Switch or, as a button, a FilterChip (see toggle).
import ../kotlin

proc kotlin*(props: Props): Applied = inherited("toggleStyle", props.prop("style", ".automatic"))
