extends "res://tools/concept/kit2d.gd"
## Title art over the slap render.
func _ready() -> void:
	photo(OS.get_cmdline_user_args()[2] + "/slap.png", 0, 0, 1280)
	mid("NEPOZVANÍ", 0, 14, 1280, 104, Color("fff3d6"), Brand.DISPLAY, 30)
	var l := text("FACKA!", 0, 0, 40, Color("ffe14d"), Brand.DISPLAY, 16)
	l.position = Vector2(583, 350)
	l.rotation = -0.12
	slab(300, 640, 680, 54, Brand.INK, 27)
	mid("Ste na svadbe, kam vás nikto nepozval.", 300, 649, 680, 27)
