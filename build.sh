#!/usr/bin/env bash
# Build the cart, and optionally import + run it in TIC-80.
set -euo pipefail
cd "$(dirname "$0")"

FLAGS=(
  -target:freestanding_wasm32
  -out:cart.wasm
  -no-entry-point
  -extra-linker-flags:"--import-memory --initial-memory=262144 --max-memory=262144 -z stack-size=106496 --stack-first --no-entry"
)

odin build . "${FLAGS[@]}"
echo "built cart.wasm ($(wc -c < cart.wasm) bytes)"

if [[ "${1:-}" == "run" ]]; then
  command -v tic80 >/dev/null || { echo "tic80 not on PATH" >&2; exit 1; }
  tic80 --skip --fs=. --cmd "load cart.tic & import binary cart.wasm & save cart.tic & run"
fi
