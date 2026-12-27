class_name QrCard
extends PanelContainer
## White card with the QR code that turns a phone into a controller.

var _status: Label

## Tells apart "the phone cannot reach the TV" from "the browser is the problem".
func _show_note() -> void:
	_status.text = PhoneServer.note if PhoneServer.note != "" else "Čakám na mobil"

static func make(size_px: float, caption := "Hraj mobilom") -> QrCard:
	var c := QrCard.new()
	var s := UITheme.box(Color.WHITE, Color.TRANSPARENT, 0, 20, 0.0)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	c.add_theme_stylebox_override("panel", s)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	c.add_child(v)
	if not PhoneServer.start():
		v.add_child(_line("Televízor nie je na Wi-Fi.\nPripoj ho a skús to znova.", Brand.TEXT_BOLD, 22))
		return c
	v.add_child(_line(caption, Brand.DISPLAY, 24))
	var t := TextureRect.new()
	t.texture = QrCode.texture(PhoneServer.url())
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(size_px, size_px)
	v.add_child(t)
	v.add_child(_line("http://%s   kód %s" % [PhoneServer.short_url(), PhoneServer.code], Brand.TEXT_BOLD, 18))
	c._status = _line("", Brand.TEXT_BOLD, 16)
	v.add_child(c._status)
	c._show_note()
	PhoneServer.noted.connect(c._show_note)
	return c

static func _line(t: String, font: String, size: int) -> Label:
	var l := Brand.label(t, font, size, Brand.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
