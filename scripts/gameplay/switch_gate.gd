class_name SwitchGate
extends Node3D
## A floor plate (step on it or spin it) that lowers a gate for good.
## `position` is the gate's bottom centre.

var switch_offset := Vector3.ZERO
var width := 4.0
var height := 4.0
var theme: Dictionary
var open := false
var plate: SwitchPlate
var _gate: StaticBody3D

func _ready() -> void:
	_gate = StaticBody3D.new()
	_gate.collision_layer = PlayerController.LAYER_WORLD
	_gate.collision_mask = 0
	Gp.box_shape(_gate, Vector3(width, height, 0.6), Vector3(0, height / 2.0, 0))
	add_child(_gate)
	var w := width
	var h := height
	var col: Color = theme.stone_dark
	Gp.part(_gate, "gate_%s_%s_%s" % [w, h, col.to_html()], func(k: MeshKit):
		var n := maxi(2, int(w / 0.7))
		for i in n:
			var x := -w / 2.0 + (i + 0.5) * w / n
			k.tube(Vector3(x, h / 2.0, 0), 0.2, 0.2, h, col, Vector3.ZERO, 8)
			k.cone(Vector3(x, h + 0.15, 0), 0.2, 0.4, Color("e8a21a"), Vector3.ZERO, 6)
		for y in [0.35, h - 0.35]:
			k.box(Vector3(0, y, 0), Vector3(w, 0.35, 0.55), col.darkened(0.3)))
	Gp.part(_gate, "gate_lock", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(0.45, 0.45, 0.15), Color("ff5a4a"), Vector3.ZERO, 6), true, Vector3(0, minf(2.0, h - 0.5), 0.32))
	plate = SwitchPlate.new()
	plate.gate = self
	plate.position = switch_offset
	add_child(plate)

func activate() -> void:
	if open:
		return
	open = true
	plate.press()
	AudioManager.play("switch")
	AudioManager.play("gate")
	GameManager.toast.emit("A gate opened!")
	Fx.burst(get_parent(), global_position + Vector3.UP * 0.3, Color("d8ccb0"), 16, 4.0)
	var t := create_tween()
	t.tween_property(_gate, "position:y", -height - 0.5, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		_gate.collision_layer = 0
		_gate.hide())
