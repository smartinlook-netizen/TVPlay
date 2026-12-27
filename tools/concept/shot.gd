extends SceneTree
## Renders a concept picture: mode out.png
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	root.get_node("SaveManager").path = "user://shot.json"
	var set: Node = root.get_node("SettingsManager")
	set.set_value("profile", 2)
	set.set_value("show_fps", false)
	root.msaa_3d = Viewport.MSAA_4X
	var scenes := {"hall": "hall", "slap": "hall", "yard": "farm", "hero": "farm"}
	var s: Node = load("res://tools/concept/%s.gd" % scenes.get(a[0], a[0])).new()
	if scenes.has(a[0]):
		s.mode = a[0]
	root.add_child(s)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(a[1])
	quit()
