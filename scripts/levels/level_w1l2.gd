extends "res://scripts/levels/level_w1_common.gd"
## World 1-2, Broken Bridges: gaps, moving and crumbling platforms, spit blooms, TNT.

func _init() -> void:
	level_id = "w1l2"
	theme_name = "jungle"
	spawn = Vector3(0, 0.1, 2)
	kill_y = -7.5

func build() -> void:
	landscape(8.0, -265.0, ["palm", "palm", "tree", "bush", "palm", "tree"])
	_old_bridge()
	_first_bloom()
	_ferry()
	_powder_island()
	_crumbling_steps()
	_side_ferries()
	_high_bridge()
	_lower_ledge()
	_final_crossing()

## Safe introduction to gaps: short ones on a wide bridge.
func _old_bridge() -> void:
	isle(0, 8, -14, 0, 9)
	fringe(0, 8, -14, 0, 9)
	sign_post(Vector3(-3.4, 0, -4), "The old bridges are broken. Jump with {jump}!")
	arch(-12)
	token_line(Vector3(0, 0, -5), Vector3(0, 0, -11), 4)
	bridge(0, -14, -24, 0, 5)
	bridge(0, -26, -34, 0, 5)
	bridge(0, -37, -46, 0, 5)
	token_arc(Vector3(0, 0, -23), Vector3(0, 0, -27), 1.5, 4)
	token_arc(Vector3(0, 0, -33), Vector3(0, 0, -38), 1.6, 4)
	crate(Vector3(1.6, 0, -20))
	crate(Vector3(-1.6, 0, -30), "token")
	beetle(Vector3(-1.5, 0, -41), Vector3(1.5, 0, -41))
	waterfall(13.0, -30, 4.0)

## A spit bloom to learn, and relic 0 over a crumbling stone.
func _first_bloom() -> void:
	isle(0, -46, -62, 0, 10)
	fringe(0, -46, -62, 0, 10)
	checkpoint(Vector3(0, 0, -48.5))
	spitter(Vector3(3.6, 0, -59))
	sign_post(Vector3(-3.6, 0, -51), "Blooms swell before they spit. Spin the seed!")
	crate_stack(Vector3(3.8, 0, -51), 2)
	falling_platform(Vector3(-7.6, 0, -54), Vector2(3, 3.5))
	ledge(Vector3(-12.2, 0, -54), 4, 4)
	token_arc(Vector3(-4.4, 0, -54), Vector3(-10.8, 0, -54), 2.0, 5)
	relic(0, Vector3(-12.8, 0, -54))
	token_line(Vector3(0, 0, -52), Vector3(0, 0, -60), 5)

## First moving platform: wide, slow, straight ahead.
func _ferry() -> void:
	moving_platform(Vector3(0, 0, -65.75), Vector3(0, 0, -76.25), Vector2(3.6, 3.6), 3.0)
	sign_post(Vector3(3.6, 0, -60.5), "Wait for the raft, then hop on")
	token_line(Vector3(0, 1.0, -68), Vector3(0, 1.0, -74), 4)

## TNT is introduced with plenty of room.
func _powder_island() -> void:
	isle(0, -80, -98, 0, 12)
	fringe(0, -80, -98, 0, 12)
	sign_post(Vector3(-4.2, 0, -82), "Stomp TNT, then run away!")
	crate(Vector3(3.6, 0, -89), "tnt")
	crate(Vector3(4.8, 0, -89))
	crate(Vector3(3.6, 0, -90.2))
	crate(Vector3(4.8, 0, -90.2), "token")
	crate(Vector3(3.6, 0, -87.8))
	beetle(Vector3(-4, 0, -92), Vector3(1, 0, -92))
	token_line(Vector3(0, 0, -83), Vector3(0, 0, -96), 7)
	idol(Vector3(-16, -2, -94), 1.0, 0.6)

## Crumbling stones: keep moving.
func _crumbling_steps() -> void:
	sign_post(Vector3(3.8, 0, -96), "Cracked stones fall. Keep hopping!")
	for z in [-102.5, -108.0, -113.5]:
		falling_platform(Vector3(0, 0, z), Vector2(3.4, 3.2))
		token(Vector3(0, 0.3, z))
	isle(0, -117.5, -134, 0, 9)
	fringe(0, -117.5, -134, 0, 9)
	checkpoint(Vector3(0, 0, -120.5))
	spitter(Vector3(-3.2, 0, -131))
	beetle(Vector3(-0.5, 0, -127), Vector3(3, 0, -127))
	crate(Vector3(3.2, 0, -123))
	crate(Vector3(3.2, 0, -124.2), "token")
	token_line(Vector3(0, 0, -122), Vector3(0, 0, -132), 5)
	arch(-133)

## Two sliding rafts; both rest in the middle together. Relic 1 beside the first.
func _side_ferries() -> void:
	moving_platform(Vector3(0, 0, -138), Vector3(6, 0, -138), Vector2(3.6, 3.6), 2.6)
	moving_platform(Vector3(0, 0, -145), Vector3(-6, 0, -145), Vector2(3.6, 3.6), 2.6)
	ledge(Vector3(11.0, 0, -138), 4, 4)
	relic(1, Vector3(11.4, 0, -138))
	token_line(Vector3(3, 0.6, -138), Vector3(6, 0.6, -138), 3)
	token(Vector3(0, 0.3, -141.5))
	isle(0, -149.5, -166, 0, 11)
	fringe(0, -149.5, -166, 0, 11)
	checkpoint(Vector3(0, 0, -152))
	crate(Vector3(-3.8, 0, -156), "bounce")
	token_line(Vector3(-3.8, 2.6, -156), Vector3(-3.8, 4.4, -156), 3)
	crate(Vector3(-3.8, 0, -159), "life")
	beetle(Vector3(-3, 0, -161), Vector3(2, 0, -161))
	spitter(Vector3(4.2, 0, -163))
	token_line(Vector3(0, 0, -155), Vector3(0, 0, -163), 5)
	waterfall(-13.0, -158, 5.0)

## Bridge pieces at different heights, under fire from a bloom on a pillar.
func _high_bridge() -> void:
	bridge(0, -168.5, -176, 0.8, 4.5)
	bridge(0, -178.5, -186, 1.6, 4.5)
	bridge(0, -189, -196, 0.8, 4.5)
	token_arc(Vector3(0, 0, -165), Vector3(0, 0.8, -170), 1.5, 4)
	token_arc(Vector3(0, 0.8, -175), Vector3(0, 1.6, -180), 1.5, 4)
	token_arc(Vector3(0, 1.6, -185), Vector3(0, 0.8, -190), 1.5, 4)
	ledge(Vector3(-6.5, 1.0, -182), 3, 3)
	spitter(Vector3(-6.5, 1.0, -182))
	crate(Vector3(1.4, 0.8, -172))
	crate(Vector3(-1.4, 1.6, -182), "token")
	beetle(Vector3(0, 0.8, -191), Vector3(0, 0.8, -195))

## Relic 2 waits on a ledge below; the mushroom brings you back up.
func _lower_ledge() -> void:
	isle(0, -198.5, -215, 0, 9)
	fringe(0, -198.5, -215, 0, 9)
	checkpoint(Vector3(0, 0, -201.5))
	sign_post(Vector3(-3.4, 0, -204), "Something shines below...")
	ledge(Vector3(8.0, -2.6, -208), 6, 6, "ground")
	bounce_pad(Vector3(6.2, -2.6, -208))
	relic(2, Vector3(9.6, -2.6, -208))
	token_line(Vector3(5.6, -2.6, -206), Vector3(9.6, -2.6, -206), 3)
	crate(Vector3(-3.4, 0, -208), "tnt")
	crate(Vector3(-3.4, 0, -209.2))
	crate(Vector3(-3.4, 0, -210.4))
	token_line(Vector3(0, 0, -204), Vector3(0, 0, -213), 5)

func _final_crossing() -> void:
	falling_platform(Vector3(0, 0, -219.5), Vector2(3.4, 3.4))
	token(Vector3(0, 0.3, -219.5))
	# Solid rest stone: the raft can be awaited safely.
	ledge(Vector3(0, 0, -225), 4, 4)
	moving_platform(Vector3(0, 0, -230.75), Vector3(0, 0, -236.25), Vector2(3.6, 3.6), 2.6)
	token_line(Vector3(0, 1.0, -232), Vector3(0, 1.0, -235), 3)
	isle(0, -240, -260, 0, 10)
	fringe(0, -240, -260, 0, 10)
	crate(Vector3(-3.6, 0, -244), "token")
	crate(Vector3(3.6, 0, -244))
	token_line(Vector3(0, 0, -242), Vector3(0, 0, -249), 4)
	arch(-251)
	idol(Vector3(0, -2.0, -270), 1.3)
	finish(Vector3(0, 0, -255))
