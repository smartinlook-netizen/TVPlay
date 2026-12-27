extends "res://tests/test_case.gd"
## Every gameplay object against the real player.

var l: LevelKit
var p: PlayerController

func _load() -> void:
	release_all()
	tree.paused = false
	GameManager.start_level("test_gp")
	var old := tree.current_scene
	tree.change_scene_to_file("res://tests/gameplay_level.tscn")
	for i in 60:
		await tree.process_frame
		if tree.current_scene != old and tree.current_scene is LevelKit:
			break
	await frames(30)
	l = tree.current_scene as LevelKit
	p = l.player
	InputManager.device = InputManager.Device.GAMEPAD

func _put(at: Vector3, wait := 4) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.invulnerable = 0.0
	await frames(wait)

func _spin() -> void:
	await tap("spin")
	await frames(30)

func _hp() -> int:
	return GameManager.health

func _heal() -> void:
	GameManager.health = GameManager.MAX_HEALTH
	p.invulnerable = 0.0

func test_tokens_and_relics() -> void:
	SaveManager.data.levels["test_gp"] = {"relics": [2.0]}
	await _load()
	l.token_line(Vector3(0, 0, -3), Vector3(0, 0, -7), 5)
	l.token_arc(Vector3(5, 0, -3), Vector3(5, 0, -9), 2.0, 5)
	var fresh := l.relic(0, Vector3(0, 0, -9))
	var old := l.relic(2, Vector3(-5, 0, -9))
	check(GameManager.tokens_total == 10, "token total %d" % GameManager.tokens_total)
	check(old.ghost and not fresh.ghost, "saved relic should be ghostly")
	hold("move_forward")
	await frames(90)
	release_all()
	check(GameManager.tokens == 5, "collected %d of 5" % GameManager.tokens)
	check(GameManager.relics == [0], "relic list %s" % str(GameManager.relics))

func test_crates() -> void:
	await _load()
	var wood := l.crate(Vector3(0, 0, -3))
	var tok := l.crate(Vector3(4, 0, -3), "token")
	var high := l.crate(Vector3(8, 2.2, -3))
	var stomp := l.crate(Vector3(-4, 0, -3), "life")
	var stack := l.crate_stack(Vector3(-8, 0, -3), 3)
	var spring := l.crate(Vector3(12, 0, -3), "bounce")
	check(GameManager.crates_total == 8, "crate total %d" % GameManager.crates_total)
	check(GameManager.tokens_total == Crate.TOKENS_INSIDE, "token crate registers tokens")
	await _put(Vector3(0, 0, -1.6))
	await _spin()
	check(wood.broken, "spin breaks wood")
	await _put(Vector3(4, 0, -1.6))
	await _spin()
	check(tok.broken and GameManager.tokens == Crate.TOKENS_INSIDE, "token crate pays out")
	await _put(Vector3(8, 0, -3), 2)
	await tap("jump")
	await frames(40)
	check(high.broken, "head bump breaks a floating crate")
	var lives := GameManager.lives
	await _put(Vector3(-4, 2.5, -3), 30)
	check(stomp.broken and GameManager.lives == lives + 1, "stomping life crate gives a life")
	await _put(Vector3(-8, 0, -1.6))
	await _spin()
	await frames(40)
	check(stack[0].broken, "bottom crate broken by spin")
	var rest := stack.filter(func(c): return not c.broken)
	for i in rest.size():
		check(absf(rest[i].position.y - Crate.SIZE * i) < 0.05, "stack should drop, y=%.2f" % rest[i].position.y)
	await _put(Vector3(12, 2.6, -3), 1)
	var peak := 0.0
	for i in 60:
		await frames(1)
		peak = maxf(peak, p.position.y)
	check(peak > 4.0, "bounce crate launch peak %.2f" % peak)
	check(not spring.broken and spring.counted, "bounce crate stays and counts once")
	await _put(Vector3(12, 0, -1.6))
	await _spin()
	check(spring.broken, "spin breaks bounce crate")
	check(GameManager.crates == GameManager.crates_total - rest.size(), "crates %d/%d" % [GameManager.crates, GameManager.crates_total])

func test_tnt() -> void:
	await _load()
	var tnt := l.crate(Vector3(0, 0, -5), "tnt")
	var near := l.crate(Vector3(2, 0, -5))
	var other := l.crate(Vector3(-2, 0, -5), "tnt")
	var bug := l.beetle(Vector3(0, 0, -7), Vector3(0.2, 0, -7))
	await _put(Vector3(0, 2.2, -5), 30)
	check(tnt.fuse > 0.0 and not tnt.broken, "stomp lights the fuse")
	await _put(Vector3(0, 0, -3), 60)
	check(not tnt.broken, "fuse lasts about 3 s")
	await frames(140)
	check(tnt.broken, "tnt exploded")
	check(_hp() == 2, "blast hurts the player, hp=%d" % _hp())
	check(near.broken and bug.defeated, "blast breaks crates and kills enemies")
	await frames(30)
	check(other.broken, "tnt chains")
	_heal()
	var third := l.crate(Vector3(8, 0, -5), "tnt")
	await _put(Vector3(8, 0, -3.6))
	await tap("spin")
	await frames(3)
	check(third.broken, "spinning tnt detonates at once")

func test_checkpoint_respawn_and_persistence() -> void:
	await _load()
	var cp := l.checkpoint(Vector3(0, 0, -6))
	var box := l.crate(Vector3(4, 0, -6))
	var bug := l.beetle(Vector3(-6, 0, -20), Vector3(-2, 0, -20))
	await _put(Vector3(0, 0, -6), 10)
	check(cp.active, "checkpoint activates")
	box.break_crate()
	p.kill()
	await frames(130)
	check(not p.dead and p.position.distance_to(Vector3(0, 0, -6)) < 1.0, "respawn at checkpoint, at %s" % p.position)
	check(box.broken, "broken crate stays broken")
	check(not bug.defeated and bug.position.distance_to(bug.home) < 2.5, "living beetle reset")

func test_finish_and_sign() -> void:
	await _load()
	var s := l.sign_post(Vector3(5, 0, -6), "Press {jump} to jump, {spin} to spin!")
	check(s.label.text == "Press A to jump, X to spin!", s.label.text)
	l.finish(Vector3(0, 0, -6))
	await _put(Vector3(0, 0, -3))
	hold("move_forward")
	await frames(60)
	check(not GameManager.running, "portal completes the level")

func test_bounce_pad() -> void:
	await _load()
	l.bounce_pad(Vector3(0, 0, -4))
	await _put(Vector3(0, 0, -2))
	hold("move_forward")
	var peak := 0.0
	for i in 60:
		await frames(1)
		peak = maxf(peak, p.position.y)
		if p.position.z < -4.0:
			release("move_forward")
	check(peak > 4.0, "bounce pad peak %.2f" % peak)

func test_moving_platform() -> void:
	await _load()
	var m := l.moving_platform(Vector3(30, 1, 0), Vector3(30, 3, -12), Vector2(3, 3), 3.0)
	m.reset()
	await frames(2)
	await _put(Vector3(30, 1.05, 0), 30)
	check(p.is_on_floor(), "standing on the platform")
	await frames(300)
	check(p.position.z < -9.0 and p.position.y > 2.5 and p.is_on_floor(), "player rides it, at %s" % p.position)
	m.reset()
	await frames(2)
	check(absf(m.position.z) < 0.1, "reset returns it to a")

func test_falling_platform() -> void:
	await _load()
	var f := l.falling_platform(Vector3(30, 0, 0), Vector2(3, 3))
	await _put(Vector3(30, 0.05, 0), 20)
	check(f.state == FallingPlatform.State.SHAKING and p.is_on_floor(), "shakes under the player")
	await frames(60)
	check(f.state == FallingPlatform.State.FALLING and p.position.y < -1.0, "falls away, y=%.2f" % p.position.y)
	await _put(Vector3(0, 0, 0))
	await frames(200)
	check(f.state == FallingPlatform.State.IDLE and f.collision_layer != 0, "comes back")
	await _put(Vector3(30, 0.05, 0), 60)
	f.reset()
	check(f.state == FallingPlatform.State.IDLE, "reset()")

func test_spikes() -> void:
	await _load()
	l.spikes(Vector3(0, 0, -5), 4, 2)
	var timed := l.spikes(Vector3(8, 0, -5), 3, 2, true)
	await _put(Vector3(0, 0.1, -5), 6)
	check(_hp() == 2, "static spikes hurt, hp=%d" % _hp())
	_heal()
	await _put(Vector3(12, 0, -5))
	timed.reset()
	await frames(10)
	check(not timed.raised and not timed.warning, "starts hidden")
	await _put(Vector3(8, 0.05, -5), 1)
	check(_hp() == 3, "hidden spikes are harmless")
	await frames(int((Spikes.HIDDEN_TIME + 0.1) * 60))
	check(timed.warning and _hp() == 3, "telegraph before rising")
	await frames(60)
	check(timed.raised and _hp() == 2, "raised spikes hurt, hp=%d" % _hp())

func test_rotator() -> void:
	await _load()
	var r := l.rotator(Vector3(0, 0, -8), 3.5, 100.0)
	r.reset()
	await _put(Vector3(0, 0, -6), 130)
	check(_hp() < 3, "bar hits a standing player")
	_heal()
	await _put(Vector3(6, 0, -8))
	r.reset()
	await _put(Vector3(0, 0, -6), 1)
	# The bar (along X at angle 0) reaches +Z after a quarter turn.
	while r.angle > -10.0 and absf(wrapf(r.angle - PI / 2.0, -PI, PI)) > 0.75:
		p.global_position = Vector3(0, 0, -6)
		await frames(1)
	hold("jump")
	await frames(45)
	release_all()
	check(_hp() == 3, "a jump clears the bar, hp=%d" % _hp())

func test_crusher() -> void:
	await _load()
	var c := l.crusher(Vector3(0, 0, -8))
	c.reset()
	await _put(Vector3(0, 0, -8), 1)
	var warned := false
	for i in 200:
		await frames(1)
		warned = warned or (c.warning and _hp() == 3)
		if _hp() < 3:
			break
	check(warned, "telegraphs before slamming")
	check(_hp() == 2, "crusher hurts, hp=%d" % _hp())
	await _put(Vector3(0, 0, -3))
	c.reset()
	await frames(int((Crusher.WAIT + Crusher.WARN + 0.4) * 60))
	_heal()
	hold("move_forward")
	await frames(25)
	check(p.position.z > -6.5 or p.position.y > 1.0, "resting block is solid, z=%.2f" % p.position.z)

func test_switch_gate() -> void:
	await _load()
	var spun := l.switch_gate(Vector3(5, 0, -4), Vector3(0, 0, -10), 6, 4)
	var stepped := l.switch_gate(Vector3(-8, 0, -4), Vector3(-8, 0, -10), 4, 4)
	await _put(Vector3(0, 0, -8.5))
	hold("move_forward")
	await frames(30)
	release_all()
	check(p.position.z > -9.8, "closed gate blocks")
	await _put(Vector3(5, 0, -2.3))
	check(not spun.open, "not pressed from a distance")
	await _spin()
	check(spun.open, "spin presses the switch")
	await frames(60)
	await _put(Vector3(0, 0, -8.5))
	hold("move_forward")
	await frames(30)
	release_all()
	check(p.position.z < -11.0, "open gate lets the player through, z=%.2f" % p.position.z)
	await _put(Vector3(-8, 0, -4), 10)
	check(stepped.open, "stepping on the plate works")

func test_beetle_and_crab() -> void:
	await _load()
	var a := l.beetle(Vector3(0, 0, -6), Vector3(0.01, 0, -6))
	var b := l.beetle(Vector3(4, 0, -6), Vector3(4.01, 0, -6))
	var c := l.beetle(Vector3(8, 0, -6), Vector3(8.01, 0, -6))
	var walker := l.beetle(Vector3(-12, 0, -6), Vector3(-4, 0, -6))
	var crab := l.crab(Vector3(-8, 0, -15), Vector3(-7.99, 0, -15))
	var x := walker.position.x
	await _put(Vector3(0, 2.2, -6), 30)
	check(a.defeated and _hp() == 3 and p.position.y > 0.3, "stomp kills and bounces")
	await _put(Vector3(4, 0, -4.4))
	await _spin()
	check(b.defeated and _hp() == 3, "spin kills")
	await _put(Vector3(8, 0, -5.4), 6)
	check(_hp() == 2 and not c.defeated, "touch hurts")
	check(walker.position.x > x + 1.0, "beetle patrols")
	_heal()
	await _put(Vector3(-8, 0, -13.6))
	await _spin()
	check(not crab.defeated and _hp() == 3, "crab shrugs off spin, hp=%d" % _hp())
	await frames(60)
	await _put(Vector3(crab.position.x, 2.2, crab.position.z), 30)
	check(crab.defeated and _hp() == 3, "stomp beats the crab")

func test_bat_and_spitter() -> void:
	await _load()
	var bat := l.bat(Vector3(0, 0, -6), Vector3(0.01, 0, -6))
	await _put(Vector3(0, 0, -4.4))
	await _spin()
	check(bat.defeated, "spin kills the bat")
	var bat2 := l.bat(Vector3(6, 0, -6), Vector3(6.01, 0, -6))
	await _put(Vector3(6, 0, -5.6), 10)
	check(_hp() == 2 and not bat2.defeated, "bat touch hurts")
	bat2.die()
	_heal()
	var bloom := l.spitter(Vector3(-6, 0, -30))
	await _put(Vector3(-6, 0, -22), 1)
	var telegraphed := false
	for i in 260:
		await frames(1)
		telegraphed = telegraphed or (bloom.charging and bloom.shot.life <= 0.0)
		if _hp() < 3:
			break
	check(telegraphed, "inflates before spitting")
	check(_hp() == 2, "seed hits, hp=%d" % _hp())
	_heal()
	for i in 260:
		await frames(1)
		if bloom.shot.life > 0.0 and bloom.shot.global_position.distance_to(p.global_position + Vector3.UP * 0.6) < 2.0:
			break
	await tap("spin")
	await frames(30)
	check(_hp() == 3 and bloom.shot.life <= 0.0, "spin swats the seed hp=%d life=%f" % [_hp(), bloom.shot.life])
	await _put(Vector3(-6, 0, -28.5))
	await _spin()
	check(bloom.defeated and bloom.shot.life <= 0.0, "spin kills the bloom")

func test_boar() -> void:
	await _load()
	var boar := l.boar(Vector3(0, 0, -20), 10.0)
	await _put(Vector3(0, 0, -13), 2)
	await frames(10)
	check(boar.state == BrambleBoar.State.SCRAPE, "scrapes first")
	await frames(20)
	check(_hp() == 3, "no damage during the telegraph")
	# Jump the charge.
	for i in 120:
		await frames(1)
		if boar.state == BrambleBoar.State.CHARGE and p.position.z - boar.position.z < 3.2:
			break
	hold("jump")
	await frames(40)
	release_all()
	check(_hp() == 3, "charge can be jumped, hp=%d" % _hp())
	for i in 120:
		await frames(1)
		if boar.state == BrambleBoar.State.DAZED:
			break
	check(boar.state == BrambleBoar.State.DAZED, "dazed after the charge")
	await _put(boar.position + Vector3(0, 0, -1.6))
	await _spin()
	check(boar.defeated and _hp() == 3, "dazed boar can be beaten")
	var tough := l.boar(Vector3(8, 0, -20), 8.0)
	await _put(Vector3(8, 0, -13.5), 2)
	for i in 200:
		await frames(1)
		if _hp() < 3:
			break
	check(_hp() == 2 and not tough.defeated, "charge hurts a player who stands still")

## Plays the fight with no invulnerability tricks: jump the wave and the arm,
## walk out of boulder markers, spin the core. Proves every attack is avoidable.
func test_guardian_full_fight() -> void:
	await _load()
	var g := l.guardian(Vector3(0, 0, -40), 12.0)
	var hurt := []
	var seen := {}
	await _put(Vector3(0, 0, -40), 5)
	check(g.state == Guardian.State.INTRO, "boss wakes in the arena")
	var min_telegraph := 99.0
	var tele_t := 0
	var last_hp := _hp()
	var reset_done := false
	for i in 60 * 120:
		if g.state == Guardian.State.TELEGRAPH:
			tele_t += 1
			seen[g.attack] = true
		elif tele_t > 0:
			min_telegraph = minf(min_telegraph, tele_t / 60.0)
			tele_t = 0
		_drive(g)
		if g.wave_radius > 0.0 and i % 3 == 0 and OS.has_environment("GDBG"):
			print("gap %.2f y %.2f floor %s jp %s vy %.2f ce %s" % [Gp.flat_dist(p.position, g._wave_origin) - g.wave_radius, p.position.y, p.is_on_floor(), Input.is_action_pressed("jump"), p.velocity.y, p.control_enabled])
		await frames(1)
		if OS.has_environment("GDBG") and _hp() < last_hp and i > 400:
			break
		if _hp() < last_hp:
			hurt.append("%s phase %d at %s" % [g.attack, g.phase(), p.position])
		last_hp = _hp()
		if not reset_done and g.health == 3 and g.state == Guardian.State.ATTACK:
			# A death mid-fight restarts the boss.
			reset_done = true
			release_all()
			p.kill()
			await frames(100)
			check(g.health == Guardian.MAX_HEALTH and g.boulders.is_empty() and g.wave_radius < 0.0, "boss reset on respawn")
			last_hp = _hp()
			await _put(Vector3(0, 0, -40), 1)
		if g.state == Guardian.State.DEFEATED:
			break
	release_all()
	check(reset_done, "reset path exercised")
	check(g.state == Guardian.State.DEFEATED, "boss defeated, health=%d state=%d" % [g.health, g.state])
	check(hurt.is_empty(), "attacks should be avoidable: %s" % str(hurt))
	check(seen.has("slam") and seen.has("boulders") and seen.has("sweep"), "attacks seen %s" % str(seen.keys()))
	check(min_telegraph >= 0.8, "shortest telegraph %.2f" % min_telegraph)
	check(g.portal != null, "finish portal spawned")
	await frames(90)
	await _put(Vector3(0, 0, -37), 2)
	hold("move_forward")
	await frames(60)
	check(not GameManager.running, "portal finishes the boss level")

func _drive(g: Guardian) -> void:
	var want := {}
	if p.dead:
		_apply(want)
		return
	var home := Vector3(0, 0, -40)
	var goal := home
	var jump := false
	if g.state == Guardian.State.KNEEL:
		goal = g.core.global_position * Vector3(1, 0, 1)
		if Gp.flat_dist(p.position, goal) < 1.3:
			if not Input.is_action_pressed("spin"):
				want["spin"] = true
			_apply(want)
			return
	if g.wave_radius > 0.0:
		var gap := Gp.flat_dist(p.position, g._wave_origin) - g.wave_radius
		jump = gap > 0.0 and gap < 2.2
	if g.state == Guardian.State.ATTACK and g.attack == "sweep":
		var rel := p.position - g.position
		var diff := wrapf(atan2(rel.x, rel.z) - (g._root.rotation.y + g.sweep_angle), -PI, PI)
		jump = jump or (diff > 0.0 and diff < 0.4)
	for b in g.boulders:
		if Gp.flat_dist(p.position, b.at) < 2.2:
			var away: Vector3 = p.position - b.at
			away.y = 0.0
			if away.length() < 0.1:
				away = Vector3.RIGHT
			goal = p.position + away.normalized() * 3.0
			break
	var to := goal - p.position
	if Vector2(to.x, to.z).length() > 0.5:
		if to.x < -0.3: want["move_left"] = true
		if to.x > 0.3: want["move_right"] = true
		if to.z < -0.3: want["move_forward"] = true
		if to.z > 0.3: want["move_back"] = true
	# Keep OK held through the whole jump for full height.
	if jump or (not p.is_on_floor() and Input.is_action_pressed("jump")):
		want["jump"] = true
	_apply(want)

## Press/release only on change, like a real controller.
func _apply(want: Dictionary) -> void:
	for a in ["move_left", "move_right", "move_forward", "move_back", "jump", "spin"]:
		if want.has(a) and not Input.is_action_pressed(a):
			hold(a)
		elif not want.has(a) and Input.is_action_pressed(a):
			release(a)
