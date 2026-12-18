## A view that wants its picture taken, for a tool to find: in the app's pages as they start, the screenshots
## package finds every one and takes its picture on each device. With a name, the picture is of the view, named
## so; with none, of the whole window, as the page is shown, named after the page's path (index for /).
##   page.screenshot()                     the page's window
##   card.screenshot("card")               the card, card@2x.png
## A view only shown once someone has done something (chosen in a picker) isn't found.
import ../view

modifier View.screenshot(name: Option[string])
