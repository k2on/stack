## .fontDesign(design): SwiftUI's own, inherited by everything inside.
import std/[options, strutils]
import ../swift

proc fontDesignSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "fontDesign": return none(string)
  let design = props.prop("design").get(".sansSerif")
  some(".fontDesign(" & (if design == ".sansSerif": ".default" elif design.startsWith("."): design
                         else: "Font.Design.stack(named: " & design & ")") & ")")

const fontDesignSupport* = staticRead("font_design.swift")
  ## Font.Design.stack, for a design from the model.
