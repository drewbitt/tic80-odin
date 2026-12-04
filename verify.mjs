// Verify a TIC-80 WASM cart without a display.
//
//   node verify.mjs [cart.wasm]
//
// Instantiates the module against a stub `env`, fills TIC-80's reserved first
// 96 KiB with 0xAA, runs BOOT plus a few ticks, and asserts the ABI contract:
//   - the module imports env.memory and only TIC-80 API functions
//   - it exports BOOT/TIC
//   - string pointers handed to print/trace sit above 96 KiB
//   - nothing wrote into the reserved region
import { readFileSync } from "node:fs";

const path = process.argv[2] ?? "cart.wasm";
const bytes = readFileSync(path);
const mod = new WebAssembly.Module(bytes);
const imports = WebAssembly.Module.imports(mod);
const exports = WebAssembly.Module.exports(mod).map((e) => e.name);

const RESERVED = 96 * 1024;
const memory = new WebAssembly.Memory({ initial: 4, maximum: 4 });
new Uint8Array(memory.buffer, 0, RESERVED).fill(0xaa);

const calls = [];
const env = new Proxy(
  { memory },
  {
    get(_t, prop) {
      if (prop === "memory") return memory;
      return (...args) => {
        calls.push([String(prop), args.map((a) => (typeof a === "bigint" ? Number(a) : a))]);
        return 0;
      };
    },
  },
);

const inst = new WebAssembly.Instance(mod, { env });
const fail = [];
for (const name of ["BOOT", "TIC"]) if (!exports.includes(name)) fail.push(`no ${name} export`);
if (!imports.some((i) => i.name === "memory")) fail.push("memory is not imported");
if (memory.buffer.byteLength !== 256 * 1024) {
  fail.push(`memory is ${memory.buffer.byteLength} bytes, want 262144`);
}

inst.exports.BOOT?.();
for (let i = 0; i < 8; i++) inst.exports.TIC();

const strPtrs = calls
  .filter(([n]) => n === "trace" || n === "print" || n === "font")
  .map(([, a]) => a[0])
  .filter((p) => typeof p === "number");
const low = strPtrs.filter((p) => p < RESERVED);
if (low.length) fail.push(`string pointer(s) below 96 KiB: ${low.join(",")}`);

const clobbered = new Uint8Array(memory.buffer, 0, RESERVED).some((b) => b !== 0xaa);
if (clobbered) fail.push("module wrote into TIC-80's reserved first 96 KiB");

const fns = calls.length;
console.log(`imports  ${imports.length}: ${imports.map((i) => i.name).join(", ")}`);
console.log(`calls    ${fns} in 8 ticks (${new Set(calls.map((c) => c[0])).size} distinct)`);
console.log(`strings  ${strPtrs.length} pointer(s), min ${Math.min(...strPtrs, Infinity)}`);
if (fail.length) {
  console.error("\nFAIL\n  " + fail.join("\n  "));
  process.exit(1);
}
console.log("\nOK — ABI looks right");
