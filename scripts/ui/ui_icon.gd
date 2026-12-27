class_name UIIcon
extends Control
## Small vector icons drawn in code (heart, token, crate, relic, lock, pad, life).

var kind := "heart"
var filled := true:
	set(v):
		filled = v
		queue_redraw()

const FACE := "res://assets/ui/tavi_face.png"
# Kept referenced: a texture freed after _draw() renders as a white square.
static var _face: Texture2D

# Each icon is several polygons, hence several draw calls. It is drawn once into
# a small texture and reused.
static var _baked := {}
var _is_stamp := false

func _bake() -> Texture2D:
	var key := "%s/%s" % [kind, filled]
	if not _baked.has(key):
		var vp := SubViewport.new()
		vp.size = Vector2i(128, 128)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var stamp := UIIcon.new()
		stamp.kind = kind
		stamp.filled = filled
		stamp._is_stamp = true
		stamp.size = Vector2(128, 128)
		vp.add_child(stamp)
		get_tree().root.add_child.call_deferred(vp)
		_baked[key] = vp
	return (_baked[key] as SubViewport).get_texture() if (_baked[key] as SubViewport).is_inside_tree() else null

static func make(k: String, size_px := 40.0, on := true) -> UIIcon:
	var i := UIIcon.new()
	i.kind = k
	i.filled = on
	i.custom_minimum_size = Vector2(size_px, size_px)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i

func _pts(list: Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in list:
		out.append(p * s)
	return out

func _shape(points: PackedVector2Array, fill: Color, line: Color, w: float) -> void:
	draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, line, w, true)

func _draw() -> void:
	var s := minf(size.x, size.y)
	if not _is_stamp:
		var t := _bake()
		if t:
			draw_texture_rect(t, Rect2(0, 0, s, s), false)
			return
		queue_redraw.call_deferred()
	var w := maxf(s * 0.07, 2.0)
	var line := UITheme.NAVY
	var off := Color(0.25, 0.29, 0.45, 0.85)
	match kind:
		"heart":
			var p := PackedVector2Array()
			for i in 32:
				var a := TAU * i / 32.0
				var x := 16.0 * pow(sin(a), 3)
				var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
				p.append(Vector2(0.5 + x / 36.0, 0.46 + y / 36.0) * s)
			_shape(p, Color("ff4d6d") if filled else off, line, w)
			if filled:
				draw_circle(Vector2(0.31, 0.32) * s, s * 0.07, Color(1, 1, 1, 0.8))
		"token":
			var c := Vector2(s, s) / 2.0
			draw_circle(c, s * 0.47, line)
			draw_circle(c, s * 0.41, UITheme.AMBER)
			draw_circle(c, s * 0.28, Color("ffe27a"))
			var star := PackedVector2Array()
			for i in 16:
				var r := s * (0.24 if i % 2 == 0 else 0.11)
				star.append(c + Vector2.from_angle(TAU * i / 16.0) * r)
			draw_colored_polygon(star, Color("e8890c"))
		"crate":
			draw_rect(Rect2(s * 0.08, s * 0.08, s * 0.84, s * 0.84), Color("c98a4b"))
			draw_line(Vector2(0.18, 0.82) * s, Vector2(0.82, 0.18) * s, Color("8a5a2e"), s * 0.13)
			draw_rect(Rect2(s * 0.14, s * 0.14, s * 0.72, s * 0.72), Color("8a5a2e"), false, s * 0.1)
			draw_rect(Rect2(s * 0.08, s * 0.08, s * 0.84, s * 0.84), line, false, w)
		"relic":
			var p := _pts([Vector2(0.5, 0.03), Vector2(0.85, 0.32), Vector2(0.72, 0.78), Vector2(0.5, 0.97), Vector2(0.28, 0.78), Vector2(0.15, 0.32)], s)
			_shape(p, Color("2ee6c8") if filled else off, line, w)
			if filled:
				draw_colored_polygon(_pts([Vector2(0.5, 0.14), Vector2(0.72, 0.34), Vector2(0.5, 0.5), Vector2(0.28, 0.34)], s), Color("b8fff2"))
				draw_colored_polygon(_pts([Vector2(0.5, 0.5), Vector2(0.72, 0.34), Vector2(0.64, 0.72), Vector2(0.5, 0.85)], s), Color("13a890"))
		"lock":
			draw_arc(Vector2(0.5, 0.42) * s, s * 0.22, PI, TAU, 16, UITheme.MUTED, s * 0.11, true)
			draw_rect(Rect2(s * 0.2, s * 0.42, s * 0.6, s * 0.48), UITheme.MUTED)
			draw_circle(Vector2(0.5, 0.62) * s, s * 0.08, line)
			draw_line(Vector2(0.5, 0.62) * s, Vector2(0.5, 0.77) * s, line, s * 0.07)
		"check":
			draw_circle(Vector2(s, s) / 2.0, s * 0.46, Color("34b35a"))
			draw_polyline(_pts([Vector2(0.27, 0.52), Vector2(0.44, 0.68), Vector2(0.74, 0.35)], s), UITheme.WHITE, s * 0.12, true)
		"pad":
			var body := UITheme.box(Color("3d4f7c"), line, int(w), int(s * 0.24))
			draw_style_box(body, Rect2(s * 0.03, s * 0.24, s * 0.94, s * 0.54))
			draw_rect(Rect2(s * 0.17, s * 0.47, s * 0.24, s * 0.08), UITheme.WHITE)
			draw_rect(Rect2(s * 0.25, s * 0.39, s * 0.08, s * 0.24), UITheme.WHITE)
			draw_circle(Vector2(0.66, 0.54) * s, s * 0.06, UITheme.CORAL)
			draw_circle(Vector2(0.79, 0.45) * s, s * 0.06, UITheme.TEAL)
		"life":
			draw_circle(Vector2(s, s) / 2.0, s * 0.48, line)
			draw_circle(Vector2(s, s) / 2.0, s * 0.44, Color("7ad7ff"))
			if _face == null and ResourceLoader.exists(FACE):
				_face = load(FACE)
			if _face:
				draw_texture_rect(_face, Rect2(s * 0.06, s * 0.06, s * 0.88, s * 0.88), false)
