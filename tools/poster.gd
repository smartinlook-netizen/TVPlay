extends Node3D
## Marketing poster (1920x1080). Real in-game models and screenshots.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 -s tools/shot.gd -- res://tools/poster.tscn docs/marketing/poster.png 60

const INK := Color("1b1d3a")
var ui: CanvasLayer

func _ready() -> void:
	SettingsManager.apply_graphics()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 1.0
	_world()
	ui = CanvasLayer.new()
	add_child(ui)
	if not OS.has_environment("NO_TEXT"):
		_overlay()

func _add(n: Node3D, pos: Vector3, scl := 1.0, yaw := 0.0) -> Node3D:
	add_child(n)
	n.position = pos
	n.scale = Vector3.ONE * scl
	n.rotation_degrees.y = yaw
	return n

func _world() -> void:
	var t: Dictionary = LevelBase.THEMES.jungle
	var hero := HeroModel.new()
	_add(hero, Vector3(0, 0.3, 0), 1.0, 162)
	hero.set_anim(HeroModel.Anim.VICTORY)
	var ground := MeshKit.new()
	ground.tube(Vector3(0, -0.6, 0), 2.0, 2.3, 1.0, t.dirt, Vector3.ZERO, 24)
	ground.tube(Vector3(0, -0.08, 0), 2.45, 2.35, 0.2, t.grass, Vector3.ZERO, 24)
	_add(ground.instance(), Vector3.ZERO)
	var far := MeshKit.new()
	far.box(Vector3.ZERO, Vector3(80, 0.2, 80), t.water)
	_add(far.instance(), Vector3(0, -2.2, -30))
	var spots := [["palm", Vector3(3.2, -1.8, -4), 1.1], ["palm", Vector3(-5.5, -2.0, -9), 1.3], ["tree", Vector3(6.5, -2.0, -10), 1.2],
		["arch", Vector3(1.5, -2.0, -15), 1.1], ["cliff", Vector3(-9, -2.5, -18), 1.3], ["cliff", Vector3(11, -2.5, -17), 1.4],
		["cliff", Vector3(3, -3.0, -28), 2.0], ["tree", Vector3(-2.5, -2.0, -14), 1.0]]
	for s in spots:
		var mi := MeshInstance3D.new()
		mi.mesh = Scenery.mesh(s[0], 0, t)
		_add(mi, s[1], s[2], 20)
	for s in [["fern", Vector3(-1.6, 0, -0.6)], ["flower", Vector3(1.5, 0, 0.6)], ["flower", Vector3(-1.4, 0, 1.0)], ["bush", Vector3(1.7, 0, -1.0)], ["mushroom", Vector3(-1.9, 0, 0.3)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Scenery.mesh(s[0], 0, t)
		_add(mi, s[1], 0.65)
	for p in [Vector3(-1.45, 1.55, 0), Vector3(-1.15, 2.2, -0.2), Vector3(1.55, 1.9, -0.3)]:
		var k := MeshKit.new()
		k.tube(Vector3.ZERO, 0.24, 0.24, 0.09, Color("ffc21a"), Vector3(90, 0, 0), 20)
		k.tube(Vector3.ZERO, 0.14, 0.14, 0.11, Color("fff0a0"), Vector3(90, 0, 0), 16)
		_add(k.instance(true), p, 1.0, 25)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.far = 200
	_add(cam, Vector3(0, 2.0, 6.4))
	cam.rotation_degrees.x = -9
	cam.h_offset = -1.75
	cam.v_offset = -0.55
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 28, 0)
	sun.light_energy = 0.75
	sun.light_color = t.sun
	sun.shadow_enabled = true
	add_child(sun)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("2f8fe8")
	sm.sky_horizon_color = t.sky_horizon
	sm.ground_horizon_color = t.sky_horizon
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = t.ambient
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = t.fog
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _label(text: String, pos: Vector2, size: int, color := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = 0.9
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	ui.add_child(l)
	return l

func _panel(rect: Rect2, color: Color, radius := 16, border := 0) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = Color.WHITE
	p.add_theme_stylebox_override("panel", s)
	ui.add_child(p)
	return p

func _overlay() -> void:
	_panel(Rect2(30, 232, 610, 188), Color(INK, 0.82), 20)
	_label("TVPLAY", Vector2(42, 14), 52, Color.WHITE, 14)
	_label("WILD RUN", Vector2(36, 62), 106, Color("ffd23f"), 20)
	_label("3D skákačka pre celú rodinu na tvojom televízore", Vector2(44, 192), 24, Color.WHITE, 10)
	var rows := [
		"Hrdina Tavi, axolotl objaviteľ",
		"Skákaj, toč sa, zbieraj mince a hľadaj poklady",
		"Džungľa a krištáľové jaskyne",
		"Ovládač od TV alebo gamepad",
		"Android TV / Google TV",
	]
	for i in rows.size():
		_panel(Rect2(52, 253 + i * 33, 12, 12), Color("ffd23f"), 6)
		_label(rows[i], Vector2(76, 243 + i * 33), 22, Color.WHITE, 0)
	_panel(Rect2(1010, 26, 240, 44), Color("e83e8c"), 22, 3)
	var badge := _label("PROTOTYP 0.1", Vector2(1010, 33), 22, Color.WHITE, 0)
	badge.size.x = 240
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel(Rect2(0, 434, 1280, 286), Color(INK, 0.9), 0)
	var shots := [["shot_jungle", "Stratená džungľa"], ["shot_caves", "Krištáľové jaskyne"], ["shot_secrets", "Tajné cesty a poklady"]]
	for i in 3:
		var x := 30 + i * 414
		_panel(Rect2(x - 4, 448, 400, 227), Color.WHITE, 8)
		var img := Image.load_from_file("res://docs/marketing/%s.png" % shots[i][0])
		img.generate_mipmaps()
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(img)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.position = Vector2(x, 452)
		tr.size = Vector2(392, 219)
		ui.add_child(tr)
		var c := _label(shots[i][1], Vector2(x - 4, 680), 24, Color("ffd23f"), 0)
		c.size.x = 400
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
