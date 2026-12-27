extends "res://scripts/levels/level_w1_common.gd"
## World 1-1, Jungle Awakening: run, jump, spin, crates and beetles.

func _init() -> void:
	level_id = "w1l1"
	theme_name = "jungle"
	spawn = Vector3(0, 0.1, 2)
	kill_y = -7.5

func build() -> void:
	landscape(8.0, -225.0, ["tree", "palm", "tree", "palm", "bush", "tree"])
	_meadow()
	_clearing_of_crates()
	_side_stone()
	_big_clearing()
	_bridge_and_climb()
	_crate_grove()
	_last_stretch()

## Safe start: walking, tokens, the first tiny gap.
func _meadow() -> void:
	isle(0, 8, -24, 0, 9)
	fringe(0, 8, -24, 0, 9)
	sign_post(Vector3(-3.4, 0, -5), "Follow the Sun Tokens!")
	token_line(Vector3(0, 0, -4), Vector3(0, 0, -16), 7)
	sign_post(Vector3(3.4, 0, -18), "Press {jump} to jump the gap")
	token_arc(Vector3(0, 0, -23), Vector3(0, 0, -28), 1.6, 5)
	deco("palm", Vector3(-6.5, -1.5, 3), 1.2)
	deco("palm", Vector3(6.5, -1.5, -10), 1.1)

## Spin is taught with harmless crates, then the first beetle.
func _clearing_of_crates() -> void:
	isle(0, -26.5, -50, 0, 9)
	fringe(0, -26.5, -50, 0, 9)
	sign_post(Vector3(-3.4, 0, -29), "Press {spin} to spin. It breaks crates!")
	crate(Vector3(-1.2, 0, -34))
	crate(Vector3(0, 0, -34), "token")
	crate(Vector3(1.2, 0, -34))
	beetle(Vector3(-3, 0, -43), Vector3(3, 0, -43))
	sign_post(Vector3(3.4, 0, -39), "Spin into beetles, or stomp them")
	token_line(Vector3(0, 0, -45), Vector3(0, 0, -49), 3)
	# A step up.
	isle(0, -50, -66, 1.2, 9)
	fringe(0, -50, -66, 1.2, 9)
	token_arc(Vector3(0, 0, -47.5), Vector3(0, 1.2, -52.5), 1.5, 4)
	crate_stack(Vector3(-2.8, 1.2, -56), 2)
	crate_stack(Vector3(2.8, 1.2, -56), 2)
	token_line(Vector3(0, 1.2, -55), Vector3(0, 1.2, -59), 3)
	checkpoint(Vector3(0, 1.2, -62))
	arch(-65, 1.2)

## Relic 0: a sideways hop to a stone outcrop.
func _side_stone() -> void:
	isle(0, -69, -84, 1.2, 8)
	fringe(0, -69, -84, 1.2, 8)
	token_arc(Vector3(0, 1.2, -65), Vector3(0, 1.2, -70), 1.6, 4)
	beetle(Vector3(-2.5, 1.2, -80), Vector3(2.5, 1.2, -80))
	ledge(Vector3(8.2, 1.2, -75), 4, 4)
	token_arc(Vector3(3.4, 1.2, -75), Vector3(7.2, 1.2, -75), 1.5, 4)
	relic(0, Vector3(8.8, 1.2, -75))
	crate(Vector3(-2.8, 1.2, -73), "token")
	crate(Vector3(-2.8, 1.2, -76))
	# Stepping stones.
	ledge(Vector3(0, 1.0, -88.75), 4.5, 4.5, "ground")
	ledge(Vector3(0, 0.6, -95.75), 4.5, 4.5, "ground")
	token(Vector3(0, 1.0, -88.75))
	token(Vector3(0, 0.6, -95.75))
	token_arc(Vector3(0, 1.0, -90.5), Vector3(0, 0.6, -94), 1.4, 3)
	waterfall(-13.0, -92, 3.0)

## Open clearing: two beetles, the bounce shroom and relic 1 up on a rock.
func _big_clearing() -> void:
	isle(0, -100.5, -130, 0, 12)
	fringe(0, -100.5, -130, 0, 12)
	checkpoint(Vector3(0, 0, -103))
	beetle(Vector3(-4, 0, -109), Vector3(1, 0, -109))
	beetle(Vector3(4, 0, -115), Vector3(-1, 0, -115))
	crate(Vector3(-4.2, 0, -105))
	crate(Vector3(-4.2, 0, -106.2), "token")
	crate_stack(Vector3(-4.2, 0, -120), 2)
	crate(Vector3(4.2, 0, -108), "bounce")
	token_line(Vector3(4.2, 2.6, -108), Vector3(4.2, 4.1, -108), 3)
	sign_post(Vector3(-4.2, 0, -116), "Pink mushrooms bounce you high!")
	bounce_pad(Vector3(3.6, 0, -121))
	ledge(Vector3(9.2, 3.4, -121), 4.5, 4.5, "ground")
	token_arc(Vector3(4.2, 2.6, -121), Vector3(8.2, 3.4, -121), 1.6, 4)
	relic(1, Vector3(9.8, 3.4, -121))
	token_line(Vector3(0, 0, -106), Vector3(0, 0, -126), 8)
	idol(Vector3(-15, -2, -124), 1.1, 0.5)
	arch(-129)

func _bridge_and_climb() -> void:
	bridge(0, -130, -146, 0, 5)
	beetle(Vector3(0, 0, -135), Vector3(0, 0, -142))
	token_line(Vector3(0, 0, -132), Vector3(0, 0, -144), 6)
	isle(0, -148.5, -156, 1.0, 6)
	token_arc(Vector3(0, 0, -145), Vector3(0, 1.0, -150), 1.6, 4)
	crate(Vector3(2.2, 1.0, -152))
	crate(Vector3(-2.2, 1.0, -152))
	isle(0, -159, -166, 2.0, 6)
	token_arc(Vector3(0, 1.0, -155), Vector3(0, 2.0, -160), 1.6, 4)
	beetle(Vector3(-2, 2.0, -163), Vector3(2, 2.0, -163))

## Relic 2 hides in a leafy nook behind a wall of crates.
func _crate_grove() -> void:
	isle(0, -168.5, -190, 1.0, 10)
	fringe(0, -168.5, -190, 1.0, 10)
	checkpoint(Vector3(0, 1.0, -171.5))
	isle(-9.0, -176, -185, 1.0, 8)
	for z in [-179.0, -180.1, -181.2]:
		crate_stack(Vector3(-5.2, 1.0, z), 2, "token" if z == -180.1 else "wood")
	for z in [-177.0, -183.5]:
		deco("bush", Vector3(-5.2, 1.0, z), 1.2)
		deco("bush", Vector3(-6.4, 1.0, z), 1.0)
	deco("tree", Vector3(-13.6, 1.0, -181), 1.2)
	deco("palm", Vector3(-12.0, 1.0, -185), 1.0)
	deco("mushroom", Vector3(-11.8, 1.0, -177.5), 1.3)
	relic(2, Vector3(-10.5, 1.0, -180))
	token_line(Vector3(-7, 1.0, -180), Vector3(-9, 1.0, -180), 2)
	crate(Vector3(3.6, 1.0, -176))
	crate(Vector3(3.6, 1.0, -177.2), "life")
	crate(Vector3(3.6, 1.0, -178.4))
	beetle(Vector3(-2, 1.0, -186), Vector3(3, 1.0, -186))
	token_line(Vector3(0, 1.0, -175), Vector3(0, 1.0, -183), 5)

## Everything once more on the way to the portal.
func _last_stretch() -> void:
	ledge(Vector3(0, 1.0, -195), 5, 5, "ground")
	token_arc(Vector3(0, 1.0, -189), Vector3(0, 1.0, -194), 1.6, 4)
	crate(Vector3(1.8, 1.0, -195))
	bridge(0, -200.5, -208, 1.0, 4.5)
	token_arc(Vector3(0, 1.0, -197), Vector3(0, 1.0, -202), 1.6, 4)
	beetle(Vector3(-1.4, 1.0, -205), Vector3(1.4, 1.0, -205))
	isle(0, -210.5, -228, 1.0, 10)
	fringe(0, -210.5, -228, 1.0, 10)
	for x in [-3.6, 3.6]:
		crate(Vector3(x, 1.0, -214), "token")
		deco("pillar", Vector3(x * 1.25, 1.0, -222), 1.0, 0.0)
	token_line(Vector3(0, 1.0, -212), Vector3(0, 1.0, -218), 4)
	idol(Vector3(0, -1.0, -238), 1.3)
	finish(Vector3(0, 1.0, -223))
