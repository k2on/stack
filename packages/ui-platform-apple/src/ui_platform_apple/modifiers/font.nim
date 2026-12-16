## .font(style): the theme's font for a text style (Font(style:), in font.swift).
import ../swift

proc swift*(props: Props): string = ".font(" & themed(props.prop("style", ".body"), "Font", "style") & ")"

const swiftEnum* = (name: "TextStyle", swift: "Font.TextStyle", renamed: newSeq[(string, string)]())
