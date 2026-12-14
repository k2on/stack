// The themes' tokens and the theme in use, which colors and fonts read.
// Read into the generated Swift by themes.nim, after the app's StackTheme.

/// One theme: its colors (0xrrggbb, by StackColor) in light and dark mode, its font design, and the text styles
/// it changes. A theme that doesn't adapt has a colorScheme, so system controls match it.
struct StackTokens: Sendable {
    let light: [UInt32]
    let dark: [UInt32]
    let colorScheme: ColorScheme?
    let design: Font.Design
    let typography: [Font.TextStyle: (face: String, size: CGFloat, weight: Int)]
}

extension StackTheme {
    /// The theme in use, which colors and fonts read as they resolve. StackThemeRoot sets it.
    nonisolated(unsafe) private(set) static var current = all[defaultName]!

    fileprivate static func use(_ name: String) -> StackTokens {
        current = all[name] ?? all[defaultName]!
        return current
    }
}
