## The router's attributes in the app's data.
import data

schema "router":
  location: string           ## the path shown
  sidebarVisibility: string  ## a splitView's columns shown: all, or detailOnly with its sidebar collapsed
  compactColumn: string      ## where a splitView has room for one column, as a phone's: detail, its page, or
                             ## sidebar, its list over the page's back button
