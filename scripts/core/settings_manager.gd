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

var _fps_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(apply_graphics)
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
	return profile() != Profile.LOW

func camera_distance() -> float:
	return [6.0, 7.5, 9.5][clampi(get_value("camera_distance"), 0, 2)]

func apply_graphics() -> void:
	var p := profile()
	var root := get_tree().root
	var target_h: float = [600.0, 720.0, 1080.0][p]
	var h := maxf(root.size.y, 1.0)
	root.scaling_3d_scale = clampf(target_h / h, 0.4, 1.0)
	root.msaa_3d = Viewport.MSAA_2X if p == Profile.HIGH else Viewport.MSAA_DISABLED
	Engine.max_fps = [30, 60, 60][p]
	RenderingServer.directional_shadow_atlas_set_size([512, 1024, 2048][p], true)
	get_tree().call_group("sun", "set", "shadow_enabled", shadows_enabled())

func _process(_dt: float) -> void:
	var on: bool = get_value("show_fps") and GameManager.running
	_fps_label.visible = on
	if on:
		_fps_label.text = "%d FPS  %d MB" % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)]
