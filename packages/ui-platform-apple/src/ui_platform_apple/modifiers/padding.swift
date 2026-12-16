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

/// A length from the model, in points ("infinity" too), or nil when it has none: for padding, SwiftUI's usual
/// amount; for a frame, no limit; for a stack's spacing, the usual.
func points(_ length: String) -> CGFloat? { Double(length).map { CGFloat($0) } }
func points(_ length: Int) -> CGFloat? { CGFloat(length) }
