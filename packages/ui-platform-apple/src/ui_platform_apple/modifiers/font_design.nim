## .fontDesign(design): SwiftUI's own, inherited by everything inside; a design from the model by name
## (Font.Design(named:), in font_design.swift).
import std/strutils
import ../swift

proc swift*(props: Props): string =
  let design = props.prop("design", ".sansSerif")
  ".fontDesign(" & (if design == ".sansSerif": ".default" elif design.startsWith("."): design
                    else: "Font.Design(named: " & design & ")") & ")"
