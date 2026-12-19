## The SF Symbols names the web draws, each as an SVG of its own (not Apple's artwork): its viewBox and its
## shapes, stroked in the text's color, a line 1.5 of its units wide, or filled with it where a shape says so. A
## name it doesn't know draws nothing.
import std/strutils

const symbols* = [
  # a window with its sidebar on the leading side: a rounded rectangle, a line, and the sidebar's rows
  ("sidebar.left", "0 0 22 17", "<rect x=\"1\" y=\"1\" width=\"20\" height=\"15\" rx=\"3.5\"/>" &
                                "<path d=\"M8 1v15M3.75 4.75h1.75M3.75 7.25h1.75M3.75 9.75h1.75\"/>"),
  ("chevron.left", "0 0 11 17", "<path d=\"M9.5 1.5 1.5 8.5 9.5 15.5\"/>"),
  ("chevron.right", "0 0 10 17", "<path d=\"M2 1.5 8.5 8.5 2 15.5\"/>"),
  # code: angle brackets with a slash between them
  ("chevron.left.forwardslash.chevron.right", "0 0 22 17",
    "<path d=\"M6 3.5 1.5 8.5 6 13.5M16 3.5l4.5 5-4.5 5M12.75 1.75l-3.5 13.5\"/>"),
  # a terminal: a window with a prompt in it, a chevron and a cursor
  ("terminal", "0 0 22 17", "<rect x=\"1\" y=\"1\" width=\"20\" height=\"15\" rx=\"3.5\"/>" &
                            "<path d=\"M5.5 5.5 8.5 8.5 5.5 11.5M10.5 11.5h5\"/>"),
  # a globe: its outline, a meridian, the equator and two parallels
  ("globe", "0 0 18 18", "<circle cx=\"9\" cy=\"9\" r=\"7.75\"/><ellipse cx=\"9\" cy=\"9\" rx=\"3.25\" ry=\"7.75\"/>" &
                         "<path d=\"M1.25 9h15.5M2.5 5.25h13M2.5 12.75h13\"/>"),
  # an apple: its body, with a bite out of its trailing side, and its leaf, filled, as Apple's symbol is
  ("apple.logo", "0 0 16 19",
    "<path d=\"M8 5.5C6.8 5.5 5.9 4.9 4.6 4.9 2.6 4.9 1 6.6 1 9.4 1 13 3.4 17.6 5.3 17.6 6.3 17.6 6.8 17 8 17 " &
    "9.2 17 9.6 17.6 10.7 17.6 12.3 17.6 13.8 15.1 14.5 13.4 13.1 12.8 12.2 11.5 12.2 10 12.2 8.6 13 7.5 14.1 6.8 " &
    "13.3 5.6 12 4.9 10.8 4.9 9.7 4.9 9 5.5 8 5.5ZM8.2 4.2C8.2 2.6 9.4 1.2 11 1 11.1 2.7 9.8 4.1 8.2 4.2Z\" fill=\"currentColor\" stroke=\"none\"/>"),
  # Android's robot's head: its antennae, its eyes cut out, filled, as Material's symbol is
  ("android", "0 0 24 24",
    "<path d=\"M17.6 9.48l1.84-3.18c.16-.31.04-.69-.26-.85-.29-.15-.65-.06-.83.22l-1.88 3.24c-2.86-1.21-6.08-1.21-8.94 0" &
    "L5.65 5.67c-.19-.29-.58-.38-.87-.2-.28.18-.37.54-.22.83L6.4 9.48C3.3 11.25 1.28 14.44 1 18h22c-.28-3.56-2.3-6.75-5.4-8.52Z" &
    "M7 15.25a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5Zm10 0a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5Z\" " &
    "fill=\"currentColor\" fill-rule=\"evenodd\" stroke=\"none\"/>")]

proc symbol*(name: string): tuple[viewBox, shapes: string] =
  ## The symbol's viewBox and shapes, or "" for a name the web doesn't draw.
  for (n, box, shapes) in symbols:
    if n == name: return (box, shapes)

proc svg*(name: string, attributes = ""): string =
  ## The symbol as an inline <svg>, its stroke the text's color (currentColor), with the attributes given.
  let (box, shapes) = symbol(name)
  if box == "": return ""
  "<svg viewBox=\"" & box & "\"" & attributes & " fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\" " &
    "stroke-linecap=\"round\" stroke-linejoin=\"round\">" & shapes & "</svg>"

proc dataUrl*(name: string): string =
  ## The symbol as a CSS url(), its stroke black, for a mask that paints it in another color.
  let (box, shapes) = symbol(name)
  "url(\"data:image/svg+xml," & ("<svg xmlns='http://www.w3.org/2000/svg' viewBox='" & box & "' fill='none' " &
    "stroke='black' stroke-width='1.5' stroke-linecap='round' stroke-linejoin='round'>" &
    shapes.replace("\"", "'") & "</svg>").multiReplace(("<", "%3C"), (">", "%3E"), ("#", "%23")) & "\")"
