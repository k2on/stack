## Routes as plain values: a Page is a path, a component and the model it shows, which the app lists itself.
##
##   proc item*(m: ItemModel): View {.component.} = text(m.title)
##   proc itemModel*(db: Db, id: string): ItemModel = ...
##   proc itemPage(id: string): Page =  # a proc of its own, so each page's closure has its own id
##     page("/" & id, proc (db: Db): ItemModel = itemModel(db, id), item, itemShape.typeName)
##
##   app("Example").with(router(ids.mapIt(itemPage(it)), layout(appLayoutModel, appLayout, appLayoutShape.typeName)))
##
## A page's component is its view of a model, so every platform can draw it: the web and the terminal from the
## View, Apple's and Android's natively from its model and shape (router_platform_apple: a SwiftUI struct each).
## The layout is the same, with the page as a View param, a slot. The path is the router's on all of them.
import data, ui
import router/schema
export data, schema  # its API is in data's terms: navigate is a Msg, current reads a Db

# The router's views, a file each, which each router platform draws: link, splitView and sidebar.
importFolder("router/primitives", exported = true)

type
  Page* = object
    path*: string
    view*: proc (db: Db): View    ## the page, from the app's data
    model*: proc (db: Db): string ## its component's model, from the app's data, in data's binary format
    typeName*: string             ## its component's type name (Index: IndexModel, IndexView)
  Layout* = object
    ## What every page is shown in, from the app's data: a header, or the theme in use. Its view is nil for none.
    view*: proc (db: Db, page: View): View
    model*: proc (db: Db): string
    typeName*: string
  Router* = object
    pages*: seq[Page]
    layout*: Layout
    shapes*: seq[Shape]      ## every component's shape, the pages', the layout's and the ones they show

proc page*[M](path: string, model: proc (db: Db): M, view: proc (model: M): View, typeName: string): Page =
  ## The page at path: the component's view of the model, from the app's data.
  Page(path: path, view: proc (db: Db): View = view(model(db)),
       model: proc (db: Db): string = binary(model(db)), typeName: typeName)

proc layout*[M](model: proc (db: Db): M, view: proc (model: M, page: View): View, typeName: string): Layout =
  ## The layout: the component's view of the model, from the app's data, around the page.
  Layout(view: proc (db: Db, page: View): View = view(model(db), page),
         model: proc (db: Db): string = binary(model(db)), typeName: typeName)

proc routerOf*(pages: openArray[Page], layout: Layout, shapes: seq[Shape]): Router =
  Router(pages: @pages, layout: layout, shapes: shapes)

template router*(pages: openArray[Page], layout = Layout()): Router =
  ## The app's router: its pages, in the layout, with every component's shape compiled before this call (allShapes,
  ## which runs where the template is used, after the app imports its pages).
  routerOf(pages, layout, allShapes())

proc pageTypes*(router: Router): seq[string] =
  ## Each kind of page's component's type name, once, in the pages' order: a native screen says which one it shows.
  for p in router.pages:
    if p.typeName notin result: result.add p.typeName

proc show*(router: Router, page: Page, db: Db): View =
  ## The page as the data has it, in the layout. It draws the data it is given and nothing else: a page drawn ahead
  ## of time is given the data it starts with (opened).
  result = page.view(db)
  if router.layout.view != nil: result = router.layout.view(db, result)

proc opened*(page: Page): Db = Db().update(location.msg(page.path))
  ## The data a page starts with when it is drawn ahead of time, a site's page or the views a screenshot marks: the
  ## app at its path, so the layout knows which page it holds.

proc navigate*(to: string): Msg = location.msg(to)
  ## The message to show the page at a path. A split view on a phone shows it over the list, as a link pushes it,
  ## because the path is newer than its back button (see split_view's compact).

proc current*(db: Db): string = db.latest(location, "/")
  ## The path shown.

proc drawn*(db: Db): string = db.latest(window, current(db))
  ## The path of the page drawn: the one at the path shown, unless the data names another (router/window).

proc screenHead*(db: Db): tuple[path, columns, compact: string] = (current(db), columns(db), compact(db))
  ## What a screen starts with, for platforms that draw each page natively: the path shown, and a split view's
  ## columns shown and its column where it has room for one.

proc encodedScreen*(router: Router, db: Db): string =
  ## The screen, for platforms that draw each page natively, in data's binary format: its head, the layout's model,
  ## if there's a layout, then the drawn page's index in pageTypes and its model, or pageTypes.len for a path with no
  ## page.
  result = binary(screenHead(db))
  if router.layout.view != nil: result.add router.layout.model(db)
  let types = router.pageTypes
  for p in router.pages:
    if p.path == drawn(db):
      result.putVarint(uint64(types.find(p.typeName)))
      result.add p.model(db)
      return
  result.putVarint(uint64(types.len))
