## What a terminal sends an app, as events: keys, the mouse in SGR's encoding (mode 1006: its buttons, the wheel,
## motion, at a cell), pastes, and its color scheme, as it answers asked (its background, OSC 11) or reports a
## change (mode 2031). The same bytes come from a real terminal and from xterm.js in a browser.
import std/[strutils, unicode]

type
  EventKind* = enum
    keyEvent, mouseEvent, pasteEvent, schemeEvent
  Button* = enum
    left, middle, right, noButton, wheelUp, wheelDown, wheelLeft, wheelRight
  MouseAction* = enum
    press, release, motion
  Event* = object
    case kind*: EventKind
    of keyEvent:
      key*: string            ## a character, or a key's name: up, down, left, right, home, end, pageUp,
                              ## pageDown, tab, enter, escape, backspace, delete, insert, f1 ...
      ctrl*, alt*, shift*: bool
    of mouseEvent:
      button*: Button
      action*: MouseAction
      x*, y*: int             ## the cell, from 0
    of pasteEvent:
      text*: string
    of schemeEvent:
      dark*: bool

  Decoder* = object
    ## Bytes not yet made into events: a sequence cut off at the end of what was read.
    pending: string

proc key(name: string, ctrl = false, alt = false, shift = false): Event =
  Event(kind: keyEvent, key: name, ctrl: ctrl, alt: alt, shift: shift)

proc modified(e: var Event, param: string) =
  ## A key's modifiers from its CSI parameter: 1 + shift 1, alt 2, ctrl 4.
  let m = (try: parseInt(param) except ValueError: 1) - 1
  e.shift = (m and 1) != 0
  e.alt = (m and 2) != 0
  e.ctrl = (m and 4) != 0

const tildeKeys = [("1", "home"), ("2", "insert"), ("3", "delete"), ("4", "end"), ("5", "pageUp"),
                   ("6", "pageDown"), ("7", "home"), ("8", "end"), ("15", "f5"), ("17", "f6"), ("18", "f7"),
                   ("19", "f8"), ("20", "f9"), ("21", "f10"), ("23", "f11"), ("24", "f12")]

proc letterKey(c: char): string =
  case c
  of 'A': "up"
  of 'B': "down"
  of 'C': "right"
  of 'D': "left"
  of 'H': "home"
  of 'F': "end"
  of 'P': "f1"
  of 'Q': "f2"
  of 'R': "f3"
  of 'S': "f4"
  else: ""

proc background(answer: string): bool =
  ## Whether a background, rgb:rrrr/gggg/bbbb, is dark.
  let parts = answer.split({':', '/'})
  if parts.len < 4: return true
  var channels: array[3, float]
  for i in 0 .. 2:
    let hex = parts[i + 1]
    channels[i] = (try: float(parseHexInt(hex)) / float((1 shl (4 * hex.len)) - 1) except ValueError: 0.0)
  channels[0] * 0.299 + channels[1] * 0.587 + channels[2] * 0.114 < 0.5

proc csi(d: var Decoder, s: string, i: int, events: var seq[Event]): int =
  ## The CSI sequence at s[i] (after \e[): its events; where it ends, or -1 if it is cut off.
  var j = i
  while j < s.len and s[j] in {'0'..'9', ';', '<', '?', '>'}: inc j
  if j >= s.len: return -1
  let params = s[i ..< j]
  let final = s[j]
  result = j + 1
  if params.startsWith("<") and final in {'M', 'm'}:
    let p = params[1 .. ^1].split(';')
    if p.len != 3: return
    let b = (try: parseInt(p[0]) except ValueError: 0)
    let x = (try: parseInt(p[1]) except ValueError: 1) - 1
    let y = (try: parseInt(p[2]) except ValueError: 1) - 1
    let button = if (b and 64) != 0: Button(ord(wheelUp) + (b and 3)) else: Button(b and 3)
    let action = if (b and 32) != 0: motion elif final == 'm': release else: press
    events.add Event(kind: mouseEvent, button: button, action: action, x: x, y: y)
  elif params == "200" and final == '~':
    let stop = s.find("\e[201~", result)
    if stop < 0: return -1
    events.add Event(kind: pasteEvent, text: s[result ..< stop])
    result = stop + 6
  elif params.startsWith("?997;") and final == 'n':
    events.add Event(kind: schemeEvent, dark: params.endsWith("1"))
  elif final == '~':
    let p = params.split(';')
    for (code, name) in tildeKeys:
      if p[0] == code:
        var e = key(name)
        if p.len > 1: e.modified(p[1])
        events.add e
  elif final == 'Z': events.add key("tab", shift = true)
  elif letterKey(final) != "":
    var e = key(letterKey(final))
    let p = params.split(';')
    if p.len > 1: e.modified(p[1])
    events.add e

proc feed*(d: var Decoder, bytes: string): seq[Event] =
  ## The events in the bytes, with any cut off before them; a sequence cut off at their end waits for the next.
  let s = d.pending & bytes
  d.pending = ""
  var i = 0
  while i < s.len:
    let c = s[i]
    if c == '\e':
      if i + 1 >= s.len:
        result.add key("escape")
        inc i
      elif s[i + 1] == '[':
        let stop = d.csi(s, i + 2, result)
        if stop < 0:
          d.pending = s[i .. ^1]
          return
        i = stop
      elif s[i + 1] == 'O' and i + 2 < s.len:
        if letterKey(s[i + 2]) != "": result.add key(letterKey(s[i + 2]))
        i += 3
      elif s[i + 1] == ']':
        # an answer: the background's color, up to BEL or ST
        var stop = i + 2
        while stop < s.len and s[stop] != '\a' and not (s[stop] == '\e' and stop + 1 < s.len and s[stop + 1] == '\\'):
          inc stop
        if stop >= s.len:
          d.pending = s[i .. ^1]
          return
        let answer = s[i + 2 ..< stop]
        if answer.startsWith("11;"): result.add Event(kind: schemeEvent, dark: background(answer[3 .. ^1]))
        i = stop + (if s[stop] == '\a': 1 else: 2)
      elif s[i + 1] == '\e':
        result.add key("escape")
        inc i
      else:
        let r = s.runeAt(i + 1)
        result.add key($r, alt = true)
        i += 1 + r.size
    elif c == '\r' or c == '\n':
      result.add key("enter")
      inc i
    elif c == '\t':
      result.add key("tab")
      inc i
    elif c == '\x7f' or c == '\b':
      result.add key("backspace")
      inc i
    elif ord(c) < 32:
      result.add key($chr(ord(c) + ord('a') - 1), ctrl = true)
      inc i
    else:
      let r = s.runeAt(i)
      result.add key($r)
      i += r.size
