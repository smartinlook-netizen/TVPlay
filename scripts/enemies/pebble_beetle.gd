class_name PebbleBeetle
extends Patroller
## Round pebble-shelled beetle. Spin or stomp.

var _feet: Array[MeshInstance3D] = []
var _body: MeshInstance3D

func setup() -> void:
	radius = 0.65
	height = 0.95
	burst_color = Color("8a6cc9")
	_body = Gp.part(model, "beetle", func(k: MeshKit):
		k.ball(Vector3(0, 0.56, 0.1), Vector3(0.66, 0.46, 0.72), Color("6a4fb3"), Vector3.ZERO, 14, Color("9b7fe0"))
		for p in [Vector3(-0.3, 0.9, 0.25), Vector3(0.32, 0.88, 0.0), Vector3(0.05, 0.98, 0.4), Vector3(-0.1, 0.96, -0.1)]:
			k.ball(p, Vector3(0.2, 0.13, 0.2), Color("c9c2b0"), Vector3.ZERO, 7)
		k.ball(Vector3(0, 0.45, -0.55), Vector3(0.45, 0.36, 0.32), Color("ffb347"), Vector3.ZERO, 12)
		eyes(k, Vector3(0, 0.62, -0.8), 0.19, 0.16, 20.0, Color("3b2568"))
		for s in [-1.0, 1.0]:
			k.cone(Vector3(s * 0.16, 0.25, -0.88), 0.07, 0.3, Color("5a3a1a"), Vector3(-105, s * 25, 0), 6)
			k.tube(Vector3(s * 0.25, 1.0, -0.6), 0.03, 0.03, 0.4, Color("3b2568"), Vector3(-20, 0, -s * 30), 5)
			k.ball(Vector3(s * 0.36, 1.18, -0.68), Vector3.ONE * 0.08, Color("ffd23f"), Vector3.ZERO, 8))
	for i in 2:
		_feet.append(Gp.part(model, "beetle_feet%d" % i, func(k: MeshKit):
			for z in [-0.4, 0.05, 0.5]:
				var s := -1.0 if i == 0 else 1.0
				k.ball(Vector3(s * 0.6, 0.12, z), Vector3(0.18, 0.12, 0.16), Color("3b2568"), Vector3.ZERO, 7)))

func think(player: PlayerController, dt: float) -> void:
	super.think(player, dt)
	_body.position.y = absf(sin(clock * 9.0)) * 0.05
	_feet[0].position.z = sin(clock * 9.0) * 0.12
	_feet[1].position.z = -sin(clock * 9.0) * 0.12
