## The themes as Swift: every one compiled in, by name, with the theme in use that colors and fonts read.
import std/[sequtils, strutils]
import ui
import swift

const themesSupport* = staticRead("themes.swift")
  ## ThemeTokens, and the theme in use, which the modifiers' Swift reads.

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
    "[" & toSeq(ColorRole).mapIt(if p.colorOf(it) == "": "nil" else: "0x" & toHex(rgb(p.colorOf(it)), 6)).join(", ") & "]"
  var typography: seq[string]
  for style in TextStyle:
    if t.tokens.typography.anyIt(it[0] == style):
      let tok = t.typeToken(style)
      let size = if tok.size > 0: tok.size elif tok.face != "": pointSize(style) else: 0
      typography.add "." & $style & ": (face: " & swiftString(tok.face) & ", size: " & $size & ", weight: " &
        $tok.weight & ")"
  "ThemeTokens(\n" &
    "            light: " & colors(t.tokens.light) & ",\n" &
    "            dark: " & colors(t.tokens.dark) & ",\n" &
    "            colorScheme: " & (if t.followsSystem: "nil" elif t.isDark: ".dark" else: ".light") & ",\n" &
    "            design: " & (if t.tokens.design.isSome: swiftDesign(t.tokens.design.get) else: "nil") & ",\n" &
    "            typography: [" & (if typography.len == 0: ":" else: typography.join(", ")) & "])"

proc swiftTheme*(themes: Themes): string =
  ## The themes as Swift: every one is compiled in, by name.
  check(themes)
  result = "/// The app's themes, by name.\nenum Theme {\n" &
    "    static let defaultName = " & swiftString(themes.default.name) & "\n" &
    "    static let all: [String: ThemeTokens] = [\n"
  result.add all(themes).mapIt("        " & swiftString(it.name) & ": " & swiftTokens(it)).join(",\n")
  result.add "\n    ]\n}\n"
