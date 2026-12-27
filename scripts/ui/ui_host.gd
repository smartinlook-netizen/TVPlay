class_name UIHost
extends Control
## Page stack shared by the main menu and the in-game menus. Owns focus
## (always one visible focused control, restored on return) and Back.

## Back was pressed on the bottom page.
signal root_back
signal page_changed(page: UIPage)

## One Android Back press can arrive both as KEY_BACK and as a go-back request.
const BACK_DEDUPE_MS := 300

var stack: Array[UIPage] = []
var _restore: Array = []      # focus owner to restore, one per pushed page
var _last_back_ms := -10000
var _last_back_source := ""
var _stick := Vector2i.ZERO
var _stick_wait := 0.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()

func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus_changed)

func is_open() -> bool:
	return not stack.is_empty()

func top() -> UIPage:
	return stack.back() if is_open() else null

func push(page: UIPage) -> void:
	var owner := get_viewport().gui_get_focus_owner()
	_restore.append(owner if owner != null and is_ancestor_of(owner) else null)
	stack.append(page)
	add_child(page)
	_apply_visibility()
	_grab(page.first_focus)
	page_changed.emit(page)

func pop() -> void:
	if stack.is_empty():
		return
	var page: UIPage = stack.pop_back()
	var back_to: Variant = _restore.pop_back()
	remove_child(page)
	page.queue_free()
	_apply_visibility()
	if is_open():
		if is_instance_valid(back_to) and back_to.is_inside_tree():
			_grab(back_to)
		else:
			_grab(top().first_focus)
		page_changed.emit(top())

func clear() -> void:
	while is_open():
		pop()
	var owner := get_viewport().gui_get_focus_owner()
	if owner:
		owner.release_focus()

func _apply_visibility() -> void:
	var show_below := true
	for i in range(stack.size() - 1, -1, -1):
		var p := stack[i]
		p.visible = show_below
		p.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if p == top() else Control.FOCUS_BEHAVIOR_DISABLED
		show_below = show_below and p.overlay

func _grab(c: Control) -> void:
	if c != null and c.is_inside_tree():
		c.set_block_signals(false)
		_silent = true
		c.grab_focus()
		_silent = false

var _silent := false

func _on_focus_changed(c: Control) -> void:
	if not _silent and is_ancestor_of(c):
		AudioManager.play("ui_move")

## Handles one Back press. `source` is "event" or "system".
func back(source := "event") -> void:
	var now := Time.get_ticks_msec()
	if source != _last_back_source and now - _last_back_ms < BACK_DEDUPE_MS:
		return
	_last_back_source = source
	_last_back_ms = now
	if not is_open():
		root_back.emit()
		return
	AudioManager.play("ui_back")
	if top().back_handler.is_valid() and top().back_handler.call():
		return
	if stack.size() > 1:
		pop()
	else:
		root_back.emit()

func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		back("event")

# Analog stick: one focus step per push, with key-like repeat.
func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventJoypadMotion:
		return
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	InputManager.device = InputManager.Device.GAMEPAD
	InputManager.last_joy = event.device
	get_viewport().set_input_as_handled()
	var v: float = event.axis_value
	var i := 0 if event.axis == JOY_AXIS_LEFT_X else 1
	var dir := _stick
	if absf(v) > 0.6:
		dir[i] = int(signf(v))
	elif absf(v) < 0.35:
		dir[i] = 0
	if dir != _stick:
		var pushed := dir[i] != 0 and dir[i] != _stick[i]
		_stick = dir
		if pushed:
			_stick_wait = 0.45
			_step(Vector2i(dir.x, 0) if i == 0 else Vector2i(0, dir.y))

func _process(dt: float) -> void:
	if not is_open():
		_stick = Vector2i.ZERO
		return
	if _stick != Vector2i.ZERO:
		_stick_wait -= dt
		if _stick_wait <= 0.0:
			_stick_wait = 0.18
			_step(Vector2i(0, _stick.y) if _stick.y != 0 else _stick)
	# Never leave the player without a focused control.
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not top().is_ancestor_of(owner):
		_grab(top().first_focus)

func _step(d: Vector2i) -> void:
	var c := get_viewport().gui_get_focus_owner()
	if c == null:
		return
	if d.x != 0 and c is UISettingRow:
		c.step(d.x)
		return
	var side := SIDE_LEFT if d.x < 0 else (SIDE_RIGHT if d.x > 0 else (SIDE_TOP if d.y < 0 else SIDE_BOTTOM))
	var n := c.find_valid_focus_neighbor(side)
	if n:
		n.grab_focus()
