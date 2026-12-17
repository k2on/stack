## A view sized to a ratio, as SwiftUI's .aspectRatio(CGSize(width:height:), contentMode: .fit): as large as fits
## its room at width:height, so boxes of every size are the same shape.
##   preview.frame(maxWidth = infinity, maxHeight = infinity).aspectRatio(16, 9)
import ../view

modifier View.aspectRatio(width: int, height: int)
