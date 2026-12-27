extends "res://scripts/levels/level_w1_common.gd"
## World 1-3, Ancient Ruins: switches and gates, spikes, spinning logs, boars, hidden rooms.

func _init() -> void:
	level_id = "w1l3"
	theme_name = "ruins"
	spawn = Vector3(0, 0.1, 2)
	kill_y = -7.5

func build() -> void:
	landscape(8.0, -250.0, ["pillar", "tree", "broken_pillar", "palm", "tree", "broken_pillar"])
	_courtyard()
	_spike_hall()
	_boar_court()
	_log_walk()
	_split_shrine()
	_crumbling_floor()
	_locked_treasury()
	_temple_stairs()
	_final_door()

## Wall stubs beyond each end of a gate so it cannot simply be walked round.
func _gate_posts(z: float, width: float, y := 0.0) -> void:
	for s in [-1.0, 1.0]:
		block(Vector3(s * (width / 2.0 + 1.1), y + 2.0, z), Vector3(2.2, 9.0, 1.2))
		deco("vine", Vector3(s * (width / 2.0 + 0.6), y + 6.0, z + 0.65), 1.0, 0.0)

## First switch, right in the middle of the path: impossible to miss.
func _courtyard() -> void:
	isle(0, 8, -24, 0, 9, "stone")
	fringe(0, 8, -24, 0, 9, ["fern", "rock", "bush"])
	arch(-5)
	sign_post(Vector3(-3.4, 0, -9), "Red plates open gates. Step on it!")
	switch_gate(Vector3(0, 0, -14), Vector3(0, 0, -20), 9, 5)
	_gate_posts(-20, 9)
	token_line(Vector3(0, 0, -3), Vector3(0, 0, -11), 5)
	crate(Vector3(-3.4, 0, -16))
	crate(Vector3(3.4, 0, -16), "token")
	for x in [-7.0, 7.0]:
		deco("pillar", Vector3(x, -1.0, -10), 1.2, 0.0)

## Spikes: first a short bed to jump, then timed ones.
func _spike_hall() -> void:
	isle(0, -24, -54, 0, 7, "stone")
	sign_post(Vector3(3.0, 0, -25), "Jump over spikes. Red flashing means wait!")
	spikes(Vector3(0, 0, -30), 7, 2.4)
	token_arc(Vector3(0, 0, -28), Vector3(0, 0, -32), 1.8, 4)
	var a := spikes(Vector3(0, 0, -38), 7, 2.4, true)
	var b := spikes(Vector3(0, 0, -45), 7, 2.4, true)
	a.phase = 0.0
	b.phase = 1.2
	a.reset()
	b.reset()
	token_line(Vector3(0, 0, -41), Vector3(0, 0, -42), 2)
	crate(Vector3(2.6, 0, -34))
	crate(Vector3(-2.6, 0, -41), "token")
	checkpoint(Vector3(0, 0, -50.5))
	for z in [-30.0, -40.0, -50.0]:
		deco("broken_pillar", Vector3(-4.8, -0.2, z), 1.0, 0.0)
		deco("broken_pillar", Vector3(4.8, -0.2, z - 4.0), 1.0, 0.0)

## A boar, and hidden room 1 (relic 0) behind crates in the left wall.
func _boar_court() -> void:
	isle(0, -54, -76, 0, 12, "stone")
	sign_post(Vector3(4.4, 0, -55), "Jump the boar's charge, then spin it while dizzy")
	boar(Vector3(1.0, 0, -71), 11.0)
	token_line(Vector3(0, 0, -57), Vector3(0, 0, -69), 6)
	# Hidden room: low walls so the camera sees inside.
	isle(-10.5, -58, -68, 0, 9, "stone")
	block(Vector3(-10.5, 0.6, -57.7), Vector3(9, 1.2, 0.6))
	block(Vector3(-10.5, 1.5, -68.3), Vector3(9, 3.0, 0.6))
	block(Vector3(-15.3, 1.5, -63), Vector3(0.6, 3.0, 11))
	block(Vector3(-6.0, 1.5, -59.6), Vector3(0.7, 3.0, 3.2))
	block(Vector3(-6.0, 1.5, -66.4), Vector3(0.7, 3.0, 3.2))
	for z in [-61.9, -63.0, -64.1]:
		crate_stack(Vector3(-5.95, 0, z), 2)
	relic(0, Vector3(-12.8, 0, -63))
	token_line(Vector3(-8, 0, -63), Vector3(-10.5, 0, -63), 3)
	deco("flower", Vector3(-13.5, 0, -60), 0.8)
	deco("flower", Vector3(-13.5, 0, -66), 0.8)
	crate(Vector3(5.0, 0, -66), "token")
	crate(Vector3(5.0, 0, -67.2))
	arch(-76)

## Spinning logs: pass beside the post and hop the bar.
func _log_walk() -> void:
	isle(0, -76, -100, 0, 7, "stone")
	sign_post(Vector3(-3.0, 0, -77), "Hop over the spinning logs")
	rotator(Vector3(0, 0, -83), 2.6, 80.0)
	rotator(Vector3(0, 0, -92), 2.6, -100.0)
	token_line(Vector3(2.0, 0, -80), Vector3(2.0, 0, -86), 4)
	token_line(Vector3(-2.0, 0, -89), Vector3(-2.0, 0, -95), 4)
	crate(Vector3(2.8, 0, -97.5))
	crate(Vector3(-2.8, 0, -97.5))

## Second puzzle: the plate stands on a shrine across a short gap.
func _split_shrine() -> void:
	isle(0, -100, -116, 0, 9, "stone")
	checkpoint(Vector3(0, 0, -102))
	switch_gate(Vector3(9.4, 0, -108), Vector3(0, 0, -115), 9, 5)
	_gate_posts(-115, 9)
	ledge(Vector3(9.0, 0, -108), 5, 5)
	sign_post(Vector3(3.4, 0, -105), "This gate's plate is across the gap")
	token_arc(Vector3(3.8, 0, -108), Vector3(7.4, 0, -108), 1.4, 4)
	deco("pillar", Vector3(11.0, 0, -110), 0.9, 0.0)
	crate(Vector3(-3.4, 0, -108), "tnt")
	crate(Vector3(-3.4, 0, -109.2))
	crate(Vector3(-3.4, 0, -106.8))
	beetle(Vector3(-3, 0, -112), Vector3(3, 0, -112))

## Old floor that gives way.
func _crumbling_floor() -> void:
	isle(0, -116, -122, 0, 9, "stone")
	for z in [-126.5, -132.0, -137.5]:
		falling_platform(Vector3(0, 0, z), Vector2(3.4, 3.2))
		token(Vector3(0, 0.3, z))
	token_arc(Vector3(0, 0, -122), Vector3(0, 0, -126), 1.5, 3)
	idol(Vector3(-15, -2, -132), 1.0, 0.7)
	waterfall(13.0, -128, 3.0)

## Hidden room 2 (relic 1): a far-off plate unlocks a side treasury.
func _locked_treasury() -> void:
	isle(0, -141.5, -164, 0, 9, "stone")
	checkpoint(Vector3(0, 0, -144))
	# Passage to the treasury, then a door that faces the player.
	isle(8.0, -146, -152, 0, 7, "stone")
	isle(9.0, -152, -163, 0, 5, "stone")
	switch_gate(Vector3(-9.0, 0, -156), Vector3(9.0, 0, -152.5), 5, 5)
	block(Vector3(6.2, 2.0, -157.6), Vector3(0.6, 4.0, 11))
	block(Vector3(11.8, 2.0, -157.6), Vector3(0.6, 4.0, 11))
	block(Vector3(9.0, 2.0, -163.3), Vector3(5, 4.0, 0.6))
	relic(1, Vector3(9.0, 0, -160.5))
	token_line(Vector3(9.0, 0, -154), Vector3(9.0, 0, -158), 3)
	sign_post(Vector3(3.4, 0, -147), "A locked treasury. Its plate hides to the left")
	ledge(Vector3(-9.0, 0, -156), 5, 5)
	token_arc(Vector3(-3.8, 0, -156), Vector3(-7.4, 0, -156), 1.4, 4)
	spitter(Vector3(-3.4, 0, -162))
	crate(Vector3(-3.4, 0, -149))
	crate(Vector3(-3.4, 0, -150.2), "life")
	token_line(Vector3(0, 0, -148), Vector3(0, 0, -160), 6)
	arch(-163)

## Relic 2 sits atop a stair of broken columns.
func _temple_stairs() -> void:
	isle(0, -164, -188, 0, 12, "stone")
	boar(Vector3(-1.0, 0, -183), 11.0)
	crate(Vector3(-5.0, 0, -170), "token")
	crate(Vector3(-5.0, 0, -171.2))
	crate(Vector3(-5.0, 0, -172.4), "bounce")
	ledge(Vector3(8.6, 1.6, -172), 3.4, 3.4)
	ledge(Vector3(8.6, 3.2, -177.6), 3.4, 3.4)
	relic(2, Vector3(8.6, 3.2, -178.2))
	token(Vector3(8.6, 1.6, -172))
	token_arc(Vector3(8.6, 1.6, -173.4), Vector3(8.6, 3.2, -176.4), 1.3, 3)
	token_line(Vector3(0, 0, -168), Vector3(0, 0, -180), 6)
	deco("pillar", Vector3(-7.4, -0.5, -184), 1.2, 0.0)

## Everything together, then the last gate.
func _final_door() -> void:
	isle(0, -190.5, -214, 0, 7, "stone")
	token_arc(Vector3(0, 0, -187), Vector3(0, 0, -192), 1.6, 3)
	checkpoint(Vector3(0, 0, -192.5))
	rotator(Vector3(0, 0, -199), 2.4, 95.0)
	var s := spikes(Vector3(0, 0, -207), 7, 2.4, true)
	s.phase = 0.6
	s.reset()
	token_line(Vector3(2.0, 0, -196), Vector3(2.0, 0, -202), 4)
	crate(Vector3(-2.6, 0, -212))
	crate(Vector3(2.6, 0, -212), "token")
	isle(0, -216.5, -244, 0, 10, "stone")
	switch_gate(Vector3(-3.4, 0, -221), Vector3(0, 0, -228), 10, 5)
	_gate_posts(-228, 10)
	beetle(Vector3(-3, 0, -224), Vector3(3, 0, -224))
	sign_post(Vector3(3.6, 0, -219), "One last plate!")
	crate(Vector3(4.0, 0, -224))
	for x in [-4.2, 4.2]:
		deco("pillar", Vector3(x, 0, -234), 1.0, 0.0)
	token_line(Vector3(0, 0, -230), Vector3(0, 0, -236), 4)
	arch(-236)
	idol(Vector3(0, -2.0, -254), 1.4)
	finish(Vector3(0, 0, -240))
