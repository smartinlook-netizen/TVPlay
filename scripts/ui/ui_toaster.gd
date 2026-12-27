class_name UIToaster
extends Control
## Queued short messages near the bottom of the screen; also reports pads.

const SHOW_TIME := 2.8

var _panel: PanelContainer
var _label: Label
var _icon: UIIcon
var _queue: Array = []
var _left := 0.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()
	var cc := CenterContainer.new()
	cc.anchor_left = 0.05
	cc.anchor_right = 0.95
	cc.anchor_top = 0.82
	cc.anchor_bottom = 0.94
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var h := UITheme.hbox(14)
	_icon = UIIcon.make("pad", 44)
	h.add_child(_icon)
	_label = UITheme.label("", 28, UITheme.WHITE, true)
	h.add_child(_label)
	_panel = UITheme.panel(h)
	_panel.visible = false
	cc.add_child(_panel)

func _ready() -> void:
	InputManager.controller_connected.connect(_on_connected)
	InputManager.controller_disconnected.connect(_on_disconnected)

func text() -> String:
	return _label.text if _panel.visible else ""

func show_message(msg: String, pad := false) -> void:
	if _panel.visible and _label.text == msg:
		_left = SHOW_TIME
		return
	_queue.append([msg, pad])
	if _queue.size() > 3:
		_queue.pop_front()
	if pad or not _panel.visible:
		_left = 0.0
		_next()

## Drops game messages (not controller notices) when a menu covers the game.
func dismiss_messages() -> void:
	if _panel.visible and not _icon.visible:
		_queue.clear()
		_panel.visible = false

func _next() -> void:
	if _queue.is_empty():
		_panel.visible = false
		return
	var e: Array = _queue.pop_front()
	_label.text = e[0]
	_icon.visible = e[1]
	# Wrap long sign-post messages instead of running off screen.
	var long: bool = e[0].length() > 60
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = 900.0 if long else 0.0
	_panel.visible = true
	_panel.reset_size()
	_left = SHOW_TIME

func _process(dt: float) -> void:
	if _panel.visible:
		_left -= dt
		if _left <= 0.0:
			_next()

func _on_connected(pad_name: String) -> void:
	show_message("Controller connected: %s" % (pad_name if pad_name != "" else "Gamepad"), true)

func _on_disconnected(_name: String) -> void:
	show_message("Controller disconnected", true)
