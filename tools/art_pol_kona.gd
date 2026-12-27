extends SceneTree
## Pictures from the real game: folder profile(0-2) [hud] [plain = no textures]. Run with --fixed-fps 60; the waits are not drawn.
func _initialize(): _run.call_deferred()
func _run():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sm = root.get_node("SettingsManager")
	sm.set_value("show_fps", false)
	sm.set_value("profile", int(a[1]))
	sm.set_value("textures", not "plain" in a)
	change_scene_to_file("res://scenes/pol_kona/pol_kona.tscn")
	for i in 5: await process_frame
	var g = current_scene
	seed(5)
	g.demo()
	g._hud.visible = "hud" in a
	var n := 0
	for at in [Vector2(-24, 0.6), Vector2(-9, 1.5), Vector2(5, 2.6), Vector2(24, -2.4), Vector2(22, 8.4), Vector2(-21, 10.6), Vector2(3, 10)]:
		g.sim._place(at)
		g.sim.bot = [false, false]
		if n == 1:
			g.sim.mouth = g.sim.loot[0]; g.sim.mouth.held = true
		if n == 5: g.sim.down = 9.0
		g.sim.half[0].move = Vector2(1, -0.25) if n != 5 else Vector2.ZERO
		g.sim.half[1].move = Vector2(0.1, 0.2) if n != 5 else Vector2.ZERO
		RenderingServer.render_loop_enabled = false
		g.village.follow(at, Vector2.ZERO, 9.0)
		for i in 38: await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4: await process_frame
		root.get_texture().get_image().save_png(a[0] + "/pk%d.png" % n)
		print("place ", n, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		n += 1
		g.sim.mouth = null
	quit()
