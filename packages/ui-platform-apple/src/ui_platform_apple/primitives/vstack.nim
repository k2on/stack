## vstack(children): a VStack.
import ../swift

proc swift*(props: Props, children: string): string = call("VStack", children)
