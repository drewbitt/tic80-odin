#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# -vet already covers shadowing, unused variables/imports, using-stmt and casts.
VET=(-vet -vet-tabs -strict-style -warnings-as-errors)
TARGET=(-target:freestanding_wasm32 -no-entry-point)
WASM_MEMORY_BYTES=$((4 * 64 * 1024))
TIC_RAM_BYTES=$((96 * 1024))
STACK_BYTES=$((10 * 1024))
LINK="--import-memory --initial-memory=$WASM_MEMORY_BYTES --max-memory=$WASM_MEMORY_BYTES --global-base=$TIC_RAM_BYTES --no-stack-first -z stack-size=$STACK_BYTES --no-entry"
RELEASE=(-o:speed -no-bounds-check -disable-assert -no-type-assert
  -extra-linker-flags:"$LINK --strip-all --compress-relocations")
DEBUG=(-o:minimal -extra-linker-flags:"$LINK")
# TIC-80 1.4.1 does not round-trip a binary that fills all four 64 KiB banks.
MAX_WASM_SIZE=262143

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

need() {
  command -v "$1" >/dev/null || die "$1 is missing from PATH. Run mise install or install it manually."
}

make_stage() {
  stage=$(mktemp -d "$PWD/.tic80-build.XXXXXX")
  trap 'rm -rf -- "$stage"' EXIT
}

wasm_size() {
  local size
  size=$(wc -c < "$1")
  (( size > 0 && size <= MAX_WASM_SIZE )) ||
    die "WASM is $((size)) bytes. Packable size is 1 to $MAX_WASM_SIZE bytes with TIC-80 1.4.1."
  printf '%d\n' "$size"
}

build() {
  local size
  need odin
  need wasm-ld
  odin build . "${TARGET[@]}" -out:"$stage/cart.wasm" "${VET[@]}" "$@"
  size=$(wasm_size "$stage/cart.wasm")
  printf 'built cart.wasm (%d bytes, %d bytes below the pack limit)\n' "$size" "$((MAX_WASM_SIZE - size))"
}

need_pack_tools() {
  need tic80
  if command -v gtimeout >/dev/null; then
    timeout_cmd='gtimeout'
  elif command -v timeout >/dev/null; then
    timeout_cmd='timeout'
  else
    die 'Packing requires GNU timeout. On macOS, install coreutils.'
  fi
}

pack() {
  local prepare out
  local -a expected=('cart.wasm imported :)' 'cart cart.tic saved!' 'cart cart.tic loaded!' 'verified.binary exported :)')
  if [[ -f cart.tic ]]; then
    cp cart.tic "$stage/assets.tic"
    prepare='load assets.tic'
    expected+=('cart assets.tic loaded!')
  else
    printf '%s\n' '-- script: wasm' '-- title: Odin / TIC-80' > "$stage/metadata.lua"
    prepare='new wasm & import code metadata.lua'
    expected+=('new cart has been created' 'metadata.lua imported :)')
  fi

  # TIC-80 can exit 0 after a failed command. Reopen the staged save and
  # compare its exported binary before publishing anything.
  local status=0
  out=$("$timeout_cmd" -k 5 30 tic80 --cli --fs="$stage" --cmd \
    "$prepare & import binary cart.wasm & save cart.tic & load cart.tic & export binary verified.binary & exit" 2>&1) || status=$?
  local line
  for line in "${expected[@]}"; do
    if ! grep -Fxq "$line" <<<"$out"; then
      status=1
      break
    fi
  done
  if (( status != 0 )) || ! cmp -s "$stage/cart.wasm" "$stage/verified.binary"; then
    printf '%s\n' "$out" >&2
    die 'pack: could not save and verify cart.tic'
  fi
}

publish_wasm() (
  make_stage
  build "$@"
  mv -f "$stage/cart.wasm" cart.wasm
)

publish_cart() (
  local mode=$1
  need_pack_tools
  if [[ ! -f cart.wasm ]]; then
    publish_wasm "${RELEASE[@]}"
  fi
  make_stage
  cp cart.wasm "$stage/cart.wasm"
  wasm_size "$stage/cart.wasm" >/dev/null
  if [[ $mode == pack ]]; then
    command -v node >/dev/null || die 'Packing a shareable cart requires Node.js on PATH.'
    # A rebuild can replace cart.wasm while packing. Verify the staged copy.
    "$timeout_cmd" -k 5 30 node verify.mjs "$stage/cart.wasm"
  fi
  pack
  mv -f "$stage/cart.tic" cart.tic
  echo 'packed cart.tic'
)

smoke() {
  local out status=0
  need_pack_tools
  make_stage
  build "${RELEASE[@]}" -define:TIC80_SMOKE=true
  pack
  out=$("$timeout_cmd" -k 5 30 tic80 --cli --skip --fs="$stage" "$stage/cart.tic" 2>&1) || status=$?
  printf '%s\n' "$out"
  if (( status != 0 )) || grep -Eqi '^[[:space:]]*error:' <<<"$out" || ! grep -Fxq 'ODIN SMOKE OK' <<<"$out"; then
    die "smoke: cart did not finish cleanly (TIC-80 status $status)"
  fi
  echo "smoke: ok"
}

case "${1:-build}" in
  build) publish_wasm "${RELEASE[@]}" ;;
  debug) publish_wasm "${DEBUG[@]}" ;;
  check) need odin; odin check . "${TARGET[@]}" "${VET[@]}" ;;
  test) need odin; odin test tests "${VET[@]}" ;;
  pack) publish_cart pack ;;
  smoke) smoke ;;
  run)
    publish_cart run
    # --keepcmd replays the command on every Ctrl+R, picking up a fresh cart.wasm.
    exec tic80 --skip --fs=. --keepcmd --cmd "load cart.tic & import binary cart.wasm & run"
    ;;
  *) echo "usage: $0 [build|debug|check|test|pack|smoke|run]" >&2; exit 2 ;;
esac
