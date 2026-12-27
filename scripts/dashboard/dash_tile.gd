class_name DashTile
extends Button
## A shelf tile: artwork with rounded corners that lifts when focused.

const SIZE := Vector2(268, 152)
const RADIUS := 18

var entry: Dictionary
var _frame: Panel
var _name: Label
var _art: Control

static func make(e: Dictionary) -> DashTile:
	var t := DashTile.new()
	t.entry = e
	t.text = ""
	t.name = e.id
	t.custom_minimum_size = SIZE
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	t.pivot_offset = SIZE / 2.0
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		t.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	t._build()
	return t

func _build() -> void:
	# The rounded panel masks its children, so artwork gets clean corners.
	var mask := Panel.new()
	var ms := StyleBoxFlat.new()
	ms.bg_color = entry.color
	ms.set_corner_radius_all(RADIUS)
	mask.add_theme_stylebox_override("panel", ms)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mask)
	if entry.has("art"):
		_art = Brand.picture(entry.art, SIZE, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	else:
		_art = Brand.picture("res://assets/brand/mark_white.svg", Vector2(150, 98))
		_art.position = (SIZE - Vector2(150, 98)) / 2.0
	_art.pivot_offset = _art.size / 2.0
	mask.add_child(_art)
	_frame = Panel.new()
	var fs := StyleBoxFlat.new()
	fs.draw_center = false
	fs.set_border_width_all(5)
	fs.border_color = Color.WHITE
	fs.set_corner_radius_all(RADIUS + 9)
	fs.set_expand_margin_all(9)
	_frame.add_theme_stylebox_override("panel", fs)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.modulate.a = 0.0
	add_child(_frame)
	_name = Brand.label(entry.short, Brand.TEXT_BOLD, 22, Brand.SOFT)
	_name.position = Vector2(4, SIZE.y + 16)
	add_child(_name)
	focus_entered.connect(_animate.bind(true))
	focus_exited.connect(_animate.bind(false))

func _animate(on: bool) -> void:
	z_index = 1 if on else 0
	_name.add_theme_color_override("font_color", Color.WHITE if on else Brand.SOFT)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2.ONE * (1.05 if on else 1.0), 0.18)
	t.tween_property(_frame, "modulate:a", 1.0 if on else 0.0, 0.12)
	t.tween_property(_art, "scale", Vector2.ONE * (1.08 if on else 1.0), 0.35)
