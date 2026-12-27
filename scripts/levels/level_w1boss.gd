extends "res://scripts/levels/level_w1_common.gd"
## World 1 boss, The Guardian: a short approach, a checkpoint, then the arena.

const ARENA := Vector3(0, 0, -52)
const RADIUS := 12.0

func _init() -> void:
	level_id = "w1boss"
	theme_name = "ruins"
	spawn = Vector3(0, 0.1, 2)
	kill_y = -7.5
	music_override = "boss"

func build() -> void:
	landscape(8.0, -90.0, ["pillar", "tree", "broken_pillar", "tree"])
	isle(0, 8, -14, 0, 8, "stone")
	fringe(0, 8, -14, 0, 8, ["fern", "rock", "bush"])
	sign_post(Vector3(-3.0, 0, -5), "The Guardian sleeps ahead. Spin its glowing core!")
	arch(-9)
	token_line(Vector3(0, 0, -3), Vector3(0, 0, -11), 5)
	bridge(0, -16.5, -26, 0, 5)
	token_arc(Vector3(0, 0, -13), Vector3(0, 0, -18), 1.6, 4)
	token_line(Vector3(0, 0, -20), Vector3(0, 0, -25), 3)
	isle(0, -26, -38, 0, 9, "stone")
	crate(Vector3(-3.2, 0, -28))
	crate(Vector3(-3.2, 0, -29.2), "token")
	crate(Vector3(3.2, 0, -28))
	crate(Vector3(3.2, 0, -29.2), "life")
	crate_stack(Vector3(-3.2, 0, -33), 2)
	checkpoint(Vector3(0, 0, -34))
	_arena()
	guardian(ARENA, RADIUS)

func _arena() -> void:
	isle(0, -38, -67, 0, 28, "stone")
	# Floor rings mark the fighting circle.
	var k := MeshKit.new()
	for i in 48:
		var a := TAU * i / 48.0
		k.box(Vector3(sin(a) * RADIUS, 0.015, cos(a) * RADIUS), Vector3(1.2, 0.03, 0.35), Color("e8a21a"), Vector3(0, rad_to_deg(a), 0))
	for i in 24:
		var a := TAU * i / 24.0
		k.box(Vector3(sin(a) * 4.0, 0.012, cos(a) * 4.0), Vector3(0.9, 0.024, 0.25), theme.leaf, Vector3(0, rad_to_deg(a), 0))
	var mi := k.instance()
	mi.position = ARENA
	add_child(mi)
	# Columns only at the sides and back, never between camera and player.
	for z in [-42.0, -50.0, -58.0, -65.0]:
		for x in [-13.0, 13.0]:
			deco("pillar" if z < -45.0 else "broken_pillar", Vector3(x, 0, z), 1.2, 0.0)
	for x in [-8.0, 8.0]:
		deco("pillar", Vector3(x, 0, -66), 1.4, 0.0)
	for x in [-13.0, -9.0, 9.0, 13.0]:
		deco("bush", Vector3(x, 0, -39.2), 0.9)
	idol(Vector3(-12, -1.0, -78), 1.3, 0.35)
	idol(Vector3(12, -1.0, -78), 1.3, -0.35)
	arch(-70, -1.0)
	waterfall(17.0, -56, 5.0)
	waterfall(-17.0, -56, 5.0)
