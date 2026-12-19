## splitView(sidebar, detail): the sidebar beside the page, as a Mac's NavigationSplitView: a column of 25 cells,
## a line at its trailing edge, and the page in the rest, each scrolling on its own, as a native app's do. The page's
## toolbar is its column's bar, over it as it scrolls; the button that collapses the sidebar or shows it (◧) is at
## the sidebar's trailing end, or, collapsed, at the bar's leading end. The page is centered in its column, as a
## window places its view, where it is shorter than it. Its columns shown are the data's
## (router/sidebarVisibility).
##
## Under 80 columns, where there's room for one, it's a stack, as on a phone: the list, titled by the sidebar's
## navigationTitle, or the page with a back button (‹ and the list's title) in its bar, which shows the list. Which is
## shown is the data's (router/compactColumn); a link shows the page, as its path is newer (router's compact).
import data, ui, ui_platform_terminal, router
import ui_platform_terminal/modifiers/toolbar

const compactWidth* = 80
  ## Under this many columns a split view shows one column at a time.

proc node*(db: Db): Rule =
  ("splitView", proc (view: View, ctx: Ctx, build: Build): Node =
    let title = navigationTitle(view.children[0])
    let list = scrolling("sidebar", build(view.children[0], ctx))
    # the page without its toolbar, which is its column's bar
    var page = view.children[1]
    var items: seq[View]
    var hasBar = false
    for m in page.modifiers:
      if m.name == "toolbar": (hasBar, items) = (true, m.children)
    var kept: seq[Modifier]
    for m in page.modifiers:
      if m.name != "toolbar": kept.add m
    let pageTitle = navigationTitle(page)
    page.modifiers = kept
    let detail = scrolling("page " & drawn(db), build(page, ctx), centered = true)
    let drawBar = bar(pageTitle, items, ctx, build)
    let drawBackBar = bar("", items, ctx, build)  # on a narrow screen, the back button where the title is
    let shown = columns(db) != "detailOnly"
    let collapse = build(button(systemImage("sidebar.left", label = "Sidebar"), selection = toProp(sidebarVisibility),
                                value = (if shown: "detailOnly" else: "all")).buttonStyle(borderless), ctx)
    let back = build(button(hstack(spacing = 8, systemImage("chevron.left"), text((if title == "": "Back" else: title))),
                            selection = toProp(compactColumn), value = "sidebar").buttonStyle(borderless), ctx)
    let line = ctx.appearance.foreground(separator)
    var heading = ctx.look
    heading.attrs.incl bold
    result = Node(flexW: true, flexH: true)
    result.measure = proc (o: Offer): Size = ((if o.w < 0: compactWidth else: o.w), if o.h < 0: 24 else: o.h)
    result.draw = proc (c: var Canvas, r: Rect) =
      if r.w < compactWidth:
        if compact(db) == "sidebar":
          c.put(r.x + 1, r.y, title, heading)
          list.draw(c, rect(r.x, r.y + 2, r.w, r.h - 2))
        else:
          drawBackBar(c, rect(r.x, r.y, r.w, 2))
          back.draw(c, rect(r.x + 1, r.y, back.size((-1, 1)).w, 1))
          detail.draw(c, rect(r.x, r.y + 2, r.w, r.h - 2))
        return
      let width = min(25, r.w div 3)
      let top = if hasBar: 2 else: 1
      if shown:
        list.draw(c, rect(r.x, r.y + top, width, r.h - top))
        for y in r.y ..< r.y + r.h: c.put(r.x + width, y, "│", line)
        if hasBar: drawBar(c, rect(r.x + width + 1, r.y, r.w - width - 1, 2))
        detail.draw(c, rect(r.x + width + 1, r.y + (if hasBar: 2 else: 0), r.w - width - 1, r.h - (if hasBar: 2 else: 0)))
        collapse.draw(c, rect(r.x + width - 2, r.y, 1, 1))
      else:
        if hasBar: drawBar(c, rect(r.x + 3, r.y, r.w - 3, 2))
        detail.draw(c, rect(r.x, r.y + top, r.w, r.h - top))
        collapse.draw(c, rect(r.x + 1, r.y, 1, 1)))
