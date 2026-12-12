#!/bin/sh
# Checks the Nim player against the Rust one, byte for byte, on random event streams:
# natively, and as Wasm in the wasmi interpreter. Usage: ./check.sh [streams] [events per stream] (default 300 30).
set -eu
cd "$(dirname "$0")"
streams=${1:-300}
events=${2:-30}
./build.sh
cargo build --release --quiet --manifest-path reference/Cargo.toml
cargo build --release --quiet --manifest-path wasm-run/Cargo.toml
mkdir -p build/streams
bad=0
seed=1
while [ "$seed" -le "$streams" ]; do
  python3 gen.py "$seed" "$events" > build/streams/in
  reference/target/release/native < build/streams/in > build/streams/want
  build/player < build/streams/in > build/streams/native
  wasm-run/target/release/wasm-run build/player.wasm < build/streams/in > build/streams/wasm 2>/dev/null
  cmp -s build/streams/want build/streams/native || { echo "native differs on seed $seed"; bad=$((bad + 1)); }
  cmp -s build/streams/want build/streams/wasm || { echo "wasm differs on seed $seed"; bad=$((bad + 1)); }
  seed=$((seed + 1))
done
echo "$streams streams of $events events: $bad mismatches"
[ "$bad" -eq 0 ]
