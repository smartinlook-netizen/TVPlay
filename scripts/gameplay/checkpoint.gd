class_name Checkpoint
extends Node3D
## Totem with a banner; touching it moves the respawn point here.

var active := false
var _flag: Node3D
var _gem: MeshInstance3D

func _ready() -> void:
	Gp.part(self, "cp_post", func(k: MeshKit):
		k.tube(Vector3(1.3, 0.15, 0), 0.45, 0.38, 0.3, Color("8c8674"), Vector3.ZERO, 10)
		k.tube(Vector3(1.3, 1.5, 0), 0.13, 0.1, 2.7, Color("8f5c34"), Vector3.ZERO, 8)
		k.ball(Vector3(1.3, 2.95, 0), Vector3(0.2, 0.2, 0.2), Color("ffd23f"), Vector3.ZERO, 8))
	_flag = Node3D.new()
	_flag.position = Vector3(1.25, 1.45, 0)
	add_child(_flag)
	Gp.part(_flag, "cp_flag_off", func(k: MeshKit):
		k.box(Vector3(-0.55, 0, 0), Vector3(1.0, 0.65, 0.06), Color("8d93a1")))
	_gem = Gp.part(self, "cp_gem_off", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.16, 0.22, 0.16), Color("666a75"), Vector3.ZERO, 6), false, Vector3(1.3, 3.3, 0))
	var a := Gp.trigger(self, Vector3(4.0, 3.0, 1.4), Vector3(0, 1.5, 0))
	a.body_entered.connect(_on_body)

func _on_body(body: Node3D) -> void:
	if active or not body is PlayerController or body.dead:
		return
	activate()

func activate() -> void:
	active = true
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.1))
	GameManager.toast.emit("Checkpoint!")
	AudioManager.play("checkpoint")
	(_flag.get_child(0) as MeshInstance3D).mesh = Gp.mesh("cp_flag_on", func(k: MeshKit):
		k.box(Vector3(-0.55, 0, 0), Vector3(1.0, 0.65, 0.06), Color("14c4b0"))
		k.ball(Vector3(-0.55, 0, 0.04), Vector3(0.2, 0.2, 0.04), Color("ffd23f"), Vector3.ZERO, 10)
		k.ball(Vector3(-0.55, 0, -0.04), Vector3(0.2, 0.2, 0.04), Color("ffd23f"), Vector3.ZERO, 10))
	_gem.mesh = Gp.mesh("cp_gem_on", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.22, 0.3, 0.22), Color("7dfff0"), Vector3.ZERO, 6), true)
	_flag.position.y = 1.0
	var t := create_tween()
	t.tween_property(_flag, "position:y", 2.4, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(get_parent(), _gem.global_position, Color("7dfff0"), 20, 5.0, 0.16, 6.0)
