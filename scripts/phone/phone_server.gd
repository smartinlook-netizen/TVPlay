extends Node
## Phones as gamepads. The TV serves one web page over the home Wi-Fi and
## listens for the page's WebSocket. Every phone becomes a gamepad with a
## number from FIRST_PAD up and sends ordinary joypad events, so menus and
## games need no special code. Nothing leaves the local network.
##
## Text messages, phone -> TV:  j,<code>,<client id> | s,<x>,<y> | d,<button> | u,<button> | p,<time> | k (keeps the radio awake)
## TV -> phone: JSON with "t": ok, bad, full, you, layout, buzz; or p,<time>

signal changed
signal noted                      # `note` has news about a phone trying to connect

const FIRST_PAD := 20
const MAX_PHONES := 4
const MAX_SOCKETS := 12
const MIN_PRESS_MS := 45          # a quick tap must survive a slow frame
const SILENCE_MS := 6000          # the page pings every second
const BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_START]

class Phone extends RefCounted:
	var pad := 0
	var client := ""
	var socket: WebSocketPeer
	var queue: Array = []         # [button, down], applied in order
	var pressed := {}             # button -> time it went down
	var seen := 0

var code := ""
var note := ""
var address := ""
var phones: Array[Phone] = []     # remembered even while disconnected
var _http := TCPServer.new()
var _ws := TCPServer.new()
var _port := 0
var _requests: Array = []         # [stream, bytes, start time, answered]
var _waiting: Array = []          # [socket, start time]
var _wrong := 0
var _layout := {"t": "layout", "one": ""}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

## Opens the doors the first time a QR code is about to be shown.
func start() -> bool:
	address = local_address()
	if _port != 0:
		return address != ""
	for p in [8080, 8090, 8765, 9080]:
		if _http.listen(p) == OK:
			if _ws.listen(p + 1) == OK:
				_port = p
				break
			_http.stop()
	if code == "":
		code = "%04d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 10000)
	return _port != 0 and address != ""

func stop() -> void:
	for ph in phones:
		_drop(ph)
	phones.clear()
	_http.stop()
	_ws.stop()
	_requests.clear()
	_waiting.clear()
	_port = 0
	_wrong = 0

func url() -> String:
	return "http://%s:%d/?k=%s" % [address, _port, code]

func short_url() -> String:
	return "%s:%d" % [address, _port]

static func local_address() -> String:
	var best := ""
	var best_score := 0
	for i in IP.get_local_interfaces():
		var n: String = i.name.to_lower()
		for a: String in i.addresses:
			if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."):
				continue
			var score := 1
			var second := int(a.get_slice(".", 1))
			if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and second >= 16 and second < 32):
				score += 4
			if n.begins_with("wl") or n.begins_with("eth") or n.begins_with("en"):
				score += 3
			if n.begins_with("tun") or n.begins_with("rmnet") or n.begins_with("docker") or n.begins_with("p2p"):
				score -= 4
			if score > best_score:
				best_score = score
				best = a
	return best

## Pad numbers of the phones that are connected right now.
func pads() -> Array:
	return phones.filter(func(p: Phone) -> bool: return p.socket != null).map(func(p: Phone) -> int: return p.pad)

func is_phone(pad: Variant) -> bool:
	return pad is int and pad >= FIRST_PAD

func tell(pad: Variant, message: Dictionary) -> void:
	for p in phones:
		if p.pad == pad and p.socket:
			p.socket.send_text(JSON.stringify(message))

## `one` = label of a single big action button; empty = A, B and X.
## `party` = private card with text, see tell_party in the page.
func set_layout(one := "", party := false) -> void:
	_layout = {"t": "layout", "one": one, "party": party}
	for p in phones:
		tell(p.pad, _layout)
		if one == "" and not party:
			tell(p.pad, {"t": "you", "name": "", "color": ""})

func buzz(pad: Variant, secs: float) -> void:
	tell(pad, {"t": "buzz", "ms": int(secs * 1000.0)})

# --------------------------------------------------------------- network ---

func _tell_tv(text: String) -> void:
	note = text
	noted.emit()

func _process(_dt: float) -> void:
	if _port == 0:
		return
	var now := Time.get_ticks_msec()
	while _http.is_connection_available():
		var s := _http.take_connection()
		if _requests.size() < MAX_SOCKETS:
			_requests.append([s, PackedByteArray(), now, false])
		else:
			s.disconnect_from_host()
	for r in _requests.duplicate():
		if _serve(r, now):
			_requests.erase(r)
	while _ws.is_connection_available():
		var s := _ws.take_connection()
		if _waiting.size() >= MAX_SOCKETS:
			s.disconnect_from_host()
			continue
		s.set_no_delay(true)
		var w := WebSocketPeer.new()
		w.inbound_buffer_size = 16384
		w.accept_stream(s)
		_waiting.append([w, now])
	for e in _waiting.duplicate():
		_greet(e, now)
	for p in phones:
		if p.socket:
			_listen(p, now)
		_apply(p, now)
	# Otherwise the events would wait for the next frame.
	if not phones.is_empty():
		Input.flush_buffered_events()

## Tiny web server: any address gets the controller page.
func _serve(r: Array, now: int) -> bool:
	var s: StreamPeerTCP = r[0]
	s.poll()
	if s.get_status() != StreamPeerTCP.STATUS_CONNECTED or now - r[2] > 5000:
		s.disconnect_from_host()
		return true
	if r[3]:
		if now - r[2] > 400:
			s.disconnect_from_host()
			return true
		return false
	var n := mini(s.get_available_bytes(), 4096)
	if n > 0:
		r[1] = r[1] + (s.get_data(n)[1] as PackedByteArray)
	# Browsers that insist on https start with a TLS hello. Hanging up at once
	# makes them fall back to http instead of waiting.
	if r[1].size() > 0 and r[1][0] == 0x16:
		s.disconnect_from_host()
		_tell_tv("Mobil skúša https. Napíš adresu s http://")
		return true
	var head: String = (r[1] as PackedByteArray).get_string_from_ascii()
	if r[1].size() > 8192:
		s.disconnect_from_host()
		return true
	if not head.contains("\r\n\r\n"):
		return false
	var path := head.get_slice(" ", 1).get_slice("?", 0)
	var status := "200 OK"
	var body := PackedByteArray()
	if head.begins_with("GET ") and path == "/":
		body = FileAccess.get_file_as_string("res://assets/phone/index.html").replace("{{WS_PORT}}", str(_port + 1)).to_utf8_buffer()
	else:
		status = "404 Not Found"
	s.set_no_delay(true)
	s.put_data(("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [status, body.size()]).to_ascii_buffer())
	if not body.is_empty():
		s.put_data(body)
		_tell_tv("Mobil načítal stránku, pripája sa…")
	r[2] = now
	r[3] = true
	return false

## A new socket has to give the code from the TV screen before anything else.
func _greet(e: Array, now: int) -> void:
	var w: WebSocketPeer = e[0]
	w.poll()
	if w.get_ready_state() == WebSocketPeer.STATE_CLOSED or now - e[1] > 5000:
		w.close()
		w.poll()
		_waiting.erase(e)
		return
	if e.size() > 2:
		return
	if w.get_ready_state() != WebSocketPeer.STATE_OPEN or w.get_available_packet_count() == 0:
		return
	_waiting.erase(e)
	var m := w.get_packet().get_string_from_utf8().split(",")
	if m.size() != 3 or m[0] != "j":
		w.close()
		return
	if m[1] != code or _wrong >= 30:
		_wrong += 1
		_reply_and_close(w, "bad")
		return
	var client := m[2].left(24)
	var p: Phone = null
	for o in phones:
		if o.client == client:
			p = o
	if p == null and phones.size() >= MAX_PHONES:
		for o in phones:
			if o.socket == null:
				p = o      # reuse the place of a phone that left
				break
		if p == null:
			_reply_and_close(w, "full")
			return
	if p == null:
		p = Phone.new()
		p.pad = FIRST_PAD
		while phones.any(func(o: Phone) -> bool: return o.pad == p.pad):
			p.pad += 1
		phones.append(p)
	if p.socket:
		_drop(p)
	p.client = client
	p.socket = w
	p.seen = now
	w.send_text(JSON.stringify({"t": "ok"}))
	w.send_text(JSON.stringify(_layout))
	_tell_tv("Mobil je pripojený")
	changed.emit()

func _reply_and_close(w: WebSocketPeer, what: String) -> void:
	w.send_text(JSON.stringify({"t": what}))
	# Refused: kept open for a second so the message gets through.
	_waiting.append([w, Time.get_ticks_msec() - 4000, true])

func _listen(p: Phone, now: int) -> void:
	p.socket.poll()
	if p.socket.get_ready_state() != WebSocketPeer.STATE_OPEN or now - p.seen > SILENCE_MS:
		_drop(p)
		changed.emit()
		return
	for i in mini(p.socket.get_available_packet_count(), 80):
		var raw := p.socket.get_packet()
		if raw.size() > 64:
			continue
		p.seen = now
		var text := raw.get_string_from_ascii()
		var m := text.split(",")
		match m[0]:
			"s":
				if m.size() == 3 and m[1].is_valid_float() and m[2].is_valid_float():
					var v := Vector2(m[1].to_float(), m[2].to_float())
					if v.is_finite():
						v = v.limit_length(1.0)
						_axis(p.pad, JOY_AXIS_LEFT_X, v.x)
						_axis(p.pad, JOY_AXIS_LEFT_Y, v.y)
			"d", "u":
				if m.size() == 2 and m[1].is_valid_int() and int(m[1]) in BUTTONS and p.queue.size() < 32:
					p.queue.append([int(m[1]), m[0] == "d"])
			"p":
				p.socket.send_text(text)

func _apply(p: Phone, now: int) -> void:
	while not p.queue.is_empty():
		var b: int = p.queue[0][0]
		var down: bool = p.queue[0][1]
		if not down and p.pressed.has(b) and now - p.pressed[b] < MIN_PRESS_MS:
			return
		p.queue.pop_front()
		if down == p.pressed.has(b):
			continue
		if down:
			p.pressed[b] = now
		else:
			p.pressed.erase(b)
		_button(p.pad, b, down)

func _drop(p: Phone) -> void:
	if p.socket:
		p.socket.close()
	p.socket = null
	p.queue.clear()
	for b in p.pressed:
		_button(p.pad, b, false)
	p.pressed.clear()
	_axis(p.pad, JOY_AXIS_LEFT_X, 0.0)
	_axis(p.pad, JOY_AXIS_LEFT_Y, 0.0)

func _button(pad: int, b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = pad
	e.button_index = b as JoyButton
	e.pressed = down
	e.pressure = float(down)
	Input.parse_input_event(e)

func _axis(pad: int, a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = pad
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
