extends Node2D
## Renders the 320x180 Android TV launcher banner: white mark and "Play" on coral.
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var bg := ColorRect.new()
	bg.color = Brand.CORAL
	bg.size = Vector2(320, 180)
	add_child(bg)
	var mark := Brand.picture("res://assets/brand/mark_white.svg", Vector2(132, 86))
	mark.position = Vector2(26, 46)
	add_child(mark)
	var word := Brand.label("Play", Brand.DISPLAY, 50)
	word.position = Vector2(166, 58)
	add_child(word)
