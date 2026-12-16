## vstack(alignment, spacing, children): a VStack.
import ../swift

proc swift*(props: Props, children: string): string = stackCall("VStack", "HorizontalAlignment", props, children)
