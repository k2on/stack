## Indents rendered HTML to read: an element to a line, with text, and text-level elements holding only text, kept
## on their line.
import std/[sequtils, strutils]

const textTags = ["span", "a", "small", "strong", "em", "b", "i", "code", "p", "h1", "h2", "h3", "h4", "h5", "h6",
                  "option", "pre"]
  ## elements that stay on one line when everything inside them does: a <pre> too, whose spaces and line breaks show
const voidTags = ["input", "br", "hr", "img", "meta", "link", "source", "wbr", "area", "col", "embed", "track"]
  ## elements with no end tag and nothing inside

type Node = object
  tag: string    ## "" for text
  open: string   ## the start tag as written, or the text
  kids: seq[Node]
  void: bool     ## an element with no end tag: <input>

proc parse(html: string, i: var int, tag: string): seq[Node] =
  ## The nodes up to </tag>, from HTML as views render it: escaped text and balanced tags.
  while i < html.len:
    if html[i] != '<':
      let j = html.find('<', i)
      let stop = if j < 0: html.len else: j
      result.add Node(open: html[i ..< stop])
      i = stop
    elif html.continuesWith("</", i):
      i = html.find('>', i) + 1
      return
    else:
      var j = i + 1
      var quote = '\0'
      while j < html.len and (html[j] != '>' or quote != '\0'):
        if html[j] == '"' and quote == '\0': quote = '"'
        elif html[j] == quote: quote = '\0'
        inc j
      let open = html[i .. j]
      var name = ""
      for c in open[1 .. ^1]:
        if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
        else: break
      i = j + 1
      # a void element, or one closed in its own tag (<path d="..."/>, an SVG's)
      if name.toLowerAscii in voidTags or open.endsWith("/>"):
        result.add Node(tag: name, open: open, kids: @[], void: true)
      else: result.add Node(tag: name, open: open, kids: parse(html, i, name))

proc isInline(n: Node): bool =
  ## Text, an element with only text inside, or a text-level element with only inline things inside.
  n.tag == "" or n.void or n.kids.allIt(it.tag == "") or (n.tag in textTags and n.kids.allIt(it.isInline))

proc isBlock(n: Node): bool = not n.isInline

proc format(n: Node, depth: int): string =
  let pad = "  ".repeat(depth)
  if n.tag == "" or n.void: return pad & n.open
  if not n.isBlock:
    result = pad & n.open
    for k in n.kids: result.add format(k, 0)
    return result & "</" & n.tag & ">"
  result = pad & n.open & "\n"
  for k in n.kids: result.add format(k, depth + 1) & "\n"
  result.add pad & "</" & n.tag & ">"

proc pretty*(html: string, depth = 0): string =
  ## The HTML indented, an element to a line, with text and elements inside text kept on their line.
  var i = 0
  parse(html, i, "").mapIt(format(it, depth)).join("\n")
