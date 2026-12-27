extends "res://tests/test_case.gd"
## A bot plays every World 2 level with the real controller and simulated input.
## It presses one direction at a time (like a TV remote), never teleports, and is
## only shielded from damage. Falling, stalling or missing a landing fails.

const MOVES := ["move_left", "move_right", "move_forward", "move_back"]
const STEP_LIMIT := 60 * 25

var l: CaveKit
var p: PlayerController
var _where := ""
var _frame := 0
var _crushed := 0
var _spiked := 0
var _ok := true

# ------------------------------------------------------------------ steps ---

func _walk(x: float, z: float) -> Dictionary:
	return {"op": "walk", "at": Vector3(x, 0, z)}

## Run to (x, z), jump there and land on `to` (Vector3 or Callable).
func _jump(x: float, z: float, to: Variant) -> Dictionary:
	return {"op": "jump", "at": Vector3(x, 0, z), "to": to}

## Walk onto a bounce pad and steer to `to`.
func _bounce(x: float, z: float, to: Vector3) -> Dictionary:
	return {"op": "bounce", "at": Vector3(x, 0, z), "to": to}

func _wait(cond: Callable) -> Dictionary:
	return {"op": "wait", "cond": cond}

func _relic(id: int) -> Dictionary:
	return {"op": "relic", "id": id}

## A crystal platform that has just become safe to jump to.
func _solid(name: String) -> Dictionary:
	return _wait(func(): return l.refs[name].solid_left() > 2.2)

func _docked(name: String, end: String, slack := 0.5) -> bool:
	var m: MovingPlatform = l.refs[name]
	var at: Vector3 = (m.point_a if end == "a" else m.point_b) - Vector3.UP * MovingPlatform.THICK / 2.0
	return m.position.distance_to(at) < slack

func _at_dock(name: String, end: String) -> Dictionary:
	return _wait(func(): return _docked(name, end))

func _on(name: String) -> Callable:
	return func(): return l.refs[name].position + Vector3.UP * MovingPlatform.THICK / 2.0

## Wait until a crusher has just gone up (or is still waiting up high).
func _press(name: String) -> Dictionary:
	return _wait(func():
		var c := fmod(l.refs[name]._t, Crusher.CYCLE)
		return c < 1.5 or c > Crusher.CYCLE - 0.4)

# ----------------------------------------------------------------- driver ---

func _keys(dir: String) -> void:
	for a in MOVES:
		if a == dir and not Input.is_action_pressed(a):
			hold(a)
		elif a != dir and Input.is_action_pressed(a):
			release(a)

## One direction at a time: the axis with the larger predicted error.
func _steer(at: Vector3, lead: float) -> float:
	var err := at - p.global_position
	var pred := err - Vector3(p.velocity.x, 0, p.velocity.z) * lead
	var dir := ""
	if absf(pred.x) > 0.3 and (absf(pred.x) > absf(pred.z) or (absf(err.x) > 0.6 and p.is_on_floor())):
		dir = "move_right" if pred.x > 0 else "move_left"
	elif absf(pred.z) > 0.3:
		dir = "move_back" if pred.z > 0 else "move_forward"
	_keys(dir)
	return Vector2(err.x, err.z).length()

func _tick() -> bool:
	p.invulnerable = 5.0
	await frames(1)
	_frame += 1
	if p.dead or p.global_position.y < l.kill_y:
		_fail("fell / died at %s" % p.global_position)
	for c in l.refs.values():
		if c is Crusher and c.bottom < Crusher.UP_Y - 0.5 and fmod(c._t, Crusher.CYCLE) < Crusher.CYCLE - Crusher.RISE \
				and Gp.in_box(p, c.global_position + Vector3(0, c.bottom + 1.0, 0), Crusher.HALF - Vector3(0.1, 0, 0.1)):
			_crushed += 1
		elif c is Spikes and c.raised and Gp.in_box(p, c.global_position + Vector3(0, 0.3, 0), Vector3(c.width / 2.0 - 0.1, 0.3, c.length / 2.0 - 0.1)):
			_spiked += 1
	return _ok

func _fail(why: String) -> void:
	if _ok:
		check(false, "%s: %s" % [_where, why])
		_ok = false

func _walk_to(at: Vector3, tolerance: float) -> void:
	for i in STEP_LIMIT:
		var flat := at - p.global_position
		if Vector2(flat.x, flat.z).length() < tolerance or not GameManager.running:
			return
		_steer(at, 0.08)
		if not await _tick():
			return
	_fail("could not walk to %s, stuck at %s" % [at, p.global_position])

func _fly(to: Variant, double_jump: bool) -> void:
	var doubled := not double_jump
	var target: Vector3
	for i in 240:
		target = to.call() if to is Callable else to
		_steer(target, 0.1)
		if not doubled and i > 6 and p.velocity.y <= 1.0:
			hold("jump")
			doubled = true
		elif i > 3:
			release("jump")
		if not await _tick():
			return
		if i > 8 and p.is_on_floor():
			break
	release("jump")
	var d := p.global_position - target
	if Vector2(d.x, d.z).length() > 2.6 or absf(d.y) > 0.6:
		_fail("missed the landing at %s, ended at %s" % [target, p.global_position])

func _do(s: Dictionary) -> void:
	match s.op:
		"walk":
			await _walk_to(s.at, 0.45)
		"wait":
			_keys("")
			for i in STEP_LIMIT:
				if s.cond.call():
					return
				if not await _tick():
					return
			_fail("waited too long at %s" % p.global_position)
		"jump":
			await _walk_to(s.at, 0.6)
			if not _ok:
				return
			if not p.is_on_floor():
				_fail("not standing before a jump at %s" % p.global_position)
				return
			hold("jump")
			await _fly(s.to, true)
		"bounce":
			for i in STEP_LIMIT:
				_steer(s.at, 0.08)
				if not await _tick():
					return
				if p.velocity.y > 12.0:
					break
			await _fly(s.to, true)
		"relic":
			_keys("")
			for i in 20:
				await _tick()
			if not GameManager.relics.has(s.id):
				_fail("relic %d not collected, at %s" % [s.id, p.global_position])

func _play(id: String, build_route: Callable) -> void:
	SaveManager.data.abilities.double_jump = true
	l = await load_level(id) as CaveKit
	check(l != null, "%s did not load" % id)
	if l == null:
		return
	p = l.player
	var totals := [GameManager.tokens_total, GameManager.crates_total]
	var relics := l.get_children().filter(func(n): return n is Relic).map(func(n): return n.id)
	relics.sort()
	var checkpoints := l.get_children().filter(func(n): return n is Checkpoint).size()
	check(relics == [0, 1, 2], "%s relic ids %s" % [id, relics])
	check(totals[0] >= 60 and totals[0] <= 120, "%s tokens %d" % [id, totals[0]])
	check(totals[1] >= 15 and totals[1] <= 30, "%s crates %d" % [id, totals[1]])
	check(checkpoints >= 3 and checkpoints <= 4, "%s checkpoints %d" % [id, checkpoints])
	_check_crate_support(id)
	var route: Array = build_route.call()
	for i in route.size():
		_where = "%s step %d (%s)" % [id, i, route[i].op]
		await _do(route[i])
		if not _ok:
			break
	release_all()
	check(not GameManager.running and GameManager.lives == GameManager.START_LIVES, "%s not finished, at %s" % [id, p.global_position])
	check(_crushed == 0, "%s bot was caught by a crusher for %d frames" % [id, _crushed])
	check(_spiked == 0, "%s bot stood in spikes for %d frames" % [id, _spiked])
	print("      %s: tokens %d, crates %d, checkpoints %d, bot time %.0f s" % [id, totals[0], totals[1], checkpoints, _frame / 60.0])

## Every crate rests on ground or another crate.
func _check_crate_support(id: String) -> void:
	var space := l.get_world_3d().direct_space_state
	for c: Crate in tree.get_nodes_in_group("crate"):
		var q := PhysicsRayQueryParameters3D.create(c.global_position + Vector3.UP * 0.05, c.global_position + Vector3.DOWN * 0.2,
			PlayerController.LAYER_WORLD | PlayerController.LAYER_CRATE)
		q.exclude = [c.get_rid()]
		check(not space.intersect_ray(q).is_empty(), "%s floating crate at %s" % [id, c.position])

# ----------------------------------------------------------------- routes ---

func test_w2l1() -> void:
	await _play("w2l1", func(): return [
		_jump(0, -23.2, Vector3(0, 0, -31)),
		_jump(0, -47.2, Vector3(0, 3, -52.5)),
		_jump(0, -65.2, Vector3(0, 3, -74.5)),
		# Relic 0: crystal hop to the right and back.
		_walk(0, -85), _walk(3, -85), _solid("side0"),
		_jump(3.5, -85, Vector3(7.75, 3, -85)), _jump(8.8, -85, Vector3(12.5, 3, -85)),
		_walk(15, -85), _relic(0), _walk(12.2, -85), _solid("side0"),
		_jump(12.0, -85, Vector3(7.75, 3, -85)), _jump(6.6, -85, Vector3(2.5, 3, -85)),
		_walk(0, -85), _walk(0, -90.5), _solid("c1"),
		_jump(0, -91.3, Vector3(0, 3, -97)), _jump(0, -98.4, Vector3(0, 3, -104)),
		_walk(0, -118.5), _solid("c2"),
		_jump(0, -119.3, Vector3(0, 3, -125)),
		_wait(func(): return l.refs.c3.solid_left() > 1.6),
		_jump(0, -126.4, Vector3(0, 3, -132)), _jump(0, -133.4, Vector3(0, 3, -139)),
		# Relic 1: bounce up, drop back down.
		_walk(0, -147), _walk(0, -150), _bounce(-2.6, -150, Vector3(-7.5, 7.5, -150)),
		_walk(-8.6, -150), _relic(1),
		_jump(-6.6, -150, Vector3(-1, 3, -150)),
		_walk(0, -150),
		_jump(0, -155.2, Vector3(0, 0, -163)),
		_walk(0, -180.5), _solid("c4"),
		_jump(0, -181.3, Vector3(0, 0.5, -187)),
		_wait(func(): return l.refs.c5.solid_left() > 1.6),
		_jump(0, -188.4, Vector3(0, 1.5, -194)),
		_wait(func(): return l.refs.c6.solid_left() > 1.6),
		_jump(0, -195.4, Vector3(0, 2.5, -201)), _jump(0, -202.4, Vector3(0, 3.5, -208)),
		# Relic 2: shuttle to the right and back.
		_walk(0, -219), _walk(3, -219), _at_dock("side2", "a"),
		_jump(3.4, -219, _on("side2")), _at_dock("side2", "b"),
		_jump(12.6, -219, Vector3(16, 3.5, -219)), _walk(18, -219), _relic(2),
		_walk(15.2, -219), _at_dock("side2", "b"),
		_jump(15, -219, _on("side2")), _at_dock("side2", "a"),
		_jump(5.3, -219, Vector3(2, 3.5, -219)),
		_walk(0, -219),
		_jump(0, -223.2, Vector3(0, 6, -231)),
		_walk(0, -251),
	])

func skipped_w2l2() -> void:
	await _play("w2l2", func(): return [
		_jump(0, -19.2, Vector3(0, 0, -26.5)),
		_walk(0, -29.4), _press("p1"), _walk(0, -36.5),
		_walk(0, -39.4), _press("p2"), _walk(0, -46.5),
		_walk(0, -60.8), _at_dock("m1", "a"),
		_jump(0, -61.3, _on("m1")),
		_wait(func(): return _docked("m1", "b") and _docked("m2", "b")),
		_jump(0, -79.2, _on("m2")),
		_wait(func(): return _docked("m2", "a")),
		_jump(0, -95.2, Vector3(0, 1.5, -100)),
		# Relic 0: amber steps on the right.
		_walk(0, -113), _walk(4.8, -113),
		_jump(5.5, -113, Vector3(9.5, 4, -113)), _jump(10.6, -113, Vector3(13.8, 6.5, -113)),
		_walk(15.3, -113), _relic(0),
		_jump(12.6, -113, Vector3(3, 1.5, -113)),
		_walk(0, -113), _walk(0, -116.5),
		_wait(func(): return absf(l.refs.m3.position.x) < 1.2),
		_jump(0, -117.2, _on("m3")),
		_wait(func(): return absf(l.refs.m3.position.x) < 1.2 and absf(l.refs.m4.position.x) < 1.2),
		_jump(l.refs.m3.position.x, -123, _on("m4")),
		_wait(func(): return absf(l.refs.m4.position.x) < 1.2),
		_jump(0, -131, Vector3(0, 1.5, -137)),
		# Relic 1: crumbling bridge to the left; wait for it to rebuild on the way back.
		_walk(0, -144), _walk(-2.8, -144),
		_jump(-3.4, -144, Vector3(-7.5, 1.5, -144)), _jump(-8, -144, Vector3(-12, 1.5, -144)),
		_jump(-12.5, -144, Vector3(-16, 1.5, -144)), _walk(-18, -144), _relic(1),
		_walk(-15.3, -144), _wait(_timer(240)),
		_jump(-15, -144, Vector3(-12, 1.5, -144)), _jump(-11.5, -144, Vector3(-7.5, 1.5, -144)),
		_jump(-7, -144, Vector3(-2.5, 1.5, -144)),
		_walk(0, -144),
		_walk(0, -151.4), _press("p3"), _walk(0, -157.5),
		_walk(0, -160.4), _press("p4"), _walk(0, -167),
		_walk(0, -176.8), _at_dock("lift", "a"),
		_jump(0, -177.3, _on("lift")), _at_dock("lift", "b"),
		_jump(0, -195.2, Vector3(0, 8, -200)),
		# Relic 2: crystal balcony on the right.
		_walk(0, -208.5), _walk(3.5, -208.5), _solid("side2"),
		_jump(4, -208.5, Vector3(8.25, 8, -208.5)), _jump(9.3, -208.5, Vector3(13.5, 9, -208.5)),
		_walk(15.3, -208.5), _relic(2), _walk(12.8, -208.5), _solid("side2"),
		_jump(12.5, -208.5, Vector3(8.25, 8, -208.5)), _jump(7.2, -208.5, Vector3(2.5, 8, -208.5)),
		_walk(0, -208.5), _walk(0, -217.5),
		_jump(0, -218.3, Vector3(0, 8, -223)), _jump(0, -224, Vector3(0, 8, -229.5)),
		_jump(0, -230.5, Vector3(0, 8, -236)), _jump(0, -237, Vector3(0, 8, -243)),
		_walk(0, -259),
	])

func skipped_w2l3() -> void:
	await _play("w2l3", func(): return [
		_walk(0, -16.5), _solid("c1"),
		_jump(0, -17.3, Vector3(0, 0, -23)),
		_wait(func(): return l.refs.c2.solid_left() > 1.6),
		_jump(0, -24.4, Vector3(0, 1, -30)),
		_wait(func(): return l.refs.c3.solid_left() > 1.6),
		_jump(0, -31.4, Vector3(0, 2, -37)), _jump(0, -38.4, Vector3(0, 2, -44)),
		# Timed spikes: wait until they have just dropped, then jump them.
		_walk(0, -51.5),
		_wait(func(): return not l.refs.spikes.raised and not l.refs.spikes.warning),
		_jump(0, -52.6, Vector3(0, 2, -58.5)),
		_jump(0, -59.2, Vector3(0, 2, -65.5)),
		_walk(0, -67.4), _press("p1"), _walk(0, -74.5),
		_walk(0, -77.4), _press("p2"), _walk(0, -84.5),
		# Relic 0.
		_walk(0, -95), _walk(3.8, -95), _solid("side0a"),
		_jump(4.4, -95, Vector3(8.5, 3, -95)), _jump(9.6, -95, Vector3(13.5, 4, -95)),
		_walk(15.3, -95), _relic(0), _walk(12.8, -95), _solid("side0a"),
		_jump(12.5, -95, Vector3(8.5, 3, -95)), _jump(7.4, -95, Vector3(3, 2, -95)),
		_walk(0, -95), _walk(0, -98.8), _at_dock("m1", "a"),
		_jump(0, -99.3, _on("m1")),
		_wait(func(): return _docked("m1", "b") and _docked("m2", "b")),
		_jump(0, -117.2, _on("m2")),
		_wait(func(): return _docked("m2", "a")),
		_jump(0, -133.2, Vector3(0, 2, -138)),
		# Relic 1: bounce up to the right.
		_walk(0, -147), _bounce(2.8, -147, Vector3(8, 6.5, -147)),
		_walk(9.2, -147), _relic(1),
		_jump(7, -147, Vector3(1, 2, -147)),
		# Open the door.
		_walk(-2.6, -146),
		_wait(func(): return l.refs.gate.open), _wait(_timer(90)),
		_walk(0, -146), _walk(0, -156.5),
		_jump(0, -157.3, Vector3(0, 2, -162)), _jump(0, -163, Vector3(0, 3, -168.5)),
		_jump(0, -169.5, Vector3(0, 4, -175)), _jump(0, -176, Vector3(0, 4, -182.5)),
		_walk(0, -198.5), _solid("c4"),
		_jump(0, -199.3, Vector3(0, 4, -205)),
		_wait(func(): return l.refs.c5.solid_left() > 1.6),
		_jump(0, -206.4, Vector3(0, 4, -212)), _jump(0, -213.4, Vector3(0, 4, -219)),
		# Relic 2: shuttle to the left and back.
		_walk(0, -227), _walk(-3, -227), _at_dock("side2", "a"),
		_jump(-3.4, -227, _on("side2")), _at_dock("side2", "b"),
		_jump(-12.6, -227, Vector3(-16, 4, -227)), _walk(-18, -227), _relic(2),
		_walk(-15.2, -227), _at_dock("side2", "b"),
		_jump(-15, -227, _on("side2")), _at_dock("side2", "a"),
		_jump(-5.3, -227, Vector3(-2, 4, -227)),
		_walk(0, -227),
		_jump(0, -230.2, Vector3(0, 6, -238)),
		_walk(0, -268),
	])

func _timer(n: int) -> Callable:
	var left := [n]
	return func():
		left[0] -= 1
		return left[0] <= 0
