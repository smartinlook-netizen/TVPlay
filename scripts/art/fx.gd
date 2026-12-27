class_name Fx
extends RefCounted
## Cheap one-shot CPU particle bursts, scaled by the graphics profile.

static var _bit: ArrayMesh

static func burst(parent: Node, pos: Vector3, color: Color, amount := 14, speed := 5.0, size := 0.16, gravity := 12.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _bit == null:
		_bit = MeshKit.new().box(Vector3.ZERO, Vector3.ONE, Color.WHITE).mesh(true)
	var p := CPUParticles3D.new()
	p.mesh = _bit
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(3, int(amount * SettingsManager.particle_scale()))
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var ramp := Curve.new()
	ramp.add_point(Vector2(0, 1))
	ramp.add_point(Vector2(1, 0))
	p.scale_amount_curve = ramp
	p.color = color
	p.position = pos
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
