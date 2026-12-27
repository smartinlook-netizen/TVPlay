class_name Crusher
extends Node3D
## Stone stamp: waits high, shakes (warning), slams, rests, rises.

const WAIT := 1.6
const WARN := 0.9
const SLAM := 0.18
const HOLD := 0.8
const RISE := 1.1
const CYCLE := WAIT + WARN + SLAM + HOLD + RISE
const UP_Y := 3.6
const HALF := Vector3(1.3, 1.0, 1.3)

var phase := 0.0     # seconds into the cycle
var theme: Dictionary
var warning := false
var bottom := UP_Y   # height of the block's underside
var _t := 0.0
var _block: Node3D
var _body: StaticBody3D
var _marker: MeshInstance3D
var _slammed := false

func _ready() -> void:
	add_to_group("resettable")
	_block = Node3D.new()
	add_child(_block)
	var col: Color = theme.stone_dark
	Gp.part(_block, "crusher_" + col.to_html(), func(k: MeshKit):
		k.box(Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 2.6), col, Vector3.ZERO, col.lightened(0.15))
		k.box(Vector3(0, 0.15, 0), Vector3(2.75, 0.3, 2.75), col.darkened(0.3))
		k.box(Vector3(0, 1.85, 0), Vector3(2.75, 0.3, 2.75), col.darkened(0.3))
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.55, 1.4, 1.32), Vector3(0.75, 0.2, 0.12), col.darkened(0.55), Vector3(0, 0, s * 20))
		for i in 4:
			k.cone(Vector3(-0.6 + i * 0.4, 0.68, 1.33), 0.16, 0.28, Color("f1ead2"), Vector3(180 if i % 2 == 0 else 0, 0, 0), 4)
		k.tube(Vector3(0, 3.2, 0), 0.25, 0.25, 2.4, col.darkened(0.45), Vector3.ZERO, 8))
	Gp.part(_block, "crusher_eyes", func(k: MeshKit):
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.55, 1.12, 1.31), Vector3(0.24, 0.17, 0.08), Color("ffb020"), Vector3.ZERO, 10), true)
	_marker = Gp.part(self, "crusher_mark", func(k: MeshKit):
		k.box(Vector3(0, 0.02, 0), Vector3(2.6, 0.02, 2.6), Color("e8452f"))
		k.box(Vector3(0, 0.025, 0), Vector3(2.2, 0.02, 2.2), Color("3a2a2a")), true)
	_body = StaticBody3D.new()
	_body.collision_layer = 0
	_body.collision_mask = 0
	Gp.box_shape(_body, HALF * 2.0, Vector3(0, 1.0, 0))
	add_child(_body)
	reset()

func reset() -> void:
	_t = phase
	_slammed = false
	_body.collision_layer = 0
	_update()

func _update() -> void:
	var c := fmod(_t, CYCLE)
	warning = c >= WAIT and c < WAIT + WARN
	var x := 0.0
	if c < WAIT + WARN:
		bottom = UP_Y
		x = sin(_t * 60.0) * 0.08 if warning else 0.0
		_slammed = false
	elif c < WAIT + WARN + SLAM:
		bottom = UP_Y * (1.0 - (c - WAIT - WARN) / SLAM)
	elif c < CYCLE - RISE:
		bottom = 0.0
	else:
		bottom = UP_Y * smoothstep(0.0, 1.0, (c - (CYCLE - RISE)) / RISE)
	_block.position = Vector3(x, bottom, 0)
	_marker.visible = not warning or fmod(_t, 0.2) > 0.08

func _physics_process(dt: float) -> void:
	_t += dt
	_update()
	var p := Gp.player(self)
	var under: bool = p != null and Gp.in_box(p, global_position + Vector3(0, bottom + 1.0, 0), HALF - Vector3(0.1, 0, 0.1))
	if bottom <= 0.0:
		if not _slammed:
			_slammed = true
			if p and p.global_position.distance_to(global_position) < 25.0:
				AudioManager.play_at("boss_slam", get_parent(), global_position, 1.4)
				get_tree().call_group("camera_rig", "shake", 0.12)
				Fx.burst(get_parent(), global_position + Vector3(0, 0.2, 1.3), Color("d8ccb0"), 12, 4.0)
		# Solid while resting, never while the player is inside it.
		if not under:
			_body.collision_layer = PlayerController.LAYER_WORLD
	else:
		_body.collision_layer = 0
	if under and bottom < UP_Y - 0.5 and fmod(_t, CYCLE) < CYCLE - RISE:
		p.take_damage(global_position)
