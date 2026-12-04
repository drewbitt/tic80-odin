#!/usr/bin/env bash
# Build the cart, run the host tests, or launch it in TIC-80.
#
#   ./build.sh          # vet + build cart.wasm
#   ./build.sh test     # run the host-side tests (needs a native clang)
#   ./build.sh run      # build, import into cart.tic, and run in TIC-80
set -euo pipefail
cd "$(dirname "$0")"

VET=(-vet -vet-style -vet-shadowing -vet-semicolon -vet-unused -vet-using-stmt)
WASM=(
  -target:freestanding_wasm32
  -out:cart.wasm
  -no-entry-point
  -extra-linker-flags:"--import-memory --initial-memory=262144 --max-memory=262144 -z stack-size=106496 --stack-first --no-entry"
)

case "${1:-build}" in
  test)
    odin test tests "${VET[@]}"
    ;;
  run)
    odin build . "${WASM[@]}" "${VET[@]}"
    echo "built cart.wasm ($(wc -c < cart.wasm) bytes)"
    command -v tic80 >/dev/null || { echo "tic80 not on PATH" >&2; exit 1; }
    tic80 --skip --fs=. --cmd "load cart.tic & import binary cart.wasm & save cart.tic & run"
    ;;
  *)
    odin build . "${WASM[@]}" "${VET[@]}"
    echo "built cart.wasm ($(wc -c < cart.wasm) bytes)"
    ;;
esac
