class_name Kitchen
extends Node3D
## The arena: a kitchen table seen from above, and the rolling pin.

var pin: MeshInstance3D
var lane: MeshInstance3D
var camera: Camera3D
var _shake := 0.0
var _home := Vector3(0, 13.1, 8.6)

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1f5a63")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0e0")
	env.ambient_light_energy = 0.42 if SettingsManager.shadows_enabled() else 0.55
	env.fog_light_color = Color("1f5a63")
	env.fog_density = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 38, 0)
	sun.light_color = Color("fff3da")
	sun.light_energy = 0.4 if SettingsManager.shadows_enabled() else 0.75
	sun.shadow_enabled = SettingsManager.shadows_enabled()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.add_to_group("sun")
	add_child(sun)
	MeshKit.set_light(sun, env, env.background_color, 1000.0)

	var hx := BuchtySim.HALF.x
	var hz := BuchtySim.HALF.y
	var k := MeshKit.new().skin(MeshKit.Tex.CERAMIC)
	# Tiled floor far below.
	for x in range(-9, 10):
		for z in range(-7, 7):
			k.quad_up(Vector3(x * 2.4, -7.0, z * 2.4), Vector2(2.4, 2.4), Color("2b7480") if (x + z) % 2 else Color("256773"))
	# Table: apron, legs, planks, lighter rim.
	k.skin(MeshKit.Tex.WOOD, false, 2.0)
	k.box(Vector3(0, -0.5, 0), Vector3(hx * 2 - 0.3, 0.7, hz * 2 - 0.3), Color("9c5a30"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box(Vector3(sx * (hx - 0.6), -4.0, sz * (hz - 0.6)), Vector3(0.6, 6.5, 0.6), Color("8a4d28"))
	k.skin(MeshKit.Tex.WOOD, false, 3.4)           # one board of the picture per plank
	for i in 6:
		var w := hz * 2 / 6.0
		k.box(Vector3(0, -0.13, -hz + (i + 0.5) * w), Vector3(hx * 2, 0.26, w - 0.05), Color("e2a868").darkened([0.0, 0.05, 0.02, 0.07, 0.01, 0.04][i]))
	# Checked runner across the middle.
	k.skin(MeshKit.Tex.CLOTH, false, 1.4)
	for x in 6:
		for z in 12:
			k.quad_up(Vector3((x - 2.5) * 0.64, 0.004, (z - 5.5) * hz * 2 / 12.0), Vector2(0.64, hz * 2 / 12.0), Color("f7ecdc") if (x + z) % 2 else Color("e8705f"))
	# Cup of tea.
	var c: Vector2 = BuchtySim.CUPS[0][0]
	var at := Vector3(c.x, 0, c.y)
	k.skin(MeshKit.Tex.PLAIN)
	k.tube(at + Vector3(0, 0.05, 0), 0.98, 1.05, 0.1, Color("f4f1ea"), Vector3.ZERO, 26)
	k.lathe(Transform3D(Basis.IDENTITY, at), PackedVector2Array([Vector2(0.42, 0.08), Vector2(0.62, 0.3), Vector2(0.74, 1.0), Vector2(0.66, 1.0), Vector2(0.6, 0.82)]), Color("3aa6a0"), 24)
	k.tube(at + Vector3(0, 0.8, 0), 0.62, 0.62, 0.06, Color("b5622a"), Vector3.ZERO, 22)
	for i in 5:
		var a := deg_to_rad(-60 + i * 30)
		k.ball(at + Vector3(-0.72 - cos(a) * 0.26, 0.55 + sin(a) * 0.26, 0), Vector3.ONE * 0.09, Color("3aa6a0"), Vector3.ZERO, 8)
	# Jam jar.
	c = BuchtySim.CUPS[1][0]
	at = Vector3(c.x, 0, c.y)
	k.tube(at + Vector3(0, 0.36, 0), 0.6, 0.6, 0.72, Color("c2263f"), Vector3.ZERO, 22)
	k.skin(MeshKit.Tex.CLOTH)
	k.tube(at + Vector3(0, 0.4, 0), 0.615, 0.615, 0.34, Color("fbf3e2"), Vector3.ZERO, 22)
	k.skin(MeshKit.Tex.PLAIN)
	k.tube(at + Vector3(0, 0.82, 0), 0.64, 0.6, 0.2, Color("f2c14e"), Vector3.ZERO, 22)
	add_child(k.instance())

	k = MeshKit.new().skin(MeshKit.Tex.WOOD, true)
	k.tube(Vector3.ZERO, 0.48, 0.48, 1.0, Color("f0cf9c"), Vector3(90, 0, 0), 20)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0, 0, s * 0.56), 0.2, 0.2, 0.18, Color("d8392f"), Vector3(90, 0, 0), 12)
	for i in 3:
		k.box(Vector3(cos(i * TAU / 3) * 0.45, sin(i * TAU / 3) * 0.45, 0), Vector3(0.12, 0.12, 0.8), Color("dcb27a"), Vector3(0, 0, i * 120))
	pin = k.instance()
	pin.visible = false
	add_child(pin)
	# Warning: the half that is about to be flattened.
	k = MeshKit.new()
	for i in 11:
		k.box(Vector3(i - 5.0, 0, 0), Vector3(0.42, 0.012, 1.0), Color("e0362c"), Vector3(0, 0, 0))
	lane = k.instance(true)
	lane.visible = false
	add_child(lane)

	camera = Camera3D.new()
	camera.fov = 31.0
	camera.near = 2.0
	camera.far = 60.0
	camera.current = true
	add_child(camera)
	camera.look_at_from_position(_home, Vector3(0, 0, 0.35))

func shake(a: float) -> void:
	_shake = maxf(_shake, a)

func _process(dt: float) -> void:
	_shake = maxf(_shake - dt * 1.6, 0.0)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.35
	camera.v_offset = randf_range(-1, 1) * _shake * 0.35

func show_pin(sim: BuchtySim) -> void:
	var hz := BuchtySim.HALF.y
	var full := sim.pin_lane == 0
	var z := 0.0 if full else sim.pin_lane * hz / 2.0
	lane.visible = sim.pin_warn > 0.0 and fmod(sim.pin_warn, 0.3) > 0.1
	lane.position = Vector3(0, 0.02, z)
	lane.scale = Vector3(1, 1, (hz * 2.0 if full else hz) - 0.2)
	pin.visible = sim.pin_active
	pin.position = Vector3(sim.pin_x, 0.48, z)
	pin.rotation.z = -sim.pin_x / 0.48
	pin.scale = Vector3(1, 1, hz * 2.0 if full else hz)
