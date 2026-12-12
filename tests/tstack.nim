## Tests for the stack modules. Run with: nim r tests/tstack.nim (and nim js -r -d:nodejs for the JS backend).
import std/[options, unittest]
import stack/[data, router, ui, ui_apple, ui_web]

type Place = enum home
proc path(p: Place): string = "/home"

suite "data":
  let db = Db().transact([datom(1, "name", value("a")), datom(1, "name", value("b")), datom(2, "n", value(3'i64))])

  test "get gives the newest value":
    check db.get(1, "name") == some(value("b"))
    check db.get(9, "name").isNone

  test "history is newest first":
    var seen: seq[Value]
    for v in db.history(1, "name"): seen.add v
    check seen == @[value("b"), value("a")]

  test "encode and decode round-trip":
    let m = message(Patch(id: 7, start: 2, datoms: @[
      datom(0, "a\tb", value("x\\y\nz")), datom(18446744073709551615'u64, "n", value(low(int64))),
      datom(3, "", value(false))]))
    let text = encode(m)
    check text == "patch\t7\t2\n0\ta\\tb\tsx\\\\y\\nz\n18446744073709551615\tn\ti-9223372036854775808\n3\t\tbfalse\n"
    check encode(decode(text).get) == text
    check encode(decode("pull\n").get) == "pull\n"

  test "decode rejects malformed messages":
    for bad in ["", "patch\t1\n", "patch\tx\t0\n", "patch\t1\t0\n1\ta\n", "patch\t1\t0\n1\ta\tbTrue\n",
                "patch\t1\t0\n1\ta\ti9223372036854775808\n", "patch\t1\t0\n-1\ta\ti1\n", "patch\t1\t0\n1\ta\tq1\n"]:
      check decode(bad).isNone

  test "decode reads like Rust's str::lines and parse":
    check encode(decode("patch\t+1\t0\r\n+2\ta\ti+3\r\n").get) == "patch\t1\t0\n2\ta\ti3\n"

  test "a replica follows a source's patches":
    var source = Source(id: 5)
    var replica = Replica()
    for i in 0 ..< 3:
      let (next, m) = source.update(proc (db: Db): Db = db.transact([datom(0, "i", value(int64(i)))]))
      source = next
      replica = replica.receive(m)
    check replica.id == 5
    check replica.db.datoms == source.db.datoms

  test "a replica ignores gaps and restarts on a new log":
    let r = Replica(id: 5, db: Db(datoms: @[datom(0, "a", value(1'i64))]))
    check r.apply(Patch(id: 5, start: 2, datoms: @[datom(0, "b", value(2'i64))])).db.datoms.len == 1
    check r.apply(Patch(id: 6, start: 1, datoms: @[datom(0, "b", value(2'i64))])) == r
    let fresh = r.apply(Patch(id: 6, start: 0, datoms: @[datom(0, "b", value(2'i64))]))
    check fresh.id == 6 and fresh.db.datoms == @[datom(0, "b", value(2'i64))]

  test "a source answers pull with its whole log":
    let s = Source(id: 3, db: db)
    check s.answer(pull()).get.patch.datoms == db.datoms
    check s.answer(message(Patch())).isNone

suite "ui":
  let v = vstack(text("a<b>&c"), hstack(text("1"), text("\"2\"\n")))

  test "html":
    check html(v) == "<div style=\"display:flex;flex-direction:column\"><span>a&lt;b&gt;&amp;c</span>" &
      "<div style=\"display:flex;flex-direction:row\"><span>1</span><span>\"2\"\n</span></div></div>"

  test "swiftui":
    check swiftui(v) == "VStack {\nText(\"a<b>&c\")\nHStack {\nText(\"1\")\nText(\"\\\"2\\\"\\n\")\n}\n}"

  test "an unknown kind is an error":
    expect ValueError: discard html(View(kind: "nope"))

suite "router":
  test "navigate and current":
    check current(Db()) == "/"
    check current(Db().navigate("/a").navigate("/b")) == "/b"

  test "link takes anything with a path":
    check link(home, text("Home")).prop("to") == "/home"
