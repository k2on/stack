## A line around a view, in the platform's separator color: .border() on every edge, .border(top) on one, or on
## two (horizontal, vertical), as padding's edges. Inside the view's bounds, so it takes no room.
import ../view, padding
export Edges

modifier View.border(edges: Option[Edges])
