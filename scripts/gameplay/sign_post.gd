class_name SignPost
extends Node3D
## Wooden board with a hint. {jump} and {spin} become the current button prompts.

var text := ""
var label: Label3D

func _ready() -> void:
	Gp.part(self, "sign", func(k: MeshKit):
		for x in [-1.3, 1.3]:
			k.tube(Vector3(x, 0.6, -0.05), 0.13, 0.11, 1.2, Color("7a4a28"), Vector3.ZERO, 8)
		k.box(Vector3(0, 1.95, -0.06), Vector3(3.7, 2.0, 0.14), Color("7a4a28"))
		k.box(Vector3(0, 1.95, 0.0), Vector3(3.46, 1.76, 0.08), Color("f4dfae")))
	label = Label3D.new()
	label.pixel_size = 0.006
	label.font_size = 58 if text.length() <= 60 else 46
	label.width = 540.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = Color("3a2313")
	label.outline_size = 6
	label.outline_modulate = Color("3a2313")
	label.position = Vector3(0, 1.95, 0.07)
	add_child(label)
	InputManager.device_changed.connect(_refresh)
	_refresh(0)

func _refresh(_device: int) -> void:
	label.text = text.replace("{jump}", InputManager.prompt("jump")).replace("{spin}", InputManager.prompt("spin"))
