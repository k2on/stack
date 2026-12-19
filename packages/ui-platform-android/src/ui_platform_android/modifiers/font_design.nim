## .fontDesign(design): the text's font family, the system's of the design (rounded has none: the default's).
import ../kotlin

proc kotlin*(props: Props): Applied =
  let design = props.prop("design", ".sansSerif")
  inherited("fontFamily", case design.literal
    of "monospaced": "FontFamily.Monospace"
    of "serif": "FontFamily.Serif"
    of "sansSerif", "rounded": "FontFamily.SansSerif"
    else: fromModel(design, "a font design"))
