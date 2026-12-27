class_name Brand
extends RefCounted
## TVPlay identity: the gamepad mark, wordmark, fonts and colours.

const CORAL := Color("ff5240")
const INK := Color("1d1420")
const WHITE := Color.WHITE
const SOFT := Color(1, 1, 1, 0.78)

const DISPLAY := "res://assets/brand/fonts/Unbounded_600SemiBold.ttf"
const TEXT := "res://assets/brand/fonts/Onest_500Medium.ttf"
const TEXT_BOLD := "res://assets/brand/fonts/Onest_700Bold.ttf"

static func label(text: String, font: String, size: int, color := WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", load(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func picture(path: String, size: Vector2, mode := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = mode
	t.custom_minimum_size = size
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Mark (reads "TV") followed by "Play".
static func logo(height: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(height * 0.2))
	h.add_child(picture("res://assets/brand/mark.svg", Vector2(height * 1.53, height)))
	var word := label("Play", DISPLAY, int(height * 0.68))
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(word)
	return h
