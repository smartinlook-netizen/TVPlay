extends LevelKit
## Shared set dressing and layout helpers for World 1, The Lost Jungle.

const WATER_Y := -8.0

## Walkable island from z0 (near) to z1 (far), reaching down into the river.
func isle(x: float, z0: float, z1: float, y: float, width: float, style := "ground") -> void:
	platform(Vector3(x, y, (z0 + z1) / 2.0), width, absf(z0 - z1), style, y - WATER_Y + 0.6)

## Plank bridge with posts standing in the water.
func bridge(x: float, z0: float, z1: float, y: float, width := 4.0) -> void:
	var length := absf(z0 - z1)
	platform(Vector3(x, y, (z0 + z1) / 2.0), width, length, "wood")
	var h := y - WATER_Y
	var k := MeshKit.new()
	var n := maxi(2, int(length / 4.0) + 1)
	for i in n:
		var z := minf(z0, z1) + 0.4 + (length - 0.8) * i / (n - 1)
		for s in [-1.0, 1.0]:
			var px: float = x + s * (width / 2.0 - 0.15)
			k.tube(Vector3(px, WATER_Y + h / 2.0 - 0.2, z), 0.24, 0.2, h - 0.2, theme.wood.darkened(0.3), Vector3.ZERO, 8)
			k.tube(Vector3(px, y + 0.3, z), 0.13, 0.11, 0.8, theme.wood.darkened(0.15), Vector3.ZERO, 7)
			k.ball(Vector3(px, y + 0.75, z), Vector3.ONE * 0.16, Color("e8a21a"), Vector3.ZERO, 7)
	add_child(k.instance())

## Stone column holding up a small ledge, so nothing hangs in the air.
func ledge(top: Vector3, width: float, length: float, style := "stone") -> void:
	platform(top, width, length, style, 1.2)
	var h := top.y - 1.0 - WATER_Y
	if h <= 0.2:
		return
	var k := MeshKit.new()
	var r := minf(width, length) * 0.3
	k.tube(Vector3(top.x, WATER_Y + h / 2.0, top.z), r * 1.2, r, h, theme.stone_dark, Vector3.ZERO, 9)
	k.ball(Vector3(top.x, top.y - 1.2, top.z), Vector3(width * 0.42, 0.5, length * 0.42), theme.dirt, Vector3.ZERO, 9)
	add_child(k.instance())

## River, side banks covered in jungle and a far wall of cliffs. No collision.
func landscape(z_near: float, z_far: float, kinds: Array) -> void:
	water(WATER_Y, (z_near + z_far) / 2.0, absf(z_near - z_far) + 120.0, 130.0)
	var z := z_near + 14.0
	var i := 0
	while z > z_far - 40.0:
		var k := MeshKit.new()
		for side in [-1.0, 1.0]:
			var inner := 14.0 + rng.randf() * 3.0
			var top := rng.randf_range(-4.5, -2.0)
			var h := top - WATER_Y
			var cx: float = side * (inner + 9.0)
			k.box(Vector3(cx, WATER_Y + h / 2.0 - 0.15, z - 9.0), Vector3(18, h - 0.3, 17), theme.dirt.darkened(0.1))
			k.box(Vector3(cx, top - 0.15, z - 9.0), Vector3(18.4, 0.3, 17.4), theme.grass.darkened(rng.randf() * 0.15))
			for j in 7:
				k.ball(Vector3(side * inner, top - 0.3, z - 1.5 - j * 2.5), Vector3(0.9, 0.55, 1.5), theme.leaf.darkened(rng.randf() * 0.2), Vector3.ZERO, 8)
			for j in 6:
				var at := Vector3(side * rng.randf_range(inner + 1.0, inner + 10.0), top, z - rng.randf_range(1.0, 17.0))
				deco(kinds[(i + j) % kinds.size()], at, rng.randf_range(0.9, 1.5))
			deco("bush", Vector3(side * (inner + 1.0), top, z - rng.randf_range(2.0, 16.0)), 1.4)
			deco("cliff", Vector3(side * rng.randf_range(27.0, 31.0), top - 1.0, z - 9.0), rng.randf_range(1.2, 1.9))
			# Rocks breaking the surface near the path.
			deco("rock", Vector3(side * rng.randf_range(8.0, 12.0), WATER_Y, z - rng.randf_range(0.0, 18.0)), rng.randf_range(1.0, 2.2))
		add_child(k.instance())
		z -= 18.0
		i += 1

## Low plants along both edges of a walkway; never tall enough to hide anything.
func fringe(x: float, z0: float, z1: float, y: float, width: float, kinds := ["fern", "flower", "bush", "flower", "rock"]) -> void:
	var z := maxf(z0, z1) - 1.5
	var i := 0
	while z > minf(z0, z1) + 1.0:
		var side := -1.0 if i % 2 == 0 else 1.0
		var kind: String = kinds[rng.randi() % kinds.size()]
		deco(kind, Vector3(x + side * (width / 2.0 - 0.35), y, z), rng.randf_range(0.45, 0.65))
		z -= rng.randf_range(2.0, 3.4)
		i += 1

## Stone gateway arch marking a new section (opening about 7 units wide).
func arch(z: float, y := 0.0, x := 0.0) -> void:
	deco("arch", Vector3(x, y, z), 1.0, 0.0)
	for s in [-2.4, 2.6]:
		deco("vine", Vector3(x + s, y + 5.6, z + 0.75), 0.9, 0.0)

## Big carved idol head: a landmark that can be seen from far away.
func idol(pos: Vector3, scale_ := 1.0, yaw := 0.0) -> void:
	var k := MeshKit.new()
	var s: Color = theme.stone
	k.box(Vector3(0, -3.0, 0), Vector3(5.0, 6.0, 5.0), theme.stone_dark)
	k.ball(Vector3(0, 2.4, 0), Vector3(2.6, 3.0, 2.3), s, Vector3.ZERO, 10)
	k.box(Vector3(0, 3.5, 2.0), Vector3(3.8, 0.7, 0.9), s.darkened(0.25))
	k.box(Vector3(0, 2.3, 2.35), Vector3(0.8, 1.7, 0.7), s.darkened(0.1))
	for side in [-1.0, 1.0]:
		k.ball(Vector3(side * 1.05, 2.85, 2.05), Vector3(0.55, 0.38, 0.3), Color("ffd23f"), Vector3.ZERO, 8)
		k.ball(Vector3(side * 2.5, 2.4, 0), Vector3(0.5, 1.0, 0.7), s.darkened(0.15), Vector3.ZERO, 8)
	k.box(Vector3(0, 0.8, 2.0), Vector3(2.4, 0.45, 0.7), s.darkened(0.3))
	k.ball(Vector3(0, 5.3, 0), Vector3(2.2, 0.8, 2.0), theme.leaf, Vector3.ZERO, 9, theme.leaf2)
	for i in 7:
		k.blade(Vector3((i - 3) * 0.55, 5.6, 0), Vector3((i - 3) * 1.1, 7.2 - absf(i - 3) * 0.25, -0.3), 0.4, 0.1, theme.leaf2)
	var mi := k.instance()
	mi.position = pos
	mi.scale = Vector3.ONE * scale_
	mi.rotation.y = yaw
	add_child(mi)

## White water pouring off a cliff, well to the side of the path.
func waterfall(x: float, z: float, top: float) -> void:
	var k := MeshKit.new()
	var h := top - WATER_Y
	k.box(Vector3(x + signf(x) * 2.0, WATER_Y + h / 2.0, z), Vector3(3.0, h + 0.6, 8.0), theme.stone_dark)
	for i in 6:
		k.box(Vector3(x + signf(x) * 0.4, WATER_Y + h / 2.0, z - 2.0 + i * 0.8), Vector3(0.3, h, 0.62), theme.water.lightened(0.45 + (i % 2) * 0.3))
	for i in 7:
		k.ball(Vector3(x, WATER_Y + 0.2, z - 3.0 + i), Vector3(0.9, 0.55, 0.8), Color("eafcff"), Vector3.ZERO, 7)
	add_child(k.instance())
	deco("tree", Vector3(x + signf(x) * 2.0, top, z), 1.2)
