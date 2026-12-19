## .screenshot(name): as .accessibilityIdentifier(name), Modifier.testTag, by which the fact server finds the view
## to take its screenshot; with no name, a screenshot of the whole window, nothing: an annotation for the
## screenshot package alone.
import ../kotlin

proc kotlin*(props: Props): Applied =
  if props.given("name"): modifier("testTag(" & props.prop("name") & ")") else: nothing
