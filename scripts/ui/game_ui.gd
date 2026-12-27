class_name GameUI
extends CanvasLayer
## HUD, toasts, pause menu, results and game over. Created by LevelBase.

const RESULTS_DELAY := 1.6

var hud: UIHud
var host: UIHost
var toaster: UIToaster
var mode := ""              # "", "pause", "results", "gameover"
var _finished := false      # level over: no more pausing
var _resume_in := 0
var _results: Dictionary

func _init() -> void:
	name = "GameUI"
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	hud = UIHud.new()
	add_child(hud)
	host = UIHost.new()
	add_child(host)
	toaster = UIToaster.new()
	add_child(toaster)
	host.root_back.connect(_on_root_back)
	host.page_changed.connect(_on_page_changed)
	GameManager.toast.connect(_on_toast)
	GameManager.level_completed.connect(_on_completed)
	GameManager.game_over.connect(_on_game_over)
	InputManager.controller_disconnected.connect(_on_controller_lost)

func _on_page_changed(_page_shown: UIPage) -> void:
	# Settings and its sub-screens need the whole screen.
	if mode == "pause":
		hud.visible = host.stack.size() == 1

func _on_toast(msg: String) -> void:
	toaster.show_message(msg)

func _on_controller_lost(_name: String) -> void:
	open_pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and host:
		host.back("system")
	elif what == NOTIFICATION_APPLICATION_PAUSED and host:
		open_pause()

func _input(event: InputEvent) -> void:
	# Start / Menu / P close the whole pause menu. Back and Esc are also
	# "ui_cancel" and are handled by the host, one level at a time.
	if mode == "pause" and event.is_action_pressed("pause") and not event.is_echo() and not event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume()

func _unhandled_input(event: InputEvent) -> void:
	if mode == "" and event.is_action_pressed("pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		host.back("event")

func _on_root_back() -> void:
	if mode == "pause":
		resume()
	elif mode == "":
		open_pause()

func _level() -> LevelBase:
	return get_parent() as LevelBase

# ------------------------------------------------------------------ pause ---

func open_pause() -> void:
	if mode != "" or _finished:
		return
	mode = "pause"
	_resume_in = 0
	get_tree().paused = true
	AudioManager.play("ui_select")
	toaster.dismiss_messages()
	host.push(_pause_page())

## Unpauses a few physics frames later, so the OK press that chose "Resume"
## is no longer "just pressed" and cannot make Tavi jump.
func resume() -> void:
	mode = ""
	host.clear()
	hud.visible = true
	_resume_in = 3

func _physics_process(_dt: float) -> void:
	if _resume_in > 0:
		_resume_in -= 1
		if _resume_in == 0 and mode == "":
			get_tree().paused = false

func _page(title: String, entries: Array, dim := 0.55, extra: Control = null) -> UIPage:
	var page := UIPage.new(dim)
	var v := UITheme.vbox(12)
	var t := UITheme.title(title, 48)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if extra:
		v.add_child(extra)
	var buttons: Array = []
	for e in entries:
		var b := UITheme.button(e[0], e[1], Vector2(420, 58))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		buttons.append(b)
	page.center(v)
	page.set_meta("buttons", buttons)
	for b in buttons:
		if not b.disabled:
			page.first_focus = b
			break
	page.ready.connect(func(): UITheme.chain(buttons))
	return page

func _pause_page() -> UIPage:
	var page := _page("Paused", [
		["Resume", resume],
		["Restart checkpoint", restart_checkpoint],
		["Restart level", _restart_level],
		["Settings", func(): host.push(UISettings.settings(host, toaster, 0.8))],
		["Main menu", _main_menu],
	])
	var player := _level().player if _level() else null
	if player and player.dead:
		# A respawn is already on its way; a second one would cost a life.
		page.get_meta("buttons")[1].disabled = true
	return page

func restart_checkpoint() -> void:
	var level := _level()
	if level == null or level.player.dead:
		return
	get_tree().call_group("resettable", "reset")
	GameManager.health = GameManager.MAX_HEALTH
	GameManager.health_changed.emit(GameManager.health)
	level.player.respawn(GameManager.checkpoint)
	get_tree().call_group("camera_rig", "snap")
	resume()

func _restart_level() -> void:
	_leave()
	LevelManager.goto_level(GameManager.level_id)

func _main_menu() -> void:
	_leave()
	LevelManager.goto_menu()

func _level_select() -> void:
	_leave()
	LevelManager.goto_menu("levels")

func _leave() -> void:
	host.process_mode = Node.PROCESS_MODE_DISABLED  # ignore presses during the change

func _exit_tree() -> void:
	get_tree().paused = false

# ---------------------------------------------------------------- results ---

func _on_completed(results: Dictionary) -> void:
	_results = results
	_finished = true
	if mode == "pause":
		resume()
	get_tree().create_timer(RESULTS_DELAY, false).timeout.connect(_show_results)

func _stat(icon: String, name_text: String, value: String) -> HBoxContainer:
	var h := UITheme.hbox(12)
	h.add_child(UIIcon.make(icon, 34) if icon != "" else _spacer(34))
	var n := UITheme.label(name_text, 26, UITheme.MUTED)
	n.custom_minimum_size.x = 120
	h.add_child(n)
	h.add_child(UITheme.label(value, 28, UITheme.WHITE, true))
	return h

func _spacer(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	return c

func _show_results() -> void:
	mode = "results"
	hud.visible = false
	var r := _results
	var page := UIPage.new(0.6)
	var v := UITheme.vbox(12)
	var t := UITheme.title("Level complete!", 52)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var n := UITheme.label(r.name if r.name != r.level_id else r.name.capitalize(), 30, UITheme.WHITE, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var h := UITheme.hbox(24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var stats := UITheme.vbox(10)
	stats.add_child(_stat("", "Time", UITheme.format_time(r.time) + ("   NEW BEST!" if r.new_best else "")))
	stats.add_child(_stat("token", "Tokens", "%d / %d" % [r.tokens, r.tokens_total]))
	stats.add_child(_stat("crate", "Crates", "%d / %d" % [r.crates, r.crates_total]))
	if LevelManager.info(r.level_id).get("relics", true):
		var rr := UITheme.hbox(12)
		rr.add_child(_spacer(34))
		var rl := UITheme.label("Relics", 26, UITheme.MUTED)
		rl.custom_minimum_size.x = 120
		rr.add_child(rl)
		for i in 3:
			rr.add_child(UIIcon.make("relic", 38, r.relics.has(i)))
		stats.add_child(rr)
	stats.add_child(_stat("life", "Falls", str(r.deaths)))
	var sp := UITheme.panel(stats)
	sp.custom_minimum_size.x = 520
	h.add_child(sp)
	var pct := UITheme.vbox(0)
	pct.alignment = BoxContainer.ALIGNMENT_CENTER
	for e in [["%d%%" % r.percent, 80, UITheme.AMBER], ["complete", 26, UITheme.TEAL]]:
		var l := UITheme.label(e[0], e[1], e[2], true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pct.add_child(l)
	var pp := UITheme.panel(pct)
	pp.custom_minimum_size.x = 260
	h.add_child(pp)
	v.add_child(h)
	if r.unlocked_ability != "":
		var u := UITheme.title("New ability: %s!" % UITheme.ability_name(r.unlocked_ability), 34, UITheme.TEAL)
		u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(u)
	var row := UITheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var entries := []
	var next: String = r.next_level
	if next != "" and ResourceLoader.exists(LevelManager.scene_path(next)):
		entries.append(["Next level", func():
			_leave()
			LevelManager.goto_level(next)])
	entries.append(["Replay", _restart_level])
	entries.append(["Level select", _level_select])
	entries.append(["Main menu", _main_menu])
	var buttons: Array = []
	for e in entries:
		var b := UITheme.button(e[0], e[1], Vector2(250, 58))
		row.add_child(b)
		buttons.append(b)
	v.add_child(row)
	page.center(v)
	page.first_focus = buttons[0]
	page.back_handler = func(): return true  # choose a button to move on
	page.ready.connect(func(): UITheme.chain(buttons, true))
	host.push(page)

# -------------------------------------------------------------- game over ---

func _on_game_over() -> void:
	_finished = true
	if mode == "pause":
		host.clear()
	mode = "gameover"
	get_tree().paused = true
	var msg := UITheme.label("Tavi is out of lives. Try again!", 28)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var page := _page("Game over", [["Retry", _restart_level], ["Main menu", _main_menu]], 0.72, msg)
	page.back_handler = func(): return true
	host.push(page)
