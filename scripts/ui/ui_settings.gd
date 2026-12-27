class_name UISettings
extends RefCounted
## Settings, controls help and input test pages.

const PROFILE_HELP := [
	"Najnižšie rozlíšenie. Pre pomalé televízory.",
	"Ladená pre televízory, cieľ je 60 FPS. Odporúčaná.",
	"Skutočné tiene a 1080p. Len pre rýchle zariadenia.",
]

static func _volume_row(key: String, title: String) -> UISettingRow:
	var v: Array = []
	var n: Array = []
	for i in 11:
		v.append(i / 10.0)
		n.append("%d%%" % (i * 10))
	var r := UISettingRow.make(key, title, v, n, "Doľava a doprava meníš hlasitosť.")
	r.wrap_on_ok = true
	return r

## Pause menu button that switches textures at once.
static func textures_button(on_change := Callable()) -> Button:
	var b := UITheme.button("")
	var name_it := func(): b.text = "Textúry: %s" % ("zapnuté" if SettingsManager.get_value("textures") else "vypnuté")
	name_it.call()
	b.pressed.connect(func():
		SettingsManager.set_value("textures", not SettingsManager.get_value("textures"))
		if on_change.is_valid():
			on_change.call()
		name_it.call())
	return b

static func settings(host: UIHost) -> UIPage:
	var page := UIPage.new(0.82)
	var col := UITheme.vbox(6)
	var help := UITheme.label(" ", 24, UITheme.MUTED)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Nastavenia", 40)))
	var onoff := [false, true]
	var names := ["Vypnuté", "Zapnuté"]
	var rows: Array = [
		_volume_row("music_volume", "Hudba"),
		_volume_row("sfx_volume", "Zvuky"),
		UISettingRow.make("profile", "Grafika", [0, 1, 2], SettingsManager.PROFILE_NAMES),
		UISettingRow.make("textures", "Textúry", onoff, names, "Drevo, látky, tráva a omietka. Vypni ich, ak hra seká."),
		UISettingRow.make("vibration", "Vibrácie", onoff, names, "Gamepady a mobily s Androidom."),
		UISettingRow.make("show_fps", "Ukazovať FPS", onoff, names, "Počet snímok za sekundu v rohu obrazovky."),
	]
	for r in rows:
		col.add_child(_centered(r))
	var test_b := UITheme.button("Test ovládača", func(): host.push(input_test(host)), Vector2(354, 48))
	var back_b := UITheme.button("Späť", func(): host.pop(), Vector2(354, 48))
	var pair := UITheme.hbox(12)
	for b in [test_b, back_b]:
		b.add_theme_font_size_override("font_size", 24)
		b.focus_entered.connect(func(): help.text = " ")
		pair.add_child(b)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 10)
	m.add_child(pair)
	col.add_child(_centered(m))
	col.add_child(help)
	page.fill(col)
	page.first_focus = rows[0]
	page.ready.connect(func():
		UITheme.chain(rows + [test_b])
		_link(test_b, rows.back(), rows[0], back_b, back_b)
		_link(back_b, rows.back(), rows[0], test_b, test_b))
	for r in rows:
		r.focus_entered.connect(func():
			help.text = PROFILE_HELP[r.index()] if r.key == "profile" else r.hint)
		if r.key == "profile":
			r.pressed.connect(func(): help.text = PROFILE_HELP[r.index()])
			r.gui_input.connect(func(_e): help.text = PROFILE_HELP[r.index()])
	return page

static func _link(c: Control, up: Control, down: Control, left: Control, right: Control) -> void:
	c.focus_neighbor_top = c.get_path_to(up)
	c.focus_neighbor_bottom = c.get_path_to(down)
	c.focus_neighbor_left = c.get_path_to(left)
	c.focus_neighbor_right = c.get_path_to(right)

static func _centered(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c

static func _table(title: String, rows: Array) -> PanelContainer:
	var v := UITheme.vbox(8)
	v.add_child(UITheme.label(title, 30, UITheme.AMBER, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	for r in rows:
		g.add_child(UITheme.label(r[0], 24, UITheme.MUTED))
		g.add_child(UITheme.label(r[1], 24, UITheme.WHITE, true))
	v.add_child(g)
	var p := UITheme.panel(v)
	p.custom_minimum_size = Vector2(362, 0)
	return p

static func controls(host: UIHost) -> UIPage:
	var page := UIPage.new(0.82)
	var col := UITheme.vbox(16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Ovládače", 40)))
	var h := UITheme.hbox(20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_table("Ovládač TV", [
		["Pohyb", "šípky"],
		["Buchni", "OK"],
		["Chyť a hoď", "podrž OK, pusti"],
		["Pauza", "Späť"],
	]))
	h.add_child(_table("Gamepad", [
		["Pohyb", "ľavá páčka"],
		["Buchni", "A alebo X"],
		["Chyť a hoď", "podrž A, pusti"],
		["Pauza", "Start"],
	]))
	h.add_child(_table("Mobil", [
		["Pohyb", "páčka vľavo"],
		["Buchni", "BUCHNI!"],
		["Chyť a hoď", "podrž, pusti"],
		["Pauza", "Pauza"],
	]))
	col.add_child(h)
	col.add_child(_centered(UITheme.label("Mobil pripojíš v hornom menu cez položku Mobil.", 24, UITheme.MUTED)))
	var b := UITheme.button("Späť", func(): host.pop(), Vector2(320, 52))
	col.add_child(_centered(b))
	page.fill(col)
	page.first_focus = b
	page.ready.connect(func(): UITheme.chain([b]))
	return page

static func input_test(host: UIHost) -> UIPage:
	var page := UIPage.new(0.86)
	var col := UITheme.vbox(12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Test ovládača", 40)))
	col.add_child(_centered(UITheme.label("Stláčaj tlačidlá na ovládači. Najnovšie je hore.", 24, UITheme.MUTED)))
	var status := UITheme.label("", 24, UITheme.TEAL, true)
	col.add_child(_centered(status))
	var log_label := UITheme.label("", 26)
	log_label.name = "KeyLog"
	log_label.custom_minimum_size = Vector2(760, 8 * 37)
	col.add_child(_centered(UITheme.panel(log_label)))
	col.add_child(_centered(UITheme.label("Tlačidlom Späť odídeš.", 24, UITheme.MUTED)))
	# OK must be testable too, so one press does not leave.
	var b := UITheme.button("Hotovo: stlač OK dvakrát", Callable(), Vector2(420, 52))
	var last := [-100000]
	b.pressed.connect(func():
		var now := Time.get_ticks_msec()
		if now - last[0] < 800:
			host.pop()
		last[0] = now)
	col.add_child(_centered(b))
	page.fill(col)
	page.first_focus = b
	var update := func():
		log_label.text = "\n".join(InputManager.last_key_log) if not InputManager.last_key_log.is_empty() else "(zatiaľ nič)"
		var pads := Input.get_connected_joypads().map(func(i): return Input.get_joy_name(i))
		status.text = "Naposledy: %s      Gamepady: %s      Mobily: %d" % [
			"ovládač TV" if InputManager.using_remote() else "gamepad",
			", ".join(pads) if not pads.is_empty() else "žiadne", PhoneServer.pads().size()]
	var timer := Timer.new()
	timer.wait_time = 0.05
	timer.autostart = true
	timer.timeout.connect(update)
	page.add_child(timer)
	page.ready.connect(func():
		UITheme.chain([b])
		update.call())
	return page
