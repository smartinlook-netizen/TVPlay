class_name UISettingRow
extends Button
## A setting line: Left/Right change the value, OK cycles forward.

var key := ""
var options: Array = []          # stored values
var labels: Array = []           # shown text per value
var wrap_on_ok := true
var hint := ""
var _value: Label

static func make(k: String, title: String, values: Array, names: Array, help := "") -> UISettingRow:
	var r := UISettingRow.new()
	r.key = k
	r.options = values
	r.labels = names
	r.hint = help
	r.text = title
	r.alignment = HORIZONTAL_ALIGNMENT_LEFT
	r.focus_mode = Control.FOCUS_ALL
	r.custom_minimum_size = Vector2(720, 40)
	r.add_theme_font_size_override("font_size", 24)
	r._value = UITheme.label("", 24, UITheme.WHITE, true)
	r._value.set_anchors_preset(Control.PRESET_FULL_RECT)
	r._value.offset_right = -18
	r._value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r._value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(r._value)
	r.focus_entered.connect(r.refresh)
	r.focus_exited.connect(r.refresh)
	r.pressed.connect(r._on_pressed)
	r.refresh()
	return r

func index() -> int:
	var v: Variant = SettingsManager.get_value(key)
	var best := 0
	for i in options.size():
		if typeof(options[i]) == TYPE_FLOAT:
			if absf(options[i] - float(v)) < absf(options[best] - float(v)):
				best = i
		elif options[i] == v:
			best = i
	return best

func value_text() -> String:
	return _value.text

func refresh() -> void:
	var i := index()
	var left := "<  " if i > 0 else "    "
	var right := "  >" if i < options.size() - 1 else "    "
	_value.text = left + str(labels[i]) + right
	_value.add_theme_color_override("font_color", UITheme.DARK_TEXT if has_focus() else UITheme.TEAL)

func step(dir: int, wrap := false) -> void:
	var n := options.size()
	var i := index() + dir
	i = posmod(i, n) if wrap else clampi(i, 0, n - 1)
	if i == index():
		return
	SettingsManager.set_value(key, options[i])
	refresh()
	AudioManager.play("ui_move")
	if key == "vibration" and options[i]:
		InputManager.rumble(0.5, 0.5, 0.3)

func _on_pressed() -> void:
	AudioManager.play("ui_select")
	step(1, wrap_on_ok)

func _gui_input(event: InputEvent) -> void:
	for d in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(d[0], true):
			step(d[1])
			accept_event()
