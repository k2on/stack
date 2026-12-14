## hstack(children): an HStack.
import ../swift

proc swift*(props: Props, children: string): string = call("HStack", children)
