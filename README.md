# stack

A UI stack in [Nim](https://nim-lang.org) 2.4.2: views as data, file-based routes, and a fact log that peers sync
with patches.

| Module | What it is |
| --- | --- |
| [`stack/data`](src/stack/data.nim) | The fact log (`Db`), `Source` and `Replica`, patches and their wire format |
| [`stack/ui`](src/stack/ui.nim) | `View`, `text`, `vstack`, `hstack`, and rendering by rules |
| [`stack/ui_web`](src/stack/ui_web.nim) | Views as HTML |
| [`stack/ui_apple`](src/stack/ui_apple.nim) | Views as SwiftUI |
| [`stack/router`](src/stack/router.nim) | Routes from a folder of pages (`routeEnum`, `routePages`), links and navigation |
| [`stack/router_web`](src/stack/router_web.nim) | Writes routes as HTML pages; compiled with `nim js`, runs them as a single-page app |

[`docs/`](docs) is the docs site, built with the stack: each file in `docs/app/` is a page. [`devtools/`](devtools)
is the Stack Explorer browser extension, which shows a page's fact log.

`nim.cfg` puts `src/` on the path, so everything in the repo imports `stack/...`.

```bash
nim r tests/tstack.nim
```

```bash
nim js -r -d:nodejs tests/tstack.nim
```

```bash
nim r docs/main.nim && nim js -d:release -o:build/docs/app.js docs/main.nim
```

```bash
nim js -d:release -o:devtools/extension/app.js devtools/panel.nim
```

The docs site is then in `build/docs`, and the extension can be loaded unpacked from `devtools/extension`.
