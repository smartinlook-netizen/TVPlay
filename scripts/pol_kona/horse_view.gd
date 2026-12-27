class_name HorseView
extends Node3D
## The two-part horse costume. Legs, head and tail are ordinary nodes; the body
## between the two people is one mesh that the graphics chip bends and stretches.

const DARK := Color("2b1c22")
const COAT := Color("c98a4b")
const MANE := Color("5b2f1e")
const HALF_X := 0.95                      # the halves sit at x = +-0.95 in the resting shape
const HIP := 1.05
const HEIGHT := 1.45

const UNIFORMS := """
uniform vec3 fp = vec3(0.95, 0.0, 0.0);
uniform vec3 rp = vec3(-0.95, 0.0, 0.0);
uniform vec3 fd = vec3(1.0, 0.0, 0.0);
uniform vec3 rd = vec3(1.0, 0.0, 0.0);
uniform vec2 roll = vec2(0.0);
uniform float thin = 1.0;
uniform float sag = 0.0;
"""
const BEND := """
	float s = clamp((VERTEX.x + 0.95) / 1.9, 0.0, 1.0);
	float len = distance(fp, rp);
	vec3 m0 = rd * len * 0.8;
	vec3 m1 = fd * len * 0.8;
	float s2 = s * s;
	float s3 = s2 * s;
	vec3 mid = (2.0 * s3 - 3.0 * s2 + 1.0) * rp + (s3 - 2.0 * s2 + s) * m0 + (3.0 * s2 - 2.0 * s3) * fp + (s3 - s2) * m1;
	vec3 tan = normalize((6.0 * s2 - 6.0 * s) * rp + (3.0 * s2 - 4.0 * s + 1.0) * m0 + (6.0 * s - 6.0 * s2) * fp + (3.0 * s2 - 2.0 * s) * m1);
	mid += tan * (VERTEX.x - clamp(VERTEX.x, -0.95, 0.95));
	float belly = 4.0 * s * (1.0 - s);
	mid.y -= belly * sag;
	float k = mix(1.0, thin, belly);
	float r = mix(roll.x, roll.y, s);
	vec3 side = normalize(cross(tan, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, tan);
	vec3 up2 = up * cos(r) + side * sin(r);
	vec3 side2 = side * cos(r) - up * sin(r);
	VERTEX = mid + (side2 * VERTEX.z + up2 * VERTEX.y) * k;
	NORMAL = normalize(tan * NORMAL.x + side2 * NORMAL.z + up2 * NORMAL.y);
"""

var material: ShaderMaterial
var halves: Array[Node3D] = []
var head: Node3D
var mouth: Node3D
var tail: Node3D
var _legs: Array = []                     # per half: [[hip, knee], [hip, knee]]
var _phase := [0.0, 0.0]
var _swing := [0.0, 0.0]
var _nod := 0.0
var _nod_v := 0.0
var _tail := 0.0
var _tail_v := 0.0
var _roll := 0.0
var _speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _t := 0.0

func _ready() -> void:
	material = ShaderMaterial.new()
	material.set_shader_parameter("skins", MeshKit.skin_texture())
	dress(SettingsManager.get_value("textures"))
	var body := MeshInstance3D.new()
	body.mesh = body_kit().mesh()
	body.mesh.surface_set_material(0, material)
	body.custom_aabb = AABB(Vector3(-40, -1, -12), Vector3(80, 5, 32))   # moved by the shader, so never cull it
	add_child(body)
	for i in 2:
		var h := Node3D.new()
		add_child(h)
		halves.append(h)
		var pair := []
		for s in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(0, HIP - HEIGHT, s * 0.25)
			h.add_child(hip)
			hip.add_child(leg_kit(i, 0).instance())
			var knee := Node3D.new()
			knee.position = Vector3(0, -0.45, 0)
			hip.add_child(knee)
			knee.add_child(leg_kit(i, 1).instance())
			pair.append([hip, knee])
		_legs.append(pair)
	head = Node3D.new()
	head.position = Vector3(0.3, 0.2, 0)
	halves[0].add_child(head)
	head.add_child(head_kit(COAT, MANE, false).instance())
	mouth = Node3D.new()
	mouth.position = Vector3(1.4, 0.92, 0.0)
	head.add_child(mouth)
	tail = Node3D.new()
	tail.position = Vector3(-0.5, 0.2, 0)
	halves[1].add_child(tail)
	tail.add_child(tail_kit(MANE, false).instance())

## Sackcloth or plain colours.
func dress(textures: bool) -> void:
	var rich := SettingsManager.shadows_enabled()
	var code := MeshKit.skin_shader(rich) if textures else (MeshKit.RICH.replace("void fragment", "void vertex() {\n}\nvoid fragment") if rich else MeshKit.FAST)
	var sh := Shader.new()
	sh.code = code.replace("void vertex() {", UNIFORMS + "void vertex() {" + BEND)
	material.shader = sh

## Body in the resting shape, centre line at y = 0.
static func body_kit() -> MeshKit:
	var k := MeshKit.new().skin(MeshKit.Tex.CLOTH)
	k.snake([Vector3(-1.5, 0, 0), Vector3(-1.44, 0, 0), Vector3(-1.15, 0, 0), Vector3(-0.65, 0, 0), Vector3(-0.25, 0, 0), Vector3(0.25, 0, 0), Vector3(0.65, 0, 0), Vector3(1.13, 0, 0), Vector3(1.45, 0, 0), Vector3(1.53, 0, 0)],
		[0.0, 0.34, 0.57, 0.6, 0.54, 0.54, 0.58, 0.57, 0.36, 0.0], COAT, 20)
	for i in 14:                              # stitches
		var a := TAU * i / 14
		k.box(Vector3(0, sin(a) * 0.545, cos(a) * 0.545), Vector3(0.2, 0.045, 0.045), Color("fff3d6"), Vector3(rad_to_deg(-a), 0, 0))
	for s in [-1.0, 1.0]:
		k.skin(MeshKit.Tex.CLOTH)
		k.box(Vector3(-1.05, 0.16, s * 0.55), Vector3(0.4, 0.34, 0.16), Color("d9455a") if s > 0 else Color("4f8fc0"), Vector3(s * -14, 0, 8))
		k.skin(MeshKit.Tex.PLAIN)
		for x in [0.98, -0.6]:                # the people look out
			var at := Vector3(x, 0.1, s * 0.5)
			k.ball(at, Vector3(0.24, 0.17, 0.13), DARK, Vector3.ZERO, 12)
			for e in [-1.0, 1.0]:
				k.ball(at + Vector3(e * 0.1, 0.01, s * 0.1), Vector3(0.09, 0.1, 0.06), Color.WHITE, Vector3.ZERO, 9)
				k.ball(at + Vector3(e * 0.1 + 0.03, 0, s * 0.15), Vector3(0.038, 0.045, 0.02), DARK, Vector3.ZERO, 6)
	return k

static func leg_kit(half: int, part: int) -> MeshKit:
	var trousers: Color = [Color("39517e"), Color("7a3f8f")][half]
	var shoe: Color = [Color("e8432f"), Color("37a86b")][half]
	var k := MeshKit.new().skin(MeshKit.Tex.CLOTH)
	if part == 0:
		k.snake([Vector3(0, 0.1, 0), Vector3(0, -0.2, 0), Vector3(0, -0.5, 0)], [0.2, 0.2, 0.165], trousers, 9)
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0)), PackedVector2Array([Vector2(0.3, 0), Vector2(0.27, 0.2), Vector2(0.2, 0.42)]), COAT, 10)
		for i in 7:
			var a := TAU * i / 7
			k.cone(Vector3(cos(a) * 0.29, -0.25, sin(a) * 0.29), 0.1, 0.16, COAT, Vector3(180, 0, 0), 4)
		return k
	k.ball(Vector3.ZERO, Vector3.ONE * 0.165, trousers, Vector3.ZERO, 9)
	k.snake([Vector3.ZERO, Vector3(0, -0.2, 0), Vector3(0, -0.42, 0)], [0.165, 0.16, 0.15], trousers, 9)
	k.skin(MeshKit.Tex.PLAIN)
	k.tube(Vector3(0, -0.4, 0), 0.13, 0.13, 0.1, Color.WHITE, Vector3.ZERO, 9)
	k.ball(Vector3(0.1, -0.5, 0), Vector3(0.27, 0.12, 0.15), shoe, Vector3.ZERO, 11)
	k.ball(Vector3(0.1, -0.56, 0), Vector3(0.28, 0.04, 0.16), Color.WHITE, Vector3.ZERO, 10)
	return k

static func head_kit(coat: Color, mane: Color, real: bool) -> MeshKit:
	var k := MeshKit.new().skin(MeshKit.Tex.FUR if real else MeshKit.Tex.CLOTH)
	k.snake([Vector3(-0.18, -0.1, 0), Vector3(0.12, 0.3, 0), Vector3(0.36, 0.78, 0), Vector3(0.52, 1.14, 0)], [0.4, 0.38, 0.29, 0.25], coat, 14)
	var h := Vector3(0.6, 1.3, 0)
	k.ball(h, Vector3(0.36, 0.35, 0.31), coat, Vector3.ZERO, 14)
	k.snake([h + Vector3(0.05, 0.02, 0), h + Vector3(0.4, -0.13, 0), h + Vector3(0.72, -0.24, 0), h + Vector3(0.94, -0.28, 0), h + Vector3(1.0, -0.29, 0)], [0.32, 0.27, 0.27, 0.2, 0.0], coat.lightened(0.12) if real else Color("fbe3bd"), 14)
	var pop := 1.0 if real else 1.35
	k.skin(MeshKit.Tex.PLAIN)
	for s in [-1.0, 1.0]:
		k.ball(h + Vector3(0.95, -0.17, s * 0.13), Vector3(0.05, 0.06, 0.05), DARK, Vector3.ZERO, 6)
		k.ball(h + Vector3(0.2, 0.18, s * 0.21), Vector3(0.15, 0.17, 0.14) * pop, Color.WHITE, Vector3.ZERO, 12)
		k.ball(h + Vector3(0.24, 0.17 + (0.0 if real else 0.05 * s), s * (0.21 + 0.135 * pop)), Vector3(0.065, 0.075, 0.03) * pop, DARK, Vector3.ZERO, 8)
		if real:
			k.ball(h + Vector3(0.2, 0.25, s * 0.225), Vector3(0.165, 0.11, 0.15), coat.darkened(0.12), Vector3.ZERO, 9)
		k.skin(MeshKit.Tex.FUR if real else MeshKit.Tex.CLOTH)
		k.snake([h + Vector3(-0.08, 0.28, s * 0.17), h + Vector3(-0.1, 0.5, s * 0.25), h + (Vector3(-0.05, 0.7, s * 0.24) if real or s < 0 else Vector3(-0.1, 0.4, s * 0.48))], [0.1, 0.13, 0.01], coat.darkened(0.06), 8)
		k.skin(MeshKit.Tex.PLAIN)
		if not real:
			for i in 4:
				k.box(h + Vector3(0.66 + i * 0.09, -0.4 - i * 0.018, s * (0.205 - i * 0.02)), Vector3(0.08, 0.16, 0.07), Color("fffdf2"), Vector3(0, s * -8 * i, 0))
	k.skin(MeshKit.Tex.FUR)
	for i in 7:
		var p := Vector3(-0.28, 0.35, 0).lerp(Vector3(0.38, 1.62, 0), i / 6.0)
		k.ball(p + Vector3(-0.05, 0, 0.04 * (i % 2)), Vector3(0.17, 0.2, 0.14), mane, Vector3(0, 0, 30), 9)
	k.ball(h + Vector3(0.12, 0.4, 0), Vector3(0.22, 0.13, 0.15), mane, Vector3(0, 0, -20), 9)
	return k

static func tail_kit(mane: Color, real: bool) -> MeshKit:
	var k := MeshKit.new().skin(MeshKit.Tex.FUR if real else MeshKit.Tex.CLOTH)
	k.snake([Vector3.ZERO, Vector3(-0.25, 0.12, 0), Vector3(-0.48, -0.05, 0), Vector3(-0.6, -0.5, 0), Vector3(-0.64, -0.8, 0)], [0.06, 0.13, 0.19, 0.13, 0.0], mane, 9)
	if not real:
		k.box(Vector3(0, 0.02, 0), Vector3(0.16, 0.26, 0.26), Color("e9e2d2"), Vector3(0, 0, 20))
	return k

## A real horse for the yard, everything in one kit.
static func real_kit(coat: Color, mane: Color, neck: float) -> MeshKit:
	var k := MeshKit.new().skin(MeshKit.Tex.FUR)
	var up := Vector3(0, HEIGHT, 0)
	k.snake([Vector3(-1.5, 0, 0) + up, Vector3(-1.44, 0, 0) + up, Vector3(-1.15, 0, 0) + up, Vector3(0, -0.05, 0) + up, Vector3(1.1, 0, 0) + up, Vector3(1.45, 0, 0) + up, Vector3(1.53, 0, 0) + up], [0.0, 0.34, 0.57, 0.53, 0.57, 0.36, 0.0], coat, 16)
	for x in [-0.95, 0.95]:
		for s in [-1.0, 1.0]:
			k.snake([Vector3(x, 1.15, s * 0.25), Vector3(x, 0.6, s * 0.27), Vector3(x, 0.1, s * 0.27)], [0.23, 0.16, 0.12], coat.darkened(0.08), 9)
			k.tube(Vector3(x, 0.1, s * 0.27), 0.16, 0.13, 0.2, DARK, Vector3.ZERO, 9)
	k.append(head_kit(coat, mane, true), Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(neck))), Vector3(1.25, HEIGHT + 0.15, 0)))
	k.append(tail_kit(mane, true), Transform3D(Basis.IDENTITY, Vector3(-1.45, HEIGHT + 0.2, 0)))
	return k

# --------------------------------------------------------------- animation ---

func pose(sim: HorseSim, mix: float, dt: float) -> void:
	_t += dt
	var lying := smoothstep(0.0, 0.25, sim.down) if sim.down > 0.0 else 0.0
	_roll = lerpf(_roll, lying * 1.35, 1.0 - exp(-14.0 * dt))
	var at: Array[Vector3] = []
	var dir: Array[Vector3] = []
	for i in 2:
		var h := sim.half[i]
		var p := h.old.lerp(h.pos, mix)
		var v := h.vel.length()
		var face := Vector2.from_angle(h.yaw)
		_phase[i] += dt * (h.vel.dot(face) * 3.1)
		_swing[i] = lerpf(_swing[i], clampf(v / 2.6, 0.0, 1.0), 1.0 - exp(-10.0 * dt))
		var bob: float = absf(sin(_phase[i])) * 0.09 * _swing[i]
		var y := HEIGHT + bob - _roll * 0.68
		if i == 1:
			y += sin(clampf(sim.kick / 0.5, 0.0, 1.0) * PI) * 0.35
		at.append(Vector3(p.x, y, p.y))
		dir.append(Vector3(face.x, 0, face.y))
		halves[i].transform = Transform3D(Basis.from_euler(Vector3(0, -h.yaw, 0)) * Basis.from_euler(Vector3(_roll * (1.0 if i == 0 else 0.8), 0, 0)), at[i])
		for s in 2:
			var a: float = sin(_phase[i] + PI * s) * 0.75 * _swing[i]
			var bend: float = maxf(cos(_phase[i] + PI * s), 0.0) * 0.9 * _swing[i]
			if _roll > 0.2:                   # legs in the air
				a = sin(_t * 17.0 + s * 2.0 + i) * 0.5
				bend = 0.6
			elif i == 1 and sim.kick > 0.0:
				a = -1.7 * sin(sim.kick / 0.5 * PI)
				bend = 0.1
			_legs[i][s][0].rotation.z = a
			_legs[i][s][1].rotation.z = -bend
	var len := at[0].distance_to(at[1])
	material.set_shader_parameter("fp", at[0])
	material.set_shader_parameter("rp", at[1])
	material.set_shader_parameter("fd", dir[0])
	material.set_shader_parameter("rd", dir[1])
	material.set_shader_parameter("roll", Vector2(_roll * 0.8, _roll))
	material.set_shader_parameter("thin", clampf(1.0 - (len - HorseSim.REST) * 0.36, 0.42, 1.25))
	material.set_shader_parameter("sag", clampf((HorseSim.REST - len) * 0.5, -0.05, 0.4))
	# Head and tail swing behind the movement like on springs.
	var graze := sim.half[0].act and sim.down <= 0.0
	var push: float = (sim.half[0].vel - _speed[0]).dot(Vector2.from_angle(sim.half[0].yaw))
	_speed[0] = sim.half[0].vel
	var want := -1.55 + sin(_t * 9.0) * 0.06 if graze else -0.1
	if sim.bite > 0.0:
		want -= 1.2
	_nod_v += ((want - _nod) * 170.0 - _nod_v * 11.0) * dt - push * -0.55
	_nod = clampf(_nod + _nod_v * dt, -1.9, 0.75)
	head.rotation.z = _nod
	var wag := sim.half[1].act and sim.down <= 0.0
	var turn := sim.half[1].vel.length() * 0.22
	_tail_v += ((-turn - _tail) * 60.0 - _tail_v * 6.0) * dt
	_tail += _tail_v * dt
	tail.rotation = Vector3(0, sin(_t * 11.0) * 0.7 if wag else sin(_t * 2.0) * 0.12, _tail)
