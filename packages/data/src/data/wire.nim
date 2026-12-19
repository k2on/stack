## The wire format: messages between peers as text.
import std/[options, strutils]
import log, sync

# pull\n, or patch\t<id>\t<start>\n then one <e>\t<a>\t<type><value>\n per fact, where type is s, i or b and
# backslash, tab and newline in text are escaped.

proc escape(s: string): string =
  s.multiReplace(("\\", "\\\\"), ("\t", "\\t"), ("\n", "\\n"))

proc unescape(s: string): string =
  var parts: seq[string]
  for p in s.split("\\\\"): parts.add p.multiReplace(("\\t", "\t"), ("\\n", "\n"))
  parts.join("\\")

proc encode*(m: Message): string =
  if m.kind == mkPull: return "pull\n"
  result = "patch\t" & $m.patch.id & "\t" & $m.patch.start & "\n"
  for d in m.patch.datoms:
    let v = case d.v.kind
      of vkStr: "s" & escape(d.v.s)
      of vkInt: "i" & $d.v.i
      of vkBool: "b" & $d.v.b
    result.add $d.e & "\t" & escape(d.a) & "\t" & v & "\n"

proc parseDigits(s: string, start: int, limit: uint64, res: var uint64): bool =
  ## Decimal digits only, at least one, no greater than limit.
  if start >= s.len: return false
  var n = 0'u64
  for k in start ..< s.len:
    if s[k] notin {'0'..'9'}: return false
    let d = uint64(ord(s[k]) - ord('0'))
    if n > (limit - d) div 10: return false
    n = n * 10 + d
  res = n
  true

proc parseU64(s: string, res: var uint64): bool =
  ## As Rust's str::parse::<u64>: an optional +, then digits.
  parseDigits(s, (if s.len > 0 and s[0] == '+': 1 else: 0), high(uint64), res)

proc parseI64(s: string, res: var int64): bool =
  ## As Rust's str::parse::<i64>: an optional sign, then digits, without overflow.
  let negative = s.len > 0 and s[0] == '-'
  let start = if s.len > 0 and s[0] in {'+', '-'}: 1 else: 0
  var n: uint64
  if negative:
    if not parseDigits(s, start, uint64(high(int64)) + 1, n): return false
    res = if n == uint64(high(int64)) + 1: low(int64) else: -int64(n)
  else:
    if not parseDigits(s, start, uint64(high(int64)), n): return false
    res = int64(n)
  true

proc textLines(s: string): seq[string] =
  ## As Rust's str::lines: split on \n, drop one trailing \r per line and the empty piece after a final \n.
  if s.len == 0: return
  result = s.split('\n')
  if s.endsWith('\n'): result.setLen(result.len - 1)
  for line in result.mitems:
    if line.endsWith('\r'): line.setLen(line.len - 1)

proc decode*(s: string): Option[Message] =
  let lines = textLines(s)
  if lines.len == 0: return none(Message)
  if lines[0] == "pull": return some(pull())
  if not lines[0].startsWith("patch\t"): return none(Message)
  let header = lines[0]["patch\t".len .. ^1]
  let tab = header.find('\t')
  if tab < 0: return none(Message)
  var id, start: uint64
  if not parseU64(header[0 ..< tab], id) or not parseU64(header[tab + 1 .. ^1], start) or start > uint64(high(int)):
    return none(Message)
  var p = Patch(id: id, start: int(start))
  for line in lines[1 .. ^1]:
    let fields = line.split('\t', maxsplit = 2)
    if fields.len < 3 or fields[2].len == 0: return none(Message)
    var d = Datom(a: unescape(fields[1]))
    if not parseU64(fields[0], d.e): return none(Message)
    let rest = fields[2][1 .. ^1]
    case fields[2][0]
    of 's': d.v = value(unescape(rest))
    of 'i':
      var i: int64
      if not parseI64(rest, i): return none(Message)
      d.v = value(i)
    of 'b':
      if rest == "true": d.v = value(true)
      elif rest == "false": d.v = value(false)
      else: return none(Message)
    else: return none(Message)
    p.datoms.add d
  some(message(p))

