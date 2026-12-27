extends CaveKit
## World 2-2, "Underground Machinery": crushers, platform chains, rotators,
## shell crabs and great turning gears.

func _init() -> void:
	super()
	level_id = "w2l2"
	spawn = Vector3(0, 0.1, 2)

func build() -> void:
	# 1. Entrance: meet the shell crab.
	slab(8, -20, 0)
	sign_post(Vector3(-2.6, 0, -7), "Crabs shrug off spins. Jump on them!")
	crab(Vector3(-2.5, 0, -14), Vector3(2.5, 0, -14))
	token_line(Vector3(0, 0, -4), Vector3(0, 0, -11), 4)
	crate(Vector3(3, 0, -6))
	crate_stack(Vector3(-3, 0, -17), 2)
	crate(Vector3(3, 0, -17), "token")
	gear(Vector3(-11, 2, -16), 4.0, 0.35)
	gear(Vector3(-13.5, 7.5, -17), 2.4, -0.6)
	gear(Vector3(11, 1, -24), 3.0, -0.45)

	# 2. Stamping hall: two presses, safe to wait between them.
	token_arc(Vector3(0, 0.4, -19), Vector3(0, 0.4, -26), 2.4, 4)
	slab(-25, -50, 0, 3.4)
	refs.p1 = press(Vector3(0, 0, -32), 0.0)
	refs.p2 = press(Vector3(0, 0, -42), 2.3)
	token_line(Vector3(0, 0, -36), Vector3(0, 0, -38), 2)
	token_line(Vector3(0, 0, -46), Vector3(0, 0, -48), 2)

	# 3. Checkpoint, then a chain of two forward shuttles.
	slab(-50, -62, 0, 10)
	checkpoint(Vector3(0, 0, -53))
	crate(Vector3(-4, 0, -57))
	crate(Vector3(4, 0, -57), "token")
	refs.m1 = shuttle(Vector3(0, 0, -66.5), Vector3(0, 0, -78), Vector2(3.5, 3.5), 3.0)
	refs.m2 = shuttle(Vector3(0, 0, -94), Vector3(0, 0, -82.5), Vector2(3.5, 3.5), 3.0)
	token_line(Vector3(0, 0, -68), Vector3(0, 0, -76), 4)
	token_line(Vector3(0, 0, -84), Vector3(0, 0, -92), 4)
	gear(Vector3(-9, -1, -72), 3.5, 0.5)
	gear(Vector3(9, 0, -88), 3.5, -0.5)

	# 4. Gear gallery: rotating bar, and amber steps to the first Sunstone.
	slab(-98, -118, 1.5, 12)
	rotator(Vector3(-4.5, 1.5, -108), 4.6, 75.0)
	token_line(Vector3(0, 1.5, -101), Vector3(0, 1.5, -115), 6)
	crate(Vector3(4.5, 1.5, -102))
	crate(Vector3(4.5, 1.5, -103.3))
	ledge(Vector3(9.5, 4, -113), 3.5, 3.5, AMBER)
	ledge(Vector3(14.5, 6.5, -113), 4.5, 4.5, AMBER)
	relic(0, Vector3(15.2, 6.5, -113))
	token_line(Vector3(9.5, 4, -113), Vector3(12, 5.8, -113), 3)
	crate(Vector3(14.5, 6.5, -114.7), "life")

	# 5. Crossing shuttles: they meet in the middle.
	refs.m3 = shuttle(Vector3(-4, 1.5, -123), Vector3(4, 1.5, -123), Vector2(4.5, 4), 2.5)
	refs.m4 = shuttle(Vector3(4, 1.5, -130), Vector3(-4, 1.5, -130), Vector2(4.5, 4), 2.5)
	token_line(Vector3(0, 1.9, -123), Vector3(0, 1.9, -130), 3)

	# 6. Checkpoint; crumbling bridge on the left hides the second Sunstone.
	slab(-135, -148, 1.5)
	checkpoint(Vector3(0, 1.5, -138))
	falling_platform(Vector3(-7.5, 1.5, -144), Vector2(3.2, 3.2))
	falling_platform(Vector3(-12, 1.5, -144), Vector2(3.2, 3.2))
	ledge(Vector3(-17, 1.5, -144), 5, 5, AMBER)
	relic(1, Vector3(-18, 1.5, -144))
	token_line(Vector3(-7.5, 1.5, -144), Vector3(-12, 1.5, -144), 3)
	crate(Vector3(-17, 1.5, -145.8), "token")
	crate(Vector3(3, 1.5, -139))
	crate(Vector3(3, 1.5, -145), "tnt")
	gear(Vector3(11, 3, -146), 4.5, 0.3)

	# 7. Second stamping hall, faster rhythm.
	slab(-148, -168, 1.5, 3.4)
	refs.p3 = press(Vector3(0, 1.5, -154), 1.0)
	refs.p4 = press(Vector3(0, 1.5, -163), 2.6)
	token_line(Vector3(0, 1.5, -158), Vector3(0, 1.5, -159.5), 2)
	gear(Vector3(-9, 4, -158), 3.0, -0.7)

	# 8. The great gear lift.
	slab(-168, -178, 1.5, 10)
	checkpoint(Vector3(0, 1.5, -171))
	crate(Vector3(-4, 1.5, -174), "token")
	crate(Vector3(4, 1.5, -174))
	refs.lift = shuttle(Vector3(0, 1.5, -182.5), Vector3(0, 8, -194), Vector2(3.5, 3.5), 3.0)
	gear(Vector3(-7, 2, -186), 4.0, 0.6)
	gear(Vector3(7, 6, -191), 3.2, -0.75)
	token_line(Vector3(0, 2.6, -184.5), Vector3(0, 7.6, -193), 4)

	# 9. Upper works: alternating bars, a crab, and the crystal balcony.
	slab(-198, -219, 8, 9)
	rotator(Vector3(-3.6, 8, -204), 3.8, 80.0)
	rotator(Vector3(3.6, 8, -213), 3.8, -80.0)
	crab(Vector3(2.5, 8, -208.5), Vector3(-2.5, 8, -208.5))
	token_line(Vector3(0, 8, -200), Vector3(0, 8, -217), 6)
	crate(Vector3(3.5, 8, -200))
	crate(Vector3(-3.5, 8, -217), "token")
	refs.side2 = crystal_platform(Vector3(8.25, 8, -208.5), Vector2(3.5, 3.5), 0.0)
	ledge(Vector3(14.5, 9, -208.5), 5, 5, AMBER)
	relic(2, Vector3(15.3, 9, -208.5))
	token_line(Vector3(8.25, 8.4, -208.5), Vector3(12, 9.4, -208.5), 3)
	crate(Vector3(14.5, 9, -210.4))

	# 10. Crumbling conveyor to the exit.
	falling_platform(Vector3(0, 8, -223), Vector2(3.5, 3.5))
	falling_platform(Vector3(0, 8, -229.5), Vector2(3.5, 3.5))
	falling_platform(Vector3(0, 8, -236), Vector2(3.5, 3.5))
	token_line(Vector3(0, 8, -223), Vector3(0, 8, -236), 5)
	slab(-240, -263, 8)
	token_line(Vector3(0, 8, -243), Vector3(0, 8, -251), 4)
	crate_stack(Vector3(3, 8, -248), 3)
	crate(Vector3(-3, 8, -248), "token")
	gear(Vector3(0, 12, -268), 7.0, 0.25)
	gear(Vector3(-8.5, 9, -266), 3.5, -0.5)
	gear(Vector3(8.5, 9, -266), 3.5, -0.5)
	finish(Vector3(0, 8, -257))

	edge_crystals(8, -20, 0, 8)
	edge_crystals(-98, -118, 1.5, 12, 9.0)
	edge_crystals(-240, -263, 8, 8)
	cavern(8, -268)
