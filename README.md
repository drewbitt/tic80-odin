# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

TIC-80 cartridge template for [Odin](https://odin-lang.org). Builds a WASM
module for the console's wasm3 runtime with no runtime, GC or allocator. The
demo is a particle field and a player circle to replace.

```sh
mise install
./build.sh run
```

| Command | Does |
|---|---|
| `./build.sh` | build `cart.wasm` |
| `./build.sh debug` | build with bounds checks and asserts |
| `./build.sh test` | run the host tests |
| `./build.sh run` | build, import into `cart.tic`, launch |

Without mise: Odin `dev-2026-12`, `wasm-ld` on `PATH`, TIC-80 1.4+.

## Layout

```
cart.odin      BOOT and TIC, drawing
tic80.odin     TIC-80 API bindings
game/          logic only, no console calls
tests/         host tests for game/
verify.mjs     headless ABI check
build.sh       build script
mise.toml      toolchain pins and tasks
```

`game/` makes no console calls, so `odin test tests` runs it natively. Tests need
their own package: a `*_test.odin` inside `game/` would be compiled into the cart.

## Memory

TIC-80 owns the first 96 KiB of linear memory and swaps its RAM around every
tick, so the stack has to start above that region. `build.sh` passes
`--stack-first`, `-z stack-size=106496`, `--import-memory` and the four-page
limits. Move the stack back to address 0 and the cart overwrites the tilemap
instead of failing loudly.

## API coverage

WASM carts link 50 of the 63 functions. Missing: `fft*`, `vqt*` and `reset`,
which are Lua/JS only.

## Signatures

`templates/c/src/tic80.h` disagrees with `src/api/wasm.c` in four places, and
`tic80.odin` follows `wasm.c`.

| Function | Header | Linked |
|---|---|---|
| `fset` | returns `int32_t` | returns nothing |
| `rrect`, `rrectb` | 6 args | adds `radius`, `exponent: f32` |
| `pmem` | `(int32_t)` | `(i64) -> i32` |
| `time` | integer | `f32` |

## License

MIT.
