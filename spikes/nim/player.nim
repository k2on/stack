## The spike's player app in Nim: one event in, the patch it produced and the
## rendered view out, matching the Rust version byte for byte.
import std/[options, strutils]
import views

type
  ValueKind = enum vkStr, vkNum, vkFlag
  Value = object
    case kind: ValueKind
    of vkStr: s: string
    of vkNum: n: int64
    of vkFlag: b: bool
  Datom = object
    e: int64
    a: string
    v: Value

var facts: seq[Datom]

# ---- facts ----

proc latest(e: int64, a: string): Option[Value] =
  for d in facts:
    if d.e == e and d.a == a: result = some(d.v)

proc intOf(e: int64, a: string): int64 =
  let v = latest(e, a)
  if v.isSome and v.get.kind == vkNum: v.get.n else: 0

proc playing(): bool =
  let v = latest(0, "player/playing")
  v.isSome and v.get.kind == vkFlag and v.get.b

proc tracks(): seq[string] =
  for d in facts:
    if d.a == "track/title" and d.v.kind == vkStr: result.add d.v.s

proc fact(e: int64, a: string, v: Value) = facts.add Datom(e: e, a: a, v: v)

# ---- parsing like Rust's str::parse::<i64> ----

proc parseLong(s: string): Option[int64] =
  var start = 0
  var neg = false
  if s.len > 0 and s[0] in {'+', '-'}:
    neg = s[0] == '-'
    start = 1
  if start == s.len: return none(int64)
  var acc = 0'i64
  for c in s[start .. ^1]:
    if c notin {'0'..'9'}: return none(int64)
    let d = int64(ord(c) - ord('0'))
    if acc > (high(int64) - 9) div 10 and (acc > high(int64) div 10 or (not neg and d > high(int64) - acc * 10) or (neg and -d < low(int64) - acc * 10)):
      return none(int64)
    acc = if neg: acc * 10 - d else: acc * 10 + d
  some(acc)

proc parseOrZero(s: string): int64 = parseLong(s).get(0)

proc saturatingAdd(a, b: int64): int64 =
  if b > 0 and a > high(int64) - b: high(int64)
  elif b < 0 and a < low(int64) - b: low(int64)
  else: a + b

proc remEuclid(x, n: int64): int64 =
  let r = x mod n
  if r < 0: r + n else: r

# ---- update ----

proc applyEvent(event: string) =
  let tab = event.find('\t')
  let name = if tab < 0: event else: event[0 ..< tab]
  let arg = if tab < 0: "" else: event[tab + 1 .. ^1]
  let n = tracks().len.int64
  if name == "add": fact(100 + n, "track/title", Value(kind: vkStr, s: arg))
  elif name == "play" and n > 0:
    fact(0, "player/track", Value(kind: vkNum, n: remEuclid(parseOrZero(arg), n)))
    fact(0, "player/playing", Value(kind: vkFlag, b: true))
    fact(0, "player/ms", Value(kind: vkNum, n: 0))
  elif name == "pause": fact(0, "player/playing", Value(kind: vkFlag, b: false))
  elif name == "next" and n > 0:
    fact(0, "player/track", Value(kind: vkNum, n: (intOf(0, "player/track") + 1) mod n))
    fact(0, "player/ms", Value(kind: vkNum, n: 0))
  elif name == "tick" and playing():
    fact(0, "player/ms", Value(kind: vkNum, n: saturatingAdd(intOf(0, "player/ms"), parseOrZero(arg))))

# ---- patch encoding, as data::encode ----

proc escape(s: string): string =
  for c in s:
    case c
    of '\\': result.add "\\\\"
    of '\t': result.add "\\t"
    of '\n': result.add "\\n"
    else: result.add c

proc encodeValue(v: Value): string =
  case v.kind
  of vkStr: "s" & escape(v.s)
  of vkNum: "i" & $v.n
  of vkFlag: (if v.b: "btrue" else: "bfalse")

proc encodeFrom(start: int): string =
  result = "patch\t1\t" & $start & "\n"
  for d in facts[start .. ^1]:
    result.add $d.e & "\t" & escape(d.a) & "\t" & encodeValue(d.v) & "\n"

# ---- queries the view reads ----

proc trackCount(): int = tracks().len
proc current(): int64 = intOf(0, "player/track")
proc title(i: int): string = tracks()[i]

proc status(): string =
  let c = current()
  if c >= 0 and c < trackCount().int64: (if playing(): "Playing " else: "Paused ") & title(c.int)
  else: "Nothing queued"

proc twoDigits(x: int64): string = (if x >= 0 and x < 10: "0" else: "") & $x

proc progress(): string =
  let ms = intOf(0, "player/ms")
  let ratio = ms.float64 / 180000.0 * 100.0
  $(ms div 60000) & ":" & twoDigits(ms div 1000 mod 60) & " · " &
    formatFloat(if ratio < 100.0: ratio else: 100.0, ffDecimal, 1) & "%"

proc countLabel(): string = $trackCount() & " tracks"
proc marker(i: int): string = (if i.int64 == current(): "▶ " else: "  ")

# ---- the view ----

view player:
  vstack:
    text status()
    text progress()
    text countLabel()
    for i in 0 ..< trackCount():
      hstack:
        text marker(i)
        text title(i)

# ---- entry points ----

proc appStep(event: string): string =
  let start = facts.len
  applyEvent(event)
  encodeFrom(start) & player()

when defined(wasm):
  proc cMalloc(n: csize_t): pointer {.importc: "malloc", header: "<stdlib.h>".}
  proc cFree(p: pointer) {.importc: "free", header: "<stdlib.h>".}
  proc NimMain() {.importc.}
  var started = false
  var output: string
  proc alloc(len: uint32): pointer {.exportc, codegenDecl: "__attribute__((export_name(\"alloc\"))) $# $#$#".} =
    cMalloc(csize_t(len + 1))
  ## Takes ownership of the input buffer; returns the output as ptr << 32 | len.
  proc step(p: ptr UncheckedArray[char], len: uint32): uint64 {.exportc, codegenDecl: "__attribute__((export_name(\"step\"))) $# $#$#".} =
    if not started:
      NimMain()
      started = true
    var event = newString(len)
    if len > 0: copyMem(event[0].addr, p, len)
    cFree(p)
    output = appStep(event)
    (uint64(cast[uint32](output[0].addr)) shl 32) or uint64(output.len)
else:
  for line in stdin.lines:
    stdout.write appStep(line) & "\n====\n"
