extends CaveKit
## World 2-1, "Crystal Path": double jump, glow bats, first crystal platforms.

func _init() -> void:
	super()
	level_id = "w2l1"
	spawn = Vector3(0, 0.1, 2)

func build() -> void:
	# 1. Landing: relearn the double jump with a safe first gap.
	slab(8, -24, 0)
	sign_post(Vector3(-2.6, 0, -9), "Press {jump}, then {jump} again in the air!")
	token_line(Vector3(0, 0, -6), Vector3(0, 0, -20), 7)
	crate(Vector3(3, 0, -8))
	crate_stack(Vector3(3, 0, -14), 2)
	crate(Vector3(-3, 0, -18), "token")
	token_arc(Vector3(0, 0.4, -23), Vector3(0, 0.4, -30), 2.6, 5)

	# 2. First bats, then a high step that needs both jumps.
	slab(-29, -48, 0)
	bat(Vector3(-3, 0, -40), Vector3(3, 0, -40))
	token_line(Vector3(0, 0, -32), Vector3(0, 0, -37), 3)
	crate(Vector3(3, 0, -34))
	crate(Vector3(-3, 0, -45), "token")
	token_arc(Vector3(0, 0.6, -47), Vector3(0, 3.4, -52), 2.0, 4)
	slab(-50, -66, 3, 6)
	token_line(Vector3(0, 3, -53), Vector3(0, 3, -63), 5)
	crate_stack(Vector3(-2, 3, -60), 2)
	token_arc(Vector3(0, 3.4, -65), Vector3(0, 3.4, -73), 2.6, 5)

	# 3. Checkpoint and the amber side route to the first Sunstone.
	slab(-72, -92, 3)
	checkpoint(Vector3(0, 3, -76))
	refs.side0 = crystal_platform(Vector3(7.75, 3, -85), Vector2(3.5, 3.5), 0.0)
	ledge(Vector3(14, 3, -85), 5, 5, AMBER)
	token_line(Vector3(3, 3, -85), Vector3(11, 3, -85), 4)
	relic(0, Vector3(15, 3, -85))
	crate(Vector3(14, 3, -86.8), "life")
	crate(Vector3(-3, 3, -82))
	crate(Vector3(-3, 3, -88), "token")

	# 4. Crystal platforms: one alone, then two in a row.
	sign_post(Vector3(-2.6, 3, -88), "Crystals blink before they vanish.")
	refs.c1 = crystal_platform(Vector3(0, 3, -97), Vector2(4, 4), 0.0)
	token_line(Vector3(0, 3.4, -96), Vector3(0, 3.4, -98), 2)
	slab(-102, -120, 3)
	bat(Vector3(3, 3, -110), Vector3(-3, 3, -110))
	token_line(Vector3(0, 3, -105), Vector3(0, 3, -117), 5)
	crate(Vector3(3, 3, -106))
	crate(Vector3(-3, 3, -116), "tnt")
	crate(Vector3(-3, 3, -114.7))
	refs.c2 = crystal_platform(Vector3(0, 3, -125), Vector2(4, 4), 0.0)
	refs.c3 = crystal_platform(Vector3(0, 3, -132), Vector2(4, 4), 1.0)
	token_line(Vector3(0, 3.4, -125), Vector3(0, 3.4, -132), 3)

	# 5. Bounce-shroom up to the second Sunstone.
	slab(-137, -156, 3)
	checkpoint(Vector3(0, 3, -141))
	bounce_pad(Vector3(-2.6, 3, -150))
	ledge(Vector3(-8, 7.5, -150), 4.5, 4.5, AMBER)
	relic(1, Vector3(-8.6, 7.5, -150))
	token_arc(Vector3(-3.2, 6, -150), Vector3(-7, 8, -150), 1.6, 4)
	crate(Vector3(3, 3, -145))
	crate(Vector3(3, 3, -153), "token")

	# 6. Down into the grotto: two bats.
	token_arc(Vector3(0, 3.4, -155), Vector3(0, 0.4, -162), 2.2, 4)
	slab(-161, -182, 0, 6)
	bat(Vector3(-2.2, 0, -168), Vector3(2.2, 0, -168))
	bat(Vector3(2.2, 0, -175), Vector3(-2.2, 0, -175))
	token_line(Vector3(0, 0, -165), Vector3(0, 0, -179), 6)
	crate(Vector3(-2.2, 0, -172))
	crate(Vector3(2.2, 0, -180))

	# 7. Climbing crystal stair.
	refs.c4 = crystal_platform(Vector3(0, 0.5, -187), Vector2(4, 4), 0.0)
	refs.c5 = crystal_platform(Vector3(0, 1.5, -194), Vector2(4, 4), 1.0)
	refs.c6 = crystal_platform(Vector3(0, 2.5, -201), Vector2(4, 4), 2.0)
	token_line(Vector3(0, 0.9, -187), Vector3(0, 2.9, -201), 5)

	# 8. Third Sunstone: ride the shuttle out to the right.
	slab(-206, -224, 3.5)
	checkpoint(Vector3(0, 3.5, -210))
	refs.side2 = shuttle(Vector3(6, 3.5, -219), Vector3(12, 3.5, -219), Vector2(3, 3), 2.5)
	ledge(Vector3(17, 3.5, -219), 5, 5, AMBER)
	relic(2, Vector3(18, 3.5, -219))
	token_line(Vector3(6, 3.5, -219), Vector3(12, 3.5, -219), 4)
	crate(Vector3(16.5, 3.5, -217.2), "token")
	crate(Vector3(-3, 3.5, -214))
	crate(Vector3(-3, 3.5, -221), "tnt")

	# 9. Last step up to the exit.
	token_arc(Vector3(0, 3.9, -223), Vector3(0, 6.4, -230), 2.0, 4)
	slab(-229, -254, 6)
	token_line(Vector3(0, 6, -233), Vector3(0, 6, -243), 5)
	crate_stack(Vector3(-3, 6, -240), 2)
	crate(Vector3(3, 6, -240), "token")
	deco("arch", Vector3(0, 6, -250), 1.0, 0.0)
	finish(Vector3(0, 6, -249))

	edge_crystals(8, -24, 0, 8)
	edge_crystals(-29, -48, 0, 8)
	edge_crystals(-72, -92, 3, 8, 9.0)
	edge_crystals(-102, -120, 3, 8)
	edge_crystals(-206, -214, 3.5, 8)
	edge_crystals(-229, -254, 6, 8)
	cavern(8, -254)
