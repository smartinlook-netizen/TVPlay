extends Node3D
## Concept for "Nepozvani": a wedding in a village hall. mode = "hall" or "slap".
## xvfb-run godot --path . --resolution 1920x1080 -s tools/concept/shot.gd -- hall out.png

const Guest := preload("res://tools/concept/guest.gd")
const SUITS := ["39517e", "6b4a35", "4b5d44", "7a3340", "55506e", "3d6a70"]
const DRESSES := ["e36a8a", "4fa3a5", "e8a23a", "8f6fc0", "d9553f", "6aa84f"]
const TIES := ["d63c3c", "f2b632", "2f8f7f", "e07b2d"]
const HAIRS := ["5b3a29", "8c8791", "2e2320", "b06a34", "d9d4d0"]
const SKINS := ["f2b891", "eaa77e", "f7c7a3", "d99a72"]

var mode := "hall"
var cam: Camera3D

func guest(at: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var g := Guest.new()
	g.o = o
	g.position = at
	g.rotation_degrees.y = yaw
	add_child(g)
	return g

func someone(i: int, extra := {}) -> Dictionary:
	var teta := i % 2 == 1
	var d := {"teta": teta, "skin": Color(SKINS[(i * 7) % 4]), "cloth": Color((DRESSES if teta else SUITS)[(i / 2) % 6]),
		"accent": Color(TIES[(i * 3 + i / 4) % 4]), "hair": Color(HAIRS[(i * 3) % 5]),
		"hair_style": ["perm", "perm", "bun"][i % 3] if teta else ["ring", "slick", "ring", "bald"][(i / 2) % 4], "stache": not teta and i % 3 != 1}
	d.merge(extra, true)
	return d

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a1d28")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe3cf")
	env.ambient_light_energy = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, 32, 0)
	sun.light_color = Color("ffe6bd")
	sun.light_energy = 0.42
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 1.4
	add_child(sun)
	MeshKit.set_light(sun, env, env.background_color, 1000.0)
	for l in [[Vector3(-3.5, 4.0, -5.0), Color("ff5fa2")], [Vector3(3.5, 4.0, -5.0), Color("5fa8ff")], [Vector3(0, 4.6, 0.5), Color("ffd98a")]]:
		var om := OmniLight3D.new()
		om.position = l[0]
		om.light_color = l[1]
		om.light_energy = 0.3
		om.omni_range = 7.5
		add_child(om)
	_hall()
	cam = Camera3D.new()
	cam.current = true
	add_child(cam)
	if mode == "slap":
		_slap()
	else:
		_party()

func _hall() -> void:
	var k := MeshKit.new()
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
	k.box(Vector3(0, 5.2, -8.3), Vector3(24, 11.0, 0.3), Color("e9cf9f"))
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 11.2, 5.2, 1), Vector3(0.3, 11.0, 20), Color("dfc08c"))
		k.box(Vector3(s * 11.0, 0.8, 1), Vector3(0.15, 1.6, 20), Color("8a5230"))
	for i in 24:
		k.box(Vector3(-11.5 + i, 0.8, -8.1), Vector3(0.94, 1.6, 0.14), Color("8f5532").darkened(0.06 * (i % 2)))
	k.box(Vector3(0, 1.64, -8.08), Vector3(24, 0.12, 0.2), Color("6d3f24"))
	# Stage with curtains.
	k.box(Vector3(0, 0.4, -6.7), Vector3(9.6, 0.8, 3.0), Color("7a4527"), Vector3.ZERO, Color("a9683a"))
	k.box(Vector3(0, 0.76, -5.17), Vector3(9.7, 0.1, 0.1), Color("f2c14e"))
	for i in 34:
		k.tube(Vector3(-5.1 + i * 0.309, 2.9, -7.85), 0.2, 0.2, 4.4, Color("a3182f") if i % 2 else Color("8c1127"), Vector3.ZERO, 10)
	for s in [-1.0, 1.0]:
		for i in 5:
			k.tube(Vector3(s * (5.0 + i * 0.27), 2.6, -5.9 - 0.1 * (i % 2)), 0.2, 0.17, 5.2, Color("c42440") if i % 2 else Color("ad1c36"), Vector3.ZERO, 10)
		k.ball(Vector3(s * 5.55, 1.9, -5.7), Vector3(0.8, 0.12, 0.3), Color("f2c14e"), Vector3.ZERO, 12)
	for i in 13:
		k.ball(Vector3(-5.4 + i * 0.9, 4.95, -5.8), Vector3(0.55, 0.45, 0.25), Color("c42440") if i % 2 else Color("ad1c36"), Vector3.ZERO, 12)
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
	# Tables on both sides.
	for s in [-1.0, 1.0]:
		_table(k, Vector3(s * 7.7, 0, 0.2), 9.4, int(s) + 3)
	# Cake.
	var c := Vector3(-4.4, 0, -3.5)
	k.tube(c + Vector3(0, 0.45, 0), 0.95, 0.85, 0.9, Color("fdf8ee"), Vector3.ZERO, 26)
	for t in 3:
		var r: float = [0.68, 0.48, 0.3][t]
		k.tube(c + Vector3(0, 1.1 + t * 0.4, 0), r, r, 0.42, Color("fff6f0"), Vector3.ZERO, 26)
		for i in 14:
			var a := TAU * i / 14
			k.ball(c + Vector3(cos(a) * r, 0.94 + t * 0.4, sin(a) * r), Vector3.ONE * 0.08, Color("ff8fa8"), Vector3.ZERO, 8)
	k.tube(c + Vector3(-0.08, 2.24, 0), 0.07, 0.05, 0.26, Color("2b2230"))
	k.cone(c + Vector3(0.09, 2.24, 0), 0.12, 0.28, Color.WHITE)
	for x in [-0.08, 0.09]:
		k.ball(c + Vector3(x, 2.42, 0), Vector3.ONE * 0.065, Color("f2b891"))
	add_child(k.instance())
	# Bunting and bulbs glow.
	k = MeshKit.new()
	var cols := [Color("ff6b5e"), Color("ffd34d"), Color("4fc3b0"), Color("fff3e0"), Color("ff9fc0")]
	for run in [[Vector3(-11, 5.6, -7.6), Vector3(-5.9, 5.2, -5.6)], [Vector3(5.9, 5.2, -5.6), Vector3(11, 5.6, -7.6)], [Vector3(-10.9, 4.4, -7.8), Vector3(-10.9, 4.4, 6)], [Vector3(10.9, 4.4, -7.8), Vector3(10.9, 4.4, 6)]]:
		var n := int(run[0].distance_to(run[1]) / 0.55)
		for i in n + 1:
			var t := float(i) / n
			var p: Vector3 = run[0].lerp(run[1], t) - Vector3(0, sin(t * PI) * 0.7, 0)
			k.cone(p, 0.2, 0.42, cols[i % 5], Vector3(180, 45, 0), 4)
	for i in 15:
		k.ball(Vector3(-4.9 + i * 0.7, 0.62, -5.12), Vector3.ONE * 0.085, Color("fff0b0"), Vector3.ZERO, 8)
	add_child(k.instance(true))

func _table(k: MeshKit, at: Vector3, length: float, seed_n: int) -> void:
	k.box(at + Vector3(0, 0.45, 0), Vector3(1.7, 0.9, length), Color("f8f1e4"), Vector3.ZERO, Color("fffaf0"))
	k.box(at + Vector3(0, 0.905, 0), Vector3(0.5, 0.02, length), Color("d9455a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for i in 9:
		var z := -length / 2 + 0.55 + i * (length - 1.1) / 8.0
		for s in [-1.0, 1.0]:
			var p := at + Vector3(s * 0.55, 0.93, z)
			k.tube(p, 0.17, 0.25, 0.05, Color.WHITE, Vector3.ZERO, 16)
			if rng.randf() < 0.72:
				k.ball(p + Vector3(0, 0.05, 0), Vector3(0.18, 0.05, 0.13), Color("d9932f"), Vector3(0, rng.randf() * 180, 0), 10)
				k.ball(p + Vector3(0.1, 0.05, 0.1), Vector3(0.09, 0.06, 0.07), Color("f4e39a"), Vector3.ZERO, 8)
			k.tube(p + Vector3(-s * 0.05, 0.11, 0.32), 0.045, 0.07, 0.2, Color("ffd66b") if rng.randf() < 0.5 else Color("e9f4f7"), Vector3.ZERO, 8)
		if i % 2:
			k.tube(at + Vector3(0.1, 1.13, z), 0.1, 0.1, 0.42, Color("2f7a4a"), Vector3.ZERO, 12)
			k.tube(at + Vector3(0.1, 1.42, z), 0.045, 0.04, 0.22, Color("2f7a4a"), Vector3.ZERO, 8)
		else:
			k.tube(at + Vector3(0, 1.0, z), 0.12, 0.15, 0.2, Color("4fa3c5"), Vector3.ZERO, 12)
			for f in 6:
				var a := TAU * f / 6
				k.ball(at + Vector3(cos(a) * 0.13, 1.2 + 0.05 * (f % 2), z + sin(a) * 0.13), Vector3.ONE * 0.1, [Color("ff8fa8"), Color.WHITE, Color("ffd34d")][f % 3], Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		k.box(at + Vector3(s * 1.35, 0.42, 0), Vector3(0.45, 0.1, length), Color("9c6236"))

func _band() -> void:
	guest(Vector3(-2.3, 0.8, -6.3), 12, someone(0, {"cloth": Color("b3202f"), "accent": Color("f2c14e"), "hold": "accordion", "hl": Vector3(-0.44, 0.98, 0.5), "hr": Vector3(0.46, 0.98, 0.5), "mood": "sing", "tilt": 8.0, "hair_style": "slick"}))
	guest(Vector3(0.0, 0.8, -6.0), 0, someone(4, {"cloth": Color("b3202f"), "accent": Color("f2c14e"), "hl": Vector3(-0.75, 1.75, 0.1), "hr": Vector3(0.14, 1.36, 0.46), "mood": "sing", "nod": -10.0}))
	var k := MeshKit.new()
	k.tube(Vector3(0.14, 2.24, -5.56), 0.03, 0.03, 0.2, Color("2b2230"))
	k.ball(Vector3(0.14, 2.38, -5.56), Vector3.ONE * 0.08, Color("cfd6de"))
	var d := Vector3(2.5, 0.8, -5.95)
	k.tube(d + Vector3(0, 0.5, 0), 0.5, 0.5, 0.45, Color("f2c14e"), Vector3(90, 0, 0), 24)
	k.tube(d + Vector3(0, 0.5, 0.03), 0.45, 0.45, 0.46, Color("fff6e8"), Vector3(90, 0, 0), 24)
	for s in [-1.0, 1.0]:
		k.tube(d + Vector3(s * 0.6, 0.85, -0.1), 0.26, 0.26, 0.28, Color("d63c3c"), Vector3(12, 0, 0), 18)
		k.tube(d + Vector3(s * 0.6, 0.99, -0.07), 0.25, 0.25, 0.03, Color("fff6e8"), Vector3(12, 0, 0), 18)
		k.tube(d + Vector3(s * 1.05, 1.45, -0.3), 0.36, 0.3, 0.03, Color("ffd34d"), Vector3(14, 0, s * 8), 20)
		k.tube(d + Vector3(s * 1.05, 0.7, -0.3), 0.02, 0.02, 1.4, Color("cfd6de"))
	add_child(k.instance())
	guest(Vector3(2.5, 0.85, -6.8), 0, someone(8, {"cloth": Color("b3202f"), "accent": Color("f2c14e"), "hl": Vector3(-0.55, 1.5, 0.5), "hr": Vector3(0.5, 1.05, 0.65), "tilt": -10.0}))

func _party() -> void:
	cam.fov = 33.0
	cam.look_at_from_position(Vector3(0, 8.6, 13.2), Vector3(0, 0.75, -1.2))
	_band()
	# Bride and groom in the middle.
	guest(Vector3(-0.5, 0, -1.2), 70, {"teta": true, "veil": true, "cloth": Color("fffdfa"), "accent": Color("ff9fb5"), "hair": Color("b06a34"), "hair_style": "bun", "hl": Vector3(-0.35, 1.5, 0.5), "hr": Vector3(0.35, 1.15, 0.55), "look": -30.0})
	guest(Vector3(0.62, 0, -1.0), -80, {"cloth": Color("2b2838"), "accent": Color("fffdfa"), "hair": Color("2e2320"), "hair_style": "slick", "stache": false, "hr": Vector3(0.35, 1.5, 0.5), "hl": Vector3(-0.35, 1.1, 0.55), "look": 25.0})
	var up := [
		{"hl": Vector3(-0.55, 1.75, 0.15), "hr": Vector3(0.55, 1.75, 0.15), "step": 0.25},
		{"hl": Vector3(-0.62, 1.0, 0.2), "hr": Vector3(0.5, 1.8, 0.15), "step": -0.25},
		{"hl": Vector3(-0.32, 0.8, 0.3), "hr": Vector3(0.62, 1.55, 0.2), "step": 0.3}]
	var i := 0
	for p in [Vector2(-2.6, -1.7), Vector2(-3.1, 0.2), Vector2(-1.9, 1.3), Vector2(-0.3, 1.9), Vector2(1.5, 1.6), Vector2(2.7, 0.3), Vector2(2.5, -1.7), Vector2(0.9, -3.0), Vector2(-1.1, -3.2)]:
		var yaw := rad_to_deg(atan2(-p.x, -1.0 - p.y)) + (i * 53) % 70 - 35 + (150.0 if p.y > 1.0 else 0.0)
		var e: Dictionary = up[i % 3].duplicate()
		e["look"] = float((i * 37) % 50 - 25)
		e["tilt"] = float((i * 29) % 24 - 12)
		guest(Vector3(p.x, 0.0, p.y), yaw, someone(i, e))
		i += 1
	# Guests at the tables; one is not as innocent as the others.
	for s in [-1.0, 1.0]:
		for n in 4:
			var z := -3.0 + n * 2.1 + (0.4 if s > 0 else 0.0)
			guest(Vector3(s * 6.15, 0, z), s * 90 + (i * 31) % 40 - 20, someone(i, {"hold": ["glass", "plate", "", "glass"][n], "hr": Vector3(0.28, 1.12, 0.48), "hl": Vector3(-0.45, 0.8, 0.3), "look": float((i * 41) % 70 - 35)}))
			i += 1
	for n in 3:
		guest(Vector3(-9.35, 0.12, -2.2 + n * 2.4), 90, someone(i, {"hr": Vector3(0.3, 1.1, 0.5), "hl": Vector3(-0.3, 1.0, 0.5), "look": float(n * 25 - 25)}))
		i += 1
		guest(Vector3(9.35, 0.12, -1.6 + n * 2.4), -90, someone(i, {"hr": Vector3(0.3, 1.1, 0.5), "hl": Vector3(-0.3, 1.0, 0.5), "look": float(25 - n * 25)}))
		i += 1
	guest(Vector3(-3.9, 0, 2.9), 140, someone(i, {"teta": false, "hair_style": "slick", "cloth": Color("8a8f98"), "hold": "camera", "hl": Vector3(-0.22, 1.5, 0.5), "hr": Vector3(0.22, 1.5, 0.5)}))
	guest(Vector3(3.9, 0, 2.7), -35, someone(i + 2, {"hold": "bag", "teta": true, "hair_style": "perm"}))

func _slap() -> void:
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(0.1, 2.05, 6.7), Vector3(0.1, 2.05, 0))
	_band()
	guest(Vector3(-1.45, 0, 0.9), 62, someone(1, {"cloth": Color("8f6fc0"), "accent": Color("f2b632"), "hair": Color("d9774a"), "mood": "angry", "hr": Vector3(-0.1, 1.55, 1.1), "hl": Vector3(-0.62, 1.0, -0.35), "big_hand": 1.35, "step": 0.35, "look": 8.0}))
	var v := guest(Vector3(1.25, 0.42, 0.7), -38, someone(0, {"cloth": Color("39517e"), "mood": "hit", "hair_style": "bald", "hl": Vector3(-0.78, 1.65, 0.15), "hr": Vector3(0.85, 1.5, 0.1), "step": 0.75, "look": 14.0, "tilt": -20.0}))
	v.rotation_degrees.z = -24
	# Impact star, flying toupee and false teeth.
	var k := MeshKit.new()
	for i in 12:
		var a := TAU * i / 12
		var r := 0.62 if i % 2 else 0.95
		k.blade(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * r, 0.13, 0.03, Color("ffd34d"))
		k.blade(Vector3(0, 0, 0.03), Vector3(cos(a) * r * 0.62, sin(a) * r * 0.62, 0.03), 0.1, 0.03, Color("fffbe6"))
	var star := k.instance(true)
	star.position = Vector3(0.36, 2.0, 0.1)
	star.scale = Vector3.ONE * 0.8
	add_child(star)
	k = MeshKit.new()
	k.ball(Vector3.ZERO, Vector3(0.36, 0.17, 0.32), Color("5b3a29"), Vector3(0, 0, -24), 16)
	k.ball(Vector3(-0.12, 0.09, 0.14), Vector3(0.22, 0.08, 0.16), Color("6d4733"), Vector3(0, 0, -20), 12)
	for i in 9:
		k.blade(Vector3(-0.28 + i * 0.07, 0.1 + 0.02 * (i % 2), 0.22), Vector3(-0.42 + i * 0.09, -0.12 - 0.05 * (i % 3), 0.4), 0.05, 0.03, Color("6d4733"))
	var teeth := Vector3(0.75, -0.75, 0.5)
	for j in [-1.0, 1.0]:
		k.ball(teeth + Vector3(0, j * 0.075, 0), Vector3(0.17, 0.06, 0.12), Color("ff8f9c"), Vector3(0, 0, j * 14), 12)
		for i in 5:
			k.box(teeth + Vector3(-0.12 + i * 0.06, j * 0.035, 0.1), Vector3(0.05, 0.07, 0.03), Color.WHITE, Vector3(0, 0, j * 14))
	var fly := k.instance()
	fly.position = Vector3(1.75, 2.78, 0.4)
	add_child(fly)
	# Everybody stares.
	var i := 2
	for p in [Vector3(-3.6, 0, -1.6), Vector3(-2.4, 0, -2.4), Vector3(-0.9, 0, -2.0), Vector3(0.4, 0, -2.5), Vector3(1.9, 0, -2.1), Vector3(3.2, 0, -1.7), Vector3(-3.5, 0, 0.3), Vector3(3.5, 0, 0.3)]:
		var hands := {"hl": Vector3(-0.2, 1.42, 0.34), "hr": Vector3(0.2, 1.42, 0.34)} if i % 3 == 0 else {"hold": "glass", "hr": Vector3(0.3, 1.1, 0.45)}
		hands["mood"] = "wow"
		guest(p, rad_to_deg(atan2(0.4 - p.x, 0.8 - p.z)), someone(i, hands))
		i += 1
