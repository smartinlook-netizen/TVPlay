class_name MeshKit
extends RefCounted
## Builds smooth, vertex-coloured meshes in code. All art shares one material,
## so draw calls and texture memory stay very low on TV hardware.
##
## var k := MeshKit.new()
## k.ball(Vector3.ZERO, Vector3(1, 0.8, 1), Color.RED)
## add_child(k.instance())

## Segment multiplier set by the graphics profile. Affects meshes built afterwards.
static var detail := 1.0

## Tiles of assets/textures/detail.png (tools/gen_textures.py).
enum Tex { WOOD, PLASTER, ROOF, STONE, BRICK, CLOTH, STRAW, LEAF, FUR, WATER, PLAIN, DAMASK, DOUGH, CERAMIC }
const SKIN_SIZE := [1.5, 3.0, 2.6, 2.4, 1.3, 0.9, 1.1, 1.5, 1.4, 3.4, 1.0, 2.7, 1.3, 2.4]     # metres per tile
const GRAIN := [Tex.WOOD, Tex.CLOTH, Tex.STRAW, Tex.FUR]     # runs along the longer side

static var _mat: ShaderMaterial
static var _skin_mat: ShaderMaterial
static var _skins := true
static var _glow: ShaderMaterial
static var _fast_shader: Shader
static var _rich_shader: Shader

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _u := PackedVector2Array()            # only for kits with a skin
var _skin := -1
var _turn := false
var _zoom := 1.0

## TV shader: sun, sky light and fog are worked out per vertex, so each pixel
## costs almost nothing. Light adds up in linear space, colours stay in sRGB
## because that is what the Compatibility renderer writes. `lit` = 0 for glowing things.
const FAST := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, specular_disabled;
uniform vec3 sun_dir = vec3(0.3, 0.8, 0.5);
uniform vec3 sun_color = vec3(0.7);
uniform vec3 ambient = vec3(0.3);
uniform vec3 fog_color = vec3(0.7);
uniform vec3 far_color = vec3(0.7);
uniform float fog_density = 0.006;
uniform float view_end = 160.0;
uniform float lit = 1.0;
varying vec3 shade;
varying vec4 haze;
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 light = pow(ambient * (1.0 + 0.2 * n.y) + sun_color * max(dot(n, sun_dir), 0.0), vec3(0.4545));
	shade = COLOR.rgb * mix(vec3(1.0), light, lit);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float fade = smoothstep(view_end * 0.6, view_end * 0.94, d);
	haze = vec4(mix(fog_color, far_color, fade), max(1.0 - exp(-d * fog_density), fade));
}
void fragment() {
	ALBEDO = mix(shade, haze.rgb, haze.a);
}"""

const RICH := """shader_type spatial;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}"""

## The same two shaders with one texture read per pixel. The tile number travels in
## the vertex colour's alpha; dark spots of the texture turn cooler, light ones warmer.
const SKIN_HEAD := """uniform sampler2DArray skins : filter_linear_mipmap, repeat_enable;
varying flat float tile;
vec3 paint(float t) {
	return mix(vec3(0.52, 0.55, 0.70), vec3(1.46, 1.43, 1.29), t);
}
void vertex() {
	tile = floor(COLOR.a * 15.0 + 0.5);
"""

static func skin_shader(rich: bool) -> String:
	if rich:
		return RICH.replace("void fragment() {", SKIN_HEAD + "}\nvoid fragment() {").replace("COLOR.rgb;", "COLOR.rgb * paint(texture(skins, vec3(UV, tile)).r);")
	return FAST.replace("void vertex() {", SKIN_HEAD).replace("mix(shade,", "mix(shade * paint(texture(skins, vec3(UV, tile)).r),")

static func skin_texture() -> TextureLayered:
	return load("res://assets/textures/detail.png")

## Material of kits that called skin(). With textures off it is the plain shader.
static func skin_material() -> ShaderMaterial:
	if _skin_mat == null:
		_skin_mat = ShaderMaterial.new()
		_skin_mat.set_shader_parameter("skins", skin_texture())
		set_skins(_skins)
	return _skin_mat

static func set_skins(on: bool) -> void:
	_skins = on
	if _skin_mat == null:
		return
	if on:
		var sh := Shader.new()
		sh.code = skin_shader(material().shader == _rich_shader)
		_skin_mat.shader = sh
	else:
		_skin_mat.shader = material().shader

static func material() -> ShaderMaterial:
	if _mat == null:
		_fast_shader = Shader.new()
		_fast_shader.code = FAST
		_rich_shader = Shader.new()
		_rich_shader.code = RICH
		_mat = ShaderMaterial.new()
		_mat.shader = _fast_shader
		_glow = ShaderMaterial.new()
		_glow.shader = _fast_shader
		_glow.set_shader_parameter("lit", 0.0)
	return _mat

## Unshaded variant for collectibles, crystals and telegraphs.
static func glow_material() -> ShaderMaterial:
	material()
	return _glow

## Rich = per-pixel light and real shadows (High profile only).
static func set_rich(on: bool) -> void:
	material().shader = _rich_shader if on else _fast_shader
	set_skins(_skins)

## Tells the TV shader about the scene's light. Call when a level or menu loads.
## `more` = further materials based on the TV shader.
static func set_light(sun: DirectionalLight3D, env: Environment, far_color: Color, view_end: float, more: Array = []) -> void:
	for m in [material(), glow_material(), skin_material()] + more:
		var c := sun.light_color.srgb_to_linear() * sun.light_energy
		m.set_shader_parameter("sun_dir", sun.basis.z)
		m.set_shader_parameter("sun_color", Vector3(c.r, c.g, c.b))
		c = env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
		m.set_shader_parameter("ambient", Vector3(c.r, c.g, c.b))
		c = env.fog_light_color
		m.set_shader_parameter("fog_color", Vector3(c.r, c.g, c.b))
		c = far_color
		m.set_shader_parameter("far_color", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("fog_density", env.fog_density)
		m.set_shader_parameter("view_end", view_end)

## Everything added from now on gets this texture. `turn` = rotated by a quarter, `zoom` = pattern this many times bigger.
func skin(id: Tex, turn := false, zoom := 1.0) -> MeshKit:
	assert(_skin >= 0 or _v.is_empty())
	_skin = id
	_turn = turn
	_zoom = zoom
	return self

func _size() -> float:
	return SKIN_SIZE[_skin] * _zoom

## Start of the pattern for one part: neighbours differ, and a wooden part sits in the middle of a board.
func _shift(pos: Vector3) -> Vector2:
	if not _skin in GRAIN:
		return Vector2.ZERO
	var a := fposmod(pos.x * 0.37 + pos.y * 0.61 + pos.z * 0.23, 1.0)
	var b := fposmod(pos.z * 0.43 + pos.y * 0.29 + pos.x * 0.17, 1.0)
	return Vector2(a, (floorf(b * 4.0) + 0.5) / 4.0 if _skin == Tex.WOOD else b)

func _uv(across: float, down: float) -> void:
	_u.append(Vector2(down, across) if _turn else Vector2(across, down))

func _tinted(c: Color) -> Color:
	return c if _skin < 0 else Color(c, _skin / 15.0)

static func _seg(n: int) -> int:
	return maxi(mini(n, 5), int(round(n * detail)))

## Surface of revolution from a profile of (radius, height) points, bottom to top.
func lathe(xf: Transform3D, profile: PackedVector2Array, color: Color, seg := 12, top_color: Variant = null) -> MeshKit:
	var base := _v.size()
	var rows := profile.size()
	var nb := xf.basis.inverse().transposed()
	color = _tinted(color)
	if top_color != null:
		top_color = _tinted(top_color)
	# Texture goes round a whole number of times, so there is no seam.
	var size := 1.0
	var round_u := 1.0
	var down := 0.0
	var wide := 0.0
	if _skin >= 0:
		size = _size()
		for p in profile:
			wide = maxf(wide, p.x)
		wide *= (xf.basis.x.length() + xf.basis.z.length()) / 2.0
		round_u = maxf(roundf(TAU * wide / size), 1.0)
	for r in rows:
		var p := profile[r]
		if _skin >= 0 and r > 0:
			down -= Vector2((p.x - profile[r - 1].x) * xf.basis.x.length(), (p.y - profile[r - 1].y) * xf.basis.y.length()).length() / size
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
			if _skin >= 0:
				if rows == 2:                 # flat disc: seen from above
					_uv(cos(a) * p.x * xf.basis.x.length() / size, sin(a) * p.x * xf.basis.z.length() / size)
				else:
					_uv(round_u * s / seg, down)
			_n.append((nb * Vector3(cos(a) * nrm.x, nrm.y, sin(a) * nrm.x)).normalized())
			_c.append(col)
	var flip := xf.basis.determinant() < 0.0
	for r in rows - 1:
		var low := profile[r].x > 0.0001       # false: the ring is a single point
		var high := profile[r + 1].x > 0.0001
		for s in seg:
			var a := base + r * (seg + 1) + s
			var b := a + seg + 1
			# Godot front faces are clockwise.
			if low:
				_i.append_array([a, b, a + 1] if flip else [a, a + 1, b])
			if high:
				_i.append_array([a + 1, b, b + 1] if flip else [a + 1, b + 1, b])
	return self

static func _xf(pos: Vector3, rot_deg: Vector3, scl := Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(scl)
	return Transform3D(b, pos)

## Ellipsoid with half-extents `r`.
func ball(pos: Vector3, r: Vector3, color: Color, rot_deg := Vector3.ZERO, seg := 12, top_color: Variant = null) -> MeshKit:
	seg = _seg(seg)
	var rows := maxi(4 if detail < 0.9 else 5, seg / 2 + (1 if detail < 0.9 else 2))
	var pr := PackedVector2Array()
	for k in rows:
		var a := -PI / 2.0 + PI * k / (rows - 1)
		pr.append(Vector2(maxf(cos(a), 0.0), sin(a)))
	return lathe(_xf(pos, rot_deg, r), pr, color, seg, top_color)

## Tapered cylinder centred on `pos`, along local Y, with closed rounded ends.
func tube(pos: Vector3, bottom_r: float, top_r: float, height: float, color: Color, rot_deg := Vector3.ZERO, seg := 10, top_color: Variant = null) -> MeshKit:
	seg = _seg(seg)
	var h := height / 2.0
	var bev := minf(minf(bottom_r, top_r) * 0.35, h * 0.5)
	var pr := PackedVector2Array([
		Vector2(0, -h), Vector2(maxf(bottom_r - bev, 0), -h), Vector2(bottom_r, -h + bev),
		Vector2(top_r, h - bev), Vector2(maxf(top_r - bev, 0), h), Vector2(0, h)])
	return lathe(_xf(pos, rot_deg), pr, color, seg, top_color)

func cone(pos: Vector3, radius: float, height: float, color: Color, rot_deg := Vector3.ZERO, seg := 10) -> MeshKit:
	seg = _seg(seg)
	var h := height / 2.0
	var pr := PackedVector2Array([Vector2(0, -h), Vector2(radius, -h), Vector2(radius * 0.08, h), Vector2(0, h)])
	return lathe(_xf(pos, rot_deg), pr, color, seg)

## Box of full size `size`; flat shaded.
func box(pos: Vector3, size: Vector3, color: Color, rot_deg := Vector3.ZERO, top_color: Variant = null) -> MeshKit:
	var xf := _xf(pos, rot_deg)
	var h := size / 2.0
	color = _tinted(color)
	if top_color != null:
		top_color = _tinted(top_color)
	var shift := _shift(pos)
	for f in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(f.y, f.z, f.x)
		var w: Vector3 = f.cross(u)
		var base := _v.size()
		var col: Color = top_color if (top_color != null and f == Vector3.UP) else color
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_v.append(xf * ((f + u * q.x + w * q.y) * h))
			if _skin >= 0:
				var at: Vector3 = (f + u * q.x + w * q.y) * h
				# Side faces: along x or z, then down. Top and bottom: x, then z.
				var t := Vector2(at.z if f.x != 0.0 else at.x, at.z if f.y != 0.0 else -at.y)
				var face := Vector2(size.z if f.x != 0.0 else size.x, size.z if f.y != 0.0 else size.y)
				if _skin in GRAIN and face.y > face.x:
					t = Vector2(t.y, t.x)
				t = t / _size() + shift
				_uv(t.x, t.y)
			_n.append((xf.basis * f).normalized())
			_c.append(col)
		_i.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	return self

## Single upward-facing rectangle.
func quad_up(center: Vector3, size: Vector2, color: Color) -> MeshKit:
	var base := _v.size()
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_v.append(center + Vector3(q.x * size.x, 0, q.y * size.y) * 0.5)
		_n.append(Vector3.UP)
		_c.append(_tinted(color))
		if _skin >= 0:
			# Boards lie along their longer side; everything else continues from quad to quad.
			var g := Vector2(q.x * size.x, q.y * size.y) * 0.5
			if _skin in GRAIN:
				g = (Vector2(g.y, g.x) if size.y > size.x else g) / _size() + _shift(center)
			else:
				g = (g + Vector2(center.x, center.z)) / _size()
			_uv(g.x, g.y)
	_i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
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
	return lathe(xf, pr, color, 6 if detail > 0.9 else 4)

## Copies another kit into this one.
func append(o: MeshKit, xf := Transform3D.IDENTITY) -> MeshKit:
	var base := _v.size()
	var nb := xf.basis.inverse().transposed()
	for i in o._v.size():
		_v.append(xf * o._v[i])
		_n.append((nb * o._n[i]).normalized())
	_c.append_array(o._c)
	_u.append_array(o._u)
	if _skin < 0 and o._skin >= 0 and base == 0:
		_skin = o._skin
	for i in o._i:
		_i.append(base + i)
	return self

## Smooth tube through points, with a radius for each point.
func snake(pts: Array, radii: Array, color: Color, seg := 12) -> MeshKit:
	seg = _seg(seg)
	color = _tinted(color)
	var along := 0.0
	var turns := 1.0
	if _skin >= 0:
		turns = maxf(roundf(TAU * (radii.max() as float) / _size()), 1.0)
	var steps := 5 if detail > 0.9 else 2
	var fine: Array[Vector3] = []
	var rad: Array[float] = []
	var last := pts.size() - 1
	for i in last:
		for s in steps + (1 if i == last - 1 else 0):
			var t := float(s) / steps
			fine.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, last)], t))
			rad.append(maxf(cubic_interpolate(radii[i], radii[i + 1], radii[maxi(i - 1, 0)], radii[mini(i + 2, last)], t), 0.001))
	var base := _v.size()
	var side := Vector3.ZERO                 # carried along so the tube never twists
	for i in fine.size():
		var a := fine[maxi(i - 1, 0)]
		var b := fine[mini(i + 1, fine.size() - 1)]
		var d := (b - a).normalized()
		if i == 0:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var up := side.cross(d)
		if _skin >= 0 and i > 0:
			along += fine[i].distance_to(fine[i - 1]) / _size()
		var slope := (rad[mini(i + 1, rad.size() - 1)] - rad[maxi(i - 1, 0)]) / maxf(a.distance_to(b), 0.001)
		for s in seg + 1:
			var w := TAU * s / seg
			var n := side * cos(w) + up * sin(w)
			_v.append(fine[i] + n * rad[i])
			if _skin >= 0:
				_uv(along, turns * s / seg)
			_n.append((n - d * slope).normalized())
			_c.append(color)
	for i in fine.size() - 1:
		for s in seg:
			var a := base + i * (seg + 1) + s
			var b := a + seg + 1
			_i.append_array([a, a + 1, b, a + 1, b + 1, b])
	return self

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
	if _skin >= 0 and not glow:
		a[Mesh.ARRAY_TEX_UV] = _u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, glow_material() if glow else (skin_material() if _skin >= 0 else material()))
	return m

func instance(glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(glow)
	return mi
