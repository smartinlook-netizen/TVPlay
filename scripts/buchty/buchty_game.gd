class_name BuchtyGame
extends Node3D
## Buchty: lobby, rounds, score, input per device and all on-screen text.
## Devices: "keys" (TV remote / keyboard), "wasd" (second half of a PC
## keyboard), or a gamepad number.

enum State { LOBBY, COUNTDOWN, FIGHT, ROUND_END, MATCH_END }

const COLORS := [Color("ef476f"), Color("4d8dff"), Color("ffb01f"), Color("5cc46a")]
const NAMES := ["Malinová", "Čučoriedková", "Marhuľová", "Pistáciová"]
const WIN_SCORE := 3
const MAX := 4
const TICK := 1.0 / 60.0

var state := State.LOBBY
var players: Array = []            # devices of the people, in join order
var bot_count := 1
var team_mode := false             # people together against the computer
var sim: BuchtySim
var kitchen: Kitchen
var views: Array[BunView] = []
var score := {}                    # team -> rounds won
var round_no := 0
var host: UIHost

var _bots := {}                    # bun id -> BuchtyBot
var _down := {}                    # device -> button was down
var _swallow := {}                 # device -> ignore until released
var _dir_down := Vector2i.ZERO
var _guest: Variant = null        # joined without pressing anything yet
var _bots_chosen := false
var _timer := 0.0
var _acc := 0.0
var _slow := 0.0
var _hud: Control
var _cards: Array[Control] = []
var _big: Label
var _small: Label
var _lobby: Control
var _pops: Array[Label] = []
var _pop_next := 0

func _ready() -> void:
	get_tree().paused = false
	kitchen = Kitchen.new()
	add_child(kitchen)
	var layer := CanvasLayer.new()
	add_child(layer)
	_build_hud(layer)
	var menu := CanvasLayer.new()
	menu.layer = 5
	add_child(menu)
	host = UIHost.new()
	menu.add_child(host)
	host.root_back.connect(_resume)
	# Whoever opened the game from the dashboard is already in.
	_guest = "keys" if InputManager.using_remote() else InputManager.last_joy
	_join(_guest)
	PhoneServer.start()
	PhoneServer.set_layout("BUCHNI!")
	PhoneServer.changed.connect(_on_phones)
	_to_lobby()

func _exit_tree() -> void:
	GameManager.running = false
	PhoneServer.set_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and host:
		if host.is_open():
			host.back("system")
		else:
			_open_pause("system")

# ----------------------------------------------------------------- input ---

func _devices() -> Array:
	var d: Array = ["keys", "wasd"]
	d.append_array(InputManager.pads())
	return d

func _missing(d: Variant) -> bool:
	return d is int and not d in InputManager.pads()

## A phone that connects in the lobby plays at once.
func _on_phones() -> void:
	if state != State.LOBBY:
		return
	var before := players.duplicate()
	players = players.filter(func(d: Variant) -> bool: return not PhoneServer.is_phone(d) or not _missing(d))
	for d in PhoneServer.pads():
		if d in players:
			continue
		if players.size() == 1 and players[0] is String and is_same(players[0], _guest):
			# The remote only opened the game; the phone takes its place.
			players.clear()
			_guest = null
		_join(d)
		if players.size() > 1 and not _bots_chosen and not team_mode:
			bot_count = 0
	if players.is_empty():
		_join("keys")
	if players != before:
		bot_count = clampi(bot_count, 0 if players.size() > 1 else 1, MAX - players.size())
		AudioManager.play("extra_life")
	_new_round(true)
	_refresh_lobby()

func _tell_phones() -> void:
	for i in players.size():
		if PhoneServer.is_phone(players[i]):
			PhoneServer.tell(players[i], {"t": "you", "name": NAMES[i], "color": "#" + COLORS[i].darkened(0.12).to_html(false)})

static func read_button(d: Variant) -> bool:
	if d is String:
		if d == "keys":
			return Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE)
		return Input.is_key_pressed(KEY_F)
	return Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.is_joy_button_pressed(d, JOY_BUTTON_X) or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)

static func read_move(d: Variant) -> Vector2:
	if d is String:
		var k: Array = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] if d == "keys" else [KEY_A, KEY_D, KEY_W, KEY_S]
		return Vector2(int(Input.is_key_pressed(k[1])) - int(Input.is_key_pressed(k[0])), int(Input.is_key_pressed(k[3])) - int(Input.is_key_pressed(k[2])))
	var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if v.length() < 0.25:
		v = Vector2.ZERO
	v.x += int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT))
	v.y += int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP))
	return v.limit_length(1.0)

func _unhandled_input(e: InputEvent) -> void:
	if host.is_open() or e.is_echo():
		return
	# B is next to A and gets hit by accident, so in a fight only START or Back pauses.
	if e.is_action_pressed("pause") or (state == State.LOBBY and e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_open_pause("event")

func _join(d: Variant) -> bool:
	if d in players or players.size() >= MAX:
		return false
	players.append(d)
	_swallow[d] = true
	bot_count = clampi(bot_count, 0 if players.size() > 1 else 1, MAX - players.size())
	if team_mode and bot_count == 0:
		team_mode = false
	return true

func _device_name(d: Variant) -> String:
	if d is String:
		return "Ovládač TV" if d == "keys" else "Klávesy WASD + F"
	return "Mobil" if PhoneServer.is_phone(d) else "Gamepad %d" % (int(d) + 1)

# ------------------------------------------------------------------ flow ---

func _to_lobby() -> void:
	state = State.LOBBY
	GameManager.running = false
	score.clear()
	round_no = 0
	_new_round(true)
	_lobby.visible = true
	_big.text = ""
	_small.text = ""
	_on_phones()
	AudioManager.music("menu")

func _teams() -> Array:
	var t := []
	for i in players.size():
		t.append(0 if team_mode else i)
	for i in bot_count:
		t.append(1 if team_mode else players.size() + i)
	return t

func _new_round(preview := false) -> void:
	for v in views:
		v.queue_free()
	views.clear()
	_bots.clear()
	sim = BuchtySim.new()
	sim.setup(_teams(), randi())
	if preview:
		sim.pin_wait = 1e9
	for b in sim.buns:
		var v := BunView.make(b, COLORS[b.id])
		add_child(v)
		views.append(v)
		if b.id >= players.size():
			_bots[b.id] = BuchtyBot.new(randi(), 0.5)
	kitchen.show_pin(sim)

func _start_match() -> void:
	score.clear()
	round_no = 0
	_lobby.visible = false
	GameManager.running = true
	AudioManager.music("boss")
	_next_round()

func _next_round() -> void:
	round_no += 1
	_new_round()
	state = State.COUNTDOWN
	_timer = 2.4
	_refresh_cards()

func _end_round() -> void:
	state = State.ROUND_END
	_timer = 2.6
	if sim.winner < 0:
		_say("Remíza!", "Nikto neboduje", Color.WHITE)
		return
	score[sim.winner] = score.get(sim.winner, 0) + 1
	_refresh_cards()
	var c: Color = COLORS[_team_color(sim.winner)]
	if score[sim.winner] >= WIN_SCORE:
		state = State.MATCH_END
		_timer = 1.5
		_say(_team_name(sim.winner) + (" vyhrali!" if team_mode and sim.winner == 0 and players.size() > 1 else " vyhráva!"), "OK / A: odveta     Späť: menu", c)
		AudioManager.play("level_complete")
	else:
		_say("Bod: " + _team_name(sim.winner), "Hrá sa do %d" % WIN_SCORE, c)
		AudioManager.play("relic")

func _team_color(t: int) -> int:
	return (0 if t == 0 else players.size()) if team_mode else t

func _team_name(t: int) -> String:
	if team_mode:
		return ("Ľudia" if players.size() > 1 else NAMES[0]) if t == 0 else "Počítač"
	return NAMES[t]

func _process(dt: float) -> void:
	if host.is_open():
		return
	_poll_menu(dt)
	_timer -= dt
	match state:
		State.LOBBY:
			_run_sim(dt, false)
		State.COUNTDOWN:
			var n := int(ceil(_timer / 0.7))
			var was := _big.text
			_say(str(n) if n > 0 and n < 4 else "", "", Color.WHITE)
			if _big.text != was and _big.text != "":
				AudioManager.play("tnt_beep", 0.9)
			if _timer <= 0.0:
				state = State.FIGHT
				_timer = 0.0
				_say("BUCHNI!", "", Color("ffe14d"))
				AudioManager.play("checkpoint")
			_run_sim(dt, false)
		State.FIGHT:
			if _timer < -0.7 and _big.text != "":
				_say("", "", Color.WHITE)
			_run_sim(dt, true)
			if sim.over:
				_end_round()
		State.ROUND_END:
			_run_sim(dt, false)
			if _timer <= 0.0:
				_next_round()
		State.MATCH_END:
			_run_sim(dt, false)
	kitchen.show_pin(sim)
	_draw_cards()

## Join, start, rematch and lobby options.
func _poll_menu(_dt: float) -> void:
	for d in _devices():
		var down := read_button(d)
		if not down:
			_swallow.erase(d)
		var hit: bool = down and not _down.get(d, false) and not _swallow.has(d)
		_down[d] = down
		if not hit:
			continue
		_guest = null
		if state == State.LOBBY:
			if _join(d):
				if players.size() == 2 and not _bots_chosen and not team_mode:
					bot_count = 0
				AudioManager.play("extra_life")
				_new_round(true)
				_refresh_lobby()
			elif d in players:
				AudioManager.play("ui_select")
				_swallow[d] = true
				_start_match()
				return
		elif state == State.MATCH_END and _timer <= 0.0:
			_swallow[d] = true
			_start_match()
			return
	if state != State.LOBBY:
		return
	var v := read_move("keys")
	for d in players:
		if v == Vector2.ZERO:
			v = read_move(d)
	var step := Vector2i(int(v.x > 0.5) - int(v.x < -0.5), int(v.y > 0.5) - int(v.y < -0.5))
	if step != _dir_down:
		_dir_down = step
		if step.x != 0:
			var lo := 1 if players.size() == 1 or team_mode else 0
			bot_count = clampi(bot_count + step.x, lo, MAX - players.size())
		elif step.y != 0:
			team_mode = not team_mode
			if team_mode and bot_count == 0:
				if players.size() == MAX:
					team_mode = false
				else:
					bot_count = 1
		if step != Vector2i.ZERO:
			_bots_chosen = true
			AudioManager.play("ui_move")
			_new_round(true)
			_refresh_lobby()

func _run_sim(dt: float, control: bool) -> void:
	# Short slow motion when somebody is knocked out.
	_slow = maxf(_slow - dt, 0.0)
	_acc = minf(_acc + dt * (0.35 if _slow > 0.0 else 1.0), 0.1)
	while _acc >= TICK:
		_acc -= TICK
		for b in sim.buns:
			b.move = Vector2.ZERO
			b.button = false
			if not control:
				continue
			if b.id < players.size():
				var d: Variant = players[b.id]
				if _missing(d):
					# Lost controller: the computer takes over for now.
					if not _bots.has(b.id):
						_bots[b.id] = BuchtyBot.new(b.id, 0.4)
					_bots[b.id].drive(sim, b, TICK)
				else:
					b.move = read_move(d)
					b.button = read_button(d) and not _swallow.has(d)
			else:
				_bots[b.id].drive(sim, b, TICK)
		sim.step(TICK)
	for e in sim.events:
		_show_event(e)
	sim.events.clear()

func _show_event(e: Dictionary) -> void:
	match e.type:
		"swing":
			AudioManager.play("spin", randf_range(1.5, 1.8), -12.0)
		"hit":
			AudioManager.play("stomp", randf_range(0.9, 1.2))
			_pop(["BUCH!", "PLESK!", "BÁC!", "DUC!"].pick_random(), e.pos, Color.WHITE)
			kitchen.shake(0.12)
			Fx.burst(self, e.pos, Color("fff3d0"), 8, 4.0, 0.16)
			_rumble(e.bun, 0.3, 0.12)
		"ko":
			AudioManager.play("boss_hit")
			_pop("K.O.!", e.pos, Color("ffe14d"), 1.5)
			kitchen.shake(0.4)
			_slow = 0.35
			Fx.burst(self, e.pos, COLORS[e.bun.id], 16, 6.0, 0.22)
			_rumble(e.bun, 0.9, 0.35)
		"grab":
			AudioManager.play("switch")
		"throw":
			AudioManager.play("jump", 0.8)
		"struggle":
			AudioManager.play("land", 1.5, -6.0)
		"warn":
			AudioManager.play("boar_charge")
			_pop("POZOR, VALČEK!", Vector3(0, 0.5, 0), Color("ff6b5a"), 1.4)
		"pin":
			AudioManager.play("boss_roar", 1.3, -6.0)
			kitchen.shake(0.25)
		"out":
			AudioManager.play("death" if e.bun.id < players.size() else "enemy_pop")
			_pop("Dole!", Vector3(clampf(e.pos.x, -7, 7), 0, clampf(e.pos.z, -4, 4)), COLORS[e.bun.id], 1.2)

func _rumble(b: BuchtySim.Bun, power: float, secs: float) -> void:
	if b.id < players.size() and players[b.id] is int and SettingsManager.get_value("vibration"):
		InputManager.vibrate(players[b.id], power * 0.6, power, secs)

# ----------------------------------------------------------------- pause ---

func _open_pause(_source: String) -> void:
	if host.is_open():
		return
	var p := UIPage.new(0.6)
	var v := UITheme.vbox(16)
	v.add_child(UITheme.title("Buchty", 48))
	var go := UITheme.button("Pokračovať", _resume)
	var lobby := UITheme.button("Hráči a režim", func():
		_resume()
		_to_lobby())
	var quit := UITheme.button("Späť do TVPlay", func(): GameManager.goto_dashboard())
	var tex := UISettings.textures_button()
	var list := [go, lobby, tex, quit] if state != State.LOBBY else [go, tex, quit]
	for b in list:
		v.add_child(b)
	if state == State.LOBBY:
		lobby.free()
	p.center(v)
	p.first_focus = go
	p.ready.connect(func(): UITheme.chain(list))
	GameManager.running = false
	host.push(p)

func _resume() -> void:
	for d in _devices():
		_swallow[d] = true
	host.clear()
	GameManager.running = state != State.LOBBY

# ------------------------------------------------------------------- hud ---

func _text(t: String, font: String, size: int, color := Color.WHITE, outline := 0) -> Label:
	var l := Brand.label(t, font, size, color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color("2a1a22"))
		l.add_theme_constant_override("outline_size", outline)
	return l

func _build_hud(layer: CanvasLayer) -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_hud)
	for i in 8:
		var l := _text("", Brand.DISPLAY, 34, Color.WHITE, 12)
		l.visible = false
		_hud.add_child(l)
		_pops.append(l)
	for i in MAX:
		var c := _make_card(i)
		_hud.add_child(c)
		_cards.append(c)
	_big = _text("", Brand.DISPLAY, 84, Color.WHITE, 22)
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.offset_bottom = -90
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud.add_child(_big)
	_small = _text("", Brand.TEXT_BOLD, 30, Color.WHITE, 12)
	_small.set_anchors_preset(Control.PRESET_FULL_RECT)
	_small.offset_top = 90
	_small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud.add_child(_small)
	_lobby = Control.new()
	_lobby.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_lobby)

## Player card in a screen corner: name, round wins, how dizzy it is.
func _make_card(i: int) -> Control:
	var c := Control.new()
	c.size = Vector2(250, 62)
	c.anchor_left = 0.05 if i % 2 == 0 else 0.95
	c.anchor_right = c.anchor_left
	c.anchor_top = 0.05 if i < 2 else 0.95
	c.anchor_bottom = c.anchor_top
	c.offset_left = 0 if i % 2 == 0 else -250
	c.offset_right = c.offset_left + 250
	c.offset_top = 0 if i < 2 else -62
	c.offset_bottom = c.offset_top + 62
	var n := _text("", Brand.TEXT_BOLD, 24, Color.WHITE, 8)
	n.name = "Name"
	n.size = Vector2(250, 32)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i % 2 == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	c.add_child(n)
	var back := Panel.new()
	back.name = "Back"
	back.add_theme_stylebox_override("panel", UITheme.box(Color(0.1, 0.05, 0.08, 0.6), Color.TRANSPARENT, 0, 8, 0.0))
	back.position = Vector2(0, 38)
	back.size = Vector2(250, 16)
	c.add_child(back)
	var bar := Panel.new()
	bar.name = "Bar"
	bar.add_theme_stylebox_override("panel", UITheme.box(COLORS[i], Color.TRANSPARENT, 0, 8, 0.0))
	bar.position = back.position
	bar.size = Vector2(0, 16)
	c.add_child(bar)
	return c

func _refresh_cards() -> void:
	for i in MAX:
		_cards[i].visible = i < sim.buns.size() and state != State.LOBBY
		if not _cards[i].visible:
			continue
		var b := sim.buns[i]
		var won: int = score.get(b.team, 0)
		(_cards[i].get_node("Name") as Label).text = "%s  %s" % [NAMES[i], "●".repeat(won) + "○".repeat(WIN_SCORE - won)]

func _draw_cards() -> void:
	for i in sim.buns.size():
		if _cards[i].visible:
			var b := sim.buns[i]
			_cards[i].modulate.a = 1.0 if b.alive else 0.4
			var w := 250.0 * (1.0 if b.ko > 0.0 else b.wobble / 100.0)
			var bar := _cards[i].get_node("Bar") as Panel
			bar.size.x = w
			bar.visible = w > 8.0
			bar.position.x = 0.0 if i % 2 == 0 else 250.0 - w

func _say(big: String, small: String, c: Color) -> void:
	_big.text = big
	_small.text = small
	_big.add_theme_color_override("font_color", c)
	_big.add_theme_font_size_override("font_size", 84 if big.length() < 12 else 58)

func _pop(text: String, at: Vector3, c: Color, big := 1.0) -> void:
	var l := _pops[_pop_next]
	_pop_next = (_pop_next + 1) % _pops.size()
	l.text = text
	l.add_theme_color_override("font_color", c)
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	var p := kitchen.camera.unproject_position(at + Vector3.UP * 0.6) - l.size / 2.0
	var view := get_viewport().get_visible_rect().size
	l.position = Vector2(clampf(p.x, 20, view.x - l.size.x - 20), clampf(p.y, 20, view.y - l.size.y - 20))
	l.rotation = randf_range(-0.16, 0.16)
	l.scale = Vector2.ONE * 0.4
	l.modulate.a = 1.0
	l.visible = true
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE * big, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.tween_property(l, "modulate:a", 0.0, 0.2)
	t.tween_callback(l.hide)

func _refresh_lobby() -> void:
	for c in _lobby.get_children():
		c.queue_free()
	_refresh_cards()
	var title := _text("Buchty", Brand.DISPLAY, 76, Color("ffe9c4"), 20)
	title.position = Vector2(64, 26)
	_lobby.add_child(title)
	_corner("OK / A: buchni     Podrž: chyť, pusti: hoď", 23, Color.WHITE, 0, -30)
	if players.size() < MAX:
		_corner("Ďalší hráč: naskenuj QR alebo stlač A na gamepade", 23, Color("ffe14d"), 0, -62)
	_corner("OK / A: začať", 34, Color("ffe14d"), 1, -44)
	var col := VBoxContainer.new()
	col.anchor_left = 0.95
	col.anchor_right = 0.95
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_top = 40
	col.add_theme_constant_override("separation", 2)
	_lobby.add_child(col)
	for row in ["▲▼  " + ("Spolu proti počítaču" if team_mode else "Každý za seba"), "◀▶  Počítač: %d" % bot_count]:
		var l := _text(row, Brand.TEXT_BOLD, 25, Color.WHITE, 9)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(l)
	_tell_phones()
	if players.size() < MAX:
		var card := QrCard.make(330.0)
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BOTH
		_lobby.add_child(card)
	# Name tags float over the buns.
	for b in sim.buns:
		var tag := _text(NAMES[b.id] + "\n" + (_device_name(players[b.id]) if b.id < players.size() else "Počítač"), Brand.TEXT_BOLD, 21, COLORS[b.id].lightened(0.45), 9)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_constant_override("line_spacing", -4)
		_lobby.add_child(tag)
		tag.reset_size()
		tag.position = kitchen.camera.unproject_position(b.pos[0] * Vector3(1, 0, 1) + Vector3(0, 0, 0.45)) - Vector2(tag.size.x / 2.0, 0)

func _corner(t: String, size: int, c: Color, right: int, y: float) -> void:
	var l := _text(t, Brand.DISPLAY if right else Brand.TEXT_BOLD, size, c, 14 if right else 9)
	l.anchor_left = 0.95 if right else 0.05
	l.anchor_right = l.anchor_left
	l.anchor_top = 0.95
	l.anchor_bottom = 0.95
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	l.offset_top = y
	_lobby.add_child(l)
