## .fontDesign(design): SwiftUI's own, inherited by everything inside.
import std/[options, strutils]
import ../swift

proc fontDesignSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "fontDesign": return none(string)
  let design = props.prop("design").get(".sansSerif")
  some(".fontDesign(" & (if design == ".sansSerif": ".default" elif design.startsWith("."): design
                         else: "Font.Design.stack(named: " & design & ")") & ")")

const fontDesignSupport* = """
extension Font.Design {
    /// A font design from its name in a model.
    static func stack(named design: String) -> Font.Design {
        switch design {
        case "rounded": return .rounded
        case "serif": return .serif
        case "monospaced": return .monospaced
        default: return .default
        }
    }
}
"""
  ## Font.Design.stack, for a design from the model.
