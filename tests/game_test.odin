package game_test

import "core:testing"
import "../game"

@(test)
test_new_world_is_deterministic :: proc(t: ^testing.T) {
	a := game.new_world()
	b := game.new_world()
	testing.expect_value(t, a.frame, 0)
	testing.expect_value(t, a.player, b.player)
	for i in 0 ..< game.COUNT {
		testing.expect_value(t, a.particles[i].pos, b.particles[i].pos)
	}
}

@(test)
test_particles_stay_in_bounds :: proc(t: ^testing.T) {
	w := game.new_world()
	no_input: game.Input
	for _ in 0 ..< 1200 {
		game.tick(&w, no_input)
	}
	for i in 0 ..< game.COUNT {
		p := w.particles[i]
		// One step of overshoot is allowed before the velocity flips.
		testing.expectf(t, p.pos.x >= 3 - 2 && p.pos.x <= 234 + 2, "particle %d x=%v", i, p.pos.x)
		testing.expectf(t, p.pos.y >= 3 - 2 && p.pos.y <= 130 + 2, "particle %d y=%v", i, p.pos.y)
	}
}

@(test)
test_player_clamps_to_play_area :: proc(t: ^testing.T) {
	w := game.new_world()
	for _ in 0 ..< 500 {
		game.tick(&w, game.Input{left = true, up = true})
	}
	testing.expect_value(t, w.player.x, f32(4))
	testing.expect_value(t, w.player.y, f32(30))

	for _ in 0 ..< 1000 {
		game.tick(&w, game.Input{right = true, down = true})
	}
	testing.expect_value(t, w.player.x, f32(232))
	testing.expect_value(t, w.player.y, f32(130))
}

@(test)
test_frame_advances_once_per_tick :: proc(t: ^testing.T) {
	w := game.new_world()
	no_input: game.Input
	for i in 1 ..= 7 {
		game.tick(&w, no_input)
		testing.expect_value(t, w.frame, i32(i))
	}
}
