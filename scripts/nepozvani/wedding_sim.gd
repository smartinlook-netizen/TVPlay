class_name WeddingSim
extends RefCounted
## Rules of Nepozvani, no graphics. A crowd of identical-looking guests; a few
## of them belong to players. Everybody, guest or player, moves and acts through
## the same functions, so the only giveaway is how somebody behaves.

enum Act { NONE, EAT, DRINK, CAKE, GIFT, DANCE, CLAP, SLAP, DOWN, WOW, POSE }
enum Call { NONE, POLKA, PHOTO }

const TICK := 1.0 / 30.0
const HALF := Vector2(6.0, 3.7)          # walkable: x -6..6, z BACK..3.7
const BACK := -4.6
const FLOOR := Rect2(-4.4, -2.9, 8.8, 6.6)     # dance floor, x and z
const CAKE_AT := Vector2(-4.4, -3.5)
const GIFT_AT := Vector2(4.4, -3.6)
const SOLIDS := [[CAKE_AT, 1.3], [GIFT_AT, 1.15]]
const SPEED := 1.9
const RADIUS := 0.46
const GUESTS := 24
const LENGTH := 150.0
const SLAP_WAIT := 15.0
const SLAP_REACH := 1.6
const POLKA_TIME := 7.0
const PHOTO_TIME := 3.4
const FLASH_AT := 2.6

const TIME := {Act.EAT: 1.5, Act.DRINK: 1.5, Act.CAKE: 1.5, Act.GIFT: 1.2, Act.DANCE: 1.2, Act.CLAP: 1.1,
	Act.SLAP: 0.8, Act.DOWN: 2.6, Act.WOW: 1.3, Act.POSE: 0.5}

## id: [text on the phone, how many, points]. Seconds for dancing tasks.
const TASKS := {
	"eat": ["Zjedz 3 rezne", 3, 1],
	"drink": ["Vypi 3 poháriky", 3, 1],
	"cake": ["Ochutnaj 2-krát tortu", 2, 1],
	"gift": ["Ukradni obálku s peniazmi", 1, 2],
	"dance": ["Tancuj 8 sekúnd na parkete", 8, 1],
	"bride": ["Tancuj 4 sekundy pri neveste", 4, 2],
	"photo": ["Buď na parkete pri fotení", 1, 1],
	"polka": ["Vydrž 5 sekúnd tancovať polku", 5, 1],
}

class Guest:
	var id := 0
	var kind := 0                        # looks: 12 kinds, two guests of each
	var pos := Vector2.ZERO              # x, z
	var old := Vector2.ZERO              # position one tick ago, for smooth drawing
	var yaw := 0.0                       # 0 looks at the camera (+z)
	var push := Vector2.ZERO
	var moving := false
	var act := Act.NONE
	var act_t := 0.0
	var owner := -1                      # player index
	var struck := false                  # the slap of this swing has landed
	var odd := 0.0                       # how suspicious it has looked to everybody
	# Computer guest:
	var plan := ""
	var goal := Vector2.ZERO
	var reps := 0
	var wait := 0.0
	var stuck := 0.0
	var react := 0.0                     # seconds until it notices the current call
	var deaf := false                    # ignores this call
	var wander := 0.0
	var prey: Guest = null

class Player:
	var index := 0
	var bot := false
	var body: Guest = null
	var score := 0
	var tasks: Array = []                # [id, done so far]
	var slap_wait := 10.0
	var swap := 0.0                      # seconds until the next disguise
	var fresh := true                    # has not touched the controls in this disguise
	var move := Vector2.ZERO
	var use := false                     # held
	var slap := false                    # one press
	var hunt := 25.0
	var stats := {"eat": 0, "drink": 0, "cake": 0, "gift": 0, "caught": 0, "hits": 0, "wrong": 0, "done": 0}

var rng := RandomNumberGenerator.new()
var guests: Array[Guest] = []
var players: Array[Player] = []
var time := 0.0
var length := LENGTH
var over := false
var call := Call.NONE
var call_t := 0.0
var next_call := 22.0
var flashed := false
var bride := Vector2(0, -0.6)
var events: Array[Dictionary] = []
var _last_call := Call.PHOTO

func setup(people: int, bots: int, seed_n: int) -> void:
	rng.seed = seed_n
	for i in GUESTS:
		var g := Guest.new()
		g.id = i
		g.kind = i % 12
		for tries in 40:
			g.pos = Vector2(rng.randf_range(-5.6, 5.6), rng.randf_range(-3.4, 3.5))
			if _free(g):
				break
		g.old = g.pos
		g.yaw = rng.randf_range(-PI, PI)
		guests.append(g)
		_think(g)
		g.wait = rng.randf_range(0.0, 2.5)
	for i in people + bots:
		var p := Player.new()
		p.index = i
		p.bot = i >= people
		p.hunt = rng.randf_range(22.0, 40.0)
		players.append(p)
		for n in 3:
			_new_task(p)
		_disguise(p)

func _free(g: Guest) -> bool:
	for s in SOLIDS:
		if g.pos.distance_to(s[0]) < s[1] + 0.3:
			return false
	if g.pos.distance_to(bride) < 1.2:
		return false
	for o in guests:
		if o != g and o.pos.distance_to(g.pos) < 0.95:
			return false
	return true

func _new_task(p: Player) -> void:
	var have := p.tasks.map(func(t: Array) -> String: return t[0])
	var free := TASKS.keys().filter(func(id: String) -> bool: return not id in have and id != p.get_meta("last", ""))
	p.tasks.append([free[rng.randi() % free.size()], 0.0])

## Hands the player some other guest, away from where it was seen last.
func _disguise(p: Player) -> void:
	var from := p.body.pos if p.body else Vector2(99, 99)
	var options := guests.filter(func(g: Guest) -> bool: return g.owner < 0 and g != p.body and not g.act in [Act.DOWN, Act.SLAP] and g.pos.distance_to(from) > 2.5)
	if options.is_empty():
		options = guests.filter(func(g: Guest) -> bool: return g.owner < 0 and g != p.body)
	if p.body:
		_release(p.body)
	p.body = options[rng.randi() % options.size()]
	p.body.owner = p.index
	p.body.odd = 0.0
	p.fresh = true
	events.append({"type": "mask", "player": p})

func _release(g: Guest) -> void:
	g.owner = -1
	g.odd = 0.0
	g.prey = null
	_think(g)

# ------------------------------------------------------------ what is where ---

func near_bride(g: Guest) -> bool:
	return g.pos.distance_to(bride) < 1.9

## What the action button would do for this guest now.
func offer(g: Guest) -> Act:
	if call == Call.POLKA:
		return Act.DANCE
	if g.pos.x < -HALF.x + 0.75 and g.pos.y > -2.9:
		return Act.EAT
	if g.pos.x > HALF.x - 0.75 and g.pos.y > -2.9:
		return Act.DRINK
	if g.pos.distance_to(CAKE_AT) < 2.15:
		return Act.CAKE
	if g.pos.distance_to(GIFT_AT) < 2.0:
		return Act.GIFT
	return Act.DANCE if FLOOR.has_point(g.pos) else Act.CLAP

func _start(g: Guest, a: Act) -> void:
	g.act = a
	g.act_t = 0.0
	g.struck = false
	g.moving = false
	match a:
		Act.EAT: g.yaw = -PI / 2
		Act.DRINK: g.yaw = PI / 2
		Act.CAKE: g.yaw = _yaw(CAKE_AT - g.pos)
		Act.GIFT: g.yaw = _yaw(GIFT_AT - g.pos)
		Act.POSE: g.yaw = _yaw(Vector2(0, 13) - g.pos)
	if a in [Act.EAT, Act.DRINK, Act.SLAP]:
		events.append({"type": "act", "guest": g, "act": a})

static func _yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)

func busy(g: Guest) -> bool:
	return g.act != Act.NONE and not (g.act in [Act.DANCE, Act.POSE] and g.act_t > 0.3)

## Guest a slap would land on: the closest one in front.
func target_of(g: Guest) -> Guest:
	var best: Guest = null
	var near := SLAP_REACH
	var face := Vector2(sin(g.yaw), cos(g.yaw))
	for o in guests:
		if o == g or o.act == Act.DOWN:
			continue
		var d := o.pos - g.pos
		var l := d.length() * (1.0 if d.normalized().dot(face) > 0.35 else 1.6)
		if l < near:
			near = l
			best = o
	return best

func can_slap(p: Player) -> bool:
	return p.swap <= 0.0 and p.slap_wait <= 0.0 and not busy(p.body) and target_of(p.body) != null

func _slap(p: Player) -> void:
	var t := target_of(p.body)
	p.body.yaw = _yaw(t.pos - p.body.pos)
	p.body.prey = t
	p.slap_wait = SLAP_WAIT
	_start(p.body, Act.SLAP)

func _land(g: Guest) -> void:
	var p := players[g.owner]
	var t := g.prey
	g.prey = null
	if t == null or t.pos.distance_to(g.pos) > SLAP_REACH + 0.6:
		return
	_start(t, Act.DOWN)
	t.yaw = _yaw(g.pos - t.pos)
	t.push = (t.pos - g.pos).normalized() * 5.0
	var victim: Player = players[t.owner] if t.owner >= 0 else null
	if victim:
		p.score += 3
		p.stats.hits += 1
		victim.score = maxi(victim.score - 1, 0)
		victim.stats.caught += 1
		victim.swap = 2.6
	else:
		p.score = maxi(p.score - 1, 0)
		p.stats.wrong += 1
	# A slap gives the slapper away too.
	p.swap = 2.6
	for o in guests:
		if o != g and o != t and not o.act in [Act.DOWN, Act.SLAP] and o.pos.distance_to(t.pos) < 3.2 and (o.owner < 0 or players[o.owner].fresh):
			_start(o, Act.WOW)
			o.yaw = _yaw(t.pos - o.pos)
	events.append({"type": "slap", "by": p, "victim": victim, "guest": g, "target": t})

# ------------------------------------------------------------------- step ---

func step() -> void:
	if over:
		return
	time += TICK
	_calls()
	bride = Vector2(sin(time * 0.21) * 2.0, 0.2 + cos(time * 0.17) * 1.3)
	for p in players:
		_drive(p)
	for g in guests:
		g.old = g.pos
		if g.owner < 0 or players[g.owner].fresh or players[g.owner].bot:
			_live(g)
		_advance(g)
	_separate()
	if time >= length:
		over = true
		events.append({"type": "end"})

func _calls() -> void:
	next_call -= TICK
	if call == Call.NONE:
		if next_call <= 0.0 and time < length - 9.0:
			call = Call.POLKA if _last_call == Call.PHOTO else Call.PHOTO
			_last_call = call
			call_t = 0.0
			flashed = false
			for g in guests:
				g.react = rng.randf_range(0.25, 1.25) if call == Call.POLKA else rng.randf_range(0.2, 0.9)
				g.deaf = rng.randf() < 0.06
			events.append({"type": "polka" if call == Call.POLKA else "photo"})
		return
	call_t += TICK
	# Everybody can see who does not join in.
	if call == Call.POLKA and call_t > 1.7 and call_t - TICK <= 1.7:
		for g in guests:
			if g.act != Act.DANCE and not g.act == Act.DOWN:
				g.odd += 1.0
	if call == Call.PHOTO and not flashed and call_t >= FLASH_AT:
		flashed = true
		events.append({"type": "flash"})
		for g in guests:
			if g.moving:
				g.odd += 1.5
			elif g.owner >= 0 and FLOOR.has_point(g.pos) and g.act != Act.DOWN:
				_credit(g, "photo", 1.0)
	if call_t >= (POLKA_TIME if call == Call.POLKA else PHOTO_TIME):
		call = Call.NONE
		next_call = rng.randf_range(12.0, 19.0)
		events.append({"type": "calm"})

func _drive(p: Player) -> void:
	p.slap_wait = maxf(p.slap_wait - TICK, 0.0)
	if p.swap > 0.0:
		p.swap -= TICK
		p.slap = false
		if p.swap <= 0.0:
			_disguise(p)
		return
	var g := p.body
	if p.bot:
		_hunt(p)
		return
	if p.fresh:
		if p.move == Vector2.ZERO and not p.use and not p.slap:
			return
		if g.act != Act.NONE and busy(g):
			return                      # finish what the guest was doing, unnoticed
		p.fresh = false
	if p.slap:
		p.slap = false
		if can_slap(p):
			_slap(p)
			return
	if busy(g):
		g.moving = false
		return
	if p.move.length() > 0.35:
		g.act = Act.NONE
		_walk(g, p.move.normalized())
		return
	g.moving = false
	if p.use:
		if g.act != Act.DANCE:
			_start(g, offer(g))
	elif call == Call.PHOTO and g.act != Act.POSE:
		_start(g, Act.POSE)

func _walk(g: Guest, dir: Vector2) -> void:
	g.moving = true
	g.yaw = lerp_angle(g.yaw, _yaw(dir), 0.35)
	g.pos += dir * SPEED * TICK

func _advance(g: Guest) -> void:
	g.pos += g.push * TICK
	g.push *= 0.88
	if g.act == Act.NONE:
		return
	g.act_t += TICK
	if g.act == Act.SLAP and not g.struck and g.act_t > 0.3:
		g.struck = true
		if g.owner >= 0:
			_land(g)
	if g.act == Act.DANCE and g.owner >= 0:
		if FLOOR.has_point(g.pos):
			_credit(g, "dance", TICK)
		if near_bride(g):
			_credit(g, "bride", TICK)
		if call == Call.POLKA:
			_credit(g, "polka", TICK)
	if g.act_t < TIME[g.act]:
		return
	# A dance goes on while the button is held or the band plays the polka.
	if g.act == Act.DANCE and g.owner >= 0 and not players[g.owner].fresh and not players[g.owner].bot and players[g.owner].use:
		return
	if g.act == Act.DANCE and call == Call.POLKA and _is_computer(g):
		return
	if g.act == Act.POSE and call == Call.PHOTO:
		return
	var done := g.act
	g.act = Act.NONE
	if done == Act.GIFT:
		events.append({"type": "gift", "guest": g, "thief": g.owner >= 0})
		if g.owner >= 0:
			for o in guests:
				if o.pos.distance_to(GIFT_AT) < 2.2:
					o.odd += 0.8
	if g.owner >= 0:
		var id: String = {Act.EAT: "eat", Act.DRINK: "drink", Act.CAKE: "cake", Act.GIFT: "gift"}.get(done, "")
		if id != "":
			players[g.owner].stats[id] += 1
			_credit(g, id, 1.0)

func _is_computer(g: Guest) -> bool:
	return g.owner < 0 or players[g.owner].bot or players[g.owner].fresh

func _credit(g: Guest, id: String, amount: float) -> void:
	var p := players[g.owner]
	if p.fresh and not p.bot:
		return                          # the computer is still playing this guest
	for i in p.tasks.size():
		if p.tasks[i][0] != id:
			continue
		p.tasks[i][1] += amount
		if p.tasks[i][1] >= TASKS[id][1]:
			p.score += TASKS[id][2]
			p.stats.done += 1
			p.set_meta("last", id)
			p.tasks.remove_at(i)
			_new_task(p)
			p.tasks.insert(i, p.tasks.pop_back())
			events.append({"type": "task", "player": p, "id": id})
		return

func _separate() -> void:
	for i in guests.size():
		var a := guests[i]
		for j in range(i + 1, guests.size()):
			var b := guests[j]
			var dx := b.pos.x - a.pos.x
			if dx > RADIUS * 2 or dx < -RADIUS * 2:
				continue
			var d := b.pos - a.pos
			var l := d.length()
			if l < RADIUS * 2 and l > 0.001:
				var shift := d / l * (RADIUS * 2 - l) * 0.25
				a.pos -= shift
				b.pos += shift
	for g in guests:
		for s in SOLIDS:
			var d: Vector2 = g.pos - s[0]
			if d.length() < s[1]:
				g.pos = s[0] + d.normalized() * s[1]
		var d := g.pos - bride
		if d.length() < 0.95:
			g.pos = bride + d.normalized() * 0.95
		g.pos = Vector2(clampf(g.pos.x, -HALF.x, HALF.x), clampf(g.pos.y, BACK, HALF.y))

# -------------------------------------------------------- computer guests ---

## Picks the next thing to do. Uninvited computer guests prefer their tasks.
func _think(g: Guest) -> void:
	for tries in 5:
		_choose(g)
		if _crowded(g, g.goal) <= 1:
			return

func _choose(g: Guest) -> void:
	var bag := ["eat", "eat", "eat", "drink", "drink", "drink", "cake", "gift", "dance", "dance", "dance", "bride", "stand", "stand", "stand"]
	if g.owner >= 0 and players[g.owner].bot and rng.randf() < 0.65:
		bag = players[g.owner].tasks.map(func(t: Array) -> String: return "dance" if t[0] in ["photo", "polka"] else t[0])
	g.plan = bag[rng.randi() % bag.size()]
	g.reps = rng.randi_range(1, 4)
	g.stuck = 0.0
	g.wait = rng.randf_range(0.0, 0.7)
	match g.plan:
		"eat": g.goal = Vector2(-HALF.x + rng.randf_range(0.0, 0.5), rng.randf_range(-2.6, 3.5))
		"drink": g.goal = Vector2(HALF.x - rng.randf_range(0.0, 0.5), rng.randf_range(-2.6, 3.5))
		"cake":
			g.goal = CAKE_AT + Vector2.from_angle(rng.randf_range(-0.3, 1.9)) * rng.randf_range(1.45, 1.9)
			g.reps = rng.randi_range(1, 2)
		"gift":
			g.goal = GIFT_AT + Vector2.from_angle(rng.randf_range(1.2, 3.3)) * rng.randf_range(1.3, 1.7)
			g.reps = 1
		"bride": g.goal = bride + Vector2.from_angle(rng.randf() * TAU) * 1.5
		"dance": g.goal = Vector2(rng.randf_range(-4.1, 4.1), rng.randf_range(-2.4, 3.4))
		_:
			g.goal = Vector2(rng.randf_range(-5.2, 5.2), rng.randf_range(-2.6, 3.5))

## How many guests are at or heading for a place.
func _crowded(g: Guest, at: Vector2) -> int:
	return guests.filter(func(o: Guest) -> bool: return o != g and (o.goal.distance_to(at) < 1.1 or o.pos.distance_to(at) < 1.0)).size()

func _live(g: Guest) -> void:
	g.react -= TICK
	if g.act in [Act.DOWN, Act.SLAP, Act.WOW]:
		return
	if call != Call.NONE and g.react <= 0.0 and not g.deaf and not busy(g):
		if call == Call.POLKA and g.act != Act.DANCE:
			_start(g, Act.DANCE)
		elif call == Call.PHOTO and not flashed and g.act != Act.POSE:
			_start(g, Act.POSE)
		return
	if g.act != Act.NONE:
		g.moving = false
		return
	if g.wait > 0.0:
		g.wait -= TICK
		g.moving = false
		return
	if g.prey:
		_chase(g)
		return
	var d := g.goal - g.pos
	if d.length() > 0.25:
		_stroll(g, d)
		return
	g.moving = false
	if g.plan == "stand" or g.reps <= 0:
		_think(g)
		if rng.randf() < 0.5:
			g.wait = rng.randf_range(0.6, 3.0)
		return
	g.reps -= 1
	_start(g, offer(g))
	g.wait = rng.randf_range(0.05, 0.9)

## Walks like somebody with a thumb on a stick: not quite straight, with pauses.
func _stroll(g: Guest, d: Vector2) -> void:
	var dir := d.normalized()
	for s in SOLIDS + [[bride, 0.95]]:
		var away: Vector2 = g.pos - s[0]
		if away.length() < s[1] + 0.45 and away.dot(dir) < 0.0:
			var side := away.normalized().orthogonal()
			dir = (side if side.dot(dir) >= 0.0 else -side)
	g.wander = clampf(g.wander + rng.randf_range(-0.09, 0.09), -0.35, 0.35)
	var before := g.pos
	_walk(g, dir.rotated(g.wander if d.length() > 1.0 else 0.0))
	if rng.randf() < 0.004:
		g.wait = rng.randf_range(0.3, 1.3)
	# Somebody is in the way: give up like a person would.
	g.stuck += TICK if (before - g.old).length() < 0.01 and before.distance_to(g.pos) < 0.02 else 0.0
	g.stuck += TICK * 0.12
	if g.stuck > 1.0:
		_think(g)

# --------------------------------------------- computer uninvited guests ---

## Slaps whoever has looked suspicious, now and then just a hunch.
func _hunt(p: Player) -> void:
	p.hunt -= TICK
	var g := p.body
	if p.hunt > 0.0 or p.slap_wait > 0.0 or g.prey or busy(g) or call != Call.NONE:
		return
	p.hunt = rng.randf_range(9.0, 20.0)
	var best: Guest = null
	var most := 1.4
	for o in guests:
		var s := o.odd + rng.randf_range(0.0, 0.6)
		if o != g and s > most:
			most = s
			best = o
	if best == null and rng.randf() < 0.1:
		best = guests[rng.randi() % guests.size()]
	if best != null and best != g:
		g.prey = best
		g.stuck = 0.0

func _chase(g: Guest) -> void:
	var p := players[g.owner] if g.owner >= 0 else null
	g.stuck += TICK
	if p == null or g.stuck > 7.0:
		g.prey = null
		return
	var d := g.prey.pos - g.pos
	if d.length() > 1.05:
		var limit := g.stuck
		_stroll(g, d)
		g.stuck = limit
		return
	g.yaw = _yaw(d)
	g.prey.odd = 0.0
	if can_slap(p):
		_slap(p)
	else:
		g.prey = null
