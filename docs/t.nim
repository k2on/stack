import ui
let v = vstack(alignment = leading, spacing = 0, text("a"), hstack(alignment = top, text("b")).frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading).padding(leading, 4).fixedSize().buttonStyle(borderless))
echo v
echo text("x").frame(700, alignment = leading)
