// Tick cost in Node, no console in the way: node bench.mjs [cart.wasm] [ticks]
// V8 beats TIC-80's wasm3, so read this as a floor that catches regressions.
import { readFileSync } from "node:fs";

const path = process.argv[2] ?? "cart.wasm";
const ticks = Number(process.argv[3] ?? 100000);

const memory = new WebAssembly.Memory({ initial: 4, maximum: 4 });
const noop = () => 0;
const env = new Proxy({ memory }, { get: (_t, prop) => (prop === "memory" ? memory : noop) });
const { exports } = new WebAssembly.Instance(new WebAssembly.Module(readFileSync(path)), { env });

exports.BOOT();
for (let i = 0; i < 2000; i++) exports.TIC(); // let the JIT settle
const start = process.hrtime.bigint();
for (let i = 0; i < ticks; i++) exports.TIC();
const ns = Number(process.hrtime.bigint() - start);

const perTick = ns / ticks;
const frameNs = 1e9 / 60;
console.log(`${ticks} ticks in ${(ns / 1e6).toFixed(1)} ms`);
console.log(`${(perTick / 1000).toFixed(2)} µs per tick, ${((perTick / frameNs) * 100).toFixed(3)}% of a 60 fps frame`);
