extends Node2D
## TVPlay concept poster, designed at 1280x720, rendered at 1920x1080:
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 -s tools/shot.gd -- res://tools/poster_tvplay.tscn docs/marketing/tvplay.png 30

const INK := Color("14162e")
const YELLOW := Color("ffd23f")
const PINK := Color("e83e8c")
const TEAL := Color("12b5a5")
var font: FontVariation

func _ready() -> void:
	font = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	var img := Image.load_from_file("res://docs/marketing/shot_jungle.png")
	img.generate_mipmaps()
	var screen := TextureRect.new()
	screen.texture = ImageTexture.create_from_image(img)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.position = Vector2(628, 96)
	screen.size = Vector2(608, 342)
	add_child(screen)
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/tavi_face.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(34, 592)
	face.size = Vector2(112, 112)
	add_child(face)

func _box(r: Rect2, c: Color, radius: int) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	draw_style_box(s, r)

func _text(t: String, x: float, y: float, size: int, c := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, Vector2(x, y), t, align, width, size, c)

func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("1b1d3a"), Color("262a66"), Color("0f5f6e"), Color("14162e")]))
	for c in [[1140, 40, 260, PINK], [80, 620, 220, TEAL], [560, 80, 130, YELLOW]]:
		draw_circle(Vector2(c[0], c[1]), c[2], Color(c[3], 0.07), true, -1.0, true)

	# Logo: a little TV with a play triangle.
	_box(Rect2(48, 46, 96, 72), YELLOW, 18)
	_box(Rect2(56, 54, 80, 56), INK, 10)
	draw_colored_polygon(PackedVector2Array([Vector2(82, 66), Vector2(82, 98), Vector2(114, 82)]), YELLOW)
	draw_line(Vector2(78, 126), Vector2(114, 126), YELLOW, 8.0, true)
	_text("TV", 166, 116, 78)
	_text("Play", 166 + font.get_string_size("TV", HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x, 116, 78, YELLOW)

	_text("Hry priamo na", 48, 212, 52)
	_text("tvojom televízore.", 48, 272, 52)
	_text("Bez konzoly a bez počítača.", 50, 320, 28, Color("8ee3f5"))

	var steps := [["1", "Zapni televízor", "Android TV alebo Google TV"],
		["2", "Vezmi ovládač", "Od televízora, alebo gamepad"],
		["3", "Hraj", "Vlastné 3D hry pre celú rodinu"]]
	for i in 3:
		var y := 362 + i * 66
		draw_circle(Vector2(74, y + 24), 24, PINK, true, -1.0, true)
		_text(steps[i][0], 50, y + 34, 28, Color.WHITE, 48, HORIZONTAL_ALIGNMENT_CENTER)
		_text(steps[i][1], 114, y + 22, 26)
		_text(steps[i][2], 114, y + 48, 19, Color("b9bde8"))

	# Television.
	_box(Rect2(612, 80, 640, 374), Color("05060f"), 16)
	draw_rect(Rect2(912, 454, 40, 34), Color("05060f"))
	_box(Rect2(832, 484, 200, 14), Color("05060f"), 7)

	# Remote.
	_box(Rect2(668, 468, 92, 222), Color("2b2f52"), 30)
	draw_circle(Vector2(714, 496), 9, PINK, true, -1.0, true)
	draw_circle(Vector2(714, 560), 36, Color("4a5088"), true, -1.0, true)
	draw_circle(Vector2(714, 560), 15, YELLOW, true, -1.0, true)
	for d in [Vector2(0, -26), Vector2(0, 26), Vector2(-26, 0), Vector2(26, 0)]:
		draw_circle(Vector2(714, 560) + d, 4, Color.WHITE, true, -1.0, true)
	for i in 6:
		draw_circle(Vector2(696 + (i % 2) * 36, 622 + (i / 2) * 24), 8, Color("6b72b0"), true, -1.0, true)

	# Gamepad.
	var pad := Color("e9ebfa")
	draw_circle(Vector2(1052, 600), 58, pad, true, -1.0, true)
	draw_circle(Vector2(1178, 600), 58, pad, true, -1.0, true)
	_box(Rect2(1052, 542, 126, 92), pad, 8)
	draw_rect(Rect2(1032, 576, 40, 14), INK)
	draw_rect(Rect2(1045, 563, 14, 40), INK)
	for b in [[Vector2(1178, 562), YELLOW], [Vector2(1200, 584), PINK], [Vector2(1178, 606), TEAL], [Vector2(1156, 584), Color("5a6fd8")]]:
		draw_circle(b[0], 11, b[1], true, -1.0, true)
	draw_circle(Vector2(1088, 620), 16, INK, true, -1.0, true)
	draw_circle(Vector2(1140, 620), 16, INK, true, -1.0, true)

	# First game.
	_box(Rect2(24, 582, 594, 120), Color(1, 1, 1, 0.1), 24)
	_text("PRVÁ HRA", 164, 616, 20, Color("8ee3f5"))
	_text("Wild Run", 162, 660, 42, YELLOW)
	_text("3D skákačka s hrdinom Tavim", 164, 688, 19)

	_box(Rect2(1032, 24, 220, 40), PINK, 20)
	_text("PROTOTYP 2026", 1032, 52, 20, Color.WHITE, 220, HORIZONTAL_ALIGNMENT_CENTER)
