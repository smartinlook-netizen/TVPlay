extends Node3D
## Concept for "Pol kona": a farmyard. mode = "yard" or "hero".
## xvfb-run godot --path . --resolution 1920x1080 -s tools/concept/shot.gd -- hero out.png

const Guest := preload("res://tools/concept/guest.gd")
const Horse := preload("res://tools/concept/horse.gd")
var mode := "yard"
var cam: Camera3D

func put(script: Script, at: Vector3, yaw: float, o: Dictionary, size := 1.0) -> Node3D:
	var n: Node3D = script.new()
	n.o = o
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffd9a0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6e4ff")
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, 38, 0)
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	sun.shadow_blur = 1.3
	add_child(sun)
	MeshKit.set_light(sun, env, env.background_color, 1000.0)
	_yard()
	cam = Camera3D.new()
	cam.current = true
	add_child(cam)
	if mode == "hero":
		_hero()
	else:
		_play()

func hen(at: Vector3, yaw: float, c := Color("fffaf0"), fly := 0.0) -> void:
	var k := MeshKit.new()
	k.ball(Vector3(0, 0.36, 0), Vector3(0.3, 0.27, 0.23), c, Vector3(0, 0, 10), 14)
	k.ball(Vector3(-0.27, 0.52, 0), Vector3(0.13, 0.2, 0.1), c, Vector3(0, 0, 25), 10)
	k.ball(Vector3(0.24, 0.66, 0), Vector3(0.14, 0.19, 0.13), c, Vector3.ZERO, 12)
	for i in 3:
		k.ball(Vector3(0.16 + i * 0.07, 0.86, 0), Vector3(0.05, 0.07, 0.03), Color("e0362c"), Vector3.ZERO, 8)
	k.ball(Vector3(0.34, 0.56, 0), Vector3(0.04, 0.07, 0.03), Color("e0362c"), Vector3.ZERO, 8)
	k.cone(Vector3(0.42, 0.67, 0), 0.05, 0.14, Color("f2a72e"), Vector3(0, 0, -90), 8)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.3, 0.73, s * 0.1), Vector3(0.05, 0.06, 0.04), Color.WHITE, Vector3.ZERO, 10)
		k.ball(Vector3(0.32, 0.73, s * 0.135), Vector3(0.024, 0.03, 0.015), Color("2b1c22"), Vector3.ZERO, 7)
		k.ball(Vector3(-0.02, 0.4 + fly * 0.2, s * (0.22 + fly * 0.18)), Vector3(0.2, 0.05 + 0.1 * (1 - fly), 0.07 + fly * 0.26), c.darkened(0.06), Vector3(s * -14 * fly, 0, 0), 12)
		k.tube(Vector3(0, 0.08, s * 0.09), 0.022, 0.022, 0.2, Color("f2a72e"), Vector3.ZERO, 6)
	var m := k.instance()
	m.position = at
	m.rotation_degrees.y = yaw
	add_child(m)

func pig(at: Vector3, yaw: float) -> void:
	var k := MeshKit.new()
	var c := Color("f4a0a8")
	k.ball(Vector3(0, 0.55, 0), Vector3(0.68, 0.46, 0.44), c, Vector3.ZERO, 18)
	k.ball(Vector3(0.6, 0.66, 0), Vector3(0.34, 0.33, 0.33), c, Vector3.ZERO, 16)
	k.tube(Vector3(0.93, 0.62, 0), 0.16, 0.15, 0.16, Color("e5808c"), Vector3(0, 0, 90), 14)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(1.01, 0.63, s * 0.06), Vector3(0.02, 0.05, 0.03), Color("7a2f3c"), Vector3.ZERO, 7)
		k.ball(Vector3(0.82, 0.8, s * 0.17), Vector3(0.07, 0.08, 0.06), Color.WHITE, Vector3.ZERO, 10)
		k.ball(Vector3(0.87, 0.8, s * 0.2), Vector3(0.035, 0.04, 0.025), Color("2b1c22"), Vector3.ZERO, 7)
		k.cone(Vector3(0.52, 0.98, s * 0.2), 0.12, 0.22, c.darkened(0.08), Vector3(s * 20, 0, -25), 8)
		for x in [-0.36, 0.34]:
			k.tube(Vector3(x, 0.14, s * 0.22), 0.09, 0.11, 0.3, c.darkened(0.08), Vector3.ZERO, 10)
	var m := k.instance()
	m.position = at
	m.rotation_degrees.y = yaw
	add_child(m)

func farmer(at: Vector3, yaw: float, extra := {}) -> void:
	var o := {"cloth": Color("4b7a3a"), "accent": Color("e07b2d"), "hair": Color("8c8791"), "hair_style": "ring", "stache": true, "mood": "angry", "hr": Vector3(0.62, 1.0, 0.25), "hl": Vector3(-0.45, 0.95, 0.42)}
	o.merge(extra, true)
	var g := put(Guest, at, yaw, o, 1.12)
	var k := MeshKit.new()
	var h := Vector3(0, 2.0, -0.02)                # straw hat
	k.lathe(Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0.06)), h), PackedVector2Array([Vector2(0, 0), Vector2(0.62, -0.05), Vector2(0.64, -0.01), Vector2(0.36, 0.06), Vector2(0.3, 0.3), Vector2(0, 0.36)]), Color("e8bd5a"), 24)
	k.lathe(Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0.06)), h), PackedVector2Array([Vector2(0.365, 0.05), Vector2(0.35, 0.14), Vector2(0.3, 0.14)]), Color("b5342c"), 24)
	var p: Vector3 = o.hr                          # pitchfork
	k.tube(p + Vector3(0, 0.05, 0), 0.035, 0.035, 2.0, Color("8a5a32"), Vector3.ZERO, 8)
	k.box(p + Vector3(0, 1.08, 0), Vector3(0.42, 0.05, 0.05), Color("8f98a3"))
	for i in 4:
		k.cone(p + Vector3(-0.19 + i * 0.127, 1.33, 0), 0.03, 0.5, Color("aab3bd"), Vector3.ZERO, 6)
	g.add_child(k.instance())

func fence(k: MeshKit, a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 1.3)
	var yaw := rad_to_deg(atan2(-(b - a).z, (b - a).x))
	for i in n + 1:
		k.box(a.lerp(b, float(i) / n) + Vector3(0, 0.55, 0), Vector3(0.16, 1.1, 0.16), Color("f4ead6"), Vector3(0, yaw, 0))
	for y in [0.45, 0.85]:
		k.box((a + b) / 2 + Vector3(0, y, 0), Vector3(a.distance_to(b), 0.14, 0.07), Color("fff8ea"), Vector3(0, yaw, 0))

func _yard() -> void:
	var k := MeshKit.new()
	k.quad_up(Vector3(0, -0.02, 0), Vector2(120, 90), Color("86b84e"))
	for i in 30:                                   # trodden earth
		var a := i * 2.4
		var r := sqrt(i / 30.0)
		k.ball(Vector3(cos(a) * r * 7.6, -0.02, sin(a) * r * 4.2 + 0.4), Vector3(2.3, 0.035 + i * 0.0006, 1.6), Color("d9ae74"), Vector3.ZERO, 22)
	for h in [[Vector3(-24, -4, -26), 14.0, "7fae52"], [Vector3(2, -5, -32), 17.0, "95bd5a"], [Vector3(26, -4, -27), 15.0, "78a64c"]]:
		k.ball(h[0], Vector3(h[1], h[1] * 0.6, 8), Color(h[2]), Vector3.ZERO, 30)
	# Barn
	var b := Vector3(-5.6, 0, -8.6)
	k.box(b + Vector3(0, 2.1, 0), Vector3(6.4, 4.2, 4.4), Color("b8372c"))
	for i in 11:
		k.box(b + Vector3(-3.0 + i * 0.6, 2.1, 2.22), Vector3(0.05, 4.1, 0.03), Color("96291f"))
	for s in [-1.0, 1.0]:
		k.box(b + Vector3(s * 1.95, 5.1, 0.1), Vector3(4.6, 0.25, 5.2), Color("6b4038"), Vector3(0, 0, s * -29))
	for i in 45:                                   # gable
		k.box(b + Vector3(0, 4.22 + i * 0.04, 2.1), Vector3(6.4 - i * 0.144, 0.042, 0.1), Color("b8372c"))
	k.box(b + Vector3(0, 1.45, 2.25), Vector3(2.7, 2.9, 0.08), Color("4a2320"))
	for s in [-1.0, 1.0]:
		k.box(b + Vector3(s * 1.4, 1.45, 2.32), Vector3(0.18, 2.95, 0.1), Color("fff3e0"))
		k.box(b + Vector3(s * 2.15, 1.45, 2.32), Vector3(1.3, 2.8, 0.1), Color("cf4a3a"))
		k.box(b + Vector3(s * 2.15, 1.45, 2.38), Vector3(0.16, 3.0, 0.06), Color("fff3e0"), Vector3(0, 0, s * 24))
	k.box(b + Vector3(0, 2.95, 2.32), Vector3(3.0, 0.18, 0.1), Color("fff3e0"))
	k.tube(b + Vector3(0, 4.75, 2.17), 0.5, 0.5, 0.12, Color("fff3e0"), Vector3(90, 0, 0), 22)
	k.tube(b + Vector3(0, 4.75, 2.22), 0.38, 0.38, 0.12, Color("4a2320"), Vector3(90, 0, 0), 22)
	# House with a pie in the window
	var c := Vector3(6.2, 0, -8.4)
	k.box(c + Vector3(0, 1.7, 0), Vector3(5.6, 3.4, 4.0), Color("fff0cf"))
	k.box(c + Vector3(0, 0.3, 0.02), Vector3(5.7, 0.6, 4.05), Color("8fa3b0"))
	k.box(c + Vector3(0, 4.0, 1.15), Vector3(6.3, 0.22, 2.9), Color("d9713a"), Vector3(33, 0, 0))
	k.box(c + Vector3(0, 4.0, -1.15), Vector3(6.3, 0.22, 2.9), Color("c4602d"), Vector3(-33, 0, 0))
	k.box(c + Vector3(1.6, 5.0, -0.3), Vector3(0.7, 1.6, 0.7), Color("b5533f"))
	k.box(c + Vector3(1.7, 1.25, 2.03), Vector3(1.1, 2.3, 0.08), Color("3f7f8a"))
	k.ball(c + Vector3(1.35, 1.2, 2.1), Vector3.ONE * 0.07, Color("ffd34d"))
	k.box(c + Vector3(-1.1, 1.9, 2.03), Vector3(1.7, 1.4, 0.08), Color("ffffff"))
	k.box(c + Vector3(-1.1, 1.9, 2.06), Vector3(1.45, 1.15, 0.08), Color("5f86a8"))
	for s in [-1.0, 1.0]:
		k.box(c + Vector3(-1.1 + s * 1.15, 1.9, 2.06), Vector3(0.55, 1.45, 0.1), Color("3f7f8a"))
	k.box(c + Vector3(-1.1, 1.14, 2.3), Vector3(2.0, 0.12, 0.6), Color("fff8ea"))
	k.tube(c + Vector3(-1.1, 1.28, 2.32), 0.3, 0.42, 0.18, Color("c9c4d6"), Vector3.ZERO, 20)
	k.ball(c + Vector3(-1.1, 1.36, 2.32), Vector3(0.38, 0.14, 0.38), Color("e0a04a"), Vector3.ZERO, 18)
	for i in 3:
		k.box(c + Vector3(-1.1 + (i - 1) * 0.17, 1.49, 2.32), Vector3(0.05, 0.03, 0.34), Color("a83a4a"))
	# Washing line with underwear and sausages
	for x in [-1.9, 2.9]:
		k.tube(Vector3(x, 1.3, -5.4), 0.07, 0.07, 2.6, Color("8a5a32"), Vector3.ZERO, 8)
	k.box(Vector3(0.5, 2.5, -5.4), Vector3(4.8, 0.035, 0.035), Color("fff8ea"))
	for i in 3:
		var x := -1.2 + i * 0.95
		var cc: Color = [Color("ff7f96"), Color("6fb7e0"), Color("fff8ea")][i]
		k.box(Vector3(x, 2.35, -5.4), Vector3(0.7, 0.3, 0.06), cc)
		for s in [-1.0, 1.0]:
			k.box(Vector3(x + s * 0.2, 2.1, -5.4), Vector3(0.28, 0.34, 0.06), cc, Vector3(0, 0, s * 6))
	for i in 4:
		Horse.snake(k, [Vector3(1.75 + i * 0.24, 2.45 - 0.12 * (i % 2), -5.35), Vector3(1.8 + i * 0.24, 2.2, -5.35), Vector3(1.85 + i * 0.24, 1.95, -5.35)], [0.02, 0.09, 0.02], Color("a8402c"), 10)
	fence(k, Vector3(-16, 0, -6.2), Vector3(-9.4, 0, -6.2))
	fence(k, Vector3(9.8, 0, -6.2), Vector3(16, 0, -6.2))
	fence(k, Vector3(-9.6, 0, -6.2), Vector3(-10.6, 0, 6))
	fence(k, Vector3(9.8, 0, -6.2), Vector3(10.8, 0, 6))
	# Hay
	for h in [Vector3(-8.2, 0, -4.4), Vector3(-7.0, 0, -4.9), Vector3(-7.6, 1.1, -4.7)]:
		k.tube(h + Vector3(0, 0.58, 0), 0.6, 0.6, 1.1, Color("ecc65c"), Vector3(90, 0, 0), 22)
		for r in [0.42, 0.24]:
			k.tube(h + Vector3(0, 0.58, 0.02 + (0.42 - r) * 0.1), r, r, 1.12, Color("d6a840") if r > 0.3 else Color("f3d679"), Vector3(90, 0, 0), 18)
	# Trough, pumpkins, flowers, sunflowers
	k.box(Vector3(-7.8, 0.35, 1.6), Vector3(1.0, 0.7, 2.4), Color("8a5a32"))
	k.box(Vector3(-7.8, 0.68, 1.6), Vector3(0.8, 0.06, 2.2), Color("7fc4e0"))
	for i in 6:
		var p := Vector3(6.6 + (i % 3) * 0.75, 0.28, -4.9 + (i / 3) * 0.7)
		k.ball(p, Vector3(0.36, 0.28, 0.36), Color("f08a2c"), Vector3.ZERO, 12)
		k.tube(p + Vector3(0, 0.3, 0), 0.04, 0.03, 0.16, Color("4f7f35"), Vector3.ZERO, 6)
	for i in 9:
		var p := Vector3(-15.5 + i * 0.75, 0, -6.8) if i < 5 else Vector3(10.2 + (i - 5) * 0.9, 0, -6.8)
		k.tube(p + Vector3(0, 0.9, 0), 0.05, 0.05, 1.8, Color("4f8f3a"), Vector3.ZERO, 6)
		k.ball(p + Vector3(0, 1.9, 0.05), Vector3(0.42, 0.42, 0.08), Color("ffc928"), Vector3.ZERO, 14)
		k.ball(p + Vector3(0, 1.9, 0.12), Vector3(0.2, 0.2, 0.07), Color("6b3d22"), Vector3.ZERO, 12)
	for i in 60:
		var p := Vector3(fposmod(i * 7.31, 21.0) - 10.5, 0, fposmod(i * 3.77, 13.0) - 5.5)
		if Vector2(p.x / 8.4, (p.z - 0.4) / 5.0).length() < 1.0:
			continue
		for j in 3:
			k.cone(p + Vector3(j * 0.09, 0.14, 0), 0.05, 0.32, Color("6a9e3c"), Vector3(0, 0, (j - 1) * -22), 5)
		if i % 3 == 0:
			k.ball(p + Vector3(0.1, 0.3, 0.05), Vector3.ONE * 0.09, Color("ffffff") if i % 2 else Color("ff9fc0"), Vector3.ZERO, 7)
	add_child(k.instance())

func _play() -> void:
	cam.fov = 33
	cam.look_at_from_position(Vector3(0, 9.6, 15.8), Vector3(0, 0.7, -1.7))
	put(Horse, Vector3(-0.3, 0, 1.9), 14, {"front": 0.8, "back": -0.7, "stretch": 1.35, "bend": 0.3, "neck": -4.0, "sausages": true, "eye": Vector2(-1, 0), "tail": 0.5})
	put(Horse, Vector3(-5.0, 0, -1.2), -20, {"real": true, "coat": Color("8f5a3a"), "mane": Color("2e1f1c"), "neck": -82.0, "tail": 0.0})
	put(Horse, Vector3(-4.0, 0, 3.6), 150, {"real": true, "coat": Color("b9b2ad"), "mane": Color("5f5a60"), "neck": -8.0, "tail": 0.0, "grass": true})
	farmer(Vector3(4.6, 0, -1.7), -65, {"eye": Vector2(-1, -0.3)})
	hen(Vector3(2.7, 0, 3.6), 160)
	hen(Vector3(3.7, 0, 4.0), 30, Color("b5653a"))
	hen(Vector3(1.6, 0, -2.6), -20)
	hen(Vector3(-2.0, 0, -3.6), 200, Color("b5653a"))
	pig(Vector3(6.6, 0, 1.4), 200)

func _hero() -> void:
	cam.fov = 38
	cam.look_at_from_position(Vector3(0.4, 2.5, 10.2), Vector3(0.05, 2.12, 0))
	put(Horse, Vector3(-0.35, 0, 1.6), 9, {"front": 1.0, "back": -0.95, "stretch": 1.5, "hop": 0.3, "bend": 0.25, "neck": -14.0, "turn": -22.0, "sausages": true, "loot": true, "eye": Vector2(-0.8, 0.2), "tail": 0.55})
	hen(Vector3(-1.9, 2.55, 2.65), 200, Color("fffaf0"), 1.0)
	hen(Vector3(3.5, 0, 3.2), 165, Color("b5653a"), 0.8)
	hen(Vector3(-3.7, 0, 3.4), 20, Color("fffaf0"))
	farmer(Vector3(-0.15, 0.35, -1.0), 12, {"hr": Vector3(0.78, 1.5, 0.25), "hl": Vector3(-0.6, 1.5, 0.4), "eye": Vector2(0.4, -0.8)})
	put(Horse, Vector3(5.0, 0, -3.0), 205, {"real": true, "coat": Color("8f5a3a"), "mane": Color("2e1f1c"), "neck": 4.0, "tail": 0.0, "turn": -40.0, "grass": true})
