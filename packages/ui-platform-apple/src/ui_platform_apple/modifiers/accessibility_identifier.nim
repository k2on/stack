## .accessibilityIdentifier(identifier), as .identified (see accessibility_identifier.swift): SwiftUI's own, and in a
## debug build the view's frame, for the fact server to take its screenshot.
import ../swift

proc swift*(props: Props): string = ".identified(" & props.prop("identifier") & ")"
