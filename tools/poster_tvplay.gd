extends Control
## TVPlay poster (1920x1080). The TV shows a real capture of the dashboard:
## tools/shot_keys.gd -- res://scenes/dashboard/dashboard.tscn docs/marketing/dashboard.png ""
## tools/shot_keys.gd -- res://tools/poster_tvplay.tscn docs/marketing/tvplay.png

func _at(c: Control, pos: Vector2) -> void:
	c.position = pos
	add_child(c)

func _slab(rect: Rect2, color: Color, radius: int) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UITheme.box(color, Color.TRANSPARENT, 0, radius, 0.0))
	p.size = rect.size
	_at(p, rect.position)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Brand.CORAL
	bg.size = Vector2(1280, 720)
	add_child(bg)
	_at(Brand.picture("res://assets/brand/mark_white.svg", Vector2(168, 110)), Vector2(52, 52))
	_at(Brand.label("Play", Brand.DISPLAY, 74), Vector2(238, 58))
	var head := Brand.label("Tvoj televízor\nje už herná\nkonzola.", Brand.DISPLAY, 39)
	head.add_theme_constant_override("line_spacing", -2)
	_at(head, Vector2(54, 226))
	var body := Brand.label("Zapneš TVPlay, vyberieš hru\na hráš. Stačí ti ovládač od\ntelevízora, gamepad je bonus.", Brand.TEXT, 25)
	_at(body, Vector2(54, 408))
	_at(Brand.label("Android TV a Google TV", Brand.TEXT_BOLD, 25), Vector2(54, 536))
	_at(Brand.label("Prototyp. Prvá hra: Wild Run", Brand.TEXT_BOLD, 21), Vector2(54, 636))

	var img := Image.load_from_file("res://docs/marketing/dashboard.png")
	img.generate_mipmaps()
	var w := 736.0
	var at := Vector2(490, 128)
	_slab(Rect2(at + Vector2(w / 2 - 120, w * 0.5625 + 40), Vector2(240, 14)), Brand.INK, 7)
	_slab(Rect2(at + Vector2(w / 2 - 28, w * 0.5625), Vector2(56, 46)), Brand.INK, 0)
	_slab(Rect2(at - Vector2(12, 12), Vector2(w + 24, w * 0.5625 + 24)), Brand.INK, 16)
	var screen := TextureRect.new()
	screen.texture = ImageTexture.create_from_image(img)
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.size = Vector2(w, w * 0.5625)
	_at(screen, at)
