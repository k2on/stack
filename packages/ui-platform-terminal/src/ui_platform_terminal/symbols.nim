## The SF Symbols names a terminal draws, each as a character or two that read as it, in the text's color. A name
## it doesn't know draws nothing, as on the web.
const symbols* = [
  ("sidebar.left", "◧"),
  ("chevron.left", "‹"),
  ("chevron.right", "›"),
  ("chevron.down", "▾"),
  ("chevron.left.forwardslash.chevron.right", "</>"),
  ("globe", "⊕"),
  ("terminal", ">_"),
  ("checkmark", "✓")]

proc symbol*(name: string): string =
  ## The symbol's characters, or "" for a name the terminal doesn't draw.
  for (n, s) in symbols:
    if n == name: return s
