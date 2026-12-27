class_name GuardianCore
extends Area3D
## The Guardian's crystal heart; only vulnerable while the boss kneels.

var boss: Guardian
var open := false
var _dim: MeshInstance3D
var _lit: Node3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var s := SphereShape3D.new()
	s.radius = 0.9
	Gp.shape(self, s)
	_dim = Gp.part(self, "g_core_dim", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.45, 0.55, 0.3), Color("3d5f6e"), Vector3.ZERO, 6))
	_lit = Node3D.new()
	add_child(_lit)
	Gp.part(_lit, "g_core_lit", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.62, 0.8, 0.46), Color("5ffcff"), Vector3.ZERO, 6)
		k.ball(Vector3(0, 0, 0.3), Vector3(0.28, 0.36, 0.24), Color.WHITE, Vector3.ZERO, 6)
		for i in 8:
			var a := TAU * i / 8.0
			k.cone(Vector3(cos(a) * 0.95, sin(a) * 0.95, 0), 0.1, 0.42, Color("fff06a"), Vector3(0, 0, rad_to_deg(a) - 90.0), 4), true)
	set_open(false)

func set_open(v: bool) -> void:
	open = v
	collision_layer = PlayerController.LAYER_ENEMY if v else 0
	_dim.visible = not v
	_lit.visible = v

func _physics_process(_dt: float) -> void:
	if not open:
		return
	_lit.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.1)
	var p := Gp.player(self)
	if p == null or p.dead:
		return
	# Landing on the core counts as well as spinning it.
	var rel := p.global_position - global_position
	if Vector2(rel.x, rel.z).length() < 1.0 and rel.y > -0.2 and rel.y < 1.1 and p.velocity.y < -0.5:
		on_spin_hit(p)

func on_spin_hit(_player: Node) -> void:
	if open:
		boss.hit_core()
