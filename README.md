# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)
[![license](https://img.shields.io/github/license/drewbitt/tic80-odin)](LICENSE)
[![odin](https://img.shields.io/badge/odin-dev--2026--12-5b8def)](https://odin-lang.org)
[![cart](https://img.shields.io/badge/cart-1.4%20KiB-8a2be2)](#build-sizes)

Write TIC-80 cartridges in Odin. The demo is 96 bouncing particles and a player
circle in a 1.4 KiB WASM module on the console's wasm3 runtime.

No runtime, no GC, no allocator. Builds and tests run in CI on every push.

## Quick start

```sh
mise install     # Odin, wasi-sdk (wasm-ld), TIC-80 — pinned in mise.lock
./build.sh run   # build, import into cart.tic, launch
```

No mise? Install Odin `dev-2026-12`, put `wasm-ld` on `PATH` (`apt install lld`
or `brew install lld`), and install TIC-80 1.4+.

| Command | Does |
|---|---|
| `./build.sh` | vet + optimised `cart.wasm` |
| `./build.sh debug` | unoptimised, bounds checks and asserts on |
| `./build.sh test` | host tests for `game/` (needs a native `clang`) |
| `./build.sh run` | build, import, launch |
| `mise run ci` | the four steps CI runs |

## Layout

```
cart.odin             callbacks and drawing — the only console-facing file
tic80.odin            the 50 API bindings, corrected against wasm.c
game/game.odin        pure logic: World, tick(), bounds. No FFI, no globals
tests/game_test.odin  @(test) procs, separate package so the cart never sees them
verify.mjs            headless ABI check
```

`game/` knows nothing about the console, which is why it can be tested on
`linux_amd64` while only `cart.odin` is wasm-specific.

> [!IMPORTANT]
> TIC-80 owns the first 96 KiB of linear memory and copies its RAM in and out
> around every tick. A cart that puts its stack or statics at address 0
> overwrites the tilemap, which looks like a graphics bug and isn't.
>
> `--stack-first` with `-z stack-size=106496` starts the stack above that region,
> `--import-memory` reuses the console's memory, and `--initial-memory`/
> `--max-memory` match its four pages exactly. The flags are in `build.sh`.

## Tests

Four `@(test)` procs cover deterministic world creation, particle bounds over
1200 ticks, player clamping at all four edges, and frame accounting.

<details>
<summary>Two traps that cost me an afternoon</summary>

- A `*_test.odin` file inside `game/` gets compiled into the cartridge. That
  drags `core:testing`, `core:os` and `core:thread` into a freestanding wasm
  build and fails on undeclared platform constants. Tests need their own
  package, and the sibling import is `import "../game"`.
- Odin links host binaries with whichever `clang` is first on `PATH`. A wasi-sdk
  clang only targets wasm, so `odin test` feeds x86 objects to `wasm-ld` and
  dies with `unknown file type`. `build.sh test` checks `clang -dumpmachine`
  and switches to `/usr/bin/clang`.

</details>

## Verify without a display

```console
$ mise run verify
imports  8: memory, trace, cls, rrectb, print, btn, circ, exit
calls    833 in 8 ticks (6 distinct)
strings  9 pointer(s), min 106496
OK — ABI looks right
```

`verify.mjs` instantiates the module against a stub `env`, fills the reserved
96 KiB with `0xAA`, ticks eight frames, and asserts the imports, the pointer
floor, and that nothing wrote into reserved memory. It exists because wasm3
reports signature drift as `function signature mismatch` with no function name.

## Build sizes

| Flags | `cart.wasm` |
|---|---|
| default (debug) | ~3.0 KiB |
| `-o:speed` | **~1.4 KiB** |
| `-o:speed -no-bounds-check -disable-assert` | ~1.4 KiB |

Optimisation halves the module; dropping the checks buys nothing further, so
release builds keep them.

## Limits

> [!WARNING]
> WASM carts get **50 of the 63** API functions. These are Lua/JS only and
> cannot be called from Odin: `fft`, `fftr`, `fftrs`, `ffts`, the `vqt*` family,
> and `reset`. FFT-driven visuals and synth carts are impossible in any compiled
> language, not just this one.

<details>
<summary>Four signatures where the C header is wrong</summary>

`templates/c/src/tic80.h` and the actual linker table disagree, so `tic80.odin`
follows `wasm.c`:

| Function | C header | What wasm links |
|---|---|---|
| `fset` | returns `int32_t` | returns nothing |
| `rrect` / `rrectb` | 6 args | `(x, y, w, h, color, radius, exponent: f32)` |
| `pmem` | `(int32_t)` | `(i64) -> i32` |
| `time` | integer | `f32` |

</details>

<details>
<summary>Odin gotchas</summary>

- Target is `freestanding_wasm32`, not `wasm32-freestanding`.
- The foreign block needs `@(default_calling_convention = "c")`.
- `map` is a keyword: `@(link_name = "map") map_ :: proc(...) ---`.
- Export callbacks with `@(export) BOOT` and `@(export) TIC`.
- TIC-80's linker table treats bool results as `i32`; declare them that way.

</details>

## Tooling

`mise.toml` pins Odin, wasi-sdk and TIC-80; `mise.lock` freezes the artefacts and
checksums for 21 platforms, so `mise install --locked` is reproducible.

<details>
<summary>Hooks, formatter, and CI</summary>

- `enter` runs `mise install` the first time you `cd` in, so a fresh clone has
  the toolchain.
- `postinstall` repairs TIC-80's release zip, which stores its binary without
  the exec bit — mise installs it but never links a shim until you `chmod +x`
  and reshim.
- Editor support is [OLS](https://github.com/DanielGavin/ols), which ships
  `odinfmt`; `ols.json` and `odinfmt.json` are checked in.
- Builds run with `-vet-style -vet-semicolon -vet-shadowing -vet-unused
  -vet-using-stmt`, so stray semicolons and space indentation fail fast.
- CI uses `jdx/mise-action` against the lockfile, apt's `clang` for host tests,
  and uploads `cart.wasm` as an artifact.

</details>

## License

MIT. Binding signatures derive from TIC-80's `templates/c/src/tic80.h` and
`src/api/wasm.c`, both MIT.
