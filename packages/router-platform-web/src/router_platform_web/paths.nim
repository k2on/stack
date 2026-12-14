## Where a route's page is: its file, and the way up from a page to the site's folder.
import std/strutils

proc file*(path: string): string =
  ## The page's file: index.html for /, name.html for /name.
  let p = path.strip(trailing = false, chars = {'/'})
  (if p == "": "index" else: p) & ".html"

proc up*(source: string): string =
  ## From the page at source to the site's folder.
  "../".repeat(file(source).count('/'))
