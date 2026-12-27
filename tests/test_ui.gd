extends "res://tests/test_case.gd"
## Drives menus with real key / pad events, as a TV remote would.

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

func menu(page := "") -> MainMenu:
	MainMenu.debug_level = "test"
	LevelManager.goto_menu(page)
	await _wait(2)
	for i in 30:
		await tree.process_frame
		if tree.current_scene is MainMenu and tree.current_scene.host != null:
			break
	await _wait(4)
	return tree.current_scene as MainMenu

func level() -> LevelBase:
	MainMenu.debug_level = "test"
	var l := await load_level("test")
	await pause_frames()
	return l

func ui_of(l: Node) -> GameUI:
	return l.get_node("GameUI") as GameUI

func done() -> void:
	MainMenu.debug_level = ""
	tree.paused = false

# --- main menu ---

func test_title_pages_and_back() -> void:
	var m := await menu()
	check(focus_text() == "Play", "Play focused first, got " + focus_text())
	var pages := {"World Selection": "World 1", "Character": "Axolotl", "Collection": "Totals",
		"Settings": "Music volume", "Credits": "Godot Engine"}
	var codes := [KEY_ESCAPE, KEY_BACK, KEY_BACKSPACE]
	var n := 0
	for entry in pages:
		await go_to(entry)
		await key(KEY_ENTER)
		check(m.host.stack.size() == 2 and has_text(m.host.top(), pages[entry]), "%s should open" % entry)
		check(focus_text() != "<none>", "%s needs a focused control" % entry)
		check(m.host.top().is_ancestor_of(focused()), "%s focus must be on the new page" % entry)
		await key(codes[n % 3])
		check(m.host.stack.size() == 1, "Back should leave %s" % entry)
		check(focus_text() == entry, "focus restored on %s, got %s" % [entry, focus_text()])
		n += 1
		# The page's own Back button works with OK too.
		await key(KEY_ENTER)
		var b := "Back"
		if entry == "Settings":
			await go_to("Reset progress")
			await key(KEY_RIGHT)
		else:
			await go_to(b, KEY_UP if entry == "World Selection" else KEY_DOWN)
		check(focus_text() == b, "%s Back button reachable, focus %s" % [entry, focus_text()])
		await key(KEY_ENTER)
		check(m.host.stack.size() == 1, "Back button should leave %s" % entry)
	done()

func test_level_select_states() -> void:
	SaveManager.data.levels["w1l1"] = {"completed": true, "best_percent": 73, "best_time": 62.5, "relics": [0.0, 2.0], "best_tokens": 41}
	var m := await menu("levels")
	check(m.host.stack.size() == 2, "menu_page=levels opens level select")
	check(focus_text() == "Crystal Path", "focus on next level, got " + focus_text())
	await key(KEY_UP)
	check(has_text(m.host.top(), "73%") and has_text(m.host.top(), "Relics 2/3") and has_text(m.host.top(), "1:02.50"), "record shown")
	await key(KEY_DOWN)
	check(focus_text() == "Crystal Path" and has_text(m.host.top(), "Ready to play"), "demo levels are all open")
	await key(KEY_ESCAPE)
	check(m.host.stack.size() == 1 and focus_text() == "Continue", "back to title: " + focus_text())
	done()

func test_back_on_title_confirms_exit() -> void:
	var m := await menu()
	await key(KEY_ESCAPE)
	check(has_text(m.host.top(), "Leave the game?") and focus_text() == "Cancel", "exit confirm")
	await key(KEY_RIGHT)
	check(focus_text() == "Exit", "can reach Exit")
	await key(KEY_DOWN)
	check(focus_text() == "Exit", "focus stays inside the dialog")
	await pause_frames()
	await key(KEY_BACK)
	check(m.host.stack.size() == 1 and focus_text() == "Play", "dialog closed")
	# Android: go-back request and KEY_BACK for one press act once.
	await pause_frames()
	await system_back()
	await key(KEY_BACK)
	check(m.host.stack.size() == 2, "double delivery should open one dialog, stack=%d" % m.host.stack.size())
	await pause_frames()
	await key(KEY_BACK)
	await system_back()
	check(m.host.stack.size() == 1, "double delivery should close it once")
	done()

func test_settings_change_and_persist() -> void:
	SettingsManager.set_value("show_fps", false)
	var m := await menu()
	await go_to("Settings")
	await key(KEY_ENTER)
	check(focus_text() == "Music volume", focus_text())
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	await go_to("Sound effects volume")
	await key(KEY_RIGHT)
	await go_to("Graphics")
	await key(KEY_RIGHT)
	await go_to("Camera distance")
	await key(KEY_LEFT)
	for t in ["Vibration", "Show FPS", "Invert camera left / right", "Swap jump / spin buttons"]:
		await go_to(t)
		await key(KEY_ENTER)
	SaveManager.load_game()
	check(absf(SettingsManager.get_value("music_volume") - 0.5) < 0.01, "music %s" % SettingsManager.get_value("music_volume"))
	check(absf(SettingsManager.get_value("sfx_volume") - 1.0) < 0.01, "sfx")
	check(SettingsManager.get_value("profile") == 2, "profile")
	check(SettingsManager.get_value("camera_distance") == 0, "camera")
	check(SettingsManager.get_value("vibration") == false, "vibration")
	check(SettingsManager.get_value("show_fps") == true, "fps")
	check(SettingsManager.get_value("invert_camera_x") == true, "invert")
	check(SettingsManager.get_value("swap_jump_spin") == true, "swap")
	check(InputManager.prompt("jump") == "OK", "remote prompt unchanged")
	await key(KEY_ESCAPE)
	await key(KEY_ENTER)
	check(has_text(m.host.top(), "50%") and has_text(m.host.top(), "High"), "values shown after reopening")
	SettingsManager.set_value("swap_jump_spin", false)
	SettingsManager.set_value("profile", 1)
	SettingsManager.set_value("show_fps", false)
	done()

func test_controls_input_test_and_reset() -> void:
	SaveManager.data.levels["w1l1"] = {"completed": true}
	SaveManager.data.abilities.double_jump = true
	var m := await menu()
	await go_to("Settings")
	await key(KEY_ENTER)
	await go_to("Controls help")
	await key(KEY_ENTER)
	check(has_text(m.host.top(), "TV remote") and has_text(m.host.top(), "Gamepad"), "controls page")
	await key(KEY_ESCAPE)
	check(focus_text() == "Controls help", "focus restored: " + focus_text())
	await key(KEY_RIGHT)
	check(focus_text() == "Input test", focus_text())
	await key(KEY_ENTER)
	await key(KEY_F5)
	await _wait(8)
	var log_label := m.host.top().find_child("KeyLog", true, false) as Label
	check(log_label != null and log_label.text.contains("F5"), "key log shows F5")
	await key(KEY_ENTER)
	check(has_text(m.host.top(), "Input test"), "one OK stays on input test")
	await key(KEY_ENTER)
	check(focus_text() == "Input test", "two OKs leave: " + focus_text())
	await key(KEY_DOWN)
	await key(KEY_LEFT)
	check(focus_text() == "Reset progress", focus_text())
	await key(KEY_ENTER)
	check(focus_text() == "Cancel", "Cancel is the default")
	await key(KEY_ENTER)
	check(SaveManager.data.levels.has("w1l1"), "cancel keeps progress")
	await key(KEY_ENTER)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(SaveManager.data.levels.is_empty() and not SaveManager.data.abilities.double_jump, "progress erased")
	check(focus_text() == "Reset progress", "focus back after dialog: " + focus_text())
	done()

func test_gamepad_navigation() -> void:
	var m := await menu()
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(focus_text() == "World Selection", "dpad: " + focus_text())
	await stick(JOY_AXIS_LEFT_Y, 1.0)
	check(focus_text() == "Character", "stick moves one step: " + focus_text())
	await pad(JOY_BUTTON_A)
	check(m.host.stack.size() == 2, "A opens")
	await pad(JOY_BUTTON_B)
	check(m.host.stack.size() == 1 and focus_text() == "Character", "B goes back")
	done()

func test_play_starts_level() -> void:
	await menu()
	await key(KEY_ENTER)
	for i in 40:
		await tree.process_frame
		if tree.current_scene is LevelBase:
			break
	check(tree.current_scene is LevelBase, "Play should start a level")
	if tree.current_scene is LevelBase:
		await frames(20)
		check(tree.current_scene.has_node("GameUI"), "level has the game UI")
		check(tree.current_scene.player.is_on_floor(), "OK that started the level did not make Tavi jump")
	done()

# --- in game ---

func test_pause_resume_without_jumping() -> void:
	var l := await level()
	var ui := ui_of(l)
	var jumps := [0]
	l.player.jumped.connect(func(): jumps[0] += 1)
	await key(KEY_BACK)
	check(tree.paused and ui.mode == "pause", "Back pauses")
	check(focus_text() == "Resume", focus_text())
	await key(KEY_ENTER)
	await frames(20)
	check(not tree.paused and ui.mode == "", "resumed")
	check(jumps[0] == 0 and l.player.is_on_floor(), "OK on Resume must not jump")
	await pause_frames()
	await system_back()
	await key(KEY_BACK)
	check(tree.paused and ui.host.stack.size() == 1, "system back pauses once")
	await pause_frames()
	await system_back()
	await key(KEY_BACK)
	await frames(10)
	check(not tree.paused, "system back resumes once")
	await pause_frames()
	await pad(JOY_BUTTON_START)
	check(tree.paused, "Start pauses")
	await go_to("Settings")
	await key(KEY_ENTER)
	check(has_text(ui.host.top(), "Music volume"), "settings from pause")
	await key(KEY_ESCAPE)
	check(focus_text() == "Settings" and tree.paused, "one level up: " + focus_text())
	await pad(JOY_BUTTON_START)
	await frames(10)
	check(not tree.paused, "Start resumes")
	await key(KEY_ENTER, 4)
	await frames(6)
	check(jumps[0] == 1, "jump still works after menus, jumps=%d" % jumps[0])
	done()

func test_restart_checkpoint_keeps_lives() -> void:
	var l := await level()
	GameManager.damage(2)
	l.player.global_position = Vector3(0, 0.1, -6)
	await frames(5)
	await key(KEY_ESCAPE)
	await go_to("Restart checkpoint")
	await key(KEY_ENTER)
	await frames(20)
	check(GameManager.lives == GameManager.START_LIVES, "lives unchanged")
	check(GameManager.health == GameManager.MAX_HEALTH, "health restored")
	check(l.player.position.distance_to(GameManager.checkpoint.origin) < 1.0, "back at checkpoint")
	check(not tree.paused, "running again")
	check(ui_of(l).hud.hearts.all(func(h): return h.filled), "hearts refilled")
	done()

func test_toast_and_controller_disconnect() -> void:
	var l := await level()
	var ui := ui_of(l)
	GameManager.toast.emit("Checkpoint saved")
	await _wait(3)
	check(ui.toaster.text() == "Checkpoint saved", "toast shown")
	InputManager.controller_disconnected.emit("Controller")
	await _wait(3)
	check(tree.paused and ui.mode == "pause", "disconnect pauses")
	check(ui.toaster.text() == "Controller disconnected", "notice: " + ui.toaster.text())
	InputManager.controller_connected.emit("Test Pad")
	await _wait(3)
	check(ui.toaster.text().contains("Test Pad"), "connect notice")
	await key(KEY_ENTER)
	await frames(10)
	check(not tree.paused, "resumed with remote")
	done()

func test_pause_restart_and_main_menu() -> void:
	await level()
	GameManager.add_token(5)
	await key(KEY_ESCAPE)
	await go_to("Restart level")
	await key(KEY_ENTER)
	await frames(30)
	check(tree.current_scene is LevelBase and GameManager.tokens == 0 and not tree.paused, "level restarted")
	await pause_frames()
	await key(KEY_ESCAPE)
	await go_to("Main menu")
	await key(KEY_ENTER)
	await frames(30)
	check(tree.current_scene is MainMenu and not tree.paused, "main menu")
	done()

func _finish_level() -> GameUI:
	var l := await level()
	GameManager.add_relic(1)
	GameManager.complete_level()
	await tree.create_timer(GameUI.RESULTS_DELAY + 0.4).timeout
	return ui_of(l)

func test_results_screen() -> void:
	var ui := await _finish_level()
	check(ui.mode == "results" and has_text(ui.host.top(), "Level complete!"), "results shown")
	check(has_text(ui.host.top(), "NEW BEST") and has_text(ui.host.top(), "%"), "stats")
	check(focus_text() == "Replay", "test level has no next level: " + focus_text())
	await key(KEY_ESCAPE)
	check(ui.mode == "results" and focus_text() == "Replay", "Back keeps results")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	check(focus_text() == "Main menu", focus_text())
	await key(KEY_LEFT)
	check(focus_text() == "Level select", focus_text())
	await key(KEY_ENTER)
	await frames(30)
	var m := tree.current_scene as MainMenu
	check(m != null and m.host.stack.size() == 2 and has_text(m.host.top(), "World Selection"), "level select opens")
	done()

func test_results_replay() -> void:
	await _finish_level()
	await key(KEY_ENTER)
	await frames(30)
	check(tree.current_scene is LevelBase and GameManager.running and ui_of(tree.current_scene).mode == "", "replay")
	done()

func test_game_over() -> void:
	var l := await level()
	var ui := ui_of(l)
	GameManager.lives = 1
	GameManager.lose_life()
	await _wait(4)
	check(tree.paused and ui.mode == "gameover" and focus_text() == "Retry", "game over: " + focus_text())
	await key(KEY_ESCAPE)
	check(ui.mode == "gameover", "Back keeps game over")
	await key(KEY_ENTER)
	await frames(30)
	check(GameManager.lives == GameManager.START_LIVES and not tree.paused, "retry restarts")
	done()

# -------------------------------------------------------- TVPlay dashboard ---

func dashboard() -> Dashboard:
	release_all()
	LevelManager.goto_dashboard()
	for i in 30:
		await tree.process_frame
		if tree.current_scene is Dashboard:
			break
	await _wait(10)
	return tree.current_scene as Dashboard

func test_dashboard_navigation() -> void:
	var d := await dashboard()
	check(focus_text() == "" and focused() == d.tiles[0], "first tile focused")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	check(focused() == d.tiles[2] and d.current.id == "jungle", "third tile shown")
	await key(KEY_UP)
	check(focus_text() == "Ovládače", "up reaches the top bar: " + focus_text())
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(d.host.stack.size() == 2, "settings open")
	await key(KEY_ESCAPE)
	check(focus_text() == "Nastavenia", "focus restored after settings")
	await key(KEY_DOWN)
	check(focused() == d.tiles[2], "down returns to the same tile")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await tree.create_timer(0.4, true).timeout
	var r := d.tiles[4].get_global_rect()
	check(r.position.x > 0 and r.end.x <= tree.root.get_visible_rect().size.x, "last tile slid into view")
	await key(KEY_ENTER)
	check(tree.current_scene == d and not d._launching, "coming-soon tile starts nothing")
	done()

func test_dashboard_back_needs_two_presses() -> void:
	var d := await dashboard()
	await key(KEY_ESCAPE)
	check(d.toaster.text().contains("Stlač Späť"), "first Back only warns")
	check(d._exit_armed > 0.0, "second Back is armed")
	done()

func test_dashboard_launches_and_game_returns() -> void:
	var d := await dashboard()
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await tree.create_timer(0.8, true).timeout
	check(tree.current_scene is MainMenu, "Wild Run opens its menu")
	await key(KEY_ESCAPE)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	await tree.create_timer(0.5, true).timeout
	check(tree.current_scene is Dashboard, "Exit returns to TVPlay")
	d = tree.current_scene as Dashboard
	if d:
		await key(KEY_RIGHT)
		await key(KEY_RIGHT)
		await key(KEY_ENTER)
		await tree.create_timer(1.0, true).timeout
		check(tree.current_scene is LevelBase and tree.current_scene.level_id == "w1l1", "level tile starts the level")
	done()
