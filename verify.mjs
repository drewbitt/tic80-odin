import { readFileSync } from "node:fs";

// TIC-80 v1.4.1 src/api/wasm.c linkTicAPI, with pointer types written as i32.
// i = i32, I = i64, f = f32, F = f64, v = void.
const api = new Map(Object.entries({
  btn: "i(i)",
  btnp: "i(iii)",
  btnr: "i(i)",
  clip: "v(iiii)",
  cls: "v(i)",
  circ: "v(iiii)",
  circb: "v(iiii)",
  elli: "v(iiiii)",
  ellib: "v(iiiii)",
  exit: "v()",
  fget: "i(ii)",
  fset: "v(iii)",
  font: "i(iiiiiiiiii)",
  key: "i(i)",
  keyp: "i(iii)",
  keyr: "i(i)",
  line: "v(ffffi)",
  map: "v(iiiiiiiiii)",
  memcpy: "v(iii)",
  memset: "v(iii)",
  mget: "i(ii)",
  mset: "v(iii)",
  mouse: "v(i)",
  music: "v(iiiiiii)",
  paint: "v(iiii)",
  pix: "i(iii)",
  peek: "i(ii)",
  peek4: "i(i)",
  peek2: "i(i)",
  peek1: "i(i)",
  pmem: "i(iI)",
  poke: "v(iii)",
  poke4: "v(ii)",
  poke2: "v(ii)",
  poke1: "v(ii)",
  print: "i(iiiiiii)",
  rect: "v(iiiii)",
  rectb: "v(iiiii)",
  rrect: "v(iiiiiif)",
  rrectb: "v(iiiiiif)",
  sfx: "v(iiiiiiii)",
  spr: "v(iiiiiiiiii)",
  sync: "v(iii)",
  time: "f()",
  tstamp: "i()",
  trace: "v(ii)",
  tri: "v(ffffffi)",
  trib: "v(ffffffi)",
  ttri: "v(ffffffffffffiiifffi)",
  vbank: "i(i)",
}));

const callbacks = new Map(Object.entries({ BOOT: "v()", TIC: "v()", BDR: "v(i)", SCN: "v(i)", MENU: "v(i)" }));
const valueTypes = { 0x7f: "i", 0x7e: "I", 0x7d: "f", 0x7c: "F" };
const text = new TextDecoder("utf-8", { ignoreBOM: true });
const TYPE_SECTION = 1;
const IMPORT_SECTION = 2;
const FUNCTION_SECTION = 3;
const MEMORY_SECTION = 5;
const EXPORT_SECTION = 7;
const FUNCTION_KIND = 0;
const MEMORY_KIND = 2;
const MEMORY_PAGES = 4;
const RESERVED_BYTES = 96 * 1024;
const INPUT_ADDRESS = 0xff80;
const INPUT_BYTES = 12; // Four bytes each for gamepads, mouse, and keyboard.
// Match build.sh and leave one byte below TIC-80 1.4.1's cart save boundary.
const MAX_WASM_SIZE = 256 * 1024 - 1;

// V8 validates the binary before this reader inspects the ABI sections.
function reader(bytes) {
  let offset = 0;
  const byte = () => {
    if (offset >= bytes.length) throw new Error("Unexpected end of WASM section");
    return bytes[offset++];
  };
  const u32 = () => {
    let value = 0;
    for (let shift = 0; shift < 35; shift += 7) {
      const part = byte();
      value += (part & 0x7f) * 2 ** shift;
      if (part < 0x80) return value;
    }
    throw new Error("Invalid WASM u32");
  };
  const take = (length) => {
    if (offset + length > bytes.length) throw new Error("Unexpected end of WASM section");
    const slice = bytes.subarray(offset, offset + length);
    offset += length;
    return slice;
  };
  const vector = (read) => Array.from({ length: u32() }, read);
  const name = () => text.decode(take(u32()));
  return { byte, u32, take, vector, name, done: () => offset === bytes.length };
}

function readType(section) {
  if (section.byte() !== 0x60) throw new Error("Expected a WASM function type");
  const valueType = () => {
    const type = valueTypes[section.byte()];
    if (!type) throw new Error("TIC-80 expects numeric WASM function types");
    return type;
  };
  const params = section.vector(valueType).join("");
  const results = section.vector(valueType).join("") || "v";
  return `${results}(${params})`;
}

function readSections(bytes) {
  const module = reader(bytes.subarray(8));
  const sections = new Map();
  while (!module.done()) {
    const id = module.byte();
    const data = module.take(module.u32());
    if (id !== 0) sections.set(id, data); // Custom sections may repeat.
  }
  // Each ABI section starts with a count. A missing section has zero entries.
  const empty = Uint8Array.of(0);
  return (id) => reader(sections.get(id) ?? empty);
}

function checkInterface(bytes) {
  const section = readSections(bytes);
  const typeSection = section(TYPE_SECTION);
  const types = typeSection.vector(() => readType(typeSection));
  const functionTypes = [];
  let hasMemory = false;

  const importSection = section(IMPORT_SECTION);
  const importCount = importSection.u32();
  for (let i = 0; i < importCount; i++) {
    const namespace = importSection.name();
    const name = importSection.name();
    const kind = importSection.byte();
    const expected = api.get(name);
    if (namespace === "env" && kind === MEMORY_KIND && name === "memory" && !hasMemory) {
      if (importSection.u32() !== 1 || importSection.u32() !== MEMORY_PAGES || importSection.u32() !== MEMORY_PAGES) {
        throw new Error("env.memory must be an unshared 32-bit memory with min and max of 4 pages");
      }
      hasMemory = true;
    } else if (namespace === "env" && kind === FUNCTION_KIND && expected) {
      const signature = types[importSection.u32()];
      if (signature !== expected) throw new Error(`env.${name} has signature ${signature}, expected ${expected}`);
      functionTypes.push(signature);
    } else {
      throw new Error(`Unsupported TIC-80 import ${namespace}.${name}`);
    }
  }

  // WASM function indices start with imports, then continue with definitions.
  const functionSection = section(FUNCTION_SECTION);
  for (const type of functionSection.vector(functionSection.u32)) functionTypes.push(types[type]);
  if (section(MEMORY_SECTION).u32() !== 0) {
    throw new Error("TIC-80 carts must import their only memory from env.memory");
  }

  let hasTic = false;
  const exportSection = section(EXPORT_SECTION);
  const exportCount = exportSection.u32();
  for (let i = 0; i < exportCount; i++) {
    const name = exportSection.name();
    const kind = exportSection.byte();
    const index = exportSection.u32();
    const expected = callbacks.get(name);
    if (!expected) continue;
    const signature = kind === FUNCTION_KIND ? functionTypes[index] : "a non-function export";
    if (signature !== expected) throw new Error(`${name} has ${signature}, expected ${expected} (use proc "c")`);
    if (name === "TIC") hasTic = true;
  }

  if (!hasMemory) throw new Error("Missing env.memory import");
  if (!hasTic) throw new Error("Missing TIC export");
}

const path = process.argv[2] ?? "cart.wasm";
try {
  const bytes = readFileSync(path);
  if (bytes.length > MAX_WASM_SIZE) {
    throw new Error(`TIC-80 1.4.1 can package at most ${MAX_WASM_SIZE} WASM bytes`);
  }
  const module = new WebAssembly.Module(bytes);
  checkInterface(bytes);

  const memory = new WebAssembly.Memory({ initial: MEMORY_PAGES, maximum: MEMORY_PAGES });
  const ram = new Uint8Array(memory.buffer);
  const reserved = ram.subarray(0, RESERVED_BYTES);
  reserved.fill(0xaa);
  reserved.fill(0, INPUT_ADDRESS, INPUT_ADDRESS + INPUT_BYTES);
  const expectedRam = reserved.slice();

  const env = Object.fromEntries(Array.from(api.keys(), (name) => [name, () => 0]));
  env.memory = memory;
  for (const name of ["trace", "print", "font"]) {
    env[name] = (ptr) => {
      if (ptr < RESERVED_BYTES || ptr >= ram.length || ram.indexOf(0, ptr) === -1) {
        throw new Error(`env.${name} received invalid string pointer ${ptr}`);
      }
      return 0;
    };
  }

  const { exports } = new WebAssembly.Instance(module, { env });
  exports.BOOT?.();
  for (let i = 0; i < 8; i++) exports.TIC();
  if (reserved.some((byte, i) => byte !== expectedRam[i])) {
    throw new Error("Cart overwrote TIC-80's reserved first 96 KiB");
  }
  console.log("verify: ABI and 8 ticks OK");
} catch (error) {
  console.error(`verify: ${path}: ${error.message}`);
  process.exitCode = 1;
}
