## A real terminal on a POSIX system (macOS, Linux, the BSDs): its input raw (termios), not echoed, every key and
## the mouse sent on as they come; the alternate screen, so the shell's is left as it was, and put back however
## the app ends (quit, an error, SIGTERM, SIGHUP); its size from the terminal, and SIGWINCH when it changes. The
## colors it shows are from the environment: NO_COLOR none, COLORTERM truecolor or 24bit 24-bit, a TERM with 256
## in it the 256, else its 16. Text goes to the clipboard by OSC 52, where the terminal allows it.
import std/[base64, os, posix, strutils, termios, terminal]
import ../[ansi, io]

var SIGWINCH {.importc, header: "<signal.h>".}: cint
  ## the terminal's size changed (std/posix has no SIGWINCH)

var
  saved: Termios
  wake: array[2, cint]  # a pipe a signal writes its number to, so the loop that waits on input hears it

proc onSignal(sig: cint) {.noconv.} =
  var b = char(sig)
  discard posix.write(wake[1], addr b, 1)

proc raw() =
  var t = saved
  t.c_iflag = t.c_iflag and not Cflag(BRKINT or ICRNL or INPCK or ISTRIP or IXON)
  t.c_oflag = t.c_oflag and not Cflag(OPOST)
  t.c_cflag = t.c_cflag or Cflag(CS8)
  t.c_lflag = t.c_lflag and not Cflag(ECHO or ICANON or IEXTEN or ISIG)
  t.c_cc[VMIN] = char(1)
  t.c_cc[VTIME] = char(0)
  discard tcSetAttr(0, TCSAFLUSH, addr t)

proc posixIo*(): Io =
  let depth = if existsEnv("NO_COLOR"): noColor
              elif getEnv("COLORTERM").toLowerAscii in ["truecolor", "24bit"]: trueColor
              elif "256" in getEnv("TERM"): colors256
              else: colors16
  var running = false
  let io = Io(depth: depth)
  io.size = proc (): tuple[cols, rows: int] =
    let (w, h) = terminalSize()
    (w, h)
  io.write = proc (s: string) =
    stdout.write s
    stdout.flushFile()
  io.copy = proc (text: string) = io.write copied(encode(text))
  io.stop = proc () = running = false
  io.run = proc (h: Handlers) =
    if isatty(0) == 0: quit "not a terminal: run it in one"
    discard tcGetAttr(0, addr saved)
    discard pipe(wake)
    for sig in [SIGWINCH, SIGTERM, SIGHUP, SIGINT]: discard signal(sig, onSignal)
    raw()
    io.write enter & askBackground
    running = true
    try:
      h.resize()  # so the app draws
      var buffer = newString(4096)
      while running:
        var fds = [TPollfd(fd: 0, events: POLLIN), TPollfd(fd: wake[0], events: POLLIN)]
        if poll(addr fds[0], 2, -1) <= 0: continue  # a signal, which the pipe has too
        if (fds[1].revents and POLLIN) != 0:
          var sig: char
          if posix.read(wake[0], addr sig, 1) == 1:
            if cint(sig) == SIGWINCH: h.resize()
            else: running = false
        if (fds[0].revents and (POLLIN or POLLHUP)) != 0:
          let n = posix.read(0, addr buffer[0], buffer.len)
          if n <= 0: running = false
          else: h.bytes(buffer[0 ..< n])
    finally:
      io.write leave
      discard tcSetAttr(0, TCSAFLUSH, addr saved)
  io
