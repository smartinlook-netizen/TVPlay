extends Node2D
## Renders the 320x180 Android TV launcher banner.
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("12b5a5"), Color("2d5d9f")])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	bg.texture = t
	bg.size = Vector2(320, 180)
	add_child(bg)
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/tavi_face.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(2, 34)
	face.size = Vector2(120, 120)
	add_child(face)
	for row in [["TVPLAY", 34, 40, Color.WHITE], ["WILD RUN", 38, 86, Color("ffd23f")]]:
		var l := Label.new()
		l.text = row[0]
		l.position = Vector2(122, row[2])
		l.add_theme_font_size_override("font_size", row[1])
		l.add_theme_color_override("font_color", row[3])
		l.add_theme_color_override("font_outline_color", Color("22223b"))
		l.add_theme_constant_override("outline_size", 9)
		add_child(l)
