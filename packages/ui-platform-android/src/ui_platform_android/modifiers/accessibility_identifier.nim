## .accessibilityIdentifier(identifier): Modifier.testTag, by which tests, and the fact server's screenshots, find
## the view.
import ../kotlin

proc kotlin*(props: Props): Applied = modifier("testTag(" & props.prop("identifier") & ")")
