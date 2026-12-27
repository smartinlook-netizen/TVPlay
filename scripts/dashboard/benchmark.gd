class_name Benchmark
extends Node
## Short performance test. Each step changes one thing, so the table
## shows whether the TV is limited by pixels, by drawing or by game logic.

const SETTLE := 1.2
const MEASURE := 2.4
## name, scene, lines, simulation running
const STEPS := [
	["Prázdna obrazovka", "", 720, true],
	["Buchty 1080p", "res://scenes/buchty/buchty.tscn", 1080, true],
	["Buchty 720p", "res://scenes/buchty/buchty.tscn", 720, true],
	["Buchty 540p", "res://scenes/buchty/buchty.tscn", 540, true],
	["Buchty 720p, bez textúr", "res://scenes/buchty/buchty.tscn", 720, true],
	["Buchty 720p, stojí", "res://scenes/buchty/buchty.tscn", 720, false],
	["Nepozvaní 1080p", "res://scenes/nepozvani/nepozvani.tscn", 1080, true],
	["Nepozvaní 720p", "res://scenes/nepozvani/nepozvani.tscn", 720, true],
	["Nepozvaní 720p, bez textúr", "res://scenes/nepozvani/nepozvani.tscn", 720, true],
	["Pol koňa 1080p", "res://scenes/pol_kona/pol_kona.tscn", 1080, true],
	["Pol koňa 720p", "res://scenes/pol_kona/pol_kona.tscn", 720, true],
	["Pol koňa 720p, bez textúr", "res://scenes/pol_kona/pol_kona.tscn", 720, true],
]

var rows: Array = []               # [name, fps, CPU ms, logic ms, actual lines]
var finished := false
var _layer: CanvasLayer
var _status: Label
var _scene: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	_status = Brand.label("", Brand.TEXT_BOLD, 26)
	_status.position = Vector2(64, 40)
	_layer.add_child(_status)
	RenderingServer.set_default_clear_color(Brand.INK)
	_run()

func _exit_tree() -> void:
	SettingsManager.force_lines(0.0)
	MeshKit.set_skins(SettingsManager.get_value("textures"))
	GameManager.running = false
	Engine.max_fps = 60

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		GameManager.goto_dashboard()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (finished and e.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		GameManager.goto_dashboard()

func _run() -> void:
	Engine.max_fps = 0
	var loaded := ""
	for i in STEPS.size():
		var s: Array = STEPS[i]
		_status.text = "Test výkonu %d/%d: %s" % [i + 1, STEPS.size(), s[0]]
		if s[1] != loaded:
			loaded = s[1]
			await _load(loaded)
			if not is_inside_tree():
				return
		SettingsManager.force_lines(s[2])
		MeshKit.set_skins(not "bez" in s[0])
		if _scene is PolKonaGame:
			_scene.show_textures(not "bez" in s[0])
		if _scene:
			_scene.process_mode = Node.PROCESS_MODE_INHERIT if s[3] else Node.PROCESS_MODE_DISABLED
		await get_tree().create_timer(SETTLE).timeout
		if not is_inside_tree():
			return
		var began := Time.get_ticks_usec()
		var frames := 0
		while Time.get_ticks_usec() - began < MEASURE * 1000000.0:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			frames += 1
		rows.append([s[0], frames * 1000000.0 / (Time.get_ticks_usec() - began),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(get_window().size.y * get_window().scaling_3d_scale)])
	await _load("")
	_show_results()

func _load(path: String) -> void:
	if _scene:
		_scene.queue_free()
		_scene = null
		await get_tree().process_frame
	if path == "":
		return
	_scene = (load(path) as PackedScene).instantiate()
	add_child(_scene)
	if _scene is BuchtyGame:
		# Four computer players.
		_scene.team_mode = false
		_scene.players = [99]
		_scene.bot_count = 3
		_scene._start_match()
	elif _scene is NepozvaniGame or _scene is PolKonaGame:
		_scene.demo()

func _show_results() -> void:
	finished = true
	SettingsManager.force_lines(720.0)
	_status.text = "Výsledok: odfoť celú obrazovku"
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 44)
	grid.add_theme_constant_override("v_separation", 2)
	grid.position = Vector2(64, 92)
	_layer.add_child(grid)
	for t in ["Test", "FPS", "CPU ms", "Logika ms", "Riadky"]:
		grid.add_child(Brand.label(t, Brand.TEXT_BOLD, 22, Color("ffb3a8")))
	for r in rows:
		for t in [r[0], "%.0f" % r[1], "%.1f" % r[2], "%.1f" % r[3], str(r[4])]:
			grid.add_child(Brand.label(t, Brand.TEXT_BOLD, 24))
	var info := Brand.label("%s\n%s, %d jadier, %s %s\nObrazovka %s, %d Hz, okno %s, TVPlay %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name() if OS.get_processor_name() != "" else OS.get_model_name(),
		OS.get_processor_count(), OS.get_name(), OS.get_version(), DisplayServer.screen_get_size(), int(maxf(DisplayServer.screen_get_refresh_rate(), 0.0)), get_window().size,
		ProjectSettings.get_setting("application/config/version")], Brand.TEXT, 20, Brand.SOFT)
	info.position = Vector2(64, 540)
	_layer.add_child(info)
	var back := Brand.label("OK: späť", Brand.TEXT_BOLD, 22)
	back.position = Vector2(64, 634)
	_layer.add_child(back)
	print(rows)
