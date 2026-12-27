class_name UITheme
extends RefCounted
## The one Theme of the game, built in code, plus small widget helpers.

const NAVY := Color("14213d")
const PANEL := Color(0.08, 0.13, 0.26, 0.92)
const BLUE := Color("2a4a8a")
const AMBER := Color("ffc42e")
const CORAL := Color("ff6f91")
const TEAL := Color("2ee6c8")
const WHITE := Color("fdfcf5")
const MUTED := Color("b9c6e8")
const DARK_TEXT := Color("1b1530")

static var _theme: Theme
static var _bold: FontVariation

static func bold() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	return _bold

static func box(bg: Color, border := Color.TRANSPARENT, width := 0, radius := 16, pad := 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	s.anti_aliasing = true
	return s

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 24
	var normal := box(BLUE, Color(1, 1, 1, 0.22), 2)
	var focus := box(AMBER, WHITE, 5)
	focus.set_expand_margin_all(4)
	focus.shadow_color = Color(1.0, 0.75, 0.1, 0.55)
	focus.shadow_size = 12
	for n in ["normal", "hover"]:
		t.set_stylebox(n, "Button", normal)
	t.set_stylebox("pressed", "Button", box(AMBER.darkened(0.15), WHITE, 3))
	t.set_stylebox("disabled", "Button", box(Color(0.2, 0.23, 0.34, 0.9), Color(1, 1, 1, 0.08), 2))
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_hover_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", Color("8891ad"))
	for n in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(n, "Button", DARK_TEXT)
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Label", WHITE)
	t.set_stylebox("panel", "PanelContainer", _panel())
	_theme = t
	return t

static func _panel() -> StyleBoxFlat:
	var s := box(PANEL, Color(0.55, 0.75, 1.0, 0.35), 2, 22, 22.0)
	s.content_margin_top = 14.0
	s.content_margin_bottom = 14.0
	return s

static func label(text: String, size := 24, color := WHITE, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if heavy:
		l.add_theme_font_override("font", bold())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Big outlined heading that stays readable over the 3D backdrop.
static func title(text: String, size := 44, color := AMBER) -> Label:
	var l := label(text, size, color, true)
	l.add_theme_color_override("font_outline_color", NAVY)
	l.add_theme_constant_override("outline_size", maxi(8, size / 5))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_y", 5)
	return l

static func button(text: String, action: Callable = Callable(), min_size := Vector2(320, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.pressed.connect(func(): AudioManager.play("ui_select"))
	if action.is_valid():
		b.pressed.connect(action)
	return b

static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func panel(child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if child:
		p.add_child(child)
	return p

## Explicit focus order so the D-pad can never wander off or get stuck.
static func chain(controls: Array, horizontal := false) -> void:
	var n := controls.size()
	for i in n:
		var c: Control = controls[i]
		var prev := c.get_path_to(controls[(i - 1 + n) % n])
		var next := c.get_path_to(controls[(i + 1) % n])
		var me := NodePath(".")
		c.focus_neighbor_top = me if horizontal else prev
		c.focus_neighbor_bottom = me if horizontal else next
		c.focus_neighbor_left = prev if horizontal else me
		c.focus_neighbor_right = next if horizontal else me
		c.focus_previous = prev
		c.focus_next = next

static func format_time(t: float) -> String:
	if t <= 0.0:
		return "--:--"
	var cs := int(round(t * 100.0))
	return "%d:%02d.%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]

static func ability_name(id: String) -> String:
	return {"double_jump": "Double Jump"}.get(id, id.capitalize())
