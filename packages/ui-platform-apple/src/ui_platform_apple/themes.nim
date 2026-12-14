## The themes as Swift: every one compiled in, by name, with the theme in use that colors and fonts read.
import std/[sequtils, strutils]
import ui
import swift

const themesSupport* = """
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
"""
  ## StackTokens, and the theme in use, which the modifiers' Swift reads.

proc swiftDesign(d: FontDesign): string =
  case d
  of sansSerif: ".default"
  else: "." & $d

proc pointSize(style: TextStyle): int =
  ## Apple's default size for a style, for a face given no size.
  case style
  of largeTitle: 34
  of title: 28
  of title2: 22
  of title3: 20
  of headline, body: 17
  of subheadline: 15
  of callout: 16
  of footnote: 13
  of caption: 12
  of caption2: 11

proc swiftTokens(t: Theme): string =
  proc colors(p: Palette): string =
    "[" & toSeq(ColorRole).mapIt("0x" & toHex(rgb(p.colorOf(it)), 6)).join(", ") & "]"
  var typography: seq[string]
  for style in TextStyle:
    if t.typography.anyIt(it[0] == style):
      let tok = t.typeToken(style)
      let size = if tok.size > 0: tok.size elif tok.face != "": pointSize(style) else: 0
      typography.add "." & $style & ": (face: " & swiftString(tok.face) & ", size: " & $size & ", weight: " &
        $tok.weight & ")"
  "StackTokens(\n" &
    "            light: " & colors(t.light) & ",\n" &
    "            dark: " & colors(t.dark) & ",\n" &
    "            colorScheme: " & (if t.adapts: "nil" elif t.isDark: ".dark" else: ".light") & ",\n" &
    "            design: " & swiftDesign(t.design) & ",\n" &
    "            typography: [" & (if typography.len == 0: ":" else: typography.join(", ")) & "])"

proc swiftTheme*(themes: Themes): string =
  ## The themes as Swift: every one is compiled in, by name.
  check(themes)
  result = "/// The app's themes, by name.\nenum StackTheme {\n" &
    "    static let defaultName = " & swiftString(themes.default.name) & "\n" &
    "    static let all: [String: StackTokens] = [\n"
  result.add all(themes).mapIt("        " & swiftString(it.name) & ": " & swiftTokens(it)).join(",\n")
  result.add "\n    ]\n}\n"
