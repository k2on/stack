## The binary format: what crosses to a native shell.
import std/options
import log

# What crosses to a native shell, as small and quick to read as it can be: no field names or tags, as both sides
# are generated from one schema. An unsigned int is a varint (7 bits a byte, low first, the high bit set on all but
# the last), a signed one zigzag first (so small negatives stay small), a bool one byte, a string its byte length
# then its UTF-8 (an enum its name, so), a list its length then its items, and an object its fields in order. A Msg
# is its facts' count, then each fact's entity, attribute and value, the value a tag byte (0 string, 1 int, 2 bool)
# then the value.

proc putVarint*(b: var string, x: uint64) =
  var x = x
  while x >= 0x80:
    b.add char(x and 0x7f or 0x80)
    x = x shr 7
  b.add char(x)

proc putInt*(b: var string, x: int64) = b.putVarint(cast[uint64](x shl 1) xor cast[uint64](x shr 63))
proc putBool*(b: var string, x: bool) = b.add char(ord(x))
proc putString*(b: var string, s: string) =
  b.putVarint(uint64(s.len))
  b.add s

proc putBinary*[T](b: var string, x: T) =
  ## x in the binary format: a string, bool, integer, enum (its name, as a string), seq of these, or object or tuple
  ## of these.
  when T is string: b.putString(x)
  elif T is bool: b.putBool(x)
  elif T is enum: b.putString($x)
  elif T is SomeInteger: b.putInt(int64(x))
  elif T is seq:
    b.putVarint(uint64(x.len))
    for item in x: b.putBinary(item)
  elif T is object or T is tuple:
    for f in fields(x): b.putBinary(f)
  else: {.error: "no binary format for " & $T.}

type Encoded* = distinct string
  ## Bytes already in the binary format, written as they are: a view model encoded by hand (router's screen).
proc `==`*(a, b: Encoded): bool {.borrow.}
proc putBinary*(b: var string, x: Encoded) = b.add string(x)

proc binary*[T](x: T): string =
  ## x in the binary format.
  result.putBinary(x)

proc putBinary*(b: var string, m: Msg) =
  b.putVarint(uint64(m.facts.len))
  for d in m.facts:
    b.putVarint(d.e)
    b.putString(d.a)
    case d.v.kind
    of vkStr:
      b.add '\0'
      b.putString(d.v.s)
    of vkInt:
      b.add '\1'
      b.putInt(d.v.i)
    of vkBool:
      b.add '\2'
      b.putBool(d.v.b)

when not defined(js):
  # reading takes raw bytes from a native shell, which the JavaScript backend has none of
  type Reader* = object
    ## Reads the binary format from bytes it doesn't own; `ok` turns false, for good, at the first bad or missing byte.
    data*: ptr UncheckedArray[byte]
    len*, at*: int
    ok*: bool

  proc reader*(data: pointer, len: int): Reader = Reader(data: cast[ptr UncheckedArray[byte]](data), len: len, ok: true)

  proc getByte(r: var Reader): byte =
    if r.at >= r.len:
      r.ok = false
      return 0
    result = r.data[r.at]
    inc r.at

  proc getVarint*(r: var Reader): uint64 =
    for shift in countup(0, 63, 7):
      let b = r.getByte
      result = result or (uint64(b and 0x7f) shl shift)
      if (b and 0x80) == 0: return
    r.ok = false

  proc getInt*(r: var Reader): int64 =
    let z = r.getVarint
    cast[int64](z shr 1) xor -cast[int64](z and 1)

  proc getBool*(r: var Reader): bool =
    case r.getByte
    of 0: false
    of 1: true
    else:
      r.ok = false
      false

  proc getString*(r: var Reader): string =
    let n = r.getVarint
    if not r.ok or n > uint64(r.len - r.at):
      r.ok = false
      return ""
    result = newString(int(n))
    if n > 0: copyMem(addr result[0], addr r.data[r.at], int(n))
    r.at += int(n)

  proc getMsg*(r: var Reader): Option[Msg] =
    ## A Msg in the binary format, or none if the bytes aren't one.
    let n = r.getVarint
    var m: Msg
    for _ in 0'u64 ..< n:
      if not r.ok: break
      var d = Datom(e: r.getVarint, a: r.getString)
      case r.getByte
      of 0: d.v = value(r.getString)
      of 1: d.v = value(r.getInt)
      of 2: d.v = value(r.getBool)
      else: r.ok = false
      m.facts.add d
    if r.ok and r.at == r.len: some(m) else: none(Msg)

