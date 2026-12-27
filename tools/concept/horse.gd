extends Node3D
## Concept horse. Faces +X. A costume with two people inside, or (real = true) an actual horse.
## Options: front/back (leg swing), bend (rear half offset z), stretch, hop, neck (degrees), sausages, loot, real, coat, mane.

var o := {}
const DARK := Color("2b1c22")

## Smooth tube along points; radii per point, squash = height factor.
static func snake(k: MeshKit, pts: Array, radii: Array, c: Color, seg := 22) -> void:
	var fine: Array[Vector3] = []
	var rad: Array[float] = []
	var steps := 5
	for i in pts.size() - 1:
		for s in steps + (1 if i == pts.size() - 2 else 0):
			var t := float(s) / steps
			fine.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], t))
			rad.append(maxf(cubic_interpolate(radii[i], radii[i + 1], radii[maxi(i - 1, 0)], radii[mini(i + 2, pts.size() - 1)], t), 0.001))
	var base := k._v.size()
	var ref := Vector3.ZERO                # carried along so the tube never twists
	for i in fine.size():
		var d := (fine[mini(i + 1, fine.size() - 1)] - fine[maxi(i - 1, 0)]).normalized()
		if i == 0:
			ref = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		var side := (ref - d * ref.dot(d)).normalized()
		ref = side
		var up := side.cross(d)
		var slope := (rad[mini(i + 1, rad.size() - 1)] - rad[maxi(i - 1, 0)]) / maxf(fine[mini(i + 1, fine.size() - 1)].distance_to(fine[maxi(i - 1, 0)]), 0.001)
		for s in seg + 1:
			var a := TAU * s / seg
			var n := side * cos(a) + up * sin(a)
			k._v.append(fine[i] + n * rad[i])
			k._n.append((n - d * slope).normalized())
			k._c.append(c)
	for i in fine.size() - 1:
		for s in seg:
			var a := base + i * (seg + 1) + s
			var b := a + seg + 1
			k._i.append_array([a, a + 1, b, a + 1, b + 1, b])

func limb(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, c: Color) -> void:
	snake(k, [a, a.lerp(b, 0.5), b], [r0, (r0 + r1) / 2, r1], c, 14)

func _ready() -> void:
	var real: bool = o.get("real", false)
	var coat: Color = o.get("coat", Color("c98a4b"))
	var mane: Color = o.get("mane", Color("5b2f1e"))
	var st: float = o.get("stretch", 1.0)
	var bend: float = o.get("bend", 0.0)
	var hop: float = o.get("hop", 0.0)
	var f := Vector3(0.95 * st, 1.5 + hop, 0)
	var r := Vector3(-0.95 * st, 1.42, bend)
	var sag := 1.36 + hop * 0.4 - (st - 1.0) * 0.25
	var k := MeshKit.new()
	# Body: two people under one blanket, thin where nobody is.
	var waist := 0.52 if real else 0.5 - (st - 1.0) * 0.22
	snake(k, [r + Vector3(-0.56, -0.02, 0), r + Vector3(-0.5, 0, 0), r + Vector3(-0.2, 0.02, 0), r + Vector3(0.3, -0.02, 0), Vector3(0, sag, bend * 0.5), f + Vector3(-0.3, 0, 0), f + Vector3(0.18, 0.02, 0), f + Vector3(0.5, 0, 0), f + Vector3(0.58, 0, 0)],
		[0.0, 0.34, 0.57, 0.6, waist, 0.57, 0.57, 0.36, 0.0], coat, 26)
	if not real:
		# Stitches round the middle where the halves meet, and patches.
		for i in 14:
			var a := TAU * i / 14
			k.box(Vector3(0, sag + sin(a) * (waist + 0.01), bend * 0.5 + cos(a) * (waist + 0.01)), Vector3(0.2, 0.045, 0.045), Color("fff3d6"), Vector3(rad_to_deg(-a), 0, 0))
		k.box(r + Vector3(0.05, 0.12, 0.585), Vector3(0.42, 0.4, 0.05), Color("d9455a"), Vector3(-12, 0, 8))
		for i in 4:
			for s in [-1.0, 1.0]:
				k.box(r + Vector3(-0.1 + i * 0.1, 0.12 + s * 0.2, 0.61 - s * 0.045), Vector3(0.035, 0.09, 0.03), Color("fff3d6"), Vector3(-12, 0, 8))
	else:
		k.ball(r + Vector3(0.25, 0.12, 0.2), Vector3(0.36, 0.3, 0.41), Color("fff3e0"), Vector3.ZERO, 16)
	# Legs
	var trousers := [Color("39517e"), Color("7a3f8f")]
	var shoes := [Color("e8432f"), Color("37a86b")]
	for h in 2:
		var at: Vector3 = f if h == 0 else r
		var swing: float = o.get("front" if h == 0 else "back", 0.0)
		for s in [-1.0, 1.0]:
			var hip := at + Vector3(0, -0.4, s * 0.24)
			var foot := Vector3(at.x + s * swing * 0.62, 0.13 + maxf(s * swing, 0.0) * 0.42 + (hop if h == 0 else 0.0), at.z + s * 0.27)
			var knee := (hip + foot) / 2 + Vector3(0.16 * absf(swing) + 0.04, 0.05, 0)
			var c: Color = coat.darkened(0.08) if real else trousers[h]
			snake(k, [hip + Vector3(0, 0.1, 0), hip, knee, foot + Vector3(-0.02, 0.08, 0)], [0.2, 0.22, 0.17, 0.12 if real else 0.16], c, 14)
			if real:
				k.tube(foot + Vector3(0, -0.02, 0), 0.17, 0.13, 0.22, DARK, Vector3.ZERO, 12)
			else:
				k.tube(foot + Vector3(0, 0.14, 0), 0.135, 0.135, 0.1, Color.WHITE, Vector3.ZERO, 12)
				k.ball(foot + Vector3(0.1, -0.02, 0), Vector3(0.27, 0.13, 0.15), shoes[h], Vector3(0, 0, 14 * swing * s), 14)
				k.ball(foot + Vector3(0.1, -0.1, 0), Vector3(0.28, 0.05, 0.16), Color.WHITE, Vector3(0, 0, 14 * swing * s), 12)
				# Costume ends in a frayed hem above the knees.
				k.lathe(Transform3D(Basis.IDENTITY, hip + Vector3(0, -0.22, 0)), PackedVector2Array([Vector2(0.31, 0), Vector2(0.28, 0.2), Vector2(0.2, 0.42)]), coat, 16)
				for i in 9:
					var a := TAU * i / 9
					k.cone(hip + Vector3(cos(a) * 0.3, -0.27, sin(a) * 0.3), 0.09, 0.16, coat, Vector3(180, 0, 0), 5)
	# People looking out of the costume
	if not real:
		for h in 2:
			var at := f + Vector3(0.12, 0.02, 0.5) if h == 0 else r + Vector3(-0.3, 0.02, 0.5)
			if h == 1:
				at = r + Vector3(0.44, 0.1, 0.5)
			k.ball(at, Vector3(0.25, 0.17, 0.13), DARK, Vector3.ZERO, 16)
			for s in [-1.0, 1.0]:
				k.ball(at + Vector3(s * 0.1, 0.01, 0.1), Vector3(0.09, 0.1, 0.06), Color.WHITE, Vector3.ZERO, 12)
				k.ball(at + Vector3(s * 0.1 + (0.03 if h == 0 else -0.03), 0.0, 0.15), Vector3(0.038, 0.045, 0.02), DARK, Vector3.ZERO, 8)
		if o.get("loot", false):                 # the rear one grabs a hen through a hole
			var hand := r + Vector3(-0.2, 1.05, 0.75)
			limb(k, r + Vector3(-0.2, 0.1, 0.4), hand, 0.13, 0.11, Color("7a3f8f"))
			k.ball(hand, Vector3.ONE * 0.14, Color("f2b891"), Vector3.ZERO, 12)
	# Tail
	var tb := r + Vector3(-0.52, 0.2, 0)
	var tw: float = o.get("tail", 0.3)
	snake(k, [tb, tb + Vector3(-0.28, 0.2 + tw * 0.4, 0), tb + Vector3(-0.55, 0.05 + tw, 0.05), tb + Vector3(-0.72, -0.45 + tw, 0.1), tb + Vector3(-0.78, -0.75 + tw, 0.1)], [0.06, 0.13, 0.19, 0.13, 0.0], mane, 12)
	if not real:
		k.box(tb + Vector3(0.0, 0.02, 0), Vector3(0.16, 0.26, 0.26), Color("e9e2d2"), Vector3(0, 0, 20))     # taped on
	add_child(k.instance())

	# Neck and head round the shoulder, so the head can go down.
	k = MeshKit.new()
	snake(k, [Vector3(-0.18, -0.1, 0), Vector3(0.12, 0.3, 0), Vector3(0.36, 0.78, 0), Vector3(0.52, 1.14, 0)], [0.4, 0.38, 0.29, 0.25], coat, 20)
	var h := Vector3(0.6, 1.3, 0)
	k.ball(h, Vector3(0.36, 0.35, 0.31), coat, Vector3.ZERO, 20)
	snake(k, [h + Vector3(0.05, 0.02, 0), h + Vector3(0.4, -0.13, 0), h + Vector3(0.72, -0.24, 0), h + Vector3(0.94, -0.28, 0), h + Vector3(1.0, -0.29, 0)], [0.32, 0.27, 0.27, 0.2, 0.0], Color("fbe3bd") if not real else coat.lightened(0.12), 20)
	for s in [-1.0, 1.0]:
		k.ball(h + Vector3(0.95, -0.17, s * 0.13), Vector3(0.05, 0.06, 0.05), DARK, Vector3.ZERO, 8)
		var pop := 1.0 if real else 1.35
		k.ball(h + Vector3(0.2, 0.18, s * 0.21), Vector3(0.15, 0.17, 0.14) * pop, Color.WHITE, Vector3.ZERO, 18)
		var look: Vector2 = o.get("eye", Vector2.ZERO)
		var odd := (0.05 if s > 0 else -0.05) if not real else 0.0      # costume eyes do not agree
		k.ball(h + Vector3(0.24 + look.x * 0.05, 0.17 + odd + look.y * 0.05, s * (0.21 + 0.135 * pop)), Vector3(0.065, 0.075, 0.03) * pop, DARK, Vector3.ZERO, 12)
		if real:
			k.ball(h + Vector3(0.2, 0.25, s * 0.225), Vector3(0.165, 0.11, 0.15), coat.darkened(0.12), Vector3.ZERO, 12)
		snake(k, [h + Vector3(-0.08, 0.28, s * 0.17), h + Vector3(-0.1, 0.5, s * 0.25), h + Vector3(-0.05, 0.7, s * 0.24)] if real or s < 0 else [h + Vector3(-0.08, 0.28, s * 0.17), h + Vector3(-0.12, 0.52, s * 0.3), h + Vector3(-0.1, 0.38, s * 0.5)], [0.1, 0.13, 0.01], coat.darkened(0.06), 12)
	for i in 7:                                  # mane
		var p := Vector3(-0.28, 0.35, 0).lerp(Vector3(0.38, 1.62, 0), i / 6.0)
		k.ball(p + Vector3(-0.05, 0, 0.04 * (i % 2)), Vector3(0.17, 0.2, 0.14), mane, Vector3(0, 0, 30), 12)
	k.ball(h + Vector3(0.12, 0.4, 0), Vector3(0.22, 0.13, 0.15), mane, Vector3(0, 0, -20), 12)
	# Mouth: big teeth
	if not real:
		k.ball(h + Vector3(0.78, -0.4, 0), Vector3(0.23, 0.1, 0.17), Color("7a1f2b"), Vector3(0, 0, -10), 14)
	if not real:
		for i in 4:
			k.box(h + Vector3(0.66 + i * 0.09, -0.4 - i * 0.018, 0.205 - i * 0.02), Vector3(0.08, 0.16, 0.07), Color("fffdf2"), Vector3(0, -8 * i, 0))
	var m := h + Vector3(0.82, -0.46, 0.12)
	if o.get("sausages", false):
		var p := m
		var dir := Vector3(0.1, -0.16, 0.16)
		for i in 7:
			var q: Vector3 = p + dir
			snake(k, [p, p.lerp(q, 0.15), p.lerp(q, 0.5), p.lerp(q, 0.85), q], [0.02, 0.085, 0.1, 0.085, 0.02], Color("a8402c"), 12)
			p = q
			dir = Vector3(-0.27, [-0.13, -0.08, 0.05, 0.11, 0.04, -0.08, 0][i], 0.03)
	if o.get("grass", false):
		for i in 5:
			k.cone(m + Vector3(-0.05 + i * 0.05, -0.05, 0), 0.03, 0.35, Color("5da641"), Vector3(0, 0, -60 + i * 30), 5)
	var head := k.instance()
	head.position = f + Vector3(0.3, 0.2, 0)
	head.rotation_degrees = Vector3(0, o.get("turn", 0.0), o.get("neck", 0.0))
	add_child(head)
