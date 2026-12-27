class_name BuchtySim
extends RefCounted
## Rules and ragdoll physics of Buchty, without any graphics.
## Every bun is 7 soft points joined by limits. Muscles pull the points towards
## a pose; hits weaken the muscles, and a knocked-out bun is a pure ragdoll.
## Call step() at a fixed 60 Hz. What happened is reported in `events`.

const HALF := Vector2(5.8, 3.5)          # table half size
const GRAVITY := 22.0
const SPEED := 5.6
const CUPS := [[Vector2(-2.7, -1.3), 0.72, 1.0], [Vector2(2.9, 1.2), 0.62, 0.9]]   # centre, radius, height
const KO_AT := 100.0
const HOLD_TO_GRAB := 0.24
const PIN_FIRST := 20.0
const PIN_SPEED := 6.5

enum P { HIP, CHEST, HEAD, HAND_L, HAND_R, FOOT_L, FOOT_R }
const RADIUS := [0.34, 0.38, 0.38, 0.17, 0.17, 0.17, 0.17]
const WEIGHT := [0.6, 0.5, 0.8, 2.0, 2.0, 1.6, 1.6]      # inverse mass
## a, b, shortest, longest
const LINKS := [[0, 1, 0.38, 0.42], [1, 2, 0.46, 0.54], [0, 2, 0.70, 0.96],
	[1, 3, 0.30, 0.78], [1, 4, 0.30, 0.78], [0, 5, 0.30, 0.62], [0, 6, 0.30, 0.62]]

class Bun extends RefCounted:
	var id := 0
	var team := 0
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var facing := Vector3.BACK
	var move := Vector2.ZERO      # input
	var button := false           # input
	var was_down := false
	var held_for := 0.0
	var alive := true
	var wobble := 0.0             # 0..100, then knocked out
	var ko := 0.0
	var limp := 0.0
	var punch := -1.0             # time since the punch began
	var punch_hit := false
	var arm := 0
	var holding: Bun = null
	var held_by: Bun = null
	var hold_time := 0.0
	var struggle := 0.0
	var thrown := 0.0
	var thrower: Bun = null
	var phase := 0.0
	var clock := 0.0
	var supported := true

	func strength() -> float:
		if ko > 0.0 or not supported:
			return 0.0
		if held_by != null:
			return 0.12
		return 0.1 if limp > 0.0 else 1.0

var buns: Array[Bun] = []
var events: Array[Dictionary] = []
var time := 0.0
var over := false
var winner := -1                 # team, -1 = draw
var rng := RandomNumberGenerator.new()

# Rolling pin that sweeps one half of the table (lane -1 back, 1 front, 0 all).
var pin_wait := PIN_FIRST
var pin_warn := 0.0
var pin_active := false
var pin_x := 0.0
var pin_dir := 1.0
var pin_lane := 1
var _pin_count := 0
var _pin_struck: Array[Bun] = []

func setup(teams: Array, seed_value := 0) -> void:
	rng.seed = seed_value
	var spots := [Vector2(-4.2, 1.6), Vector2(4.2, -1.9), Vector2(-4.4, -1.9), Vector2(4.4, 1.9)]
	for i in teams.size():
		var b := Bun.new()
		b.id = i
		b.team = teams[i]
		var at: Vector2 = spots[i]
		b.facing = Vector3(-signf(at.x), 0, 0)
		var base := Vector3(at.x, 0, at.y)
		for off in [Vector3(0, 0.62, 0), Vector3(0, 1.02, 0), Vector3(0, 1.52, 0), Vector3(-0.4, 1, 0), Vector3(0.4, 1, 0), Vector3(-0.17, 0.17, 0), Vector3(0.17, 0.17, 0)]:
			b.pos.append(base + off)
			b.vel.append(Vector3.ZERO)
		buns.append(b)

static func on_table(p: Vector3) -> bool:
	return absf(p.x) <= HALF.x and absf(p.z) <= HALF.y

func step(dt: float) -> void:
	time += dt
	for b in buns:
		if b.alive:
			_think(b, dt)
	for b in buns:
		if b.alive:
			_muscles(b, dt)
	_solve(dt)
	_pin(dt)
	for b in buns:
		if b.alive and b.pos[P.HIP].y < -5.0:
			_release(b)
			if b.held_by:
				_release(b.held_by)
			b.alive = false
			events.append({"type": "out", "bun": b, "pos": b.pos[P.HIP]})
	_check_over()

func _check_over() -> void:
	if over:
		return
	var teams := {}
	for b in buns:
		if b.alive:
			teams[b.team] = true
	if teams.size() <= 1:
		over = true
		winner = teams.keys()[0] if teams.size() == 1 else -1

# --------------------------------------------------------------- control ---

func _think(b: Bun, dt: float) -> void:
	b.clock += dt
	b.limp = maxf(b.limp - dt, 0.0)
	b.thrown = maxf(b.thrown - dt, 0.0)
	b.supported = on_table(b.pos[P.HIP]) and b.pos[P.HIP].y > -0.1
	if b.ko > 0.0:
		b.ko -= dt
		if b.ko <= 0.0:
			b.wobble = 35.0
			b.limp = 0.0
			if b.held_by:
				_release(b.held_by)
	else:
		b.wobble = maxf(b.wobble - 3.0 * dt, 0.0)
	var pressed := b.button and not b.was_down
	var let_go := b.was_down and not b.button
	b.was_down = b.button
	b.held_for = b.held_for + dt if b.button else 0.0

	if b.held_by != null:
		if pressed and b.ko <= 0.0:
			b.struggle += 0.2
			events.append({"type": "struggle", "bun": b, "pos": b.pos[P.CHEST]})
		if b.struggle >= 1.0:
			var h := b.held_by
			_release(h)
			hit(h, (h.pos[P.CHEST] - b.pos[P.CHEST]), 4.0, 10.0, null)
		return
	if b.strength() < 1.0:
		b.punch = -1.0
		if b.holding:
			_release(b)
		return
	var wish := Vector3(b.move.x, 0, b.move.y).limit_length(1.0)
	if wish.length() > 0.2:
		b.facing = b.facing.slerp(wish.normalized(), 1.0 - exp(-14.0 * dt)) if b.facing.dot(wish.normalized()) > -0.98 else b.facing.rotated(Vector3.UP, 0.3)
		b.facing.y = 0.0
		b.facing = b.facing.normalized()
	if b.holding != null:
		b.hold_time += dt
		if let_go or not b.button:
			_throw(b)
		elif b.holding.ko <= 0.0 and b.hold_time > 2.2:
			_release(b)
		return
	var lying := _in_front(b, 1.35, 0.0) if pressed else null
	if lying != null and lying.ko > 0.0:
		_try_grab(b)        # never punch a sleeping bun out of reach
	elif pressed and b.punch < 0.0:
		b.punch = 0.0
		b.punch_hit = false
		b.arm = 1 - b.arm
		_aim(b)
		events.append({"type": "swing", "bun": b, "pos": b.pos[P.CHEST]})
	elif b.held_for > HOLD_TO_GRAB and (b.punch < 0.0 or b.punch > 0.2):
		b.punch = -1.0
		_try_grab(b)
	if b.punch >= 0.0:
		b.punch += dt
		if b.punch > 0.04 and b.punch < 0.2 and not b.punch_hit:
			_punch_contact(b)
		if b.punch > 0.3:
			b.punch = -1.0

func _in_front(b: Bun, reach: float, min_dot: float) -> Bun:
	var best: Bun = null
	var best_d := reach
	# A knocked-out bun lies low, so its middle is what counts.
	for o in buns:
		if o == b or not o.alive or o.team == b.team or o.held_by != null:
			continue
		var d := o.pos[P.CHEST] - b.pos[P.CHEST]
		d.y = 0.0
		var l := d.length()
		if l < best_d and (l < 0.5 or d.normalized().dot(b.facing) > min_dot):
			best = o
			best_d = l
	return best

## Small aim help: a D-pad only has 8 directions.
func _aim(b: Bun) -> void:
	var o := _in_front(b, 1.9, 0.5)
	if o:
		var d := o.pos[P.CHEST] - b.pos[P.CHEST]
		d.y = 0.0
		if d.length() > 0.05:
			b.facing = d.normalized()

func _punch_contact(b: Bun) -> void:
	var o := _in_front(b, 1.45, 0.45)
	if o == null or absf(o.pos[P.CHEST].y - b.pos[P.CHEST].y) > 1.2:
		return
	b.punch_hit = true
	hit(o, b.facing, 2.5 + o.wobble * 0.025, 13.0 + rng.randf() * 5.0, b)

func hit(o: Bun, dir: Vector3, power: float, damage: float, by: Bun) -> void:
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.RIGHT
	for i in 7:
		var k: float = [0.8, 1.0, 1.25, 0.7, 0.7, 0.45, 0.45][i]
		o.vel[i] += (dir * power + Vector3.UP * power * 0.32) * k
	o.limp = maxf(o.limp, 0.26)
	if o.holding:
		_release(o)
	var knocked := false
	if o.ko <= 0.0:
		o.wobble += damage
		if o.wobble >= KO_AT:
			o.wobble = KO_AT
			o.ko = 2.8
			knocked = true
	events.append({"type": "ko" if knocked else "hit", "bun": o, "by": by, "pos": o.pos[P.HEAD], "power": power})

func _try_grab(b: Bun) -> void:
	var o := _in_front(b, 1.25, 0.2)
	if o == null:
		return
	if o.holding:
		_release(o)
	b.holding = o
	b.hold_time = 0.0
	o.held_by = b
	o.struggle = 0.0
	events.append({"type": "grab", "bun": b, "pos": o.pos[P.CHEST]})

func _release(b: Bun) -> void:
	if b.holding:
		b.holding.held_by = null
		b.holding.limp = maxf(b.holding.limp, 0.15)
		b.holding = null

func _throw(b: Bun) -> void:
	var o := b.holding
	_release(b)
	var v := b.facing * (8.0 if o.ko > 0.0 else 6.4) + Vector3.UP * 4.0
	for i in 7:
		o.vel[i] = v
	o.limp = 0.75
	o.thrown = 0.8
	o.thrower = b
	events.append({"type": "throw", "bun": b, "pos": o.pos[P.CHEST]})

# --------------------------------------------------------------- physics ---

func _muscles(b: Bun, dt: float) -> void:
	var s := b.strength()
	var hip := b.pos[P.HIP]
	var f := b.facing
	var side := Vector3(-f.z, 0, f.x)
	var wish := Vector3(b.move.x, 0, b.move.y).limit_length(1.0) * SPEED
	if b.holding:
		wish *= 0.62
	if b.punch >= 0.0 and b.punch < 0.16:
		wish += f * 2.4
	var base := Vector3(b.vel[P.HIP].x, 0, b.vel[P.HIP].z)
	base = base.lerp(wish, 1.0 - exp(-11.0 * dt))
	var run := clampf(base.length() / SPEED, 0.0, 1.0)
	b.phase += dt * (4.0 + 11.0 * run)
	# The more hits it took, the more it sways.
	var sway := Vector3(sin(b.clock * 6.3), 0, cos(b.clock * 4.7)) * (0.03 + b.wobble * 0.0032)
	var bob := absf(sin(b.phase)) * 0.07 * run
	for i in 7:
		var goal := hip
		var rate := 20.0
		match i:
			P.HIP:
				goal.y = 0.62 + bob
			P.CHEST:
				goal = Vector3(hip.x, 1.02 + bob, hip.z) + f * 0.12 * run + sway * 0.6
			P.HEAD:
				goal = Vector3(hip.x, 1.53 + bob, hip.z) + f * 0.16 * run + sway * 1.5
				rate = 12.0
			P.HAND_L, P.HAND_R:
				var sg := -1.0 if i == P.HAND_L else 1.0
				goal = b.pos[P.CHEST] + side * sg * 0.46 + f * (0.3 + sin(b.phase + sg * PI / 2.0) * 0.22 * run) + Vector3.UP * (-0.05 + 0.1 * sin(b.clock * 3.0 + i))
				rate = 14.0
				if b.holding:
					goal = b.holding.pos[P.CHEST] + side * sg * 0.3
					rate = 40.0
				elif b.punch >= 0.0 and b.arm == (0 if i == P.HAND_L else 1):
					goal = b.pos[P.CHEST] + (f * 0.95 + Vector3.UP * 0.12 if b.punch > 0.04 and b.punch < 0.2 else side * sg * 0.35)
					rate = 60.0
				elif b.held_for > HOLD_TO_GRAB:
					goal = b.pos[P.CHEST] + f * 0.7 + side * sg * 0.28
			P.FOOT_L, P.FOOT_R:
				var sg := -1.0 if i == P.FOOT_L else 1.0
				var swing := sin(b.phase + (0.0 if sg < 0.0 else PI))
				goal = Vector3(hip.x, 0.17 + maxf(cos(b.phase + (0.0 if sg < 0.0 else PI)), 0.0) * 0.24 * run, hip.z) + side * sg * 0.19 + base.normalized() * swing * 0.34 * run
				rate = 24.0
		if s > 0.0:
			var want := base + (goal - b.pos[i]) * 13.0
			b.vel[i] = b.vel[i].lerp(want, (1.0 - exp(-rate * dt)) * s)
		b.vel[i].y -= GRAVITY * (1.0 - s) * dt
	if b.held_by:
		var h := b.held_by
		var up := 1.55 if b.ko > 0.0 else 1.15
		for i in [P.CHEST, P.HIP]:
			var goal := h.pos[P.HIP] + h.facing * (0.8 if i == P.CHEST else 1.0)
			goal.y = up if i == P.CHEST else up - 0.25
			b.vel[i] = b.vel[i].lerp((goal - b.pos[i]) * 16.0, 1.0 - exp(-30.0 * dt))

func _solve(dt: float) -> void:
	var before := []
	for b in buns:
		before.append(b.pos.duplicate())
		if b.alive:
			for i in 7:
				b.pos[i] += b.vel[i] * dt
	for it in 3:
		for b in buns:
			if b.alive:
				for l in LINKS:
					_limit(b, l[0], l[1], l[2], l[3])
		if it == 1:
			_push_apart()
		for b in buns:
			if b.alive:
				_ground(b)
	for n in buns.size():
		var b := buns[n]
		if not b.alive:
			continue
		var s := b.strength()
		for i in 7:
			var v: Vector3 = (b.pos[i] - before[n][i]) / dt
			# Loose bodies slide to a stop on the wood.
			if s < 1.0 and b.pos[i].y < RADIUS[i] + 0.03 and on_table(b.pos[i]):
				var k := exp(-3.6 * dt)
				v.x *= k
				v.z *= k
			b.vel[i] = v.limit_length(16.0)

func _limit(b: Bun, i: int, j: int, lo: float, hi: float) -> void:
	var d := b.pos[j] - b.pos[i]
	var l := d.length()
	if l < 0.0001:
		b.pos[j].y += 0.01
		return
	var fix := l - clampf(l, lo, hi)
	if fix == 0.0:
		return
	var wi: float = WEIGHT[i]
	var wj: float = WEIGHT[j]
	d *= fix / (l * (wi + wj))
	b.pos[i] += d * wi
	b.pos[j] -= d * wj

func _ground(b: Bun) -> void:
	for i in 7:
		var p := b.pos[i]
		var r: float = RADIUS[i]
		if on_table(p) and p.y < r and p.y > r - 0.7:
			p.y = r
		for c in CUPS:
			if p.y < c[2] + r * 0.5 and p.y > -0.2:
				var d := Vector2(p.x, p.z) - (c[0] as Vector2)
				var gap: float = c[1] + r
				if d.length_squared() < gap * gap and d.length() > 0.001:
					d = d.normalized() * gap + (c[0] as Vector2)
					p.x = d.x
					p.z = d.y
		b.pos[i] = p

## Soft contact between bodies (hip, chest, head).
func _push_apart() -> void:
	for x in buns.size():
		for y in range(x + 1, buns.size()):
			var a := buns[x]
			var b := buns[y]
			if not a.alive or not b.alive or a.holding == b or b.holding == a:
				continue
			if a.pos[P.CHEST].distance_squared_to(b.pos[P.CHEST]) > 6.0:
				continue
			var touched := false
			for i in 3:
				for j in 3:
					var d := b.pos[j] - a.pos[i]
					var gap: float = RADIUS[i] + RADIUS[j]
					var l := d.length()
					if l < gap and l > 0.001:
						d *= (gap - l) * 0.5 / l
						a.pos[i] -= d
						b.pos[j] += d
						touched = true
			if touched:
				_bowl(a, b)
				_bowl(b, a)

## A thrown bun knocks over whoever it lands on.
func _bowl(t: Bun, o: Bun) -> void:
	if t.thrown > 0.0 and o != t.thrower and o.ko <= 0.0:
		t.thrown = 0.0
		hit(o, t.vel[P.CHEST], 6.0, 30.0, t.thrower)

func _pin(dt: float) -> void:
	if pin_active:
		pin_x += pin_dir * PIN_SPEED * dt
		for b in buns:
			if not b.alive or b in _pin_struck:
				continue
			var p := b.pos[P.HIP]
			if absf(p.x - pin_x) < 0.8 and p.y < 1.2 and p.y > -0.2 and (pin_lane == 0 or p.z * pin_lane > -0.2):
				_pin_struck.append(b)
				if b.held_by:
					_release(b.held_by)
				hit(b, Vector3(pin_dir, 0, signf(p.z) * 0.3), 8.5, 45.0, null)
				b.limp = 0.6
		if absf(pin_x) > HALF.x + 3.0:
			pin_active = false
			pin_wait = maxf(7.0 - _pin_count, 1.5)
	elif pin_warn > 0.0:
		pin_warn -= dt
		if pin_warn <= 0.0:
			pin_active = true
			_pin_struck.clear()
			pin_x = -pin_dir * (HALF.x + 2.5)
			events.append({"type": "pin", "pos": Vector3(pin_x, 0, 0)})
	else:
		pin_wait -= dt
		if pin_wait <= 0.0:
			_pin_count += 1
			pin_warn = 1.5
			pin_dir = 1.0 if rng.randf() < 0.5 else -1.0
			pin_lane = 0 if _pin_count > 6 else (1 if rng.randf() < 0.5 else -1)
			events.append({"type": "warn", "pos": Vector3.ZERO})
