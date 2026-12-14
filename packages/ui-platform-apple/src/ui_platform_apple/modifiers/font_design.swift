// Font designs by name, for .fontDesign with a model value.
// Read into the generated Swift with the .nim of the same name.

extension Font.Design {
    /// A font design from its name in a model.
    init(named name: String) {
        switch name {
        case "rounded": self = .rounded
        case "serif": self = .serif
        case "monospaced": self = .monospaced
        default: self = .default
        }
    }
}
