// Theme fonts by text style, for .font.
// Read into the generated Swift with the .nim of the same name; it reads the theme in use (see themes.swift).

extension Font {
    /// A text style as the theme has it. A face scales with the reader's text size; a size in the system font is
    /// fixed.
    init(style: Font.TextStyle) {
        guard let t = Theme.current.typography[style] else {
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

    /// A text style from its name in a model.
    init(styleNamed name: String) {
        let styles: [String: Font.TextStyle] = [
            "largeTitle": .largeTitle, "title": .title, "title2": .title2, "title3": .title3, "headline": .headline,
            "subheadline": .subheadline, "callout": .callout, "footnote": .footnote, "caption": .caption,
            "caption2": .caption2]
        self.init(style: styles[name] ?? .body)
    }
}
