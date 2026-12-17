/// A code block: the code, monospaced, its runs colored as the core's highlighter (ui's highlight, through
/// core_highlight) finds them, so as on the web; the colors are the standard theme's, in light and dark.
struct CodeBlock: View {
    let code: String
    let language: String

    var body: some View {
        Text(CodeBlock.highlighted(code, language)).font(.system(.body, design: .monospaced))
    }

    /// The code's runs, each colored by its kind: core_highlight's bytes, a run its kind, its length (4 bytes, least
    /// significant first) and its text.
    static func highlighted(_ code: String, _ language: String) -> AttributedString {
        var len = 0
        let utf8 = Array(code.utf8)
        let bytes = utf8.withUnsafeBufferPointer { core_highlight($0.baseAddress, $0.count, language, &len) }
        let runs = UnsafeRawBufferPointer(start: bytes, count: len)
        var result = AttributedString()
        var i = 0
        while i + 5 <= len {
            let kind = Int(runs[i])
            let n = Int(runs[i + 1]) | Int(runs[i + 2]) << 8 | Int(runs[i + 3]) << 16 | Int(runs[i + 4]) << 24
            var run = AttributedString(String(decoding: runs[(i + 5) ..< (i + 5 + n)], as: UTF8.self))
            if let color = color(kind) { run.foregroundColor = color }
            if let background = background(kind) { run.backgroundColor = background }
            result += run
            i += 5 + n
        }
        return result
    }

    /// A kind's color, light and dark, and its background in light, if it has one: constant, comment, definition,
    /// punctuation; none for plain text. After Tonsky's Alabaster, but comments red, and in light on a tint.
    private static let colors: [Int: (light: UInt32, dark: UInt32, background: UInt32?)] = [
        1: (0x448c27, 0x95cb82, nil), 2: (0xb3261e, 0xff7b72, 0xfdecea), 3: (0x325cc0, 0x71ade7, nil),
        4: (0x777777, 0x8b949e, nil)]

    private static func color(_ kind: Int) -> Color? {
        guard let c = colors[kind] else { return nil }
        return adaptive(c.light, c.dark)
    }

    private static func background(_ kind: Int) -> Color? {
        guard let light = colors[kind]?.background else { return nil }
        return adaptive(light, nil)
    }

    /// A color in light mode and another, or none, in dark.
    private static func adaptive(_ light: UInt32, _ dark: UInt32?) -> Color {
        #if canImport(UIKit)
        return Color(UIColor {
            $0.userInterfaceStyle == .dark ? dark.map { UIColor(rgb: $0) } ?? .clear : UIColor(rgb: light)
        })
        #else
        return Color(NSColor(name: nil) {
            $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark.map { NSColor(rgb: $0) } ?? .clear : NSColor(rgb: light)
        })
        #endif
    }
}
