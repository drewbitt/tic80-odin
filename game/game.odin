package game

// Pure logic: no FFI, no console calls, no globals, so it runs natively.
// Procs are contextless so the cart's "c" exports can call them directly.

Vec2 :: [2]f32

// Bit order matches TIC-80's gamepad byte and btn() ids 0-7.
Button :: enum u8 {
	Up,
	Down,
	Left,
	Right,
	A,
	B,
	X,
	Y,
}
Input :: bit_set[Button;u8]

Particle :: struct {
	pos, vel: Vec2,
	color:    i8,
}

COUNT :: 96
SPEED :: f32(2.0)
PLAYER_MIN :: Vec2{4, 30}
PLAYER_MAX :: Vec2{232, 130}
BOUNCE_MIN :: Vec2{3, 3}
BOUNCE_MAX :: Vec2{234, 130}

World :: struct {
	particles: [COUNT]Particle,
	player:    Vec2,
}

// Deterministic layout so tests and carts agree.
new_world :: proc "contextless" () -> (w: World) {
	width :: int(BOUNCE_MAX.x - BOUNCE_MIN.x) + 1
	height :: int(BOUNCE_MAX.y - BOUNCE_MIN.y) + 1
	w.player = {120, 68}
	for &p, i in w.particles {
		p = {
			pos   = BOUNCE_MIN + Vec2{f32((i * 37) % width), f32((i * 53) % height)},
			vel   = {0.7 + f32(i % 5) * 0.15, 0.5 + f32(i % 7) * 0.12},
			color = i8(1 + i % 15),
		}
	}
	return
}

tick :: proc "contextless" (w: ^World, input: Input) {
	dir: Vec2
	if .Left in input do dir.x -= 1
	if .Right in input do dir.x += 1
	if .Up in input do dir.y -= 1
	if .Down in input do dir.y += 1
	w.player += dir * SPEED
	w.player.x = clamp(w.player.x, PLAYER_MIN.x, PLAYER_MAX.x)
	w.player.y = clamp(w.player.y, PLAYER_MIN.y, PLAYER_MAX.y)

	lo, hi := BOUNCE_MIN, BOUNCE_MAX
	for &p in w.particles {
		p.pos += p.vel
		for axis in 0 ..< len(p.pos) {
			if p.pos[axis] < lo[axis] || p.pos[axis] > hi[axis] {
				p.pos[axis] = clamp(p.pos[axis], lo[axis], hi[axis])
				p.vel[axis] = -p.vel[axis]
			}
		}
	}
}
