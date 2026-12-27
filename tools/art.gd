extends SceneTree
## Clean key art from the levels (no HUD): scene out px,py,pz cam_offset look_offset yaw anim
var _f := 0
var a: PackedStringArray
var cam: Camera3D

func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))

func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	change_scene_to_file.call_deferred(a[0])

func _process(_d: float) -> bool:
	_f += 1
	var p: Node3D = get_first_node_in_group("player")
	if p == null:
		return false
	if _f == 6:
		var s := root.get_node("SettingsManager")
		s.get("_fps_label").get_parent().visible = false
		root.scaling_3d_scale = 1.0
		root.msaa_3d = Viewport.MSAA_4X
		p.global_position = _v(a[2])
		p.set_physics_process(false)
		p.model.rotation.y = deg_to_rad(float(a[5]))
		p.model.set_anim(int(a[6]))
		p.model.speed_ratio = 1.0
		p.get("_shadow").visible = false
		get_first_node_in_group("camera_rig").set_process(false)
		for c in current_scene.get_children():
			if c is CanvasLayer:
				c.visible = false
		cam = Camera3D.new()
		cam.fov = 48
		cam.far = 200
		current_scene.add_child(cam)
		cam.global_position = p.global_position + _v(a[3])
		cam.look_at(p.global_position + _v(a[4]))
		cam.current = true
	if _f >= 26:
		root.get_texture().get_image().save_jpg(a[1], 0.9)
		return true
	return false
