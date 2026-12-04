// TIC-80 API bindings for Odin: the 50 functions src/api/wasm.c links (TIC-80 1.4).
// Signatures follow wasm.c's m3_LinkRawFunction table; wasm3 rejects a cart whose
// import types differ, so pmem must stay (i32, i64) -> i32. Colors are i8 even
// where wasm.c reads i32: both lower to a wasm i32. Defaults of -1 are the
// "use TIC-80's default" values wasm.c checks for.
// Not linked for WASM carts: fft, fftr, fftrs, ffts, vqt*, reset.
// Optional exports TIC-80 looks up: BDR(row: i32), SCN(row: i32), MENU(index: i32),
// all `proc "c"`. Export BDR/SCN only when used: each runs once per scanline.
package cart

foreign import env "env"

Mouse :: struct {
	x, y:                i16,
	scroll_x, scroll_y:  i8,
	left, middle, right: bool,
}

// TIC-80 RAM sits at the start of linear memory, so these read it with no call.
GAMEPADS :: 0xFF80

gamepad :: #force_inline proc "contextless" (player: int = 0) -> u8 {
	pads := ([^]u8)(uintptr(GAMEPADS))
	return pads[player]
}

@(default_calling_convention = "c")
foreign env {
	// drawing
	cls :: proc(color: i8 = 0) ---
	pix :: proc(x, y: i32, color: i8 = -1) -> u8 ---
	line :: proc(x0, y0, x1, y1: f32, color: i8) ---
	rect :: proc(x, y, w, h: i32, color: i8) ---
	rectb :: proc(x, y, w, h: i32, color: i8) ---
	rrect :: proc(x, y, w, h: i32, color: i8, radius: i32, exponent: f32) ---
	rrectb :: proc(x, y, w, h: i32, color: i8, radius: i32, exponent: f32) ---
	circ :: proc(x, y, radius: i32, color: i8) ---
	circb :: proc(x, y, radius: i32, color: i8) ---
	elli :: proc(x, y, a, b: i32, color: i8) ---
	ellib :: proc(x, y, a, b: i32, color: i8) ---
	tri :: proc(x1, y1, x2, y2, x3, y3: f32, color: i8) ---
	trib :: proc(x1, y1, x2, y2, x3, y3: f32, color: i8) ---
	ttri :: proc(x1, y1, x2, y2, x3, y3, u1, v1, u2, v2, u3, v3: f32, texsrc: i32 = 0, trans_colors: [^]u8 = nil, color_count: i8 = 0, z1: f32 = 0, z2: f32 = 0, z3: f32 = 0, depth := false) ---
	paint :: proc(x, y: i32, color: i8, border_color: i8 = -1) ---
	clip :: proc(x, y, w, h: i32) ---
	spr :: proc(id, x, y: i32, trans_colors: [^]u8 = nil, color_count: i8 = 0, scale: i32 = -1, flip: i32 = -1, rotate: i32 = -1, w: i32 = -1, h: i32 = -1) ---
	@(link_name = "map")
	map_ :: proc(x: i32 = -1, y: i32 = -1, w: i32 = -1, h: i32 = -1, sx: i32 = 0, sy: i32 = 0, trans_colors: [^]u8 = nil, color_count: i8 = 0, scale: i8 = -1, remap: rawptr = nil) ---
	print :: proc(text: cstring, x: i32 = 0, y: i32 = 0, color: i8 = 15, fixed := false, scale: i8 = 1, alt := false) -> i32 ---
	font :: proc(text: cstring, x, y: i32, trans_colors: [^]u8 = nil, trans_count: i8 = 0, char_width: i8 = -1, char_height: i8 = -1, fixed := false, scale: i8 = -1, alt := false) -> i32 ---
	vbank :: proc(bank: i8) -> i8 ---

	// input
	btn :: proc(index: i32 = -1) -> i32 ---
	btnp :: proc(index: i32 = -1, hold: i32 = -1, period: i32 = -1) -> i32 ---
	btnr :: proc(index: i32) -> i32 ---
	key :: proc(index: i32 = -1) -> i32 ---
	keyp :: proc(index: i8 = -1, hold: i32 = -1, period: i32 = -1) -> i32 ---
	keyr :: proc(index: i32) -> i32 ---
	mouse :: proc(out: ^Mouse) ---

	// sound
	sfx :: proc(id, note, octave, duration, channel, volume_left, volume_right, speed: i32) ---
	music :: proc(track, frame, row: i32, loop, sustain: bool, tempo, speed: i32) ---

	// memory; addresses are TIC-80 RAM offsets
	peek :: proc(address: i32, bits: i8 = 8) -> u8 ---
	peek1 :: proc(address: i32) -> u8 ---
	peek2 :: proc(address: i32) -> u8 ---
	peek4 :: proc(address: i32) -> u8 ---
	poke :: proc(address: i32, value: u8, bits: i8 = 8) ---
	poke1 :: proc(address: i32, value: u8) ---
	poke2 :: proc(address: i32, value: u8) ---
	poke4 :: proc(address: i32, value: u8) ---
	memcpy :: proc(dst, src, length: i32) ---
	memset :: proc(dst, value, length: i32) ---
	pmem :: proc(index: i32, value: i64 = -1) -> u32 ---
	sync :: proc(mask: i32 = 0, bank: i8 = 0, to_cart := false) ---
	fget :: proc(sprite: i32, flag: i8) -> i32 ---
	fset :: proc(sprite: i32, flag: i8, value: bool) ---
	mget :: proc(x, y: i32) -> i32 ---
	mset :: proc(x, y, tile: i32) ---

	// system
	trace :: proc(text: cstring, color: i8 = -1) ---
	time :: proc() -> f32 ---
	tstamp :: proc() -> u32 ---
	exit :: proc() ---
}
