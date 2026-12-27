extends "res://tests/test_case.gd"

func test_run_forward() -> void:
	var l := await load_level("test")
	var p := l.player
	check(p.is_on_floor(), "player should settle on the floor")
	var z := p.position.z
	hold("move_forward")
	await frames(60)
	check(z - p.position.z > 5.0, "one second of running should cover > 5 units, got %.2f" % (z - p.position.z))

func test_jump_height_and_landing() -> void:
	var l := await load_level("test")
	var p := l.player
	hold("jump")
	var peak := 0.0
	for i in 70:
		await frames(1)
		peak = maxf(peak, p.position.y)
	release("jump")
	check(peak > 2.2 and peak < 3.2, "jump apex %.2f out of range" % peak)
	check(p.is_on_floor(), "should land again")

func test_remote_direction_then_ok_carries_forward() -> void:
	var l := await load_level("test")
	var p := l.player
	InputManager.device = InputManager.Device.REMOTE
	hold("move_forward")
	await frames(20)
	release("move_forward")
	await frames(6)
	var z := p.position.z
	await tap("jump")
	await frames(40)
	check(z - p.position.z > 3.0, "jump after releasing direction should carry forward, moved %.2f" % (z - p.position.z))

func test_spin_and_no_double_jump_when_locked() -> void:
	var l := await load_level("test")
	var p := l.player
	InputManager.device = InputManager.Device.REMOTE
	await tap("jump")
	await frames(12)
	await tap("jump")
	check(p.is_spinning(), "second OK in the air should spin on remote")

func test_double_jump_when_unlocked() -> void:
	SaveManager.data.abilities.double_jump = true
	var l := await load_level("test")
	var p := l.player
	await tap("jump")
	await frames(20)
	await tap("jump")
	check(p.velocity.y > 6.0, "double jump should push upward, vy=%.2f" % p.velocity.y)

func test_fall_costs_a_life_and_respawns() -> void:
	var l := await load_level("test")
	l.player.global_position = Vector3(40, 0, 0)
	await frames(200)
	check(GameManager.lives == GameManager.START_LIVES - 1, "lives=%d" % GameManager.lives)
	check(not l.player.dead and l.player.position.distance_to(l.spawn) < 2.0, "should respawn at spawn")

func test_save_roundtrip_and_corruption() -> void:
	SaveManager.data.levels["w1l1"] = {"completed": true}
	check(SaveManager.save_game(), "save should succeed")
	SaveManager.save_game()
	SaveManager.load_game()
	check(SaveManager.data.levels.has("w1l1"), "progress should reload")
	check(LevelManager.is_unlocked("w2l1"), "w2l1 should be open")
	var f := FileAccess.open(SaveManager.path, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	SaveManager.load_game()
	check(SaveManager.data.levels.has("w1l1"), "backup should restore progress")
	DirAccess.remove_absolute(SaveManager.backup)
	f = FileAccess.open(SaveManager.path, FileAccess.WRITE)
	f.store_string("garbage")
	f.close()
	SaveManager.load_game()
	check(SaveManager.data.levels.is_empty(), "defaults on unrecoverable data")
