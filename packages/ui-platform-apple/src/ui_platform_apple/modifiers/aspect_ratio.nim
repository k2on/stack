## .aspectRatio(width, height): SwiftUI's own, as a CGSize, fitting.
import ../swift

proc swift*(props: Props): string =
  ".aspectRatio(CGSize(width: " & props.prop("width") & ", height: " & props.prop("height") & "), contentMode: .fit)"
