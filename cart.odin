package cart

// The cartridge shim: maps TIC-80 callbacks and the API onto the pure logic in
// package game. Nothing here is host-testable by design — keep this file thin
// and put decisions in game/.

import "game"

world: game.World

@(export)
BOOT :: proc() {
	world = game.new_world()
	trace("ODIN CART BOOTED", 12)
}

read_input :: proc() -> game.Input {
	return {
		up = btn(0) != 0,
		down = btn(1) != 0,
		left = btn(2) != 0,
		right = btn(3) != 0,
	}
}

draw :: proc(w: ^game.World) {
	cls(0)
	rrectb(4, 4, 120, 22, 5, 4, 1.0)
	print("ODIN / TIC-80", 10, 10, 12, 0, 1, 0)

	circ(i32(w.player.x), i32(w.player.y), 3, 12)

	for i in 0 ..< game.COUNT {
		p := w.particles[i]
		circ(i32(p.pos.x), i32(p.pos.y), 1, p.color)
	}
}

@(export)
TIC :: proc() {
	game.tick(&world, read_input())
	draw(&world)
	if world.frame == 300 {
		exit()
	}
}
