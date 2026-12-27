extends SceneTree
## Buchty key art: out.jpg. Two buns mid-fight on the right, room for text on the left.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	root.get_node("SaveManager").path = "user://shot.json"
	root.get_node("SettingsManager").set_value("profile", 2)
	root.get_node("SettingsManager").set_value("show_fps", false)
	change_scene_to_file("res://scenes/buchty/buchty.tscn")
	for i in 4:
		await process_frame
	var g := current_scene
	g.bot_count = 3
	g._new_round(true)
	g.set_process(false)
	g._hud.visible = false
	var s: Variant = g.sim
	var at := [Vector3(0.75, 0, 0.7), Vector3(1.75, 0, 0.6), Vector3(0.3, 0, -2.2), Vector3(3.6, 0, -1.6)]
	var face := [Vector3(1, 0, 0.55), Vector3(-1, 0, 0.7), Vector3(0.6, 0, 1), Vector3(-0.3, 0, 1)]
	for t in 40:
		for b in s.buns:
			if t == 0:
				var d: Vector3 = at[b.id] - b.pos[0] * Vector3(1, 0, 1)
				for i in 7:
					b.pos[i] += d
			b.facing = face[b.id].normalized()
		if t == 35:
			s.buns[0].punch = 0.0
			s.buns[0].arm = 1
			s.buns[0].punch_hit = true
			s.hit(s.buns[1], Vector3(1, 0, 0.1), 2.2, 10.0, null)
		s.step(1.0 / 60.0)
	g.kitchen.set_process(false)
	g.kitchen.camera.fov = 34.0
	g.kitchen.camera.look_at_from_position(Vector3(0.3, 3.9, 6.6), Vector3(0.45, 0.3, 0.0))
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
