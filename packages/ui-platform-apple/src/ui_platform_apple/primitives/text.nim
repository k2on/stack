## text(value): Text(verbatim:), so the value shows as it is.
import ../swift

proc swift*(props: Props, children: string): string = "Text(verbatim: " & props.prop("value") & ")"
