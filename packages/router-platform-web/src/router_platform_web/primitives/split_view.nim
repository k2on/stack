## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view. Its columns shown are
## the data's (router/sidebarVisibility), and a toggle at the sidebar's trailing end, where a Mac has its button,
## collapses it or shows it: ui's toggle in the button style, which CSS follows, so it works without JavaScript too.
## The sidebar slides out whole as it collapses, and the button and the page follow it in. With a toolbar on the page
## (the detail column's, as in SwiftUI), the toolbar's bar is beside the button, as in a Mac's title bar.
import data, ui, ui_platform_web, router

proc html*(source: string, db: Db): Rule =
  ("splitView", Html(proc (view: View, render: Render): string =
    # a toggle that collapses the sidebar, as ui draws any, then the sidebar and the page. CSS follows the toggle,
    # so it works without the app too; with it, the toggle sets the columns shown in the data.
    let collapse = toggle(text("📑"), selection = toProp(sidebarVisibility), value = columns(db), on = "detailOnly",
                          off = "all").toggleStyle(ToggleStyle.button)
    element("div", view, render(collapse) & "<div class=\"sidebarColumn\">" & render(view.children[0]) &
      "</div><div class=\"detail\">" &
      render(view.children[1]) & "</div>", "splitView")))

proc css*(): ClassCss = @[
  # three columns: the sidebar, the button's (--toggle-area), the page. The page starts after the sidebar, below the
  # button's row, so with the sidebar collapsed it has the whole width.
  ("$", @["display: grid", "grid-template-columns: auto var(--toggle-area, 3.5rem) 1fr", "grid-template-rows: auto 1fr",
          "align-self: stretch", "flex-grow: 1", "min-height: 0"]),
  # the toggle: over the sidebar's trailing end while it's shown, as a Mac's, and at the leading end once it's
  # collapsed, sliding between the two with it
  ("$ > :first-child", @["grid-column: 2", "grid-row: 1", "justify-self: center", "align-self: center",
                         "margin-block: 0.5rem", "translate: calc(-1 * var(--toggle-area, 3.5rem)) 0",
                         "transition: translate 0.25s ease"]),
  ("$:has(> :first-child :checked) > :first-child", @["translate: 0 0"]),
  # the sidebar, its rows' width: collapsing takes its column from its width to none (a 0fr track, which eases
  # between the two) as it slides out whole, so the page follows it in step and nothing in it is squeezed
  ("$ > .sidebarColumn", @["grid-column: 1", "grid-row: 2", "display: grid", "grid-template-columns: minmax(0, 1fr)",
                           "overflow: hidden", "transition: grid-template-columns 0.25s ease"]),
  # its own layer always, not only while it slides: a browser draws an animated layer's text where it is to the
  # fraction of a pixel and the page's on the pixel, so the rows would settle by a pixel as the slide ends (Firefox)
  ("$ > .sidebarColumn > *", @["width: max-content", "will-change: translate, opacity",
                               "transition: translate 0.25s ease, opacity 0.25s ease"]),
  ("$:has(> :first-child :checked) > .sidebarColumn", @["grid-template-columns: minmax(0, 0fr)"]),
  ("$:has(> :first-child :checked) > .sidebarColumn > *", @["translate: -100% 0", "opacity: 0", "visibility: hidden",
      "transition: translate 0.25s ease, opacity 0.25s ease, visibility 0s 0.25s"]),
  ("$ > .detail", @["grid-column: 2 / -1", "grid-row: 2", "min-width: 0", "display: flex",
                    "flex-direction: column", "align-items: center", "justify-content: center"]),
  ("$ > .detail > [class*='frame-winfinity']", @["width: 100%"]),
  ("$ > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"]),
  # a toolbar on the page, as SwiftUI puts one on a column: the page goes up to the button's row, so the toolbar's
  # bar is beside the button, as in a Mac's title bar, and after it once the sidebar is collapsed
  ("$ > .detail:has(> .toolbar)", @["grid-row: 1 / span 2", "justify-content: flex-start"]),
  ("$ > .detail > .toolbar", @["width: 100%"]),
  ("$ > .detail > .toolbar > .toolbarItems", @["padding-left: 0", "transition: padding-left 0.25s ease"]),
  ("$:has(> :first-child :checked) > .detail > .toolbar > .toolbarItems", @["padding-left: var(--toggle-area, 3.5rem)"])]
