## The router's attributes in the app's data: where the app is. How a view shows it (a split view's columns) is that
## view's own state (router/primitives/split_view).
import data

schema "router":
  location: string           ## the path shown
  window: string             ## the page drawn, if it isn't the one at the path: one whose screenshot is taken
                             ## with the app at another path (see ui's .screenshot), so its links show that one
