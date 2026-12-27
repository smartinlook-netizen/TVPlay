extends "res://tools/concept/kit2d.gd"
## What the TV shows and what each half of the horse knows.
const GOLD := Color("ffd34d")
const RED := Color("e8432f")
const GREEN := Color("37a86b")

func frame(x: float, y: float, accent: Color, half: String, who: String) -> void:
	slab(x - 9, y - 9, 258, 440, Color("0b0709"), 40)
	slab(x, y, 240, 422, Color("2a1b2c"), 32)
	text(who, x + 18, y + 18, 13, Brand.SOFT, Brand.TEXT)
	text(half, x + 18, y + 32, 25, accent.lightened(0.25), Brand.DISPLAY)
	slab(x + 14, y + 76, 212, 154, Color("3c2a3f"), 18)
	slab(x + 20, y + 282, 100, 100, Color(1, 1, 1, 0.1), 50)
	slab(x + 52, y + 302, 46, 46, Color.WHITE, 23)

func buttons(x: float, y: float, accent: Color, a: String, b: String) -> void:
	slab(x + 138, y + 246, 86, 86, accent, 43)
	mid(a, x + 138, y + 275, 86, 20)
	slab(x + 138, y + 344, 86, 60, GOLD, 22)
	mid(b, x + 138, y + 360, 86, 19, Brand.INK)

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("2f6f4f")
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var w := 1040.0
	var x := (1280 - w) / 2
	slab(x - 13, 17, w + 26, w * 0.5625 + 26, Brand.INK, 18)
	photo(OS.get_cmdline_user_args()[2] + "/yard.png", x, 30, w)
	# TV overlay
	var dark := Color(0.11, 0.08, 0.13, 0.88)
	slab(142, 46, 214, 40, dark, 20)
	text("Korisť  1 / 4", 162, 51, 22)
	slab(565, 46, 150, 40, dark, 20)
	mid("1:18", 565, 48, 150, 26)
	slab(876, 46, 262, 40, dark, 20)
	text("Podozrenie", 892, 53, 18)
	slab(1002, 58, 120, 16, Color(1, 1, 1, 0.2), 8)
	slab(1002, 58, 78, 16, RED, 8)
	# Front half: knows what to steal
	frame(34, 280, RED, "Predok", "Vieš, čo treba ukradnúť")
	text("Nákupný zoznam", 62, 366, 15, GOLD)
	var list := [["Klobásy zo šnúry", true], ["Koláč z okna", false], ["Tri vajcia", false], ["Gazdov klobúk", false]]
	for i in list.size():
		slab(62, 396 + i * 28, 17, 17, RED if list[i][1] else Color.TRANSPARENT, 8, RED, 2)
		text(list[i][0], 88, 392 + i * 28, 16, Brand.SOFT if list[i][1] else Color.WHITE)
	buttons(34, 280, RED, "Hryz", "Erdži")
	# Rear half: knows where the farmer looks
	var rx := 1006.0
	frame(rx, 280, GREEN, "Zadok", "Vieš, kam sa pozerá gazda")
	var cone := Polygon2D.new()
	cone.polygon = PackedVector2Array([Vector2(rx + 172, 388), Vector2(rx + 24, 392), Vector2(rx + 34, 480)])
	cone.color = Color(RED, 0.55)
	add_child(cone)
	slab(rx + 160, 376, 24, 24, GOLD, 12)
	text("Gazda", rx + 148, 401, 13, GOLD)
	slab(rx + 74, 410, 26, 18, RED, 9)
	slab(rx + 56, 416, 26, 18, GREEN, 9)
	text("Vy", rx + 58, 434, 13)
	slab(rx + 24, 478, 192, 26, RED, 13)
	mid("Pozerá sa! Zastav!", rx + 24, 481, 192, 15)
	buttons(rx, 280, GREEN, "Kopni", "Sadni")
	mid("Predok vie čo. Zadok vie kedy.", 290, 648, 700, 33, Color("fff3d6"), Brand.DISPLAY)
