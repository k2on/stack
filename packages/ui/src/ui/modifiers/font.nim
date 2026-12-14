## The font of text, by style: text("Docs").font(largeTitle). It goes only on Text, which the compiler checks,
## and the styles scale with the reader's text size.
import ../view

propEnum:
  type TextStyle* = enum
    largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2

modifier Text.font(style: TextStyle)
