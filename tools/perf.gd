extends SceneTree
## Render cost along a level: scene profile(0-2) z,z,z,...
## Prints draw calls, primitives and script time; counts do not depend on this PC's GPU.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sm := root.get_node("SettingsManager")
	root.get_node("SaveManager").path = "user://perf_save.json"
	sm.set_value("profile", int(a[1]))
	change_scene_to_file(a[0])
	for i in 6:
		await process_frame
	var p: Node3D = get_first_node_in_group("player")
	for z in a[2].split(","):
		p.set_physics_process(false)
		p.global_position = Vector3(0, 1.5, float(z))
		get_first_node_in_group("camera_rig").snap()
		for i in 5:
			await process_frame
		var pt := 0.0
		var ft := 0.0
		for i in 5:
			await process_frame
			pt += Performance.get_monitor(Performance.TIME_PROCESS)
			ft += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		print("P%s z=%s draws=%d prims=%dk objs=%d nodes=%d physics=%.2fms video=%dMB" % [a[1], z,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), ft / 5 * 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	quit()
