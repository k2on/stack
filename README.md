# stack

A UI stack in [Nim](https://nim-lang.org) 2.4.2: views as data, file-based routes, and a fact log that peers sync
with patches.

| Crate | Module | What it is |
| --- | --- | --- |
| [`data`](crates/data) | `data` | The fact log (`Db`), `Source` and `Replica`, patches and their wire format |
| [`ui`](crates/ui) | `ui` | `View`, `text`, `vstack`, `hstack`, and rendering by rules |
| [`ui-platform-web`](crates/ui-platform-web) | `ui_platform_web` | Views as HTML |
| [`ui-platform-apple`](crates/ui-platform-apple) | `ui_platform_apple` | Views as SwiftUI |
| [`router`](crates/router) | `router` | Routes from a folder of pages (the `routeEnum` and `routePages` macros), links and navigation |
| [`router-platform-web`](crates/router-platform-web) | `router_platform_web` | Writes routes as HTML pages; compiled with `nim js`, runs them as a single-page app |

Each crate has its module in `src/` and its tests in `tests/`. [`nim.cfg`](nim.cfg) is the workspace: it puts every
crate's `src/` on the path, so anything in the repo can `import data`, `import ui_platform_web` and so on.

[`docs/`](docs) is the docs site, built with the stack: each file in `docs/src/app/` is a page.
[`devtools/`](devtools) is the Stack Explorer browser extension, which shows a page's fact log.

From the repo root:

```bash
nim test
```

```bash
nim docs
```

```bash
nim devtools
```

`nim test` runs every crate's tests natively and on the JS backend. `nim docs` writes the site to `build/docs`, and
`nim devtools` builds the extension, which can then be loaded unpacked from `devtools/extension`.
