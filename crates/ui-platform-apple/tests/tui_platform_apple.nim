## Run with: nim r crates/ui-platform-apple/tests/tui_platform_apple.nim
import std/unittest
import ui, ui_platform_apple

suite "ui_platform_apple":
  let v = vstack(text("a<b>&c"), hstack(text("1"), text("\"2\"\n")))

  test "swiftui":
    check swiftui(v) == "VStack {\nText(\"a<b>&c\")\nHStack {\nText(\"1\")\nText(\"\\\"2\\\"\\n\")\n}\n}"
