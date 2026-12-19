import ui

proc index*(): View {.component.} =
  vstack(alignment = leading, text("Stack"), text("Views as data, drawn natively on each platform."))
    .navigationTitle("Stack")
    .screenshot()
