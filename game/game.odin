package game

// Pure logic: no FFI, no console calls, no globals, so it runs natively.

Vec2 :: struct {
	x, y: f32,
}

Input :: struct {
	up, down, left, right: bool,
}

Particle :: struct {
	pos, vel: Vec2,
	color:    i8,
}

COUNT :: 96
SPEED :: f32(2.0)

World :: struct {
	particles: [COUNT]Particle,
	player:    Vec2,
	frame:     i32,
}

// Deterministic layout so tests and carts agree.
new_world :: proc() -> World {
	w: World
	w.player = {120, 68}
	for &p, i in w.particles {
		p = {
			pos   = {f32((i * 37) % 232) + 4, f32((i * 53) % 128) + 4},
			vel   = {0.7 + f32(i % 5) * 0.15, 0.5 + f32(i % 7) * 0.12},
			color = i8(1 + i % 15),
		}
	}
	return w
}

// Advance one frame. Bounds are the TIC-80 play area minus a small margin.
tick :: proc(w: ^World, input: Input) {
	if input.left do w.player.x -= SPEED
	if input.right do w.player.x += SPEED
	if input.up do w.player.y -= SPEED
	if input.down do w.player.y += SPEED
	w.player.x = clamp(w.player.x, 4, 232)
	w.player.y = clamp(w.player.y, 30, 130)

	for &p in w.particles {
		p.pos.x += p.vel.x
		p.pos.y += p.vel.y
		if p.pos.x < 3 || p.pos.x > 234 do p.vel.x = -p.vel.x
		if p.pos.y < 3 || p.pos.y > 130 do p.vel.y = -p.vel.y
	}

	w.frame += 1
}
