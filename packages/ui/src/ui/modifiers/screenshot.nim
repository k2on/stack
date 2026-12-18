## A view that wants its picture taken, for a tool to find: in the app's pages as they start, the screenshots
## package finds every one and takes its picture on each device. With a name, the picture is of the view, named
## so; with none, of the whole window, as the page is shown, named after the page's path (index for /). With a
## path, the app is at that path, though it draws this page, so its links (a sidebar's rows) show that one chosen.
##   page.screenshot()                     the page's window
##   page.screenshot(path = "/")           the page's window, with the app at /
##   card.screenshot("card")               the card, card@2x.png
## A view only shown once someone has done something (chosen in a picker) isn't found.
import ../view

modifier View.screenshot(name: Option[string], path: Option[string])
