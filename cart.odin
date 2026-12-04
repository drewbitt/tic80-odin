package cart

// Cartridge shim: TIC-80 callbacks and drawing. Decisions live in game/.
// Exports are "c": TIC-80 calls them with no arguments, and Odin's default
// convention would expect a context pointer.

import "game"

world: game.World

@(export)
BOOT :: proc "c" () {
	world = game.new_world()
	trace("ODIN CART BOOTED", 12)
}

draw :: proc "contextless" (w: ^game.World) {
	cls()
	rrectb(4, 4, 120, 22, 5, 4, 1.0)
	print("ODIN / TIC-80", 10, 10, 12)

	circ(i32(w.player.x), i32(w.player.y), 3, 12)
	for p in w.particles {
		circ(i32(p.pos.x), i32(p.pos.y), 1, p.color)
	}
}

@(export)
TIC :: proc "c" () {
	game.tick(&world, transmute(game.Input)gamepad())
	draw(&world)
	if world.frame == 300 do exit()
}
