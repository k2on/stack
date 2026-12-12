import stack/ui

proc page*(): View = vstack(text("HStack"), hstack(text("One"), text("Two")))
