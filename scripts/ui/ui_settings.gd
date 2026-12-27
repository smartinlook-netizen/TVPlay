class_name UISettings
extends RefCounted
## Settings, controls help, input test and confirm pages (menu and pause).

const PROFILE_HELP := [
	"Low: smallest 3D resolution and shortest view. For slow TVs.",
	"Standard: tuned for TVs, aims for 60 FPS. Recommended.",
	"High: real shadows, 1080p 3D, long view. For fast devices only.",
]

static func _volume_row(key: String, title: String) -> UISettingRow:
	var v: Array = []
	var n: Array = []
	for i in 11:
		v.append(i / 10.0)
		n.append("%d%%" % (i * 10))
	var r := UISettingRow.make(key, title, v, n, "Left and Right change the volume.")
	r.wrap_on_ok = true
	return r

static func settings(host: UIHost, toaster: UIToaster, dim := 0.6) -> UIPage:
	var page := UIPage.new(dim)
	var col := UITheme.vbox(3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Settings", 36)))
	var onoff := [false, true]
	var names := ["Off", "On"]
	var rows: Array = [
		_volume_row("music_volume", "Music volume"),
		_volume_row("sfx_volume", "Sound effects volume"),
		UISettingRow.make("profile", "Graphics", [0, 1, 2], SettingsManager.PROFILE_NAMES),
		UISettingRow.make("camera_distance", "Camera distance", [0, 1, 2], SettingsManager.CAMERA_NAMES, "How far the camera follows behind Tavi."),
		UISettingRow.make("vibration", "Vibration", onoff, names, "Gamepads only."),
		UISettingRow.make("show_fps", "Show FPS", onoff, names, "Frames per second and memory in the corner."),
		UISettingRow.make("invert_camera_x", "Invert camera left / right", onoff, names, "Gamepad right stick."),
		UISettingRow.make("swap_jump_spin", "Swap jump / spin buttons", onoff, names, "Gamepad: Off = A jumps, X spins. On = X jumps, A spins."),
	]
	var focusables: Array = []
	for r in rows:
		col.add_child(_centered(r))
		focusables.append(r)
	var controls_b := UITheme.button("Controls help", func(): host.push(controls(host)), Vector2(354, 44))
	var test_b := UITheme.button("Input test", func(): host.push(input_test(host)), Vector2(354, 44))
	var reset_b := UITheme.button("Reset progress", func():
		host.push(confirm(host, "Reset all progress?", "Levels, relics and abilities will be erased.\nSettings are kept.", "Erase progress", func():
			SaveManager.reset_progress()
			toaster.show_message("Progress has been reset"))), Vector2(354, 44))
	var back_b := UITheme.button("Back", func(): host.pop(), Vector2(354, 44))
	for b in [controls_b, test_b, reset_b, back_b]:
		b.add_theme_font_size_override("font_size", 24)
	var r1 := UITheme.hbox(12)
	r1.add_child(controls_b)
	r1.add_child(test_b)
	var r2 := UITheme.hbox(12)
	r2.add_child(reset_b)
	r2.add_child(back_b)
	for h in [r1, r2]:
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_top", 6)
		m.add_child(h)
		col.add_child(_centered(m))
	var help := UITheme.label(" ", 24, UITheme.MUTED)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)
	page.fill(col)
	page.first_focus = rows[0]

	page.ready.connect(func():
		# Settings rows form a column; the four buttons form a 2 x 2 grid below.
		UITheme.chain(focusables + [controls_b, reset_b])
		_link(test_b, rows.back(), back_b, controls_b, controls_b)
		_link(back_b, test_b, rows[0], reset_b, reset_b)
		_link(controls_b, rows.back(), reset_b, test_b, test_b)
		_link(reset_b, controls_b, rows[0], back_b, back_b))
	for r in rows:
		r.focus_entered.connect(func():
			help.text = PROFILE_HELP[r.index()] if r.key == "profile" else r.hint)
		if r.key == "profile":
			r.pressed.connect(func(): help.text = PROFILE_HELP[r.index()])
			r.gui_input.connect(func(_e): help.text = PROFILE_HELP[r.index()])
	for b in [controls_b, test_b, reset_b, back_b]:
		b.focus_entered.connect(func(): help.text = " ")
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
	p.custom_minimum_size = Vector2(552, 0)
	return p

static func controls(host: UIHost) -> UIPage:
	var page := UIPage.new(0.82)
	var col := UITheme.vbox(16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Controls", 36)))
	var swap: bool = SettingsManager.get_value("swap_jump_spin")
	var h := UITheme.hbox(20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_table("TV remote", [
		["Move", "D-pad"],
		["Jump", "OK"],
		["Spin", "OK again in the air"],
		["Spin (ground)", "Play / Pause"],
		["Pause", "Back or Menu"],
		["Menus", "D-pad, OK, Back"],
		["Remote tip", "Jump right after a\ndirection keeps going"],
	]))
	h.add_child(_table("Gamepad", [
		["Move", "Left stick or D-pad"],
		["Jump", "X" if swap else "A"],
		["Spin", ("A" if swap else "X") + " or right bumper"],
		["Look around", "Right stick"],
		["Walk", "Hold left trigger"],
		["Pause", "Start"],
		["Menus", "A = select, B = back"],
	]))
	col.add_child(h)
	col.add_child(_centered(UITheme.label("Keyboard: arrows or WASD, Space or Enter to jump, X or Shift to spin, Esc to pause.", 24, UITheme.MUTED)))
	var b := UITheme.button("Back", func(): host.pop(), Vector2(320, 52))
	col.add_child(_centered(b))
	page.fill(col)
	page.first_focus = b
	page.ready.connect(func(): UITheme.chain([b]))
	return page

static func input_test(host: UIHost) -> UIPage:
	var page := UIPage.new(0.86)
	var col := UITheme.vbox(12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_centered(UITheme.title("Input test", 36)))
	col.add_child(_centered(UITheme.label("Press buttons on your remote or gamepad. The newest code is at the top.", 24, UITheme.MUTED)))
	var status := UITheme.label("", 24, UITheme.TEAL, true)
	col.add_child(_centered(status))
	var log_label := UITheme.label("", 26)
	log_label.name = "KeyLog"
	log_label.custom_minimum_size = Vector2(760, 8 * 37)
	col.add_child(_centered(UITheme.panel(log_label)))
	col.add_child(_centered(UITheme.label("Back leaves this screen (open it again to see Back's code).", 24, UITheme.MUTED)))
	# OK must be testable too, so one press does not leave.
	var b := UITheme.button("Done: press OK twice", Callable(), Vector2(420, 52))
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
		log_label.text = "\n".join(InputManager.last_key_log) if not InputManager.last_key_log.is_empty() else "(nothing yet)"
		var pads := Input.get_connected_joypads().map(func(i): return Input.get_joy_name(i))
		status.text = "Last used: %s   |   Gamepads: %s" % [
			"remote / keyboard" if InputManager.using_remote() else "gamepad",
			", ".join(pads) if not pads.is_empty() else "none"]
	var timer := Timer.new()
	timer.wait_time = 0.05
	timer.autostart = true
	timer.timeout.connect(update)
	page.add_child(timer)
	page.ready.connect(func():
		UITheme.chain([b])
		update.call())
	return page

## Modal yes/no. Cancel has the focus, so a double press cannot destroy data.
static func confirm(host: UIHost, title: String, message: String, yes_text: String, on_yes: Callable) -> UIPage:
	var page := UIPage.new(0.7)
	page.overlay = true
	var v := UITheme.vbox(18)
	v.add_child(_centered(UITheme.label(title, 36, UITheme.AMBER, true)))
	var m := UITheme.label(message, 24)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(m)
	var h := UITheme.hbox(20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var no := UITheme.button("Cancel", func(): host.pop(), Vector2(260, 56))
	var yes := UITheme.button(yes_text, func():
		host.pop()
		on_yes.call(), Vector2(260, 56))
	h.add_child(no)
	h.add_child(yes)
	v.add_child(h)
	var p := UITheme.panel(v)
	p.custom_minimum_size = Vector2(640, 0)
	# Opaque so the page behind does not bleed through the text.
	var frame := UITheme.box(UITheme.NAVY, UITheme.AMBER, 3, 22, 28.0)
	frame.content_margin_top = 22.0
	frame.content_margin_bottom = 26.0
	p.add_theme_stylebox_override("panel", frame)
	page.center(p)
	page.first_focus = no
	page.ready.connect(func(): UITheme.chain([no, yes], true))
	return page
