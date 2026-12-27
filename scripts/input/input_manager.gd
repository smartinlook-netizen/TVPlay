extends Node
## Single source of truth for input. Gameplay reads InputMap actions only.
## "Remote" = key events (Android TV remote or keyboard); "gamepad" = joypad events.

enum Device { REMOTE, GAMEPAD }

signal device_changed(device: int)
signal controller_connected(name: String)
signal controller_disconnected(name: String)

var device: Device = Device.REMOTE
var last_joy := 0
var last_key_log: Array[String] = []  # shown on the input test screen

const DEADZONE := 0.25

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_map()
	Input.joy_connection_changed.connect(_on_joy_changed)
	SettingsManager.changed.connect(_build_map)
	if not Input.get_connected_joypads().is_empty():
		device = Device.GAMEPAD

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	return e

func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = -1
	return e

func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = -1
	return e

func _set_action(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	InputMap.action_erase_events(action)
	for e in events:
		InputMap.action_add_event(action, e)

func _build_map() -> void:
	var swap: bool = SettingsManager.get_value("swap_jump_spin")
	var jump_btn := JOY_BUTTON_X if swap else JOY_BUTTON_A
	var spin_btn := JOY_BUTTON_A if swap else JOY_BUTTON_X
	_set_action("move_left", [_key(KEY_LEFT), _key(KEY_A), _btn(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_set_action("move_right", [_key(KEY_RIGHT), _key(KEY_D), _btn(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_set_action("move_forward", [_key(KEY_UP), _key(KEY_W), _btn(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_set_action("move_back", [_key(KEY_DOWN), _key(KEY_S), _btn(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_set_action("jump", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _btn(jump_btn)])
	_set_action("spin", [_key(KEY_X), _key(KEY_SHIFT), _key(KEY_MEDIAPLAY), _btn(spin_btn), _btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_set_action("special", [_key(KEY_C), _btn(JOY_BUTTON_Y), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_set_action("sprint_walk", [_key(KEY_CTRL), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_set_action("pause", [_key(KEY_ESCAPE), _key(KEY_BACK), _key(KEY_MENU), _key(KEY_P), _btn(JOY_BUTTON_START)])
	_set_action("camera_left", [_key(KEY_Q), _axis(JOY_AXIS_RIGHT_X, -1.0)])
	_set_action("camera_right", [_key(KEY_E), _axis(JOY_AXIS_RIGHT_X, 1.0)])
	_set_action("camera_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_set_action("camera_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_set_action("ui_accept", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _btn(JOY_BUTTON_A)])
	_set_action("ui_cancel", [_key(KEY_ESCAPE), _key(KEY_BACK), _key(KEY_BACKSPACE), _btn(JOY_BUTTON_B)])
	_set_action("ui_left", [_key(KEY_LEFT), _btn(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_set_action("ui_right", [_key(KEY_RIGHT), _btn(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_set_action("ui_up", [_key(KEY_UP), _btn(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_set_action("ui_down", [_key(KEY_DOWN), _btn(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])

func _input(event: InputEvent) -> void:
	var d := device
	if event is InputEventKey:
		d = Device.REMOTE
		if event.pressed and not event.echo:
			_log("Key %s (code %d, physical %d)" % [OS.get_keycode_string(event.keycode), event.keycode, event.physical_keycode])
	elif event is InputEventJoypadButton:
		d = Device.GAMEPAD
		last_joy = event.device
		if event.pressed:
			_log("Pad %d button %d" % [event.device, event.button_index])
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		d = Device.GAMEPAD
		last_joy = event.device
	if d != device:
		device = d
		device_changed.emit(device)

func _log(s: String) -> void:
	last_key_log.push_front(s)
	if last_key_log.size() > 8:
		last_key_log.pop_back()

func _on_joy_changed(id: int, connected: bool) -> void:
	if connected:
		controller_connected.emit(Input.get_joy_name(id))
	else:
		controller_disconnected.emit("Controller")
		# Do not leave actions stuck down after a disconnect.
		for a in InputMap.get_actions():
			Input.action_release(a)
		if Input.get_connected_joypads().is_empty():
			device = Device.REMOTE
			device_changed.emit(device)

func using_remote() -> bool:
	return device == Device.REMOTE

func move_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back", DEADZONE)

func camera_vector() -> Vector2:
	return Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down", DEADZONE)

func rumble(weak: float, strong: float, time: float) -> void:
	if device == Device.GAMEPAD and SettingsManager.get_value("vibration"):
		vibrate(last_joy, weak, strong, time)

## Shakes one controller; phones buzz.
func vibrate(pad: int, weak: float, strong: float, time: float) -> void:
	if PhoneServer.is_phone(pad):
		PhoneServer.buzz(pad, time)
	else:
		Input.start_joy_vibration(pad, weak, strong, time)

## Every controller that can play now, phones included.
func pads() -> Array:
	var all := Input.get_connected_joypads() as Array
	return all + PhoneServer.pads()

## Short label for on-screen prompts.
func prompt(action: String) -> String:
	if using_remote():
		return {"jump": "OK", "spin": "OK in the air", "pause": "BACK", "ui_accept": "OK"}.get(action, action)
	var swap: bool = SettingsManager.get_value("swap_jump_spin")
	return {"jump": "X" if swap else "A", "spin": "A" if swap else "X", "pause": "START", "ui_accept": "A"}.get(action, action)
