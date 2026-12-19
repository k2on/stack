## Syntax highlighting for a code block, in Nim, so every platform colors code alike, the web as it writes the page:
## code in Nim, HTML, Swift or Kotlin as runs of text, each of a kind, which the platform colors. After Tonsky's "everyone
## is getting syntax highlighting wrong": few kinds, so each stands out, and none for what most code is, keywords,
## names and calls. Constants (strings and numbers), comments, the names definitions introduce, and punctuation,
## to dim. A lexer, not a parser: a definition is the name after a keyword that defines one.
import std/strutils

type
  TokenKind* = enum
    plain, constant, comment, definition, punctuation
  Token* = tuple[kind: TokenKind, text: string]

const
  nimDefining = ["proc", "func", "method", "iterator", "template", "macro", "converter", "type", "let", "var",
                 "const"]
  swiftDefining = ["func", "struct", "class", "enum", "protocol", "let", "var", "typealias"]
  kotlinDefining = ["fun", "class", "object", "interface", "val", "var", "typealias"]
  marks = {'(', ')', '[', ']', '{', '}', ',', ';', ':', '.', '='}
    ## punctuation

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

proc definer(word, language: string): bool =
  ## Whether the word defines a name, the next one. (A proc, not a seq chosen by an if: nim js compiles
  ## `if swift: @swiftDefining else: @nimDefining` to undefined.)
  case language
  of "swift": word in swiftDefining
  of "kotlin": word in kotlinDefining
  else: word in nimDefining

proc program(code, language: string): seq[Token] =
  ## Nim's, Swift's or Kotlin's: their comments, strings, numbers, definitions and punctuation. Swift and Kotlin
  ## write comments as C does.
  let cLike = language != "nim"
  var defines = false  # the last word defines a name, the next one
  var i = 0
  while i < code.len:
    let c = code[i]
    var j = i + 1
    var kind = plain
    if cLike and code.continuesWith("//", i): j = code.lineEnd(i); kind = comment
    elif cLike and code.continuesWith("/*", i): j = code.until(i, "*/"); kind = comment
    elif not cLike and code.continuesWith("#[", i): j = code.until(i, "]#"); kind = comment
    elif not cLike and c == '#': j = code.lineEnd(i); kind = comment
    elif code.continuesWith("\"\"\"", i): j = code.until(i + 3, "\"\"\""); kind = constant
    elif c == '"': j = code.quoted(i); kind = constant
    elif c in Digits:
      while j < code.len and code[j] in HexDigits + {'.', '_', 'x', 'X'}: inc j
      kind = constant
    elif c in IdentStartChars:
      while j < code.len and code[j] in IdentChars: inc j
      let word = code[i ..< j]
      if defines: kind = definition
      defines = definer(word, language)
    elif c in marks: kind = punctuation
    result.add(kind, code[i ..< j])
    i = j

proc markup(code: string): seq[Token] =
  ## HTML's: comments, attribute values as constants, and a tag's brackets, slash and equals signs as punctuation.
  var i = 0
  while i < code.len:
    if code.continuesWith("<!--", i):
      let j = code.until(i, "-->")
      result.add(comment, code[i ..< j])
      i = j
    elif code[i] == '<' and i + 1 < code.len and code[i + 1] in Letters + {'/', '!'}:
      var j = i + 1
      if code[j] in {'/', '!'}: inc j
      result.add(punctuation, code[i ..< j])
      i = j
      while i < code.len and code[i] != '>':
        j = i + 1
        if code[i] in {'"', '\''}:
          let close = code.find(code[i], i + 1)
          j = if close < 0: code.len else: close + 1
          result.add(constant, code[i ..< j])
        elif code[i] in {'=', '/'}: result.add(punctuation, code[i ..< j])
        else: result.add(plain, code[i ..< j])
        i = j
      if i < code.len:
        result.add(punctuation, ">")
        inc i
    else:
      let j = code.find('<', i + 1)
      let stop = if j < 0: code.len else: j
      result.add(plain, code[i ..< stop])
      i = stop

proc highlight*(code, language: string): seq[Token] =
  ## The code's runs: nim, html, swift or kotlin; any other language is one plain run.
  case language
  of "nim", "swift", "kotlin": program(code, language)
  of "html": markup(code)
  else: (if code == "": @[] else: @[(plain, code)])

proc encoded*(tokens: seq[Token]): string =
  ## The runs as bytes, for a platform that colors them outside Nim (the Apple core's core_highlight): each its kind,
  ## a byte, its length, 4 bytes, least significant first, and its text, UTF-8.
  for t in tokens:
    result.add char(ord(t.kind))
    for shift in [0, 8, 16, 24]: result.add char((t.text.len shr shift) and 255)
    result.add t.text
