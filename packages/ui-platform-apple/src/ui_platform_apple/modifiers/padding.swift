extension Edge.Set {
    /// The edges a padding names (horizontal, top, ...); all of them for any other name.
    init(named name: String) {
        switch name {
        case "horizontal": self = .horizontal
        case "vertical": self = .vertical
        case "top": self = .top
        case "bottom": self = .bottom
        case "leading": self = .leading
        case "trailing": self = .trailing
        default: self = .all
        }
    }
}

/// A padding's length from the model, or nil, SwiftUI's usual amount, when it has none.
func paddingLength(_ length: String) -> CGFloat? { Double(length).map { CGFloat($0) } }
func paddingLength(_ length: Int) -> CGFloat? { CGFloat(length) }
