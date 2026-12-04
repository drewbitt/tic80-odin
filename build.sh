#!/usr/bin/env bash
# ./build.sh [build|debug|test|run] — compiles cart.wasm and drives TIC-80.
set -euo pipefail
cd "$(dirname "$0")"
command -v odin >/dev/null || { echo "odin not on PATH — run: mise install" >&2; exit 1; }

VET=(-vet -vet-style -vet-shadowing -vet-semicolon -vet-unused -vet-using-stmt)
WASM=(
  -target:freestanding_wasm32
  -out:cart.wasm
  -no-entry-point
  -extra-linker-flags:"--import-memory --initial-memory=262144 --max-memory=262144 -z stack-size=106496 --stack-first --no-entry"
)

build() {
  odin build . "${WASM[@]}" "${VET[@]}" "$@"
  printf 'built cart.wasm (%s bytes)\n' "$(wc -c < cart.wasm)"
}

case "${1:-build}" in
  debug) build ;;
  test)
    # wasi-sdk's clang only targets wasm; Odin needs a native one for host tests.
    if [[ "$(clang -dumpmachine 2>/dev/null)" == *wasm* ]]; then
      [[ -x /usr/bin/clang ]] || { echo "host tests need a native clang" >&2; exit 1; }
      PATH="/usr/bin:$PATH"
    fi
    odin test tests "${VET[@]}"
    ;;
  run)
    build -o:speed
    command -v tic80 >/dev/null || { echo "tic80 not on PATH" >&2; exit 1; }
    tic80 --skip --fs=. --cmd "load cart.tic & import binary cart.wasm & save cart.tic & run"
    ;;
  *)     build -o:speed ;;
esac
