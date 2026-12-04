#!/usr/bin/env bash
# ./build.sh [build|debug|check|test|smoke|run] — compiles cart.wasm and drives TIC-80.
set -euo pipefail
cd "$(dirname "$0")"
command -v odin >/dev/null || { echo "odin not on PATH — run: mise install" >&2; exit 1; }

# -vet already covers shadowing, unused variables/imports, using-stmt and casts.
VET=(-vet -vet-tabs -strict-style -warnings-as-errors)
TARGET=(-target:freestanding_wasm32 -no-entry-point)
LINK='--import-memory --initial-memory=262144 --max-memory=262144 -z stack-size=106496 --stack-first --no-entry'
RELEASE=(-o:speed -no-bounds-check -disable-assert -no-type-assert)

build() {
  odin build . "${TARGET[@]}" -out:cart.wasm -extra-linker-flags:"$LINK" "${VET[@]}" "$@"
  printf 'built cart.wasm (%s bytes)\n' "$(wc -c < cart.wasm)"
}

need_tic80() {
  command -v tic80 >/dev/null || { echo "tic80 not on PATH — run: mise install" >&2; exit 1; }
}

# cart.tic keeps sprites, map, sfx and music; importing only swaps the code.
pack() {
  # A named save over an existing file waits on an overwrite prompt; bare `save` doesn't.
  local cmd='new wasm & import binary cart.wasm & save cart.tic & exit'
  [[ -f cart.tic ]] && cmd='load cart.tic & import binary cart.wasm & save & exit'
  timeout -k 5 30 tic80 --cli --fs=. --cmd "$cmd" >/dev/null
}

case "${1:-build}" in
  build) build "${RELEASE[@]}" ;;
  debug) build -o:minimal ;;
  check) odin check . "${TARGET[@]}" "${VET[@]}" ;;
  test) odin test tests "${VET[@]}" ;;
  smoke)
    need_tic80
    [[ -f cart.wasm ]] || build "${RELEASE[@]}"
    pack
    # TIC-80 exits 0 even when a cart fails to load, so judge by its output.
    out=$(SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout -k 5 30 tic80 --cli --skip --fs=. cart.tic 2>&1) || true
    printf '%s\n' "$out"
    if grep -qi error <<<"$out" || ! grep -q 'ODIN CART BOOTED' <<<"$out"; then
      echo "smoke: cart did not boot cleanly" >&2
      exit 1
    fi
    echo "smoke: ok"
    ;;
  run)
    need_tic80
    [[ -f cart.wasm ]] || build "${RELEASE[@]}"
    pack
    # --keepcmd replays the command on every Ctrl+R, picking up a fresh cart.wasm.
    tic80 --skip --fs=. --keepcmd --cmd "load cart.tic & import binary cart.wasm & run"
    ;;
  *) echo "usage: $0 [build|debug|check|test|smoke|run]" >&2; exit 2 ;;
esac
