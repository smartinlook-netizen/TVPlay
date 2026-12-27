extends "res://tests/test_case.gd"
## Drives the dashboard and settings with real key / pad events, as a TV remote would.

# --- input helpers ---

func _wait(n := 3) -> void:
	for i in n:
		await tree.process_frame

func key(code: Key, hold_frames := 1) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold_frames if down else 2)

func pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _wait(2)

func stick(axis: JoyAxis, v: float) -> void:
	for value in [v, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = value
		Input.parse_input_event(e)
		await _wait(2)

func system_back() -> void:
	tree.root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(3)

func pause_frames() -> void:
	# Longer than the Back de-duplication window.
	await tree.create_timer(0.35, true).timeout

# --- state helpers ---

func focused() -> Control:
	return tree.root.gui_get_focus_owner()

func focus_text() -> String:
	var f := focused()
	if f == null or not f.is_visible_in_tree():
		return "<none>"
	return (f as Button).text.strip_edges() if f is Button else str(f.name)

## Walks with Down until the wanted button has focus.
func go_to(text: String, code := KEY_DOWN) -> bool:
	for i in 20:
		if focus_text() == text:
			return true
		await key(code)
	check(false, "could not reach '%s', focus is '%s'" % [text, focus_text()])
	return false

func has_text(node: Node, text: String) -> bool:
	if (node is Label or node is Button) and node.text.contains(text):
		return true
	for c in node.get_children():
		if has_text(c, text):
			return true
	return false

func done() -> void:
	release_all()
	await tree.process_frame

func dashboard() -> Dashboard:
	release_all()
	GameManager.goto_dashboard()
	for i in 30:
		await tree.process_frame
		if tree.current_scene is Dashboard:
			break
	await _wait(10)
	return tree.current_scene as Dashboard

func open_top(d: Dashboard, i: int) -> void:
	await key(KEY_UP)
	for n in i:
		await key(KEY_RIGHT)
	check(focused() == d.top_buttons[i], "top button %d: %s" % [i, focus_text()])
	await key(KEY_ENTER)

func test_navigation() -> void:
	var d := await dashboard()
	check(focused() == d.tiles[0] and d.current.id == "buchty", "Buchty is first")
	await key(KEY_RIGHT)
	check(focused() == d.tiles[1] and d.current.id == "nepozvani", "second tile shown")
	await key(KEY_RIGHT)
	check(focused() == d.tiles[2] and d.current.id == "pol_kona", "third tile shown")
	await key(KEY_RIGHT)
	check(focused() == d.tiles[3] and d.current.id == "next", "fourth tile shown")
	await key(KEY_ENTER)
	check(tree.current_scene == d and not d._launching, "coming-soon tile starts nothing")
	await key(KEY_UP)
	check(focus_text() == "Ovládače", "up reaches the top bar: " + focus_text())
	await key(KEY_DOWN)
	check(focused() == d.tiles[3], "down returns to the same tile")
	done()

func test_gamepad_navigation() -> void:
	var d := await dashboard()
	await pad(JOY_BUTTON_DPAD_UP)
	await stick(JOY_AXIS_LEFT_X, 1.0)
	check(focus_text() == "Nastavenia", "stick moves one step: " + focus_text())
	await pad(JOY_BUTTON_A)
	check(d.host.stack.size() == 2, "A opens")
	await pad(JOY_BUTTON_B)
	check(d.host.stack.size() == 1 and focus_text() == "Nastavenia", "B goes back")
	done()

func test_settings_change_and_persist() -> void:
	var d := await dashboard()
	await open_top(d, 1)
	check(focus_text() == "Hudba", focus_text())
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	await go_to("Zvuky")
	await key(KEY_RIGHT)
	await go_to("Grafika")
	await key(KEY_RIGHT)
	for t in ["Vibrácie", "Ukazovať FPS"]:
		await go_to(t)
		await key(KEY_ENTER)
	SaveManager.load_game()
	check(absf(SettingsManager.get_value("music_volume") - 0.5) < 0.01, "music")
	check(absf(SettingsManager.get_value("sfx_volume") - 1.0) < 0.01, "sfx")
	check(SettingsManager.get_value("profile") == 2, "profile")
	check(SettingsManager.get_value("vibration") == false, "vibration")
	check(SettingsManager.get_value("show_fps") == false, "fps")
	await key(KEY_ESCAPE)
	check(focus_text() == "Nastavenia", "focus restored after settings")
	await key(KEY_ENTER)
	check(has_text(d.host.top(), "50%") and has_text(d.host.top(), "Vysoká"), "values shown after reopening")
	SettingsManager.set_value("profile", 1)
	done()

func test_textures_button() -> void:
	var b := UISettings.textures_button()
	for on in [false, true]:
		b.pressed.emit()
		check(SettingsManager.get_value("textures") == on and ("texture(" in MeshKit.skin_material().shader.code) == on, "textures %s: %s" % [on, b.text])
	b.free()

func test_old_save_keeps_settings() -> void:
	SaveManager.data = {"levels": {"w1l1": {"completed": true}}, "abilities": {"double_jump": true}, "boss_defeated": [], "settings": {"music_volume": 0.2, "camera_distance": 2}}
	SaveManager.save_game()
	SaveManager.load_game()
	check(absf(SettingsManager.get_value("music_volume") - 0.2) < 0.01 and SaveManager.load_warning == "", "a save from 0.7 still loads")

func test_controls_and_input_test() -> void:
	var d := await dashboard()
	await open_top(d, 0)
	check(has_text(d.host.top(), "Ovládač TV") and has_text(d.host.top(), "Mobil"), "controls page")
	await key(KEY_ENTER)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await go_to("Test ovládača")
	await key(KEY_RIGHT)
	check(focus_text() == "Späť", focus_text())
	await key(KEY_LEFT)
	await key(KEY_ENTER)
	await key(KEY_F5)
	await _wait(8)
	var log_label := d.host.top().find_child("KeyLog", true, false) as Label
	check(log_label != null and log_label.text.contains("F5"), "key log shows F5")
	await key(KEY_ENTER)
	check(d.host.stack.size() == 3, "one OK stays on the test")
	await key(KEY_ENTER)
	check(focus_text() == "Test ovládača", "two OKs leave: " + focus_text())
	done()

func test_toast_and_controller_disconnect() -> void:
	var d := await dashboard()
	InputManager.controller_connected.emit("Test pad")
	await _wait()
	check(d.toaster.text() == "Ovládač pripojený: Test pad", d.toaster.text())
	InputManager.controller_disconnected.emit("Test pad")
	await _wait()
	check(d.toaster.text() == "Ovládač sa odpojil", d.toaster.text())
	done()

func test_back_needs_two_presses() -> void:
	var d := await dashboard()
	await key(KEY_ESCAPE)
	check(d.toaster.text().contains("Stlač Späť"), "first Back only warns")
	check(d._exit_armed > 0.0, "second Back is armed")
	done()

func test_game_starts() -> void:
	await dashboard()
	await key(KEY_ENTER)
	await tree.create_timer(0.8, true).timeout
	check(tree.current_scene is BuchtyGame, "OK starts Buchty")
	GameManager.goto_dashboard()
	await _wait(10)
	done()
