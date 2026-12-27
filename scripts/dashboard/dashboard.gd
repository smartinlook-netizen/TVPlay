class_name Dashboard
extends Node
## TVPlay home screen. The focused tile fills the whole screen with its artwork
## and colour. Add a game by adding an entry to entries().

const EXIT_WINDOW := 2.5

var host: UIHost
var toaster: UIToaster
var page: UIPage
var tiles: Array[DashTile] = []
var top_buttons: Array[Button] = []
var shelf: HBoxContainer
var current: Dictionary = {}

var _art: Array[TextureRect] = []
var _front := 0
var _shade: TextureRect
var _floor: TextureRect
var _base: ColorRect
var _top: TextureRect
var _logo: HBoxContainer
var _info: VBoxContainer
var _title: Label
var _text: Label
var _stats: Label
var _prompt_key: Label
var _prompt: Label
var _prompt_row: HBoxContainer
var _clock: Label
var _tween: Tween
var _exit_armed := 0.0
var _first := 0
var _launching := false

func entries() -> Array[Dictionary]:
	return [
		{"id": "buchty", "short": "Buchty", "title": "Buchty", "color": Color("164a52"), "art": "res://assets/brand/art/buchty.jpg",
			"text": "Mäkké buchty, tvrdé rany. Zhoď ostatných zo stola skôr, než zhodia teba.",
			"action": "Hrať", "stats": "1 až 4 hráči na jednej TV      Proti sebe aj spolu", "run": func(): _leave(LevelManager.goto_buchty)},
		{"id": "wildrun", "short": "Wild Run", "title": "Wild Run", "color": Color("0f4a2e"), "art": "res://assets/brand/art/wildrun.jpg",
			"text": "Skáč, toč sa a hľadaj poklady s axolotlom Tavim. 3D dobrodružstvo pre celú rodinu.",
			"action": "Hrať", "stats": _game_stats(), "run": func(): _leave(LevelManager.goto_menu)},
		{"id": "jungle", "short": "Stratená džungľa", "title": "Stratená džungľa", "color": Color("14533a"), "art": "res://assets/brand/art/jungle.jpg",
			"text": "Mosty, ruiny a chrobáky, ktoré ti nedajú pokoj. Najlepší začiatok.",
			"action": "Spustiť level", "stats": _level_stats("w1l1"), "run": func(): _leave(LevelManager.goto_level.bind("w1l1"))},
		{"id": "caves", "short": "Krištáľové jaskyne", "title": "Krištáľové jaskyne", "color": Color("1c1550"), "art": "res://assets/brand/art/caves.jpg",
			"text": "Hlboko pod zemou ti pomôže dvojitý skok. Sleduj kryštály, ktoré miznú.",
			"action": "Spustiť level", "stats": _level_stats("w2l1"), "run": func(): _leave(LevelManager.goto_level.bind("w2l1"))},
		{"id": "next", "short": "Ďalšie hry", "title": "Ďalšie hry", "color": Color("d93a2c"), "backdrop": "res://assets/brand/art/next.svg",
			"text": "Buchty a Wild Run sú začiatok. Nové hry pribudnú na túto poličku.",
			"action": "", "stats": "", "run": Callable()},
	]

func _level_stats(id: String) -> String:
	var r := LevelManager.record(id)
	if not r.get("completed", false):
		return "Ešte nedohrané"
	return "Hotovo na %d %%      Relikvie %d/3      Najlepší čas %s" % [int(r.get("best_percent", 0)), r.get("relics", []).size(), UITheme.format_time(r.get("best_time", 0.0))]

func _game_stats() -> String:
	var done := 0
	var relics := 0
	for l in LevelManager.LEVELS:
		var r := LevelManager.record(l.id)
		done += 1 if r.get("completed", false) else 0
		relics += r.get("relics", []).size()
	return "Dohrané levely %d/%d      Relikvie %d/%d" % [done, LevelManager.LEVELS.size(), relics, LevelManager.LEVELS.size() * 3]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var back := CanvasLayer.new()
	back.layer = 0
	add_child(back)
	_build_background(back)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	host = UIHost.new()
	layer.add_child(host)
	toaster = UIToaster.new()
	layer.add_child(toaster)
	host.root_back.connect(_on_root_back)
	page = _build_page()
	host.push(page)
	InputManager.device_changed.connect(func(_d): _refresh_device())
	InputManager.controller_connected.connect(func(_n): _refresh_device())
	InputManager.controller_disconnected.connect(func(_n): _refresh_device())
	_refresh_device()
	AudioManager.music("menu")
	if SaveManager.load_warning != "":
		toaster.show_message(SaveManager.load_warning)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and host:
		host.back("system")

# ------------------------------------------------------------- background ---

func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## White-to-clear ramp; tinted through self_modulate with the tile colour.
func _ramp(from: Vector2, to: Vector2, stops: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s): return s[0]))
	g.colors = PackedColorArray(stops.map(func(s): return Color(1, 1, 1, s[1])))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = from
	t.fill_to = to
	t.width = 256
	t.height = 256
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return _full(r) as TextureRect

func _build_background(parent: Node) -> void:
	_base = _full(ColorRect.new()) as ColorRect
	parent.add_child(_base)
	for i in 2:
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.modulate.a = 0.0
		parent.add_child(_full(t))
		_art.append(t)
	_shade = _ramp(Vector2(0, 0), Vector2(1, 0), [[0.0, 0.94], [0.3, 0.8], [0.62, 0.0]])
	_floor = _ramp(Vector2(0, 1), Vector2(0, 0), [[0.0, 1.0], [0.3, 0.88], [0.52, 0.0]])
	_top = _ramp(Vector2(0, 0), Vector2(0, 1), [[0.0, 0.9], [0.1, 0.6], [0.24, 0.0]])
	parent.add_child(_top)
	parent.add_child(_shade)
	parent.add_child(_floor)

# ------------------------------------------------------------------- page ---

func _build_page() -> UIPage:
	var p := UIPage.new()
	_logo = Brand.logo(50)
	p.body.add_child(_logo)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.body.add_child(bar)
	for e in [["Ovládače", func(): host.push(UISettings.controls(host))], ["Nastavenia", func(): host.push(UISettings.settings(host, toaster))], ["Mobil", func(): host.push(_phone_page())], ["Test výkonu", func(): _leave(LevelManager.goto_benchmark)]]:
		var b := _top_button(e[0], e[1])
		bar.add_child(b)
		top_buttons.append(b)
	_clock = Brand.label("", Brand.TEXT_BOLD, 26)
	_clock.custom_minimum_size.x = 92
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_clock)

	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 12)
	_info.anchor_top = 1.0
	_info.anchor_bottom = 1.0
	_info.offset_bottom = -252
	_info.offset_right = 620
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.body.add_child(_info)
	_title = Brand.label("", Brand.DISPLAY, 50)
	_title.add_theme_constant_override("line_spacing", -8)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = 620
	_info.add_child(_title)
	_text = Brand.label("", Brand.TEXT, 25)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 520
	_text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_info.add_child(_text)
	_stats = Brand.label("", Brand.TEXT_BOLD, 21, Brand.SOFT)
	_info.add_child(_stats)
	_prompt_row = HBoxContainer.new()
	_prompt_row.add_theme_constant_override("separation", 14)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UITheme.box(Brand.CORAL, Color.TRANSPARENT, 0, 23, 0.0))
	cap.custom_minimum_size = Vector2(46, 46)
	_prompt_key = Brand.label("OK", Brand.TEXT_BOLD, 21)
	_prompt_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(_prompt_key)
	_prompt_row.add_child(cap)
	_prompt = Brand.label("", Brand.TEXT_BOLD, 27)
	_prompt_row.add_child(_prompt)
	_info.add_child(_prompt_row)

	shelf = HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 26)
	shelf.anchor_top = 1.0
	shelf.anchor_bottom = 1.0
	shelf.offset_top = -DashTile.SIZE.y - 46
	p.body.add_child(shelf)
	for e in entries():
		var t := DashTile.make(e)
		t.focus_entered.connect(_show.bind(e))
		t.pressed.connect(_activate.bind(t))
		shelf.add_child(t)
		tiles.append(t)
	p.first_focus = tiles[0]
	p.ready.connect(_wire_focus)
	return p

## Big QR code: scanned from the sofa, it turns a phone into a controller.
func _phone_page() -> UIPage:
	var p := UIPage.new(0.72)
	p.overlay = true
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 56)
	p.center(row)
	row.add_child(QrCard.make(430.0))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	row.add_child(col)
	var head := Brand.label("Mobil ako\novládač", Brand.DISPLAY, 46)
	head.add_theme_constant_override("line_spacing", -6)
	col.add_child(head)
	col.add_child(Brand.label("1. Pripoj mobil na rovnakú Wi-Fi.\n2. Namier fotoaparát na QR kód.\n3. Otvor odkaz a hraj.", Brand.TEXT, 26))
	var status := Brand.label("", Brand.TEXT_BOLD, 26, Color("ffe14d"))
	col.add_child(status)
	var refresh := func() -> void: status.text = "Pripojené mobily: %d" % PhoneServer.pads().size()
	refresh.call()
	PhoneServer.changed.connect(refresh)
	p.tree_exited.connect(func() -> void: PhoneServer.changed.disconnect(refresh))
	var ok := UITheme.button("Hotovo", func() -> void: host.pop())
	col.add_child(ok)
	p.first_focus = ok
	return p

func _top_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", load(Brand.TEXT_BOLD))
	b.add_theme_font_size_override("font_size", 23)
	var clear := UITheme.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 24, 10.0)
	clear.content_margin_left = 20
	clear.content_margin_right = 20
	var on := clear.duplicate() as StyleBoxFlat
	on.bg_color = Color.WHITE
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, clear)
	b.add_theme_stylebox_override("focus", on)
	# The focus box draws above the text, so the focused label is drawn on top of it.
	var top := Brand.label(text, Brand.TEXT_BOLD, 23, Brand.INK)
	_full(top)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.visible = false
	b.add_child(top)
	b.focus_entered.connect(top.set_visible.bind(true))
	b.focus_exited.connect(top.set_visible.bind(false))
	b.pressed.connect(func():
		AudioManager.play("ui_select")
		action.call())
	return b

func _wire_focus() -> void:
	var row: Array[Control] = []
	row.assign(tiles)
	for list in [row, top_buttons]:
		for i in list.size():
			var c: Control = list[i]
			c.focus_neighbor_left = c.get_path_to(list[maxi(i - 1, 0)])
			c.focus_neighbor_right = c.get_path_to(list[mini(i + 1, list.size() - 1)])
	for t in tiles:
		t.focus_neighbor_top = t.get_path_to(top_buttons[0])
		t.focus_neighbor_bottom = t.get_path_to(t)
	for b in top_buttons:
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(tiles[0])

func _show(e: Dictionary) -> void:
	# Going up to the top bar and back down returns to the same tile.
	for b in top_buttons:
		b.focus_neighbor_bottom = b.get_path_to(_tile(e.id))
	_slide_to(tiles.find(_tile(e.id)))
	if current.get("id", "") == e.id:
		return
	var first := current.is_empty()
	current = e
	_title.text = e.title
	_text.text = e.text
	_stats.text = e.stats
	_stats.visible = e.stats != ""
	_prompt.text = e.action
	_prompt_row.visible = e.action != ""
	# The coral mark would vanish on the coral page.
	(_logo.get_child(0) as TextureRect).texture = load("res://assets/brand/mark.svg" if e.has("art") else "res://assets/brand/mark_white.svg")
	var old := _art[_front]
	_front = 1 - _front
	var new := _art[_front]
	new.texture = load(e.get("art", e.get("backdrop")))
	if _tween:
		_tween.kill()
	var time := 0.0 if first else 0.35
	_tween = create_tween().set_parallel()
	_tween.tween_property(new, "modulate:a", 1.0, time)
	_tween.tween_property(old, "modulate:a", 0.0, time)
	for c in [_shade, _floor, _top]:
		_tween.tween_property(c, "self_modulate", Color(e.color, 1.0 if e.has("art") else 0.0), time)
	_tween.tween_property(_base, "color", e.color, time)
	_info.modulate.a = 1.0 if first else 0.0
	_tween.tween_property(_info, "modulate:a", 1.0, 0.25)

## Moves the shelf so the focused tile is on screen, the next one peeking in.
func _slide_to(i: int) -> void:
	var pitch := DashTile.SIZE.x + 26.0
	var fits := maxi(1, int((page.body.size.x + 26.0) / pitch))
	_first = clampi(_first, i - fits + 1, i)
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(shelf, "position:x", -_first * pitch, 0.25)

func _tile(id: String) -> DashTile:
	for t in tiles:
		if t.entry.id == id:
			return t
	return tiles[0]

func _activate(t: DashTile) -> void:
	if _launching or not t.entry.run.is_valid():
		return
	AudioManager.play("ui_select")
	t.entry.run.call()

func _leave(go: Callable) -> void:
	_launching = true
	host.process_mode = Node.PROCESS_MODE_DISABLED
	var cover := _full(ColorRect.new()) as ColorRect
	cover.color = Color(current.color, 0.0)
	toaster.add_sibling(cover)
	var t := create_tween()
	t.tween_property(cover, "color:a", 1.0, 0.22)
	t.tween_callback(go)

func _refresh_device() -> void:
	_prompt_key.text = "OK" if InputManager.using_remote() else InputManager.prompt("ui_accept")

func _process(dt: float) -> void:
	_exit_armed = maxf(_exit_armed - dt, 0.0)
	var now := Time.get_time_dict_from_system()
	var s := "%d:%02d" % [now.hour, now.minute]
	if _clock.text != s:
		_clock.text = s

## Android TV habit: Back on the home screen leaves, but only when pressed twice.
func _on_root_back() -> void:
	if _exit_armed > 0.0:
		SaveManager.save_game()
		get_tree().quit()
		return
	_exit_armed = EXIT_WINDOW
	toaster.show_message("Stlač Späť ešte raz a TVPlay sa zavrie")
