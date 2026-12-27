class_name Village
extends Node3D
## The village: one mesh per place, so the TV draws only what is in view.

const Tex := MeshKit.Tex
const GROUND := """uniform sampler2D ground : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_color;
uniform vec3 dirt_color;
varying float way;
vec3 paint(float t) {
	return mix(vec3(0.50, 0.56, 0.66), vec3(1.46, 1.42, 1.30), t);
}
vec3 floor_color(vec2 uv) {
	vec3 t = texture(ground, uv).rgb;
	float e = way + (t.b - 0.5) * 1.5;
	float rim = 1.0 - 0.20 * (1.0 - smoothstep(0.02, 0.28, abs(e)));
	return mix(grass_color * paint(t.r), dirt_color * paint(t.g), smoothstep(-0.05, 0.05, e)) * rim;
}
void vertex() {
	way = COLOR.a * 4.0 - 2.0;
"""
const GROUND_PLAIN := "return mix(grass_color, dirt_color, smoothstep(-0.03, 0.03, way));"
## Trodden places: x, z, half width, half depth.
const DIRT := [[-26, -1, 8, 5.6], [-19, 0, 5, 1.5], [-13, 0.4, 7, 2.4], [-7, 0.2, 6, 1.7], [4, 0, 8.5, 5.6], [3, 9, 3.4, 5.5], [3, 12.4, 5.4, 2.8], [13, 1.0, 5, 1.6], [23, -3.4, 9.5, 2.8], [23.6, 8.4, 9.6, 5.2], [11, 5, 5.5, 2.0], [-20, 7.4, 3.0, 2.8], [-23, 11, 8, 2.4]]

var camera: Camera3D
var floor_material: ShaderMaterial
var lights: Array = []
var _shake := 0.0
var _at := Vector3(3, 0, 9)
var _ahead := Vector3.ZERO
var _crates: Array[Node3D] = []
var _trees: MultiMesh
var _tree_shake := {}

func _ready() -> void:
	var rich := SettingsManager.shadows_enabled()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffd9a0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("eceaff")
	env.ambient_light_energy = 0.3 if rich else 0.5
	env.fog_density = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 34, 0)
	sun.light_color = Color("ffe6bd")
	sun.light_energy = 0.46 if rich else 0.72
	sun.shadow_enabled = rich
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.add_to_group("sun")
	add_child(sun)
	lights = [sun, env, env.background_color, 1000.0]
	MeshKit.set_light(sun, env, env.background_color, 1000.0)
	camera = Camera3D.new()
	camera.fov = 34
	camera.near = 2.0
	camera.far = 70.0
	camera.current = true
	add_child(camera)
	_ground()
	_yard()
	_church()
	_square()
	_mayor()
	_market()
	_orchard()
	_things()
	follow(Vector2(3, 10), Vector2.ZERO, 1.0)

## Camera glides after the horse and looks a little ahead.
func follow(p: Vector2, vel: Vector2, dt: float) -> void:
	_ahead = _ahead.lerp(Vector3(vel.x, 0, vel.y) * 0.75, 1.0 - exp(-1.6 * dt))
	var want := Vector3(clampf(p.x, -27.5, 27.5), 0, clampf(p.y, -2.5, 11.5)) + _ahead
	_at = _at.lerp(want, 1.0 - exp(-4.0 * dt))
	_shake = maxf(_shake - dt * 1.6, 0.0)
	camera.look_at_from_position(_at + Vector3(0, 11.0, 14.6), _at + Vector3(0, 0.9, -0.4))
	camera.h_offset = randf_range(-1, 1) * _shake * 0.35
	camera.v_offset = randf_range(-1, 1) * _shake * 0.35
	for i in _tree_shake.keys():
		_tree_shake[i] -= dt
		var a: float = maxf(_tree_shake[i], 0.0)
		_place_tree(i, sin(a * 40.0) * a * 0.2)
		if a <= 0.0:
			_tree_shake.erase(i)

func shake(a: float) -> void:
	_shake = maxf(_shake, a)

func _add(k: MeshKit, at := Vector3.ZERO) -> MeshInstance3D:
	var m := k.instance()
	m.position = at
	add_child(m)
	return m

func _box(k: MeshKit, r: Rect2, h: float, c: Color) -> void:
	k.box(Vector3(r.get_center().x, h / 2, r.get_center().y), Vector3(r.size.x, h, r.size.y), c)

func _fence(k: MeshKit, r: Rect2) -> void:
	k.skin(Tex.WOOD)
	var wide := r.size.x > r.size.y
	var long := maxf(r.size.x, r.size.y)
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var dir := Vector3.RIGHT if wide else Vector3.BACK
	var n := maxi(int(long / 1.3), 1)
	for i in n + 1:
		k.box(c + dir * (float(i) / n - 0.5) * (long - 0.16) + Vector3(0, 0.55, 0), Vector3(0.16, 1.1, 0.16), Color("f4ead6"))
	for y in [0.45, 0.85]:
		k.box(c + Vector3(0, y, 0), Vector3(long, 0.14, 0.07) if wide else Vector3(0.07, 0.14, long), Color("fff8ea"))

func _ground() -> void:
	floor_material = ShaderMaterial.new()
	floor_material.set_shader_parameter("ground", load("res://assets/textures/ground.png"))
	floor_material.set_shader_parameter("grass_color", Color("86b84e"))
	floor_material.set_shader_parameter("dirt_color", Color("d9ae74"))
	set_textures(SettingsManager.get_value("textures"))
	for strip in 8:                         # what the horse walks on
		_floor(Rect2(-44 + strip * 11, -14, 11, 34), 1.0, -0.02)
	for r in [Rect2(-65, -51, 130, 37.5), Rect2(-65, 19.5, 130, 20), Rect2(-65, -14, 21, 34), Rect2(44, -14, 21, 34)]:
		_floor(r, 21.0, -0.04)
	var k := MeshKit.new().skin(Tex.LEAF)
	for h in [[Vector3(-34, -4, -34), 17.0, "7fae52"], [Vector3(-8, -5, -38), 20.0, "95bd5a"], [Vector3(18, -4, -35), 17.0, "78a64c"], [Vector3(42, -5, -36), 18.0, "8bb556"]]:
		k.ball(h[0], Vector3(h[1], h[1] * 0.55, 8), Color(h[2]), Vector3.ZERO, 22)
	add_child(k.instance())
	# Tufts, in strips so most of them are out of view.
	for strip in 6:
		k = MeshKit.new().skin(Tex.PLAIN)
		for i in 22:
			var x := -36.0 + strip * 12.0 + fposmod(i * 7.31 + strip, 12.0)
			var z := fposmod(i * 3.77 + strip * 2.0, 25.0) - 9.0
			for j in 3:
				k.cone(Vector3(x + j * 0.09, 0.14, z), 0.05, 0.32, Color("6a9e3c"), Vector3(0, 0, (j - 1) * -22), 4)
			if i % 3 == 0:
				k.ball(Vector3(x + 0.1, 0.3, z + 0.05), Vector3.ONE * 0.09, Color.WHITE if i % 2 else Color("ff9fc0"), Vector3.ZERO, 5)
		add_child(k.instance())

## How far a point is inside the trodden places, in metres. Negative = grass.
static func _way(p: Vector2) -> float:
	var best := -2.0
	for d in DIRT:
		var q := p - Vector2(d[0], d[1])
		var r := Vector2(d[2], d[3])
		var a := (q / r).length()
		var b := (q / (r * r)).length()
		best = maxf(best, -a * (a - 1.0) / b if b > 0.001 else 2.0)
	return clampf(best, -2.0, 2.0)

func _floor(area: Rect2, cell: float, y: float) -> void:
	var nx := ceili(area.size.x / cell)
	var nz := ceili(area.size.y / cell)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var p := area.position + Vector2(area.size.x * i / nx, area.size.y * j / nz)
			v.append(Vector3(p.x, y, p.y))
			n.append(Vector3.UP)
			u.append(p / 4.2)
			# Slow change of brightness hides that the texture repeats.
			var tone := 0.96 + 0.05 * sin(p.x * 0.31 + sin(p.y * 0.23) * 2.0) + 0.03 * sin(p.y * 0.47 + p.x * 0.11)
			c.append(Color(tone, tone, tone, (_way(p) + 2.0) / 4.0))
			if i < nx and j < nz:
				var a := j * (nx + 1) + i
				idx.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = idx
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh.surface_set_material(0, floor_material)
	add_child(mi)

## Only the ground; everything else follows MeshKit.set_skins.
func set_textures(on: bool) -> void:
	var code := MeshKit.RICH.replace("void fragment() {", GROUND + "}\nvoid fragment() {").replace("COLOR.rgb;", "COLOR.rgb * floor_color(UV);") if SettingsManager.shadows_enabled() \
		else MeshKit.FAST.replace("void vertex() {", GROUND).replace("mix(shade,", "mix(shade * floor_color(UV),")
	if not on:
		var a := code.find("vec3 t = texture")
		code = code.substr(0, a) + GROUND_PLAIN + code.substr(code.find("}", a))
	var sh := Shader.new()
	sh.code = code
	floor_material.shader = sh

func _barn(k: MeshKit, b: Vector3) -> void:
	k.skin(Tex.WOOD)
	k.box(b + Vector3(0, 2.1, 0), Vector3(6.4, 4.2, 4.4), Color("b8372c"))
	for i in 11:
		k.box(b + Vector3(-3.0 + i * 0.6, 2.1, 2.22), Vector3(0.05, 4.1, 0.03), Color("96291f"))
	for s in [-1.0, 1.0]:
		k.skin(Tex.ROOF)
		k.box(b + Vector3(s * 1.95, 5.1, 0.1), Vector3(4.6, 0.25, 5.2), Color("6b4038"), Vector3(0, 0, s * -29))
		k.skin(Tex.WOOD)
		k.box(b + Vector3(s * 1.4, 1.45, 2.32), Vector3(0.18, 2.95, 0.1), Color("fff3e0"))
		k.box(b + Vector3(s * 2.15, 1.45, 2.32), Vector3(1.3, 2.8, 0.1), Color("cf4a3a"))
		k.box(b + Vector3(s * 2.15, 1.45, 2.38), Vector3(0.16, 3.0, 0.06), Color("fff3e0"), Vector3(0, 0, s * 24))
	_gable(k, b + Vector3(0, 4.2, 2.1), 6.3, 1.75, Color("b8372c"))
	k.box(b + Vector3(0, 1.45, 2.25), Vector3(2.7, 2.9, 0.08), Color("4a2320"))
	k.box(b + Vector3(0, 2.95, 2.32), Vector3(3.0, 0.18, 0.1), Color("fff3e0"))
	k.tube(b + Vector3(0, 4.75, 2.2), 0.5, 0.5, 0.12, Color("fff3e0"), Vector3(90, 0, 0), 16)
	k.tube(b + Vector3(0, 4.75, 2.25), 0.38, 0.38, 0.12, Color("4a2320"), Vector3(90, 0, 0), 16)

## Flat triangle facing the camera.
func _gable(k: MeshKit, at: Vector3, w: float, h: float, c: Color) -> void:
	var base := k._v.size()
	for p in [Vector3(-w / 2, 0, 0), Vector3(w / 2, 0, 0), Vector3(0, h, 0)]:
		k._v.append(at + p)
		k._n.append(Vector3.BACK)
		k._c.append(k._tinted(c))
		k._uv(p.x / 1.5, -p.y / 1.5)
	k._i.append_array([base, base + 2, base + 1])

func _house(k: MeshKit, c: Vector3, w: float, wall: Color, roof: Color, trim: Color, high := 3.4) -> void:
	k.skin(Tex.PLASTER)
	k.box(c + Vector3(0, high / 2, 0), Vector3(w, high, 4.0), wall)
	k.skin(Tex.STONE)
	k.box(c + Vector3(0, 0.3, 0.02), Vector3(w + 0.1, 0.6, 4.05), Color("8fa3b0"))
	k.skin(Tex.ROOF)
	k.box(c + Vector3(0, high + 0.6, 1.15), Vector3(w + 0.7, 0.22, 2.9), roof, Vector3(33, 0, 0))
	k.box(c + Vector3(0, high + 0.6, -1.15), Vector3(w + 0.7, 0.22, 2.9), roof.darkened(0.1), Vector3(-33, 0, 0))
	k.skin(Tex.BRICK)
	k.box(c + Vector3(w * 0.3, high + 1.6, -0.3), Vector3(0.7, 1.6, 0.7), Color("b5533f"))
	k.skin(Tex.WOOD)
	k.box(c + Vector3(w * 0.29, 1.25, 2.03), Vector3(1.1, 2.3, 0.08), trim)
	k.skin(Tex.PLAIN)
	k.ball(c + Vector3(w * 0.29 - 0.35, 1.2, 2.1), Vector3.ONE * 0.07, Color("ffd34d"), Vector3.ZERO, 6)
	var y := 1.9
	while y < high:
		for x in ([-w * 0.2] if w < 7 else [-w * 0.33, -w * 0.02]):
			var p := c + Vector3(x, y, 2.03)
			k.skin(Tex.PLAIN)
			k.box(p, Vector3(1.7, 1.4, 0.08), Color.WHITE)
			k.box(p + Vector3(0, 0, 0.03), Vector3(1.45, 1.15, 0.08), Color("5f86a8"))
			k.skin(Tex.WOOD)
			for s in [-1.0, 1.0]:
				k.box(p + Vector3(s * 1.15, 0, 0.03), Vector3(0.55, 1.45, 0.1), trim)
			k.box(p + Vector3(0, -0.76, 0.27), Vector3(2.0, 0.12, 0.6), Color("fff8ea"))
		y += 2.3

func _line(k: MeshKit, x0: float, x1: float, z: float) -> void:
	k.skin(Tex.WOOD)
	for x in [x0, x1]:
		k.tube(Vector3(x, 1.3, z), 0.07, 0.07, 2.6, Color("8a5a32"), Vector3.ZERO, 6)
	k.box(Vector3((x0 + x1) / 2, 2.5, z), Vector3(x1 - x0, 0.035, 0.035), Color("fff8ea"))

func _yard() -> void:
	var k := MeshKit.new().skin(Tex.PLAIN)
	_barn(k, Vector3(-30.4, 0, -10.6))
	_house(k, Vector3(-23.4, 0, -10.0), 5.6, Color("fff0cf"), Color("d9713a"), Color("3f7f8a"))
	_line(k, -29.0, -26.2, -7.2)
	for i in 3:
		_fence(k, VillageMap.LOW[[0, 1, 3][i]])
	_fence(k, VillageMap.LOW[2])
	k.skin(Tex.STRAW)
	for h in VillageMap.HAY:
		k.tube(Vector3(h.x, 0.6, h.y), 0.62, 0.62, 1.2, Color("ecc65c"), Vector3(90, 0, 0), 16)
		k.tube(Vector3(h.x, 0.6, h.y + 0.02), 0.4, 0.4, 1.22, Color("d6a840"), Vector3(90, 0, 0), 14)
		k.tube(Vector3(h.x, 0.6, h.y + 0.04), 0.22, 0.22, 1.24, Color("f3d679"), Vector3(90, 0, 0), 12)
	k.skin(Tex.PLAIN)
	for i in 5:
		var p := Vector3(-20.6 + i * 0.55, 0, -7.7)
		k.tube(p + Vector3(0, 0.9, 0), 0.05, 0.05, 1.8, Color("4f8f3a"), Vector3.ZERO, 5)
		k.ball(p + Vector3(0, 1.9, 0.05), Vector3(0.36, 0.36, 0.08), Color("ffc928"), Vector3.ZERO, 10)
		k.ball(p + Vector3(0, 1.9, 0.12), Vector3(0.18, 0.18, 0.07), Color("6b3d22"), Vector3.ZERO, 8)
	add_child(k.instance())
	var coats := [[Color("8f5a3a"), Color("2e1f1c"), -82.0], [Color("b9b2ad"), Color("5f5a60"), -8.0], [Color("4a3630"), Color("1f1614"), -70.0]]
	for i in VillageMap.HORSES.size():
		var h: Vector3 = VillageMap.HORSES[i]
		var m := _add(HorseView.real_kit(coats[i][0], coats[i][1], coats[i][2]), Vector3(h.x, 0, h.y))
		m.rotation_degrees.y = h.z

func _church() -> void:
	var k := MeshKit.new().skin(Tex.PLAIN)
	var c := Vector3(-11, 0, -11)
	k.skin(Tex.PLASTER)
	k.box(c + Vector3(1.6, 2.4, 0), Vector3(7.0, 4.8, 5.0), Color("fff6e4"))
	k.skin(Tex.ROOF)
	k.box(c + Vector3(1.6, 5.4, 1.35), Vector3(7.6, 0.22, 3.4), Color("8c4a3a"), Vector3(33, 0, 0))
	k.box(c + Vector3(1.6, 5.4, -1.35), Vector3(7.6, 0.22, 3.4), Color("7a4033"), Vector3(-33, 0, 0))
	k.skin(Tex.PLASTER)
	k.box(c + Vector3(-3.2, 3.6, 0.6), Vector3(3.0, 7.2, 3.2), Color("fffaf0"))
	k.skin(Tex.ROOF)
	k.lathe(Transform3D(Basis.from_euler(Vector3(0, PI / 4, 0)), c + Vector3(-3.2, 7.2, 0.6)), PackedVector2Array([Vector2(2.4, 0), Vector2(1.0, 1.1), Vector2(1.3, 1.8), Vector2(0.15, 3.0), Vector2(0, 3.1)]), Color("4f9a86"), 8)
	k.skin(Tex.PLAIN)
	k.box(c + Vector3(-3.2, 10.8, 0.6), Vector3(0.1, 1.1, 0.1), Color("ffd34d"))
	k.box(c + Vector3(-3.2, 11.0, 0.6), Vector3(0.55, 0.1, 0.1), Color("ffd34d"))
	k.tube(c + Vector3(-3.2, 5.6, 2.22), 0.7, 0.7, 0.1, Color.WHITE, Vector3(90, 0, 0), 18)
	k.box(c + Vector3(-3.2, 5.8, 2.3), Vector3(0.09, 0.5, 0.05), HorseView.DARK)
	k.box(c + Vector3(-3.0, 5.6, 2.3), Vector3(0.4, 0.09, 0.05), HorseView.DARK)
	for x in [-3.2, 0.0, 1.6, 3.2]:
		var door: bool = x < -3.0
		var z := 2.22 if door else 2.52
		k.box(c + Vector3(x, 1.2 if door else 2.4, z), Vector3(1.3 if door else 0.8, 2.4 if door else 1.6, 0.08), Color("7a4a2c") if door else Color("6fb0d8"))
		k.tube(c + Vector3(x, 2.4 if door else 3.2, z), 0.65 if door else 0.4, 0.65 if door else 0.4, 0.08, Color("7a4a2c") if door else Color("ffb03a"), Vector3(90, 0, 0), 14)
	# Pond with reeds
	var p := Vector3(VillageMap.POND.x, 0, VillageMap.POND.y)
	k.skin(Tex.PLASTER)
	k.lathe(Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(2.9, 0), Vector2(2.6, 0.12), Vector2(2.45, 0.06), Vector2(0, 0.061)]), Color("c79a62"), 24)
	k.skin(Tex.WATER)
	k.lathe(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.075, 0)), PackedVector2Array([Vector2(2.5, 0), Vector2(0, 0.001)]), Color("6cc0e0"), 24)
	k.skin(Tex.PLAIN)
	for i in 9:
		var a := i * 0.62 + 2.4
		var r := p + Vector3(cos(a) * 2.6, 0, sin(a) * 2.6)
		k.tube(r + Vector3(0, 0.6, 0), 0.03, 0.03, 1.2, Color("4f8f3a"), Vector3(0, 0, (i % 3 - 1) * 6), 5)
		k.tube(r + Vector3(0, 1.2, 0), 0.07, 0.07, 0.3, Color("7a4a2c"), Vector3(0, 0, (i % 3 - 1) * 6), 6)
	for d in [Vector3(-0.8, 0.2, 0.3), Vector3(0.5, 0.2, -0.6)]:
		k.ball(p + d, Vector3(0.3, 0.18, 0.2), Color("fffaf0"), Vector3.ZERO, 9)
		k.ball(p + d + Vector3(0.25, 0.28, 0), Vector3.ONE * 0.13, Color("3f8f6a"), Vector3.ZERO, 8)
		k.cone(p + d + Vector3(0.42, 0.27, 0), 0.05, 0.16, Color("f2a72e"), Vector3(0, 0, -90), 5)
	add_child(k.instance())

func _square() -> void:
	var k := MeshKit.new().skin(Tex.PLAIN)
	_house(k, Vector3(4.4, 0, -10.0), 9.6, Color("ffe0b0"), Color("a8432f"), Color("5a7a3a"), 5.0)
	k.skin(Tex.WOOD)
	k.box(Vector3(7.2, 3.35, -7.75), Vector3(2.2, 0.7, 0.12), Color("6b3d22"))
	k.skin(Tex.PLAIN)
	k.box(Vector3(7.2, 3.35, -7.67), Vector3(2.0, 0.5, 0.04), Color("ffd34d"))
	k.tube(Vector3(7.2, 3.35, -7.6), 0.14, 0.14, 0.3, Color("d9932f"), Vector3.ZERO, 8)
	k.ball(Vector3(7.2, 3.55, -7.6), Vector3(0.18, 0.1, 0.16), Color.WHITE, Vector3.ZERO, 7)
	_house(k, Vector3(-3.6, 0, -11.4), 4.6, Color("cfe3ea"), Color("6b7f9a"), Color("c9503a"))
	k.skin(Tex.WOOD)
	for t in VillageMap.TABLES:
		var p := Vector3(t.x, 0, t.y)
		k.tube(p + Vector3(0, 0.4, 0), 0.3, 0.16, 0.8, Color("7a4a2c"), Vector3.ZERO, 8)
		k.tube(p + Vector3(0, 0.8, 0), 0.8, 0.8, 0.1, Color("b5793f"), Vector3.ZERO, 14)
		for i in 3:
			var a: float = i * 2.1 + t.x
			k.tube(p + Vector3(cos(a) * 1.05, 0.25, sin(a) * 1.05), 0.22, 0.22, 0.5, Color("8a5a32"), Vector3.ZERO, 8)
	var w := Vector3(VillageMap.WELL.x, 0, VillageMap.WELL.y)
	k.skin(Tex.STONE)
	k.lathe(Transform3D(Basis.IDENTITY, w), PackedVector2Array([Vector2(1.15, 0), Vector2(1.05, 0.9), Vector2(0.8, 0.9), Vector2(0.8, 0.5), Vector2(0, 0.5)]), Color("a9adb8"), 16)
	k.skin(Tex.WATER)
	k.lathe(Transform3D(Basis.IDENTITY, w + Vector3(0, 0.6, 0)), PackedVector2Array([Vector2(0.8, 0), Vector2(0, 0.001)]), Color("3f7fa8"), 14)
	for s in [-1.0, 1.0]:
		k.skin(Tex.WOOD)
		k.box(w + Vector3(s * 0.95, 1.5, 0), Vector3(0.14, 1.6, 0.14), Color("7a4a2c"))
		k.skin(Tex.ROOF)
		k.box(w + Vector3(0, 2.5, s * 0.42), Vector3(2.5, 0.1, 1.05), Color("c9503a"), Vector3(s * 32, 0, 0))
	k.skin(Tex.WOOD)
	k.tube(w + Vector3(0, 2.05, 0), 0.1, 0.1, 1.8, Color("b5793f"), Vector3(0, 0, 90), 8)
	for i in 2:
		_fence(k, VillageMap.LOW[4 + i])
	# The cart everything is taken to
	var c := Vector3(VillageMap.CART.x, 0, 13.9)
	k.skin(Tex.WOOD)
	k.box(c + Vector3(0, 0.85, 0), Vector3(2.9, 0.16, 1.5), Color("9a6236"))
	for s in [-1.0, 1.0]:
		k.box(c + Vector3(0, 1.15, s * 0.75), Vector3(2.9, 0.5, 0.1), Color("b5793f"))
		k.box(c + Vector3(s * 1.45, 1.15, 0), Vector3(0.1, 0.5, 1.5), Color("b5793f"))
		for x in [-0.85, 0.85]:
			k.tube(c + Vector3(x, 0.5, s * 0.9), 0.5, 0.5, 0.12, Color("6b3d22"), Vector3(90, 0, 0), 14)
			k.tube(c + Vector3(x, 0.5, s * 0.93), 0.34, 0.34, 0.13, Color("d9ae74"), Vector3(90, 0, 0), 12)
			k.tube(c + Vector3(x, 0.5, s * 0.96), 0.12, 0.12, 0.14, Color("6b3d22"), Vector3(90, 0, 0), 8)
	k.box(c + Vector3(-1.2, 2.0, -0.6), Vector3(0.1, 1.9, 0.1), Color("6b3d22"))
	k.skin(Tex.CLOTH)
	k.box(c + Vector3(-0.7, 2.6, -0.6), Vector3(1.0, 0.6, 0.05), Color("e8432f"))
	add_child(k.instance())
	# Glowing ring: here
	k = MeshKit.new().skin(Tex.PLAIN)
	for i in 28:
		var a := TAU * i / 28
		var p := Vector3(VillageMap.CART.x + cos(a) * VillageMap.DROP, 0.05, VillageMap.CART.y + sin(a) * VillageMap.DROP)
		if p.z < 14.6:
			k.box(p, Vector3(0.45, 0.03, 0.14), Color("ffe14d"), Vector3(0, 90 - rad_to_deg(a), 0))
	add_child(k.instance(true))

func _mayor() -> void:
	var k := MeshKit.new().skin(Tex.PLAIN)
	_house(k, Vector3(27, 0, -10.0), 9.6, Color("f6d3dc"), Color("5f6f9a"), Color("8f4a7a"), 5.0)
	_line(k, 19.4, 24.6, -7.4)
	k.skin(Tex.PLASTER)
	for x in [23.6, 30.4]:
		k.tube(Vector3(x, 1.6, -7.7), 0.16, 0.16, 3.2, Color.WHITE, Vector3.ZERO, 10)
	k.box(Vector3(27, 3.3, -7.7), Vector3(7.4, 0.2, 0.9), Color("fff8ea"))
	_fence(k, VillageMap.LOW[6])
	k.skin(Tex.LEAF)
	for i in 8:
		var p := Vector3(15.6 + i * 0.6, 0.25, 1.4)
		k.ball(p, Vector3(0.36, 0.3, 0.32), Color("4f8f3a"), Vector3.ZERO, 8)
		k.ball(p + Vector3(0, 0.22, 0.12), Vector3.ONE * 0.13, [Color("ff6b8a"), Color("ffd34d"), Color.WHITE][i % 3], Vector3.ZERO, 6)
	add_child(k.instance())

func _market() -> void:
	var cols := [Color("e8432f"), Color("3f8fc0"), Color("4fa85a"), Color("f0a52e"), Color("9a5fc0")]
	for i in VillageMap.STALLS.size():
		var k := MeshKit.new().skin(Tex.PLAIN)
		var p := Vector3(0, 0, 0)
		k.skin(Tex.WOOD)
		k.box(p + Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 1.4), Color("b5793f"), Vector3.ZERO, Color("fff3d6"))
		for sx in [-1.4, 1.4]:
			k.box(p + Vector3(sx, 1.25, -0.6), Vector3(0.1, 2.5, 0.1), Color("7a4a2c"))
			k.box(p + Vector3(sx, 1.05, 0.6), Vector3(0.1, 2.1, 0.1), Color("7a4a2c"))
		k.skin(Tex.CLOTH)
		for j in 7:
			k.box(p + Vector3(-1.38 + j * 0.46, 2.35, -0.1), Vector3(0.46, 0.08, 1.9), cols[i] if j % 2 == 0 else Color("fff8ea"), Vector3(15, 0, 0))
			k.ball(p + Vector3(-1.38 + j * 0.46, 2.08, 0.82), Vector3(0.23, 0.16, 0.04), cols[i] if j % 2 == 0 else Color("fff8ea"), Vector3.ZERO, 7)
		k.skin(Tex.PLAIN)
		for j in 6:                            # goods nailed down
			k.ball(p + Vector3(-1.2 + (j % 3) * 0.35, 1.0, -0.35 + (j / 3) * 0.4), Vector3(0.16, 0.13, 0.16), cols[(i + 3) % 5].lightened(0.2), Vector3.ZERO, 7)
		_add(k, Vector3(VillageMap.STALLS[i].x, 0, VillageMap.STALLS[i].y))
	var g := MeshKit.new().skin(Tex.PLAIN)
	for run in [[Vector3(15.4, 3.6, 3.4), Vector3(33.4, 3.6, 3.4)], [Vector3(15.4, 3.6, 13.6), Vector3(15.4, 3.6, 3.4)]]:
		var n := 26 if run[0].z < 5 else 14
		for i in n + 1:
			var t := float(i) / n
			g.cone((run[0] as Vector3).lerp(run[1], t) - Vector3(0, absf(sin(t * PI * 2)) * 0.6, 0), 0.18, 0.38, cols[i % 5], Vector3(180, 45, 0), 4)
	add_child(g.instance(true))

func _place_tree(i: int, lean: float) -> void:
	var t: Vector2 = VillageMap.TREES[i]
	_trees.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, i * 1.3, lean)).scaled(Vector3.ONE * (0.92 + 0.07 * (i % 3))), Vector3(t.x, 0, t.y)))

func shake_tree(i: int) -> void:
	_tree_shake[i] = 0.7

func _orchard() -> void:
	var k := MeshKit.new().skin(Tex.PLAIN)
	k.skin(Tex.WOOD)
	k.snake([Vector3.ZERO, Vector3(0.05, 0.7, 0), Vector3(0, 1.5, 0)], [0.34, 0.2, 0.18], Color("8a5a32"), 9)
	k.skin(Tex.LEAF)
	for b in [[Vector3(0, 2.3, 0), 1.05], [Vector3(-0.8, 1.95, 0.2), 0.72], [Vector3(0.8, 2.0, -0.1), 0.76], [Vector3(0.1, 2.95, -0.1), 0.72]]:
		k.ball(b[0], Vector3(b[1], b[1] * 0.85, b[1]), Color("5f9a3f"), Vector3.ZERO, 11, Color("86bd52"))
	k.skin(Tex.PLAIN)
	for i in 9:
		var a := i * 2.4
		k.ball(Vector3(cos(a) * 1.0, 1.75 + (i % 4) * 0.35, absf(sin(a)) * 0.85 + 0.15), Vector3.ONE * 0.13, Color("e0362c"), Vector3.ZERO, 6)
	_trees = MultiMesh.new()
	_trees.transform_format = MultiMesh.TRANSFORM_3D
	_trees.mesh = k.mesh()
	_trees.instance_count = VillageMap.TREES.size()
	for i in VillageMap.TREES.size():
		_place_tree(i, 0.0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _trees
	add_child(mi)

func _things() -> void:
	for c in VillageMap.CRATES:
		var k := MeshKit.new().skin(Tex.PLAIN)
		k.skin(Tex.WOOD)
		k.box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), Color("b5793f"))
		for y in [0.1, 0.8]:
			k.box(Vector3(0, y, 0), Vector3(0.96, 0.14, 0.96), Color("8a5a32"))
		k.box(Vector3(0, 0.45, 0.46), Vector3(0.12, 0.9, 0.04), Color("8a5a32"), Vector3(0, 0, 42))
		var m := _add(k, Vector3(c.x, 0, c.y))
		m.rotation.y = c.x
		_crates.append(m)

func reset(sim: HorseSim) -> void:
	for i in _crates.size():
		_crates[i].visible = not sim.crates[i][1]

func break_crate(at: Vector2) -> void:
	for i in _crates.size():
		if VillageMap.CRATES[i] == at:
			_crates[i].visible = false

# ------------------------------------------------------------------- loot ---

static func loot_kit(kind: String) -> MeshKit:
	var k := MeshKit.new().skin(Tex.PLAIN)
	match kind:
		"klobasy":
			k.skin(Tex.PLAIN)
			for i in 4:
				var x := -0.42 + i * 0.28
				k.snake([Vector3(x - 0.14, 0.1, 0), Vector3(x - 0.09, 0.12, 0.02), Vector3(x + 0.09, 0.12, 0.02), Vector3(x + 0.14, 0.1, 0)], [0.02, 0.1, 0.1, 0.02], Color("a8402c"), 8)
		"kolac":
			k.tube(Vector3(0, 0.08, 0), 0.3, 0.42, 0.16, Color("c9c4d6"), Vector3.ZERO, 14)
			k.ball(Vector3(0, 0.17, 0), Vector3(0.38, 0.14, 0.38), Color("e0a04a"), Vector3.ZERO, 12)
			for i in 3:
				k.box(Vector3((i - 1) * 0.17, 0.3, 0), Vector3(0.05, 0.03, 0.34), Color("a83a4a"))
		"syr":
			k.tube(Vector3(0, 0.15, 0), 0.36, 0.36, 0.3, Color("ffcf4a"), Vector3.ZERO, 14)
			for a in 5:
				k.ball(Vector3(cos(a * 1.3) * 0.35, 0.16, sin(a * 1.3) * 0.35), Vector3.ONE * 0.07, Color("e09a20"), Vector3.ZERO, 6)
		"jablko":
			k.ball(Vector3(0, 0.17, 0), Vector3(0.19, 0.17, 0.19), Color("e0362c"), Vector3.ZERO, 9)
			k.tube(Vector3(0, 0.36, 0), 0.02, 0.02, 0.12, Color("6b3d22"), Vector3.ZERO, 5)
		"pernik":
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.15, 0.4, 0), Vector3(0.24, 0.24, 0.07), Color("a85a2c"), Vector3.ZERO, 10)
			k.cone(Vector3(0, 0.18, 0), 0.36, 0.4, Color("a85a2c"), Vector3(180, 0, 0), 4)
			for i in 6:
				k.ball(Vector3(cos(i * 1.05) * 0.24, 0.36 + sin(i * 1.05) * 0.16, 0.08), Vector3.ONE * 0.04, Color.WHITE, Vector3.ZERO, 5)
		"trenky":
			k.skin(Tex.CLOTH)
			k.box(Vector3(0, 0.42, 0), Vector3(0.7, 0.3, 0.07), Color("ff7f96"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.2, 0.17, 0), Vector3(0.28, 0.34, 0.07), Color("ff7f96"), Vector3(0, 0, s * 6))
			for i in 4:
				k.ball(Vector3(-0.24 + i * 0.16, 0.4 + 0.08 * (i % 2), 0.04), Vector3(0.05, 0.05, 0.02), Color.WHITE, Vector3.ZERO, 5)
		"zvonec":
			k.lathe(Transform3D(), PackedVector2Array([Vector2(0.34, 0.02), Vector2(0.24, 0.14), Vector2(0.2, 0.42), Vector2(0, 0.55)]), Color("f0b93a"), 14)
			k.ball(Vector3(0, 0.02, 0), Vector3.ONE * 0.09, Color("8a5a32"), Vector3.ZERO, 7)
			k.ball(Vector3(0, 0.6, 0), Vector3(0.09, 0.09, 0.05), Color("f0b93a"), Vector3.ZERO, 7)
		"svietnik":
			k.tube(Vector3(0, 0.05, 0), 0.24, 0.2, 0.1, Color("f0b93a"), Vector3.ZERO, 12)
			k.tube(Vector3(0, 0.35, 0), 0.05, 0.05, 0.6, Color("f0b93a"), Vector3.ZERO, 7)
			for s in [-1, 0, 1]:
				k.tube(Vector3(s * 0.25, 0.72, 0), 0.05, 0.05, 0.28, Color("fffaf0"), Vector3.ZERO, 7)
				k.ball(Vector3(s * 0.25, 0.92, 0), Vector3(0.05, 0.09, 0.05), Color("ff9a2e"), Vector3.ZERO, 6)
			k.box(Vector3(0, 0.56, 0), Vector3(0.6, 0.06, 0.06), Color("f0b93a"))
		"obraz":
			k.box(Vector3(0, 0.42, 0), Vector3(1.0, 0.8, 0.08), Color("e0a92e"))
			k.box(Vector3(0, 0.42, 0.03), Vector3(0.82, 0.62, 0.08), Color("6fa8c0"))
			k.ball(Vector3(0, 0.44, 0.08), Vector3(0.16, 0.2, 0.03), Color("f2b891"), Vector3.ZERO, 9)
			k.ball(Vector3(0, 0.4, 0.11), Vector3(0.14, 0.04, 0.02), DARK_HAIR, Vector3.ZERO, 7)
		"tekvica":
			for i in 5:
				k.ball(Vector3(cos(i * 1.256) * 0.16, 0.32, sin(i * 1.256) * 0.16), Vector3(0.3, 0.32, 0.3), Color("f08a2c").darkened(0.04 * (i % 2)), Vector3.ZERO, 9)
			k.tube(Vector3(0, 0.68, 0), 0.06, 0.04, 0.2, Color("4f7f35"), Vector3(0, 0, 12), 6)
		"truhlica":
			k.skin(Tex.WOOD)
			k.box(Vector3(0, 0.25, 0), Vector3(0.8, 0.5, 0.5), Color("8a4a24"))
			k.tube(Vector3(0, 0.5, 0), 0.25, 0.25, 0.8, Color("9a5a2c"), Vector3(0, 0, 90), 12)
			k.skin(Tex.PLAIN)
			for x in [-0.28, 0.28]:
				k.box(Vector3(x, 0.38, 0), Vector3(0.08, 0.8, 0.54), Color("ffd34d"))
			k.box(Vector3(0, 0.45, 0.27), Vector3(0.16, 0.2, 0.05), Color("ffd34d"))
		"sliepka":
			var c := Color("fffaf0")
			k.ball(Vector3(0, 0.36, 0), Vector3(0.3, 0.27, 0.23), c, Vector3(0, 0, 10), 11)
			k.ball(Vector3(-0.27, 0.52, 0), Vector3(0.13, 0.2, 0.1), c, Vector3(0, 0, 25), 8)
			k.ball(Vector3(0.24, 0.66, 0), Vector3(0.14, 0.19, 0.13), c, Vector3.ZERO, 9)
			for i in 3:
				k.ball(Vector3(0.16 + i * 0.07, 0.86, 0), Vector3(0.05, 0.07, 0.03), Color("e0362c"), Vector3.ZERO, 6)
			k.cone(Vector3(0.42, 0.67, 0), 0.05, 0.14, Color("f2a72e"), Vector3(0, 0, -90), 6)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.3, 0.73, s * 0.12), Vector3(0.03, 0.04, 0.02), HorseView.DARK, Vector3.ZERO, 6)
				k.ball(Vector3(-0.02, 0.4, s * 0.22), Vector3(0.2, 0.14, 0.06), c.darkened(0.07), Vector3.ZERO, 8)
				k.tube(Vector3(0, 0.08, s * 0.09), 0.022, 0.022, 0.2, Color("f2a72e"), Vector3.ZERO, 5)
	return k

const DARK_HAIR := Color("3a2620")
