## vstack(alignment, spacing, children): a VStack.
import ../swift

proc swift*(props: Props, children: string): string = stackCall("VStack", props, children)

const swiftEnum* = (name: "HorizontalAlignment", swift: "HorizontalAlignment", renamed: newSeq[(string, string)]())
