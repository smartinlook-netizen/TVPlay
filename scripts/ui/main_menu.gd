class_name MainMenu
extends Node
## Title screen and all menu pages.

## Test hook: when set, every level start loads this scene id instead.
static var debug_level := ""

var backdrop: MenuBackdrop
var host: UIHost
var toaster: UIToaster

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	backdrop = MenuBackdrop.new()
	add_child(backdrop)
	var layer := CanvasLayer.new()
	add_child(layer)
	host = UIHost.new()
	layer.add_child(host)
	toaster = UIToaster.new()
	layer.add_child(toaster)
	host.root_back.connect(_ask_exit)
	host.page_changed.connect(_on_page)
	host.push(_title_page())
	if LevelManager.menu_page == "levels":
		host.push(_levels_page())
	LevelManager.menu_page = ""
	SettingsManager.apply_graphics()
	AudioManager.music("menu")
	if SaveManager.load_warning != "":
		toaster.show_message(SaveManager.load_warning)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and host:
		host.back("system")

func _on_page(page: UIPage) -> void:
	# Dialogs keep the view of the page below them.
	if not page.overlay:
		backdrop.set_view(page.get_meta("view", "title"))

func _ask_exit() -> void:
	host.push(UISettings.confirm(host, "Leave the game?", "Your progress is saved.", "Exit", func():
		SaveManager.save_game()
		LevelManager.goto_dashboard()))

## First unlocked level that is not finished; the last one when all are done.
func continue_level() -> String:
	var last := ""
	for l in LevelManager.LEVELS:
		if LevelManager.is_unlocked(l.id):
			last = l.id
			if not LevelManager.record(l.id).get("completed", false):
				return l.id
	return last

func start_level(id: String) -> void:
	if debug_level != "":
		id = debug_level
	if not ResourceLoader.exists(LevelManager.scene_path(id)):
		toaster.show_message("This level is not ready yet")
		return
	host.process_mode = Node.PROCESS_MODE_DISABLED  # ignore presses during the change
	LevelManager.goto_level(id)

# ------------------------------------------------------------------ title ---

func _title_page() -> UIPage:
	var page := UIPage.new()
	var col := UITheme.vbox(9)
	var logo := UITheme.vbox(-18)
	logo.add_child(UITheme.title("TVPLAY", 56, UITheme.WHITE))
	logo.add_child(UITheme.title("WILD RUN", 88, UITheme.AMBER))
	col.add_child(logo)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	col.add_child(gap)
	var next := continue_level()
	var started: bool = not SaveManager.data.levels.is_empty()
	var entries := [
		["Continue" if started else "Play", func(): start_level(next)],
		["World Selection", func(): host.push(_levels_page())],
		["Character", func(): host.push(_character_page())],
		["Collection", func(): host.push(_collection_page())],
		["Settings", func(): host.push(UISettings.settings(host, toaster))],
		["Credits", func(): host.push(_credits_page())],
		["Exit", _ask_exit],
	]
	var buttons: Array = []
	for e in entries:
		var b := UITheme.button(e[0], e[1], Vector2(360, 50))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(b)
		buttons.append(b)
	page.fill(col)
	page.first_focus = buttons[0]
	page.ready.connect(func(): UITheme.chain(buttons))
	var hint := UITheme.label("Next: %s" % LevelManager.info(next).get("name", next), 24, UITheme.WHITE, true)
	hint.add_theme_color_override("font_outline_color", UITheme.NAVY)
	hint.add_theme_constant_override("outline_size", 8)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	page.body.add_child(hint)
	return page

# ----------------------------------------------------------------- levels ---

static func rewards_text(l: Dictionary) -> String:
	var parts: Array = ["Sun Tokens"]
	if l.get("relics", true):
		parts.append("3 Sunstone Relics")
	if l.has("grants"):
		parts.append(UITheme.ability_name(l.grants) + " ability")
	return ", ".join(parts)

static func _relic_row(found: int, size_px := 34.0) -> HBoxContainer:
	var h := UITheme.hbox(4)
	for i in 3:
		h.add_child(UIIcon.make("relic", size_px, i < found))
	return h

func _levels_page() -> UIPage:
	var page := UIPage.new(0.66)
	var root := UITheme.vbox(8)
	root.add_child(UITheme.title("World Selection", 36))
	var h := UITheme.hbox(24)
	var list := UITheme.vbox(6)
	var detail := UITheme.vbox(12)
	var buttons: Array = []
	var focus: Button = null
	var next := continue_level()
	var world := 0
	for l in LevelManager.LEVELS:
		if l.world != world:
			world = l.world
			var total := 0
			var count := 0
			for o in LevelManager.LEVELS:
				if o.world == world:
					total += int(LevelManager.record(o.id).get("best_percent", 0))
					count += 1
			list.add_child(UITheme.label("World %d: %s  (%d%%)" % [world, LevelManager.WORLD_NAMES[world], total / count], 26, UITheme.TEAL, true))
		var unlocked := LevelManager.is_unlocked(l.id)
		var rec := LevelManager.record(l.id)
		var b := UITheme.button("      " + l.name, Callable(), Vector2(560, 49))
		b.name = l.id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 26)
		var icon := UIIcon.make("check" if rec.get("completed", false) else ("token" if unlocked else "lock"), 32)
		icon.position = Vector2(12, 9)
		icon.size = Vector2(32, 32)
		b.add_child(icon)
		var state := UITheme.label("%d%%" % int(rec.get("best_percent", 0)) if unlocked else "Locked", 24, UITheme.WHITE, true)
		state.set_anchors_preset(Control.PRESET_FULL_RECT)
		state.offset_right = -16
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(state)
		b.focus_entered.connect(func():
			state.add_theme_color_override("font_color", UITheme.DARK_TEXT)
			_show_detail(detail, l))
		b.focus_exited.connect(func(): state.add_theme_color_override("font_color", UITheme.WHITE))
		b.pressed.connect(func():
			if LevelManager.is_unlocked(l.id):
				start_level(l.id)
			else:
				toaster.show_message("Locked: finish the level before it"))
		list.add_child(b)
		buttons.append(b)
		if l.id == next:
			focus = b
	var back_b := UITheme.button("Back", func(): host.pop(), Vector2(560, 46))
	list.add_child(back_b)
	buttons.append(back_b)
	h.add_child(list)
	var p := UITheme.panel(detail)
	p.custom_minimum_size = Vector2(500, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	root.add_child(h)
	page.fill(root)
	page.first_focus = focus if focus else buttons[0]
	page.ready.connect(func(): UITheme.chain(buttons))
	return page

func _show_detail(box: VBoxContainer, l: Dictionary) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var unlocked := LevelManager.is_unlocked(l.id)
	var rec := LevelManager.record(l.id)
	box.add_child(UITheme.label(l.name, 34, UITheme.AMBER, true))
	var status := "Completed" if rec.get("completed", false) else ("Ready to play" if unlocked else "Locked")
	box.add_child(UITheme.label(status, 26, UITheme.TEAL if unlocked else UITheme.CORAL, true))
	box.add_child(UITheme.label("Completion: %d%%" % int(rec.get("best_percent", 0))))
	box.add_child(UITheme.label("Best time: %s" % UITheme.format_time(rec.get("best_time", 0.0))))
	var t := UITheme.hbox(10)
	t.add_child(UIIcon.make("token", 32))
	var total := int(rec.get("tokens_total", 0))
	t.add_child(UITheme.label("Best tokens: %d%s" % [int(rec.get("best_tokens", 0)), " / %d" % total if total > 0 else ""]))
	box.add_child(t)
	if l.get("relics", true):
		var r := UITheme.hbox(10)
		var n: int = rec.get("relics", []).size()
		r.add_child(_relic_row(n))
		r.add_child(UITheme.label("Relics %d/3" % n))
		box.add_child(r)
	else:
		box.add_child(UITheme.label("Boss level: no relics"))
	var rew := UITheme.label("Rewards: " + rewards_text(l), 24, UITheme.MUTED)
	rew.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rew.custom_minimum_size.x = 450
	box.add_child(rew)
	if not unlocked:
		var need := UITheme.label("Finish the level before it to unlock.", 24, UITheme.CORAL)
		box.add_child(need)

# -------------------------------------------------------------- character ---

func _character_page() -> UIPage:
	var page := UIPage.new()
	page.set_meta("view", "character")
	var v := UITheme.vbox(7)
	v.add_child(UITheme.label("Tavi", 46, UITheme.AMBER, true))
	v.add_child(UITheme.label("Axolotl explorer", 26, UITheme.TEAL, true))
	var bio := UITheme.label("Curious, upbeat and never without goggles. Tavi is crossing the Lost Jungle and diving into the Crystal Caves to bring home the stolen Sunstones.", 24)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.custom_minimum_size.x = 560
	v.add_child(bio)
	v.add_child(UITheme.label("Abilities", 30, UITheme.AMBER, true))
	var double: bool = GameManager.has_ability("double_jump")
	var abilities := [
		["Run and jump", "Cross gaps and climb.", true],
		["Spin", "Hit enemies and break crates.", true],
		["Stomp", "Land on top of foes and crates.", true],
		["Head bump", "Break crates from below.", true],
		["Double Jump", "Jump again in mid-air." if double else "Defeat the Guardian to unlock.", double],
	]
	for a in abilities:
		var h := UITheme.hbox(10)
		h.add_child(UIIcon.make("check" if a[2] else "lock", 30))
		var n := UITheme.label(a[0], 24, UITheme.WHITE if a[2] else UITheme.MUTED, true)
		n.custom_minimum_size.x = 170
		h.add_child(n)
		h.add_child(UITheme.label(a[1], 24, UITheme.MUTED))
		v.add_child(h)
	var b := UITheme.button("Back", func(): host.pop(), Vector2(320, 52))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	var p := UITheme.panel(v)
	p.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	page.body.add_child(p)
	page.first_focus = b
	page.ready.connect(func(): UITheme.chain([b]))
	return page

# ------------------------------------------------------------- collection ---

func _collection_page() -> UIPage:
	var page := UIPage.new(0.66)
	var v := UITheme.vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := UITheme.title("Collection", 36)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(t)
	var h := UITheme.hbox(24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var list := UITheme.vbox(8)
	var relics := 0
	var relics_max := 0
	var done := 0
	var percent := 0
	var tokens := 0
	for l in LevelManager.LEVELS:
		var rec := LevelManager.record(l.id)
		percent += int(rec.get("best_percent", 0))
		tokens += int(rec.get("best_tokens", 0))
		if rec.get("completed", false):
			done += 1
		if not l.get("relics", true):
			continue
		var n: int = rec.get("relics", []).size()
		relics += n
		relics_max += 3
		var row := UITheme.hbox(14)
		var name_l := UITheme.label(l.name, 26, UITheme.WHITE, true)
		name_l.custom_minimum_size.x = 370
		row.add_child(name_l)
		row.add_child(_relic_row(n, 40))
		list.add_child(row)
	h.add_child(UITheme.panel(list))
	var side := UITheme.vbox(12)
	side.add_child(UITheme.label("Totals", 30, UITheme.AMBER, true))
	side.add_child(UITheme.label("Relics: %d / %d" % [relics, relics_max]))
	side.add_child(UITheme.label("Levels finished: %d / %d" % [done, LevelManager.LEVELS.size()]))
	side.add_child(UITheme.label("Game completion: %d%%" % (percent / LevelManager.LEVELS.size())))
	side.add_child(UITheme.label("Best tokens, all levels: %d" % tokens))
	side.add_child(UITheme.label("Rewards", 30, UITheme.AMBER, true))
	var double: bool = GameManager.has_ability("double_jump")
	var r := UITheme.hbox(10)
	r.add_child(UIIcon.make("check" if double else "lock", 34))
	r.add_child(UITheme.label("Double Jump: %s" % ("unlocked" if double else "locked")))
	side.add_child(r)
	if not double:
		side.add_child(UITheme.label("Defeat the Guardian.", 24, UITheme.MUTED))
	var sp := UITheme.panel(side)
	sp.custom_minimum_size.x = 430
	h.add_child(sp)
	v.add_child(h)
	var b := UITheme.button("Back", func(): host.pop(), Vector2(320, 52))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	page.fill(v)
	page.first_focus = b
	page.ready.connect(func(): UITheme.chain([b]))
	return page

# ---------------------------------------------------------------- credits ---

func _credits_page() -> UIPage:
	var page := UIPage.new(0.7)
	var v := UITheme.vbox(14)
	var lines := [
		["TVPLAY: Wild Run", 40, UITheme.AMBER],
		["An original 3D platformer by TVPLAY", 26, UITheme.WHITE],
		["Game design, code, characters and worlds: the TVPLAY studio,\nbuilt with AI agents", 24, UITheme.WHITE],
		["All 3D art is generated in code. All music and sound is synthesised.", 24, UITheme.MUTED],
		["Made with Godot Engine (MIT licence), godotengine.org/license", 24, UITheme.MUTED],
		["Thank you for playing!", 30, UITheme.TEAL],
	]
	for e in lines:
		var l := UITheme.label(e[0], e[1], e[2], e[1] > 25)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := UITheme.button("Back", func(): host.pop(), Vector2(320, 52))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	page.center(UITheme.panel(v))
	page.first_focus = b
	page.ready.connect(func(): UITheme.chain([b]))
	return page
