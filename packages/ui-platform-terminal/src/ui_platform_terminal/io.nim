## The terminal an app runs in, from the system it runs on: the one part of the terminal platform that differs
## between them. Everything above it (laying views out, drawing them, the keys and the mouse) is the same Nim on
## each. Chosen when the app is compiled: io/browser, xterm.js in a page, in JavaScript; else io/posix, a real
## terminal on macOS, Linux and the BSDs (termios). Another system's would be io/<its name>, giving the same Io.
import ansi
export ColorDepth

type
  Handlers* = object
    ## What the app does with what the terminal sends.
    bytes*: proc (s: string)          ## input, as the terminal encodes it (see input)
    resize*: proc ()                  ## the terminal's size changed
    facts*: proc (json: string)       ## facts from a tool (see platform/protocol), as JSON, where the host takes any
    scheme*: proc (dark: bool)        ## the color scheme, where the host knows it other than from the terminal
    find*: proc (name: string, link: bool): tuple[x, y, w, h: int]
      ## where the view with the identifier, or the link to the path, is on the screen, in cells, scrolled to
      ## first; w 0 for none. For a tool's screenshots, where the host takes them (the browser's).
  Io* = ref object
    size*: proc (): tuple[cols, rows: int]
    write*: proc (s: string)          ## bytes to the terminal: what to draw, and the escape sequences that set it up
    copy*: proc (text: string)        ## text to the clipboard
    depth*: ColorDepth                ## the colors the terminal shows
    run*: proc (handlers: Handlers)   ## sets the terminal up and calls the handlers as things happen, until stop
    stop*: proc ()                    ## puts the terminal back as it was, and ends the app
