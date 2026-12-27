extends "res://tools/concept/kit2d.gd"
## Title art of "Pol kona" over the hero render.
func _ready() -> void:
	photo(OS.get_cmdline_user_args()[2] + "/hero.png", 0, 0, 1280)
	mid("POL KOŇA", 0, 10, 1280, 108, Color("fff3d6"), Brand.DISPLAY, 30)
	slab(250, 658, 780, 48, Brand.INK, 24)
	mid("Jeden kôň, dvaja zlodeji, žiadna koordinácia.", 250, 664, 780, 26)
