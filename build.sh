#!/usr/bin/env bash
# Build the cart, run the host tests, or launch it in TIC-80.
#
#   ./build.sh          # vet + optimised build (cart.wasm, ~1.4 KiB)
#   ./build.sh debug    # unoptimised build with bounds checks and asserts
#   ./build.sh test     # host-side tests for the game package (needs clang)
#   ./build.sh run      # build, import into cart.tic, run in TIC-80
set -euo pipefail
cd "$(dirname "$0")"

command -v odin >/dev/null || {
  echo "odin not on PATH — run: mise install" >&2
  exit 1
}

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
    # Odin links host binaries with `clang`. When the first clang on PATH is
    # wasi-sdk's, it targets wasm and hands x86 objects to wasm-ld, so switch to
    # the system compiler for host builds.
    triple="$(clang -dumpmachine 2>/dev/null || true)"
    if [[ "$triple" == *wasm* ]]; then
      if [[ -x /usr/bin/clang ]]; then
        PATH="/usr/bin:$PATH"
      else
        echo "host tests need a native clang; the first clang on PATH targets $triple" >&2
        exit 1
      fi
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
