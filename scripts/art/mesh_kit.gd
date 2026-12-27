class_name MeshKit
extends RefCounted
## Builds smooth, vertex-coloured meshes in code. All art shares one material,
## so draw calls and texture memory stay very low on TV hardware.
##
## var k := MeshKit.new()
## k.ball(Vector3.ZERO, Vector3(1, 0.8, 1), Color.RED)
## add_child(k.instance())

static var _mat: StandardMaterial3D
static var _glow: StandardMaterial3D

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()

static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.85
		_mat.metallic_specular = 0.25
	return _mat

## Unshaded variant for collectibles, crystals and telegraphs.
static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow

## Surface of revolution from a profile of (radius, height) points, bottom to top.
func lathe(xf: Transform3D, profile: PackedVector2Array, color: Color, seg := 12, top_color: Variant = null) -> MeshKit:
	var base := _v.size()
	var rows := profile.size()
	var nb := xf.basis.inverse().transposed()
	for r in rows:
		var p := profile[r]
		var prev := profile[maxi(r - 1, 0)]
		var next := profile[mini(r + 1, rows - 1)]
		var tan := next - prev
		var nrm := Vector2(tan.y, -tan.x).normalized()
		var col: Color = color
		if top_color != null:
			col = color.lerp(top_color, float(r) / (rows - 1))
		for s in seg + 1:
			var a := TAU * s / seg
			_v.append(xf * Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
			_n.append((nb * Vector3(cos(a) * nrm.x, nrm.y, sin(a) * nrm.x)).normalized())
			_c.append(col)
	var flip := xf.basis.determinant() < 0.0
	for r in rows - 1:
		for s in seg:
			var a := base + r * (seg + 1) + s
			var b := a + seg + 1
			# Godot front faces are clockwise.
			if flip:
				_i.append_array([a, a + 1, b, a + 1, b + 1, b])
			else:
				_i.append_array([a, b, a + 1, a + 1, b, b + 1])
	return self

static func _xf(pos: Vector3, rot_deg: Vector3, scl := Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(scl)
	return Transform3D(b, pos)

## Ellipsoid with half-extents `r`.
func ball(pos: Vector3, r: Vector3, color: Color, rot_deg := Vector3.ZERO, seg := 12, top_color: Variant = null) -> MeshKit:
	var rows := maxi(5, seg / 2 + 2)
	var pr := PackedVector2Array()
	for k in rows:
		var a := -PI / 2.0 + PI * k / (rows - 1)
		pr.append(Vector2(maxf(cos(a), 0.0), sin(a)))
	return lathe(_xf(pos, rot_deg, r), pr, color, seg, top_color)

## Tapered cylinder centred on `pos`, along local Y, with closed rounded ends.
func tube(pos: Vector3, bottom_r: float, top_r: float, height: float, color: Color, rot_deg := Vector3.ZERO, seg := 10, top_color: Variant = null) -> MeshKit:
	var h := height / 2.0
	var bev := minf(minf(bottom_r, top_r) * 0.35, h * 0.5)
	var pr := PackedVector2Array([
		Vector2(0, -h), Vector2(maxf(bottom_r - bev, 0), -h), Vector2(bottom_r, -h + bev),
		Vector2(top_r, h - bev), Vector2(maxf(top_r - bev, 0), h), Vector2(0, h)])
	return lathe(_xf(pos, rot_deg), pr, color, seg, top_color)

func cone(pos: Vector3, radius: float, height: float, color: Color, rot_deg := Vector3.ZERO, seg := 10) -> MeshKit:
	var h := height / 2.0
	var pr := PackedVector2Array([Vector2(0, -h), Vector2(radius, -h), Vector2(radius * 0.08, h), Vector2(0, h)])
	return lathe(_xf(pos, rot_deg), pr, color, seg)

## Box of full size `size`; flat shaded.
func box(pos: Vector3, size: Vector3, color: Color, rot_deg := Vector3.ZERO, top_color: Variant = null) -> MeshKit:
	var xf := _xf(pos, rot_deg)
	var h := size / 2.0
	for f in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(f.y, f.z, f.x)
		var w: Vector3 = f.cross(u)
		var base := _v.size()
		var col: Color = top_color if (top_color != null and f == Vector3.UP) else color
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_v.append(xf * ((f + u * q.x + w * q.y) * h))
			_n.append((xf.basis * f).normalized())
			_c.append(col)
		_i.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	return self

## Flat leaf / gill blade: a squashed, pointed ellipsoid from `from` to `to`.
func blade(from: Vector3, to: Vector3, width: float, thick: float, color: Color) -> MeshKit:
	var d := to - from
	var len := d.length()
	var y := d / len
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y)
	var xf := Transform3D(Basis(x * width, y * len, z * thick), from)
	var pr := PackedVector2Array([Vector2(0, 0), Vector2(0.6, 0.15), Vector2(1, 0.45), Vector2(0.7, 0.75), Vector2(0, 1)])
	return lathe(xf, pr, color, 6)

func mesh(glow := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, glow_material() if glow else material())
	return m

func instance(glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(glow)
	return mi
