class_name Relic
extends Area3D
## One of the three hidden Sunstones. Previously found ones appear ghostly.

static var _ghost_mat: StandardMaterial3D
var id := 0
var ghost := false
var taken := false
var _stone: Node3D
var _t := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = PlayerController.LAYER_PLAYER
	monitorable = false
	var s := SphereShape3D.new()
	s.radius = 0.85
	Gp.shape(self, s, Vector3(0, 1.0, 0))
	_stone = Node3D.new()
	_stone.position.y = 1.1
	add_child(_stone)
	var core := Gp.part(_stone, "relic", func(k: MeshKit):
		k.cone(Vector3(0, 0.28, 0), 0.38, 0.56, Color("ff9f1c"), Vector3.ZERO, 6)
		k.cone(Vector3(0, -0.28, 0), 0.38, 0.56, Color("ff6b1a"), Vector3(180, 0, 0), 6)
		k.ball(Vector3.ZERO, Vector3(0.24, 0.24, 0.24), Color("fff3a0"), Vector3.ZERO, 10)
		for i in 8:
			var a := TAU * i / 8.0
			k.cone(Vector3(cos(a) * 0.66, sin(a) * 0.66, 0), 0.08, 0.3, Color("ffd23f"), Vector3(0, 0, rad_to_deg(a) - 90.0), 4), true)
	var ring := MeshInstance3D.new()
	ring.mesh = Gp.ring_mesh("relic_ring", Color("ffe66d"))
	ring.scale = Vector3(0.8, 1, 0.8)
	ring.position.y = 0.05
	add_child(ring)
	if ghost:
		if _ghost_mat == null:
			_ghost_mat = StandardMaterial3D.new()
			_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_ghost_mat.albedo_color = Color(0.7, 0.9, 1.0, 0.38)
		core.material_override = _ghost_mat
		ring.material_override = _ghost_mat
	body_entered.connect(_on_body)

func _process(dt: float) -> void:
	_t += dt
	_stone.rotation.y += dt * 1.8
	_stone.position.y = 1.1 + sin(_t * 2.2) * 0.14

func _on_body(body: Node3D) -> void:
	if taken or not body is PlayerController or body.dead:
		return
	taken = true
	set_deferred("monitoring", false)
	set_process(false)
	GameManager.add_relic(id)
	GameManager.toast.emit("Sunstone found!")
	AudioManager.play("relic")
	Fx.burst(get_parent(), _stone.global_position, Color("ffb703"), 26, 6.0, 0.18, 5.0)
	var t := create_tween()
	t.tween_property(_stone, "position:y", 3.0, 0.5).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_stone, "rotation:y", _stone.rotation.y + TAU * 2.0, 0.5)
	t.tween_property(_stone, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(hide)
