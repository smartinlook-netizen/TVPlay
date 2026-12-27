class_name UIHud
extends Control
## In-level heads-up display.

var hearts: Array[UIIcon] = []
var relic_icons: Array[UIIcon] = []
var lives_label: Label
var tokens_label: Label
var crates_label: Label
var name_label: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()
	var safe := Control.new()
	safe.anchor_left = 0.05
	safe.anchor_top = 0.05
	safe.anchor_right = 0.95
	safe.anchor_bottom = 0.95
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)

	var left := UITheme.vbox(6)
	var hr := UITheme.hbox(6)
	for i in GameManager.MAX_HEALTH:
		var h := UIIcon.make("heart", 52)
		hearts.append(h)
		hr.add_child(h)
	left.add_child(hr)
	var lr := UITheme.hbox(8)
	lr.add_child(UIIcon.make("life", 52))
	lives_label = _number()
	lr.add_child(lives_label)
	left.add_child(lr)
	safe.add_child(left)

	var mid := UITheme.vbox(2)
	mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	name_label = UITheme.title("", 28, UITheme.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(name_label)
	var rr := UITheme.hbox(10)
	rr.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var r := UIIcon.make("relic", 46, false)
		relic_icons.append(r)
		rr.add_child(r)
	mid.add_child(rr)
	safe.add_child(mid)

	var right := UITheme.vbox(6)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tokens_label = _number()
	crates_label = _number()
	for e in [["token", tokens_label], ["crate", crates_label]]:
		var h := UITheme.hbox(10)
		h.alignment = BoxContainer.ALIGNMENT_END
		h.add_child(e[1])
		h.add_child(UIIcon.make(e[0], 52))
		right.add_child(h)
	safe.add_child(right)

func _number() -> Label:
	return UITheme.title("0", 36, UITheme.WHITE)

func _ready() -> void:
	GameManager.stats_changed.connect(refresh)
	GameManager.health_changed.connect(_on_value)
	GameManager.lives_changed.connect(_on_value)
	refresh()
	refresh.call_deferred()

func _on_value(_v: int) -> void:
	refresh()

func refresh() -> void:
	for i in hearts.size():
		hearts[i].filled = i < GameManager.health
	lives_label.text = "x %d" % maxi(GameManager.lives, 0)
	tokens_label.text = "%d / %d" % [GameManager.tokens, GameManager.tokens_total]
	crates_label.text = "%d / %d" % [GameManager.crates, GameManager.crates_total]
	var info: Dictionary = LevelManager.info(GameManager.level_id)
	name_label.text = info.get("name", GameManager.level_id.capitalize())
	for i in 3:
		relic_icons[i].visible = info.get("relics", true)
		relic_icons[i].filled = GameManager.relics.has(i)
