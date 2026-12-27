extends SceneTree
## Buchty screenshots with four bots: out_prefix second,second,... [bots] [hud 0/1]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	seed(7)
	root.get_node("SaveManager").path = "user://shot.json"
	root.get_node("SettingsManager").set_value("show_fps", false)
	change_scene_to_file("res://scenes/buchty/buchty.tscn")
	for i in 4:
		await process_frame
	var g := current_scene
	g.bot_count = int(a[2]) if a.size() > 2 else 3
	g._new_round(true)
	g._refresh_lobby()
	var n := 0
	# Rendering is off while waiting; needs --fixed-fps 60.
	for t in a[1].split(","):
		var stop := float(t)
		if stop > 0.0 and g.state == 0:
			g._start_match()
			g._bots[0] = load("res://scripts/buchty/buchty_bot.gd").new(3, 0.7)
			g.players[0] = 99     # a missing pad is played by the computer
		RenderingServer.render_loop_enabled = false
		while g.state != 0 and (g.state == 1 or g.sim.time < stop) and g.state < 3:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await process_frame
		g._hud.visible = a.size() < 4 or a[3] == "1"
		await process_frame
		root.get_texture().get_image().save_png("%s%d.png" % [a[0], n])
		n += 1
	quit()
