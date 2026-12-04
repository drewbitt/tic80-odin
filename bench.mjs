// Tick cost in Node, with no console or wasm3 in the way.
//
//   node bench.mjs [cart.wasm] [ticks]
//
// V8 runs this faster than TIC-80's wasm3 interpreter, so treat the number as a
// floor: it catches regressions in a game loop long before they show up on the
// console.
import { readFileSync } from "node:fs";

const path = process.argv[2] ?? "cart.wasm";
const ticks = Number(process.argv[3] ?? 20000);

const memory = new WebAssembly.Memory({ initial: 4, maximum: 4 });
const noop = () => 0;
const env = new Proxy({ memory }, { get: (_t, prop) => (prop === "memory" ? memory : noop) });
const { exports } = new WebAssembly.Instance(new WebAssembly.Module(readFileSync(path)), { env });

exports.BOOT();
const start = process.hrtime.bigint();
for (let i = 0; i < ticks; i++) exports.TIC();
const ns = Number(process.hrtime.bigint() - start);

const perTick = ns / ticks;
console.log(`${ticks} ticks in ${(ns / 1e6).toFixed(1)} ms`);
console.log(`${(perTick / 1000).toFixed(2)} µs per tick, ${((perTick / 1e6) * 60 * 100).toFixed(2)}% of a 60 fps budget`);
