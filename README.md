# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

TIC-80 cartridge template for [Odin](https://odin-lang.org): a WASM module with
no runtime, GC or allocator. The demo is a particle field and a player circle to
replace.

```sh
mise install
mise run run          # TIC-80 opens; Ctrl+R reloads the latest build
mise watch build      # in a second terminal: rebuild on every save
```

| Command | Does |
|---|---|
| `./build.sh` | release `cart.wasm`: `-o:speed`, no bounds/type checks or asserts |
| `./build.sh debug` | build with bounds checks and asserts |
| `./build.sh check` | type-check and vet without linking |
| `./build.sh test` | run the host tests |
| `./build.sh smoke` | boot the cart in headless TIC-80, fail on any error |
| `./build.sh run` | import into `cart.tic`, launch; Ctrl+R re-imports |

`mise run <task>` wraps these and adds `verify`, `lint`, `bench` and `ci`.

Without mise: Odin `dev-2026-12`, `wasm-ld` on `PATH`, TIC-80 1.4+.

## Cartridge and assets

`cart.tic` holds sprites, map, sfx and music; importing `cart.wasm` replaces
only its code. It is created on first run and kept after that, so art drawn in
TIC-80's editors survives rebuilds. Save (Ctrl+S) before pressing Ctrl+R, which
reloads the cart from disk. It is git-ignored; remove `*.tic` from `.gitignore`
to commit your art.

TIC-80's own WASM templates use a text `.wasmp` project instead. Release builds
can't load those ("only supports binary .png or .tic cartridges"); that needs a
TIC-80 built with `-DBUILD_PRO=ON`, or the `wasmp2cart` tool from
`-DBUILD_TOOLS=ON -DBUILD_STATIC=ON`. This template works with the stock
release.

## Layout

```
cart.odin      BOOT and TIC, drawing
tic80.odin     TIC-80 API bindings
game/          logic only, no console calls
tests/         host tests for game/
verify.mjs     headless ABI check
```

`game/` makes no console calls, so `odin test tests` runs it natively. Tests need
their own package: a `*_test.odin` inside `game/` would be compiled into the cart.

## Limits

- WASM carts link 50 of the 63 functions. `fft*`, `vqt*` and `reset` are Lua/JS
  only, so FFT visuals and synth carts are out.
- TIC-80 owns the first 96 KiB of linear memory and swaps it every tick, so the
  stack has to start above it. `build.sh` handles that with `--stack-first`,
  `-z stack-size=106496` and `--import-memory`; at address 0 the cart overwrites
  the tilemap instead of failing.
- That same region is TIC-80 RAM, so reads need no call: the cart takes input
  from the gamepad byte at `0xFF80` instead of four `btn()` calls.
- Exports (`BOOT`, `TIC`, and optional `BDR`, `SCN`, `MENU`) must be `proc "c"`.
  TIC-80 calls them without Odin's hidden context argument; `verify.mjs` checks
  this. Code they call should be `"contextless"`, as `game/` is. Use
  `context = runtime.default_context()` only if you need an allocator.

Signatures follow the link table in TIC-80's `src/api/wasm.c`; notes are at the
top of `tic80.odin`.

## License

MIT.
