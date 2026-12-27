class_name LevelKit
extends LevelBase
## Gameplay object helpers used by every level script. Unless stated, `pos` is
## the bottom centre (ground contact). Each helper returns the created node.

func _put(node: Node3D, pos: Vector3) -> Node3D:
	node.position = pos
	add_child(node)
	return node

# ------------------------------------------------------------ collectibles ---

func token(pos: Vector3) -> Token:
	return _put(Token.new(), pos) as Token

## `n` tokens evenly spaced, both ends included.
func token_line(from: Vector3, to: Vector3, n: int) -> void:
	for i in n:
		token(from.lerp(to, float(i) / maxi(n - 1, 1)))

## Like token_line, lifted by a parabola that peaks `height` above the line.
func token_arc(from: Vector3, to: Vector3, height: float, n: int) -> void:
	for i in n:
		var t := float(i) / maxi(n - 1, 1)
		token(from.lerp(to, t) + Vector3.UP * 4.0 * height * t * (1.0 - t))

func relic(id: int, pos: Vector3) -> Relic:
	var r := Relic.new()
	r.id = id
	r.ghost = LevelManager.record(level_id).get("relics", []).map(func(x): return int(x)).has(id)
	return _put(r, pos) as Relic

# ------------------------------------------------------------------ crates ---

## kind: "wood", "token", "tnt", "bounce", "life".
func crate(pos: Vector3, kind := "wood") -> Crate:
	var c := Crate.new()
	c.kind = kind
	return _put(c, pos) as Crate

func crate_stack(pos: Vector3, count: int, kind := "wood") -> Array[Crate]:
	var out: Array[Crate] = []
	for i in count:
		out.append(crate(pos + Vector3.UP * Crate.SIZE * i, kind))
	return out

# ----------------------------------------------------------------- enemies ---

func beetle(a: Vector3, b: Vector3) -> PebbleBeetle:
	var e := PebbleBeetle.new()
	e.point_a = a
	e.point_b = b
	return _put(e, a) as PebbleBeetle

func spitter(pos: Vector3) -> SpitBloom:
	return _put(SpitBloom.new(), pos) as SpitBloom

func boar(pos: Vector3, charge_range := 10.0) -> BrambleBoar:
	var e := BrambleBoar.new()
	e.charge_range = charge_range
	return _put(e, pos) as BrambleBoar

func bat(a: Vector3, b: Vector3) -> GlowBat:
	var e := GlowBat.new()
	e.point_a = a
	e.point_b = b
	return _put(e, a) as GlowBat

func crab(a: Vector3, b: Vector3) -> ShellCrab:
	var e := ShellCrab.new()
	e.point_a = a
	e.point_b = b
	return _put(e, a) as ShellCrab

# ------------------------------------------------------------------- goals ---

func checkpoint(pos: Vector3) -> Checkpoint:
	return _put(Checkpoint.new(), pos) as Checkpoint

func finish(pos: Vector3) -> FinishPortal:
	return _put(FinishPortal.new(), pos) as FinishPortal

func sign_post(pos: Vector3, text: String) -> SignPost:
	var s := SignPost.new()
	s.text = text
	return _put(s, pos) as SignPost

# ----------------------------------------------------------------- hazards ---

## a, b = top-surface centres; size = (width along X, length along Z).
func moving_platform(a: Vector3, b: Vector3, size: Vector2, speed := 3.0, style := "wood") -> MovingPlatform:
	var p := MovingPlatform.new()
	p.point_a = a
	p.point_b = b
	p.size = size
	p.speed = speed
	p.style = style
	p.theme = theme
	return _put(p, a - Vector3.UP * MovingPlatform.THICK / 2.0) as MovingPlatform

func falling_platform(top: Vector3, size: Vector2) -> FallingPlatform:
	var p := FallingPlatform.new()
	p.size = size
	p.theme = theme
	return _put(p, top) as FallingPlatform

func spikes(pos: Vector3, width: float, length: float, timed := false) -> Spikes:
	var s := Spikes.new()
	s.width = width
	s.length = length
	s.timed = timed
	return _put(s, pos) as Spikes

func rotator(pos: Vector3, arm_length: float, speed_deg: float) -> Rotator:
	var r := Rotator.new()
	r.arm_length = arm_length
	r.speed_deg = speed_deg
	return _put(r, pos) as Rotator

func crusher(pos: Vector3, phase := 0.0) -> Crusher:
	var c := Crusher.new()
	c.phase = phase
	c.theme = theme
	return _put(c, pos) as Crusher

func bounce_pad(pos: Vector3) -> BouncePad:
	return _put(BouncePad.new(), pos) as BouncePad

## gate_pos = bottom centre of the gate, which spans `gate_width` along X.
func switch_gate(switch_pos: Vector3, gate_pos: Vector3, gate_width: float, gate_height: float) -> SwitchGate:
	var g := SwitchGate.new()
	g.switch_offset = switch_pos - gate_pos
	g.width = gate_width
	g.height = gate_height
	g.theme = theme
	return _put(g, gate_pos) as SwitchGate

# -------------------------------------------------------------------- boss ---

## The level builds the arena floor; the finish appears when the boss falls.
func guardian(arena_center: Vector3, arena_radius: float) -> Guardian:
	var g := Guardian.new()
	g.arena_center = arena_center
	g.arena_radius = arena_radius
	add_child(g)
	return g
