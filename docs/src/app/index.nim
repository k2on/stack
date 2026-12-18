import ui

proc page*(): View =
  vstack(alignment = leading, text("Stack"), text("Views as data, drawn natively on each platform."))
    .navigationTitle("Stack")
    .screenshot()
