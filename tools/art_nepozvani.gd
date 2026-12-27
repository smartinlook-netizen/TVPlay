extends SceneTree
## Dashboard picture from the real game, HUD hidden: out.png profile(0-2). Run with --fixed-fps 60; the waits are not drawn.
func _initialize(): _run.call_deferred()
func _run():
	await process_frame
	var sm = root.get_node("SettingsManager")
	sm.set_value("show_fps", false); sm.set_value("profile", int(OS.get_cmdline_user_args()[1]))
	change_scene_to_file("res://scenes/nepozvani/nepozvani.tscn")
	for i in 5: await process_frame
	var g = current_scene
	g.demo(); g._hud.visible = false
	RenderingServer.render_loop_enabled = false
	for i in 300: await process_frame
	g.sim.next_call = 0.0; g.sim._last_call = 2
	for i in 150: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
