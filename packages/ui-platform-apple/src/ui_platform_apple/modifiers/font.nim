## .font(style): the theme's font for a text style (.themeFont, in font.swift).
import ../swift

proc swift*(props: Props): string = ".themeFont(" & props.prop("style", ".body") & ")"

const swiftEnum* = (name: "TextStyle", swift: "Font.TextStyle", renamed: newSeq[(string, string)]())
