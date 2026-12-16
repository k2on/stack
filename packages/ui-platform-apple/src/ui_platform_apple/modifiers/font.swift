// Theme fonts by text style, for .font.
// Read into the generated Swift with the .nim of the same name; it reads the theme in use (see themes.swift).

extension Font {
    /// A text style as this theme has it. A face scales with the reader's text size; a size in the system font is
    /// fixed.
    init(style: Font.TextStyle, in theme: ThemeTokens) {
        guard let t = theme.typography[style] else {
            self = .system(style)
            return
        }
        var font: Font = !t.face.isEmpty ? .custom(t.face, size: t.size, relativeTo: style)
            : t.size > 0 ? .system(size: t.size) : .system(style)
        if t.weight > 0 {
            let weights: [Font.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
            font = font.weight(weights[min(max(t.weight / 100, 1), 9) - 1])
        }
        self = font
    }
}

/// The font for a text style in the theme in use (see EnvironmentValues.theme), so a new theme redraws it.
struct ThemeFont: ViewModifier {
    let style: Font.TextStyle
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View { content.font(Font(style: style, in: theme)) }
}

extension View {
    /// The view in the theme's font for the text style.
    func themeFont(_ style: Font.TextStyle) -> some View { modifier(ThemeFont(style: style)) }
}
