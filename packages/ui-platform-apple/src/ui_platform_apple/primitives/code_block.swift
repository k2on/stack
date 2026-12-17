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
            result += run
            i += 5 + n
        }
        return result
    }

    /// A kind's color, light and dark: keyword, string, comment, number, type; none for plain text.
    private static let colors: [Int: (light: UInt32, dark: UInt32)] = [
        1: (0xcf222e, 0xff7b72), 2: (0x0a3069, 0xa5d6ff), 3: (0x6e7781, 0x8b949e), 4: (0x0550ae, 0x79c0ff),
        5: (0x8250df, 0xd2a8ff)]

    private static func color(_ kind: Int) -> Color? {
        guard let c = colors[kind] else { return nil }
        #if canImport(UIKit)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: c.dark) : UIColor(rgb: c.light) })
        #else
        return Color(NSColor(name: nil) {
            $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(rgb: c.dark) : NSColor(rgb: c.light)
        })
        #endif
    }
}
