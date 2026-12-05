#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

memory='(import "env" "memory" (memory 4 4))'
tic='(func (export "TIC"))'

write_wasm() {
  printf '(module %s)\n' "$*" > "$work/cart.wat"
  wasm-tools parse "$work/cart.wat" -o "$work/cart.wasm"
}

verify_fails() {
  local expected=$1 out
  shift
  write_wasm "$@"
  if out=$(node "$root/verify.mjs" "$work/cart.wasm" 2>&1) || ! grep -Fq "$expected" <<<"$out"; then
    printf 'expected verification failure containing %s\n%s\n' "$expected" "$out" >&2
    exit 1
  fi
}

write_wasm "$memory" '(import "env" "pmem" (func (param i32 i64) (result i32)))' "$tic"
node verify.mjs "$work/cart.wasm"
write_wasm "$memory" \
  '(func (export "BOOT") i32.const 0xff80 i32.load i32.const 0xff84 i32.load i32.or i32.const 0xff88 i32.load i32.or if unreachable end)' \
  "$tic"
node verify.mjs "$work/cart.wasm"
verify_fails 'Unsupported TIC-80 import env.unknown' "$memory" \
  '(import "env" "unknown" (func))' "$tic"
verify_fails 'env.pmem has signature i(ii), expected i(iI)' "$memory" \
  '(import "env" "pmem" (func (param i32 i32) (result i32)))' "$tic"
verify_fails 'min and max of 4 pages' '(import "env" "memory" (memory 3 4))' "$tic"
verify_fails 'TIC has i(), expected v()' "$memory" '(func (export "TIC") (result i32) i32.const 0)'
verify_fails 'BDR has v(f), expected v(i)' "$memory" "$tic" '(func (export "BDR") (param f32))'
verify_fails 'overwrote TIC-80' "$memory" '(func (export "TIC") i32.const 0 i32.const 0 i32.store8)'
verify_fails 'overwrote TIC-80' "$memory" '(func (export "TIC") i32.const 0xff80 i32.const 1 i32.store8)'
verify_fails 'invalid string pointer 262144' "$memory" '(import "env" "trace" (func (param i32 i32)))' \
  '(func (export "TIC") i32.const 262144 i32.const 0 call 0)'

cp build.sh verify.mjs "$work"
cd "$work"
write_wasm "$memory" "$tic"
bash build.sh pack
cp cart.tic original.tic
write_wasm "$memory" '(func (export "TIC") nop)'
bash build.sh pack
if cmp -s cart.tic original.tic; then
  echo 'pack kept the old cartridge' >&2
  exit 1
fi
cp cart.tic updated.tic

write_wasm "$memory" '(import "env" "unknown" (func))' '(func (export "TIC") call 0)'
if out=$(bash build.sh pack 2>&1) || ! grep -Fq 'Unsupported TIC-80 import env.unknown' <<<"$out"; then
  printf 'expected pack to reject an unknown import\n%s\n' "$out" >&2
  exit 1
fi
cmp cart.tic updated.tic

# TIC-80 exits 0 even if an import fails. Make the real CLI import a missing file.
real_tic80=$(command -v tic80)
mkdir "$work/bin"
cat > "$work/bin/tic80" <<'SH'
#!/usr/bin/env bash
args=("$@")
for i in "${!args[@]}"; do
  args[i]=${args[i]/import binary cart.wasm/import binary missing.wasm}
done
exec "$REAL_TIC80" "${args[@]}"
SH
chmod +x "$work/bin/tic80"
write_wasm "$memory" "$tic"
if out=$(PATH="$work/bin:$PATH" REAL_TIC80="$real_tic80" bash build.sh pack 2>&1) ||
  ! grep -Fq 'pack: could not save and verify cart.tic' <<<"$out"; then
  printf 'expected missing import to fail\n%s\n' "$out" >&2
  exit 1
fi
cmp cart.tic updated.tic

# The verifier and packer must agree on the 1.4.1 binary size limit.
dd if=/dev/zero of=cart.wasm bs=262144 count=1 2>/dev/null
if out=$(node "$root/verify.mjs" cart.wasm 2>&1) || ! grep -Fq 'at most 262143 WASM bytes' <<<"$out"; then
  printf 'expected the verifier to reject a full-size binary\n%s\n' "$out" >&2
  exit 1
fi
if out=$(bash build.sh pack 2>&1) || ! grep -Fq '262144 bytes' <<<"$out"; then
  printf 'expected the packer to reject a full-size binary\n%s\n' "$out" >&2
  exit 1
fi
cmp cart.tic updated.tic
echo 'tooling tests passed'
