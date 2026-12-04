# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

**Write TIC-80 WASM cartridges in [Odin](https://odin-lang.org).**

TIC-80's WASM lane ships starter templates for C, C++, D, Go (TinyGo), Nim, Rust
and Zig. Odin has working `wasm32` output and no template — this is one, verified
end to end against TIC-80 1.4.1 on wasm3.

The demo is 96 bouncing particles, a rounded-rect panel and a player circle in a
**2.4 KiB** cartridge. No runtime, no garbage collector, no allocator.

```
cart odindemo.tic loaded!
Initializing WASM3 runtime 0x14ebfa0d9010
ODIN CART BOOTED
```

## Requirements

- **Odin** `dev-2026-12` or newer (`freestanding_wasm32` target)
- **`wasm-ld`** on `PATH` — Odin ships no WASM linker
- **TIC-80** 1.4+ on `PATH` to import and run the cart

### Getting the toolchain

With [mise](https://mise.jdx.dev) — pinned in `mise.toml`, one command:

```sh
mise install          # odin dev-2026-12
mise run build        # or: mise run run / verify / check
```

`wasm-ld` is not a mise tool; pick whichever install path your OS has:

| Platform | Command | Size |
|---|---|---|
| Debian / Ubuntu | `sudo apt install lld` | ~31 MB (lld + libLLVM) |
| macOS | `brew install lld` | similar |
| No root | [wasi-sdk](https://github.com/WebAssembly/wasi-sdk/releases) tarball, add `bin/` to `PATH` | ~190 MB |

Any LLVM `lld` from 15 onward works; the wasi-sdk route is only attractive when
you cannot install system packages, since none of the sysroot is used.

## Build

```sh
./build.sh            # writes cart.wasm
./build.sh run        # ...and imports it into cart.tic, then runs it
```

Or by hand:

```sh
odin build . -target:freestanding_wasm32 -out:cart.wasm -no-entry-point \
  -extra-linker-flags:"--import-memory --initial-memory=262144 --max-memory=262144 \
  -z stack-size=106496 --stack-first --no-entry"
```

## Why those linker flags

TIC-80 owns the first **96 KiB** of linear memory. Every tick it copies its RAM
into the module's memory, runs `TIC`, then copies back — so a cart that puts its
stack or statics at address 0 corrupts the tilemap.

`--stack-first` with `-z stack-size=106496` places the stack at the bottom,
starting above the reserved region, and `--import-memory` makes the module use
TIC-80's memory instead of allocating its own. `--initial-memory`/`--max-memory`
match TIC-80's four pages exactly.

## Verify without a display

`verify.mjs` instantiates the module in Node with a stub `env`, fills TIC's
96 KiB with `0xAA`, runs `BOOT` and five ticks, then asserts:

- imports are exactly `env.memory` plus API functions
- every string pointer passed to `print`/`trace` is `>= 98304`
- nothing wrote into the first 96 KiB

```sh
node verify.mjs
```

## API coverage: 50 of 63 functions

`src/api/wasm.c` links exactly 50 names for WASM carts. These exist only on the
Lua and JavaScript lanes and **cannot be called from Odin**:

```
fft  fftr  fftrs  ffts  vqt  vqts  vqtsw  vqtw  vqtr  vqtrs  vqtrsw  vqtrw  reset
```

If you need an FFT-driven visualiser or a synth, this lane is closed to you —
that is a host-side omission, not a binding gap.

## Signatures that differ from the C header

The C template header (`templates/c/src/tic80.h`) and the actual wasm linker
table disagree in four places. `tic80.odin` follows `wasm.c`:

| Function | C header | What wasm actually links |
|---|---|---|
| `fset` | returns `int32_t` | returns nothing |
| `rrect` / `rrectb` | 6 args | `(x, y, w, h, color, radius, exponent: f32)` |
| `pmem` | `(int32_t)` | `(i64) -> i32` |
| `time` | integer | `f32` |

Getting one of these wrong produces only `function signature mismatch` from
wasm3, with no function name.

## Odin-specific gotchas

- The target is **`freestanding_wasm32`**, not `wasm32-freestanding`.
- The foreign block needs an explicit convention or the compiler refuses:
  `@(default_calling_convention = "c") foreign env { ... }`
- `map` is an Odin keyword, so it is exposed as
  `@(link_name = "map") map_ :: proc(...) ---`.
- Export callbacks with `@(export) BOOT` / `@(export) TIC`.
- Use `i32` for `bool` returns: TIC-80's raw linker table treats them as `i`.

## Cartridge limits

240×136, 16 colors, 256 sprites + 256 tiles, 4 sound channels, **256 KiB
compiled binary**, 96 KiB RAM shared with the console. The Odin demo leaves
plenty of headroom; the compiler emits no runtime unless you use one.

## License

MIT — see [LICENSE](LICENSE). The binding signatures derive from TIC-80's
`templates/c/src/tic80.h` and `src/api/wasm.c` (MIT, © TIC-80 contributors).
