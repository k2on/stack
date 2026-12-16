## hstack(alignment, spacing, children): an HStack.
import ../swift

proc swift*(props: Props, children: string): string = stackCall("HStack", props, children)

const swiftEnum* = (name: "VerticalAlignment", swift: "VerticalAlignment", renamed: newSeq[(string, string)]())
