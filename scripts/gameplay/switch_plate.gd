class_name SwitchPlate
extends Area3D
## The button of a SwitchGate.

var gate: SwitchGate
var _button: MeshInstance3D

func _ready() -> void:
	collision_layer = PlayerController.LAYER_HAZARD   # so the spin attack finds it
	collision_mask = PlayerController.LAYER_PLAYER
	Gp.box_shape(self, Vector3(1.6, 0.8, 1.6), Vector3(0, 0.4, 0))
	Gp.part(self, "plate_base", func(k: MeshKit):
		k.tube(Vector3(0, 0.05, 0), 1.0, 0.85, 0.1, Color("6d6878"), Vector3.ZERO, 14))
	_button = Gp.part(self, "plate_off", func(k: MeshKit):
		k.ball(Vector3(0, 0.12, 0), Vector3(0.65, 0.3, 0.65), Color("ff5a4a"), Vector3.ZERO, 14), true)
	body_entered.connect(func(b: Node3D):
		if b is PlayerController and not b.dead:
			gate.activate())

func on_spin_hit(_player: Node) -> void:
	gate.activate()

func press() -> void:
	_button.mesh = Gp.mesh("plate_on", func(k: MeshKit):
		k.ball(Vector3(0, 0.08, 0), Vector3(0.65, 0.12, 0.65), Color("6dff7a"), Vector3.ZERO, 14), true)
