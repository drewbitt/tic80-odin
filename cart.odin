package cart

// Cartridge shim: TIC-80 callbacks and drawing. Decisions live in game/.
// Exports are "c": TIC-80 calls them with no arguments, and Odin's default
// convention would expect a context pointer.

import "game"

world: game.World
SMOKE_TEST :: #config(TIC80_SMOKE, false)
when SMOKE_TEST {
	smoke_ticks: int
}

@(export)
BOOT :: proc "c" () {
	world = game.new_world()
	when SMOKE_TEST {
		smoke_ticks = 0
	}
}

draw :: proc "contextless" (w: ^game.World) {
	cls()
	for p in w.particles {
		circ(i32(p.pos.x), i32(p.pos.y), 1, p.color)
	}
	circ(i32(w.player.x), i32(w.player.y), 5, 0)
	circb(i32(w.player.x), i32(w.player.y), 4, 12)

	rect(0, 0, 240, 18, 1)
	print("ODIN / TIC-80", 6, 6, 12)
	print("ARROWS TO MOVE", 156, 6, 13)
}

@(export)
TIC :: proc "c" () {
	game.tick(&world, transmute(game.Input)gamepad())
	draw(&world)
	when SMOKE_TEST {
		smoke_ticks += 1
		if smoke_ticks == 120 {
			trace("\nODIN SMOKE OK\n", 12)
			exit()
		}
	}
}
