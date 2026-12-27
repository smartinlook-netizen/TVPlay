extends SceneTree
## Screenshot helper:
## xvfb-run -a godot --path . -s tools/shot.gd -- res://scene.tscn out.png [frames] [player_x,y,z]

var _frames := 0
var _args: PackedStringArray
var _wait := 40

func _initialize() -> void:
	_args = OS.get_cmdline_user_args()
	if _args.size() > 2:
		_wait = int(_args[2])
	change_scene_to_file.call_deferred(_args[0])

func _process(_dt: float) -> bool:
	_frames += 1
	if _frames == 5 and _args.size() > 3:
		var v := _args[3].split(",")
		var p: Node3D = get_first_node_in_group("player")
		if p:
			p.global_position = Vector3(float(v[0]), float(v[1]), float(v[2]))
			get_first_node_in_group("camera_rig").snap()
	if _frames >= _wait:
		root.get_texture().get_image().save_png(_args[1])
		return true
	return false
