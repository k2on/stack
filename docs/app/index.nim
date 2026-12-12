import stack/[router, ui]
import ../routes

proc page*(): View =
  vstack(
    link(Route.text, text("Text")),
    link(Route.vstack, text("VStack")),
    link(Route.hstack, text("HStack")))
