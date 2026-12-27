class_name HorseSim
extends RefCounted
## Rules of Pol kona, no graphics. Two people in one horse costume: each half
## is a body of its own with its own stick, joined by a stretchy costume.

const TICK := 1.0 / 60.0
const SPEED := 3.4
const REST := 1.9                         # distance between the halves
const SPRING := 14.0
const SNAP := 3.6                         # the costume pulls back and both fall
const RADIUS := 0.5
const BITE := 1.7
const KICK := 1.8
const SIGHT := 7.5
const FRONT := 0
const REAR := 1

## id: name, value, speed while it is carried
const KINDS := {
	"klobasy": ["Klobásy", 10, 1.0], "kolac": ["Koláč", 15, 1.0], "syr": ["Syr", 10, 0.95], "jablko": ["Jablko", 5, 1.0],
	"pernik": ["Perník", 10, 1.0], "trenky": ["Trenky", 10, 1.0], "zvonec": ["Zvonec", 15, 0.95], "svietnik": ["Svietnik", 15, 0.9],
	"obraz": ["Obraz", 20, 0.85], "tekvica": ["Tekvica", 15, 0.75], "sliepka": ["Sliepka", 20, 1.0], "truhlica": ["Truhlica", 35, 0.6],
}

class Half:
	var pos := Vector2.ZERO
	var old := Vector2.ZERO
	var vel := Vector2.ZERO
	var yaw := 0.0                        # direction it faces, 0 = +x
	var walked := 0.0
	# Controls:
	var move := Vector2.ZERO
	var use := false                      # one press
	var act := false                      # held: graze / wag

class Loot:
	var kind := ""
	var pos := Vector2.ZERO
	var height := 0.0
	var place := ""
	var gone := false
	var held := false
	var yaw := 0.0
	var fear := 0.0                       # hens run

class Guard:
	var name := ""
	var kind := 0
	var route: Array = []
	var next := 0
	var pos := Vector2.ZERO
	var yaw := 0.0                        # 0 = +z like WeddingGuest
	var wait := 0.0
	var look := 0.0
	var sees := false
	var down := 0.0
	var chase := 0.0
	var moving := false

var rng := RandomNumberGenerator.new()
var half: Array[Half] = [Half.new(), Half.new()]
var bot := [false, false]
var loot: Array[Loot] = []
var wanted: Array[Loot] = []
var guards: Array[Guard] = []
var crates: Array = []                    # [position, broken]
var trees: Array = []                     # apples left per tree
var mouth: Loot = null
var time := 0.0
var length := 210.0
var goal := 50
var money := 0
var suspicion := 0.0
var seen := false
var down := 0.0                           # lying on the ground
var kick := 0.0
var bite := 0.0
var falls := 0
var caught := 0
var over := false
var events: Array[Dictionary] = []
var _circles: Array
var _boxes: Array
var _walls: Array
var _stray := Vector2.ZERO
var _stuck := 0.0
var _side := 1.0

func setup(day: int, seed_n: int) -> void:
	rng.seed = seed_n
	_circles = VillageMap.circles()
	_boxes = VillageMap.boxes()
	_walls = VillageMap.stalls()
	goal = 60 + 30 * (day - 1)
	for c in VillageMap.CRATES:
		crates.append([c, false])
	for t in VillageMap.TREES:
		trees.append(3)
	for i in mini(2 + day, VillageMap.GUARDS.size()):
		var g := Guard.new()
		g.name = VillageMap.GUARDS[i][0]
		g.kind = VillageMap.GUARDS[i][1]
		g.route = VillageMap.GUARDS[i][2]
		g.pos = g.route[0]
		g.wait = rng.randf_range(1.0, 3.0)
		guards.append(g)
	var spots := VillageMap.SPOTS.duplicate()
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Array = spots[i]
		spots[i] = spots[j]
		spots[j] = t
	for i in 20:
		var s: Array = spots[i]
		_add(s[3][rng.randi() % s[3].size()], Vector2(s[0], s[1]), s[2])
	_order()
	_place(VillageMap.CART + Vector2(0, -2.6))

func _add(kind: String, at: Vector2, height := 0.0) -> Loot:
	var l := Loot.new()
	l.kind = kind
	l.pos = at
	l.height = height
	l.place = VillageMap.place_at(at)
	l.yaw = rng.randf() * TAU
	loot.append(l)
	return l

func _place(at: Vector2) -> void:
	for i in 2:
		half[i].pos = at + Vector2(REST / 2 if i == 0 else -REST / 2, 0)
		half[i].old = half[i].pos
		half[i].vel = Vector2.ZERO
		half[i].yaw = 0.0

## Keeps three things on the shopping list; they pay double.
func _order() -> void:
	wanted = wanted.filter(func(l: Loot) -> bool: return not l.gone)
	var free := loot.filter(func(l: Loot) -> bool: return not l.gone and not l in wanted and l.kind != "jablko")
	while wanted.size() < 3 and not free.is_empty():
		wanted.append(free.pop_at(rng.randi() % free.size()))

func price(l: Loot) -> int:
	return KINDS[l.kind][1] * (2 if l in wanted else 1)

func middle() -> Vector2:
	return (half[0].pos + half[1].pos) / 2

func stretch() -> float:
	return half[0].pos.distance_to(half[1].pos)

func nose() -> Vector2:
	return half[0].pos + Vector2.from_angle(half[0].yaw) * 1.1

## Both stand still, the front grazes and the rear wags its tail.
func acting() -> bool:
	return down <= 0.0 and half[0].act and half[1].act and half[0].vel.length() < 0.6 and half[1].vel.length() < 0.6

func near_loot() -> Loot:
	var best: Loot = null
	var near := BITE
	for l in loot:
		if l.gone or l.held:
			continue
		var d := l.pos.distance_to(nose())
		if d < near:
			near = d
			best = l
	return best

func near_kick() -> bool:
	for c in crates:
		if not c[1] and c[0].distance_to(half[1].pos) < KICK:
			return true
	for i in trees.size():
		if trees[i] > 0 and VillageMap.TREES[i].distance_to(half[1].pos) < KICK:
			return true
	return guards.any(func(g: Guard) -> bool: return g.down <= 0.0 and g.pos.distance_to(half[1].pos) < KICK)

# ------------------------------------------------------------------- step ---

func step() -> void:
	if over:
		return
	time += TICK
	kick = maxf(kick - TICK, 0.0)
	bite = maxf(bite - TICK, 0.0)
	for i in 2:
		half[i].old = half[i].pos
		if bot[i]:
			if i == FRONT:
				_lead()
			else:
				_follow()
	_actions()
	_walk()
	_hens()
	_watch()
	if mouth and mouth.held:
		mouth.pos = nose()
		if nose().distance_to(VillageMap.CART) < VillageMap.DROP:
			var pay := price(mouth)
			var good := mouth in wanted
			mouth.held = false
			mouth.gone = true
			money += pay
			events.append({"type": "sold", "loot": mouth, "pay": pay, "good": good})
			mouth = null
			_order()
	if time >= length:
		over = true
		events.append({"type": "end"})

func _actions() -> void:
	if down > 0.0:
		half[0].use = false
		half[1].use = false
		return
	if half[0].use:
		half[0].use = false
		bite = 0.3
		if mouth:
			_drop()
		else:
			var l := near_loot()
			if l:
				mouth = l
				l.held = true
				events.append({"type": "bite", "loot": l})
	if half[1].use and kick <= 0.0:
		half[1].use = false
		kick = 0.5
		_kick()
	half[1].use = false

func _drop() -> void:
	if mouth == null:
		return
	mouth.held = false
	mouth.pos = nose().clamp(VillageMap.AREA.position, VillageMap.AREA.end)
	mouth.height = 0.0
	mouth.place = VillageMap.place_at(mouth.pos)
	mouth.fear = 1.5
	mouth = null

func _kick() -> void:
	events.append({"type": "kick"})
	half[1].vel += (half[0].pos - half[1].pos).normalized() * 2.0
	if seen:
		suspicion += 0.12
	for c in crates:
		if not c[1] and c[0].distance_to(half[1].pos) < KICK:
			c[1] = true
			_add("truhlica" if rng.randf() < 0.5 else ["syr", "klobasy", "sliepka", "svietnik"][rng.randi() % 4], c[0])
			_order()
			events.append({"type": "crate", "pos": c[0]})
			return
	for i in trees.size():
		var t: Vector2 = VillageMap.TREES[i]
		if trees[i] > 0 and t.distance_to(half[1].pos) < KICK:
			trees[i] -= 1
			_add("jablko", t + Vector2.from_angle(rng.randf() * TAU) * 1.4)
			events.append({"type": "tree", "index": i, "pos": t})
			return
	for g in guards:
		if g.down <= 0.0 and g.pos.distance_to(half[1].pos) < KICK:
			g.down = 4.0
			g.chase = 0.0
			g.sees = false
			events.append({"type": "ouch", "guard": g})
			return

func _walk() -> void:
	var d := half[0].pos - half[1].pos
	var l := maxf(d.length(), 0.01)
	var axis := d / l
	var slow: float = KINDS[mouth.kind][2] if mouth else 1.0
	down = maxf(down - TICK, 0.0)
	var pull := (l - REST) * SPRING
	for i in 2:
		var h := half[i]
		var want := Vector2.ZERO
		if down <= 0.0 and not h.act:
			want = h.move.limit_length(1.0) * SPEED * slow
		h.vel += (want - h.vel) * minf((10.0 if down <= 0.0 else 3.0) * TICK, 1.0)
		h.vel += axis * pull * (-1.0 if i == 0 else 1.0) * TICK
	# Soft damping along the costume, otherwise it bounces for ever.
	var rel := (half[0].vel - half[1].vel).dot(axis)
	half[0].vel -= axis * rel * 0.05
	half[1].vel += axis * rel * 0.05
	for h in half:
		h.pos += h.vel * TICK
		_collide(h)
		h.walked += h.vel.length() * TICK
	d = half[0].pos - half[1].pos
	if d.length() > SNAP and down <= 0.0:
		_fall()
		for i in 2:
			half[i].vel = d.normalized() * (-7.0 if i == 0 else 7.0)
		events.append({"type": "snap"})
	# Each half turns towards where it goes, but not further than the costume lets it.
	var along := d.angle()
	for i in 2:
		var h := half[i]
		var turn := 0.0
		if h.vel.length() > 0.5 and down <= 0.0:
			var limit := 1.1 if i == 0 else 0.6
			turn = wrapf(h.vel.angle() - along, -PI, PI)
			# Backing up is not turning round.
			turn = clampf(turn, -limit, limit) if absf(turn) < 2.2 else 0.0
		h.yaw = lerp_angle(h.yaw, along + turn, 0.14)

func _fall() -> void:
	down = 1.5
	falls += 1
	_drop()

func _collide(h: Half) -> void:
	for c in _circles:
		var d: Vector2 = h.pos - c[0]
		var r: float = c[1] + RADIUS
		if d.length_squared() < r * r:
			var n := d.normalized()
			h.pos = c[0] + n * r
			h.vel -= n * minf(h.vel.dot(n), 0.0)
	for c in crates:
		if not c[1] and h.pos.distance_to(c[0]) < 1.0:
			var n: Vector2 = (h.pos - c[0]).normalized()
			h.pos = c[0] + n
			h.vel -= n * minf(h.vel.dot(n), 0.0)
	for b: Rect2 in _boxes:
		var near := h.pos.clamp(b.position, b.end)
		var d := h.pos - near
		if d == Vector2.ZERO:
			d = h.pos - b.get_center()
			h.pos += d.normalized() * 0.1
		elif d.length() < RADIUS:
			var n := d.normalized()
			h.pos = near + n * RADIUS
			h.vel -= n * minf(h.vel.dot(n), 0.0)
	var a := VillageMap.AREA.grow(-RADIUS)
	h.pos = h.pos.clamp(a.position, a.end)

func _hens() -> void:
	for l in loot:
		if l.kind != "sliepka" or l.gone or l.held:
			continue
		var away := l.pos - nose()
		if away.length() < 2.6 and half[0].vel.length() > 1.6:
			l.fear = 0.7
			l.yaw = away.angle()
		if l.fear > 0.0:
			l.fear -= TICK
			l.pos += Vector2.from_angle(l.yaw + sin(time * 9.0) * 0.5) * 2.5 * TICK
			for c in _circles:
				if l.pos.distance_to(c[0]) < c[1] + 0.2:
					l.pos = c[0] + (l.pos - c[0]).normalized() * (c[1] + 0.2)
			l.pos = l.pos.clamp(VillageMap.AREA.position + Vector2.ONE, VillageMap.AREA.end - Vector2.ONE)
			l.place = VillageMap.place_at(l.pos)

# ---------------------------------------------------------------- watching ---

func can_see(g: Guard, at: Vector2) -> bool:
	var d := at - g.pos
	if g.down > 0.0 or d.length() > SIGHT:
		return false
	if d.length() > 1.2 and absf(wrapf(atan2(d.x, d.y) - g.yaw - g.look, -PI, PI)) > 0.65:
		return false
	for w: Rect2 in _walls:
		for i in 12:
			if w.has_point(g.pos + d * i / 12.0):
				return false
	return true

func _watch() -> void:
	seen = false
	var chased := false
	for g in guards:
		g.moving = false
		if g.down > 0.0:
			g.down -= TICK
			continue
		g.sees = can_see(g, half[0].pos) or can_see(g, half[1].pos)
		seen = seen or g.sees
		if g.chase > 0.0:
			chased = true
			_chase(g)
		elif g.sees and suspicion > 0.12:
			# Stops and stares.
			var d := middle() - g.pos
			g.yaw = lerp_angle(g.yaw, atan2(d.x, d.y), 0.08)
			g.look = lerpf(g.look, 0.0, 0.1)
		else:
			_patrol(g)
	var odd := 0.0
	if mouth and not half[0].act:
		odd += 0.3
	if stretch() > 2.7:
		odd += 0.3
	if down > 0.0:
		odd += 0.5
	if middle().distance_to(VillageMap.CART) < 3.0:
		odd *= 0.3
	for h in VillageMap.HORSES:
		if middle().distance_to(Vector2(h.x, h.y)) < 3.0:
			odd *= 0.35                    # one horse among others
	if acting():
		suspicion -= 0.35 * TICK
	elif seen and odd > 0.0:
		suspicion += odd * TICK
	else:
		suspicion -= (0.1 if seen else 0.06) * TICK
	suspicion = clampf(suspicion, 0.0, 1.0)
	if suspicion >= 1.0 and not chased:
		for g in guards:
			if g.sees:
				g.chase = 8.0
				events.append({"type": "alarm", "guard": g})
				break

func _chase(g: Guard) -> void:
	g.chase -= TICK
	var d := middle() - g.pos
	g.yaw = lerp_angle(g.yaw, atan2(d.x, d.y), 0.2)
	g.look = 0.0
	g.moving = true
	_step_guard(g, d.normalized(), 2.9)
	if g.chase <= 0.0 or d.length() > 11.0:
		g.chase = 0.0
		suspicion = 0.4
		events.append({"type": "escaped"})
	elif minf(d.length(), minf(g.pos.distance_to(half[0].pos), g.pos.distance_to(half[1].pos))) < 0.95:
		g.chase = 0.0
		caught += 1
		suspicion = 0.0
		time = minf(time + 15.0, length - 0.1)
		if mouth:
			mouth.held = false
			mouth.gone = true
			mouth = null
			_order()
		events.append({"type": "caught", "guard": g})
		_place(VillageMap.CART + Vector2(0, -2.6))
		_stray = Vector2.ZERO
		down = 1.0

func _patrol(g: Guard) -> void:
	if g.wait > 0.0:
		g.wait -= TICK
		g.look = lerpf(g.look, sin(time * 1.1 + g.kind) * 1.0, 0.05)
		return
	g.look = lerpf(g.look, 0.0, 0.05)
	var d: Vector2 = g.route[g.next] - g.pos
	if d.length() < 0.3:
		g.next = (g.next + 1) % g.route.size()
		g.wait = rng.randf_range(1.5, 4.0)
		return
	g.yaw = lerp_angle(g.yaw, atan2(d.x, d.y), 0.08)
	g.moving = true
	_step_guard(g, d.normalized(), 1.3)

func _step_guard(g: Guard, dir: Vector2, speed: float) -> void:
	g.pos += _round(g.pos, dir, 0.4) * speed * TICK
	for c in _circles:
		if g.pos.distance_to(c[0]) < c[1] + 0.35:
			g.pos = c[0] + (g.pos - c[0]).normalized() * (c[1] + 0.35)
	for b: Rect2 in _boxes:
		var near := g.pos.clamp(b.position, b.end)
		if g.pos.distance_to(near) < 0.35:
			g.pos = near + (g.pos - near).normalized() * 0.35 if near != g.pos else b.get_center() + Vector2(0, b.size.y / 2 + 0.4)

## Steers round whatever stands in the way.
func _round(at: Vector2, dir: Vector2, margin: float) -> Vector2:
	for c in _circles + crates.filter(func(x: Array) -> bool: return not x[1]).map(func(x: Array) -> Array: return [x[0], 0.5]):
		var away: Vector2 = at - c[0]
		if away.length() < c[1] + margin + 0.5 and away.dot(dir) < 0.0:
			var side := away.normalized().orthogonal()
			dir = side if side.dot(dir) >= 0.0 else -side
	for b: Rect2 in _boxes:
		var near := at.clamp(b.position, b.end)
		var away := at - near
		if away != Vector2.ZERO and away.length() < margin + 0.45 and away.normalized().dot(dir) < -0.1:
			var side := away.normalized().orthogonal()
			var way := side * signf(side.dot(dir)) if absf(side.dot(dir)) > 0.35 else side * _side
			dir = way
	return dir

# ---------------------------------------------------------------- computer ---

## Plays the rear half for a person on their own: follows, a little late, and
## now and then walks off after its nose.
func _follow() -> void:
	var f := half[0]
	var h := half[1]
	if rng.randf() < 0.0012 and _stray == Vector2.ZERO:
		_stray = Vector2.from_angle(rng.randf() * TAU) * 0.7
	elif _stray != Vector2.ZERO and rng.randf() < 0.02:
		_stray = Vector2.ZERO
	var d := f.pos - h.pos
	h.move = Vector2.ZERO
	if d.length() > REST - 0.1 and f.vel.length() > 0.4:
		h.move = _round(h.pos, d.normalized(), RADIUS)
	if f.move.length() > 0.3:
		h.move = (h.move + _stray).limit_length(1.0)
	h.act = f.act
	if f.move.length() < 0.1 and mouth == null and not f.act and not seen and near_kick() and kick <= 0.0 and rng.randf() < 0.03:
		h.use = true

## Plays the front half in tests and in the performance check.
func _lead() -> void:
	var h := half[0]
	h.act = seen and mouth != null and suspicion > 0.45 and not guards.any(func(g: Guard) -> bool: return g.chase > 0.0)
	var goal_at := VillageMap.CART
	if mouth == null:
		var near := INF
		for l in loot:
			if not l.gone and l.pos.distance_to(h.pos) / price(l) < near:
				near = l.pos.distance_to(h.pos) / price(l)
				goal_at = l.pos
		if near_loot() and down <= 0.0:
			h.use = true
			return
	h.move = _round(h.pos, (goal_at - h.pos).normalized(), RADIUS)
	_stuck = _stuck + TICK if h.vel.length() < 0.7 and not h.act else 0.0
	if _stuck > 1.5:
		_stuck = -1.5
		_side = -_side
