#!/bin/sh
# Builds the Nim player into build/:
#   build/player       native binary (one event per stdin line)
#   build/player.wasm  Wasm module with no imports, exporting alloc and step
#   build/player.swift SwiftUI written by the view macro while compiling
# Usage: ./build.sh [native|wasm|all] (default all). Set IC=--incremental:on for Nim's incremental mode.
# Needs Nim 2.4.2 ($NIM), and for Wasm clang 18 with wasi-libc ($CLANG, $WASI_SYSROOT, $CLANG_RT).
set -eu
cd "$(dirname "$0")"
NIM=${NIM:-nim}
CLANG=${CLANG:-clang-18}
WASI_SYSROOT=${WASI_SYSROOT:-/usr}
CLANG_RT=${CLANG_RT:-/usr/lib/llvm-18/lib/clang/18/lib/wasi/libclang_rt.builtins-wasm32.a}
IC=${IC:-}
what=${1:-all}
mkdir -p build
here=$(pwd)

if [ "$what" = native ] || [ "$what" = all ]; then
  $NIM c -d:release --hints:off $IC -d:swiftDir="$here/build" --nimcache:build/cache-native -o:build/player player.nim
fi

if [ "$what" = wasm ] || [ "$what" = all ]; then
  $CLANG --target=wasm32-wasi --sysroot="$WASI_SYSROOT" -isystem "$WASI_SYSROOT/include/wasm32-wasi" -O2 -c traps.c -o build/traps.o
  $NIM c -d:release -d:wasm -d:noSignalHandler --cpu:wasm32 --os:any --mm:arc -d:useMalloc --noMain:on --threads:off \
    --hints:off --opt:size $IC -d:swiftDir="$here/build" \
    --cc:clang --clang.exe="$CLANG" --clang.linkerexe="$CLANG" \
    --passC:"--target=wasm32-wasi --sysroot=$WASI_SYSROOT -isystem $WASI_SYSROOT/include/wasm32-wasi -w" \
    --passL:"--target=wasm32-wasi -nostartfiles -Wl,--no-entry -Wl,--strip-all -Wl,--gc-sections -L$WASI_SYSROOT/lib/wasm32-wasi $here/build/traps.o -lc -lm $CLANG_RT" \
    --nimcache:build/cache-wasm -o:build/player.wasm player.nim
fi
