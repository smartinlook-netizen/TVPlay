extends Node
## User settings and graphics profiles. Values persist through SaveManager.

signal changed

enum Profile { LOW, STANDARD, HIGH }
const PROFILE_NAMES := ["Low", "Standard", "High"]
const CAMERA_NAMES := ["Near", "Normal", "Far"]

const DEFAULTS := {
	"music_volume": 0.7,
	"sfx_volume": 0.9,
	"profile": 1,
	"camera_distance": 1,
	"vibration": true,
	"show_fps": true,   # test demo: frame rate visible while tuning graphics
	"invert_camera_x": false,
	"swap_jump_spin": false,
}

const AUTO_STEPS := [1.0, 0.83, 0.67, 0.55]

var _fps_label: Label
var _auto_step := 0
var _auto_time := 0.0
var _auto_frames := 0
var _auto_first_fps := 0.0
var _auto_done := false
var _tuned_profile := -1
var _surface := 0
var forced_lines := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_apply_scale)
	var layer := CanvasLayer.new()
	layer.layer = 100
	_fps_label = Label.new()
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fps_label.offset_right = -64
	_fps_label.offset_bottom = -36
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_fps_label)
	add_child(layer)
	apply_graphics()

func get_value(key: String) -> Variant:
	var v: Variant = SaveManager.data.settings.get(key, DEFAULTS[key])
	# JSON turns ints into floats.
	return int(v) if typeof(DEFAULTS[key]) == TYPE_INT else v

func set_value(key: String, v: Variant) -> void:
	SaveManager.data.settings[key] = v
	SaveManager.save_game()
	if key == "profile":
		apply_graphics()
	changed.emit()

func profile() -> Profile:
	return clampi(get_value("profile"), 0, 2) as Profile

func particle_scale() -> float:
	return [0.35, 0.7, 1.0][profile()]

func shadows_enabled() -> bool:
	return profile() == Profile.HIGH

## How far the world is drawn; it melts into the horizon colour before that.
func view_distance() -> float:
	return [62.0, 78.0, 160.0][profile()]

func camera_distance() -> float:
	return [6.0, 7.5, 9.5][clampi(get_value("camera_distance"), 0, 2)]

func apply_graphics() -> void:
	var p := profile()
	var root := get_tree().root
	MeshKit.set_rich(p == Profile.HIGH)
	MeshKit.detail = [0.5, 0.65, 1.0][p]
	if p != _tuned_profile:
		_tuned_profile = p
		_auto_step = 0
		_auto_done = false
		Engine.max_fps = 60
	_apply_scale()
	root.msaa_3d = Viewport.MSAA_2X if p == Profile.HIGH else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([512, 1024, 2048][p], true)
	get_tree().call_group("sun", "set", "shadow_enabled", shadows_enabled())

## 3D lines wanted now. The whole picture is drawn with at least 540 lines so
## that text stays readable; below that only the 3D part shrinks further.
func _apply_scale() -> void:
	var lines: float = forced_lines if forced_lines > 0.0 else [540.0, 720.0, 1080.0][profile()] * AUTO_STEPS[_auto_step]
	_set_surface(int(maxf(lines, 540.0)))
	var root := get_tree().root
	var k := clampf(lines / maxf(root.size.y, 1.0), 0.2, 1.0)
	root.scaling_3d_scale = 1.0 if k > 0.97 else k

func _set_surface(lines: int) -> void:
	if lines == _surface or not Engine.has_singleton("AndroidRuntime"):
		return
	_surface = lines
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity:
		activity.setRenderHeight(lines)

## Used by the performance test; 0 returns to normal.
func force_lines(lines: float) -> void:
	forced_lines = lines
	_apply_scale()

## Lowers the resolution step by step while the TV cannot keep up. If that does
## not help, the processor is the limit and the sharp picture comes back.
func _auto_tune(dt: float) -> void:
	if _auto_done or forced_lines > 0.0 or not GameManager.running or get_tree().paused or DisplayServer.get_name() == "headless":
		_auto_time = -2.0      # let loading settle first
		_auto_frames = 0
		return
	_auto_time += dt
	if _auto_time < 0.0:
		return
	_auto_frames += 1
	if _auto_time < 1.5:
		return
	var fps := _auto_frames / _auto_time
	_auto_time = -0.3
	_auto_frames = 0
	if fps >= 54.0:
		return
	if _auto_step == 0:
		_auto_first_fps = fps
	if _auto_step < AUTO_STEPS.size() - 1:
		_auto_step += 1
	else:
		_auto_done = true
		if fps < _auto_first_fps * 1.12:
			_auto_step = 0
	_apply_scale()

func _process(dt: float) -> void:
	_auto_tune(dt)
	var on: bool = get_value("show_fps") and GameManager.running
	_fps_label.visible = on
	if on:
		var root := get_tree().root
		_fps_label.text = "%d FPS   %s %dp   CPU %.0f ms   logic %.0f ms\n%s" % [Engine.get_frames_per_second(), PROFILE_NAMES[profile()], int(root.size.y * root.scaling_3d_scale),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_video_adapter_name()]
