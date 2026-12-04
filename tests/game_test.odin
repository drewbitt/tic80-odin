package game_test

import "../game"
import "core:testing"

@(test)
test_new_world_is_deterministic :: proc(t: ^testing.T) {
	a := game.new_world()
	b := game.new_world()
	testing.expect_value(t, a.player, b.player)
	for i in 0 ..< game.COUNT {
		testing.expect_value(t, a.particles[i], b.particles[i])
	}
}

@(test)
test_particles_stay_in_bounds :: proc(t: ^testing.T) {
	w := game.new_world()
	for _ in 0 ..< 1200 {
		for p, i in w.particles {
			testing.expectf(
				t,
				p.pos.x >= game.BOUNCE_MIN.x && p.pos.x <= game.BOUNCE_MAX.x,
				"particle %d x=%v",
				i,
				p.pos.x,
			)
			testing.expectf(
				t,
				p.pos.y >= game.BOUNCE_MIN.y && p.pos.y <= game.BOUNCE_MAX.y,
				"particle %d y=%v",
				i,
				p.pos.y,
			)
		}
		game.tick(&w, {})
	}
}

@(test)
test_player_clamps_to_play_area :: proc(t: ^testing.T) {
	w := game.new_world()
	for _ in 0 ..< 500 {
		game.tick(&w, {.Left, .Up})
	}
	testing.expect_value(t, w.player, game.PLAYER_MIN)

	for _ in 0 ..< 1000 {
		game.tick(&w, {.Right, .Down})
	}
	testing.expect_value(t, w.player, game.PLAYER_MAX)
}

@(test)
test_input_matches_gamepad_bits :: proc(t: ^testing.T) {
	testing.expect_value(t, transmute(u8)game.Input{.Up}, 0b0000_0001)
	testing.expect_value(t, transmute(u8)game.Input{.Right}, 0b0000_1000)
	testing.expect_value(t, transmute(u8)game.Input{.Y}, 0b1000_0000)
}

@(test)
test_opposite_inputs_cancel :: proc(t: ^testing.T) {
	w := game.new_world()
	start := w.player
	game.tick(&w, {.Up, .Down, .Left, .Right})
	testing.expect_value(t, w.player, start)
}
