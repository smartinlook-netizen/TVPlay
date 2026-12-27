extends "res://tests/test_case.gd"
## Pol kona: the two-part horse, stealing, watching, whole trips.

func trip(day := 1, seed_n := 3) -> HorseSim:
	var s := HorseSim.new()
	s.setup(day, seed_n)
	return s

func run(s: HorseSim, secs: float) -> void:
	for i in int(secs / HorseSim.TICK):
		s.step()

func sticks(s: HorseSim, a: Vector2, b: Vector2) -> void:
	s.half[0].move = a
	s.half[1].move = b

func test_together_is_fast() -> void:
	var s := trip()
	var from := s.middle()
	sticks(s, Vector2.LEFT, Vector2.LEFT)
	run(s, 2.0)
	check(from.x - s.middle().x > 5.5 and s.falls == 0, "same way: %s" % (s.middle() - from))

func test_one_alone_drags() -> void:
	var s := trip()
	var from := s.middle()
	sticks(s, Vector2.RIGHT, Vector2.ZERO)
	run(s, 2.5)
	var way := s.middle().x - from.x
	check(way > 2.0 and way < 5.5 and s.stretch() > 2.6 and s.falls == 0, "dragging is slow and stretched: %.1f %.1f" % [way, s.stretch()])

func test_against_each_other_snaps() -> void:
	var s := trip()
	sticks(s, Vector2.RIGHT, Vector2.LEFT)
	run(s, 1.5)
	check(s.falls == 1 and s.events.any(func(e): return e.type == "snap"), "the costume snaps back")
	sticks(s, Vector2.ZERO, Vector2.ZERO)
	run(s, 2.5)
	check(s.down <= 0.0 and absf(s.stretch() - HorseSim.REST) < 0.4, "and they get up: %.2f" % s.stretch())

func test_steal_and_sell() -> void:
	var s := trip()
	s.guards.clear()
	var l := s.wanted[0]
	var worth := s.price(l)
	l.pos = s.nose()
	s.half[0].use = true
	run(s, 0.1)
	check(s.money == worth and l.gone and s.wanted.size() == 3 and not l in s.wanted, "sold at the cart for double: %d" % s.money)

func test_kick_opens_crates_and_shakes_trees() -> void:
	var s := trip()
	var n := s.loot.size()
	s.half[1].pos = VillageMap.CRATES[4] + Vector2(1.2, 0)
	s.half[0].pos = s.half[1].pos + Vector2(1.9, 0)
	s.half[1].use = true
	run(s, 0.1)
	check(s.crates[4][1] and s.loot.size() == n + 1, "crate")
	run(s, 0.6)
	s.half[1].pos = VillageMap.TREES[2] + Vector2(1.2, 0)
	s.half[0].pos = s.half[1].pos + Vector2(1.9, 0)
	s.half[1].use = true
	run(s, 0.1)
	check(s.trees[2] == 2 and s.loot[-1].kind == "jablko", "apple")

func stare(s: HorseSim) -> HorseSim.Guard:
	var g := s.guards[0]
	s.guards = [g]
	g.pos = Vector2(-4, 4)
	g.route = [g.pos]
	g.wait = 99.0
	s._place(Vector2(-4, 7.6))
	s.mouth = s.loot[0]
	s.mouth.held = true
	return g

func test_watching() -> void:
	var s := trip()
	stare(s)
	run(s, 1.0)
	check(s.suspicion > 0.2, "a horse with loot is odd: %.2f" % s.suspicion)
	s.half[0].act = true
	s.half[1].act = true
	run(s, 1.0)
	check(s.suspicion < 0.1, "grazing and wagging calms them: %.2f" % s.suspicion)

func test_alarm_and_catch() -> void:
	var s := trip()
	stare(s)
	run(s, 8.0)
	check(s.caught == 1 and s.mouth == null and s.middle().distance_to(VillageMap.CART) < 4.0, "caught, loot gone, back at the cart")

func test_map_is_sound() -> void:
	var s := trip(5)
	check(s.guards.size() == 5, "five guards later on")
	for g in VillageMap.GUARDS:
		for i in g[2].size():
			for k in 20:
				var p: Vector2 = g[2][i].lerp(g[2][(i + 1) % g[2].size()], k / 20.0)
				for b: Rect2 in VillageMap.boxes():
					check(not b.has_point(p), "%s walks through %s" % [g[0], b])
	for p in VillageMap.SPOTS:
		check(VillageMap.place_at(Vector2(p[0], p[1])) != "" , "spot has a place name %s" % [p])

func test_computer_trips() -> void:
	var all := []
	for m in 5:
		var s := trip(1, m + 1)
		s.bot = [true, true]
		while not s.over:
			s.step()
			check(s.middle().is_finite() and VillageMap.AREA.grow(0.1).has_point(s.half[0].pos), "stays in the village")
		all.append([s.money, s.falls, s.caught])
	print("      computer trips [money, falls, caught]: ", all)
	check(all.filter(func(a): return a[0] >= 60).size() >= 3, "the goal can be reached")

func test_scene_and_cards() -> void:
	var g: PolKonaGame = load("res://scenes/pol_kona/pol_kona.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g._start()
	check(g.state == PolKonaGame.State.LOBBY, "does not start without a phone")
	g.players = [PhoneServer.FIRST_PAD, PhoneServer.FIRST_PAD + 1]
	g._start()
	await tree.process_frame
	var front := g.card(0)
	var rear := g.card(1)
	for on in [false, true]:
		SettingsManager.set_value("textures", on)
		g.show_textures(on)
		check(SettingsManager.get_value("textures") == on and ("texture(" in g.village.floor_material.shader.code) == on
			and ("texture(" in g.horse.material.shader.code) == on and ("texture(" in MeshKit.skin_material().shader.code) == on, "textures %s" % on)
	check(front.tasks.size() == 3 and not front.has("radar"), "front knows what: %s" % front)
	check(rear.has("radar") and rear.tasks.is_empty(), "rear knows who watches: %s" % rear)
	g.sim.money = 100
	g.sim.time = g.sim.length
	for i in 5:
		await tree.process_frame
	check(g.state == PolKonaGame.State.RESULT and g._won, "day ends")
	g.free()
	PhoneServer.stop()
