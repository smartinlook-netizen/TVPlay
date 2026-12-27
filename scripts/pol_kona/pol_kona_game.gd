class_name PolKonaGame
extends Node3D
## Pol kona: two people in one horse costume rob a village. Rules live in
## HorseSim. The front phone knows what to steal, the rear one who is watching.

enum State { LOBBY, PLAY, RESULT }

const COLORS := [Color("e8432f"), Color("37a86b")]
const NAMES := ["Predok", "Zadok"]
const SIGHT_RANGE := 15.0

var state := State.LOBBY
var players: Array = []                 # phone pads; first = front half
var day := 1
var sim: HorseSim
var village: Village
var horse: HorseView
var host: UIHost

var _solo := false
var _guards: Array[WeddingGuest] = []
var _loot := {}                         # Loot -> node
var _loot_mesh := {}                    # kind -> mesh
var _shadows: MultiMesh
var _down := {}
var _acc := 0.0
var _timer := 0.0
var _sent := {}
var _send_wait := 0.0
var _won := false
var _place := ""
var _place_t := 0.0
var _hud: Control
var _lobby: Control
var _big: Label
var _small: Label
var _news: Label
var _news_t := 0.0
var _where: Label
var _bars: Control
var _money: Label
var _clock: Label
var _sus: Panel
var _eyes: Array[Label] = []
var _pops: Array[Label] = []
var _pop_next := 0

func _ready() -> void:
	get_tree().paused = false
	village = Village.new()
	add_child(village)
	horse = HorseView.new()
	add_child(horse)
	for g in VillageMap.GUARDS:
		var v := WeddingGuest.make(g[1], _guards.size() + 3)
		if _guards.is_empty():
			v.add_child(_hat())
		add_child(v)
		_guards.append(v)
	MeshKit.set_light(village.lights[0], village.lights[1], village.lights[2], village.lights[3],
		_guards.map(func(v: WeddingGuest) -> ShaderMaterial: return v.material) + [horse.material, village.floor_material])
	_make_shadows()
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

static func _hat() -> MeshInstance3D:
	var k := MeshKit.new().skin(MeshKit.Tex.STRAW)
	var xf := Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0.06)), Vector3(0, 1.98, -0.02))
	k.lathe(xf, PackedVector2Array([Vector2(0, 0), Vector2(0.62, -0.05), Vector2(0.64, -0.01), Vector2(0.38, 0.06), Vector2(0.32, 0.3), Vector2(0, 0.36)]), Color("e8bd5a"), 16)
	k.lathe(xf, PackedVector2Array([Vector2(0.39, 0.05), Vector2(0.37, 0.14), Vector2(0.32, 0.14)]), Color("b5342c"), 16)
	return k.instance()

func _make_shadows() -> void:
	var k := MeshKit.new()
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.5, 0), Vector2(0, 0.001)]), Color.WHITE, 14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.2, 0.1, 0.05, 0.32)
	_shadows = MultiMesh.new()
	_shadows.transform_format = MultiMesh.TRANSFORM_3D
	_shadows.mesh = k.mesh()
	_shadows.mesh.surface_set_material(0, m)
	_shadows.instance_count = 3 + _guards.size() + VillageMap.HORSES.size() + VillageMap.TREES.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _shadows
	mi.custom_aabb = AABB(Vector3(-40, 0, -10), Vector3(80, 1, 30))
	mi.visible = not SettingsManager.shadows_enabled()
	add_child(mi)
	var n := 3 + _guards.size()
	for h in VillageMap.HORSES:
		_blob(n, Vector2(h.x, h.y), Vector2(3.6, 1.6), -deg_to_rad(h.z))
		n += 1
	for t in VillageMap.TREES:
		_blob(n, t, Vector2(3.6, 3.0), 0.0)
		n += 1

func _blob(i: int, at: Vector2, size: Vector2, yaw := 0.0) -> void:
	_shadows.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, -yaw, 0)) * Basis.from_scale(Vector3(size.x, 1, size.y)), Vector3(at.x, 0.03 + i * 0.0004, at.y)))

# ----------------------------------------------------------------- input ---

func _on_phones() -> void:
	var now := PhoneServer.pads()
	_sent.clear()
	if state == State.PLAY:
		return
	var before := players.size()
	# Whoever is already in keeps the half.
	players = players.filter(func(d: int) -> bool: return d in now)
	for d in now:
		if not d in players and players.size() < 2:
			players.append(d)
	if players.size() > before:
		AudioManager.play("extra_life")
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

func _confirm() -> bool:
	var hit := false
	for d in ["keys"] + PhoneServer.pads():
		hit = _pressed(str(d), BuchtyGame.read_button(d) if d is String else Input.is_joy_button_pressed(d, JOY_BUTTON_A)) or hit
	return hit

## X on a phone or left / right on the remote.
func _swap_wanted() -> bool:
	var hit := _pressed("side", absf(BuchtyGame.read_move("keys").x) > 0.5)
	for d in players:
		hit = _pressed("%dx" % d, Input.is_joy_button_pressed(d, JOY_BUTTON_X)) or hit
	return hit

func _swap() -> void:
	if players.size() == 2:
		players.reverse()
		_sent.clear()
		AudioManager.play("ui_move")
		_refresh_lobby()

func _drive() -> void:
	for i in 2:
		var h := sim.half[i]
		var there: bool = i < players.size() and players[i] in PhoneServer.pads()
		sim.bot[i] = (i == HorseSim.REAR and _solo) or (sim.bot[i] and players.is_empty())
		if sim.bot[i]:
			continue
		if not there:
			h.move = Vector2.ZERO
			h.act = false
			if i == HorseSim.REAR:
				sim.bot[i] = true             # phone lost: the computer walks along
			continue
		var d: int = players[i]
		h.move = BuchtyGame.read_move(d)
		h.act = Input.is_joy_button_pressed(d, JOY_BUTTON_X)
		if _pressed(str(d), Input.is_joy_button_pressed(d, JOY_BUTTON_A)):
			h.use = true

# ------------------------------------------------------------------ flow ---

func _new_sim() -> void:
	sim = HorseSim.new()
	sim.setup(day, randi())
	_acc = 0.0
	for l in _loot:
		_loot[l].queue_free()
	_loot.clear()
	for l in sim.loot:
		_show_loot(l)
	village.reset(sim)

func _to_lobby() -> void:
	state = State.LOBBY
	GameManager.running = false
	_down.clear()
	day = 1
	_new_sim()
	_say("", "")
	_news.text = ""
	_where.text = ""
	_bars.visible = false
	_on_phones()
	_refresh_lobby()
	AudioManager.music("dedina")

func _start() -> void:
	if players.is_empty():
		AudioManager.play("ui_back")
		_announce("Najprv pripoj mobil. Naskenuj kód.")
		return
	AudioManager.play("neigh")
	state = State.PLAY
	GameManager.running = true
	_solo = players.size() == 1
	_down.clear()
	_sent.clear()
	_place = ""
	_new_sim()
	_refresh_lobby()
	_bars.visible = true
	_say("%d. deň" % day, "Nakradnite aspoň za %d a doneste to na voz." % sim.goal)
	_timer = 4.0

## Computer plays both halves, for the performance test.
func demo() -> void:
	state = State.PLAY
	players = []
	_new_sim()
	sim.bot = [true, true]
	_refresh_lobby()
	_bars.visible = true
	_say("", "")

func _finish() -> void:
	state = State.RESULT
	GameManager.running = false
	_down.clear()
	_sent.clear()
	_won = sim.money >= sim.goal
	_say("", "")
	_news.text = ""
	_where.text = ""
	AudioManager.play("level_complete" if _won else "death")
	_refresh_lobby()

func _process(dt: float) -> void:
	if host.is_open():
		return
	dt = minf(dt, 0.1)
	_timer -= dt
	match state:
		State.LOBBY:
			if _swap_wanted():
				_swap()
			elif _confirm():
				_start()
		State.PLAY:
			_drive()
			_advance(dt)
			if _timer <= 0.0 and _timer > -1.0:
				_say("", "")
				_timer = -2.0
			if sim.over:
				_finish()
		State.RESULT:
			if _swap_wanted():
				_swap()
			elif _confirm():
				if _won:
					day = day % 5 + 1
				state = State.LOBBY
				_on_phones()
				_start()
	_draw_world(dt)
	_draw_hud(dt)
	_send_wait -= dt
	if _send_wait <= 0.0:
		_send_wait = 0.12
		_send_cards()

func _advance(dt: float) -> void:
	_acc += dt
	while _acc >= HorseSim.TICK:
		_acc -= HorseSim.TICK
		sim.step()
	for e in sim.events:
		_show_event(e)
	sim.events.clear()

func _buzz(i: int, secs: float) -> void:
	if i < players.size():
		PhoneServer.buzz(players[i], secs)

func _show_event(e: Dictionary) -> void:
	match e.type:
		"bite":
			AudioManager.play("switch")
			_pop("%s!" % HorseSim.KINDS[e.loot.kind][0], _mid(), Color("ffe14d") if e.loot in sim.wanted else Color.WHITE)
			_buzz(0, 0.05)
		"sold":
			AudioManager.play("relic" if e.good else "token")
			_pop("+%d" % e.pay, _mid(), Color("ffe14d"), 1.5)
			_announce("%s zo zoznamu: +%d!" % [HorseSim.KINDS[e.loot.kind][0], e.pay] if e.good else "%s: +%d" % [HorseSim.KINDS[e.loot.kind][0], e.pay], Color("ffe14d"))
			Fx.burst(self, Vector3(VillageMap.CART.x, 1.4, 13.4), Color("ffd34d"), 16, 6.0, 0.2)
			for i in 2:
				_buzz(i, 0.1)
		"kick":
			AudioManager.play("spin", 1.3, -8.0)
		"crate":
			AudioManager.play("stomp")
			village.break_crate(e.pos)
			village.shake(0.3)
			_pop("BUCH!", Vector3(e.pos.x, 1, e.pos.y), Color.WHITE)
			Fx.burst(self, Vector3(e.pos.x, 0.6, e.pos.y), Color("b5793f"), 16, 6.0, 0.28)
		"tree":
			AudioManager.play("stomp", 0.8)
			village.shake_tree(e.index)
			Fx.burst(self, Vector3(e.pos.x, 2.2, e.pos.y), Color("86bd52"), 10, 3.0, 0.2)
		"ouch":
			AudioManager.play("slap")
			village.shake(0.4)
			_pop("KOPANEC!", Vector3(e.guard.pos.x, 1.5, e.guard.pos.y), Color("ffe14d"), 1.3)
		"snap":
			AudioManager.play("slap", 0.7)
			AudioManager.play("neigh", 1.2)
			village.shake(0.5)
			_pop("ŤAP!", _mid(), Color("ff9a8a"), 1.6)
			_announce("Ťahali ste každý inam!")
			for i in 2:
				_buzz(i, 0.4)
		"alarm":
			AudioManager.play("boar_charge")
			_say("ODHALENÍ!", "%s vás naháňa. Utekajte!" % e.guard.name, Color("ff8a7a"))
			_timer = 2.5
			for i in 2:
				_buzz(i, 0.5)
		"escaped":
			_announce("Ušli ste!", Color("8fe08a"))
			AudioManager.play("checkpoint")
		"caught":
			AudioManager.play("death")
			_say("CHYTENÍ!", "Korisť je preč a stratili ste 15 sekúnd.", Color("ff8a7a"))
			_timer = 3.0

func _mid() -> Vector3:
	var m := sim.middle()
	return Vector3(m.x, 2.4, m.y)

# ---------------------------------------------------------------- phones ---

## The front half learns what to steal, the rear half who is looking.
func card(i: int) -> Dictionary:
	var c := {"t": "party", "mask": NAMES[i] if i < 2 else "Kôň má len dve polovice", "note": "", "tasks": [], "act": "", "slap": "", "can": true}
	if i >= 2:
		c.note = "Pridáš sa, keď sa niekto odpojí."
		return c
	if state != State.PLAY:
		c.note = ["Povieš, čo sa má ukradnúť.", "Povieš, kto sa pozerá."][i]
		c.act = "Začať" if state == State.LOBBY else ("Ďalej" if _won else "Znova")
		c.slap = "Vymeň" if players.size() == 2 else ""
		return c
	if i == HorseSim.FRONT:
		c.note = "Toto treba ukradnúť:"
		c.tasks = sim.wanted.map(func(l: HorseSim.Loot) -> Array: return ["%s · %s" % [HorseSim.KINDS[l.kind][0], "v papuli" if l == sim.mouth else l.place], str(sim.price(l))])
		c.act = "Pusti" if sim.mouth else "Hryz"
		c.slap = "Pas sa"
	else:
		c.act = "Kopni"
		c.slap = "Mávaj"
	if _solo or i == HorseSim.REAR:
		c.radar = _radar()
	if sim.guards.any(func(g: HorseSim.Guard) -> bool: return g.chase > 0.0):
		c.note = "Utekajte!"
	elif sim.seen and (_solo or i == HorseSim.REAR):
		c.note = "Pozerajú sa! Stoj a tvár sa ako kôň."
	elif i == HorseSim.REAR:
		c.note = "Nikto sa nepozerá."
	return c

## Watchers around the horse: x, z, view direction, state. Then the cart.
func _radar() -> Dictionary:
	var m := sim.middle()
	var r := []
	for g in sim.guards:
		var d := g.pos - m
		if d.length() < SIGHT_RANGE and g.down <= 0.0:
			r.append([snappedf(d.x, 0.1), snappedf(d.y, 0.1), snappedf(g.yaw + g.look, 0.05), 2 if g.chase > 0.0 else int(g.sees)])
	var a := sim.half[0].pos - m
	var c := VillageMap.CART - m
	return {"g": r, "f": [snappedf(a.x, 0.1), snappedf(a.y, 0.1)], "c": [snappedf(c.x, 0.1), snappedf(c.y, 0.1)]}

func _send_cards() -> void:
	for pad in PhoneServer.pads():
		var i := players.find(pad)
		var c := card(i if i >= 0 else 2)
		if _sent.get(pad) != c:
			if not _sent.has(pad):
				PhoneServer.tell(pad, {"t": "you", "name": NAMES[i] if i >= 0 else "", "color": "#" + COLORS[maxi(i, 0)].to_html(false)})
			_sent[pad] = c
			PhoneServer.tell(pad, c)

# ----------------------------------------------------------------- pause ---

func _open_pause() -> void:
	if host.is_open():
		return
	var p := UIPage.new(0.6)
	var v := UITheme.vbox(16)
	v.add_child(UITheme.title("Pol koňa", 48))
	var go := UITheme.button("Pokračovať", _resume)
	var list := [go]
	if state != State.LOBBY:
		list.append(UITheme.button("Začať odznova", func():
			_resume()
			_to_lobby()))
	var tex := UITheme.button("", func(): pass)
	var name_it := func(): tex.text = "Textúry: %s" % ("zapnuté" if SettingsManager.get_value("textures") else "vypnuté")
	name_it.call()
	tex.pressed.connect(func():
		_set_textures(not SettingsManager.get_value("textures"))
		name_it.call())
	list.append(tex)
	list.append(UITheme.button("Späť do TVPlay", func(): GameManager.goto_dashboard()))
	for b in list:
		v.add_child(b)
	p.center(v)
	p.first_focus = go
	p.ready.connect(func(): UITheme.chain(list))
	GameManager.running = false
	host.push(p)

func _set_textures(on: bool) -> void:
	SettingsManager.set_value("textures", on)
	show_textures(on)

func show_textures(on: bool) -> void:
	MeshKit.set_skins(on)
	village.set_textures(on)
	horse.dress(on)

func _resume() -> void:
	_down.clear()
	host.clear()
	GameManager.running = state == State.PLAY

# ----------------------------------------------------------------- world ---

func _show_loot(l: HorseSim.Loot) -> void:
	if not _loot_mesh.has(l.kind):
		_loot_mesh[l.kind] = Village.loot_kit(l.kind).mesh()
	var m := MeshInstance3D.new()
	m.mesh = _loot_mesh[l.kind]
	m.position = Vector3(l.pos.x, l.height, l.pos.y)
	if l.kind == "sliepka":
		m.rotation.y = -l.yaw
	else:
		m.scale = Vector3.ONE * 1.25
	add_child(m)
	_loot[l] = m

func _draw_world(dt: float) -> void:
	var mix := clampf(_acc / HorseSim.TICK, 0.0, 1.0)
	horse.pose(sim, mix, dt)
	var a := sim.half[0].old.lerp(sim.half[0].pos, mix)
	var b := sim.half[1].old.lerp(sim.half[1].pos, mix)
	village.follow((a + b) / 2, (sim.half[0].vel + sim.half[1].vel) / 2, dt)
	_blob(0, a, Vector2(1.7, 1.3), sim.half[0].yaw)
	_blob(1, b, Vector2(1.7, 1.3), sim.half[1].yaw)
	_blob(2, (a + b) / 2, Vector2(maxf(a.distance_to(b) + 0.6, 1.0), 0.9), (a - b).angle())
	for i in _guards.size():
		var v := _guards[i]
		v.visible = i < sim.guards.size()
		if not v.visible:
			_blob(3 + i, Vector2(0, -60), Vector2.ONE)
			continue
		var g := sim.guards[i]
		v.position = Vector3(g.pos.x, 0, g.pos.y)
		v.rotation.y = g.yaw
		v.look = clampf(g.look, -0.9, 0.9)
		v.speed = (2.9 if g.chase > 0.0 else 1.3) if g.moving else 0.0
		v.act = WeddingSim.Act.DOWN if g.down > 0.0 else (WeddingSim.Act.WOW if g.sees and sim.suspicion > 0.7 and not g.moving else WeddingSim.Act.NONE)
		v.act_t = minf(4.0 - g.down, 1.6) if g.down > 0.9 else 2.0 + (0.9 - g.down)
		if v.act == WeddingSim.Act.WOW:
			v.act_t = 1.0
		_blob(3 + i, g.pos, Vector2(1.1, 0.95))
	for l in sim.loot:
		if not _loot.has(l):
			_show_loot(l)
			var n: Node3D = _loot[l]             # pops out
			n.position.y = 1.6
			n.create_tween().tween_property(n, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var m: Node3D = _loot[l]
		m.visible = not l.gone
		if l.held:
			var p := horse.mouth.global_position
			m.global_position = p + Vector3(0, -0.24, 0)
			m.rotation = Vector3(0, -sim.half[0].yaw, sin(sim.time * 9.0) * 0.15 * minf(sim.half[0].vel.length(), 2.0))
		elif m.has_meta("held") or l.kind == "sliepka":
			m.position = Vector3(l.pos.x, absf(sin(sim.time * 20.0)) * 0.12 if l.fear > 0.0 else 0.0, l.pos.y)
			m.rotation = Vector3(0, -l.yaw, 0)
		if l.held:
			m.set_meta("held", true)
		elif m.has_meta("held"):
			m.remove_meta("held")

# ------------------------------------------------------------------- hud ---

func _text(t: String, font: String, size: int, color := Color.WHITE, outline := 0) -> Label:
	var l := Brand.label(t, font, size, color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color("2a1a14"))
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

func _slab(parent: Control, r: Rect2, c: Color, radius := 18) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UITheme.box(c, Color.TRANSPARENT, 0, radius, 0.0))
	p.position = r.position
	p.size = r.size
	parent.add_child(p)
	return p

func _build_hud(layer: CanvasLayer) -> void:
	_hud = _full(Control.new())
	layer.add_child(_hud)
	for i in VillageMap.GUARDS.size():
		var e := _text("", Brand.DISPLAY, 44, Color("ffe14d"), 14)
		_hud.add_child(e)
		_eyes.append(e)
	for i in 6:
		var l := _text("", Brand.DISPLAY, 38, Color.WHITE, 13)
		l.visible = false
		_hud.add_child(l)
		_pops.append(l)
	_bars = _full(Control.new())
	_hud.add_child(_bars)
	var dark := Color(0.11, 0.08, 0.13, 0.85)
	var left := _slab(_bars, Rect2(64, 36, 250, 48), dark)
	_money = _text("", Brand.TEXT_BOLD, 26)
	_money.position = Vector2(18, 6)
	left.add_child(_money)
	var right := _slab(_bars, Rect2(0, 0, 330, 48), dark)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -394
	right.offset_right = -64
	right.offset_top = 36
	right.offset_bottom = 84
	var t := _text("Podozrenie", Brand.TEXT_BOLD, 22)
	t.position = Vector2(18, 9)
	right.add_child(t)
	_slab(right, Rect2(156, 15, 156, 18), Color(1, 1, 1, 0.2), 9)
	_sus = _slab(right, Rect2(156, 15, 0, 18), Color("e8432f"), 9)
	_clock = _wide(_text("", Brand.DISPLAY, 44, Color.WHITE, 14), 0.0, 30)
	_clock.reparent(_bars)
	_where = _wide(_text("", Brand.DISPLAY, 34, Color("fff3d6"), 12), 0.95, -98)
	_news = _wide(_text("", Brand.TEXT_BOLD, 32, Color.WHITE, 12), 0.95, -46)
	_big = _wide(_text("", Brand.DISPLAY, 90, Color.WHITE, 24), 0.0, 100)
	_small = _wide(_text("", Brand.TEXT_BOLD, 32, Color.WHITE, 12), 0.0, 206)
	_lobby = _full(Control.new())
	_hud.add_child(_lobby)

func _say(big: String, small: String, c := Color.WHITE) -> void:
	_big.text = big
	_small.text = small
	_big.add_theme_color_override("font_color", c)

func _announce(t: String, c := Color.WHITE) -> void:
	_news.text = t
	_news.add_theme_color_override("font_color", c)
	_news_t = 3.0

func _pop(text: String, at: Vector3, c: Color, big := 1.0) -> void:
	var l := _pops[_pop_next]
	_pop_next = (_pop_next + 1) % _pops.size()
	l.text = text
	l.add_theme_color_override("font_color", c)
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	l.position = village.camera.unproject_position(at + Vector3.UP * 0.8) - l.size / 2.0
	l.scale = Vector2.ONE * 0.4
	l.modulate.a = 1.0
	l.visible = true
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE * big, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.6)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.hide)

func _draw_hud(dt: float) -> void:
	_news_t -= dt
	if _news_t <= 0.0 and _news.text != "":
		_news.text = ""
	_place_t -= dt
	if _place_t <= 0.0 and _where.text != "":
		_where.text = ""
	for i in _eyes.size():
		var mark := ""
		if state == State.PLAY and i < sim.guards.size():
			var g := sim.guards[i]
			mark = "!" if g.chase > 0.0 else ("?" if g.sees and sim.suspicion > 0.12 else "")
			if mark != "":
				_eyes[i].position = village.camera.unproject_position(Vector3(g.pos.x, 2.9, g.pos.y)) - _eyes[i].size / 2.0
		if _eyes[i].text != mark:
			_eyes[i].text = mark
			_eyes[i].reset_size()
	if state != State.PLAY:
		return
	var money := "Korisť  %d / %d" % [sim.money, sim.goal]
	if _money.text != money:
		_money.text = money
		_money.add_theme_color_override("font_color", Color("8fe08a") if sim.money >= sim.goal else Color.WHITE)
	var left := maxi(ceili(sim.length - sim.time), 0)
	var t := "%d:%02d" % [left / 60, left % 60]
	if _clock.text != t:
		_clock.text = t
	_sus.size.x = 156.0 * sim.suspicion
	_sus.visible = sim.suspicion > 0.1
	var here := VillageMap.place_at(sim.middle())
	if here != _place:
		_place = here
		if here != "":
			_where.text = here
			_place_t = 2.2

# ----------------------------------------------------------------- lobby ---

func _refresh_lobby() -> void:
	for c in _lobby.get_children():
		c.queue_free()
	_lobby.visible = state != State.PLAY
	if state == State.PLAY:
		return
	_bars.visible = false
	var back := _slab(_lobby, Rect2(), Color(0.15, 0.09, 0.06, 0.92), 24)
	back.set_anchors_preset(Control.PRESET_CENTER)
	back.offset_left = -560
	back.offset_right = 560
	back.offset_top = -300
	back.offset_bottom = 300
	var head := "Pol koňa"
	var lines := ["Ste dvaja v jednom kostýme koňa. Choďte tým istým smerom, inak sa kostým natiahne a vystrelí.",
		"Predok hryzie a v mobile vidí, čo treba ukradnúť. Zadok kope a vidí, kto sa pozerá.",
		"Kopancom otvoríte debny a otrasiete jablone. Korisť noste na voz.",
		"Keď sa niekto pozerá, stojte. Predok sa pasie, zadok máva chvostom."]
	if state == State.RESULT:
		head = "Deň sa vydaril!" if _won else "Málo koristi"
		lines = ["Nakradli ste za %d. Treba bolo %d." % [sim.money, sim.goal], "Pády: %d     Chytení: %d" % [sim.falls, sim.caught],
			("Zajtra bude dlh vyšší a strážcov viac." if day < 5 else "Splatili ste celý dlh. Ste najlepší kôň v okrese!") if _won else "Skúste to ešte raz."]
	var title := _text(head, Brand.DISPLAY, 66 if head.length() < 12 else 46, Color("ffe9c4"))
	title.position = Vector2(48, 30)
	back.add_child(title)
	var rows := UITheme.vbox(12)
	rows.position = Vector2(48, 132)
	back.add_child(rows)
	for s in lines:
		var l := _text(s, Brand.TEXT, 24)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 610
		rows.add_child(l)
	for i in 2:
		var chip := _slab(back, Rect2(48 + i * 300, 458, 284, 52), COLORS[i].darkened(0.12), 14)
		var who := "mobil %d" % (i + 1) if i < players.size() else ("počítač" if players.size() == 1 else "voľné")
		var n := _text("%s: %s" % [NAMES[i], who], Brand.TEXT_BOLD, 24)
		n.position = Vector2(16, 8)
		chip.add_child(n)
	var opt := _text("◀▶  Vymeniť si polovice" if players.size() == 2 else "Najlepšie sa hrá vo dvojici, každý s mobilom.", Brand.TEXT_BOLD, 23, Color("e6cfb4"))
	opt.position = Vector2(48, 532)
	back.add_child(opt)
	var qr := QrCard.make(330.0)
	qr.position = Vector2(700, 40)
	back.add_child(qr)
	var go := "Naskenuj kód mobilom" if players.is_empty() else ("OK: začať" if state == State.LOBBY else ("OK: ďalší deň" if _won and day < 5 else "OK: znova"))
	var start := _text(go, Brand.DISPLAY, 26 if go.length() > 14 else 34, Color("ffe14d"))
	start.position = Vector2(690, 512)
	start.size = Vector2(400, 50)
	start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(start)
