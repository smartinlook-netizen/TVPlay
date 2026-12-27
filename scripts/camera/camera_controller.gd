class_name CameraController
extends Node3D
## Follows the player from behind. Needs no input; right stick peeks around.

const PITCH := 0.36          # radians looking down
const MAX_YAW_PEEK := 1.1

var target: PlayerController
var base_yaw := 0.0          # set by level camera zones
var base_pitch := PITCH
var extra_distance := 0.0
var camera: Camera3D
var _peek := Vector2.ZERO
var _yaw := 0.0
var _pitch := PITCH
var _dist := 7.5
var _focus := Vector3.ZERO
var _ground_y := 0.0
var _shake := 0.0

func _ready() -> void:
	add_to_group("camera_rig")
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.far = SettingsManager.view_distance()
	camera.current = true
	add_child(camera)

func shake(amount := 0.25) -> void:
	_shake = maxf(_shake, amount)

func snap() -> void:
	if target == null:
		return
	_focus = target.global_position
	_ground_y = _focus.y
	_yaw = base_yaw
	_pitch = base_pitch
	_dist = SettingsManager.camera_distance() + extra_distance
	_peek = Vector2.ZERO
	_place()

func _process(dt: float) -> void:
	if target == null:
		return
	var stick := InputManager.camera_vector()
	if SettingsManager.get_value("invert_camera_x"):
		stick.x = -stick.x
	_peek = _peek.lerp(Vector2(-stick.x * MAX_YAW_PEEK, stick.y * 0.35), 1.0 - exp(-4.0 * dt))
	_yaw = lerp_angle(_yaw, base_yaw + _peek.x, 1.0 - exp(-4.0 * dt))
	_pitch = lerpf(_pitch, clampf(base_pitch + _peek.y, 0.05, 1.2), 1.0 - exp(-4.0 * dt))
	_dist = lerpf(_dist, SettingsManager.camera_distance() + extra_distance, 1.0 - exp(-3.0 * dt))
	var p := target.global_position
	# Vertical: follow landings, ignore small hops so the view stays calm.
	if target.is_on_floor() or p.y < _ground_y:
		_ground_y = p.y
	elif p.y > _ground_y + 3.0:
		_ground_y = p.y - 3.0
	_focus.x = lerpf(_focus.x, p.x, 1.0 - exp(-9.0 * dt))
	_focus.z = lerpf(_focus.z, p.z, 1.0 - exp(-9.0 * dt))
	if not target.dead:
		_focus.y = lerpf(_focus.y, _ground_y, 1.0 - exp(-(12.0 if p.y < _focus.y else 5.0) * dt))
	_shake = maxf(_shake - dt, 0.0)
	_place()
	target.camera_yaw = _yaw

func _place() -> void:
	var look := _focus + Vector3.UP * 1.3
	var back := Basis(Vector3.UP, _yaw) * Vector3(0, sin(_pitch), cos(_pitch))
	var dist := _dist
	var q := PhysicsRayQueryParameters3D.create(look, look + back * (_dist + 0.4), PlayerController.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		dist = maxf(look.distance_to(hit.position) - 0.4, 2.5)
	var pos := look + back * dist
	if _shake > 0.0:
		pos += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake
	camera.global_position = pos
	camera.look_at(look + Vector3.UP * 0.1)
