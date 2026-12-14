## The attributes of an element showing a view, from its modifiers (one file each in modifiers/).
import std/[options, strutils]
import ui
import common, modifiers/[font, font_design, color, theme_name]

const modifierAttributes = [fontAttribute, fontDesignAttribute, colorAttribute, themeAttribute]

proc attributes*(view: View, base = ""): string =
  ## The attributes for an element showing this view: the class attribute, with its base class (the primitive's,
  ## e.g. vstack) then one per modifier ui declares, e.g. font-title or fg-secondary, which `stylesheet` styles;
  ## and any others its modifiers set, such as data-theme.
  var classes = if base == "": @[] else: @[base]
  var others = ""
  for m in view.modifiers:
    for attribute in modifierAttributes:
      let a = attribute(m)
      if a.isSome:
        if a.get.name == "class": classes.add a.get.value
        else: others.add " " & a.get.name & "=\"" & escapeAttribute(a.get.value) & "\""
  if classes.len > 0: result.add " class=\"" & classes.join(" ") & "\""
  result.add others

proc modifierCss*(): seq[ClassRule] = fontCss() & fontDesignCss() & colorCss()
  ## The rules for the classes modifiers add.
