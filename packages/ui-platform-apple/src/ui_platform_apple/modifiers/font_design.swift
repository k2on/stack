// Font designs by name, for .fontDesign with a model value.
// Read into the generated Swift by font_design.nim.

extension Font.Design {
    /// A font design from its name in a model.
    static func stack(named design: String) -> Font.Design {
        switch design {
        case "rounded": return .rounded
        case "serif": return .serif
        case "monospaced": return .monospaced
        default: return .default
        }
    }
}
