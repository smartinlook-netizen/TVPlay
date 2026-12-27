extends Node2D
## TVPlay concept poster, designed at 1280x720, rendered at 1920x1080:
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 -s tools/shot.gd -- res://tools/poster_tvplay.tscn docs/marketing/tvplay.png 30

const INK := Color("14162e")
const YELLOW := Color("ffd23f")
const PINK := Color("e83e8c")
const TEAL := Color("12b5a5")
var font: FontVariation

var tex := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	for n in ["keyart", "shot_jungle", "shot_caves"]:
		var img := Image.load_from_file("res://docs/marketing/%s.png" % n)
		img.generate_mipmaps()
		tex[n] = ImageTexture.create_from_image(img)
	tex.face = load("res://assets/ui/tavi_face.png")

func _logo(x: float, y: float, s: float) -> void:
	_box(Rect2(x, y, 48 * s, 36 * s), YELLOW, int(9 * s))
	_box(Rect2(x + 4 * s, y + 4 * s, 40 * s, 28 * s), INK, int(5 * s))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 17 * s, y + 10 * s), Vector2(x + 17 * s, y + 26 * s), Vector2(x + 33 * s, y + 18 * s)]), YELLOW)
	var size := int(38 * s)
	_text("TV", x + 56 * s, y + 32 * s, size)
	_text("Play", x + 56 * s + font.get_string_size("TV", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, y + 32 * s, size, YELLOW)

## Home screen concept, drawn in its own 1280x720 space.
func _dashboard() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("10122a"))
	# Featured game banner.
	draw_texture_rect_region(tex.keyart, Rect2(0, 0, 1280, 440), Rect2(0, 80, 1920, 660))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(760, 0), Vector2(760, 440), Vector2(0, 440)]),
		PackedColorArray([Color(0.06, 0.07, 0.16, 0.96), Color(0.06, 0.07, 0.16, 0), Color(0.06, 0.07, 0.16, 0), Color(0.06, 0.07, 0.16, 0.96)]))
	draw_polygon(PackedVector2Array([Vector2(0, 340), Vector2(1280, 340), Vector2(1280, 440), Vector2(0, 440)]),
		PackedColorArray([Color(0.06, 0.07, 0.16, 0), Color(0.06, 0.07, 0.16, 0), Color("10122a"), Color("10122a")]))
	_logo(48, 30, 1.0)
	_box(Rect2(318, 30, 118, 40), Color.WHITE, 20)
	_text("Domov", 318, 58, 22, INK, 118, HORIZONTAL_ALIGNMENT_CENTER)
	var tabs := [["Hry", 470], ["Zbierka", 560], ["Nastavenia", 690]]
	for t in tabs:
		_text(t[0], t[1], 58, 22)
	draw_texture_rect(tex.face, Rect2(1176, 16, 72, 72), false)
	_text("ODPORÚČANÉ", 52, 160, 20, Color("8ee3f5"))
	_text("Wild Run", 48, 236, 72, YELLOW)
	_text("Dobrodružstvo axolotla Taviho", 52, 280, 24)
	_text("v džungli a krištáľových jaskyniach", 52, 312, 24)
	_box(Rect2(46, 336, 188, 62), Color.WHITE, 31)
	_box(Rect2(52, 342, 176, 50), YELLOW, 25)
	draw_colored_polygon(PackedVector2Array([Vector2(92, 355), Vector2(92, 379), Vector2(112, 367)]), INK)
	_text("Hrať", 126, 376, 28, INK)

	_text("Pokračuj v hre", 48, 478, 26)
	var tiles := [["shot_jungle", "Jungle Awakening"], ["shot_caves", "Crystal Path"]]
	for i in 2:
		var x := 48 + i * 300
		draw_texture_rect(tex[tiles[i][0]], Rect2(x, 494, 280, 158), false)
		_text(tiles[i][1], x, 682, 20)
	for i in 2:
		var x := 648 + i * 300
		_box(Rect2(x, 494, 280, 158), Color("23264d"), 10)
		draw_circle(Vector2(x + 140, 558), 26, Color("3a3f7a"), true, -1.0, true)
		_text("+", x, 572, 40, Color("aab0ea"), 280, HORIZONTAL_ALIGNMENT_CENTER)
		_text("Ďalšia hra", x, 620, 20, Color("aab0ea"), 280, HORIZONTAL_ALIGNMENT_CENTER)
		_text("Čoskoro", x, 682, 20, Color("8188c4"))

func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("1b1d3a"), Color("262a66"), Color("0f5f6e"), Color("14162e")]))
	_logo(36, 28, 1.5)
	_text("Televízor, ktorý už máš, ako herná konzola.", 326, 76, 36)

	# Television with the dashboard on screen.
	_box(Rect2(30, 122, 880, 502), Color("05060f"), 14)
	draw_set_transform(Vector2(40, 132), 0.0, Vector2(0.671875, 0.671875))
	_dashboard()
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(450, 624, 40, 26), Color("05060f"))
	_box(Rect2(370, 648, 200, 12), Color("05060f"), 6)

	_text("IDEA", 942, 152, 22, Color("8ee3f5"))
	var points := [
		["Jedno miesto", "Všetky hry na jednej", "obrazovke v televízore."],
		["Bez konzoly", "Android TV alebo Google TV,", "nič ďalšie netreba."],
		["Jeden ovládač", "Stačí ovládač od TV,", "gamepad je bonus."],
		["Pre rodinu", "Jednoduché, farebné", "a vlastné 3D hry."],
	]
	for i in 4:
		var y := 172 + i * 112
		_box(Rect2(938, y, 316, 100), Color(1, 1, 1, 0.09), 16)
		_box(Rect2(938, y + 18, 6, 64), [YELLOW, PINK, TEAL, Color("8ee3f5")][i], 3)
		_text(points[i][0], 960, y + 34, 25, YELLOW)
		_text(points[i][1], 960, y + 62, 18)
		_text(points[i][2], 960, y + 85, 18)

	_box(Rect2(30, 672, 1224, 36), Color(1, 1, 1, 0.09), 18)
	_text("Stav: prototyp. Hra Wild Run je postavená, dashboard TVPlay je zatiaľ návrh.", 30, 697, 19, Color.WHITE, 1224, HORIZONTAL_ALIGNMENT_CENTER)

func _box(r: Rect2, c: Color, radius: int) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	draw_style_box(s, r)

func _text(t: String, x: float, y: float, size: int, c := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, Vector2(x, y), t, align, width, size, c)

