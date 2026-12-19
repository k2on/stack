## .fixedSize(): Modifier.wrapContentWidth, the view as wide as it needs, not as its room.
import ../kotlin

proc kotlin*(props: Props): Applied = modifier("wrapContentWidth(Alignment.Start)")
