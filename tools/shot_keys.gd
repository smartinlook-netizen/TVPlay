extends SceneTree
## Screenshot after key presses: scene out key,key,... (right,left,up,down,enter)
var a: PackedStringArray

func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	_run.call_deferred()

func _run() -> void:
	await process_frame
	root.get_node("SettingsManager").get("_fps_label").get_parent().visible = false
	change_scene_to_file(a[0])
	for i in 8:
		await process_frame
	if a.size() > 2 and a[2] != "":
		for k in a[2].split(","):
			for down in [true, false]:
				var e := InputEventKey.new()
				e.keycode = OS.find_keycode_from_string(k.capitalize())
				e.pressed = down
				Input.parse_input_event(e)
				await process_frame
			await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(a[1])
	quit()
