## A switch between on and off, like SwiftUI's Toggle. It is on when `value`, from the app's state, is `on`;
## `selection` names what switching it sets, to `on` or `off` ("true" and "false" unless it says).
import ../view

primitive toggle(label: View, selection: Option[string], value: Option[string], on: Option[string],
                 off: Option[string])

runnableExamples:
  import ui
  let view = toggle(text("Wi-Fi"))
