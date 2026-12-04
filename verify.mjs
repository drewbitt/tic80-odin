// node verify.mjs [cart.wasm]
import { cartMemory, loadCart, RESERVED_BYTES } from "./abi.mjs";

const path = process.argv[2] ?? "cart.wasm";
const ticks = 8;
const stringFunctions = new Set(["trace", "print", "font"]);

try {
  const memory = cartMemory();
  const ram = new Uint8Array(memory.buffer);
  const reserved = ram.subarray(0, RESERVED_BYTES);
  reserved.fill(0xaa);
  let calls = 0;
  let strings = 0;
  const { exports, imports } = loadCart(path, {
    memory,
    onCall(name, args) {
      calls++;
      if (!stringFunctions.has(name)) return;
      const [ptr] = args;
      if (ptr < RESERVED_BYTES || ptr >= ram.length || ram.indexOf(0, ptr) === -1) {
        throw new Error(`env.${name} received invalid string pointer ${ptr}`);
      }
      strings++;
    },
  });
  exports.BOOT?.();
  for (let i = 0; i < ticks; i++) exports.TIC();
  if (reserved.some((byte) => byte !== 0xaa)) {
    throw new Error("Cart overwrote TIC-80's reserved first 96 KiB");
  }

  console.log(`ABI verified: ${imports.join(", ")}`);
  console.log(`${calls} API calls and ${strings} string arguments during BOOT and ${ticks} ticks`);
} catch (error) {
  console.error(`verify: ${path}: ${error.message}`);
  process.exitCode = 1;
}
