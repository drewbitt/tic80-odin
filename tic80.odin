// TIC-80 API bindings for Odin — the 50 functions that src/api/wasm.c links.
// Generated from templates/c/src/tic80.h, then corrected against wasm.c:
//   fset returns void, rrect/rrectb take (x,y,w,h,color,radius,exponent:f32),
//   pmem takes i64 and returns i32, time returns f32.
// Not available to WASM carts at all: fft, fftr, fftrs, ffts, vqt, vqts, vqtsw,
// vqtw, vqtr, vqtrs, vqtrsw, vqtrw, reset.
package cart

foreign import env "env"

@(default_calling_convention = "c")
foreign env {
	circ :: proc(x: i32, y: i32, radius: i32, color: i8) ---
	circb :: proc(x: i32, y: i32, radius: i32, color: i8) ---
	elli :: proc(x: i32, y: i32, a: i32, b: i32, color: i8) ---
	ellib :: proc(x: i32, y: i32, a: i32, b: i32, color: i8) ---
	clip :: proc(x: i32, y: i32, width: i32, height: i32) ---
	cls :: proc(color: i8) ---
	font :: proc(text: cstring, x: i32, y: i32, trans_colors: [^]u8, trans_count: i8, char_width: i8, char_height: i8, fixed: i32, scale: i8, alt: i32) -> i8 ---
	line :: proc(x0: f32, y0: f32, x1: f32, y1: f32, color: i8) ---
	@(link_name = "map")
	map_ :: proc(x: i32, y: i32, w: i32, h: i32, sx: i32, sy: i32, trans_colors: [^]u8, colorCount: i8, scale: i8, remap: i32) ---
	pix :: proc(x: i32, y: i32, color: i8) -> u8 ---
	print :: proc(text: cstring, x: i32, y: i32, color: i8, fixed: i8, scale: i32, alt: i8) -> i32 ---
	rect :: proc(x: i32, y: i32, w: i32, h: i32, color: i8) ---
	rectb :: proc(x: i32, y: i32, w: i32, h: i32, color: i8) ---
	spr :: proc(id: i32, x: i32, y: i32, trans_colors: [^]u8, color_count: i8, scale: i32, flip: i32, rotate: i32, w: i32, h: i32) ---
	tri :: proc(x1: f32, y1: f32, x2: f32, y2: f32, x3: f32, y3: f32, color: i8) ---
	trib :: proc(x1: f32, y1: f32, x2: f32, y2: f32, x3: f32, y3: f32, color: i8) ---
	ttri :: proc(x1: f32, y1: f32, x2: f32, y2: f32, x3: f32, y3: f32, u1: f32, v1: f32, u2: f32, v2: f32, u3: f32, v3: f32, texsrc: i32, trans_colors: [^]u8, color_count: i8, z1: f32, z2: f32, z3: f32, depth: i32) ---
	btn :: proc(index: i32) -> i32 ---
	btnp :: proc(index: i32, hold: i32, period: i32) -> i32 ---
	key :: proc(x: i32) -> i32 ---
	keyp :: proc(x: i8, hold: i32, period: i32) -> i32 ---
	mouse :: proc(mouse_ptr_addy: [^]i32) ---
	music :: proc(track: i32, frame: i32, row: i32, loop: i32, sustain: i32, tempo: i32, speed: i32) ---
	sfx :: proc(sfx_id: i32, note: i32, octave: i32, duration: i32, channel: i32, volume_left: i32, volume_right: i32, speed: i32) ---
	pmem :: proc(index: i64) -> i32 ---
	peek :: proc(address: i32, bits: i8) -> i8 ---
	peek1 :: proc(address: i32) -> i8 ---
	peek2 :: proc(address: i32) -> i8 ---
	peek4 :: proc(address: i32) -> i8 ---
	poke :: proc(address: i32, value: i8, bits: i8) ---
	poke1 :: proc(address: i32, value: i8) ---
	poke2 :: proc(address: i32, value: i8) ---
	poke4 :: proc(address: i32, value: i8) ---
	sync :: proc(mask: i32, bank: i8, to_cart: i8) ---
	vbank :: proc(bank: i8) -> i8 ---
	fget :: proc(sprite_index: i32, flag: i8) -> i32 ---
	fset :: proc(filename: cstring, index: i32, value: i8) ---
	mget :: proc(x: i32, y: i32) -> i32 ---
	mset :: proc(x: i32, y: i32, value: i32) ---
	exit :: proc() ---
	time :: proc() -> f32 ---
	tstamp :: proc() -> u32 ---
	trace :: proc(text: cstring, color: i8) ---
	btnr :: proc(index: i32) -> i32 ---
	keyr :: proc(index: i32) -> i32 ---
	memcpy :: proc(dst: [^]u8, src: [^]u8, len: i32) ---
	memset :: proc(dst: [^]u8, value: i32, len: i32) ---
	paint :: proc(x: i32, y: i32, color: i8, color2: i8) ---
	rrect :: proc(x: i32, y: i32, w: i32, h: i32, color: i32, radius: i32, exponent: f32) ---
	rrectb :: proc(x: i32, y: i32, w: i32, h: i32, color: i32, radius: i32, exponent: f32) ---
}
