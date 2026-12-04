// Tick cost in Node, no console in the way: node bench.mjs [cart.wasm] [ticks]
// V8 beats TIC-80's wasm3, so read this as a floor that catches regressions.
import { loadCart } from "./abi.mjs";

const path = process.argv[2] ?? "cart.wasm";
const ticks = Number(process.argv[3] ?? 100000);

if (!Number.isSafeInteger(ticks) || ticks < 1) {
  console.error("bench: ticks must be a positive integer");
  process.exit(2);
}
const { exports } = loadCart(path);

exports.BOOT?.();
for (let i = 0; i < 2000; i++) exports.TIC(); // let the JIT settle
const start = process.hrtime.bigint();
for (let i = 0; i < ticks; i++) exports.TIC();
const ns = Number(process.hrtime.bigint() - start);

const perTick = ns / ticks;
const frameNs = 1e9 / 60;
console.log(`${ticks} ticks in ${(ns / 1e6).toFixed(1)} ms`);
console.log(`${(perTick / 1000).toFixed(2)} µs per tick, ${((perTick / frameNs) * 100).toFixed(3)}% of a 60 fps frame`);
