package cart

// A real-ish Odin cart: 96 bouncing particles, a rounded panel, and a HUD.
// Everything is stack/global — no allocator, no runtime.

Particle :: struct {
	x, y:   f32,
	dx, dy: f32,
	color:  i8,
}

COUNT :: 96

particles: [COUNT]Particle
frame: i32
px, py: f32 = 120, 68

@(export)
BOOT :: proc() {
	frame = 0
	px, py = 120, 68
	for i in 0 ..< COUNT {
		particles[i] = Particle{
			x    = f32((i * 37) % 232) + 4,
			y    = f32((i * 53) % 128) + 4,
			dx   = 0.7 + f32(i % 5) * 0.15,
			dy   = 0.5 + f32(i % 7) * 0.12,
			color = i8(1 + i % 15),
		}
	}
	trace("ODIN CART BOOTED", 12)
}

@(export)
TIC :: proc() {
	cls(0)

	// panel + pointer
	rrectb(4, 4, 120, 22, 5, 4, 1.0)
	print("ODIN / TIC-80", 10, 10, 12, 0, 1, 0)

	if btn(2) != 0 { px -= 2 }
	if btn(3) != 0 { px += 2 }
	if btn(0) != 0 { py -= 2 }
	if btn(1) != 0 { py += 2 }
	px = clamp(px, 4, 232)
	py = clamp(py, 30, 130)
	circ(i32(px), i32(py), 3, 12)

	for i in 0 ..< COUNT {
		p := &particles[i]
		p.x += p.dx
		p.y += p.dy
		if p.x < 3 || p.x > 234 { p.dx = -p.dx }
		if p.y < 3 || p.y > 130 { p.dy = -p.dy }
		circ(i32(p.x), i32(p.y), 1, p.color)
	}

	frame += 1
	if frame == 300 { exit() }
}
