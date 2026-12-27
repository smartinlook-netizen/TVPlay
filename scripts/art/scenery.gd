class_name Scenery
extends RefCounted
## Original low-poly scenery meshes. Origin at the base.

static var _cache := {}

static func mesh(kind: String, variant: int, t: Dictionary) -> ArrayMesh:
	var key := "%s%d%s%s%.2f" % [kind, variant, t.leaf.to_html(), t.stone.to_html(), MeshKit.detail]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind) + variant * 77
	var leaf: Color = t.leaf
	var leaf2: Color = t.leaf2
	var wood: Color = t.wood
	var stone: Color = t.stone
	match kind:
		"tree":
			k.tube(Vector3(0, 1.6, 0), 0.45, 0.28, 3.2, wood, Vector3.ZERO, 8)
			for i in 3:
				var a := TAU * i / 3.0 + variant
				k.tube(Vector3(cos(a) * 0.4, 0.15, sin(a) * 0.4), 0.22, 0.06, 0.7, wood, Vector3(sin(a) * 55, 0, -cos(a) * 55), 6)
			k.ball(Vector3(0, 3.9, 0), Vector3(1.8, 1.3, 1.8), leaf, Vector3.ZERO, 10, leaf2)
			for i in 4:
				var a := TAU * i / 4.0 + variant * 0.7
				k.ball(Vector3(cos(a) * 1.3, 3.4 + r.randf() * 0.6, sin(a) * 1.3), Vector3(1.0, 0.8, 1.0), leaf.darkened(r.randf() * 0.15), Vector3.ZERO, 8, leaf2)
		"palm":
			var p := Vector3.ZERO
			for i in 5:
				var n := p + Vector3(0.09 * i, 0.85, 0)
				k.tube((p + n) / 2.0, 0.3 - i * 0.025, 0.27 - i * 0.025, 0.95, wood.lightened((i % 2) * 0.12), Vector3(0, 0, -6 * i), 8)
				p = n
			for i in 7:
				var a := TAU * i / 7.0 + variant * 0.4
				var mid := p + Vector3(cos(a) * 1.2, 0.5, sin(a) * 1.2)
				k.blade(p, mid, 0.38, 0.06, leaf)
				k.blade(mid, mid + Vector3(cos(a) * 1.1, -0.8, sin(a) * 1.1), 0.34, 0.05, leaf2)
			for i in 3:
				k.ball(p + Vector3(cos(i * 2.1) * 0.25, -0.15, sin(i * 2.1) * 0.25), Vector3.ONE * 0.19, wood.darkened(0.25), Vector3.ZERO, 8)
		"bush":
			for i in 4:
				k.ball(Vector3(r.randf_range(-0.6, 0.6), 0.35, r.randf_range(-0.6, 0.6)), Vector3.ONE * r.randf_range(0.4, 0.7), leaf.lerp(leaf2, r.randf()), Vector3.ZERO, 8)
		"fern":
			for i in 8:
				var a := TAU * i / 8.0
				k.blade(Vector3.ZERO, Vector3(cos(a) * 0.9, r.randf_range(0.5, 0.9), sin(a) * 0.9), 0.2, 0.04, leaf if i % 2 == 0 else leaf2)
		"rock":
			for i in 3:
				k.ball(Vector3(r.randf_range(-0.5, 0.5), 0.3, r.randf_range(-0.5, 0.5)), Vector3(r.randf_range(0.4, 0.9), r.randf_range(0.3, 0.8), r.randf_range(0.4, 0.9)), stone.darkened(r.randf() * 0.2), Vector3(0, r.randf() * 90, r.randf() * 20), 7)
		"flower":
			var petals := Color("ff5d8f") if variant == 0 else Color("ffd23f")
			for i in 3:
				var at := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
				k.tube(at + Vector3(0, 0.22, 0), 0.03, 0.03, 0.44, leaf, Vector3.ZERO, 5)
				for j in 5:
					var a := TAU * j / 5.0
					k.ball(at + Vector3(cos(a) * 0.1, 0.46, sin(a) * 0.1), Vector3(0.1, 0.04, 0.1), petals, Vector3.ZERO, 6)
				k.ball(at + Vector3(0, 0.48, 0), Vector3(0.07, 0.05, 0.07), Color.WHITE, Vector3.ZERO, 6)
		"mushroom":
			var cap := Color("ef476f") if variant == 0 else leaf2
			k.tube(Vector3(0, 0.45, 0), 0.22, 0.14, 0.9, Color("f3e9d2"), Vector3.ZERO, 8)
			k.ball(Vector3(0, 0.95, 0), Vector3(0.7, 0.35, 0.7), cap, Vector3.ZERO, 12)
			for i in 5:
				var a := TAU * i / 5.0
				k.ball(Vector3(cos(a) * 0.42, 1.16, sin(a) * 0.42), Vector3(0.1, 0.05, 0.1), Color.WHITE, Vector3.ZERO, 6)
		"crystal":
			var cols: Array = [Color("43e8ff"), Color("c77dff")]
			var c: Color = cols[variant]
			for i in 5:
				var tilt := Vector3(r.randf_range(-30, 30), 0, r.randf_range(-30, 30))
				var h := r.randf_range(0.8, 2.2)
				var at := Vector3(r.randf_range(-0.5, 0.5), h * 0.4, r.randf_range(-0.5, 0.5))
				k.tube(at, 0.22, 0.16, h, c.darkened(r.randf() * 0.25), tilt, 6, c.lightened(0.5))
				k.cone(at + Basis.from_euler(tilt * PI / 180.0).y * (h / 2.0 + 0.15), 0.16, 0.32, c.lightened(0.4), tilt, 6)
		"pillar", "broken_pillar":
			var h := 5.0 if kind == "pillar" else 1.6 + variant
			k.box(Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.4), stone.darkened(0.15))
			k.tube(Vector3(0, 0.5 + h / 2.0, 0), 0.52, 0.45, h, stone, Vector3.ZERO, 10)
			if kind == "pillar":
				k.box(Vector3(0, h + 0.7, 0), Vector3(1.4, 0.45, 1.4), stone.darkened(0.15))
			else:
				k.ball(Vector3(0.1, h + 0.5, 0), Vector3(0.45, 0.25, 0.4), stone.darkened(0.1), Vector3(0, 0, 18), 7)
				k.ball(Vector3(0.9, 0.3, 0.4), Vector3(0.5, 0.32, 0.45), stone, Vector3(0, 30, 10), 7)
			k.ball(Vector3(-0.3, 1.1, 0.42), Vector3(0.25, 0.5, 0.12), leaf, Vector3.ZERO, 7)
		"arch":
			for side in [-1.0, 1.0]:
				for i in 5:
					k.box(Vector3(side * 4.2, 0.55 + i * 1.05, 0), Vector3(1.3, 1.0, 1.3), stone.darkened(r.randf() * 0.18), Vector3(0, r.randf_range(-5, 5), 0))
			for i in 9:
				var x := -4.2 + i * 1.05
				k.box(Vector3(x, 5.8 + sin(PI * i / 8.0) * 0.9, 0), Vector3(1.1, 1.0, 1.4), stone.darkened(r.randf() * 0.18))
			k.ball(Vector3(0, 6.7, 0.75), Vector3(0.5, 0.5, 0.2), Color("43e8ff"), Vector3.ZERO, 8)
		"stalagmite", "stalactite":
			var flip := 1.0 if kind == "stalagmite" else -1.0
			for i in 3:
				var h := r.randf_range(1.5, 3.5) / (1 + i * 0.4)
				k.cone(Vector3(i * 0.6 - 0.6, flip * h / 2.0, r.randf_range(-0.4, 0.4)), 0.5 / (1 + i * 0.3), h, stone.darkened(r.randf() * 0.25), Vector3(0 if flip > 0 else 180, 0, 0), 7)
		"vine":
			for i in 8:
				var at := Vector3(sin(i * 0.9) * 0.15, -i * 0.5, 0)
				k.tube(at, 0.05, 0.05, 0.55, leaf.darkened(0.2), Vector3.ZERO, 5)
				k.blade(at, at + Vector3(0.35 if i % 2 == 0 else -0.35, -0.15, 0.1), 0.14, 0.03, leaf2)
		"cliff":
			for i in 6:
				var s := Vector3(r.randf_range(2.0, 3.5), r.randf_range(3.0, 6.5), r.randf_range(2.0, 3.5))
				k.ball(Vector3(r.randf_range(-2, 2), s.y * 0.4, r.randf_range(-3, 3)), s, stone.lerp(t.dirt, 0.5).darkened(r.randf() * 0.2), Vector3(0, r.randf() * 180, r.randf_range(-10, 10)), 8)
			for i in 3:
				k.ball(Vector3(r.randf_range(-2, 2), r.randf_range(3.5, 5.5), r.randf_range(-2, 2)), Vector3(1.6, 0.8, 1.6), leaf, Vector3.ZERO, 8, leaf2)
	var m := k.mesh(kind == "crystal")
	_cache[key] = m
	return m
