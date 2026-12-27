class_name WeddingGuest
extends Node3D
## One wedding guest. The whole figure is a single mesh with a part number in
## UV.x; arms, legs and head are moved by the graphics chip, so a guest costs
## one draw call however much it dances. Front is +Z.

enum Part { BODY, HEAD, ARM_L, ARM_R, LEG_L, LEG_R, AWAKE, HIT, GLASS, FOOD, GIFT }

const SUITS := [Color("39517e"), Color("6b4a35"), Color("4b5d44"), Color("7a2f40"), Color("6a5a94"), Color("8a8f98")]
const DRESSES := [Color("e36a8a"), Color("3f9fa3"), Color("eaa833"), Color("8f6fc0"), Color("d9432f"), Color("62a84f")]
const SUIT_NAMES := ["modrom", "hnedom", "zelenom", "bordovom", "fialovom", "sivom"]
const DRESS_NAMES := ["ružovom", "tyrkysovom", "žltom", "fialovom", "červenom", "zelenom"]
const TIES := [Color("d63c3c"), Color("f2b632"), Color("2f8f7f"), Color("e07b2d")]
const HAIRS := [Color("5b3a29"), Color("8c8791"), Color("2e2320"), Color("b06a34"), Color("d9d4d0")]
const SKINS := [Color("f2b891"), Color("eaa77e"), Color("f7c7a3"), Color("d99a72")]
const DARK := Color("2b1c22")
const HAND := Vector3(0, -0.56, 0.0)

const UNIFORMS := """
uniform vec4 q_head = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_l = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_r = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 legs = vec2(0.0);
uniform vec3 show = vec3(0.0);
uniform float shoulder = 0.33;
vec3 turn(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec4 legq(float a) { return vec4(sin(a * 0.5), 0.0, 0.0, cos(a * 0.5)); }
"""
const MOVE := """
	int part = int(UV.x + 0.5);
	vec3 pivot = vec3(0.0);
	vec4 q = vec4(0.0, 0.0, 0.0, 1.0);
	bool on = true;
	if (part == 1 || part == 6 || part == 7) {
		pivot = vec3(0.0, 1.38, 0.02);
		q = q_head;
		on = part == 1 || (part == 7) == (show.x > 0.5);
	} else if (part == 2) {
		pivot = vec3(-shoulder, 1.18, 0.02);
		q = q_l;
	} else if (part == 3) {
		pivot = vec3(shoulder, 1.18, 0.02);
		q = q_r;
	} else if (part == 4 || part == 5) {
		pivot = vec3(part == 4 ? -0.14 : 0.14, 0.62, 0.0);
		q = legq(part == 4 ? legs.x : legs.y);
	} else if (part >= 8) {
		on = int(show.y + 0.5) == part - 7;
		pivot = vec3(shoulder, 1.18, 0.02) + turn(q_r, vec3(0.0, -0.56, 0.0));
	}
	VERTEX = on ? pivot + (part >= 8 ? VERTEX : turn(q, VERTEX)) : vec3(0.0);
	NORMAL = part >= 8 ? NORMAL : turn(q, NORMAL);
"""

static var _fast: Shader
static var _rich: Shader

var material: ShaderMaterial
var teta := false
var beat := 0.0                 # music time in beats, set by the game
var speed := 0.0
var act := WeddingSim.Act.NONE
var act_t := 0.0
var role := ""                  # "", bride, groom, photo, accordion, singer, drummer
var polka := false
var style := 0
var look := 0.0                 # head turn
var _mesh: MeshInstance3D
var _dir := [Vector3.DOWN, Vector3.DOWN]
var _legs := Vector2.ZERO
var _t := 0.0
var _walk := 0.0
var _head := Vector3.ZERO
var _lay := 0.0

static func _shader(rich: bool) -> Shader:
	if _fast == null:
		_fast = Shader.new()
		_fast.code = MeshKit.FAST.replace("void vertex() {", UNIFORMS + "void vertex() {" + MOVE)
		_rich = Shader.new()
		_rich.code = "shader_type spatial;" + UNIFORMS + "void vertex() {" + MOVE + "}\n" + MeshKit.RICH.replace("shader_type spatial;", "")
	return _rich if rich else _fast

static func describe(kind: int) -> String:
	var c: String = (DRESS_NAMES if kind % 2 else SUIT_NAMES)[kind / 2]
	return "%s %s %s" % ["Teta" if kind % 2 else "Ujo", "vo" if c.begins_with("f") else "v", c]

## `n` varies the details, so the two guests of a kind are not quite twins.
static func make(kind: int, n: int, as_role := "") -> WeddingGuest:
	var g := WeddingGuest.new()
	g.role = as_role
	g.teta = kind % 2 == 1
	g.style = n
	g._t = n * 0.77
	g.material = ShaderMaterial.new()
	g.material.shader = _shader(SettingsManager.shadows_enabled())
	g.material.set_shader_parameter("shoulder", 0.3 if g.teta else 0.35)
	g._mesh = MeshInstance3D.new()
	g._mesh.mesh = g._build(kind, n)
	g._mesh.mesh.surface_set_material(0, g.material)
	# Arms reach outside the resting shape.
	g._mesh.custom_aabb = AABB(Vector3(-1, -0.3, -1), Vector3(2, 3, 2))
	g.add_child(g._mesh)
	return g

func _limb(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, c: Color) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	k.lathe(Transform3D(Basis(x, d, x.cross(y)), a), PackedVector2Array([Vector2(0, -0.02), Vector2(r0, 0.02), Vector2(r1, 0.98), Vector2(0, 1.02)]), c, 7 if MeshKit.detail < 0.9 else 12)

func _build(kind: int, n: int) -> ArrayMesh:
	var skin: Color = SKINS[(n * 7) % 4]
	var cloth: Color = DRESSES[kind / 2] if teta else SUITS[kind / 2]
	var accent: Color = TIES[(n * 3 + n / 4) % 4]
	var hair: Color = HAIRS[(n * 3 + n / 5) % 5]
	var hair_style: String = ["perm", "perm", "bun"][n % 3] if teta else ["ring", "slick", "ring", "bald"][(n / 2) % 4]
	var stache := not teta and n % 3 != 1
	match role:
		"bride":
			cloth = Color("fffdfa"); accent = Color("ff9fb5"); hair = Color("b06a34"); hair_style = "bun"
		"groom":
			cloth = Color("2b2838"); accent = Color("fffdfa"); hair = Color("2e2320"); hair_style = "slick"; stache = false
		"photo":
			cloth = Color("c9b28a"); accent = DARK; hair_style = "slick"
		"accordion", "singer", "drummer":
			cloth = Color("b3202f"); accent = Color("f2c14e")
	var kits: Array[MeshKit] = []
	for i in Part.size():
		kits.append(MeshKit.new())
	_torso(kits[Part.BODY], cloth, accent, n)
	for s in [-1.0, 1.0]:
		var k := kits[Part.LEG_L if s < 0 else Part.LEG_R]
		_limb(k, Vector3(s * 0.02, -0.54, -0.02), Vector3.ZERO, 0.075 if teta else 0.115, 0.09 if teta else 0.15, skin if teta else cloth.darkened(0.3))
		k.ball(Vector3(s * 0.02, -0.54, 0.06), Vector3(0.115, 0.08, 0.2), accent if teta else DARK, Vector3.ZERO, 8)
		k = kits[Part.ARM_L if s < 0 else Part.ARM_R]
		var sleeve := skin if teta and role != "bride" else cloth
		var elbow := Vector3(s * 0.07, -0.29, -0.05)
		k.ball(Vector3.ZERO, Vector3(0.14, 0.13, 0.14), cloth, Vector3.ZERO, 8)
		_limb(k, Vector3.ZERO, elbow, 0.115, 0.1, sleeve)
		_limb(k, elbow, HAND, 0.1, 0.085, sleeve)
		k.ball(HAND, Vector3(0.11, 0.12, 0.1), skin, Vector3.ZERO, 9)
	_face(kits, skin, hair, accent, hair_style, stache)
	kits[Part.GLASS].tube(Vector3(0, 0.13, 0.05), 0.055, 0.085, 0.2, Color("ffd66b"), Vector3.ZERO, 8)
	kits[Part.FOOD].tube(Vector3(0, 0.1, 0.05), 0.15, 0.22, 0.045, Color.WHITE, Vector3.ZERO, 10)
	kits[Part.FOOD].ball(Vector3(0, 0.15, 0.05), Vector3(0.17, 0.05, 0.12), Color("d9932f"), Vector3.ZERO, 8)
	kits[Part.GIFT].box(Vector3(0, 0.08, 0.08), Vector3(0.3, 0.2, 0.03), Color("fff7e8"))
	kits[Part.GIFT].ball(Vector3(0, 0.08, 0.1), Vector3(0.05, 0.05, 0.02), Color("d63c3c"), Vector3.ZERO, 6)
	return _merge(kits)

static func _merge(kits: Array[MeshKit]) -> ArrayMesh:
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for part in kits.size():
		var k := kits[part]
		var base := v.size()
		v.append_array(k._v)
		nm.append_array(k._n)
		c.append_array(k._c)
		var u := PackedVector2Array()
		u.resize(k._v.size())
		u.fill(Vector2(part, 0))
		uv.append_array(u)
		for i in k._i:
			idx.append(base + i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nm
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Small round detail on a surface. On a TV profile a flat cap of 5 triangles.
static func _dot(k: MeshKit, at: Vector3, r: float, out: Vector3, c: Color) -> void:
	if MeshKit.detail > 0.9:
		k.ball(at, Vector3.ONE * r, c, Vector3.ZERO, 6)
		return
	var y := out.normalized()
	var x := y.cross(Vector3.UP).normalized()
	k.lathe(Transform3D(Basis(x, y, x.cross(y)), at), PackedVector2Array([Vector2(r, -r * 0.2), Vector2(0, r * 0.8)]), c, 5)

func _torso(k: MeshKit, cloth: Color, accent: Color, n: int) -> void:
	var seg := 12 if MeshKit.detail < 0.9 else 24
	if teta:
		var long := role == "bride"
		k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.88)), Vector3.ZERO), PackedVector2Array([Vector2(0, 0.06 if long else 0.34), Vector2(0.7 if long else 0.5, 0.05 if long else 0.33), Vector2(0.44, 0.6), Vector2(0.31, 0.88), Vector2(0.36, 1.1), Vector2(0.29, 1.27), Vector2(0, 1.35)]), cloth, seg)
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.15, 1.1, 0.2), Vector3(0.17, 0.15, 0.15), cloth, Vector3.ZERO, 9)
		if not long:
			var dots := 7 if MeshKit.detail < 0.9 else 9
			for row in 2:
				for i in dots:
					var a := TAU * (i + row * 0.5) / dots
					var r: float = [0.475, 0.4][row]
					_dot(k, Vector3(cos(a) * r, 0.42 + row * 0.24, sin(a) * r * 0.88), 0.06, Vector3(cos(a), 0.3, sin(a)), accent if (i + n) % 2 else Color("fff3d6"))
			k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.88)), Vector3.ZERO), PackedVector2Array([Vector2(0.33, 0.85), Vector2(0.335, 0.93), Vector2(0.31, 0.93)]), accent, seg)
		for i in 7:
			var a := PI * i / 6.0
			_dot(k, Vector3(cos(a) * 0.17, 1.28 - sin(a) * 0.08, sin(a) * 0.24 + 0.02), 0.04, Vector3(cos(a) * 0.6, 0.5, 0.2 + sin(a)), Color("fffaf0"))
		return
	k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.92)), Vector3(0, 0, 0.03)), PackedVector2Array([Vector2(0, 0.5), Vector2(0.33, 0.52), Vector2(0.46, 0.78), Vector2(0.38, 1.1), Vector2(0.28, 1.26), Vector2(0, 1.35)]), cloth, seg)
	k.ball(Vector3(0, 0.98, 0.22), Vector3(0.17, 0.35, 0.265), Color("fbf7ee"), Vector3(-8, 0, 0), 10)
	k.ball(Vector3(0, 1.24, 0.34), Vector3(0.05, 0.045, 0.05), accent, Vector3.ZERO, 6)
	k.box(Vector3(0, 1.02, 0.47), Vector3(0.1, 0.34, 0.03), accent, Vector3(-13, 0, 0))
	k.ball(Vector3(0.27, 1.12, 0.3), Vector3(0.05, 0.05, 0.03), Color.WHITE, Vector3.ZERO, 6)
	k.box(Vector3(0.27, 1.04, 0.33), Vector3(0.03, 0.12, 0.012), Color.WHITE, Vector3(-15, 0, 10))
	if role == "accordion":
		for i in 7:
			k.box(Vector3(-0.27 + i * 0.09, 0.98, 0.55), Vector3(0.05, 0.5 - 0.04 * (i % 2), 0.26 - 0.04 * (i % 2)), Color("f2c14e") if i % 2 else Color("8e1d2b"))
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.38, 0.98, 0.55), Vector3(0.15, 0.58, 0.32), Color("2f6f8f"))
		for i in 6:
			k.box(Vector3(0.4, 0.78 + i * 0.08, 0.72), Vector3(0.12, 0.055, 0.03), Color.WHITE if i % 2 else DARK)

## Head parts are built around the neck joint.
func _face(kits: Array[MeshKit], skin: Color, hair: Color, accent: Color, hair_style: String, stache: bool) -> void:
	var o := Vector3(0, 0.3, 0)
	var k := kits[Part.HEAD]
	var red := skin.lerp(Color("e2503f"), 0.42)
	k.ball(o, Vector3(0.37, 0.39, 0.36), skin, Vector3.ZERO, 14)
	k.ball(o + Vector3(0, -0.17, 0.05), Vector3(0.32, 0.22, 0.3), skin, Vector3.ZERO, 11)
	k.ball(o + Vector3(0, -0.02, 0.39), Vector3(0.085, 0.08, 0.09) if teta else Vector3(0.12, 0.11, 0.12), red, Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		k.ball(o + Vector3(s * 0.37, -0.02, 0), Vector3(0.055, 0.1, 0.08), red, Vector3.ZERO, 6)
		k.ball(o + Vector3(s * 0.25, -0.11, 0.265), Vector3(0.09, 0.065, 0.055), red, Vector3.ZERO, 6)
		if teta:
			k.ball(o + Vector3(s * 0.37, -0.17, 0.03), Vector3.ONE * 0.05, Color("ffd34d"), Vector3.ZERO, 5)
		if stache:
			k.ball(o + Vector3(s * 0.095, -0.14, 0.375), Vector3(0.135, 0.055, 0.055), hair, Vector3(0, s * 14, s * -14), 8)
	match hair_style:
		"perm":
			var curls := 15 if MeshKit.detail < 0.9 else 24
			for i in curls:
				var y := 1.0 - 1.25 * i / (curls - 1.0)
				var a := i * 2.4
				var r := sqrt(maxf(1.0 - y * y, 0.0))
				var p := Vector3(cos(a) * r * 0.36, y * 0.37 + 0.09, sin(a) * r * 0.34 - 0.08)
				if p.z > 0.13 and p.y < 0.27:
					continue
				k.ball(o + p, Vector3.ONE * (0.18 if curls < 20 else 0.145), hair.lightened(0.05 * (i % 3)), Vector3.ZERO, 6 if curls < 20 else 9)
		"bun":
			k.ball(o + Vector3(0, 0.1, -0.06), Vector3(0.4, 0.37, 0.36), hair, Vector3.ZERO, 12)
			k.ball(o + Vector3(0, 0.47, -0.11), Vector3(0.19, 0.17, 0.19), hair.lightened(0.06), Vector3.ZERO, 8)
		"ring":
			for i in 7:
				var a := PI + PI * i / 6.0
				k.ball(o + Vector3(cos(a) * 0.335, 0.03, sin(a) * 0.32 + 0.02), Vector3(0.12, 0.15, 0.12), hair, Vector3.ZERO, 6)
			for i in 3:
				k.box(o + Vector3(0, 0.392 - 0.004 * i, -0.1 + i * 0.08), Vector3(0.4, 0.02, 0.025), hair, Vector3(0, 6, 0))
		"slick":
			k.ball(o + Vector3(0, 0.13, -0.07), Vector3(0.39, 0.31, 0.35), hair, Vector3.ZERO, 12)
			k.ball(o + Vector3(0.05, 0.345, 0.13), Vector3(0.27, 0.09, 0.16), hair.lightened(0.05), Vector3(0, 0, -8), 8)
	if role == "bride":
		k.lathe(Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), o + Vector3(0, -0.95, -0.44)), PackedVector2Array([Vector2(0.55, 0), Vector2(0.4, 0.75), Vector2(0.32, 1.2), Vector2(0.0, 1.42)]), Color("fdfbff"), 12)
		for i in 7:
			var a := PI * i / 6.0
			k.ball(o + Vector3(cos(a) * 0.32, 0.33 + sin(a) * 0.08, 0.11), Vector3.ONE * 0.075, Color("ff9fb5") if i % 2 else Color.WHITE, Vector3.ZERO, 6)
	if role == "photo":
		k.box(o + Vector3(0, 0.05, 0.55), Vector3(0.4, 0.27, 0.2), DARK)
		k.tube(o + Vector3(0, 0.05, 0.72), 0.11, 0.13, 0.17, Color("55606e"), Vector3(90, 0, 0), 10)
		k.box(o + Vector3(0, 0.26, 0.55), Vector3(0.2, 0.15, 0.12), Color("f7f3e6"))
	for hit in [false, true]:
		k = kits[Part.HIT if hit else Part.AWAKE]
		for s in [-1.0, 1.0]:
			if hit:
				for r in [-32.0, 32.0]:
					k.box(o + Vector3(s * 0.145, 0.11, 0.36), Vector3(0.2, 0.05, 0.06), DARK, Vector3(0, s * 14, r))
			else:
				k.ball(o + Vector3(s * 0.135, 0.1, 0.293), Vector3(0.118, 0.135, 0.085), Color.WHITE, Vector3.ZERO, 9)
				k.ball(o + Vector3(s * 0.126, 0.095, 0.364), Vector3(0.052, 0.063, 0.029), DARK, Vector3.ZERO, 7)
				if teta:
					k.ball(o + Vector3(s * 0.135, 0.185, 0.308), Vector3(0.123, 0.056, 0.08), accent.lerp(Color("5fa8d8"), 0.6), Vector3.ZERO, 7)
				k.box(o + Vector3(s * 0.146, 0.275, 0.32), Vector3(0.2, 0.035 if teta else 0.055, 0.055), hair.darkened(0.2), Vector3(0, s * 14, s * -8))
		if hit or role in ["singer", "accordion"]:
			k.ball(o + Vector3(0, -0.235, 0.297), Vector3(0.135, 0.11, 0.08), Color("7a1f2b"), Vector3.ZERO, 8)
			k.box(o + Vector3(0, -0.165, 0.355), Vector3(0.15, 0.035, 0.03), Color.WHITE)
		else:
			k.ball(o + Vector3(0, -0.215, 0.33), Vector3(0.1, 0.045, 0.045) if teta else Vector3(0.1, 0.022, 0.035), Color("d42f4d") if teta else Color("8c3a34"), Vector3.ZERO, 7)

# --------------------------------------------------------------- animation ---

static func _toward(d: Vector3) -> Quaternion:
	d = d.normalized()
	if d.y > 0.999:
		return Quaternion(Vector3.RIGHT, PI)
	return Quaternion(Vector3.DOWN, d)

static func _v4(q: Quaternion) -> Vector4:
	return Vector4(q.x, q.y, q.z, q.w)

func _process(dt: float) -> void:
	_t += dt
	var l := Vector3(-0.3, -1, 0.12)
	var r := Vector3(0.3, -1, 0.12)
	var legs := Vector2.ZERO
	var head := Vector3(0, look, 0)
	var item := 0
	var hop := 0.0
	var spin := 0.0
	var lean := 0.0
	var lay := 0.0
	var fast := 12.0
	_walk += dt * 10.5
	if act == WeddingSim.Act.NONE and role == "":
		if speed > 0.4:
			var s := sin(_walk)
			legs = Vector2(s, -s) * 0.62
			l = Vector3(-0.28, -1, 0.05 - s * 0.55)
			r = Vector3(0.28, -1, 0.05 + s * 0.55)
			hop = absf(cos(_walk)) * 0.05
			lean = sin(_walk) * 0.05
			fast = 30.0
		else:
			hop = sin(_t * 2.1) * 0.012
			head.y += sin(_t * 0.7 + style) * 0.25
	match act:
		WeddingSim.Act.EAT, WeddingSim.Act.CAKE:
			item = 2
			var bite := 0.5 - 0.5 * cos(act_t * 9.0)
			r = Vector3(0.05, -0.5, 0.9).lerp(Vector3(-0.55, 0.18, 0.75), bite)
			head.x = 0.2 + 0.12 * sin(act_t * 18.0)
		WeddingSim.Act.DRINK:
			item = 1
			var up := smoothstep(0.1, 0.4, act_t) - smoothstep(1.15, 1.4, act_t)
			r = Vector3(0.1, -0.5, 0.9).lerp(Vector3(-0.5, 0.2, 0.75), up)
			head.x = -0.45 * up
		WeddingSim.Act.GIFT:
			item = 3 if act_t > 0.45 else 0
			r = Vector3(-0.1, -0.35, 1).lerp(Vector3(-0.2, -0.5, 0.6), smoothstep(0.5, 1.0, act_t))
			l = Vector3(0.1, -0.5, 0.9)
			head.x = 0.3
		WeddingSim.Act.CLAP:
			var c := absf(sin(act_t * 11.0)) * 0.4
			l = Vector3(0.55 - c, -0.1, 0.9)
			r = Vector3(-0.55 + c, -0.1, 0.9)
		WeddingSim.Act.DANCE:
			var d := _dance()
			l = d[0]
			r = d[1]
			legs = d[2]
			hop = d[3]
			spin = d[4]
			lean = d[5]
			fast = 16.0
		WeddingSim.Act.SLAP:
			var k := smoothstep(0.16, 0.34, act_t)
			r = Vector3(1.0, 0.25, -0.6).lerp(Vector3(-0.75, 0.1, 0.9), k)
			l = Vector3(-0.8, -0.5, -0.2)
			spin = lerpf(-0.5, 0.7, k) * (1.0 - smoothstep(0.55, 0.8, act_t))
			legs = Vector2(0.3, -0.4)
			fast = 40.0
		WeddingSim.Act.DOWN:
			lay = smoothstep(0.0, 0.32, act_t) - smoothstep(2.0, 2.5, act_t)
			hop = maxf(sin(clampf(act_t / 0.42, 0.0, 1.0) * PI), 0.0) * 0.8 + maxf(sin(clampf((act_t - 0.42) / 0.26, 0.0, 1.0) * PI), 0.0) * 0.18
			l = Vector3(-1, 0.7, 0.3)
			r = Vector3(1, 0.5, 0.3)
			legs = Vector2(-0.9, -0.4) * lay
			head.z = 0.3
			fast = 25.0
		WeddingSim.Act.WOW:
			l = Vector3(0.45, 0.35, 0.8)
			r = Vector3(-0.45, 0.35, 0.8)
			hop = maxf(sin(act_t * 9.0), 0.0) * 0.12 * (1.0 - smoothstep(0.0, 0.7, act_t))
		WeddingSim.Act.POSE:
			head = Vector3(-0.25, 0, 0.12 if style % 2 else -0.12)
			if style % 3 == 0:
				r = Vector3(0.55, 1, 0.3)
			elif style % 3 == 1:
				l = Vector3(-0.8, -0.2, 0.5)
				r = Vector3(0.8, -0.2, 0.5)
			else:
				r = Vector3(-0.3, -0.35, 0.9)
	match role:
		"bride", "groom":
			l = Vector3(-0.25, 0.25, 1)
			r = Vector3(0.1, -0.1, 1)
			hop = absf(sin(beat * PI)) * 0.07
			legs = Vector2(sin(beat * PI), -sin(beat * PI)) * 0.25
		"photo":
			l = Vector3(0.35, 0.45, 1)
			r = Vector3(-0.35, 0.45, 1)
			lean = sin(_t * 1.3) * 0.05
		"accordion":
			var o := sin(beat * PI) * 0.14
			l = Vector3(-0.12 - o, -0.35, 1)
			r = Vector3(0.12 + o, -0.35, 1)
			head.z = sin(beat * PI) * 0.16
			hop = absf(sin(beat * PI)) * 0.04
		"singer":
			l = Vector3(-0.8, 0.5 + sin(beat * PI * 0.5) * 0.4, 0.4)
			r = Vector3(-0.42, 0.2, 0.9)
			head.x = -0.15
			hop = absf(sin(beat * PI)) * 0.05
		"drummer":
			l = Vector3(-0.3, 0.1 + maxf(sin(beat * TAU), 0.0) * 0.7, 1)
			r = Vector3(0.3, 0.1 + maxf(-sin(beat * TAU), 0.0) * 0.7, 1)
			head.x = sin(beat * TAU) * 0.12
	var a := 1.0 - exp(-fast * dt)
	_dir[0] = _dir[0].slerp(l.normalized(), a) if _dir[0].dot(l.normalized()) > -0.98 else l.normalized()
	_dir[1] = _dir[1].slerp(r.normalized(), a) if _dir[1].dot(r.normalized()) > -0.98 else r.normalized()
	_legs = _legs.lerp(legs, a)
	_head = _head.lerp(head, 1.0 - exp(-9.0 * dt))
	_lay = lay
	material.set_shader_parameter("q_l", _v4(_toward(_dir[0])))
	material.set_shader_parameter("q_r", _v4(_toward(_dir[1])))
	material.set_shader_parameter("q_head", _v4(Quaternion.from_euler(_head)))
	material.set_shader_parameter("legs", _legs)
	material.set_shader_parameter("show", Vector3(1.0 if act == WeddingSim.Act.DOWN else 0.0, item, 0))
	_mesh.transform = Transform3D(Basis.from_euler(Vector3(-lay * 1.45, spin, lean)), Vector3(0, hop + lay * 0.3, 0))

## Four ways to dance; in the polka everybody hops to the beat.
func _dance() -> Array:
	var b := beat * PI
	var s := sin(b)
	var h := absf(s) * (0.2 if polka else 0.09)
	var kick := Vector2(maxf(s, 0.0), maxf(-s, 0.0)) * (-0.9 if polka else -0.45)
	match style % 4:
		0: return [Vector3(-0.5, 1, 0.2 + s * 0.3), Vector3(0.5, 1, 0.2 - s * 0.3), kick, h, 0.0, s * 0.12]
		1: return [Vector3(-0.9, -0.3, 0.3), Vector3(0.6, 0.9, 0.2), kick, h, beat * PI * 0.5 if polka else s * 0.5, 0.0]
		2: return [Vector3(-0.9, 0.2 + s * 0.6, 0.35), Vector3(0.9, 0.2 - s * 0.6, 0.35), kick, h, 0.0, s * 0.2]
	return [Vector3(-0.35, -0.2 + s * 0.5, 0.9), Vector3(0.35, -0.2 - s * 0.5, 0.9), kick, h, s * 0.35, 0.0]
