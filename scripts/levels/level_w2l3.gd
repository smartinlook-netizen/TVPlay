extends CaveKit
## World 2-3, "The Forgotten Chamber": everything combined, ending at the shrine
## of the great Sunstone.

func _init() -> void:
	super()
	level_id = "w2l3"
	spawn = Vector3(0, 0.1, 2)

func build() -> void:
	# 1. Gate of the ruins.
	slab(8, -18, 0)
	deco("arch", Vector3(0, 0, -5), 1.1, 0.0)
	token_line(Vector3(0, 0, -6), Vector3(0, 0, -15), 4)
	crate(Vector3(3, 0, -10))
	crate(Vector3(-3, 0, -14), "token")

	# 2. Rising crystals.
	refs.c1 = crystal_platform(Vector3(0, 0, -23), Vector2(4, 4), 0.0)
	refs.c2 = crystal_platform(Vector3(0, 1, -30), Vector2(4, 4), 1.0)
	refs.c3 = crystal_platform(Vector3(0, 2, -37), Vector2(4, 4), 2.0)
	token_line(Vector3(0, 0.4, -23), Vector3(0, 2.4, -37), 5)

	# 3. Bat court with a timed spike trap.
	slab(-42, -60, 2)
	checkpoint(Vector3(0, 2, -45))
	bat(Vector3(-3, 2, -50), Vector3(3, 2, -50))
	refs.spikes = spikes(Vector3(0, 2, -55), 8, 2.4, true)
	token_arc(Vector3(0, 2.4, -53), Vector3(0, 2.4, -57), 2.0, 3)
	crate(Vector3(3, 2, -46))
	crate(Vector3(-3, 2, -59), "token")

	# 4. Stamping passage.
	slab(-64, -86, 2, 3.4)
	refs.p1 = press(Vector3(0, 2, -70), 0.0)
	refs.p2 = press(Vector3(0, 2, -80), 2.3)
	token_line(Vector3(0, 2, -74), Vector3(0, 2, -76), 2)
	gear(Vector3(-9, 4, -75), 3.5, 0.5)
	gear(Vector3(9, 3, -68), 2.8, -0.6)

	# 5. Crystal balcony on the right: first Sunstone.
	slab(-86, -100, 2, 10)
	checkpoint(Vector3(0, 2, -89))
	refs.side0a = crystal_platform(Vector3(8.5, 3, -95), Vector2(3.5, 3.5), 0.0)
	ledge(Vector3(14.5, 4, -95), 5, 5, AMBER)
	relic(0, Vector3(15.3, 4, -95))
	token_line(Vector3(8.5, 3.4, -95), Vector3(12.5, 4.4, -95), 3)
	crate(Vector3(14.5, 4, -96.8), "life")
	crate(Vector3(-4, 2, -92))
	crate(Vector3(-4, 2, -97), "tnt")

	# 6. Forgotten lifts.
	refs.m1 = shuttle(Vector3(0, 2, -104.5), Vector3(0, 2, -116), Vector2(3.5, 3.5), 3.2)
	refs.m2 = shuttle(Vector3(0, 2, -132), Vector3(0, 2, -120.5), Vector2(3.5, 3.5), 3.2)
	token_line(Vector3(0, 2, -106), Vector3(0, 2, -114), 4)
	token_line(Vector3(0, 2, -122), Vector3(0, 2, -130), 4)

	# 7. Sealed door. The plate opens it; a bounce-shroom hides a Sunstone.
	slab(-136, -158, 2)
	sign_post(Vector3(2.8, 2, -141), "Sealed door. Find the red plate!")
	refs.gate = switch_gate(Vector3(-2.6, 2, -146), Vector3(0, 2, -153), 8.0, 6.0)
	for s in [-1.0, 1.0]:
		ledge(Vector3(s * 4.8, 3.2, -153), 1.6, 1.6)
		deco("pillar", Vector3(s * 4.8, 3.2, -153), 1.0, 0.0)
	crab(Vector3(-2.5, 2, -149), Vector3(2.5, 2, -149))
	bounce_pad(Vector3(2.8, 2, -147))
	ledge(Vector3(8.5, 6.5, -147), 4.5, 4.5, AMBER)
	relic(1, Vector3(9.2, 6.5, -147))
	token_arc(Vector3(3.4, 5, -147), Vector3(7.4, 7, -147), 1.6, 4)
	token_line(Vector3(0, 2, -139), Vector3(0, 2, -150), 4)
	crate(Vector3(-3, 2, -139))
	crate(Vector3(-3, 2, -140.3), "token")

	# 8. Collapsing stair.
	falling_platform(Vector3(0, 2, -162), Vector2(3.5, 3.5))
	falling_platform(Vector3(0, 3, -168.5), Vector2(3.5, 3.5))
	falling_platform(Vector3(0, 4, -175), Vector2(3.5, 3.5))
	token_line(Vector3(0, 2, -162), Vector3(0, 4, -175), 5)

	# 9. Guard hall: two bars and a crab.
	slab(-180, -200, 4, 9)
	checkpoint(Vector3(0, 4, -182))
	rotator(Vector3(-3.6, 4, -188), 3.8, 85.0)
	rotator(Vector3(3.6, 4, -195), 3.8, -85.0)
	crab(Vector3(2.5, 4, -191.5), Vector3(-2.5, 4, -191.5))
	token_line(Vector3(0, 4, -185), Vector3(0, 4, -198), 5)
	crate(Vector3(3.5, 4, -184))
	crate(Vector3(-3.5, 4, -198), "token")

	# 10. Bats over the last crystals.
	refs.c4 = crystal_platform(Vector3(0, 4, -205), Vector2(4, 4), 0.0)
	refs.c5 = crystal_platform(Vector3(0, 4, -212), Vector2(4, 4), 1.0)
	bat(Vector3(-4, 4.6, -208.5), Vector3(4, 4.6, -208.5))
	token_line(Vector3(0, 4.4, -205), Vector3(0, 4.4, -212), 3)

	# 11. Antechamber: shuttle out to the third Sunstone.
	slab(-217, -231, 4)
	checkpoint(Vector3(0, 4, -220))
	refs.side2 = shuttle(Vector3(-6, 4, -227), Vector3(-12, 4, -227), Vector2(3, 3), 2.5)
	ledge(Vector3(-17, 4, -227), 5, 5, AMBER)
	relic(2, Vector3(-18, 4, -227))
	token_line(Vector3(-6, 4, -227), Vector3(-12, 4, -227), 4)
	crate(Vector3(-16.5, 4, -225.2), "token")
	crate_stack(Vector3(3, 4, -224), 2)
	crate(Vector3(-3, 4, -222))

	# 12. The Forgotten Chamber.
	token_arc(Vector3(0, 4.4, -230), Vector3(0, 6.4, -237), 2.2, 4)
	slab(-236, -282, 6, 17)
	shrine(Vector3(0, 6, -275))
	token_line(Vector3(0, 6, -240), Vector3(0, 6, -258), 7)
	for s in [-1.0, 1.0]:
		token_line(Vector3(s * 4, 6, -246), Vector3(s * 4, 6, -256), 3)
		crate_stack(Vector3(s * 5.5, 6, -250), 2)
		crate(Vector3(s * 5.5, 6, -260), "token")
	finish(Vector3(0, 6, -266))

	edge_crystals(8, -18, 0, 8)
	edge_crystals(-42, -52, 2, 8, 5.0)
	edge_crystals(-86, -100, 2, 10)
	edge_crystals(-217, -224, 4, 8, 4.0)
	cavern(8, -282)
