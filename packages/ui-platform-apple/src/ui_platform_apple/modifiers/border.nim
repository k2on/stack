## .border(edges): edgeBorder (border.swift), a line on those edges, or all of them.
import ../swift

proc swift*(props: Props): string = ".edgeBorder(" & props.prop("edges", ".all") & ")"
