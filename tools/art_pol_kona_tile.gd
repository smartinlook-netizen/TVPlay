extends SceneTree
## Dashboard picture from the real game: out.png profile(0-2). Run with --fixed-fps 60.
func _initialize(): _run.call_deferred()
func _run():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sm = root.get_node("SettingsManager")
	sm.set_value("show_fps", false)
	sm.set_value("profile", int(a[1]))
	change_scene_to_file("res://scenes/pol_kona/pol_kona.tscn")
	for i in 5: await process_frame
	var g = current_scene
	g.demo()
	g._hud.visible = false
	g.set_process(false)
	var s = g.sim
	s.half[0].pos = Vector2(6.3, 5.0); s.half[1].pos = Vector2(3.1, 5.5)
	for i in 2:
		s.half[i].old = s.half[i].pos
		s.half[i].vel = Vector2(2.4, -0.3)
		s.half[i].yaw = -0.15
	for l in s.loot:
		if l.kind == "klobasy" and s.mouth == null:
			s.mouth = l; l.held = true
	var gd = s.guards[0]
	gd.pos = Vector2(-0.6, 5.2); gd.yaw = 1.2; gd.moving = true; gd.chase = 5.0; gd.sees = true
	s.suspicion = 1.0
	for i in 47:
		g._draw_world(1.0 / 60.0)
		await process_frame
	g.village.camera.look_at_from_position(Vector3(5.2, 3.0, 16.6), Vector3(3.6, 1.95, 4.0))
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
