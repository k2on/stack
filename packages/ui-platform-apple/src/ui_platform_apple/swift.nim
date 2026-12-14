## What the Apple platform's primitives and modifiers share: Swift literals, props, and the rule types.
import std/[options, strutils]

proc swiftString*(s: string): string =
  ## A Swift string literal.
  result = "\""
  for c in s:
    case c
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    of '\0': result.add "\\0"
    of '\1'..'\8', '\11', '\12', '\14'..'\31', '\127': result.add "\\u{" & toHex(ord(c), 2) & "}"
    else: result.add c
  result.add "\""

type
  SwiftRule* = proc (view: string, props: seq[(string, string)], children: string): Option[string]
    ## The SwiftUI for a primitive, from the props it was given as Swift expressions (a String or an Int) and its
    ## children's code, or none if it isn't this rule's. A package that declares primitives gives a rule for them.
  SwiftModifier* = proc (name: string, props: seq[(string, string)]): Option[string]
    ## The SwiftUI modifier call for a modifier (".font(.title)"), from its props as Swift expressions, or none if
    ## it isn't this rule's. A prop enum's fixed value comes as its case (.title), else as the String in the model.

proc prop*(props: seq[(string, string)], name: string): Option[string] =
  ## The Swift expression for a prop, if it was given.
  for (k, v) in props:
    if k == name: return some(v)

proc themed*(value, typ, label: string): string =
  ## A prop enum's value as the theme's: .title as Font(style: .title), a model's String as
  ## Font(styleNamed: model.x).
  if value.startsWith("."): typ & "(" & label & ": " & value & ")" else: typ & "(" & label & "Named: " & value & ")"
