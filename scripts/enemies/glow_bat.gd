class_name GlowBat
extends EnemyBase
## Flies between two ground points at head height, dipping as it goes.

const SPEED := 3.0

var point_a := Vector3.ZERO
var point_b := Vector3.ZERO
var _fly: Node3D
var _wings: Array[Node3D] = []
var _to_b := true

func setup() -> void:
	radius = 0.55
	bottom = 0.9
	height = 1.9
	burst_color = Color("7dfff0")
	_fly = Node3D.new()
	_fly.position.y = 1.4
	model.add_child(_fly)
	Gp.part(_fly, "bat", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.42, 0.44, 0.38), Color("5a3d8a"), Vector3.ZERO, 12)
		for s in [-1.0, 1.0]:
			k.cone(Vector3(s * 0.26, 0.48, 0), 0.14, 0.42, Color("5a3d8a"), Vector3(0, 0, -s * 22), 6)
		eyes(k, Vector3(0, 0.08, -0.34), 0.17, 0.14, 18.0, Color("2a1a45"))
		for s in [-1.0, 1.0]:
			k.cone(Vector3(s * 0.08, -0.2, -0.36), 0.035, 0.12, Color.WHITE, Vector3(180, 0, 0), 5))
	Gp.part(_fly, "bat_glow", func(k: MeshKit):
		k.ball(Vector3(0, -0.26, 0.14), Vector3(0.28, 0.22, 0.3), Color("7dfff0"), Vector3.ZERO, 10), true)
	for s in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * 0.34, 0.05, 0.05)
		_fly.add_child(w)
		_wings.append(w)
		Gp.part(w, "bat_wing%d" % int(s), func(k: MeshKit):
			k.blade(Vector3.ZERO, Vector3(s * 0.95, 0.2, 0), 0.28, 0.04, Color("8b5fd0"))
			k.blade(Vector3.ZERO, Vector3(s * 0.7, -0.22, 0), 0.2, 0.035, Color("c77dff"))
			k.blade(Vector3.ZERO, Vector3(s * 0.45, -0.38, 0), 0.16, 0.03, Color("c77dff")))

func think(_player: PlayerController, dt: float) -> void:
	var goal := point_b if _to_b else point_a
	position = position.move_toward(goal, SPEED * dt)
	face(goal - position, dt, 6.0)
	if position.distance_squared_to(goal) < 0.01:
		_to_b = not _to_b
	var y := 1.4 - maxf(sin(clock * 2.4), 0.0) * 0.45
	_fly.position.y = y
	bottom = y - 0.5
	height = y + 0.5
	(get_child(get_child_count() - 1) as CollisionShape3D).position.y = y
	var flap := sin(clock * 16.0) * 0.6
	_wings[0].rotation.z = -flap
	_wings[1].rotation.z = flap

func on_reset() -> void:
	_to_b = true
