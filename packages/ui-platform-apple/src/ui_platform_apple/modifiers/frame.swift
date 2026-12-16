extension Alignment {
    /// An alignment by its name in the model: topLeading, top, ..., bottomTrailing; centered for any other.
    init(named name: String) {
        switch name {
        case "topLeading": self = .topLeading
        case "top": self = .top
        case "topTrailing": self = .topTrailing
        case "leading": self = .leading
        case "trailing": self = .trailing
        case "bottomLeading": self = .bottomLeading
        case "bottom": self = .bottom
        case "bottomTrailing": self = .bottomTrailing
        default: self = .center
        }
    }
}
