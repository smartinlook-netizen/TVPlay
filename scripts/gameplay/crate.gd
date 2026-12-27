class_name Crate
extends StaticBody3D
## Breakable crate. `position` is the bottom centre.
## wood / token / life break on spin, stomp or head bump. bounce launches on
## stomp and only breaks when spun. tnt: stomp or bump lights a 3 s fuse, spin
## detonates at once.

const SIZE := 1.1
const BLAST_RADIUS := 3.0
const FUSE := 3.0
const TOKENS_INSIDE := 5
const BOUNCE_SPEED := 16.0

var kind := "wood"
var broken := false
var fuse := -1.0          # seconds left once lit
var counted := false
var _visual: Node3D
var _label: Label3D
var _beep := 0.0
var _fall_to := 0.0
var _fall_v := 0.0
var _falling := false

func _ready() -> void:
	add_to_group("crate")
	collision_layer = PlayerController.LAYER_CRATE
	collision_mask = 0
	Gp.box_shape(self, Vector3.ONE * SIZE, Vector3(0, SIZE / 2.0, 0))
	_visual = Node3D.new()
	_visual.position.y = SIZE / 2.0
	add_child(_visual)
	var mi := Gp.part(_visual, "crate_" + kind, _build.bind(kind))
	mi.visibility_range_end = 80.0
	if kind == "tnt":
		_label = Label3D.new()
		_label.text = "TNT"
		_label.font_size = 96
		_label.pixel_size = 0.004
		_label.outline_size = 24
		_label.position.z = SIZE / 2.0 + 0.07
		_visual.add_child(_label)
	set_physics_process(false)
	GameManager.register_crate()
	if kind == "token":
		GameManager.register_token(TOKENS_INSIDE)

static func _build(k: MeshKit, what: String) -> void:
	var body: Color = {"wood": Color("c98a47"), "token": Color("e0a526"), "tnt": Color("d93a2b"),
		"bounce": Color("3d9be9"), "life": Color("58b85c")}[what]
	var trim := body.darkened(0.4)
	var h := SIZE / 2.0
	k.box(Vector3.ZERO, Vector3.ONE * (SIZE - 0.08), body, Vector3.ZERO, body.lightened(0.15))
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			k.box(Vector3(a * (h - 0.07), 0, b * (h - 0.07)), Vector3(0.15, SIZE, 0.15), trim)
			k.box(Vector3(a * (h - 0.07), b * (h - 0.07), 0), Vector3(0.15, 0.15, SIZE - 0.2), trim)
			k.box(Vector3(0, a * (h - 0.07), b * (h - 0.07)), Vector3(SIZE - 0.2, 0.15, 0.15), trim)
	var z := h - 0.03
	match what:
		"wood":
			k.box(Vector3(0, 0, z - 0.02), Vector3(0.14, 1.15, 0.06), trim.lightened(0.15), Vector3(0, 0, 45))
		"token":
			k.tube(Vector3(0, 0, z), 0.3, 0.3, 0.06, Color("fff06a"), Vector3(90, 0, 0), 14)
			k.tube(Vector3(0, 0, z + 0.03), 0.14, 0.14, 0.04, Color("f29f05"), Vector3(90, 0, 0), 10)
		"tnt":
			k.box(Vector3(0, 0, z), Vector3(0.95, 0.42, 0.05), Color("2b2b2b"))
			k.tube(Vector3(0, h + 0.1, 0), 0.05, 0.05, 0.24, Color("2b2b2b"), Vector3(0, 0, 20), 6)
			k.ball(Vector3(-0.05, h + 0.24, 0), Vector3.ONE * 0.08, Color("ffd23f"), Vector3.ZERO, 8)
		"bounce":
			for i in 2:
				for s in [-1.0, 1.0]:
					k.box(Vector3(s * 0.13, -0.16 + i * 0.3, z), Vector3(0.38, 0.11, 0.05), Color.WHITE, Vector3(0, 0, -s * 35))
		"life":
			# White badge behind the heart so it reads from across the room.
			k.tube(Vector3(0, 0, z), 0.38, 0.38, 0.05, Color.WHITE, Vector3(90, 0, 0), 16)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.11, 0.08, z + 0.05), Vector3(0.15, 0.15, 0.06), Color("e8245c"), Vector3.ZERO, 12)
			k.cone(Vector3(0, -0.1, z + 0.05), 0.23, 0.3, Color("e8245c"), Vector3(180, 0, 0), 12)

func on_spin_hit(_player: Node) -> void:
	if broken:
		return
	if kind == "tnt":
		explode()
	else:
		break_crate()

func on_stomped(player: PlayerController) -> void:
	if broken:
		return
	match kind:
		"tnt":
			player.bounce(9.0)
			light(FUSE)
		"bounce":
			player.bounce(BOUNCE_SPEED)
			_count()
			AudioManager.play("bounce")
			_squash()
		_:
			player.bounce(9.0)
			break_crate()

func on_head_bumped(player: PlayerController) -> void:
	if broken:
		return
	player.velocity.y = -1.0
	if kind == "tnt":
		light(FUSE)
	elif kind == "bounce":
		_count()
		AudioManager.play("bounce")
		_squash()
	else:
		break_crate()

func _squash() -> void:
	var t := create_tween()
	t.tween_property(_visual, "scale", Vector3(1.15, 0.7, 1.15), 0.07)
	t.tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _count() -> void:
	if not counted:
		counted = true
		GameManager.add_crate()

## Starts (or shortens) the TNT countdown.
func light(seconds: float) -> void:
	if broken or (fuse >= 0.0 and fuse <= seconds):
		return
	fuse = seconds
	_beep = 0.0
	set_physics_process(true)

func _physics_process(dt: float) -> void:
	if _falling:
		_fall_v += 30.0 * dt
		position.y = maxf(position.y - _fall_v * dt, _fall_to)
		if position.y <= _fall_to:
			_falling = false
			_fall_v = 0.0
	if fuse >= 0.0:
		fuse -= dt
		_beep -= dt
		if _beep <= 0.0:
			_beep = maxf(fuse * 0.22, 0.12)
			AudioManager.play_at("tnt_beep", get_parent(), global_position)
			if _label:
				_label.text = str(int(ceil(maxf(fuse, 0.01))))
				_label.modulate = Color("ffe66d") if _label.modulate == Color.WHITE else Color.WHITE
			_squash()
		if fuse <= 0.0:
			explode()
			return
	if fuse < 0.0 and not _falling:
		set_physics_process(false)

## The crate standing directly on this one, if any.
func _above() -> Crate:
	var top := (position.y if not _falling else _fall_to) + SIZE
	for c: Crate in get_tree().get_nodes_in_group("crate"):
		if c != self and not c.broken and Gp.flat_dist(c.position, position) < 0.5 \
				and absf((c._fall_to if c._falling else c.position.y) - top) < 0.15:
			return c
	return null

func break_crate() -> void:
	if broken:
		return
	var chain: Array[Crate] = []
	var c := _above()
	while c != null and not chain.has(c):
		chain.append(c)
		c = c._above()
	broken = true
	fuse = -1.0
	collision_layer = 0
	remove_from_group("crate")
	_visual.hide()
	set_physics_process(false)
	for up in chain:
		up._fall_to = (up._fall_to if up._falling else up.position.y) - SIZE
		up._falling = true
		up.set_physics_process(true)
	_count()
	var mid := global_position + Vector3.UP * SIZE / 2.0
	var parent := get_parent() as Node3D
	var col: Color = {"wood": Color("c98a47"), "token": Color("e0a526"), "tnt": Color("d93a2b"),
		"bounce": Color("3d9be9"), "life": Color("58b85c")}[kind]
	Gp.debris(parent, mid, Gp.mesh("plank_" + kind, func(k: MeshKit): k.box(Vector3.ZERO, Vector3(0.5, 0.14, 0.2), col)), 7)
	Fx.burst(parent, mid, col.lightened(0.35), 10, 4.0, 0.14)
	AudioManager.play("crate_break", randf_range(0.92, 1.08))
	if kind == "token":
		GameManager.add_token(TOKENS_INSIDE)
		AudioManager.play("token")
		for i in TOKENS_INSIDE:
			_fly_coin(parent, mid, i)
	elif kind == "life":
		GameManager.add_life()
		GameManager.toast.emit("Extra life!")

func _fly_coin(parent: Node3D, from: Vector3, i: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Token.coin_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = from
	var a := TAU * i / TOKENS_INSIDE
	var t := mi.create_tween()
	t.tween_property(mi, "global_position", from + Vector3(cos(a) * 0.9, 1.4, sin(a) * 0.9), 0.25 + i * 0.03).set_ease(Tween.EASE_OUT)
	t.tween_property(mi, "scale", Vector3.ONE * 0.1, 0.25)
	t.tween_callback(mi.queue_free)

func explode() -> void:
	if broken:
		return
	var mid := global_position + Vector3.UP * SIZE / 2.0
	var parent := get_parent() as Node3D
	break_crate()
	AudioManager.play("explosion")
	InputManager.rumble(0.6, 1.0, 0.35)
	get_tree().call_group("camera_rig", "shake", 0.45)
	Fx.burst(parent, mid, Color("ff8c1a"), 30, 9.0, 0.35, 6.0)
	Fx.burst(parent, mid, Color("fff06a"), 18, 6.0, 0.25, 4.0)
	Fx.burst(parent, mid, Color("555555"), 12, 3.0, 0.4, -2.0)
	var flash := Gp.part(parent, "blast", func(k: MeshKit): k.ball(Vector3.ZERO, Vector3.ONE, Color("ffd166"), Vector3.ZERO, 12), true)
	flash.global_position = mid
	flash.scale = Vector3.ONE * 0.5
	var t := flash.create_tween()
	t.tween_property(flash, "scale", Vector3.ONE * BLAST_RADIUS * 0.75, 0.12)
	t.tween_property(flash, "scale", Vector3.ONE * 0.05, 0.1)
	t.tween_callback(flash.queue_free)
	var p := Gp.player(self)
	if p and mid.distance_to(p.global_position + Vector3.UP * 0.65) < BLAST_RADIUS:
		p.take_damage(mid)
	for c: Crate in get_tree().get_nodes_in_group("crate"):
		if mid.distance_to(c.global_position + Vector3.UP * SIZE / 2.0) < BLAST_RADIUS:
			if c.kind == "tnt":
				c.light(0.15)
			else:
				c.break_crate()
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.defeated and mid.distance_to(e.global_position + Vector3.UP * 0.5) < BLAST_RADIUS + e.radius:
			e.die("blast")
