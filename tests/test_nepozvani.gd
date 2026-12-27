extends "res://tests/test_case.gd"
## Nepozvani: rules, crowd behaviour, whole matches.


func party(people := 2, bots := 0, seed_n := 5) -> WeddingSim:
	var s := WeddingSim.new()
	s.setup(people, bots, seed_n)
	return s

func run(s: WeddingSim, secs: float) -> void:
	for i in int(secs / WeddingSim.TICK):
		s.step()

## Clears the floor around a player so nobody interferes.
func alone(s: WeddingSim, p: WeddingSim.Player, at: Vector2) -> void:
	for g in s.guests:
		if g != p.body:
			g.pos = Vector2(5.5, -3.0) if g.id % 2 else Vector2(-5.5, -2.0)
			g.wait = 99.0
			g.act = WeddingSim.Act.NONE
	p.body.pos = at
	p.body.act = WeddingSim.Act.NONE
	p.body.wait = 99.0
	p.fresh = false

func test_everybody_has_a_double() -> void:
	var s := party(4)
	for p in s.players:
		check(s.guests.filter(func(g): return g.kind == p.body.kind).size() >= 2, "description fits two guests")
	var bodies := s.players.map(func(p): return p.body.id)
	bodies.sort()
	for i in 3:
		check(bodies[i] != bodies[i + 1], "no shared bodies")

func test_guest_lives_on_until_the_player_moves() -> void:
	var s := party(1, 1)
	var p := s.players[0]
	var from := p.body.pos
	run(s, 9.0)
	check(p.fresh and p.body.pos.distance_to(from) > 0.2, "the new disguise does not freeze")
	check(p.stats.eat + p.stats.drink + p.score == 0 or p.score == 0, "no points for the computer's work")
	for i in 90:
		p.move = Vector2(1, 0)
		s.step()
	check(not p.fresh, "stick takes over")

func test_eating_completes_a_task() -> void:
	var s := party()
	var p := s.players[0]
	alone(s, p, Vector2(-5.8, 0))
	p.tasks = [["eat", 0.0], ["gift", 0.0], ["cake", 0.0]]
	p.use = true
	run(s, 5.0)
	check(p.stats.eat >= 3 and p.score == 1, "3 schnitzels, 1 point: %d %d" % [p.stats.eat, p.score])
	check(p.tasks.size() == 3 and p.tasks[0][0] != "eat", "a new task arrives")

func test_gift_theft_is_announced() -> void:
	var s := party()
	var p := s.players[0]
	alone(s, p, WeddingSim.GIFT_AT + Vector2(-1.4, 0.5))
	p.tasks = [["gift", 0.0], ["eat", 0.0], ["cake", 0.0]]
	p.use = true
	run(s, 1.4)
	check(s.events.any(func(e): return e.type == "gift" and e.thief) and p.score == 2, "stolen and announced")

func test_right_slap() -> void:
	var s := party()
	var a := s.players[0]
	var b := s.players[1]
	alone(s, a, Vector2(0, 2.5))
	b.body.pos = Vector2(1.0, 2.5)
	b.fresh = false
	b.score = 2
	a.body.yaw = PI / 2
	a.slap_wait = 0.0
	var old := [a.body, b.body]
	a.slap = true
	run(s, 0.5)
	check(a.score == 3 and b.score == 1, "+3 and -1: %d %d" % [a.score, b.score])
	check(old[1].act == WeddingSim.Act.DOWN and a.slap_wait > 10.0, "victim down, slap recharges")
	run(s, 3.0)
	check(a.body != old[0] and b.body != old[1], "both get a new disguise")
	check(a.fresh and b.fresh, "and have to find themselves")

func test_wrong_slap_costs() -> void:
	var s := party()
	var a := s.players[0]
	alone(s, a, Vector2(0, 2.5))
	var n: WeddingSim.Guest = s.guests.filter(func(g): return g.owner < 0)[0]
	n.pos = Vector2(1.0, 2.5)
	a.body.yaw = PI / 2
	a.slap_wait = 0.0
	a.score = 4
	a.slap = true
	run(s, 0.5)
	check(a.score == 3 and a.stats.wrong == 1, "-1 for an innocent guest")

func test_no_slap_before_recharge() -> void:
	var s := party()
	var a := s.players[0]
	alone(s, a, Vector2(0, 2.5))
	s.players[1].body.pos = Vector2(1, 2.5)
	a.slap = true
	run(s, 0.5)
	check(a.body.act != WeddingSim.Act.SLAP and a.score == 0, "slap is locked at the start")

func test_crowd_joins_the_calls() -> void:
	var s := party(1, 1)
	s.next_call = 0.1
	run(s, 3.2)
	var dancing := s.guests.filter(func(g): return g.act == WeddingSim.Act.DANCE).size()
	check(s.call == WeddingSim.Call.POLKA and dancing >= 18, "polka: %d dance" % dancing)
	run(s, 6.0)
	s.next_call = 0.0
	run(s, 2.4)
	var still := s.guests.filter(func(g): return not g.moving).size()
	check(s.call == WeddingSim.Call.PHOTO and still >= 20, "photo: %d stand still" % still)

func test_whole_matches() -> void:
	var points := 0
	var hits := 0
	var wrong := 0
	var walk := 0.0
	var acts := {}
	for m in 6:
		var s := party(0, 2 + m % 3, m + 1)
		while not s.over:
			s.step()
			if int(s.time * 30) % 30 == 0:
				for g in s.guests:
					walk += 1.0 if g.moving else 0.0
					acts[g.act] = acts.get(g.act, 0) + 1
					check(absf(g.pos.x) <= WeddingSim.HALF.x and g.pos.y >= WeddingSim.BACK and g.pos.y <= WeddingSim.HALF.y and g.pos.is_finite(), "inside the hall")
		for p in s.players:
			points += p.score
			hits += p.stats.hits
			wrong += p.stats.wrong
	print("      6 matches: %d points, slaps right %d wrong %d, walking %d %%, acts %s" % [points, hits, wrong, int(walk / (6 * 150 * 24) * 100), acts])
	check(points > 30 and hits + wrong > 6, "computer players play")

func test_scene_and_secret_cards() -> void:
	var g: NepozvaniGame = load("res://scenes/nepozvani/nepozvani.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	check(g.state == NepozvaniGame.State.LOBBY and g.views.size() == 24, "lobby with a crowd")
	g._start_match()
	check(g.state == NepozvaniGame.State.LOBBY, "does not start without a phone")
	g.players = [PhoneServer.FIRST_PAD]
	g._start_match()
	await tree.process_frame
	var c := g.card(0)
	check(g.state == NepozvaniGame.State.PLAY and c.tasks.size() == 3 and (c.mask.begins_with("Teta") or c.mask.begins_with("Ujo")), "card tells who and what: %s" % c)
	check(c.act != "" and c.slap.begins_with("Facka") and not c.can, "buttons are labelled")
	check(g.card(3).tasks.is_empty(), "a phone outside the match learns nothing")
	g.sim.time = g.sim.length
	for i in 340:
		await tree.process_frame
	check(g.state == NepozvaniGame.State.SCORES and g._board.visible, "ends with the score")
	g.free()
	PhoneServer.stop()
