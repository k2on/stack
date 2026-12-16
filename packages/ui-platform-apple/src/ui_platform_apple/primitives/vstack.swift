extension HorizontalAlignment {
    /// An alignment by its name in the model: leading or trailing; centered for any other.
    init(named name: String) {
        switch name {
        case "leading": self = .leading
        case "trailing": self = .trailing
        default: self = .center
        }
    }
}
