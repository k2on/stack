## Run with: nim r crates/router/tests/trouter.nim
import std/unittest
import data, router, ui

type Place = enum home
proc path(p: Place): string = "/home"

suite "router":
  test "navigate and current":
    check current(Db()) == "/"
    check current(Db().navigate("/a").navigate("/b")) == "/b"

  test "link takes anything with a path":
    check link(home, text("Home")).prop("to") == "/home"
