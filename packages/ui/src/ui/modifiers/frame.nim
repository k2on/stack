## A view's size, as in SwiftUI's .frame: for now its largest width, in points, .frame(maxWidth = 600). The view is
## still only as wide as its content, up to that.
import ../view

modifier View.frame(maxWidth: Option[int])
