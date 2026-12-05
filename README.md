# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

An Odin game template for stock TIC-80 1.4.1. Start with a small playable cart,
then replace the demo with your own game. The template includes TIC-80 bindings,
native game tests, and a build-and-reload workflow.

## Start a project

Create a repository from the template, clone it, and run these commands in its
root after installing mise. [Use this template](https://github.com/drewbitt/tic80-odin/generate) · [Install mise](https://mise.jdx.dev/getting-started.html)

On macOS, install GNU coreutils for `gtimeout`.

```sh
mise trust mise.toml
mise install --locked
mise run
```

TIC-80 opens the demo. Move the ring with the arrow keys.

## Make it yours

- Edit `cart.odin` for input and drawing, `game/game.odin` for game logic, and
  `tests/` for native tests. Keep the `TIC80_SMOKE` hooks for CI's headless run.
- Run `mise watch build` in a second terminal to rebuild on save. Press Ctrl+R
  in TIC-80 after a rebuild. Use Ctrl+S first when you edit sprites, maps, or
  sound in TIC-80.

## Test and share

`mise run test` runs the game tests with native Clang. `mise run ci` also
checks the WASM ABI with Node.js, runs TIC-80 headlessly, and packages the cart.

`mise run pack` uses Node.js to check the WASM ABI and sample eight ticks before
packaging `cart.tic` with your saved assets. It compares the saved WASM
byte-for-byte with the verified build. Add `!cart.tic` after `*.tic` in
`.gitignore` to track the cart with your art. CI uploads `cart.tic` and `cart.wasm`.

For bounds checks and asserts, use `./build.sh debug` followed by `./build.sh run`.

## WASM limits

- WASM has a 262,143-byte cap. Sprites, maps and sound use separate asset chunks.
  Release builds show how much of the WASM budget is left.
- TIC-80 reserves 96 KiB of the 256 KiB linear memory. `STACK_BYTES` in
  `build.sh` defaults to 10 KiB, leaving up to 150 KiB for data and heap.
- The 50 bindings in `tic80.odin` include `sfx` and `music`. FFT, VQT and
  `reset` are unavailable in stock WASM.
- Export `TIC` and any optional callbacks (`BOOT`, `BDR`, `SCN`, `MENU`) as
  `proc "c"`. They can call `"contextless"` game logic directly.

Adjust the RAM guard in `verify.mjs` if your game writes directly to TIC-80 memory.

[MIT](LICENSE)
