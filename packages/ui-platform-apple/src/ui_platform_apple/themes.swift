// The themes' tokens, and the theme in use in the environment, which colors and fonts read.
// Read into the generated Swift by themes.nim, after the app's Theme.

/// One theme: its colors (0xrrggbb, by ColorRole, nil for the system's) in light and dark mode, its font design
/// (nil for the system's), and the text styles it changes. A theme that is always light or always dark has a
/// colorScheme, so system controls match it.
struct ThemeTokens: Sendable {
    let light: [UInt32?]
    let dark: [UInt32?]
    let colorScheme: ColorScheme?
    let design: Font.Design?
    let typography: [Font.TextStyle: (face: String, size: CGFloat, weight: Int)]
}

extension Theme {
    /// The tokens of the theme with this name, or the default's.
    static func tokens(_ name: String) -> ThemeTokens { all[name] ?? all[defaultName]! }
}

extension EnvironmentValues {
    /// The theme in use, which a view's .theme sets: colors (ThemeColor) and fonts (.themeFont) read it as they
    /// draw, so a new theme redraws what it changes and nothing is rebuilt.
    @Entry var theme: ThemeTokens = Theme.tokens(Theme.defaultName)
}
