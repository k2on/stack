## .font(style): the theme's font for a text style, .font(Font.stack(.title)).
import std/options
import ../swift

proc fontSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "font": return none(string)
  some(".font(" & themed(props.prop("style").get(".body"), "Font") & ")")

const fontSupport* = """
extension Font {
    /// A text style as the theme has it. A face scales with the reader's text size; a size in the system font is
    /// fixed.
    static func stack(_ style: Font.TextStyle) -> Font {
        guard let t = StackTheme.current.typography[style] else { return .system(style) }
        var font: Font = !t.face.isEmpty ? .custom(t.face, size: t.size, relativeTo: style)
            : t.size > 0 ? .system(size: t.size) : .system(style)
        if t.weight > 0 {
            let weights: [Font.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
            font = font.weight(weights[min(max(t.weight / 100, 1), 9) - 1])
        }
        return font
    }

    /// A text style from its name in a model.
    static func stack(named style: String) -> Font {
        let styles: [String: Font.TextStyle] = [
            "largeTitle": .largeTitle, "title": .title, "title2": .title2, "title3": .title3, "headline": .headline,
            "subheadline": .subheadline, "callout": .callout, "footnote": .footnote, "caption": .caption,
            "caption2": .caption2]
        return stack(styles[style] ?? .body)
    }
}
"""
  ## Font.stack, which reads the theme in use.
