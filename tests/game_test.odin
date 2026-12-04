package game_test

import "../game"
import "core:testing"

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
	for _ in 0 ..< 1200 {
		game.tick(&w, {})
	}
	// One step of overshoot is allowed before the velocity flips.
	lo := game.BOUNCE_MIN - 2
	hi := game.BOUNCE_MAX + 2
	for p, i in w.particles {
		testing.expectf(t, p.pos.x >= lo.x && p.pos.x <= hi.x, "particle %d x=%v", i, p.pos.x)
		testing.expectf(t, p.pos.y >= lo.y && p.pos.y <= hi.y, "particle %d y=%v", i, p.pos.y)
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
test_frame_advances_once_per_tick :: proc(t: ^testing.T) {
	w := game.new_world()
	for i in 1 ..= 7 {
		game.tick(&w, {})
		testing.expect_value(t, w.frame, i32(i))
	}
}
