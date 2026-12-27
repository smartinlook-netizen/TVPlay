extends "res://tests/test_case.gd"
## Buchty rules and ragdolls, simulated without graphics.

const DT := 1.0 / 60.0

func duel(teams := [0, 1]) -> BuchtySim:
	var s := BuchtySim.new()
	s.setup(teams, 5)
	return s

func put(b: BuchtySim.Bun, x: float, z: float) -> void:
	var d := Vector3(x, 0, z) - Vector3(b.pos[0].x, 0, b.pos[0].z)
	for i in 7:
		b.pos[i] += d

func run(s: BuchtySim, secs: float) -> void:
	for i in int(secs * 60):
		s.step(DT)

func test_bun_stands_and_walks() -> void:
	var s := duel()
	run(s, 1.0)
	var b := s.buns[0]
	check(b.pos[2].y > 1.35 and b.pos[2].y < 1.7, "head stays up: %.2f" % b.pos[2].y)
	var x := b.pos[0].x
	b.move = Vector2(1, 0)
	run(s, 1.0)
	check(b.pos[0].x - x > 3.3 and b.pos[0].x - x < 5.2, "walks %.2f m in a second" % (b.pos[0].x - x))
	check(b.facing.x > 0.9, "faces the way it walks")

func test_punches_knock_out_then_it_gets_up() -> void:
	var s := duel()
	var a := s.buns[0]
	var b := s.buns[1]
	put(a, -1, 0)
	put(b, 0, 0)
	a.facing = Vector3.RIGHT
	var n := 0
	while b.ko <= 0.0 and n < 14:
		put(b, a.pos[0].x + 1.0, a.pos[0].z)
		a.button = true
		run(s, 0.05)
		a.button = false
		run(s, 0.4)
		n += 1
	check(b.ko > 0.0 and n >= 6 and n <= 10, "knocked out after %d punches" % n)
	put(b, 0, 0)
	run(s, 1.0)
	check(b.pos[2].y < 0.9, "a knocked-out bun lies down: head %.2f" % b.pos[2].y)
	run(s, 3.0)
	check(b.ko <= 0.0 and b.pos[2].y > 1.3, "gets up again: head %.2f" % b.pos[2].y)

func test_grab_and_throw_over_the_edge() -> void:
	var s := duel()
	var a := s.buns[0]
	var b := s.buns[1]
	put(a, 4.4, 0)
	put(b, 5.3, 0)
	a.facing = Vector3.RIGHT
	b.ko = 3.0
	a.button = true
	run(s, 0.8)
	check(a.holding == b, "holding the button grabs")
	a.button = false
	run(s, 2.5)
	check(not b.alive and s.over and s.winner == 0, "thrown off the table and lost")

func test_held_bun_can_wriggle_free() -> void:
	var s := duel()
	var a := s.buns[0]
	var b := s.buns[1]
	put(a, 0, 0)
	put(b, 0.9, 0)
	a.facing = Vector3.RIGHT
	a.button = true
	a.move = Vector2(1, 0)
	run(s, 0.9)
	check(a.holding == b, "a held button follows up a punch with a grab")
	a.move = Vector2.ZERO
	for i in 6:
		b.button = true
		run(s, 0.05)
		b.button = false
		run(s, 0.05)
	check(b.held_by == null, "wriggled free")

func test_walking_off_falls() -> void:
	var s := duel()
	s.buns[0].move = Vector2(-1, 0)
	run(s, 3.0)
	check(not s.buns[0].alive and s.winner == 1, "fell off")

func test_team_mates_do_not_hurt() -> void:
	var s := duel([0, 0, 1])
	put(s.buns[0], 0, 0)
	put(s.buns[1], 1, 0)
	s.buns[0].facing = Vector3.RIGHT
	s.buns[0].button = true
	run(s, 0.3)
	check(s.buns[1].wobble == 0.0, "no friendly fire")

func test_bot_matches_always_finish() -> void:
	var longest := 0.0
	var wins := {}
	var falls := 0
	var sum := 0.0
	var seen := {}
	for m in 16:
		var s := BuchtySim.new()
		var teams: Array = [[0, 1], [0, 1, 2, 3], [0, 0, 1, 1], [0, 1, 2]][m % 4]
		s.setup(teams, m)
		var bots := []
		for i in teams.size():
			bots.append(BuchtyBot.new(m * 10 + i, 0.6))
		while not s.over and s.time < 120.0:
			for i in teams.size():
				if s.buns[i].alive:
					bots[i].drive(s, s.buns[i], DT)
			s.step(DT)
			for e in s.events:
				seen[e.type] = seen.get(e.type, 0) + 1
			s.events.clear()
			for b in s.buns:
				for p in b.pos:
					if not p.is_finite():
						check(false, "physics exploded")
						return
		check(s.over, "match %d finished" % m)
		sum += s.time
		longest = maxf(longest, s.time)
		wins[s.winner] = wins.get(s.winner, 0) + 1
		falls += int(s.time < 6.0)
	print("      16 bot rounds, average %.0f s, longest %.0f s, winners %s, under 6 s: %d" % [sum / 16, longest, wins, falls])
	print("      ", seen)
	check(seen.get("throw", 0) >= 5, "bots grab and throw")
	check(longest < 90.0, "rounds stay short: %.0f s" % longest)

func test_step_is_cheap() -> void:
	var s := duel([0, 1, 2, 3])
	var t := Time.get_ticks_usec()
	run(s, 5.0)
	var ms := (Time.get_ticks_usec() - t) / 300000.0
	print("      4 buns: %.3f ms per step" % ms)
	check(ms < 2.0, "step takes %.2f ms" % ms)

# ------------------------------------------------- the whole game, real input ---

func send(e: InputEvent, frames_after := 3) -> void:
	Input.parse_input_event(e)
	for i in frames_after:
		await tree.process_frame

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	await send(e)

func tap_key(code: Key) -> void:
	await key(code, true)
	await key(code, false)

func pad(button: JoyButton, down: bool, device := 0) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = down
	e.pressure = float(down)
	await send(e)

func game() -> BuchtyGame:
	release_all()
	InputManager.device = InputManager.Device.REMOTE
	GameManager.goto_buchty()
	for i in 30:
		await tree.process_frame
		if tree.current_scene is BuchtyGame:
			break
	await frames(10)
	return tree.current_scene as BuchtyGame

func test_game_lobby_and_two_devices() -> void:
	var g := await game()
	check(g.players == ["keys"] and g.bot_count == 1, "remote is in, one computer opponent")
	await tap_key(KEY_RIGHT)
	check(g.bot_count == 2, "right adds a computer player")
	await tap_key(KEY_DOWN)
	check(g.team_mode and g._teams() == [0, 1, 1], "team mode")
	await tap_key(KEY_UP)
	await tap_key(KEY_F)
	check(g.players == ["keys", "wasd"], "second player joins: %s" % [g.players])
	await tap_key(KEY_LEFT)
	await tap_key(KEY_LEFT)
	check(g.bot_count == 0 and g.sim.buns.size() == 2, "two people, no computer")
	await tap_key(KEY_ENTER)
	check(g.state == BuchtyGame.State.COUNTDOWN, "OK starts")
	for i in 400:
		await tree.process_frame
		if g.state == BuchtyGame.State.FIGHT:
			break
	var a := g.sim.buns[0].pos[0]
	var b := g.sim.buns[1].pos[0]
	await key(KEY_DOWN, true)
	await key(KEY_W, true)
	await frames(30)
	check(g.sim.buns[0].pos[0].z > a.z + 0.5, "first player moves")
	check(g.sim.buns[1].pos[0].z < b.z - 0.3, "second player moves at the same time")
	await key(KEY_DOWN, false)
	await key(KEY_W, false)
	# Back pauses, Back again resumes, and the menu leads home.
	await tap_key(KEY_ESCAPE)
	check(g.host.is_open(), "Back pauses")
	var t := g.sim.time
	await frames(20)
	check(g.sim.time == t, "the fight stands still")
	await tap_key(KEY_ESCAPE)
	check(not g.host.is_open(), "Back resumes")
	await tap_key(KEY_ESCAPE)
	await tap_key(KEY_DOWN)
	await tap_key(KEY_DOWN)
	await tap_key(KEY_DOWN)                   # past the textures button
	await tap_key(KEY_ENTER)
	await frames(20)
	check(tree.current_scene is Dashboard, "returns to TVPlay")

func test_game_full_match_and_rematch() -> void:
	var g := await game()
	g._start_match()
	g.players[0] = 77          # missing pad: the computer plays for it
	for i in 60 * 400:
		await tree.process_frame
		if g.state == BuchtyGame.State.MATCH_END:
			break
	check(g.state == BuchtyGame.State.MATCH_END, "a match reaches its end")
	check(g.score.values().max() == 3, "first to three: %s" % g.score)
	await frames(120)
	g.players[0] = "keys"
	await tap_key(KEY_ENTER)
	check(g.state == BuchtyGame.State.COUNTDOWN and g.score.is_empty(), "OK plays again")
	GameManager.goto_dashboard()
	await frames(20)
