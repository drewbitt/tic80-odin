# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

Freestanding Odin WASM cartridge for stock TIC-80 1.4.1. Move the ring with the arrow keys.

```sh
mise trust mise.toml
mise install --locked
mise run               # Build and open TIC-80
mise watch build       # Rebuild on save in a second terminal
```

Edit `cart.odin` for drawing and `game/game.odin` for game logic. Press Ctrl+R
in TIC-80 after a rebuild. Save in TIC-80 with Ctrl+S first if you edited assets.
On macOS, packing and running need `gtimeout` from GNU coreutils.

- `mise run pack` builds `cart.tic` for sharing and verifies its embedded WASM.
  It preserves the assets in an existing `cart.tic`. Adjust `.gitignore` to
  commit the cartridge with your art.
- `mise run test` runs the native game tests with Clang. `mise run ci` also
  checks the WASM ABI, runs the cart headlessly, and packages it. CI uses Node.js
  and uploads both `cart.tic` and `cart.wasm`.
- `./build.sh debug` keeps bounds checks and asserts. `./build.sh run` uses
  that build. The tool versions for a manual setup are in `mise.toml`.

## WASM limits

- WASM has a 262,143-byte cap. Sprites, maps and sound use separate asset chunks.
  Release builds show how much of the WASM budget is left.
- TIC-80 reserves 96 KiB of the 256 KiB linear memory. `STACK_BYTES` in
  `build.sh` defaults to 10 KiB, leaving up to 150 KiB for data and heap.
- The 50 bindings in `tic80.odin` include `sfx` and `music`. FFT, VQT and
  `reset` are unavailable in stock WASM.
- Export `TIC` and any optional callbacks (`BOOT`, `BDR`, `SCN`, `MENU`) as
  `proc "c"`. They can call `"contextless"` game logic directly.

`node verify.mjs [cart.wasm]` checks signatures and samples eight ticks. Adjust
its RAM guard if your cart writes directly to TIC-80 memory. Keep the
`TIC80_SMOKE` block in `TIC` when replacing the demo so CI can finish its run.

MIT.
