## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar has a set width (--sidebar-width) and the page has the rest, centered in it like a window's view. Its columns shown are
## the data's (router/sidebarVisibility), and a toggle at the sidebar's top, where a Mac has its button,
## collapses it or shows it: ui's toggle in the button style, as on a Mac, which CSS follows, so it works without JavaScript too;
## the sidebar slides out as it collapses. With
## a toolbar on it, the toolbar's bar is over the page only, beside the button, as in a Mac's title bar.
import data, ui, ui_platform_web, router

proc html*(source: string, db: Db): Rule =
  ("splitView", Html(proc (view: View, render: Render): string =
    # a toggle that collapses the sidebar, as ui draws any, then the sidebar and the page. CSS follows the toggle,
    # so it works without the app too; with it, the toggle sets the columns shown in the data.
    let collapse = toggle(text("📑"), selection = toProp(sidebarVisibility), value = columns(db), on = "detailOnly",
                          off = "all").toggleStyle(ToggleStyle.button)
    element("div", view, render(collapse) & render(view.children[0]) & "<div class=\"detail\">" &
      render(view.children[1]) & "</div>", "splitView")))

proc css*(): ClassCss = @[
  # the button above the sidebar, the page beside both
  ("$", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr", "align-self: stretch",
          "flex-grow: 1", "min-height: 0"]),
  # the toggle sits at the sidebar's trailing end, as a Mac's does, and slides with it to the leading end when it's
  # collapsed; it takes no room of the column, which is the sidebar's alone
  ("$ > :first-child", @["grid-column: 1", "grid-row: 1", "justify-self: start", "align-self: center",
                         "margin: 0.5rem 1rem", "margin-right: -100vw", "z-index: 1",
                         "translate: calc(var(--sidebar-width, 12rem) - 100% - 2rem) 0",
                         "transition: translate 0.25s ease"]),
  ("$:has(> :first-child :checked) > :first-child", @["translate: 0 0"]),
  # the sidebar has a width, as a Mac's does, and collapsing slides it out whole: the page follows it in
  ("$ > :nth-child(2)", @["grid-column: 1", "grid-row: 2", "width: var(--sidebar-width, 12rem)",
                          "box-sizing: border-box", "transition: margin-left 0.25s ease, opacity 0.25s ease"]),
  ("$:has(> :first-child :checked) > :nth-child(2)", @["margin-left: calc(-1 * var(--sidebar-width, 12rem))",
                                                       "opacity: 0", "visibility: hidden",
                                                       "transition: margin-left 0.25s ease, opacity 0.25s ease, visibility 0s 0.25s"]),
  ("$ > .detail", @["grid-column: 2", "grid-row: 1 / span 2", "min-width: 0", "display: flex",
                    "flex-direction: column", "align-items: center", "justify-content: center"]),
  ("$ > .detail > [class*='frame-winfinity']", @["width: 100%"]),
  ("$ > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"]),
  # a toolbar on it: its bar beside the button, over the page
  (".toolbar:has(> $)", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr"]),
  (".toolbar > $", @["display: contents"]),
  (".toolbar:has(> $) > .toolbarItems", @["grid-column: 2", "grid-row: 1", "padding-left: 0",
                                          "transition: padding-left 0.25s ease"]),
  # with the sidebar collapsed the bar starts after the button, which stayed where it was
  (".toolbar:has(> $ > :first-child :checked) > .toolbarItems", @["padding-left: 4rem"]),
  (".toolbar > $ > .detail", @["grid-row: 2"])]
