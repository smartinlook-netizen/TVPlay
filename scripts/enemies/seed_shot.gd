class_name SeedShot
extends Area3D
## Slow seed spat by a Spit Bloom. Can be swatted with a spin.

const SPEED := 7.0

var velocity := Vector3.ZERO
var life := 0.0

func _ready() -> void:
	add_to_group("projectile")
	add_to_group("resettable")
	collision_layer = PlayerController.LAYER_HAZARD
	collision_mask = 0
	monitoring = false
	var s := SphereShape3D.new()
	s.radius = 0.3
	Gp.shape(self, s)
	Gp.part(self, "seed", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.26, 0.26, 0.3), Color("ffe14d"), Vector3.ZERO, 10)
		for i in 6:
			var a := TAU * i / 6.0
			k.cone(Vector3(cos(a) * 0.3, sin(a) * 0.3, 0), 0.07, 0.2, Color("ff5a4a"), Vector3(0, 0, rad_to_deg(a) - 90.0), 4), true)
	stop()

func fire(from: Vector3, dir: Vector3) -> void:
	global_position = from
	velocity = dir * SPEED
	life = 3.0
	collision_layer = PlayerController.LAYER_HAZARD
	show()
	set_physics_process(true)

func stop() -> void:
	life = 0.0
	collision_layer = 0
	hide()
	set_physics_process(false)

func reset() -> void:
	stop()

func on_spin_hit(_player: Node) -> void:
	if life > 0.0:
		Fx.burst(get_parent(), global_position, Color("ffe14d"), 8, 4.0, 0.12)
		stop()

func _physics_process(dt: float) -> void:
	life -= dt
	position += velocity * dt
	rotate_z(dt * 9.0)
	if life <= 0.0:
		stop()
		return
	var p := Gp.player(self)
	if p == null or p.dead:
		return
	var rel := global_position - p.global_position
	if Vector2(rel.x, rel.z).length() < 0.6 and rel.y > -0.2 and rel.y < 1.45:
		if not p.is_spinning():
			p.take_damage(global_position - velocity.normalized())
		Fx.burst(get_parent(), global_position, Color("ffe14d"), 8, 4.0, 0.12)
		stop()
