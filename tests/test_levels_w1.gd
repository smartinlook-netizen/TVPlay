extends "res://tests/test_case.gd"
## A bot drives the real PlayerController through every World 1 level with
## simulated input, one direction at a time (as a TV remote would). It is kept
## invulnerable to damage; it never teleports and any fall fails the test.
## Relic detours are part of each route, so reach and return are both proven.
##
## Commands: ["go",x,z] walk · ["jump",tx,tz,lx,lz] run up, jump at t, land at l
## ["hop",lx,lz] jump from where you stand · ["pad",px,pz,lx,lz] use a bounce pad
## ["ride",ax,az,"a"|"b"] wait for the moving platform to dock · ["wait",frames]
## ["boss"] fight the Guardian

const DIRS := {"move_left": Vector2(-1, 0), "move_right": Vector2(1, 0), "move_forward": Vector2(0, -1), "move_back": Vector2(0, 1)}
const STEP_LIMIT := 900

const W1L1 := [
	["go", 0, -18], ["jump", 0, -23.5, 0, -28.5],
	["go", 0, -31], ["go", 0, -46], ["jump", 0, -48.6, 0, -52.5],
	["go", 0, -63], ["jump", 0, -65.5, 0, -71],
	# Relic 0 on the side outcrop, and back.
	["go", 0, -75], ["jump", 3.6, -75, 7.8, -75], ["go", 8.8, -75], ["jump", 6.6, -75, 2.0, -75],
	["go", 0, -77], ["go", 0, -82], ["jump", 0, -83.5, 0, -88.75], ["jump", 0, -90.6, 0, -95.75], ["jump", 0, -97.6, 0, -102.5],
	["go", 0, -103], ["go", 0, -119],
	# Relic 1 by bounce shroom.
	["go", 1.5, -121], ["pad", 3.6, -121, 9.4, -121], ["go", 9.8, -121], ["jump", 7.3, -121, 1.2, -121],
	["go", 0, -128], ["go", 0, -144], ["jump", 0, -145.5, 0, -151], ["go", 0, -153],
	["jump", 0, -155.6, 0, -161], ["go", 0, -164], ["jump", 0, -165.6, 0, -171],
	["go", 0, -180],
	# Relic 2 behind the crate wall.
	["go", -10.5, -180], ["go", 0, -180],
	["go", 0, -188], ["jump", 0, -189.5, 0, -195], ["jump", 0, -196.9, 0, -202.5],
	["go", 0, -206], ["jump", 0, -207.5, 0, -212.5], ["go", 0, -225],
]

const W1L2 := [
	["go", 0, -21], ["jump", 0, -23.5, 0, -28], ["go", 0, -31], ["jump", 0, -33.5, 0, -39],
	["go", 0, -48.5],
	# Relic 0 across the crumbling stone; wait for it to re-form and come back.
	["go", 0, -54], ["go", -3.0, -54], ["jump", -4.6, -54, -7.6, -54], ["hop", -12.0, -54], ["go", -12.8, -54],
	["wait", 240], ["jump", -10.6, -54, -7.6, -54], ["hop", -3.0, -54], ["go", 0, -54],
	["go", 0, -60], ["ride", 0, -65.75, "a"], ["jump", 0, -61.6, 0, -65.75], ["ride", 0, -65.75, "b"], ["jump", 0, -77.7, 0, -82.5],
	["go", 0, -96], ["jump", 0, -97.6, 0, -102.5], ["hop", 0, -108], ["hop", 0, -113.5], ["hop", 0, -119.3],
	["go", 0, -125], ["go", 0, -132.5],
	["ride", 0, -138, "a"], ["jump", 0, -133.6, 0, -138],
	# Relic 1: ride the first raft right and step off.
	["ride", 0, -138, "b"], ["jump", 7.5, -138, 10.8, -138], ["go", 11.4, -138],
	["ride", 0, -138, "b"], ["jump", 9.4, -138, 6, -138], ["ride", 0, -138, "a"],
	["jump", 0, -139.6, 0, -145], ["ride", 0, -145, "a"], ["jump", 0, -146.6, 0, -151.5],
	["go", 0, -164], ["jump", 0, -165.6, 0, -171], ["go", 0, -174], ["jump", 0, -175.6, 0, -181],
	["go", 0, -184], ["jump", 0, -185.6, 0, -191], ["go", 0, -194], ["jump", 0, -195.6, 0, -201],
	# Relic 2 on the lower ledge, mushroom back up.
	["go", 0, -208], ["go", 2.6, -208], ["jump", 4.2, -208, 8.2, -208], ["go", 9.6, -208], ["pad", 6.2, -208, 2.5, -208],
	["go", 0, -208], ["go", 0, -213], ["jump", 0, -214.6, 0, -219.5], ["hop", 0, -225],
	["ride", 0, -230.75, "a"], ["jump", 0, -226.6, 0, -230.75], ["ride", 0, -230.75, "b"], ["jump", 0, -237.7, 0, -242.5],
	["go", 0, -258],
]

const W1L3 := [
	["go", 0, -14], ["wait", 100], ["go", 0, -26], ["jump", 0, -28.2, 0, -33],
	["go", 0, -52], ["go", 0, -63],
	# Relic 0 in the hidden room.
	["go", -12.8, -63], ["go", 0, -63],
	["go", 0, -75], ["go", 1.8, -78], ["go", 1.8, -87], ["go", -1.8, -87.5], ["go", -1.8, -96], ["go", 0, -99],
	["go", 0, -108], ["jump", 4.2, -108, 8.2, -108], ["go", 9.4, -108], ["wait", 100], ["jump", 7.0, -108, 3.0, -108],
	["go", 0, -112], ["go", 0, -120], ["jump", 0, -121.6, 0, -126.5], ["hop", 0, -132], ["hop", 0, -137.5], ["hop", 0, -143.3],
	# Far plate, then relic 1 in the treasury.
	["go", 0, -156], ["jump", -4.2, -156, -8.4, -156], ["go", -9, -156], ["wait", 100], ["jump", -6.8, -156, -3.0, -156],
	["go", 0, -156], ["go", 0, -149], ["go", 9, -149], ["go", 9, -160.5], ["go", 9, -149], ["go", 0, -149],
	["go", 0, -163], ["go", 0, -172],
	# Relic 2 up the broken stairs.
	["jump", 5.0, -172, 8.6, -172], ["jump", 8.6, -173.2, 8.6, -177.6], ["go", 8.6, -178.2],
	["jump", 7.3, -177.6, 3.0, -177.6], ["go", 0, -178], ["go", 0, -186],
	["jump", 0, -187.6, 0, -193], ["go", 1.7, -195], ["go", 1.7, -203], ["go", 0, -204], ["go", 0, -212.5],
	["jump", 0, -213.6, 0, -219], ["go", -3.4, -221], ["wait", 100], ["go", 0, -224], ["go", 0, -242],
]

const W1BOSS := [
	["go", 0, -11], ["jump", 0, -13.6, 0, -19], ["go", 0, -28], ["go", 0, -36], ["boss"],
]

var l: LevelKit
var p: PlayerController
var _fail := ""
var _stuck := 0
var _spin_down := 0

func test_w1l1_jungle_awakening() -> void:
	await _play("w1l1", W1L1, 3, Vector2i(60, 120), Vector2i(15, 30))

func _off_w1l2_broken_bridges() -> void:
	await _play("w1l2", W1L2, 3, Vector2i(60, 120), Vector2i(15, 30))

func _off_w1l3_ancient_ruins() -> void:
	await _play("w1l3", W1L3, 3, Vector2i(60, 120), Vector2i(15, 30))

func _off_w1boss_guardian() -> void:
	await _play("w1boss", W1BOSS, 0, Vector2i(10, 40), Vector2i(3, 12))

func _play(id: String, route: Array, relics: int, token_range: Vector2i, crate_range: Vector2i) -> void:
	l = await load_level(id) as LevelKit
	check(l != null, "level %s did not load" % id)
	if l == null:
		return
	p = l.player
	InputManager.device = InputManager.Device.REMOTE
	var placed := l.get_children().filter(func(c): return c is Relic).size()
	check(placed == relics, "%s has %d relics" % [id, placed])
	var t := GameManager.tokens_total
	var c := GameManager.crates_total
	check(t >= token_range.x and t <= token_range.y, "%s token total %d" % [id, t])
	check(c >= crate_range.x and c <= crate_range.y, "%s crate total %d" % [id, c])
	_fail = ""
	var total_frames := 0
	var start := Engine.get_physics_frames()
	for i in route.size():
		var cmd: Array = route[i]
		await _run_command(cmd)
		if _fail != "" or not GameManager.running:
			if _fail != "":
				check(false, "%s step %d %s: %s at %s" % [id, i, str(cmd), _fail, str(p.global_position.snapped(Vector3.ONE * 0.1))])
			break
	release_all()
	total_frames = Engine.get_physics_frames() - start
	check(not GameManager.running, "%s not completed, player at %s" % [id, str(p.global_position.snapped(Vector3.ONE * 0.1))])
	check(GameManager.relics.size() == relics, "%s collected relics %s" % [id, str(GameManager.relics)])
	check(GameManager.deaths == 0, "%s deaths %d" % [id, GameManager.deaths])
	print("      %s: tokens %d/%d, crates %d/%d, relics %d, bot time %.0f s" % [id, GameManager.tokens, t, GameManager.crates, c, GameManager.relics.size(), total_frames / 60.0])
	check(SaveManager.data.levels.get(id, {}).get("completed", false), "%s completion not saved" % id)

# ----------------------------------------------------------------- driving ---

## One physics frame; returns false once the route must stop.
func _tick() -> bool:
	p.invulnerable = 1.0
	await frames(1)
	if _spin_down > 0:
		_spin_down -= 1
		if _spin_down == 0:
			release("spin")
	if p.dead or p.global_position.y < l.kill_y + 0.5:
		_fail = "fell"
	return _fail == "" and GameManager.running

func _press_spin() -> void:
	hold("spin")
	_spin_down = 2

## Hold a single direction (or none).
func _steer(dir: Vector2, strength := 1.0) -> void:
	for a: String in DIRS:
		if DIRS[a] == dir:
			Input.action_press(a, strength)
		else:
			Input.action_release(a)

## One cardinal step toward `to`; true when there.
func _toward(to: Vector2, tol := 0.3) -> bool:
	var d := to - Vector2(p.global_position.x, p.global_position.z)
	if absf(d.x) <= tol and absf(d.y) <= tol:
		_steer(Vector2.ZERO)
		return true
	var dir := Vector2(signf(d.x), 0) if absf(d.x) > tol else Vector2(0, signf(d.y))
	var dist := absf(d.x) if dir.x != 0 else absf(d.y)
	_steer(dir, clampf(dist / 1.6, 0.5, 1.0))
	# Crates in the way get spun, as a player would.
	_stuck = _stuck + 1 if Vector2(p.velocity.x, p.velocity.z).length() < 0.6 else 0
	if _stuck > 15:
		_stuck = 0
		_press_spin()
	return false

func _walk(to: Vector2, tol := 0.3) -> void:
	_stuck = 0
	for f in STEP_LIMIT:
		if _toward(to, tol):
			return
		if not await _tick():
			return
	_fail = "could not walk there"

## Airborne control along the jump direction until landing.
func _fly(dir: Vector2, land: Vector2) -> void:
	var left_ground := false
	for f in 240:
		var left := (land - Vector2(p.global_position.x, p.global_position.z)).dot(dir)
		var v := Vector2(p.velocity.x, p.velocity.z).dot(dir)
		var brake := maxf(v, 0.0) * maxf(v, 0.0) / (2.0 * PlayerController.AIR_ACCEL)
		if left > brake + 0.15:
			_steer(dir)
		elif left < -0.5:
			_steer(-dir)
		else:
			_steer(Vector2.ZERO)
		if not await _tick():
			return
		if not p.is_on_floor():
			left_ground = true
		elif left_ground and f > 8:
			_steer(Vector2.ZERO)
			release("jump")
			if absf(left) > 2.2:
				_fail = "landed %.1f short of the target" % left
			await _settle()
			return
	_fail = "never landed"

func _settle() -> void:
	for f in 12:
		if not await _tick():
			return

func _jump(dir: Vector2, land: Vector2) -> void:
	_steer(dir)
	hold("jump")
	if not await _tick():
		return
	await _fly(dir, land)

func _run_command(cmd: Array) -> void:
	match cmd[0]:
		"go":
			await _walk(Vector2(cmd[1], cmd[2]))
		"wait":
			_steer(Vector2.ZERO)
			for f in cmd[1]:
				if not await _tick():
					return
		"jump":
			var take := Vector2(cmd[1], cmd[2])
			var land := Vector2(cmd[3], cmd[4])
			var dir := _cardinal(land - take)
			await _walk(take - dir * 1.5, 0.25)
			_steer(dir)
			for f in 120:
				if _fail != "" or (Vector2(p.global_position.x, p.global_position.z) - take).dot(dir) >= 0.0:
					break
				if not await _tick():
					return
			if _fail == "":
				await _jump(dir, land)
		"hop":
			var land := Vector2(cmd[1], cmd[2])
			await _jump(_cardinal(land - Vector2(p.global_position.x, p.global_position.z)), land)
		"pad":
			var pad := Vector2(cmd[1], cmd[2])
			var land := Vector2(cmd[3], cmd[4])
			for f in STEP_LIMIT:
				if p.velocity.y > 8.0:
					break
				_toward(pad, 0.2)
				if not await _tick():
					return
			if p.velocity.y <= 8.0:
				_fail = "pad did not launch"
				return
			await _fly(_cardinal(land - pad), land)
		"ride":
			_steer(Vector2.ZERO)
			var mp := _platform(Vector2(cmd[1], cmd[2]))
			if mp == null:
				_fail = "no moving platform there"
				return
			var tr := mp.travel_time()
			var period := 2.0 * (tr + MovingPlatform.PAUSE)
			var dock := 0.0 if cmd[3] == "a" else MovingPlatform.PAUSE + tr
			for f in 1200:
				var since := fposmod(mp._t - dock + 0.15, period)
				if since < 0.35:
					return
				if not await _tick():
					return
			_fail = "platform never docked"
		"boss":
			await _fight()

func _cardinal(d: Vector2) -> Vector2:
	return Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))

func _platform(a: Vector2) -> MovingPlatform:
	for c in l.get_children():
		if c is MovingPlatform and Vector2(c.point_a.x, c.point_a.z).distance_to(a) < 0.1:
			return c
	return null

func _fight() -> void:
	var g := tree.get_first_node_in_group("guardian") as Guardian
	if g == null:
		_fail = "no guardian"
		return
	var engaged := false
	var hits := 0
	for f in 60 * 180:
		if g.state == Guardian.State.DEFEATED:
			break
		engaged = engaged or g.state != Guardian.State.WAITING
		hits = Guardian.MAX_HEALTH - g.health
		if g.state == Guardian.State.KNEEL:
			var core := Vector2(g.core.global_position.x, g.core.global_position.z)
			var at := Vector2(p.global_position.x, p.global_position.z)
			if at.distance_to(core) < 1.7:
				_steer(Vector2.ZERO)
				# Face the core and spin.
				if f % 40 == 0:
					_press_spin()
			else:
				_toward(core + Vector2(0, 1.3), 0.4)
		else:
			_toward(Vector2(0, -46), 0.6)
		if not await _tick():
			return
	if not engaged or g.state != Guardian.State.DEFEATED:
		_fail = "Guardian not defeated (%d hits)" % hits
		return
	# The portal appears in the middle of the arena and arms after a moment.
	await _walk(Vector2(0, -47))
	for f in 90:
		if not await _tick():
			return
	await _walk(Vector2(0, -55))
