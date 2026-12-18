## The SF Symbols names the web draws, each as an SVG of its own (not Apple's artwork): its viewBox and its
## shapes, stroked in the text's color, a line 1.5 of its units wide. A name it doesn't know draws nothing.
import std/strutils

const symbols* = [
  # a window with its sidebar on the leading side: a rounded rectangle, a line, and the sidebar's rows
  ("sidebar.left", "0 0 22 17", "<rect x=\"1\" y=\"1\" width=\"20\" height=\"15\" rx=\"3.5\"/>" &
                                "<path d=\"M8 1v15M3.75 4.75h1.75M3.75 7.25h1.75M3.75 9.75h1.75\"/>"),
  ("chevron.left", "0 0 11 17", "<path d=\"M9.5 1.5 1.5 8.5 9.5 15.5\"/>"),
  ("chevron.right", "0 0 10 17", "<path d=\"M2 1.5 8.5 8.5 2 15.5\"/>")]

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
