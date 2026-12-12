import stack/ui

proc page*(): View = vstack(text("VStack"), vstack(text("One"), text("Two")))
