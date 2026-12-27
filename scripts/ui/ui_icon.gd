class_name UIIcon
extends Control
## Small gamepad drawn in code, for controller messages.

static func make(size_px := 40.0) -> UIIcon:
	var i := UIIcon.new()
	i.custom_minimum_size = Vector2(size_px, size_px)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i

func _draw() -> void:
	var s := minf(size.x, size.y)
	var body := UITheme.box(Color("3d4f7c"), UITheme.NAVY, int(maxf(s * 0.07, 2.0)), int(s * 0.24))
	draw_style_box(body, Rect2(s * 0.03, s * 0.24, s * 0.94, s * 0.54))
	draw_rect(Rect2(s * 0.17, s * 0.47, s * 0.24, s * 0.08), UITheme.WHITE)
	draw_rect(Rect2(s * 0.25, s * 0.39, s * 0.08, s * 0.24), UITheme.WHITE)
	draw_circle(Vector2(0.66, 0.54) * s, s * 0.06, UITheme.CORAL)
	draw_circle(Vector2(0.79, 0.45) * s, s * 0.06, UITheme.TEAL)
