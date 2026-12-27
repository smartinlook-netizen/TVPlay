extends Node3D
## Character sheet used for art review.
func _ready() -> void:
	var poses := [HeroModel.Anim.IDLE, HeroModel.Anim.IDLE, HeroModel.Anim.RUN, HeroModel.Anim.JUMP, HeroModel.Anim.SPIN]
	var yaws := [180.0, 130.0, 100.0, 210.0, 180.0]
	for i in poses.size():
		var h := HeroModel.new()
		h.position = Vector3(i * 1.9 - 3.8, 0, 0)
		add_child(h)
		h.rotation_degrees.y = yaws[i]
		h.set_anim(poses[i])
		h.speed_ratio = 1.0 if poses[i] == HeroModel.Anim.RUN else 0.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.3, 6.4)
	cam.rotation_degrees.x = -5
	cam.fov = 50
	add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 25, 0)
	add_child(l)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("7fd1e8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfe8ff")
	e.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
