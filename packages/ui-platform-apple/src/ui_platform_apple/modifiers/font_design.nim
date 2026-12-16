## .fontDesign(design): SwiftUI's own, inherited by everything inside; a Font.Design, as given or from the model.
import ../swift

proc swift*(props: Props): string = ".fontDesign(" & props.prop("design", ".default") & ")"

const swiftEnum* = (name: "FontDesign", swift: "Font.Design", renamed: @[("sansSerif", "default")])
