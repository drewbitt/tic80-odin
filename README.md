# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

TIC-80 cartridge template for [Odin](https://odin-lang.org). The demo uses the
directional buttons to move a ring through a particle field. It builds to a
freestanding WASM module and uses no allocator or garbage collector.

```sh
mise trust mise.toml
mise install --locked
mise run run          # Opens TIC-80
mise watch build      # Rebuilds on save in a second terminal
```

Edit `cart.odin` for drawing and `game/game.odin` for game logic. Press Ctrl+R
in TIC-80 after a successful rebuild to load the new code.

| Command | Does |
|---|---|
| `./build.sh` | release `cart.wasm`: `-o:speed`, no bounds/type checks or asserts |
| `./build.sh debug` | build with bounds checks and asserts |
| `./build.sh check` | type-check and vet without linking |
| `./build.sh test` | run the host tests |
| `./build.sh pack` | package the existing `cart.wasm` into `cart.tic`, building first if needed |
| `./build.sh run` | pack and launch TIC-80. Ctrl+R re-imports `cart.wasm` |
| `./build.sh smoke` | compile a temporary smoke cart and run it in headless TIC-80 |

`mise run <task>` adds `verify`, `test:tooling`, `lint`, `bench` and `ci`.
`verify`, `test:tooling` and `bench` use Node.js. Host tests require a native Clang.
On macOS, install GNU coreutils for `gtimeout` before packing or running TIC-80.

For manual setup, use Odin `dev-2026-12`, `wasm-ld` from WASI SDK 34, and
TIC-80 1.4.1 on `PATH`.

## Cartridge and assets

`cart.tic` holds sprites, map, sfx and music; importing `cart.wasm` replaces
only its compiled code. Packaging reopens the saved cartridge and verifies the
embedded WASM byte-for-byte before replacing `cart.tic`. Save (Ctrl+S) before
pressing Ctrl+R, which reloads assets from disk. Remove `*.tic` from `.gitignore`
to commit your art. CI publishes both `cart.tic` and `cart.wasm`.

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

`node verify.mjs [cart.wasm]` checks import and callback signatures against the
TIC-80 1.4.1 link table. It runs eight ticks with stubbed APIs and checks string
pointers and writes into reserved TIC-80 RAM. If your cart intentionally writes
to that RAM, adjust the guard in `verify.mjs` for the ranges you use.

The smoke build compiles the current source with `TIC80_SMOKE` enabled. The
smoke hook in `TIC` signals success after 120 completed frames and exits. The
temporary cart uses your saved assets when present.

## Limits

- WASM carts link 50 of the 63 functions. `fft*`, `vqt*` and `reset` are Lua/JS
  only, so FFT visuals and synth carts are out.
- The module imports four 64 KiB memory pages. TIC-80 owns the first 96 KiB,
  so `build.sh` uses `--stack-first` and `-z stack-size=106496` to leave 10 KiB
  of stack above the reserved region. The build limits WASM files to 262,143
  bytes for packaging in TIC-80 1.4.1.
- That same region is TIC-80 RAM, so reads need no call: the cart takes input
  from the gamepad byte at `0xFF80` instead of four `btn()` calls.
- Export `TIC` and any optional callbacks (`BOOT`, `BDR`, `SCN`, `MENU`) as `proc "c"`.
  TIC-80 calls them without Odin's hidden context argument; `verify.mjs` checks
  this. Code they call should be `"contextless"`, as `game/` is. Use
  `context = runtime.default_context()` only if you need an allocator.

Signatures follow the link table in TIC-80's `src/api/wasm.c`; notes are at the
top of `tic80.odin`.

## License

MIT.
