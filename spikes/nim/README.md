# Nim player spike

The demo player app written in Nim instead of Rust, to try Nim as the one language for app code: logic, queries
and views. It checks two things:

- **One source, two outputs for views.** A `view` macro turns a small view DSL into a proc that renders HTML at
  runtime (the dynamic/dev path) and, while compiling, writes the same view as SwiftUI (the static path).
- **Same behaviour everywhere.** The native binary and the Wasm module both match the Rust player in
  [`reference/`](reference) byte for byte on random event streams.

## Files

| File | What it is |
| --- | --- |
| [`views.nim`](views.nim) | The `view` macro: `vstack:` / `hstack:` blocks, `text expr`, `for i in 0 ..< count:` |
| [`player.nim`](player.nim) | The app: facts, update rules, patch encoding, queries and the view |
| [`traps.c`](traps.c) | Wasm only: turns the C runtime's exits and prints into traps, so the module has no imports |
| [`build.sh`](build.sh) | Builds `build/player`, `build/player.wasm` and `build/player.swift` |
| [`check.sh`](check.sh) | Compares Nim (native and Wasm) against Rust on random event streams from [`gen.py`](gen.py) |
| [`reference/`](reference) | The Rust player, built on this repo's `data` and `ui` crates |
| [`wasm-run/`](wasm-run) | Runs a player `.wasm` in the wasmi interpreter, with no imports provided |

The view:

```nim
view player:
  vstack:
    text status()
    text progress()
    text countLabel()
    for i in 0 ..< trackCount():
      hstack:
        text marker(i)
        text title(i)
```

and the SwiftUI the macro writes from it:

```swift
struct PlayerView: View {
    let app: App
    var body: some View {
        VStack {
            Text(app.status())
            Text(app.progress())
            Text(app.countLabel())
            ForEach(0..<app.trackCount(), id: \.self) { i in
                HStack {
                    Text(app.marker(i))
                    Text(app.title(i))
                }
            }
        }
    }
}
```

A form the macro doesn't know is a compile error at that line of the view.

## Running it

Needs [Nim 2.4.2](https://nim-lang.org/install.html), and for the Wasm build clang 18 with wasi-libc (on Debian
and Ubuntu: `clang-18`, `lld-18`, `wasi-libc` and `libclang-rt-18-dev-wasm32`). `build.sh` reads `NIM`, `CLANG`,
`WASI_SYSROOT` and `CLANG_RT` if they're somewhere else.

```bash
./check.sh
```

## Results

On this machine (Linux x64):

- `./check.sh 300 30`: **0 mismatches** in 300 streams of 30 events, for the native binary and for the Wasm module
  under wasmi.
- `build/player.wasm` is 52 KB and imports nothing; it exports `memory`, `alloc` and `step`.
- Rebuild after editing `player.nim` (a real code change), measured with `build.sh`:

  | | native | Wasm |
  | --- | --- | --- |
  | full | ~0.94 s | ~0.85 s |
  | `IC=--incremental:on` | ~0.70 s | ~0.60 s |

  The app is one module, so an edit recompiles all of it; splitting the view from the logic should cut this.
  Edits that don't change the code (whitespace) rebuild in ~0.1 s incrementally.

## Notes on matching Rust

- Integers are `int64` everywhere, so native and Wasm (32-bit) agree.
- `parseLong`, `saturatingAdd` and `remEuclid` reproduce Rust's `str::parse::<i64>`, `saturating_add` and
  `rem_euclid`.
- Progress uses `formatFloat(x, ffDecimal, 1)`, which rounds the exact binary value of the float like Rust's
  `{:.1}`: a 270 ms tick gives 0.15%, stored as 0.1499…, which both print as `0.1`.
