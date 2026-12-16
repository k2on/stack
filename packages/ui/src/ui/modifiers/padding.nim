## Space around a view, as in SwiftUI: .padding() on every edge by the platform's amount, .padding(12) by 12 points,
## .padding(horizontal), .padding(top, 4). Leading and trailing follow the reading direction.
import ../view

propEnum:
  type Edges* = enum
    horizontal, vertical, top, bottom, leading, trailing

modifier View.padding(edges: Option[Edges], length: Option[int])
