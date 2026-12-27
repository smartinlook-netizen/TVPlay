extends "res://tests/test_case.gd"
## Phone controllers over a real local connection.

func wait(ms: int) -> void:
	await tree.create_timer(ms / 1000.0, true, false, true).timeout

func connect_phone(client: String, code := "") -> WebSocketPeer:
	var w := WebSocketPeer.new()
	w.connect_to_url("ws://127.0.0.1:%d/" % (PhoneServer._port + 1))
	for i in 200:
		w.poll()
		await wait(5)
		if w.get_ready_state() == WebSocketPeer.STATE_OPEN:
			break
	w.send_text("j,%s,%s" % [code if code != "" else PhoneServer.code, client])
	await pump([w], 150)
	return w

func pump(all: Array, ms: int) -> void:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		for w in all:
			w.poll()
		await wait(5)

func said(w: WebSocketPeer) -> String:
	var s := ""
	while w.get_available_packet_count():
		s += w.get_packet().get_string_from_utf8() + "\n"
	return s

func fresh() -> void:
	PhoneServer.stop()
	PhoneServer.start()

func test_page_is_served() -> void:
	fresh()
	var s := StreamPeerTCP.new()
	s.connect_to_host("127.0.0.1", PhoneServer._port)
	var body := ""
	for i in 200:
		s.poll()
		if s.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			if i == 5:
				s.put_data("GET /?k=1 HTTP/1.1\r\nHost: tv\r\n\r\n".to_ascii_buffer())
			if s.get_available_bytes():
				body += s.get_data(s.get_available_bytes())[1].get_string_from_utf8()
		if body.contains("</html>"):
			break
		await wait(5)
	check(body.begins_with("HTTP/1.1 200") and body.contains("</html>"), "page arrives")
	check(body.contains(str(PhoneServer._port + 1)) and not body.contains("{{"), "page knows the socket port")
	PhoneServer.stop()

func test_wrong_code_is_refused() -> void:
	fresh()
	var w := await connect_phone("x", "abcd")
	check(said(w).contains("bad"), "told that the code is wrong")
	check(PhoneServer.pads().is_empty(), "not a controller")
	PhoneServer.stop()

func test_phone_is_a_gamepad() -> void:
	fresh()
	var w := await connect_phone("one")
	check(said(w).contains("ok") and PhoneServer.pads() == [20], "connected as pad 20")
	w.send_text("s,1.0,0.0")
	w.send_text("d,0")
	w.send_text("u,0")
	var seen := false
	for i in 20:
		await pump([w], 5)
		seen = seen or Input.is_joy_button_pressed(20, JOY_BUTTON_A)
	check(seen, "a very quick tap is still seen")
	await pump([w], 80)
	check(not Input.is_joy_button_pressed(20, JOY_BUTTON_A), "and released")
	check(Input.get_joy_axis(20, JOY_AXIS_LEFT_X) > 0.9 and Input.is_action_pressed("move_right"), "stick works in every game")
	for junk in ["s,nan,inf", "s,9999,1", "d,99", "d", "", "hello", "x".repeat(5000)]:
		w.send_text(junk)
	await pump([w], 80)
	check(PhoneServer.pads() == [20] and Input.get_joy_axis(20, JOY_AXIS_LEFT_X) <= 1.0, "nonsense is ignored")
	w.send_text("d,0")
	await pump([w], 60)
	w.close()
	await pump([w], 200)
	check(PhoneServer.pads().is_empty() and not Input.is_joy_button_pressed(20, JOY_BUTTON_A) and Input.get_joy_axis(20, JOY_AXIS_LEFT_X) == 0.0, "nothing stays pressed after it leaves")
	var again := await connect_phone("one")
	check(PhoneServer.pads() == [20], "comes back to the same place")
	again.close()
	PhoneServer.stop()

func test_only_four_phones() -> void:
	fresh()
	var all := []
	for i in 5:
		all.append(await connect_phone("p%d" % i))
	check(PhoneServer.pads() == [20, 21, 22, 23], "four connected: %s" % [PhoneServer.pads()])
	check(said(all[4]).contains("full"), "the fifth is told it is full")
	PhoneServer.stop()

func test_buchty_with_two_phones() -> void:
	PhoneServer.stop()
	InputManager.device = InputManager.Device.REMOTE
	LevelManager.goto_buchty()
	await wait(400)
	var g := tree.current_scene as BuchtyGame
	var a := await connect_phone("a")
	check(g.players == [20] and g.bot_count == 1, "the first phone replaces the remote: %s" % [g.players])
	var b := await connect_phone("b")
	check(g.players == [20, 21] and g.bot_count == 0, "a duel, no computer: %s" % [g.players])
	await pump([a, b], 50)
	check(said(b).contains("Čučoriedková"), "phone knows its bun")
	b.send_text("d,0")
	b.send_text("u,0")
	await pump([a, b], 150)
	check(g.state == BuchtyGame.State.COUNTDOWN, "a phone starts the match")
	b.close()
	await pump([a, b], 200)
	check(g._missing(21) and not g._missing(20), "a lost phone is noticed, the computer plays on")
	a.close()
	LevelManager.goto_dashboard()
	await wait(300)
	PhoneServer.stop()

func test_https_attempt_is_dropped_at_once() -> void:
	fresh()
	var s := StreamPeerTCP.new()
	s.connect_to_host("127.0.0.1", PhoneServer._port)
	var began := Time.get_ticks_msec()
	var sent := false
	while Time.get_ticks_msec() - began < 2000:
		s.poll()
		if s.get_status() == StreamPeerTCP.STATUS_CONNECTED and not sent:
			sent = true
			s.put_data(PackedByteArray([0x16, 3, 1, 2, 0, 1, 0, 1, 252, 3, 3]))
		elif sent and s.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		await wait(5)
	check(sent and Time.get_ticks_msec() - began < 1000, "hung up quickly so the browser tries http")
	check(PhoneServer.note.contains("http://"), "the TV says what to do")
	PhoneServer.stop()
