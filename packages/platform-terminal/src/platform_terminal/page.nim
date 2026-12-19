## The terminal in a web page: xterm.js (vendored in xterm/, its LICENSE beside it, MIT), sized to fill the window
## in whole cells, in the browser's color scheme, running the app's app.js, which draws in it as in a real terminal
## (ui_platform_terminal's io/browser). The terminal's own colors, light or dark, are xterm.js's theme here.
import std/strutils

const
  xtermJs* = staticRead("xterm/xterm.js")
  xtermCss* = staticRead("xterm/xterm.css")
  xtermLicense* = staticRead("xterm/LICENSE")

const html = """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$title</title>
  <link rel="stylesheet" href="xterm.css">
  <style>
    html, body { margin: 0; height: 100%; overflow: hidden; background: #ffffff; }
    @media (prefers-color-scheme: dark) { html, body { background: #1e1e1e; } }
    #terminal { position: absolute; inset: 4px; }
  </style>
</head>
<body>
  <div id="terminal"></div>
  <script src="xterm.js"></script>
  <script>
    // the terminal's own colors: its foreground and background, and its 16, for light and dark
    const themes = {
      light: { background: '#ffffff', foreground: '#1f1f1f', cursor: '#1f1f1f', selectionBackground: '#b4d5fe',
               black: '#000000', red: '#c91b00', green: '#00a600', yellow: '#a68500', blue: '#0451a5',
               magenta: '#c930c7', cyan: '#00a5b2', white: '#bfbfbf', brightBlack: '#8e8e93',
               brightRed: '#e0403a', brightGreen: '#2eb82e', brightYellow: '#b89600', brightBlue: '#2f6fd6',
               brightMagenta: '#d257d0', brightCyan: '#20b8c4', brightWhite: '#ffffff' },
      dark: { background: '#1e1e1e', foreground: '#d4d4d4', cursor: '#d4d4d4', selectionBackground: '#264f78',
              black: '#000000', red: '#f14c4c', green: '#23d18b', yellow: '#e5e510', blue: '#2472c8',
              magenta: '#bc3fbc', cyan: '#11a8cd', white: '#e5e5e5', brightBlack: '#808080',
              brightRed: '#f14c4c', brightGreen: '#23d18b', brightYellow: '#f5f543', brightBlue: '#4fa3ff',
              brightMagenta: '#d670d6', brightCyan: '#29b8db', brightWhite: '#ffffff' } };
    const scheme = matchMedia('(prefers-color-scheme: dark)');
    const box = document.getElementById('terminal');
    const term = new Terminal({ fontSize: 14, lineHeight: 1, scrollback: 0, cursorBlink: false,
      fontFamily: 'Menlo, "SF Mono", Monaco, Consolas, "DejaVu Sans Mono", monospace', macOptionIsMeta: true,
      rightClickSelectsWord: false, theme: themes[scheme.matches ? 'dark' : 'light'] });
    term.open(box);
    // a right click is the app's, not the browser's menu
    box.addEventListener('contextmenu', e => e.preventDefault(), true);
    const cell = () => term._core._renderService.dimensions.css.cell;
    const fit = () => {
      const { width, height } = cell();
      if (!width || !height) return;
      const cols = Math.max(2, Math.floor(box.clientWidth / width));
      const rows = Math.max(2, Math.floor(box.clientHeight / height));
      if (cols !== term.cols || rows !== term.rows) term.resize(cols, rows);
    };
    fit();
    addEventListener('resize', fit);
    scheme.addEventListener('change', () => { term.options.theme = themes[scheme.matches ? 'dark' : 'light']; });
    window.stackTerm = term;
    // for a tool (platform_web's browser.mjs): where the view with an identifier, or the link to a path, is on
    // the page, in pixels, once it is scrolled to and drawn; null for none
    window.stackFind = (name, link) => {
      const r = window.stackCellsOf?.(name, link);
      return new Promise(resolve => term.write('', () => requestAnimationFrame(() => {
        if (!r || r[2] === 0) return resolve(null);
        const screen = box.querySelector('.xterm-screen').getBoundingClientRect();
        const w = screen.width / term.cols, h = screen.height / term.rows;
        resolve({ x: screen.x + r[0] * w, y: screen.y + r[1] * h, width: r[2] * w, height: r[3] * h });
      })));
    };
  </script>
  <script src="app.js"></script>
</body>
</html>
"""

proc page*(title: string): string =
  ## The page, titled.
  html.replace("$title", title.multiReplace(("&", "&amp;"), ("<", "&lt;")))
