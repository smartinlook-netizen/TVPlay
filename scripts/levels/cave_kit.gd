class_name CaveKit
extends LevelKit
## World 2 set-pieces: lit cave ledges, phasing crystal platforms, rock walls,
## turning gears, rails and the Sunstone shrine.

const WATER_Y := -12.0
const CYAN := Color("43e8ff")
const VIOLET := Color("c77dff")
const AMBER := Color("ffc14d")


## Crystal slab that phases in and out. It blinks, shakes and chimes for a full
## second before vanishing; a faint frame stays behind to show where it returns.
## `position` is the top surface.
class CrystalPlatform extends StaticBody3D:
	const ON := 2.8
	const WARN := 1.2
	const OFF := 1.6
	const CYCLE := ON + WARN + OFF

	var size := Vector2(4, 4)
	var delay := 0.0       # seconds after the level (re)starts until it first appears
	var solid := true
	var warning := false
	var _t := 0.0
	var _visual: Node3D
	var _ghost: Node3D
	var _beeps := 0

	func _ready() -> void:
		add_to_group("resettable")
		collision_layer = PlayerController.LAYER_WORLD
		collision_mask = 0
		Gp.box_shape(self, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0))
		_visual = Node3D.new()
		add_child(_visual)
		var sz := size
		Gp.part(_visual, "cplat_%s" % size, func(k: MeshKit):
			var nx := maxi(2, int(sz.x / 1.3))
			var nz := maxi(2, int(sz.y / 1.3))
			for ix in nx:
				for iz in nz:
					var tile := Vector3(sz.x / nx - 0.08, 0.3, sz.y / nz - 0.08)
					var at := Vector3(-sz.x / 2.0 + (ix + 0.5) * sz.x / nx, -0.15, -sz.y / 2.0 + (iz + 0.5) * sz.y / nz)
					k.box(at, tile, Color("2a9fd0") if (ix + iz) % 2 == 0 else Color("3bbbe0"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (sz.x / 2.0 - 0.07), 0.0, 0), Vector3(0.14, 0.08, sz.y), Color("d8fbff"))
				k.box(Vector3(0, 0.0, s * (sz.y / 2.0 - 0.07)), Vector3(sz.x, 0.08, 0.14), Color("d8fbff"))
			for i in 4:
				k.cone(Vector3(-0.6 + i * 0.4, -0.7 - (i % 2) * 0.2, 0), 0.22, 0.9, Color("8b5fd0"), Vector3(180, 0, 0), 6), true)
		_ghost = Node3D.new()
		add_child(_ghost)
		Gp.part(_ghost, "cghost_%s" % size, func(k: MeshKit):
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (sz.x / 2.0 - 0.05), -0.1, 0), Vector3(0.07, 0.07, sz.y), Color("5a6fb8"))
				k.box(Vector3(0, -0.1, s * (sz.y / 2.0 - 0.05)), Vector3(sz.x, 0.07, 0.07), Color("5a6fb8")), true)
		reset()

	## Seconds of solid ground left (0 while gone).
	func solid_left() -> float:
		return maxf(ON + WARN - _cycle(), 0.0) if solid else 0.0

	func _cycle() -> float:
		return fposmod(_t - delay, CYCLE)

	func reset() -> void:
		_t = 0.0
		_update(false)

	func _physics_process(dt: float) -> void:
		_t += dt
		_update(true)

	func _update(loud: bool) -> void:
		var c := _cycle()
		var want := c < ON + WARN
		warning = want and c >= ON
		if want and not solid:
			# Never appear around the player.
			var p := Gp.player(self)
			if p == null or not Gp.in_box(p, global_position + Vector3(0, -0.2, 0), Vector3(size.x / 2.0 - 0.1, 0.18, size.y / 2.0 - 0.1)):
				solid = true
		elif not want:
			solid = false
		collision_layer = PlayerController.LAYER_WORLD if solid else 0
		_visual.visible = solid and (not warning or fmod(c, 0.24) > 0.09)
		_visual.position.x = sin(_t * 55.0) * 0.06 if warning else 0.0
		_ghost.visible = not _visual.visible
		var beeps := int((c - ON) / 0.4) + 1 if warning else 0
		if loud and beeps > _beeps:
			var p := Gp.player(self)
			if p and p.global_position.distance_squared_to(global_position) < 144.0:
				AudioManager.play("ui_move", 1.3 + beeps * 0.2, -6.0)
		_beeps = beeps


## Decorative cog that turns for ever.
class Gear extends Node3D:
	var radius := 3.0
	var speed := 0.4

	func _ready() -> void:
		var r := radius
		Gp.part(self, "gear_%.1f" % r, func(k: MeshKit):
			var bronze := Color("b98a4a")
			k.tube(Vector3.ZERO, r * 0.82, r * 0.82, 0.5, bronze.darkened(0.25), Vector3(90, 0, 0), 24)
			k.tube(Vector3.ZERO, r * 0.55, r * 0.55, 0.6, bronze.darkened(0.5), Vector3(90, 0, 0), 20)
			k.tube(Vector3.ZERO, r * 0.2, r * 0.2, 0.9, bronze, Vector3(90, 0, 0), 12)
			var n := int(r * 4.0)
			for i in n:
				var a := TAU * i / n
				k.box(Vector3(cos(a), sin(a), 0) * r * 0.9, Vector3(r * 0.22, r * 0.7 / r, 0.45), bronze, Vector3(0, 0, rad_to_deg(a)))
			for i in 4:
				k.box(Vector3.ZERO, Vector3(r * 1.5, r * 0.1, 0.68), bronze.darkened(0.1), Vector3(0, 0, i * 45.0)))

	func _process(dt: float) -> void:
		rotation.z += dt * speed


## Slowly turning, bobbing giant Sunstone.
class GreatStone extends Node3D:
	var _t := 0.0
	var _rings: Array[Node3D] = []

	func _ready() -> void:
		Gp.part(self, "great_stone", func(k: MeshKit):
			k.cone(Vector3(0, 0.95, 0), 1.3, 1.9, Color("ff9f1c"), Vector3.ZERO, 6)
			k.cone(Vector3(0, -0.95, 0), 1.3, 1.9, Color("ff6b1a"), Vector3(180, 0, 0), 6)
			k.ball(Vector3.ZERO, Vector3(0.85, 0.85, 0.85), Color("fff3a0"), Vector3.ZERO, 12), true)
		for i in 2:
			var ring := Node3D.new()
			add_child(ring)
			_rings.append(ring)
			var rad := 2.1 + i * 0.6
			Gp.part(ring, "great_ring%d" % i, func(k: MeshKit):
				for j in 20:
					var a := TAU * j / 20.0
					k.ball(Vector3(cos(a) * rad, 0, sin(a) * rad), Vector3(0.14, 0.14, 0.14), Color("ffd23f"), Vector3.ZERO, 6), true)

	func _process(dt: float) -> void:
		_t += dt
		rotation.y += dt * 0.5
		position.y += cos(_t * 1.4) * 0.3 * dt
		_rings[0].rotation.x = _t * 0.7
		_rings[1].rotation.z = -_t * 0.5


## Named gameplay objects, so tests (and curious designers) can find them.
var refs := {}
var _footprints: Array[Rect2] = []   # XZ areas that scenery must stay out of

func _init() -> void:
	theme_name = "caves"
	kill_y = -8.0

func _reserve(x: float, z: float, width: float, length: float) -> void:
	_footprints.append(Rect2(x - width / 2.0, z - length / 2.0, width, length))

# ----------------------------------------------------------------- terrain ---

## Stone ledge with glowing edges and rock legs that reach down to the water.
## `trim` colours the edges: cyan for the path, amber for optional routes.
func ledge(top: Vector3, width: float, length: float, trim := CYAN) -> StaticBody3D:
	var body := platform(top, width, length, "stone", 1.2)
	_reserve(top.x, top.z, width, length)
	var glow := MeshKit.new()
	for s in [-1.0, 1.0]:
		glow.box(Vector3(s * (width / 2.0 - 0.06), 0.62, 0), Vector3(0.12, 0.06, length), trim)
		glow.box(Vector3(0, 0.62, s * (length / 2.0 - 0.06)), Vector3(width, 0.06, 0.12), trim)
	body.add_child(glow.instance(true))
	var rock := MeshKit.new()
	var n := maxi(1, int(round(length / 9.0)))
	var h := top.y - 1.1 - WATER_Y
	var r := minf(width * 0.36, 2.6)
	for i in n:
		var z := -length / 2.0 + (i + 0.5) * length / n
		var col: Color = theme.stone_dark.darkened(rng.randf() * 0.2)
		rock.tube(Vector3(0, -0.5 - h / 2.0, z), r * 0.55, r, h, col, Vector3.ZERO, 7)
		rock.ball(Vector3(r * 0.5, -1.4 - rng.randf() * 2.0, z), Vector3(r * 0.6, 0.9, r * 0.6), col.lightened(0.08), Vector3.ZERO, 7)
		rock.cone(Vector3(-r * 0.75, -1.1, z + 0.6), 0.22, 1.1, CYAN.darkened(0.35) if i % 2 == 0 else VIOLET.darkened(0.3), Vector3(0, 0, 55), 6)
	body.add_child(rock.instance())
	return body

## Ledge running along the path from z_near down to z_far.
func slab(z_near: float, z_far: float, y: float, width := 8.0, x := 0.0) -> StaticBody3D:
	return ledge(Vector3(x, y, (z_near + z_far) / 2.0), width, z_near - z_far)

## Small glowing crystal clusters standing on the corners of a walkway.
func edge_crystals(z_near: float, z_far: float, y: float, width: float, step := 7.0) -> void:
	var z := z_near - 2.0
	var side := 1.0
	while z > z_far + 1.0:
		deco("crystal", Vector3(side * (width / 2.0 - 0.35), y, z), 0.5)
		side = -side
		z -= step

# -------------------------------------------------------------- mechanisms ---

## `top` is the centre of the upper face; `delay` staggers a chain.
func crystal_platform(top: Vector3, size := Vector2(4, 4), delay := 0.0) -> CrystalPlatform:
	var p := CrystalPlatform.new()
	p.size = size
	p.delay = delay
	_reserve(top.x, top.z, size.x, size.y)
	# A dim spire marks the spot even while the slab is gone.
	var k := MeshKit.new()
	var h := top.y - 1.5 - WATER_Y
	k.tube(Vector3(0, -1.5 - h / 2.0, 0), 0.8, 0.18, h, Color("3d3a7a"), Vector3.ZERO, 6)
	var mi := k.instance()
	mi.position = top
	add_child(mi)
	return _put(p, top) as CrystalPlatform

## Moving platform that runs on a visible rail.
func shuttle(a: Vector3, b: Vector3, size: Vector2, speed := 3.0) -> MovingPlatform:
	var k := MeshKit.new()
	var glow := MeshKit.new()
	var from := a - Vector3.UP * 0.75
	var to := b - Vector3.UP * 0.75
	k.blade(from.lerp(to, -0.02), to.lerp(from, -0.02), 0.22, 0.22, Color("8a6a45"))
	for p in [from, to]:
		k.tube(Vector3(p.x, (p.y + WATER_Y) / 2.0, p.z), 0.45, 0.25, p.y - WATER_Y, theme.stone_dark, Vector3.ZERO, 8)
		glow.ball(p, Vector3(0.34, 0.34, 0.34), AMBER, Vector3.ZERO, 8)
	add_child(k.instance())
	add_child(glow.instance(true))
	for i in 5:
		var c := a.lerp(b, i / 4.0)
		_reserve(c.x, c.z, size.x, size.y)
	return moving_platform(a, b, size, speed, "stone")

## Crusher inside a stone frame, so it visibly hangs from something.
func press(pos: Vector3, phase := 0.0) -> Crusher:
	var k := MeshKit.new()
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 2.3, (9.0 + WATER_Y - pos.y) / 2.0, 0), Vector3(0.8, 9.0 - (WATER_Y - pos.y), 1.0), theme.stone_dark)
	k.box(Vector3(0, 9.2, 0), Vector3(5.8, 0.8, 1.2), Color("8a6a45"))
	var mi := k.instance()
	mi.position = pos
	add_child(mi)
	return crusher(pos, phase)

func gear(pos: Vector3, radius: float, speed := 0.4) -> Gear:
	var g := Gear.new()
	g.radius = radius
	g.speed = speed
	var k := MeshKit.new()
	var h := pos.y - WATER_Y
	k.tube(Vector3(pos.x, pos.y - h / 2.0, pos.z - 0.7), 0.7, 0.4, h, theme.stone_dark, Vector3.ZERO, 8)
	add_child(k.instance())
	return _put(g, pos) as Gear

# ----------------------------------------------------------------- scenery ---

## Glowing underground lake far below.
func lake(z_near: float, z_far: float) -> void:
	var length := z_near - z_far + 80.0
	var z := (z_near + z_far) / 2.0
	var k := MeshKit.new()
	LevelBase.sheet(k, Vector3(0, WATER_Y, z), 100, length, Color("123a63"))
	for i in int(length * 0.9):
		var at := Vector3(rng.randf_range(-30, 30), WATER_Y + 0.07, z + rng.randf_range(-length / 2.0, length / 2.0))
		k.box(at, Vector3(rng.randf_range(0.8, 3.5), 0.02, 0.12), CYAN.darkened(rng.randf_range(0.15, 0.6)))
	var mi := k.instance(true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _wall_mesh(variant: int) -> ArrayMesh:
	return Gp.mesh("cavewall%d" % variant, func(k: MeshKit):
		var r := RandomNumberGenerator.new()
		r.seed = 400 + variant
		var col: Color = theme.stone_dark
		# Column (base at y 0) that leans inward (+X) at the top like a vault.
		for i in 8:
			var y := i * 3.4
			var lean := maxf(i - 4, 0) * 1.1
			k.ball(Vector3(lean + r.randf_range(-0.8, 0.8), y, r.randf_range(-1.2, 1.2)),
				Vector3(r.randf_range(3.0, 4.4), r.randf_range(2.4, 3.4), r.randf_range(3.2, 4.6)),
				col.darkened(r.randf() * 0.3), Vector3(0, r.randf() * 90, r.randf_range(-12, 12)), 8)
		for i in 4:
			var h := r.randf_range(1.6, 4.0)
			k.cone(Vector3(2.5 + r.randf_range(-1.0, 2.5), 22.0 - h / 2.0, r.randf_range(-2.5, 2.5)), 0.55, h, col.darkened(0.1), Vector3(180, 0, 0), 6)
	)

func _crystal_wall_mesh(variant: int) -> ArrayMesh:
	return Gp.mesh("cavewallgem%d" % variant, func(k: MeshKit):
		var r := RandomNumberGenerator.new()
		r.seed = 900 + variant
		var col := CYAN if variant % 2 == 0 else VIOLET
		var base := Vector3(2.7, r.randf_range(9.0, 15.0), r.randf_range(-1.5, 1.5))
		for i in 4:
			var tilt := Vector3(r.randf_range(-35, 35), 0, -r.randf_range(35, 85))
			var h := r.randf_range(1.2, 3.0)
			var dir := Basis.from_euler(tilt * PI / 180.0).y
			k.tube(base + dir * h * 0.4, 0.34, 0.24, h, col.darkened(r.randf() * 0.3), tilt, 6)
			k.cone(base + dir * (h * 0.9 + 0.25), 0.24, 0.5, col.lightened(0.45), tilt, 6)
	, true)

func _multi(mesh: Mesh, xfs: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = SettingsManager.view_distance() + 14.0
	add_child(mmi)

func _clear(x: float, z: float, margin: float) -> bool:
	for f in _footprints:
		if f.grow(margin).has_point(Vector2(x, z)):
			return false
	return true

## Cave walls on both sides plus stalagmites and crystals rising from the lake.
## Call at the end of build() so scenery keeps clear of every ledge.
func cavern(z_near: float, z_far: float) -> void:
	lake(z_near, z_far)
	var chunks := {}
	var z := z_near + 14.0
	var i := 0
	while z > z_far - 30.0:
		for side in [-1.0, 1.0]:
			var x: float = side * rng.randf_range(23.0, 27.0)
			var basis := Basis(Vector3.UP, 0.0 if side < 0 else PI).scaled(Vector3.ONE * rng.randf_range(0.9, 1.2))
			var xf := Transform3D(basis, Vector3(x, WATER_Y - 1.0, z + rng.randf_range(-2, 2)))
			var v := rng.randi() % 3
			for key in ["w%d/%d" % [v, int(z / 30.0)], "g%d/%d" % [v, int(z / 30.0)]]:
				if key.begins_with("g") and i % 2 == 1:
					continue
				if not chunks.has(key):
					chunks[key] = []
				chunks[key].append(xf)
			i += 1
		z -= 6.5
	for key: String in chunks:
		var v := int(key.substr(1, 1))
		_multi(_wall_mesh(v) if key.begins_with("w") else _crystal_wall_mesh(v), chunks[key])
	# Far end of the cave.
	for x in range(-24, 25, 8):
		_multi(_wall_mesh(absi(x) % 3), [Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, WATER_Y - 3.0, z_far - 34.0))])
	z = z_near + 6.0
	while z > z_far - 12.0:
		for side in [-1.0, 1.0]:
			var x: float = side * rng.randf_range(8.5, 18.0)
			var at := Vector3(x, WATER_Y, z + rng.randf_range(-2.5, 2.5))
			if not _clear(at.x, at.z, 2.5):
				continue
			var s := rng.randf_range(1.8, 3.2)
			deco("stalagmite", at, s)
			deco("crystal", at + Vector3(side * -0.6, 0.2, 1.2), rng.randf_range(1.2, 2.2))
		z -= 5.5

## The final chamber: colonnade, dais and the great Sunstone behind the exit.
## `floor_pos` is on the chamber floor, at the dais centre.
func shrine(floor_pos: Vector3) -> void:
	var k := MeshKit.new()
	var glow := MeshKit.new()
	var stone: Color = theme.stone.lightened(0.12)
	var gold := Color("e0a526")
	# Dais behind the portal (scenery only; the stone floats over it).
	for i in 3:
		k.tube(Vector3(0, 0.2 + i * 0.4, 0), 4.6 - i * 0.9, 4.4 - i * 0.9, 0.4, stone.darkened(0.25 - i * 0.1), Vector3.ZERO, 16)
		glow.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.41 + i * 0.4, 0)), PackedVector2Array([Vector2(4.0 - i * 0.9, 0), Vector2(4.15 - i * 0.9, 0.02), Vector2(4.3 - i * 0.9, 0)]), AMBER, 24)
	for s in [-1.0, 1.0]:
		for i in 4:
			var at := Vector3(s * 7.3, 0, 2.0 + i * 5.5)
			k.box(at + Vector3(0, 0.3, 0), Vector3(1.5, 0.6, 1.5), stone.darkened(0.2))
			k.tube(at + Vector3(0, 3.1, 0), 0.55, 0.45, 5.2, stone, Vector3.ZERO, 10)
			k.box(at + Vector3(0, 5.9, 0), Vector3(1.5, 0.5, 1.5), gold.darkened(0.2))
			glow.ball(at + Vector3(0, 6.6, 0), Vector3(0.42, 0.55, 0.42), AMBER, Vector3.ZERO, 6)
		# Sun banners.
		k.box(Vector3(s * 5.6, 4.0, -2.5), Vector3(2.2, 4.6, 0.2), Color("7a2f6a"))
		glow.ball(Vector3(s * 5.6, 4.4, -2.36), Vector3(0.6, 0.6, 0.06), AMBER, Vector3.ZERO, 14)
	# Halo of sun rays behind the stone.
	for i in 24:
		var a := TAU * i / 24.0
		k.box(Vector3(cos(a) * 4.3, 4.6 + sin(a) * 4.3, -3.2), Vector3(1.2, 0.55, 0.5), gold, Vector3(0, 0, rad_to_deg(a)))
		if i % 2 == 0:
			glow.cone(Vector3(cos(a) * 5.6, 4.6 + sin(a) * 5.6, -3.2), 0.28, 1.3, AMBER, Vector3(0, 0, rad_to_deg(a) - 90.0), 4)
	for body in [k.instance(), glow.instance(true)]:
		body.position = floor_pos
		add_child(body)
	_put(GreatStone.new(), floor_pos + Vector3(0, 4.6, 0))
