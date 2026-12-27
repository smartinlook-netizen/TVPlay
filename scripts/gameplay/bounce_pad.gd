class_name BouncePad
extends Node3D
## Springy drum-shroom. Walking or dropping onto it launches the player ~4.3 u.

const SPEED := 16.0
var _top: Node3D

func _ready() -> void:
	Gp.part(self, "pad_base", func(k: MeshKit):
		k.tube(Vector3(0, 0.08, 0), 0.75, 0.6, 0.16, Color("7a4a28"), Vector3.ZERO, 14))
	_top = Node3D.new()
	add_child(_top)
	Gp.part(_top, "pad_top", func(k: MeshKit):
		k.ball(Vector3(0, 0.22, 0), Vector3(1.0, 0.2, 1.0), Color("ff5d8f"), Vector3.ZERO, 18)
		for i in 6:
			var a := TAU * i / 6.0
			k.ball(Vector3(cos(a) * 0.62, 0.37, sin(a) * 0.62), Vector3(0.14, 0.05, 0.14), Color.WHITE, Vector3.ZERO, 8)
		k.ball(Vector3(0, 0.41, 0), Vector3(0.24, 0.05, 0.24), Color("ffe66d"), Vector3.ZERO, 10))
	# Pulsing-bright arrows mark it as a launcher.
	Gp.part(_top, "pad_glow", func(k: MeshKit):
		for i in 4:
			var a := TAU * i / 4.0 + PI / 4.0
			k.cone(Vector3(cos(a) * 0.5, 0.62, sin(a) * 0.5), 0.13, 0.28, Color("fff06a"), Vector3.ZERO, 4), true)

func _physics_process(_dt: float) -> void:
	var p := Gp.player(self)
	if p == null or p.dead or p.velocity.y > 1.0:
		return
	var rel := p.global_position - global_position
	if Vector2(rel.x, rel.z).length() < 1.1 and rel.y > -0.3 and rel.y < 0.5:
		p.bounce(SPEED)
		AudioManager.play("bounce")
		var t := create_tween()
		t.tween_property(_top, "scale", Vector3(1.2, 0.45, 1.2), 0.07)
		t.tween_property(_top, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
