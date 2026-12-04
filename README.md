# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

TIC-80 ships WASM starter templates for C, C++, D, Go, Nim, Rust and Zig. Odin
wasn't on the list, so I wrote one. The demo is 96 bouncing particles and a
player circle in a **1.4 KiB** cartridge, running on the console's wasm3 runtime
with no garbage collector, no allocator and no runtime preamble.

```
$ ./build.sh run
built cart.wasm (1425 bytes)
cart cart.tic saved!
ODIN CART BOOTED
```

## Quick start

1. Install Odin `dev-2026-12` or newer. With [mise](https://mise.jdx.dev):
   `mise install`.
2. Put `wasm-ld` on your `PATH`. `sudo apt install clang lld` (~31 MB) or
   `brew install lld`; without root, use a
   [wasi-sdk](https://github.com/WebAssembly/wasi-sdk/releases) tarball (~190 MB)
   and add its `bin/` to `PATH`. Any LLVM lld from 15 up works.
3. `./build.sh run` builds, imports the module into `cart.tic` and starts TIC-80.

`./build.sh` alone writes `cart.wasm`. `./build.sh debug` keeps bounds checks and
asserts; `./build.sh test` runs the host tests and needs a native `clang`.

## What's in the box

```
cart.odin             callbacks and drawing; the only file that touches the console
tic80.odin            the 50 API bindings, corrected against wasm.c
game/game.odin        pure logic: World, tick(), bounds. No FFI, no globals
tests/game_test.odin  @(test) procs; separate package so the cart never sees them
verify.mjs            headless ABI check
build.sh              build / debug / test / run
mise.toml             pinned Odin, task runner
ols.json              language server settings
odinfmt.json          formatter settings
```

`game/` has no console dependency. That's what lets `odin test tests` compile and
run on `linux_amd64` while only `cart.odin` is wasm-specific.

## The linker flags

TIC-80 owns the first 96 KiB of linear memory and copies its RAM in and out
around every tick. A cart that puts its stack or statics at address 0 overwrites
the tilemap, which looks like a graphics bug and isn't.

`--stack-first` with `-z stack-size=106496` starts the stack above that region.
`--import-memory` makes the module use TIC-80's memory rather than allocating its
own, and `--initial-memory`/`--max-memory` match the console's four pages exactly.

## Build sizes

| Flags | cart.wasm |
|---|---|
| default (debug) | ~3.0 KiB |
| `-o:speed` (what `./build.sh` uses) | **~1.4 KiB** |
| `-o:speed -no-bounds-check -disable-assert` | ~1.4 KiB |

Optimisation halves the binary and costs nothing here, so release builds use it.
Dropping bounds checks and asserts doesn't shrink the module further, so it isn't
worth the lost safety. Exact byte counts drift a few bytes between lld versions.

## Tests

Four `@(test)` procs cover the logic: deterministic world creation, particles
staying in bounds over 1200 ticks, player clamping at all four edges, and frame
accounting. CI runs them on every push.

Two things bit me while setting this up, both worth knowing:

- A `*_test.odin` file inside `game/` is compiled into the cartridge. That drags
  `core:testing`, `core:os` and `core:thread` into a freestanding wasm build and
  fails on undeclared platform constants. Tests have to live in their own
  package, and the sibling import is `import "../game"`, not `import "game"`.
- Host tests link with whichever `clang` is first on `PATH`. With a wasi-sdk
  `clang` there, `odin test` hands x86 objects to `wasm-ld` and dies with
  `unknown file type`.

## Verify without a display

`node verify.mjs` instantiates the module in Node against a stub `env`, fills
TIC-80's 96 KiB with `0xAA`, runs `BOOT` and eight ticks, then checks that the
imports are only `env.memory` plus API functions, every string pointer lands at
or above 98304, and nothing wrote into the reserved region.

wasm3 reports signature drift as `function signature mismatch` with no function
name, so this harness is the difference between a two-minute fix and a rebuild
loop.

## API coverage: 50 of 63

`src/api/wasm.c` links 50 names for wasm carts. These are Lua/JS only and can't
be called from Odin at all:

```
fft  fftr  fftrs  ffts  vqt  vqts  vqtsw  vqtw  vqtr  vqtrs  vqtrsw  vqtrw  reset
```

That rules out FFT-driven visuals and synth carts in any compiled language, not
just this one.

## Signatures that differ from the C header

`templates/c/src/tic80.h` and the actual linker table disagree in four places.
`tic80.odin` follows `wasm.c`:

| Function | C header | What wasm links |
|---|---|---|
| `fset` | returns `int32_t` | returns nothing |
| `rrect` / `rrectb` | 6 args | `(x, y, w, h, color, radius, exponent: f32)` |
| `pmem` | `(int32_t)` | `(i64) -> i32` |
| `time` | integer | `f32` |

## Odin gotchas

- Target is `freestanding_wasm32`, not `wasm32-freestanding`.
- The foreign block needs `@(default_calling_convention = "c")` or the compiler
  refuses to build for wasm.
- `map` is a keyword, so it's exposed as `@(link_name = "map") map_ :: proc(...) ---`.
- Export callbacks with `@(export) BOOT` and `@(export) TIC`.
- Bool results from TIC-80's linker table are `i32`; declare them that way.

## Tooling

`mise run build`, `mise run test`, `mise run check`, `mise run verify`,
`mise run run`. `odin check . -target:freestanding_wasm32 -no-entry-point` type
checks in about 20 ms without a linker, and that's what CI runs first.

Editor support is [OLS](https://github.com/DanielGavin/ols), which also ships
`odinfmt`; `ols.json` and `odinfmt.json` here are the settings I use. Builds run
with `-vet-style -vet-semicolon -vet-shadowing -vet-unused -vet-using-stmt`, so
stray semicolons and space indentation fail fast. `odin strip-semicolon` fixes
inherited code that trips it.

## Cartridge limits

240×136 pixels, 16 colours, 256 sprites plus 256 map tiles, 4 sound channels,
256 KiB of compiled binary and 96 KiB of RAM shared with the console.

## License

MIT. The binding signatures come from TIC-80's `templates/c/src/tic80.h` and
`src/api/wasm.c`, both MIT.
