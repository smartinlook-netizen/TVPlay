class_name Spikes
extends Node3D
## Spike bed. Timed ones hide, rattle their tips as a warning, then spring up.

const HIDDEN_TIME := 1.6
const WARN_TIME := 0.8
const UP_TIME := 1.2
const TIP := -0.52   # spike offset while only the tips show
const DOWN := -0.75

var width := 3.0
var length := 2.0
var timed := false
var phase := 0.0     # seconds; set on the returned node to stagger timed beds
var raised := true
var warning := false
var _spikes: Node3D
var _warn: MeshInstance3D
var _t := 0.0

func _ready() -> void:
	add_to_group("resettable")
	var w := width
	var l := length
	Gp.part(self, "spikebase_%s_%s" % [w, l], func(k: MeshKit):
		k.box(Vector3(0, 0.03, 0), Vector3(w, 0.06, l), Color("4a4652"))
		for x in [-1.0, 1.0]:
			k.box(Vector3(x * (w / 2.0 - 0.08), 0.06, 0), Vector3(0.16, 0.05, l), Color("e8a21a"))
		for z in [-1.0, 1.0]:
			k.box(Vector3(0, 0.062, z * (l / 2.0 - 0.08)), Vector3(w, 0.05, 0.16), Color("e8a21a")))
	_spikes = Node3D.new()
	add_child(_spikes)
	Gp.part(_spikes, "spikes_%s_%s" % [w, l], func(k: MeshKit):
		var nx := maxi(1, int((w - 0.2) / 0.55))
		var nz := maxi(1, int((l - 0.2) / 0.55))
		for ix in nx:
			for iz in nz:
				var at := Vector3(-w / 2.0 + 0.1 + (ix + 0.5) * (w - 0.2) / nx, 0.35, -l / 2.0 + 0.1 + (iz + 0.5) * (l - 0.2) / nz)
				k.cone(at, 0.17, 0.65, Color("dfe3ea"), Vector3.ZERO, 6)
				k.cone(at + Vector3(0, 0.22, 0), 0.07, 0.24, Color("ff5a4a"), Vector3.ZERO, 6))
	if timed:
		_warn = Gp.part(self, "spikewarn_%s_%s" % [w, l], func(k: MeshKit):
			k.box(Vector3(0, 0.07, 0), Vector3(w - 0.4, 0.02, l - 0.4), Color("ff4d3a")), true)
		reset()

func reset() -> void:
	if not timed:
		return
	_t = phase
	_apply(0.0)

func _apply(dt: float) -> void:
	var c := fmod(_t, HIDDEN_TIME + WARN_TIME + UP_TIME)
	warning = c >= HIDDEN_TIME and c < HIDDEN_TIME + WARN_TIME
	raised = c >= HIDDEN_TIME + WARN_TIME
	var goal := 0.0 if raised else (TIP if warning else DOWN)
	_spikes.position.y = goal if dt <= 0.0 else move_toward(_spikes.position.y, goal, 9.0 * dt)
	_spikes.position.x = sin(_t * 55.0) * 0.05 if warning else 0.0
	_spikes.visible = _spikes.position.y > DOWN + 0.02
	_warn.visible = warning and fmod(c, 0.2) > 0.08

func _physics_process(dt: float) -> void:
	if timed:
		_t += dt
		_apply(dt)
	if not raised:
		return
	var p := Gp.player(self)
	if p and Gp.in_box(p, global_position + Vector3(0, 0.3, 0), Vector3(width / 2.0 - 0.1, 0.3, length / 2.0 - 0.1)):
		p.take_damage(global_position)
