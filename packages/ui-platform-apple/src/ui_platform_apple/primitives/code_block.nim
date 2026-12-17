## codeBlock(code, language): a CodeBlock (code_block.swift), the code colored by the core's highlighter.
import ../swift

proc swift*(props: Props, children: string): string =
  "CodeBlock(code: " & props.prop("code") & ", language: " & props.prop("language") & ")"
