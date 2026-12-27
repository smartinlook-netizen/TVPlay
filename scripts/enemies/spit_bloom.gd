class_name SpitBloom
extends EnemyBase
## Rooted flower: swells and reddens as a warning, then spits a slow seed.

const RANGE := 15.0
const REST := 1.8
const INFLATE := 0.9

var charging := false
var shot: SeedShot
var _head: Node3D
var _warn: MeshInstance3D
var _t := REST

func setup() -> void:
	radius = 0.65
	height = 1.45
	burst_color = Color("ff5d8f")
	Gp.part(model, "bloom_stem", func(k: MeshKit):
		k.tube(Vector3(0, 0.45, 0), 0.22, 0.16, 0.9, Color("3fae4a"), Vector3.ZERO, 8)
		for i in 5:
			var a := TAU * i / 5.0
			k.blade(Vector3(0, 0.08, 0), Vector3(cos(a) * 0.95, 0.3, sin(a) * 0.95), 0.25, 0.06, Color("2f8f3d")))
	_head = Node3D.new()
	_head.position.y = 1.05
	model.add_child(_head)
	Gp.part(_head, "bloom_head", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.5, 0.46, 0.46), Color("8fd14f"), Vector3.ZERO, 14)
		for i in 7:
			var a := TAU * i / 7.0 + 0.2
			k.blade(Vector3(cos(a) * 0.3, sin(a) * 0.3, 0.1), Vector3(cos(a) * 0.85, sin(a) * 0.85, 0.0), 0.24, 0.06, Color("ff4f81"))
		k.tube(Vector3(0, -0.14, -0.44), 0.16, 0.22, 0.2, Color("ffb347"), Vector3(-90, 0, 0), 10)
		k.tube(Vector3(0, -0.14, -0.55), 0.13, 0.13, 0.03, Color("4a1730"), Vector3(-90, 0, 0), 10)
		eyes(k, Vector3(0, 0.17, -0.4), 0.18, 0.14, 22.0, Color("2f6b2a")))
	_warn = Gp.part(_head, "bloom_warn", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3.ONE * 0.17, Color("ff6a2a"), Vector3.ZERO, 8), true, Vector3(0, -0.14, -0.58))
	_warn.hide()
	shot = SeedShot.new()
	shot.top_level = true
	add_child(shot)

func think(player: PlayerController, dt: float) -> void:
	var to := player.global_position - global_position
	var near := Vector2(to.x, to.z).length() < RANGE and not player.dead
	if near:
		face(to, dt, 8.0)
	_t -= dt
	if charging:
		var f := clampf(1.0 - _t / INFLATE, 0.0, 1.0)
		_head.scale = Vector3.ONE * (1.0 + f * 0.45 + sin(clock * 40.0) * 0.03 * f)
		_warn.scale = Vector3.ONE * (0.3 + f)
		if _t <= 0.0:
			_spit(player)
	else:
		_head.scale = _head.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * dt))
		_head.position.y = 1.05 + sin(clock * 2.0) * 0.05
		if _t <= 0.0 and near:
			charging = true
			_t = INFLATE
			_warn.show()

func _spit(player: PlayerController) -> void:
	charging = false
	_t = REST
	_warn.hide()
	_head.scale = Vector3(0.8, 0.8, 1.2)
	var from := global_position + Vector3.UP * 0.9
	var dir := (player.global_position + Vector3.UP * 0.6 - from).normalized()
	shot.fire(from + dir * 0.7, dir)
	AudioManager.play_at("spit", get_parent(), from)

func on_defeated() -> void:
	shot.stop()

func on_reset() -> void:
	charging = false
	_t = REST
	_warn.hide()
	_head.scale = Vector3.ONE
