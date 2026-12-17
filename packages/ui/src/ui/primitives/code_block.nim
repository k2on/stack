## Code, in a monospaced font, its lines as they are, on a faint tint, padded and as wide as it can be, colored by
## its language: nim, html or swift, highlighted in Nim (see ui/highlight), the same on every platform; any other
## language is plain.
import ../view

primitive codeBlock(code: string, language: string)

runnableExamples:
  import ui
  let view = codeBlock("let greeting = \"Hello\"  # a string", "nim")
