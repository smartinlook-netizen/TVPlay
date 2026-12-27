extends "res://tools/concept/kit2d.gd"
## What the TV shows and what each phone whispers.
const GOLD := Color("ffd34d")

func phone(x: float, y: float, accent: Color, who: String, tasks: Array) -> void:
	slab(x - 9, y - 9, 258, 440, Color("0b0709"), 40)
	slab(x, y, 240, 422, Color("2a1b2c"), 32)
	text("Tvoja maska", x + 18, y + 18, 13, Brand.SOFT, Brand.TEXT)
	text(who, x + 18, y + 34, 19, accent)
	slab(x + 14, y + 70, 212, 146, Color("3c2a3f"), 18)
	text("Tajné úlohy", x + 28, y + 80, 15, GOLD)
	for i in tasks.size():
		var t: Array = tasks[i]
		slab(x + 28, y + 110 + i * 33, 18, 18, accent if t[1] else Color.TRANSPARENT, 9, accent, 2)
		text(t[0], x + 54, y + 107 + i * 33, 16, Brand.SOFT if t[1] else Color.WHITE)
	slab(x + 24, y + 262, 100, 100, Color(1, 1, 1, 0.1), 50)
	slab(x + 54, y + 280, 46, 46, Color.WHITE, 23)
	slab(x + 140, y + 232, 84, 84, accent, 42)
	mid("Urob", x + 140, y + 260, 84, 19)
	slab(x + 140, y + 328, 84, 76, Color("e0362c"), 24)
	mid("Facka", x + 140, y + 339, 84, 19)
	mid("ostáva 1", x + 140, y + 363, 84, 13, Brand.SOFT, Brand.TEXT)

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("a3182f")
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var w := 1040.0
	var x := (1280 - w) / 2
	slab(x - 13, 17, w + 26, w * 0.5625 + 26, Brand.INK, 18)
	photo(OS.get_cmdline_user_args()[2] + "/hall.png", x, 30, w)
	# TV overlay
	slab(530, 46, 220, 66, Color(0.11, 0.08, 0.13, 0.88), 20)
	mid("Hostina", 530, 50, 220, 17, Brand.SOFT)
	mid("1:42", 530, 69, 220, 28)
	var cols := [Color("ff5c7a"), Color("4d9bff"), Color("ffc42e"), Color("4fd07a")]
	for i in 4:
		var px := 142.0 + i * 74
		slab(px, 46, 64, 40, Color(0.11, 0.08, 0.13, 0.88), 20)
		slab(px + 9, 57, 18, 18, cols[i], 9)
		text(str([3, 5, 2, 4][i]), px + 35, 50, 23)
	slab(912, 46, 226, 40, Color(0.11, 0.08, 0.13, 0.88), 20)
	mid("Zmizol ďalší rezeň!", 912, 53, 226, 19, GOLD)
	phone(34, 280, cols[0], "Teta v ružovom", [["Zjedz 3 rezne", true], ["Zatancuj s nevestou", false], ["Ukradni obálku", false]])
	phone(1006, 280, cols[1], "Ujo s fúzmi", [["Vypi cudzí pohárik", true], ["Ochutnaj tortu", true], ["Vlez do 2 fotiek", false]])
	mid("Kto z nich je votrelec?", 290, 645, 700, 38, Color("fff3d6"), Brand.DISPLAY)
