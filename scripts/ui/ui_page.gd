class_name UIPage
extends Control
## One screen in a UIHost stack. `body` is inset by the 5% TV safe margin.

var body: Control
var first_focus: Control
## Overlay pages (dialogs) leave the page underneath visible.
var overlay := false
## Optional: return true if the page handled Back itself.
var back_handler := Callable()

func _init(dim := 0.0) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim > 0.0:
		var r := ColorRect.new()
		r.color = Color(0.03, 0.06, 0.15, dim)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	body = Control.new()
	body.anchor_left = 0.05
	body.anchor_top = 0.05
	body.anchor_right = 0.95
	body.anchor_bottom = 0.95
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)

## Centres `c` in the safe area.
func center(c: Control) -> Control:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	body.add_child(cc)
	return c

## Fills the safe area with `c`.
func fill(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(c)
	return c
