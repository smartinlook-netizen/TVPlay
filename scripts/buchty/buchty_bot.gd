class_name BuchtyBot
extends RefCounted
## Computer player. Only fills in the same inputs a person has.

var rng := RandomNumberGenerator.new()
var skill := 0.6               # 0 sleepy .. 1 nasty
var _wait := 0.6
var _hold := 0.0
var _back_off := 0.0
var _dodge := true
var _strafe := 1.0

func _init(seed_value := 0, how_good := 0.6) -> void:
	rng.seed = seed_value
	skill = how_good

func drive(sim: BuchtySim, me: BuchtySim.Bun, dt: float) -> void:
	_wait -= dt
	_hold -= dt
	_back_off -= dt
	me.button = _hold > 0.0
	var at := me.pos[BuchtySim.P.HIP]
	var here := Vector2(at.x, at.z)
	if me.held_by:
		me.button = fmod(me.clock, 0.5 - skill * 0.25) < 0.08
		return
	if me.holding:
		# Carry it to the nearest edge and throw it over.
		var dx := BuchtySim.HALF.x - absf(here.x)
		var dz := BuchtySim.HALF.y - absf(here.y)
		var out := Vector2(signf(here.x), 0) if dx < dz else Vector2(0, signf(here.y))
		if out == Vector2.ZERO:
			out = Vector2.RIGHT
		me.move = out
		var ready := minf(dx, dz) < 1.5 and Vector2(me.facing.x, me.facing.z).dot(out) > 0.85
		me.button = not (ready or me.hold_time > 1.9)
		return
	var target: BuchtySim.Bun = null
	var best := 1e9
	for o in sim.buns:
		if o.alive and o.team != me.team and o.supported:
			var d := o.pos[0].distance_to(at) - (2.5 if o.ko > 0.0 else 0.0)
			if d < best:
				best = d
				target = o
	if target == null:
		me.move = -here * 0.4
		return
	var to := Vector2(target.pos[0].x, target.pos[0].z) - here
	var dist := to.length()
	var dir := to.normalized()
	var go := dir
	if target.ko > 0.4:
		if dist < 1.15 and _wait < 0.0:
			_hold = 0.6
			_wait = 0.7
	elif _back_off > 0.0:
		go = -dir + Vector2(-dir.y, dir.x) * _strafe
	elif dist < 1.3 and _wait < 0.0:
		_hold = 0.05
		_wait = lerpf(1.3, 0.35, skill) * rng.randf_range(0.8, 1.4)
		if rng.randf() < 0.3:
			_back_off = rng.randf_range(0.25, 0.6)
			_strafe = 1.0 if rng.randf() < 0.5 else -1.0
	elif dist < 0.95:
		go = Vector2(-dir.y, dir.x) * _strafe * 0.5
	# Walk around cups instead of into them.
	for c in BuchtySim.CUPS:
		var away: Vector2 = here - c[0]
		if away.length() < c[1] + 0.9 and go.dot(-away.normalized()) > 0.3:
			go += away.orthogonal().normalized() * signf(away.orthogonal().dot(go) + 0.01)
	if sim.pin_warn > 1.4:
		_dodge = rng.randf() < 0.35 + skill * 0.5
	if (sim.pin_warn > 0.0 or sim.pin_active) and _dodge and sim.pin_lane != 0 and here.y * sim.pin_lane > -0.7:
		go = Vector2(go.x * 0.3, -sim.pin_lane)
	# Never walk off by itself.
	if absf(here.x) > BuchtySim.HALF.x - 1.0 and go.x * here.x > 0.0:
		go.x = -signf(here.x) * 0.6
	if absf(here.y) > BuchtySim.HALF.y - 0.9 and go.y * here.y > 0.0:
		go.y = -signf(here.y) * 0.6
	me.move = go.limit_length(1.0) * lerpf(0.75, 1.0, skill)
