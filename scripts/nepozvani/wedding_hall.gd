class_name WeddingHall
extends Node3D
## The village hall: food on the left, drinks on the right, cake, gift table,
## stage with the band. One big mesh plus the things that get eaten.

const PLATES := 16

var camera: Camera3D
var lights: Array = []                 # sun and environment, for the guests' materials
var _shake := 0.0
var _home := Vector3(0, 9.0, 13.6)
var _food_mm: MultiMesh
var _drink_mm: MultiMesh
var _back := {}                        # [multimesh, index] -> seconds until served again

func _ready() -> void:
	var rich := SettingsManager.shadows_enabled()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a1d28")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe3cf")
	env.ambient_light_energy = 0.42 if rich else 0.55
	env.fog_density = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, 32, 0)
	sun.light_color = Color("ffe9c6")
	sun.light_energy = 0.42 if rich else 0.7
	sun.shadow_enabled = rich
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.add_to_group("sun")
	add_child(sun)
	lights = [sun, env, env.background_color, 1000.0]
	MeshKit.set_light(sun, env, env.background_color, 1000.0)
	_build()
	camera = Camera3D.new()
	camera.fov = 34.5
	camera.near = 2.0
	camera.far = 60.0
	camera.current = true
	add_child(camera)
	camera.look_at_from_position(_home, Vector3(0, 0.6, -0.9))

func shake(a: float) -> void:
	_shake = maxf(_shake, a)

func _process(dt: float) -> void:
	_shake = maxf(_shake - dt * 1.6, 0.0)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.35
	camera.v_offset = randf_range(-1, 1) * _shake * 0.35
	for key in _back.keys():
		_back[key] -= dt
		if _back[key] <= 0.0:
			_back.erase(key)
			_place(key[0], key[1], true)

## The plate or glass closest to a hungry guest disappears for a while.
func take(z: float, drink: bool) -> void:
	var mm := _drink_mm if drink else _food_mm
	var best := -1
	var near := 99.0
	for i in PLATES:
		if not _back.has([mm, i]) and absf(_slot(i) - z) < near:
			near = absf(_slot(i) - z)
			best = i
	if best >= 0:
		_back[[mm, best]] = 11.0
		_place(mm, best, false)

static func _slot(i: int) -> float:
	return -3.3 + i * 0.52

func _place(mm: MultiMesh, i: int, on: bool) -> void:
	var x := 6.72 if mm == _drink_mm else -6.72
	mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, i * 1.7, 0)).scaled(Vector3.ONE * (1.0 if on else 0.001)), Vector3(x, 0.95, _slot(i))))

func _served(k: MeshKit) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh()
	mm.instance_count = PLATES
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	return mm

func _food(k: MeshKit) -> void:
	k.skin(MeshKit.Tex.CLOTH, false, 1.3)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 7.3, 0.45, 0.6), Vector3(1.7, 0.9, 9.0), Color("f8f1e4"), Vector3.ZERO, Color("fffaf0"))
		k.box(Vector3(s * 7.3, 0.905, 0.6), Vector3(0.5, 0.02, 9.0), Color("d9455a") if s < 0 else Color("3f8f8a"))
	k.skin(MeshKit.Tex.PLAIN)
	for i in PLATES:                 # plates stay, the food on them goes
		k.tube(Vector3(-6.72, 0.93, _slot(i)), 0.16, 0.23, 0.05, Color.WHITE, Vector3.ZERO, 10)
	for i in 5:
		var z := -3.0 + i * 1.8
		k.tube(Vector3(-7.35, 0.98, z), 0.42, 0.5, 0.1, Color("dfe6ea"), Vector3.ZERO, 14)
		k.skin(MeshKit.Tex.DOUGH)
		for j in 5:
			k.ball(Vector3(-7.35 + cos(j * 1.26) * 0.24, 1.08 + 0.03 * (j % 2), z + sin(j * 1.26) * 0.24), Vector3(0.2, 0.06, 0.14), Color("d9932f").darkened(0.05 * (j % 2)), Vector3(0, j * 60, 0), 7)
		k.skin(MeshKit.Tex.PLAIN)
		var b := Vector3(7.4, 0.9, z - 0.3)
		for j in 3:
			var c: Color = [Color("2f7a4a"), Color("8a4a24"), Color("dfe9ee")][(i + j) % 3]
			var at := b + Vector3(0.25 * (j % 2), 0, j * 0.32)
			k.tube(at + Vector3(0, 0.23, 0), 0.11, 0.11, 0.46, c, Vector3.ZERO, 9)
			k.tube(at + Vector3(0, 0.55, 0), 0.05, 0.045, 0.24, c, Vector3.ZERO, 6)
	var f := MeshKit.new().skin(MeshKit.Tex.DOUGH)
	f.ball(Vector3(0, 0.05, 0), Vector3(0.18, 0.05, 0.13), Color("d9932f"), Vector3.ZERO, 8)
	f.ball(Vector3(0.1, 0.05, 0.1), Vector3(0.08, 0.055, 0.07), Color("f4e39a"), Vector3.ZERO, 6)
	_food_mm = _served(f)
	f = MeshKit.new()
	f.tube(Vector3(0, 0.1, 0), 0.055, 0.085, 0.22, Color("ffd66b"), Vector3.ZERO, 8)
	_drink_mm = _served(f)
	for i in PLATES:
		_place(_food_mm, i, true)
		_place(_drink_mm, i, true)

func _cake(k: MeshKit, at: Vector2) -> void:
	var c := Vector3(at.x, 0, at.y)
	k.skin(MeshKit.Tex.CLOTH)
	k.tube(c + Vector3(0, 0.45, 0), 0.95, 0.85, 0.9, Color("fdf8ee"), Vector3.ZERO, 22)
	k.skin(MeshKit.Tex.PLAIN)
	for t in 3:
		var r: float = [0.68, 0.48, 0.3][t]
		k.tube(c + Vector3(0, 1.1 + t * 0.4, 0), r, r, 0.42, Color("fff6f0"), Vector3.ZERO, 22)
		for i in 12:
			var a := TAU * i / 12
			k.ball(c + Vector3(cos(a) * r, 0.94 + t * 0.4, sin(a) * r), Vector3.ONE * 0.08, Color("ff8fa8"), Vector3.ZERO, 6)
	k.tube(c + Vector3(-0.08, 2.24, 0), 0.07, 0.05, 0.26, Color("2b2230"))
	k.cone(c + Vector3(0.09, 2.24, 0), 0.12, 0.28, Color.WHITE)
	for x in [-0.08, 0.09]:
		k.ball(c + Vector3(x, 2.42, 0), Vector3.ONE * 0.065, Color("f2b891"))

func _gifts(k: MeshKit, at: Vector2) -> void:
	var c := Vector3(at.x, 0, at.y)
	k.skin(MeshKit.Tex.CLOTH)
	k.tube(c + Vector3(0, 0.42, 0), 0.85, 0.8, 0.84, Color("7fb7c9"), Vector3.ZERO, 20)
	k.skin(MeshKit.Tex.PLAIN)
	for g in [[Vector3(-0.3, 1.02, -0.3), 0.4, Color("e36a8a"), Color("fff3d6")], [Vector3(0.32, 0.97, -0.25), 0.3, Color("62a84f"), Color("ffd34d")], [Vector3(-0.28, 1.36, -0.3), 0.26, Color("4d9bff"), Color.WHITE]]:
		k.box(c + g[0], Vector3.ONE * g[1], g[2], Vector3(0, 20, 0))
		k.box(c + g[0], Vector3(g[1] * 1.04, g[1] * 1.04, g[1] * 0.2), g[3], Vector3(0, 20, 0))
		k.ball(c + g[0] + Vector3(0, g[1] * 0.56, 0), Vector3(0.1, 0.06, 0.06), g[3], Vector3.ZERO, 6)
	for i in 5:                      # envelopes with money
		k.box(c + Vector3(-0.1 + i * 0.09, 0.87 + i * 0.022, 0.38), Vector3(0.36, 0.02, 0.24), Color("fff7e8").darkened(0.06 * (i % 2)), Vector3(0, i * 33, 0))
	k.ball(c + Vector3(0.26, 0.98, 0.38), Vector3(0.05, 0.02, 0.05), Color("d63c3c"), Vector3.ZERO, 6)

func _drums(k: MeshKit) -> void:
	k.tube(Vector3(0.0, 1.55, -5.5), 0.025, 0.025, 1.5, Color("cfd6de"))
	k.ball(Vector3(0.0, 2.36, -5.52), Vector3.ONE * 0.08, Color("2b2230"), Vector3.ZERO, 8)
	var d := Vector3(2.5, 0.8, -5.95)
	k.tube(d + Vector3(0, 0.5, 0), 0.5, 0.5, 0.45, Color("f2c14e"), Vector3(90, 0, 0), 20)
	k.tube(d + Vector3(0, 0.5, 0.03), 0.45, 0.45, 0.46, Color("fff6e8"), Vector3(90, 0, 0), 20)
	for s in [-1.0, 1.0]:
		k.tube(d + Vector3(s * 0.6, 0.85, -0.1), 0.26, 0.26, 0.28, Color("d63c3c"), Vector3(12, 0, 0), 14)
		k.tube(d + Vector3(s * 0.6, 0.99, -0.07), 0.25, 0.25, 0.03, Color("fff6e8"), Vector3(12, 0, 0), 14)
		k.tube(d + Vector3(s * 1.05, 1.45, -0.3), 0.36, 0.3, 0.03, Color("ffd34d"), Vector3(14, 0, s * 8), 14)
		k.tube(d + Vector3(s * 1.05, 0.7, -0.3), 0.02, 0.02, 1.4, Color("cfd6de"))

func _build() -> void:
	var k := MeshKit.new().skin(MeshKit.Tex.WOOD, false, 1.6)
	# Parquet in basket weave.
	for x in range(-11, 11):
		for z in range(-8, 10):
			for i in 3:
				var c := Color("c79a6b").darkened(0.03 * posmod(x * 5 + z * 3 + i * 7, 4))
				if (x + z) % 2:
					k.quad_up(Vector3(x + 0.5, 0, z + (i + 0.5) / 3.0), Vector2(0.985, 0.318), c)
				else:
					k.quad_up(Vector3(x + (i + 0.5) / 3.0, 0, z + 0.5), Vector2(0.318, 0.985), c)
	k.quad_up(Vector3(0, -0.02, 1), Vector2(24, 20), Color("a87f55"))
	# Back wall: panelling, plaster, stage.
	k.skin(MeshKit.Tex.DAMASK)
	k.box(Vector3(0, 5.2, -8.3), Vector3(24, 11.0, 0.3), Color("e9cf9f"))
	for s in [-1.0, 1.0]:
		k.skin(MeshKit.Tex.DAMASK)
		k.box(Vector3(s * 11.2, 5.2, 1), Vector3(0.3, 11.0, 20), Color("dfc08c"))
		k.skin(MeshKit.Tex.WOOD)
		k.box(Vector3(s * 11.0, 0.8, 1), Vector3(0.15, 1.6, 20), Color("8a5230"))
	for i in 24:
		k.box(Vector3(-11.5 + i, 0.8, -8.1), Vector3(0.94, 1.6, 0.14), Color("8f5532").darkened(0.06 * (i % 2)))
	k.box(Vector3(0, 1.64, -8.08), Vector3(24, 0.12, 0.2), Color("6d3f24"))
	# Stage with curtains.
	k.box(Vector3(0, 0.4, -6.7), Vector3(9.6, 0.8, 3.0), Color("7a4527"), Vector3.ZERO, Color("a9683a"))
	k.box(Vector3(0, 0.76, -5.17), Vector3(9.7, 0.1, 0.1), Color("f2c14e"))
	k.skin(MeshKit.Tex.FUR, true)
	for i in 34:
		k.tube(Vector3(-5.1 + i * 0.309, 2.9, -7.85), 0.2, 0.2, 4.4, Color("a3182f") if i % 2 else Color("8c1127"), Vector3.ZERO, 10)
	for s in [-1.0, 1.0]:
		k.skin(MeshKit.Tex.FUR, true)
		for i in 5:
			k.tube(Vector3(s * (5.0 + i * 0.27), 2.6, -5.9 - 0.1 * (i % 2)), 0.2, 0.17, 5.2, Color("c42440") if i % 2 else Color("ad1c36"), Vector3.ZERO, 10)
		k.skin(MeshKit.Tex.PLAIN)
		k.ball(Vector3(s * 5.55, 1.9, -5.7), Vector3(0.8, 0.12, 0.3), Color("f2c14e"), Vector3.ZERO, 12)
	k.skin(MeshKit.Tex.FUR, true)
	for i in 13:
		k.ball(Vector3(-5.4 + i * 0.9, 4.95, -5.8), Vector3(0.55, 0.45, 0.25), Color("c42440") if i % 2 else Color("ad1c36"), Vector3.ZERO, 12)
	k.skin(MeshKit.Tex.PLAIN)
	k.box(Vector3(0, 5.25, -5.8), Vector3(12.6, 0.4, 0.4), Color("f2c14e"))
	# Heart on the curtain.
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.3, 3.95, -7.45), Vector3(0.62, 0.42, 0.16), Color("fff1e3"), Vector3(0, 0, s * 45), 18)
	# Windows with evening sky.
	for x in [-8.6, 8.6]:
		k.box(Vector3(x, 3.4, -8.12), Vector3(2.5, 2.5, 0.12), Color("fff7e8"))
		k.box(Vector3(x, 3.4, -8.06), Vector3(2.2, 2.2, 0.1), Color("47508f"))
		k.box(Vector3(x, 3.4, -8.0), Vector3(0.1, 2.2, 0.1), Color("fff7e8"))
		k.box(Vector3(x, 3.4, -8.0), Vector3(2.2, 0.1, 0.1), Color("fff7e8"))
	_food(k)
	_cake(k, WeddingSim.CAKE_AT)
	_gifts(k, WeddingSim.GIFT_AT)
	_drums(k)
	add_child(k.instance())
	# Bunting and stage bulbs glow.
	k = MeshKit.new()
	var cols := [Color("ff6b5e"), Color("ffd34d"), Color("4fc3b0"), Color("fff3e0"), Color("ff9fc0")]
	for run in [[Vector3(-11, 5.6, -7.6), Vector3(-5.9, 5.2, -5.6)], [Vector3(5.9, 5.2, -5.6), Vector3(11, 5.6, -7.6)], [Vector3(-10.9, 4.4, -7.8), Vector3(-10.9, 4.4, 6)], [Vector3(10.9, 4.4, -7.8), Vector3(10.9, 4.4, 6)]]:
		var n := int(run[0].distance_to(run[1]) / 0.55)
		for i in n + 1:
			var t := float(i) / n
			var p: Vector3 = run[0].lerp(run[1], t) - Vector3(0, sin(t * PI) * 0.7, 0)
			k.cone(p, 0.2, 0.42, cols[i % 5], Vector3(180, 45, 0), 4)
	for i in 15:
		k.ball(Vector3(-4.9 + i * 0.7, 0.62, -5.12), Vector3.ONE * 0.085, Color("fff0b0"), Vector3.ZERO, 6)
	add_child(k.instance(true))
