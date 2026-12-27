class_name EnemyBase
extends Area3D
## Common enemy behaviour. The Area3D lives on the enemy layer so the spin
## attack finds it; body contact is checked with simple maths.
## Subclasses override setup(), think() and optionally the player_* hooks.

var radius := 0.6
var height := 0.9          # top of the body above position
var bottom := 0.0          # underside above position
var burst_color := Color("ffd23f")
var defeated := false
var model: Node3D
var home := Vector3.ZERO
var clock := 0.0

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("resettable")
	home = position
	model = Node3D.new()
	add_child(model)
	setup()
	collision_layer = PlayerController.LAYER_ENEMY
	collision_mask = 0
	monitoring = false
	Gp.cylinder_shape(self, radius, height - bottom, Vector3(0, (height + bottom) / 2.0, 0))

func setup() -> void:
	pass

func think(_player: PlayerController, _dt: float) -> void:
	pass

func _physics_process(dt: float) -> void:
	if defeated:
		return
	var p := Gp.player(self)
	if p == null or p.global_position.distance_squared_to(global_position) > Gp.FAR_SQ:
		return
	clock += dt
	think(p, dt)
	if not defeated and not p.dead:
		_contact(p, dt)

func _contact(p: PlayerController, dt: float) -> void:
	if Gp.flat_dist(p.global_position, global_position) > radius + Gp.PLAYER_RADIUS:
		return
	var feet := p.global_position.y - global_position.y
	if feet > height or feet + Gp.PLAYER_HEIGHT < bottom:
		return
	if p.is_spinning():
		on_spin_hit(p)
	elif p.velocity.y < -0.5 and feet - p.velocity.y * dt * 2.0 > (height + bottom) / 2.0:
		player_stomp(p)
	else:
		player_touch(p)

## Spin attack. Default: defeated.
func on_spin_hit(_player: Node) -> void:
	die("spin")

func player_stomp(p: PlayerController) -> void:
	p.bounce(10.0)
	AudioManager.play("stomp")
	die("stomp")

func player_touch(p: PlayerController) -> void:
	p.take_damage(global_position)

## style: "spin" (knocked away), "stomp" (flattened), "blast".
func die(style := "spin") -> void:
	if defeated:
		return
	defeated = true
	collision_layer = 0
	AudioManager.play("enemy_pop", randf_range(0.92, 1.1))
	var at := global_position + Vector3.UP * (height * 0.6)
	Fx.burst(get_parent(), at, burst_color, 14, 5.0)
	Fx.burst(get_parent(), at, Color.WHITE, 8, 3.0, 0.2, 2.0)
	on_defeated()
	var t := create_tween()
	if style == "stomp":
		t.tween_property(model, "scale", Vector3(1.5, 0.15, 1.5), 0.08)
		t.tween_interval(0.35)
		t.tween_property(model, "scale", Vector3(0.01, 0.01, 0.01), 0.15)
	else:
		var p := Gp.player(self)
		var away := global_position - (p.global_position if p else global_position + Vector3.BACK)
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
		t.tween_property(model, "position", model.position + away * 3.0 + Vector3.UP * 2.4, 0.35).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(model, "rotation", Vector3(TAU, TAU * 2.0, 0), 0.5)
		t.tween_property(model, "scale", Vector3(0.01, 0.01, 0.01), 0.18)
	t.tween_callback(model.hide)

func on_defeated() -> void:
	pass

## Living enemies go home after the player respawns; defeated ones stay gone.
func reset() -> void:
	if not defeated:
		position = home
		clock = 0.0
		on_reset()

func on_reset() -> void:
	pass

## Turn the model so its front (-Z) points along `dir`.
func face(dir: Vector3, dt: float, rate := 10.0) -> void:
	if Vector2(dir.x, dir.z).length() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * dt))

## Shared expressive eyes, facing -Z. `brow` > 0 looks angry.
static func eyes(k: MeshKit, at: Vector3, spread: float, size: float, brow := 0.0, brow_color := Color("2b2b2b")) -> void:
	for s in [-1.0, 1.0]:
		k.ball(at + Vector3(s * spread, 0, 0), Vector3(size, size * 1.15, size * 0.7), Color.WHITE, Vector3.ZERO, 10)
		k.ball(at + Vector3(s * spread * 0.92, -size * 0.1, -size * 0.6), Vector3(size * 0.5, size * 0.62, size * 0.3), Color("1d1626"), Vector3.ZERO, 8)
		k.ball(at + Vector3(s * spread * 0.92 - size * 0.18, size * 0.15, -size * 0.85), Vector3.ONE * size * 0.15, Color.WHITE, Vector3.ZERO, 6)
		if brow > 0.0:
			k.box(at + Vector3(s * spread, size * 1.15, -size * 0.55), Vector3(size * 1.9, size * 0.45, size * 0.4), brow_color, Vector3(0, 0, s * brow))
