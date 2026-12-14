## Run with: nim r crates/ui-platform-web/tests/tui_platform_web.nim
import std/unittest
import ui, ui_platform_web

suite "ui_platform_web":
  let v = vstack(text("a<b>&c"), hstack(text("1"), text("\"2\"\n")))

  test "html":
    check html(v) == "<div style=\"display:flex;flex-direction:column\"><span>a&lt;b&gt;&amp;c</span>" &
      "<div style=\"display:flex;flex-direction:row\"><span>1</span><span>\"2\"\n</span></div></div>"

  test "an unknown kind is an error":
    expect ValueError: discard html(View(kind: "nope"))
