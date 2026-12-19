## .buttonStyle(style): which button its buttons are, Material's Button or, borderless, a TextButton (see button).
import ../kotlin

proc kotlin*(props: Props): Applied = inherited("buttonStyle", props.prop("style", ".automatic"))
