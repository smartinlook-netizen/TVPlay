class_name NepozvaniGame
extends Node3D
## Nepozvani: hidden-identity party game at a village wedding. Rules live in
## WeddingSim. Players use phones, because every player has secrets: which
## guest they are and what they have to do.

enum State { LOBBY, PLAY, REVEAL, SCORES }

const COLORS := [Color("ef476f"), Color("4d8dff"), Color("ffb01f"), Color("5cc46a")]
const NAMES := ["Červený", "Modrý", "Žltý", "Zelený"]
const WHOM := ["Červeného", "Modrého", "Žltého", "Zeleného"]
const MAX := 4
const BPM := 126.0
const DO := {WeddingSim.Act.EAT: "Jesť", WeddingSim.Act.DRINK: "Piť", WeddingSim.Act.CAKE: "Torta", WeddingSim.Act.GIFT: "Obálka",
	WeddingSim.Act.DANCE: "Tancuj", WeddingSim.Act.CLAP: "Tlieskaj"}
const INNOCENT := ["Strýko Jožo bol pozvaný!", "To bola krstná mama!", "Teta Marta je z rodiny!", "To bol nevestin dedko!", "To bol len sused Palo!", "To bola ženíchova teta!"]

var state := State.LOBBY
var players: Array = []                 # phone pads, in join order
var bot_count := 2
var sim: WeddingSim
var hall: WeddingHall
var views: Array[WeddingGuest] = []
var host: UIHost

var _people := 0                        # phones in the running match
var _cast: Array[WeddingGuest] = []     # couple, band, photographer
var _shadows: MultiMesh
var _bots_chosen := false
var _step_down := 0
var _down := {}                         # device or device+"x" -> was down
var _acc := 0.0
var _beat := 0.0
var _tempo := 1.0
var _timer := 0.0
var _sent := {}                         # pad -> last card
var _send_wait := 0.0
var _late: Array = []                   # [seconds, text] announcements on their way
var _tags := {}                         # guest -> [label, seconds]
var _hud: Control
var _lobby: Control
var _board: Control
var _chips: Array[Control] = []
var _clock: Label
var _big: Label
var _small: Label
var _news: Label
var _news_t := 0.0
var _flash: ColorRect

func _ready() -> void:
	get_tree().paused = false
	hall = WeddingHall.new()
	add_child(hall)
	_make_crowd()
	var layer := CanvasLayer.new()
	add_child(layer)
	_build_hud(layer)
	var menu := CanvasLayer.new()
	menu.layer = 5
	add_child(menu)
	host = UIHost.new()
	menu.add_child(host)
	host.root_back.connect(_resume)
	PhoneServer.start()
	PhoneServer.set_layout("", true)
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
			_open_pause()

func _make_crowd() -> void:
	for i in WeddingSim.GUESTS:
		var v := WeddingGuest.make(i % 12, i)
		add_child(v)
		views.append(v)
	for c in [["bride", 1, Vector3.ZERO, 0.0], ["groom", 0, Vector3.ZERO, 0.0], ["photo", 2, Vector3(5.6, 0, 5.4), PI + 0.75],
			["accordion", 0, Vector3(-2.3, 0.8, -5.7), 0.25], ["singer", 1, Vector3(0, 0.8, -5.75), 0.0], ["drummer", 2, Vector3(2.5, 0.8, -6.75), 0.0]]:
		var v := WeddingGuest.make(c[1], 1 + _cast.size(), c[0])
		v.position = c[2]
		v.rotation.y = c[3]
		add_child(v)
		_cast.append(v)
	MeshKit.set_light(hall.lights[0], hall.lights[1], hall.lights[2], hall.lights[3], (views + _cast).map(func(v: WeddingGuest) -> ShaderMaterial: return v.material))
	# Soft round shadows, all in one draw call.
	var k := MeshKit.new()
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.5, 0), Vector2(0, 0.001)]), Color.WHITE, 14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.16, 0.05, 0.05, 0.32)
	_shadows = MultiMesh.new()
	_shadows.transform_format = MultiMesh.TRANSFORM_3D
	_shadows.mesh = k.mesh()
	_shadows.mesh.surface_set_material(0, m)
	_shadows.instance_count = WeddingSim.GUESTS + 3
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _shadows
	mi.custom_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 1, 16))
	mi.visible = not SettingsManager.shadows_enabled()
	add_child(mi)

# ----------------------------------------------------------------- input ---

func _on_phones() -> void:
	var now := PhoneServer.pads()
	_sent.clear()
	if state != State.LOBBY:
		return                              # the seats of a running match stay
	if now.size() > players.size():
		AudioManager.play("extra_life")
	players = now.slice(0, MAX)
	if not _bots_chosen:
		bot_count = [2, 2, 1, 0, 0][players.size()]
	bot_count = clampi(bot_count, 1 if players.size() < 2 else 0, MAX - players.size())
	_refresh_lobby()

func _pressed(key: String, down: bool) -> bool:
	var hit: bool = down and not _down.get(key, true)
	_down[key] = down
	return hit

func _unhandled_input(e: InputEvent) -> void:
	if host.is_open() or e.is_echo():
		return
	if e.is_action_pressed("pause") or (state != State.PLAY and e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_open_pause()

## OK on the remote or the big button on any phone.
func _confirm() -> bool:
	var hit := false
	for d in ["keys"] + PhoneServer.pads():
		hit = _pressed(str(d), BuchtyGame.read_button(d) if d is String else Input.is_joy_button_pressed(d, JOY_BUTTON_A)) or hit
	return hit

func _drive() -> void:
	for i in _people:
		var p := sim.players[i]
		var d: int = players[i]
		if not d in PhoneServer.pads():
			p.move = Vector2.ZERO           # phone lost: the crowd takes the guest back
			p.use = false
			p.fresh = true
			continue
		p.move = BuchtyGame.read_move(d)
		p.use = Input.is_joy_button_pressed(d, JOY_BUTTON_A)
		if _pressed("%dx" % d, Input.is_joy_button_pressed(d, JOY_BUTTON_X)):
			p.slap = true

# ------------------------------------------------------------------ flow ---

func _new_sim(people: int, bots: int) -> void:
	sim = WeddingSim.new()
	sim.setup(people, bots, randi())
	_people = people
	_acc = 0.0
	_late.clear()
	for v in _tags:
		_tags[v][0].queue_free()
	_tags.clear()

func _to_lobby() -> void:
	state = State.LOBBY
	GameManager.running = false
	_down.clear()
	_new_sim(0, 0)
	sim.length = INF
	_board.visible = false
	_lobby.visible = true
	_say("", "")
	_news.text = ""
	_on_phones()
	_refresh_lobby()
	_refresh_chips()
	AudioManager.music("svadba")
	_set_tempo(1.0)

func _start_match() -> void:
	if players.is_empty():
		AudioManager.play("ui_back")
		_announce("Najprv pripoj mobil. Naskenuj kód.")
		return
	AudioManager.play("ui_select")
	state = State.PLAY
	GameManager.running = true
	_down.clear()
	_sent.clear()
	_lobby.visible = false
	_board.visible = false
	_new_sim(players.size(), bot_count)
	_set_tempo(1.0)
	_say("Kto si?", "Pozri na mobil. Pohni páčkou a sleduj, kto sa pohol.")
	_timer = 5.0
	_refresh_chips()

## Computer players only, for the performance test.
func demo() -> void:
	state = State.PLAY
	_lobby.visible = false
	_new_sim(0, 4)
	_refresh_chips()

func _finish() -> void:
	state = State.REVEAL
	GameManager.running = false
	_timer = 4.5
	_set_tempo(1.0)
	_say("Koniec svadby!", "Nepozvaní, ukážte sa!")
	AudioManager.play("level_complete")
	for p in sim.players:
		_tag(p.body, p.index, 99.0)
		sim._start(p.body, WeddingSim.Act.WOW)
	for p in sim.players:
		if p.index < _people:
			PhoneServer.buzz(players[p.index], 0.3)

func _process(dt: float) -> void:
	if host.is_open():
		return
	dt = minf(dt, 0.1)
	_beat += dt * BPM / 60.0 * _tempo
	_timer -= dt
	match state:
		State.LOBBY:
			_advance(dt)
			if _confirm():
				_start_match()
			else:
				_poll_bots()
		State.PLAY:
			_drive()
			_advance(dt)
			if _timer <= 0.0 and _timer > -1.0:
				_say("", "")
				_timer = -2.0
			if sim.over:
				_finish()
		State.REVEAL:
			for v in sim.players:
				v.body.act_t = fmod(v.body.act_t + dt, 1.2)
			if _timer <= 0.0:
				state = State.SCORES
				_down.clear()
				_say("", "")
				_show_board()
		State.SCORES:
			if _confirm():
				# Whoever joined during the match plays now.
				state = State.LOBBY
				_on_phones()
				_start_match()
	_draw_world(dt)
	_draw_hud(dt)
	_send_wait -= dt
	if _send_wait <= 0.0:
		_send_wait = 0.12
		_send_cards()

func _poll_bots() -> void:
	var v := BuchtyGame.read_move("keys").x
	for d in players:
		if v == 0.0:
			v = BuchtyGame.read_move(d).x
	var step := int(v > 0.6) - int(v < -0.6)
	if step != _step_down:
		_step_down = step
		if step != 0:
			_bots_chosen = true
			bot_count = clampi(bot_count + step, 1 if players.size() < 2 else 0, MAX - players.size())
			AudioManager.play("ui_move")
			_refresh_lobby()

func _advance(dt: float) -> void:
	_acc += dt
	while _acc >= WeddingSim.TICK:
		_acc -= WeddingSim.TICK
		sim.step()
	for e in sim.events:
		_show_event(e)
	sim.events.clear()
	for l in _late.duplicate():
		l[0] -= dt
		if l[0] <= 0.0:
			_late.erase(l)
			_announce(l[1])
			AudioManager.play("tnt_beep", 0.8)

func _set_tempo(t: float) -> void:
	_tempo = t
	AudioManager.music_speed(t)

func _show_event(e: Dictionary) -> void:
	match e.type:
		"act":
			if e.act == WeddingSim.Act.EAT or e.act == WeddingSim.Act.DRINK:
				hall.take(e.guest.pos.y, e.act == WeddingSim.Act.DRINK)
			elif e.act == WeddingSim.Act.SLAP:
				AudioManager.play("spin", 1.6, -8.0)
		"polka":
			_set_tempo(1.22)
			if state == State.PLAY:
				_say("POLKA!", "Všetci tancujú!", Color("ffe14d"))
				_timer = 2.2
			AudioManager.play("checkpoint")
		"photo":
			_set_tempo(0.0)
			if state == State.PLAY:
				_say("ÚSMEV!", "Nikto sa nehýbe!", Color("8fe3ff"))
				_timer = 2.2
			AudioManager.play("switch")
		"flash":
			AudioManager.play("camera")
			_flash.color.a = 0.85
		"calm":
			_set_tempo(1.0)
		"gift":
			if e.thief and state == State.PLAY:
				_late.append([1.1, "Niekto práve ukradol obálku!"])
		"task":
			AudioManager.play("token")
			_announce("%s splnil úlohu!" % NAMES[e.player.index], COLORS[e.player.index])
			_refresh_chips()
			if e.player.index < _people:
				PhoneServer.buzz(players[e.player.index], 0.08)
		"mask":
			if e.player.index < _people and sim.time > 1.0:
				PhoneServer.buzz(players[e.player.index], 0.25)
		"slap":
			_show_slap(e)

func _show_slap(e: Dictionary) -> void:
	var at := _at(e.target)
	AudioManager.play("slap")
	AudioManager.play("stomp", 0.8, -4.0)
	hall.shake(0.5)
	Fx.burst(self, at + Vector3(0, 1.6, 0), Color("ffe14d"), 14, 5.0, 0.2)
	_tag(e.guest, e.by.index, 2.4)
	_timer = 2.4
	if e.by.index < _people:
		PhoneServer.buzz(players[e.by.index], 0.15)
	if e.victim:
		_tag(e.target, e.victim.index, 2.4)
		_say("PLESK!", "%s odhalil %s     +3 / −1" % [NAMES[e.by.index], WHOM[e.victim.index]], COLORS[e.by.index].lightened(0.25))
		AudioManager.play("relic")
		if e.victim.index < _people:
			PhoneServer.buzz(players[e.victim.index], 0.6)
	else:
		_say("PLESK!", "%s     %s −1" % [INNOCENT.pick_random(), NAMES[e.by.index]])
		AudioManager.play("death")
	_refresh_chips()

# ---------------------------------------------------------------- phones ---

## What a phone shows: secret, so it is never drawn on the TV.
func card(i: int) -> Dictionary:
	var c := {"t": "party", "mask": "", "note": "", "tasks": [], "act": "", "slap": "", "can": false}
	if state == State.LOBBY:
		c.mask = "Si na svadbe"
		c.note = "Tu uvidíš, kým si a čo máš urobiť. Mobil neukazuj ostatným."
		c.act = "Začať"
	elif state == State.SCORES:
		c.mask = "Výsledky sú na televízore"
		c.act = "Odveta"
	elif i >= _people:
		c.mask = "Hrá sa"
		c.note = "Pridáš sa v ďalšom kole."
	elif state == State.REVEAL:
		c.mask = "Koniec svadby!"
	else:
		var p := sim.players[i]
		c.tasks = p.tasks.map(func(t: Array) -> Array: return [WeddingSim.TASKS[t[0]][0], "%d/%d" % [int(t[1]), WeddingSim.TASKS[t[0]][1]]])
		if p.swap > 0.0:
			c.mask = "Prezliekaš sa…"
			return c
		c.mask = WeddingGuest.describe(p.body.kind)
		c.note = "Pohni sa a nájdi sa na televízore" if p.fresh else ""
		c.act = DO[sim.offer(p.body)]
		c.slap = "Facka" if p.slap_wait <= 0.0 else "Facka %d s" % ceili(p.slap_wait)
		c.can = sim.can_slap(p)
	return c

func _send_cards() -> void:
	var pads := PhoneServer.pads()
	for pad in pads:
		var i := players.find(pad)
		var c := card(i if i >= 0 else MAX)
		if _sent.get(pad) != c:
			if not _sent.has(pad):
				PhoneServer.tell(pad, {"t": "you", "name": NAMES[i] if i >= 0 else "", "color": "#" + COLORS[maxi(i, 0)].darkened(0.12).to_html(false)})
			_sent[pad] = c
			PhoneServer.tell(pad, c)

# ----------------------------------------------------------------- pause ---

func _open_pause() -> void:
	if host.is_open():
		return
	var p := UIPage.new(0.6)
	var v := UITheme.vbox(16)
	v.add_child(UITheme.title("Nepozvaní", 48))
	var go := UITheme.button("Pokračovať", _resume)
	var list := [go]
	if state != State.LOBBY:
		list.append(UITheme.button("Hráči", func():
			_resume()
			_to_lobby()))
	list.append(UISettings.textures_button())
	list.append(UITheme.button("Späť do TVPlay", func(): GameManager.goto_dashboard()))
	for b in list:
		v.add_child(b)
	p.center(v)
	p.first_focus = go
	p.ready.connect(func(): UITheme.chain(list))
	GameManager.running = false
	host.push(p)

func _resume() -> void:
	_down.clear()
	host.clear()
	GameManager.running = state == State.PLAY

# ----------------------------------------------------------------- world ---

func _at(g: WeddingSim.Guest) -> Vector3:
	var p := g.old.lerp(g.pos, clampf(_acc / WeddingSim.TICK, 0.0, 1.0))
	return Vector3(p.x, 0, p.y)

func _draw_world(dt: float) -> void:
	var polka := sim.call == WeddingSim.Call.POLKA
	for i in views.size():
		var g := sim.guests[i]
		var v := views[i]
		v.position = _at(g)
		v.rotation.y = lerp_angle(v.rotation.y, g.yaw, 1.0 - exp(-14.0 * dt))
		v.speed = WeddingSim.SPEED if g.moving else 0.0
		v.act = g.act
		v.act_t = g.act_t
		v.beat = _beat
		v.polka = polka
		_shadows.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.1, 1, 0.95)), v.position + Vector3(0, 0.015, 0)))
	for v in _cast:
		v.beat = _beat
	# The couple waltzes round its own middle.
	var turn := sim.time * 0.9
	var mid := Vector3(sim.bride.x, 0, sim.bride.y)
	for i in 2:
		var off := Vector3(cos(turn + PI * i), 0, sin(turn + PI * i)) * 0.42
		_cast[i].position = mid + off
		_cast[i].rotation.y = atan2(-off.x, -off.z)
	for i in 3:
		_shadows.set_instance_transform(views.size() + i, Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.2)), _cast[i].position + Vector3(0, 0.015, 0)))

# ------------------------------------------------------------------- hud ---

func _text(t: String, font: String, size: int, color := Color.WHITE, outline := 0) -> Label:
	var l := Brand.label(t, font, size, color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color("2a1220"))
		l.add_theme_constant_override("outline_size", outline)
	return l

func _wide(l: Label, anchor: float, y: float) -> Label:
	l.anchor_right = 1.0
	l.anchor_top = anchor
	l.anchor_bottom = anchor
	l.offset_top = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(l)
	return l

func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _build_hud(layer: CanvasLayer) -> void:
	_hud = _full(Control.new())
	layer.add_child(_hud)
	_flash = _full(ColorRect.new()) as ColorRect
	_flash.color = Color(1, 1, 1, 0)
	_hud.add_child(_flash)
	for i in MAX:
		var chip := Panel.new()
		chip.add_theme_stylebox_override("panel", UITheme.box(COLORS[i].darkened(0.18), Color.TRANSPARENT, 0, 14, 0.0))
		chip.size = Vector2(196, 46)
		chip.position = Vector2(64, 36 + i * 54)
		var n := _text(NAMES[i], Brand.TEXT_BOLD, 24)
		n.position = Vector2(14, 6)
		chip.add_child(n)
		var s := _text("0", Brand.DISPLAY, 30)
		s.name = "Score"
		s.size = Vector2(60, 46)
		s.position = Vector2(124, 0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(s)
		_hud.add_child(chip)
		_chips.append(chip)
	_clock = _text("", Brand.DISPLAY, 46, Color.WHITE, 14)
	_clock.anchor_left = 0.95
	_clock.anchor_right = 0.95
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.offset_top = 30
	_hud.add_child(_clock)
	_news = _wide(_text("", Brand.TEXT_BOLD, 32, Color.WHITE, 12), 0.95, -48)
	_big = _wide(_text("", Brand.DISPLAY, 96, Color.WHITE, 24), 0.0, 30)
	_small = _wide(_text("", Brand.TEXT_BOLD, 32, Color.WHITE, 12), 0.0, 142)
	_lobby = _full(Control.new())
	_hud.add_child(_lobby)
	_board = _full(Control.new())
	_hud.add_child(_board)

func _say(big: String, small: String, c := Color.WHITE) -> void:
	_big.text = big
	_small.text = small
	_big.add_theme_font_size_override("font_size", 96 if big.length() < 9 else 60)
	_big.offset_top = 30 if big.length() < 9 else 58
	_big.add_theme_color_override("font_color", c)

func _announce(t: String, c := Color.WHITE) -> void:
	_news.text = t
	_news.add_theme_color_override("font_color", c.lightened(0.35))
	_news_t = 3.5

## Shows on the TV who a guest really is.
func _tag(g: WeddingSim.Guest, who: int, secs: float) -> void:
	if _tags.has(g):
		_tags[g][0].queue_free()
	var p := PanelContainer.new()
	var box := UITheme.box(COLORS[who].darkened(0.12), Color.WHITE, 3, 14, 0.0)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 2
	box.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", box)
	p.add_child(_text(NAMES[who], Brand.TEXT_BOLD, 26))
	_hud.add_child(p)
	_tags[g] = [p, secs]

func _refresh_chips() -> void:
	for i in MAX:
		_chips[i].visible = state != State.LOBBY and i < sim.players.size()
		if _chips[i].visible:
			(_chips[i].get_node("Score") as Label).text = str(sim.players[i].score)

func _draw_hud(dt: float) -> void:
	_flash.color.a = maxf(_flash.color.a - dt * 1.8, 0.0)
	_news_t -= dt
	if _news_t <= 0.0 and _news.text != "":
		_news.text = ""
	var t := ""
	if state == State.PLAY:
		var left := maxi(ceili(sim.length - sim.time), 0)
		t = "%d:%02d" % [left / 60, left % 60]
	if _clock.text != t:
		_clock.text = t
	for g in _tags.keys():
		var tag: Array = _tags[g]
		tag[1] -= dt
		if tag[1] <= 0.0 or state == State.SCORES:
			tag[0].queue_free()
			_tags.erase(g)
			continue
		tag[0].position = hall.camera.unproject_position(_at(g) + Vector3(0, 2.55, 0)) - tag[0].size / 2.0

func _refresh_lobby() -> void:
	for c in _lobby.get_children():
		c.queue_free()
	if state != State.LOBBY:
		return
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", UITheme.box(Color(0.16, 0.06, 0.11, 0.9), Color.TRANSPARENT, 0, 24, 0.0))
	back.set_anchors_preset(Control.PRESET_CENTER)
	back.offset_left = -560
	back.offset_right = 560
	back.offset_top = -300
	back.offset_bottom = 300
	_lobby.add_child(back)
	var title := _text("Nepozvaní", Brand.DISPLAY, 72, Color("ffe9c4"))
	title.position = Vector2(48, 28)
	back.add_child(title)
	var rows := UITheme.vbox(14)
	rows.position = Vector2(48, 136)
	back.add_child(rows)
	for t in ["Každý hrá za jedného svadobčana. Nikto iný nevie, za ktorého.",
			"V mobile máš tajné úlohy. Plň ich a správaj sa ako hosť.",
			"Keď niekoho spoznáš, podíď k nemu a daj mu facku: +3 body.",
			"Keď facneš pozvaného hosťa, bod stratíš."]:
		var l := _text(t, Brand.TEXT, 25)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 600
		rows.add_child(l)
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 10)
	who.position = Vector2(48, 442)
	back.add_child(who)
	for i in players.size() + bot_count:
		var chip := PanelContainer.new()
		var box := UITheme.box(COLORS[i].darkened(0.18), Color.TRANSPARENT, 0, 12, 0.0)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 4
		box.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", box)
		chip.add_child(_text(NAMES[i] if i < players.size() else "Počítač", Brand.TEXT_BOLD, 23))
		who.add_child(chip)
	var opt := _text("◀▶  Počítač: %d" % bot_count, Brand.TEXT_BOLD, 24, Color("e6c9d4"))
	opt.position = Vector2(48, 520)
	back.add_child(opt)
	var card := QrCard.make(330.0)
	card.position = Vector2(700, 40)
	back.add_child(card)
	var start := _text("OK: začať" if not players.is_empty() else "Naskenuj kód mobilom", Brand.DISPLAY, 34 if not players.is_empty() else 26, Color("ffe14d"))
	start.position = Vector2(700, 512)
	start.size = Vector2(380, 50)
	start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(start)

## A title for everybody, from what they did.
static func award(p: WeddingSim.Player) -> String:
	var s := p.stats
	if s.hits >= 2:
		return "Postrach svadby: odhalil %d-krát" % s.hits
	if s.wrong >= 2:
		return "Bitkár: %d-krát facol nevinného" % s.wrong
	if s.gift >= 2:
		return "Zlodej obálok: %d kusy" % s.gift
	if s.eat >= 5:
		return "Hladoš: zjedol %d rezňov" % s.eat
	if s.drink >= 5:
		return "Smädný: vypil %d pohárikov" % s.drink
	if s.caught >= 2:
		return "Známa tvár: %d-krát odhalený" % s.caught
	return "Splnil úlohy: %d" % s.done

func _show_board() -> void:
	for c in _board.get_children():
		c.queue_free()
	_refresh_chips()
	for c in _chips:
		c.visible = false
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", UITheme.box(Color(0.16, 0.06, 0.11, 0.92), Color.TRANSPARENT, 0, 24, 0.0))
	back.set_anchors_preset(Control.PRESET_CENTER)
	back.offset_left = -430
	back.offset_right = 430
	var order := sim.players.duplicate()
	var tall := 200 + order.size() * 82
	back.offset_top = -tall / 2.0
	back.offset_bottom = tall / 2.0
	_board.add_child(back)
	order.sort_custom(func(a: WeddingSim.Player, b: WeddingSim.Player) -> bool: return a.score > b.score)
	var draw: bool = order.size() > 1 and order[0].score == order[1].score
	var head := _text("Remíza!" if draw else "Vyhráva %s!" % NAMES[order[0].index], Brand.DISPLAY, 58, Color("ffe14d") if draw else COLORS[order[0].index].lightened(0.3))
	head.size = Vector2(860, 80)
	head.position.y = 22
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(head)
	for i in order.size():
		var p: WeddingSim.Player = order[i]
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", UITheme.box(COLORS[p.index].darkened(0.2), Color.TRANSPARENT, 0, 14, 0.0))
		row.position = Vector2(40, 122 + i * 82)
		row.size = Vector2(780, 72)
		back.add_child(row)
		var n := _text(NAMES[p.index] + (" (počítač)" if p.bot else ""), Brand.TEXT_BOLD, 27)
		n.position = Vector2(20, 3)
		row.add_child(n)
		var a := _text(award(p), Brand.TEXT, 21)
		a.position = Vector2(20, 37)
		row.add_child(a)
		var s := _text(str(p.score), Brand.DISPLAY, 42)
		s.size = Vector2(120, 72)
		s.position = Vector2(640, 0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(s)
	var foot := _text("OK: odveta     Menu: hráči", Brand.TEXT_BOLD, 25)
	foot.size = Vector2(860, 40)
	foot.position.y = tall - 58
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(foot)
	_board.visible = true
