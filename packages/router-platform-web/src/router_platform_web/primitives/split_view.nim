## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view. Its columns shown are
## the data's (router/sidebarVisibility), and a toggle at the sidebar's trailing end, where a Mac has its button,
## collapses it or shows it: ui's toggle in the button style, which CSS follows, so it works without JavaScript too.
## The sidebar slides out whole as it collapses, and the button and the page follow it in. With a toolbar on the page
## (the detail column's, as in SwiftUI), the toolbar's bar is beside the button, as in a Mac's title bar.
##
## Where there's room for one column, as on a phone, it's a stack, as SwiftUI's is there: the page over the list,
## with a back button that slides the page off and shows the list under it, titled with the sidebar's
## navigationTitle. Which is shown is the data's (router/compactColumn), not the path's: the page stays the one at
## the path, as the back button is a toggle, which CSS follows, so the page keeps what it shows as it slides off.
## A link goes to a path, which is newer than the back button (router's compact), so the new page slides in over
## the list.
import data, ui, ui_platform_web, router

proc html*(source: string, db: Db): Rule =
  ("splitView", Html(proc (view: View, render: Render): string =
    # a toggle that collapses the sidebar, as ui draws any, then the sidebar and the page. CSS follows the toggle,
    # so it works without the app too; with it, the toggle sets the columns shown in the data.
    let collapse = toggle(systemImage("sidebar.left", label = "Sidebar"), selection = toProp(sidebarVisibility),
                          value = columns(db), on = "detailOnly",
                          off = "all").toggleStyle(ToggleStyle.button)
    # on a phone: the list's title, and the back button over the page that shows it
    let title = navigationTitle(view.children[0])
    let back = toggle(hstack(spacing = 8, systemImage("chevron.left"), text(if title == "": "Back" else: title)),
                      selection = toProp(compactColumn),
                      value = compact(db), on = "sidebar", off = "detail").toggleStyle(ToggleStyle.button)
    element("div", view, render(collapse) & "<div class=\"sidebarColumn\">" &
      (if title == "": "" else: "<div class=\"sidebarBar\"><span>" & escapeHtml(title) & "</span></div>" &
                                "<div class=\"sidebarTitle\">" & escapeHtml(title) & "</div>") &
      render(view.children[0]) & "</div><div class=\"detail\"><div class=\"back\">" & render(back) & "</div>" &
      render(view.children[1]) & "</div>", "splitView")))

# its animations a theme's (split_view, see ui's PartStyle), none without one; a compact theme's in a phone's layout
const duration = "var(" & styleVar("split_view", normal, "duration") & ", 0s)"
proc motion(property: string): string =
  "transition: " & property & " " & duration & " var(" & styleVar("split_view", normal, "curve") & ", ease)"

proc css*(): ClassCss = @[
  # a stack with a split view in it takes all the room it has, as SwiftUI's does, a split view being as big as it
  # can be: so a split view in a page's stack, as an example's window is, fills the page
  (".vstack:has($), .hstack:has($)", @["flex-grow: 1", "align-self: stretch"]),
  # three columns: the sidebar, the button's (--toggle-area), the page. The page starts after the sidebar, below the
  # button's row, so with the sidebar collapsed it has the whole width.
  # the button's row as tall as a theme's toolbar (see ui's PartStyle), so the two line up
  ("$", @["display: grid", "grid-template-columns: auto var(--toggle-area, 3.5rem) 1fr",
          "grid-template-rows: var(" & styleVar("toolbar", normal, "height") & ", auto) minmax(0, 1fr)",
          "align-self: stretch", "flex-grow: 1", "min-height: 0", "height: 100dvh"]),
  # the toggle: above the page's toolbar (which, collapsed, is under it), over the sidebar's trailing end while it's shown, as a Mac's, and at the leading end once it's
  # collapsed, sliding between the two with it; its symbol alone, as a Mac's toolbar button, in the secondary color,
  # 15pt tall, on or off
  ("$ > :first-child", @["grid-column: 2", "grid-row: 1", "justify-self: center", "align-self: center",
                         "position: relative", "z-index: 2", "border: none", "background: none", "padding: 4px",
                         "font-size: 15px", "line-height: 1", "color: var(--secondary, GrayText)", "cursor: default",
                         "margin-block: 0.5rem", "translate: calc(-1 * var(--toggle-area, 3.5rem)) 0",
                         motion("translate")]),
  ("$:has(> :first-child :checked) > :first-child", @["translate: 0 0"]),
  # the sidebar, its rows' width: collapsing takes its column from its width to none (a 0fr track, which eases
  # between the two), so the page follows it in step and nothing in it is squeezed. The rows keep their width at the
  # column's trailing end, so they slide out whole past its leading one, which clips them: they move by layout, not
  # a transform, as the page does, so no browser draws them on a layer of their own for the slide and then settles
  # them on the pixel as it ends (Firefox did, by a pixel).
  # The column is the window's height, as a Mac's sidebar is, under the button too, its rows below the button's row
  # (a subgrid of the two); its background and edges a theme's (sidebar, see ui's PartStyle).
  # Its rows, at its leading edge, slide by their own width (a translate), eased as the track is, so they keep to
  # its trailing edge in every browser: placed at the track's end instead, they slid by the track's fraction of a
  # column itself shrinking, twice as fast as its edge.
  ("$ > .sidebarColumn", @["grid-column: 1", "grid-row: 1 / span 2", "display: grid",
                           "grid-template-columns: minmax(0, 1fr)", "grid-template-rows: subgrid",
                           "overflow-x: hidden", "overflow-y: auto", "overscroll-behavior: contain",
                           motion("grid-template-columns")] &
                          styled("sidebar", normal, [("background", "background", "none"),
                            ("border-block-start", "border-top", "none"), ("border-block-end", "border-bottom", "none"),
                            ("border-inline-start", "border-leading", "none"),
                            ("border-inline-end", "border-trailing", "none")])),
  ("$ > .sidebarColumn > *", @["grid-row: 2", "width: max-content", "justify-self: unsafe start",
                               motion("translate")]),
  ("$:has(> :first-child :checked) > .sidebarColumn", @["grid-template-columns: minmax(0, 0fr)"]),
  ("$:has(> :first-child :checked) > .sidebarColumn > *",
    @["visibility: hidden", "translate: -100% 0", motion("translate") & ", visibility 0s " & duration]),
  # the page, which scrolls on its own, as the sidebar does, the window staying put (as a Mac's); it doesn't
  # bounce at its ends, which would take its toolbar with it, away from the sidebar's button
  ("$ > .detail", @["grid-column: 2 / -1", "grid-row: 2", "min-width: 0", "min-height: 0", "display: flex",
                    "flex-direction: column", "align-items: center", "justify-content: safe center",
                    "overflow-y: auto", "overscroll-behavior: none"]),
  ("$ > .detail > [class*='frame-winfinity']", @["width: 100%"]),
  ("$ > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"]),
  # a toolbar on the page, as SwiftUI puts one on a column: the page goes up to the button's row, so the toolbar's
  # bar is beside the button, as in a Mac's title bar, and after it once the sidebar is collapsed
  ("$ > .detail:has(> .toolbar)", @["grid-row: 1 / span 2", "justify-content: flex-start"]),
  ("$ > .detail > .toolbar", @["width: 100%"]),
  # its leading padding a theme's (toolbar, see ui's PartStyle); once the sidebar is collapsed, the button's area,
  # which leaves as much room after the button as before it, as a Mac's title beside its sidebar button
  # the toolbar stays at the top of the page as it scrolls
  ("$ > .detail > .toolbar > .toolbarItems", @["position: sticky", "top: 0", "z-index: 1",
                                                "padding-left: var(" & styleVar("toolbar", normal, "padding-leading") &
                                                ", 0px)", motion("padding-left")]),
  ("$:has(> :first-child :checked) > .detail > .toolbar > .toolbarItems",
    @["padding-left: var(--toggle-area, 3.5rem)"]),
  # what only a phone shows
  ("$ > .sidebarColumn > .sidebarTitle, $ > .sidebarColumn > .sidebarBar", @["display: none"]),
  # a bar with what's under it scrolled, in its scrolled style (a theme's, toolbar, see ui's PartStyle), as a
  # phone's navigation bar turns to a material once its list or page is under it: by the scroll, without the app,
  # where a browser animates by it
  # Its line comes in whole as soon as anything is under it (a step), not eased: from none, a border eases from
  # 3px in the text's color, a dark line thinning as the page starts to scroll.
  ("@keyframes stack-scrolled-line { to", @[
    "border-block-end: var(" & styleVar("toolbar", scrolled, "border-bottom") & ", var(" &
      styleVar("toolbar", normal, "border-bottom") & ", none))"]),
  ("@keyframes stack-scrolled-bar { to", @[
    "background: var(" & styleVar("toolbar", scrolled, "background") & ", var(" &
      styleVar("toolbar", normal, "background") & ", none))",
    "backdrop-filter: var(" & styleVar("toolbar", scrolled, "blur") & ", none)",
    "-webkit-backdrop-filter: var(" & styleVar("toolbar", scrolled, "blur") & ", none)"]),
  ("@keyframes stack-scrolled-title { to", @["opacity: 1"]),
  ("@supports (animation-timeline: scroll()) { $ > .detail > .toolbar > .toolbarItems, $ > .sidebarColumn > .sidebarBar",
    @["animation: stack-scrolled-bar linear both, stack-scrolled-line steps(1, jump-end) both",
      "animation-timeline: scroll(), scroll()", "animation-range: 0 0.5rem, 0 1px"]),
  ("$ > .detail > .back", @["display: none"]),
  # a phone's: one column, the page over the list. Both are in the one cell; the page has the window's background,
  # so it hides the list, and slides off to its trailing side to show it, the list coming in from a little before
  # its leading edge as the page goes, as a phone's stack pops. The collapse button and its state are the wide
  # layout's, and what the wide layout animates (its column's width, the toolbar's padding) the phone's leaves as it
  # is: a window made wide again would animate from the phone's value to it, as if the button had been pressed.
  # The window itself scrolls, as a phone's browser scrolls a page (its bars hiding, pulling down to reload),
  # not the columns: the one shown is as tall as it is, the other a screen's height, clipped, under it; the bars
  # stay at the top of the window (sticky)
  ("@media (max-width: 40rem) { $", @["grid-template-columns: minmax(0, 1fr)", "grid-template-rows: auto",
                                      "overflow-x: clip", "height: auto", "min-height: 100dvh"]),
  ("@media (max-width: 40rem) { $ > .sidebarColumn, $ > .detail",
    @["overflow-x: clip", "overflow-y: visible", "min-height: 100dvh", "box-sizing: border-box",
      # a swipe goes on to the window: the screen not shown, scrolled inside itself (below), would keep it
      "overscroll-behavior: auto"]),
  ("@media (max-width: 40rem) { $:not(:has(> .detail > .back :checked)) > .sidebarColumn, " &
     "$:has(> .detail > .back :checked) > .detail", @["max-height: 100dvh", "overflow-y: hidden",
     "position: sticky", "top: 0", "align-self: start"]),
  # the window's own background the list's while it's shown, so pulling past its ends shows the same
  ("@media (max-width: 40rem) { :root:has($ > .detail > .back :checked)",
    @["background: var(" & styleVar("sidebar", normal, "background") & ", Canvas)"]),
  ("@media (max-width: 40rem) { $ > :first-child", @["display: none"]),
  ("@media (max-width: 40rem) { $ > .sidebarColumn, $:has(> :first-child :checked) > .sidebarColumn",
    @["grid-column: 1", "grid-row: 1", "display: block", "translate: -30% 0", motion("translate")]),
  ("@media (max-width: 40rem) { $ > .sidebarColumn > *, $:has(> :first-child :checked) > .sidebarColumn > *",
    @["width: auto", "justify-self: stretch", "visibility: visible", "translate: none"]),
  # the list's bar, at its top as it scrolls, its title, small, coming in as the large one goes under it, as a
  # phone's; where a browser animates by a scroll
  ("@media (max-width: 40rem) { @supports (animation-timeline: scroll()) { $ > .sidebarColumn > .sidebarBar",
    @["display: flex", "position: sticky", "top: 0", "z-index: 1", "justify-content: center", "align-items: center",
      "box-sizing: border-box", "font-weight: 600"] &
    styled("toolbar", normal, [("min-height", "height", "2.75rem"), ("background", "background", "none"),
      ("border-block-end", "border-bottom", "none")])),
  ("@media (max-width: 40rem) { @supports (animation-timeline: scroll()) { $ > .sidebarColumn > .sidebarBar > span",
    @["opacity: 0", "animation: stack-scrolled-title linear both", "animation-timeline: scroll()",
      "animation-range: 2rem 3rem"]),
  ("@media (max-width: 40rem) { $ > .sidebarColumn > .sidebarTitle",
    @["display: block"] & styled("sidebar.title", normal, [("font-size", "size", "2rem"),
      ("font-weight", "weight", "700"), ("padding", "padding", "1rem 1rem 0.5rem")])),
  ("@media (max-width: 40rem) { $ > .detail, $ > .detail:has(> .toolbar)",
    @["grid-column: 1", "grid-row: 1", "position: relative", "z-index: 1", "justify-content: flex-start",
      "background: var(--surface, Canvas)", "box-shadow: 0 0 1rem rgb(0 0 0 / 0.15)",
      motion("translate")]),
  ("@media (max-width: 40rem) { $ > .detail:not(:has(> .toolbar))", @["padding-top: 2.5rem"]),
  # the back button at the top of the page as it scrolls, over the toolbar: no room of its own (no height), its
  # label drawn past it
  ("@media (max-width: 40rem) { $ > .detail > .back", @["display: block", "position: sticky", "top: 0",
                                                         "align-self: stretch", "height: 0", "overflow: visible",
                                                         "z-index: 2"]),
  # in the bar, centered in its height, as a phone's: its chevron as tall as the text's line, the text 17pt
  ("@media (max-width: 40rem) { $ > .detail > .back > .toggle",
    @["display: inline-flex", "align-items: center", "box-sizing: border-box", "margin-inline-start: 0.5rem",
      "font-size: 17px", "height: var(" & styleVar("toolbar", normal, "height") & ", 2.75rem)"]),
  ("@media (max-width: 40rem) { $ > .detail > .back .systemImage", @["height: 1.25em"]),
  # the back button as a phone's, its label in the accent color with no button around it
  ("@media (max-width: 40rem) { $ > .detail > .back .toggle",
    @["border: none", "background: none", "color: var(--accent, LinkText)", "padding: 0"]),
  # the back button where the toolbar's title is, as a phone's navigation bar has it; the page shows its title
  ("@media (max-width: 40rem) { $ > .detail > .toolbar > .toolbarItems > .navigationTitle", @["visibility: hidden"]),
  # the list shown: the page off past the trailing edge, the list in place
  ("@media (max-width: 40rem) { $:has(> .detail > .back :checked) > .detail", @["translate: 100% 0",
                                                                                 "box-shadow: none"]),
  ("@media (max-width: 40rem) { $:has(> .detail > .back :checked) > .sidebarColumn", @["translate: 0 0"])]
