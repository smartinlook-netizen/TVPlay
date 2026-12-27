extends Control
## Small helpers for the concept boards (1280 x 720 units).

func at(c: Control, x: float, y: float) -> Control:
	c.position = Vector2(x, y)
	add_child(c)
	return c

func slab(x: float, y: float, w: float, h: float, color: Color, radius := 0, border := Color.TRANSPARENT, bw := 0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UITheme.box(color, border, bw, radius, 0.0))
	p.size = Vector2(w, h)
	at(p, x, y)
	return p

func text(s: String, x: float, y: float, size: int, color := Color.WHITE, font := Brand.TEXT_BOLD, outline := 0) -> Label:
	var l := Brand.label(s, font, size, color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Brand.INK)
	at(l, x, y)
	return l

func mid(s: String, x: float, y: float, w: float, size: int, color := Color.WHITE, font := Brand.TEXT_BOLD, outline := 0) -> Label:
	var l := text(s, x, y, size, color, font, outline)
	l.custom_minimum_size.x = w
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func photo(file: String, x: float, y: float, w: float) -> void:
	var img := Image.load_from_file(file)
	img.generate_mipmaps()
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(img)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(w, w * 0.5625)
	at(t, x, y)
