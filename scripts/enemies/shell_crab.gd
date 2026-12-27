class_name ShellCrab
extends Patroller
## Crystal-shelled crab: spinning just clinks off, only a stomp works.

var _claws: Array[MeshInstance3D] = []

func setup() -> void:
	radius = 0.75
	height = 0.95
	speed = 1.8
	burst_color = Color("43e8ff")
	Gp.part(model, "crab", func(k: MeshKit):
		k.ball(Vector3(0, 0.55, 0), Vector3(0.82, 0.42, 0.66), Color("2f7f9e"), Vector3.ZERO, 14, Color("58c7d6"))
		# Flat pale landing pad on top says "jump on me".
		k.tube(Vector3(0, 0.95, 0), 0.4, 0.34, 0.08, Color("fff0b8"), Vector3.ZERO, 14)
		for s in [-1.0, 1.0]:
			k.cone(Vector3(s * 0.66, 0.85, 0.15), 0.14, 0.45, Color("c77dff"), Vector3(0, 0, -s * 45), 5)
			k.cone(Vector3(s * 0.4, 0.72, 0.56), 0.13, 0.4, Color("43e8ff"), Vector3(50, 0, -s * 15), 5)
			k.tube(Vector3(s * 0.22, 0.82, -0.55), 0.06, 0.05, 0.34, Color("e86a4f"), Vector3.ZERO, 6)
			for z in [-0.25, 0.15, 0.5]:
				k.tube(Vector3(s * 0.86, 0.2, z), 0.05, 0.1, 0.5, Color("e86a4f"), Vector3(0, 0, s * 40), 6)
		eyes(k, Vector3(0, 1.02, -0.6), 0.22, 0.14)
		k.ball(Vector3(0, 0.4, -0.62), Vector3(0.3, 0.08, 0.1), Color("123744"), Vector3.ZERO, 8))
	for s in [-1.0, 1.0]:
		var claw := Gp.part(model, "crab_claw", func(k: MeshKit):
			k.ball(Vector3.ZERO, Vector3(0.28, 0.24, 0.3), Color("ff7b54"), Vector3.ZERO, 10)
			k.cone(Vector3(0.1, 0.12, -0.32), 0.12, 0.42, Color("ff9e6d"), Vector3(-80, 0, 0), 6)
			k.cone(Vector3(-0.1, -0.08, -0.3), 0.1, 0.34, Color("ff9e6d"), Vector3(-95, 0, 0), 6), false, Vector3(s * 0.8, 0.5, -0.55))
		_claws.append(claw)

func think(player: PlayerController, dt: float) -> void:
	super.think(player, dt)
	for i in 2:
		_claws[i].position.y = 0.5 + maxf(sin(clock * 5.0 + i * PI), 0.0) * 0.2

func on_spin_hit(player: Node) -> void:
	_deflect(player as PlayerController)

func player_touch(p: PlayerController) -> void:
	p.take_damage(global_position)

func _deflect(p: PlayerController) -> void:
	if pause > 0.3:
		return
	pause = 0.8
	var away := p.global_position - global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	p.velocity.x = away.x * 9.0
	p.velocity.z = away.z * 9.0
	AudioManager.play("switch", 1.8)
	Fx.burst(get_parent(), global_position + Vector3.UP * 0.6 + away * 0.6, Color.WHITE, 8, 4.0, 0.1)

## While shoving back from a deflected spin the crab cannot hurt.
func _contact(p: PlayerController, dt: float) -> void:
	if pause > 0.3 and p.velocity.y >= -0.5:
		return
	super._contact(p, dt)
