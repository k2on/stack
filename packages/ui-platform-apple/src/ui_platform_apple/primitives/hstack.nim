## hstack(alignment, spacing, children): an HStack.
import ../swift

proc swift*(props: Props, children: string): string = stackCall("HStack", "VerticalAlignment", props, children)
