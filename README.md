# tic80-odin

[![ci](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml/badge.svg)](https://github.com/drewbitt/tic80-odin/actions/workflows/ci.yml)

TIC-80 cartridge template for [Odin](https://odin-lang.org): a WASM module with
no runtime, GC or allocator. The demo is a particle field and a player circle to
replace.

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

Signature corrections and the full list of missing functions are at the top of
`tic80.odin`.

## License

MIT.
