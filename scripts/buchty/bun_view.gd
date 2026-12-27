class_name BunView
extends Node3D
## Draws one simulated bun: soft balls on the ragdoll points, stretched limbs between them.

const P := BuchtySim.P
const LIMBS := [[P.CHEST, P.HAND_L], [P.CHEST, P.HAND_R], [P.HIP, P.FOOT_L], [P.HIP, P.FOOT_R]]
const DOUGH := Color("f0b565")

var bun: BuchtySim.Bun
var color: Color
var _body: MeshInstance3D
var _head: MeshInstance3D
var _awake: MeshInstance3D
var _asleep: MeshInstance3D
var _ends: Array[MeshInstance3D] = []
var _limbs: Array[MeshInstance3D] = []
var _shadow: MeshInstance3D
var _ring: MeshInstance3D
var _stars: MeshInstance3D
var _t := 0.0

static func make(b: BuchtySim.Bun, c: Color) -> BunView:
	var v := BunView.new()
	v.bun = b
	v.color = c
	return v

func _part(k: MeshKit, glow := false) -> MeshInstance3D:
	var mi := k.instance(glow)
	add_child(mi)
	return mi

func _ready() -> void:
	var jam := color
	var k := MeshKit.new().skin(MeshKit.Tex.DOUGH)
	k.ball(Vector3(0, -0.02, 0), Vector3(0.41, 0.47, 0.37), DOUGH, Vector3.ZERO, 16)
	k.skin(MeshKit.Tex.PLAIN)
	k.ball(Vector3(0, -0.2, 0), Vector3(0.43, 0.24, 0.39), jam, Vector3.ZERO, 16)       # shorts of icing
	k.skin(MeshKit.Tex.DOUGH)
	k.ball(Vector3(0, 0.03, -0.24), Vector3(0.24, 0.27, 0.17), Color("fbdda6"), Vector3.ZERO, 12)
	_body = _part(k)
	k = MeshKit.new().skin(MeshKit.Tex.DOUGH)
	k.ball(Vector3.ZERO, Vector3(0.44, 0.38, 0.42), DOUGH, Vector3.ZERO, 18)
	k.skin(MeshKit.Tex.PLAIN)
	# Icing cap with drips and sprinkles: the player colour, seen from above.
	k.ball(Vector3(0, 0.1, 0.1), Vector3(0.47, 0.35, 0.41), jam, Vector3.ZERO, 18)
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		k.ball(Vector3(cos(a) * 0.4, 0.02 if sin(a) > -0.4 else 0.2, sin(a) * 0.36 + 0.1), Vector3(0.1, 0.13 + 0.05 * (i % 3), 0.1), jam, Vector3.ZERO, 8)
	for i in 9:
		var a := i * 2.4
		var r := 0.09 + 0.028 * i
		k.box(Vector3(cos(a) * r, 0.45 - r * r * 0.95, sin(a) * r + 0.1), Vector3(0.09, 0.035, 0.035), [Color.WHITE, Color("ffe066"), jam.lightened(0.6)][i % 3], Vector3(0, i * 50, 0))
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.27, -0.12, -0.31), Vector3(0.07, 0.045, 0.04), Color("f2856d"), Vector3.ZERO, 8)
	_head = _part(k)
	k = MeshKit.new()
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.165, 0.06, -0.37), Vector3(0.15, 0.17, 0.11), Color.WHITE, Vector3.ZERO, 12)
		k.ball(Vector3(s * 0.15, 0.08, -0.455), Vector3(0.08, 0.1, 0.045), Color("2a1a22"), Vector3.ZERO, 10)
		k.box(Vector3(s * 0.165, 0.225, -0.38), Vector3(0.2, 0.05, 0.06), Color("5a3320"), Vector3(0, 0, s * 18))
	k.ball(Vector3(0, -0.17, -0.38), Vector3(0.09, 0.03, 0.03), Color("7a2f2a"), Vector3.ZERO, 8)
	_awake = k.instance()
	_head.add_child(_awake)
	k = MeshKit.new()
	for s in [-1.0, 1.0]:
		for r in [-45.0, 45.0]:
			k.box(Vector3(s * 0.17, 0.09, -0.42), Vector3(0.26, 0.065, 0.08), Color("2a1a22"), Vector3(0, 0, r))
	k.ball(Vector3(0, -0.17, -0.38), Vector3(0.08, 0.08, 0.04), Color("7a2f2a"), Vector3.ZERO, 10)
	_asleep = k.instance()
	_head.add_child(_asleep)
	for i in 4:
		k = MeshKit.new()
		if i < 2:
			k.ball(Vector3.ZERO, Vector3(0.2, 0.19, 0.2), jam.lightened(0.12), Vector3.ZERO, 12)
		else:
			k.ball(Vector3(0, -0.02, -0.06), Vector3(0.17, 0.15, 0.24), Color("7a4526"), Vector3.ZERO, 10)
		_ends.append(_part(k))
		k = MeshKit.new().skin(MeshKit.Tex.DOUGH)
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.12, 0), Vector2(0.1, 0.5), Vector2(0.11, 1)]), DOUGH.darkened(0.06), 8)
		_limbs.append(_part(k))
	k = MeshKit.new()
	for i in 4:
		var a := TAU * i / 4.0
		k.ball(Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3.ONE * 0.085, Color("ffe14d"), Vector3.ZERO, 6)
	_stars = _part(k, true)
	_ring = _part(MeshKit.new().lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.8, 0), Vector2(0.8, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0)]), color, 26), true)
	_shadow = _part(MeshKit.new().lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.6, 0), Vector2(0, 0.001)]), Color.BLACK, 16))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.15, 0.05, 0.02, 0.4)
	_shadow.material_override = m
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Basis whose -Z looks along `f` and whose Y is close to `up`.
static func _frame(up: Vector3, f: Vector3) -> Basis:
	up = up.normalized()
	var x := f.cross(up)
	if x.length() < 0.05:
		x = Vector3.RIGHT.cross(up)
	x = x.normalized()
	return Basis(x, up, x.cross(up))

func _process(dt: float) -> void:
	_t += dt
	visible = bun.alive
	if not visible:
		return
	var p := bun.pos
	var spine := p[P.CHEST] - p[P.HIP]
	_body.transform = Transform3D(_frame(spine, bun.facing), (p[P.HIP] + p[P.CHEST]) / 2.0)
	var neck := p[P.HEAD] - p[P.CHEST]
	# Chin up a little, so faces read from the high camera.
	_head.transform = Transform3D(_frame(neck, bun.facing) * Basis(Vector3.RIGHT, 0.5), p[P.HEAD])
	var out := bun.ko > 0.0 or not bun.supported
	_awake.visible = not out
	_asleep.visible = out
	# Hit bun squashes for a moment.
	if bun.limp > 0.0 and not out:
		_head.scale = Vector3(1.12, 0.88, 1.12)
	for i in 4:
		var from := p[LIMBS[i][0]]
		var to := p[LIMBS[i][1]]
		if i < 2:
			from += _body.basis.x * (-0.3 if i == 0 else 0.3) + _body.basis.y * 0.02
		else:
			from += _body.basis.x * (-0.17 if i == 2 else 0.17)
		var d := to - from
		var b := _frame(d, bun.facing)
		_limbs[i].transform = Transform3D(Basis(b.x, b.y * maxf(d.length(), 0.05), b.z), from)
		var big := 1.5 if i < 2 and bun.punch >= 0.0 and bun.arm == i else 1.0
		_ends[i].transform = Transform3D(_frame(Vector3.UP if i >= 2 and not out else d, bun.facing).scaled(Vector3.ONE * big), to)
	_stars.visible = bun.ko > 0.0 and bun.supported
	_stars.position = p[P.HEAD] + Vector3.UP * 0.5
	_stars.rotation.y = _t * 5.0
	var over := BuchtySim.on_table(p[P.HIP])
	_ring.visible = over
	_shadow.visible = over
	_ring.position = Vector3(p[P.HIP].x, 0.02, p[P.HIP].z)
	_shadow.position = Vector3(p[P.HIP].x, 0.03, p[P.HIP].z)
	_shadow.scale = Vector3.ONE * clampf(1.25 - p[P.HIP].y * 0.25, 0.5, 1.2)
