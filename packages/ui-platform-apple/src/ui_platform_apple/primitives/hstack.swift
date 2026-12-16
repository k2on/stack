extension VerticalAlignment {
    /// An alignment by its name in the model: top or bottom; centered for any other.
    init(named name: String) {
        switch name {
        case "top": self = .top
        case "bottom": self = .bottom
        default: self = .center
        }
    }
}
