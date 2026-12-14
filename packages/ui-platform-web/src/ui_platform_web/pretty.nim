## Indents rendered HTML to read: an element to a line, with text and elements inside text kept on their line.
import std/[sequtils, strutils]

const blockTags = ["html", "head", "body", "main", "div", "section", "nav", "header", "footer", "ul", "ol"]

type Node = object
  tag: string    ## "" for text
  open: string   ## the start tag as written, or the text
  kids: seq[Node]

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
      result.add Node(tag: name, open: open, kids: parse(html, i, name))

proc isBlock(n: Node): bool = (n.tag in blockTags and n.kids.len > 0) or n.kids.anyIt(it.isBlock)

proc format(n: Node, depth: int): string =
  let pad = "  ".repeat(depth)
  if n.tag == "": return pad & n.open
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
