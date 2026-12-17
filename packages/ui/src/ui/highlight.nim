## Syntax highlighting for a code block, in Nim, so every platform colors code alike, the web as it writes the page:
## code in Nim, HTML or Swift as runs of text, each of a kind, which the platform colors. Simple: keywords, strings,
## comments, numbers and types (a name that starts with a capital; in HTML, an attribute), not a parser.
import std/strutils

type
  TokenKind* = enum
    plain, keyword, str, comment, number, typ
  Token* = tuple[kind: TokenKind, text: string]

const
  nimKeywords = ["addr", "and", "as", "asm", "bind", "block", "break", "case", "cast", "concept", "const",
    "continue", "converter", "defer", "discard", "distinct", "div", "do", "elif", "else", "end", "enum", "except",
    "export", "finally", "for", "from", "func", "if", "import", "in", "include", "interface", "is", "isnot",
    "iterator", "let", "macro", "method", "mixin", "mod", "nil", "not", "notin", "object", "of", "or", "out", "proc",
    "ptr", "raise", "ref", "return", "shl", "shr", "static", "template", "try", "tuple", "type", "using", "var",
    "when", "while", "xor", "yield", "true", "false"]
  swiftKeywords = ["as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer", "do",
    "else", "enum", "extension", "fallthrough", "false", "fileprivate", "for", "func", "guard", "if", "import", "in",
    "init", "inout", "internal", "is", "let", "nil", "open", "operator", "private", "protocol", "public", "repeat",
    "return", "self", "Self", "some", "static", "struct", "subscript", "super", "switch", "throw", "throws", "true",
    "try", "typealias", "var", "where", "while", "any", "async", "await", "@State", "@Binding", "@Environment",
    "@ViewBuilder", "@MainActor", "@Observable"]

proc add(tokens: var seq[Token], kind: TokenKind, text: string) =
  ## The run, joined to the last one if it is of the same kind.
  if text == "": return
  if tokens.len > 0 and tokens[^1].kind == kind: tokens[^1].text.add text
  else: tokens.add (kind, text)

proc until(code: string, i: int, stop: string): int =
  ## Where the text from i ends: after the first stop, or at the end.
  let at = code.find(stop, i)
  if at < 0: code.len else: at + stop.len

proc lineEnd(code: string, i: int): int =
  ## Where the line with i ends: at its line break, or at the end.
  let at = code.find('\n', i)
  if at < 0: code.len else: at

proc quoted(code: string, i: int): int =
  ## Where the string at i, in double quotes, ends: after its closing quote, a backslash escaping the next
  ## character; or at the end of the line.
  var j = i + 1
  while j < code.len and code[j] notin {'"', '\n'}:
    if code[j] == '\\': inc j
    inc j
  min(j + 1, code.len)

proc program(code: string, swift: bool): seq[Token] =
  ## Nim's or Swift's: their comments, strings, numbers and words.
  let keywords = if swift: @swiftKeywords else: @nimKeywords
  var i = 0
  while i < code.len:
    let c = code[i]
    var j = i + 1
    var kind = plain
    if swift and code.continuesWith("//", i): j = code.lineEnd(i); kind = comment
    elif swift and code.continuesWith("/*", i): j = code.until(i, "*/"); kind = comment
    elif not swift and code.continuesWith("#[", i): j = code.until(i, "]#"); kind = comment
    elif not swift and c == '#': j = code.lineEnd(i); kind = comment
    elif code.continuesWith("\"\"\"", i): j = code.until(i + 3, "\"\"\""); kind = str
    elif c == '"': j = code.quoted(i); kind = str
    elif c in Digits:
      while j < code.len and code[j] in HexDigits + {'.', '_', 'x', 'X'}: inc j
      kind = number
    elif c in IdentStartChars or (swift and c == '@'):
      while j < code.len and code[j] in IdentChars: inc j
      let word = code[i ..< j]
      kind = if word in keywords: keyword elif word[0] in {'A'..'Z'}: typ else: plain
    result.add(kind, code[i ..< j])
    i = j

proc markup(code: string): seq[Token] =
  ## HTML's: comments, and tags, their names as keywords, attributes as types and values as strings.
  var i = 0
  while i < code.len:
    if code.continuesWith("<!--", i):
      let j = code.until(i, "-->")
      result.add(comment, code[i ..< j])
      i = j
    elif code[i] == '<' and i + 1 < code.len and code[i + 1] in Letters + {'/', '!'}:
      var j = i + 1
      if code[j] in {'/', '!'}: inc j
      result.add(plain, code[i ..< j])
      i = j
      while j < code.len and code[j] in IdentChars + {'-'}: inc j
      result.add(keyword, code[i ..< j])
      i = j
      while i < code.len and code[i] != '>':
        j = i + 1
        if code[i] in IdentStartChars:
          while j < code.len and code[j] in IdentChars + {'-', ':'}: inc j
          result.add(typ, code[i ..< j])
        elif code[i] in {'"', '\''}:
          let close = code.find(code[i], i + 1)
          j = if close < 0: code.len else: close + 1
          result.add(str, code[i ..< j])
        else: result.add(plain, code[i ..< j])
        i = j
    else:
      let j = code.find('<', i + 1)
      let stop = if j < 0: code.len else: j
      result.add(plain, code[i ..< stop])
      i = stop

proc highlight*(code, language: string): seq[Token] =
  ## The code's runs: nim, html or swift; any other language is one plain run.
  case language
  of "nim": program(code, swift = false)
  of "swift": program(code, swift = true)
  of "html": markup(code)
  else: (if code == "": @[] else: @[(plain, code)])

proc encoded*(tokens: seq[Token]): string =
  ## The runs as bytes, for a platform that colors them outside Nim (the Apple core's core_highlight): each its kind,
  ## a byte, its length, 4 bytes, least significant first, and its text, UTF-8.
  for t in tokens:
    result.add char(ord(t.kind))
    for shift in [0, 8, 16, 24]: result.add char((t.text.len shr shift) and 255)
    result.add t.text
