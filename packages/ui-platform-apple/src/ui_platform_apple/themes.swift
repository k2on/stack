// The themes' tokens and the theme in use, which colors and fonts read.
// Read into the generated Swift by themes.nim, after the app's Theme.

/// One theme: its colors (0xrrggbb, by ColorRole) in light and dark mode, its font design, and the text styles it
/// changes. A theme that doesn't adapt has a colorScheme, so system controls match it.
struct ThemeTokens: Sendable {
    let light: [UInt32]
    let dark: [UInt32]
    let colorScheme: ColorScheme?
    let design: Font.Design
    let typography: [Font.TextStyle: (face: String, size: CGFloat, weight: Int)]
}

extension Theme {
    /// The theme in use, which colors and fonts read as they resolve. A view's .theme sets it.
    nonisolated(unsafe) private(set) static var current = all[defaultName]!

    fileprivate static func use(_ name: String) -> ThemeTokens {
        current = all[name] ?? all[defaultName]!
        return current
    }
}
