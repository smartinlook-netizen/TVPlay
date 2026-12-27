extends Node3D
## Concept wedding guest. Front is +Z. Options: teta, skin, cloth, accent, hair, hair_style,
## hl/hr (hand targets), look (head turn in degrees), tilt, mood, hold, veil.

var o := {}

const DARK := Color("2b1c22")

func limb(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, c: Color) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	k.lathe(Transform3D(Basis(x, d, x.cross(y)), a), PackedVector2Array([Vector2(0, -0.03), Vector2(r0, 0.0), Vector2((r0 + r1) / 2, 0.5), Vector2(r1, 1.0), Vector2(0, 1.03)]), c, 12)

func _ready() -> void:
	var teta: bool = o.get("teta", false)
	var skin: Color = o.get("skin", Color("f2b891"))
	var cloth: Color = o.get("cloth", Color("39517e"))
	var accent: Color = o.get("accent", Color("d63c3c"))
	var hl: Vector3 = o.get("hl", Vector3(-0.5, 0.72, 0.12))
	var hr: Vector3 = o.get("hr", Vector3(0.5, 0.72, 0.12))
	var step: float = o.get("step", 0.0)
	var k := MeshKit.new()
	for s in [-1.0, 1.0]:
		var foot := Vector3(s * 0.16, 0.08 + maxf(s * step, 0.0) * 0.5, 0.06 + s * step * 0.5)
		k.ball(foot, Vector3(0.12, 0.085, 0.2), accent if teta else DARK, Vector3.ZERO, 12)
		limb(k, foot + Vector3(0, 0.03, -0.05), Vector3(s * 0.14, 0.62, 0), 0.075 if teta else 0.12, 0.09 if teta else 0.15, skin if teta else cloth.darkened(0.3))
	if teta:
		var long: bool = o.get("veil", false)
		k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.88)), Vector3.ZERO), PackedVector2Array([Vector2(0, 0.06 if long else 0.34), Vector2(0.72 if long else 0.5, 0.05 if long else 0.33), Vector2(0.5 if long else 0.44, 0.55), Vector2(0.31, 0.88), Vector2(0.36, 1.1), Vector2(0.3, 1.26), Vector2(0.12, 1.34), Vector2(0, 1.35)]), cloth, 26)
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.15, 1.1, 0.2), Vector3(0.17, 0.15, 0.15), cloth, Vector3.ZERO, 14)
		if not long:
			for row in 3:          # flowers on the dress
				for i in 9:
					var a := TAU * (i + row * 0.5) / 9
					var r: float = [0.475, 0.42, 0.355][row]
					k.ball(Vector3(cos(a) * r, 0.42 + row * 0.17, sin(a) * r * 0.88), Vector3.ONE * 0.05, accent if i % 2 else Color("fff3d6"), Vector3.ZERO, 7)
			k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.88)), Vector3.ZERO), PackedVector2Array([Vector2(0.33, 0.85), Vector2(0.335, 0.93), Vector2(0.31, 0.93)]), accent, 24)
		for i in 11:                # pearls
			var a := PI * i / 10.0
			k.ball(Vector3(cos(a) * 0.17, 1.28 - sin(a) * 0.08, sin(a) * 0.22 + 0.02), Vector3.ONE * 0.032, Color("fffaf0"), Vector3.ZERO, 7)
	else:
		k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 0.92)), Vector3(0, 0, 0.03)), PackedVector2Array([Vector2(0, 0.5), Vector2(0.33, 0.52), Vector2(0.45, 0.72), Vector2(0.46, 0.86), Vector2(0.38, 1.1), Vector2(0.29, 1.25), Vector2(0.12, 1.34), Vector2(0, 1.35)]), cloth, 26)
		k.ball(Vector3(0, 0.98, 0.21), Vector3(0.17, 0.35, 0.255), Color("fbf7ee"), Vector3(-8, 0, 0), 16)      # shirt
		for s in [-1.0, 1.0]:      # lapels
			k.box(Vector3(s * 0.165, 1.07, 0.375), Vector3(0.1, 0.32, 0.03), cloth.lightened(0.07), Vector3(-24, s * 18, s * 16))
			k.ball(Vector3(s * 0.06, 1.3, 0.24), Vector3(0.07, 0.035, 0.05), Color("fbf7ee"), Vector3(0, 0, s * -25), 8)
		k.ball(Vector3(0, 1.24, 0.34), Vector3(0.05, 0.045, 0.04), accent, Vector3.ZERO, 8)
		k.box(Vector3(0, 1.02, 0.452), Vector3(0.1, 0.34, 0.03), accent, Vector3(-13, 0, 0))
		k.cone(Vector3(0, 0.82, 0.49), 0.075, 0.1, accent, Vector3(180, 0, 0), 6)
		k.ball(Vector3(0.27, 1.12, 0.3), Vector3(0.05, 0.05, 0.03), Color("ffffff"), Vector3.ZERO, 8)                   # wedding ribbon
		k.box(Vector3(0.27, 1.04, 0.33), Vector3(0.03, 0.12, 0.012), Color("ffffff"), Vector3(-15, 0, 10))
	for s in [-1.0, 1.0]:
		var hand: Vector3 = hl if s < 0 else hr
		var sh := Vector3(s * (0.3 if teta else 0.35), 1.18, 0.02)
		var mid := (sh + hand) / 2.0
		var bend := maxf(0.62 - sh.distance_to(hand), 0.0) * 0.6 + 0.05
		mid += Vector3(s * bend, -bend * 0.7, -bend * 0.4)
		var sleeve := skin if teta and not o.get("veil", false) else cloth
		k.ball(sh, Vector3(0.14, 0.13, 0.14), cloth, Vector3.ZERO, 12)
		limb(k, sh, mid, 0.115, 0.095, sleeve)
		limb(k, mid, hand, 0.095, 0.08, sleeve)
		k.ball(mid, Vector3.ONE * 0.096, sleeve, Vector3.ZERO, 10)
		var big: float = o.get("big_hand", 1.0) if s > 0 else 1.0
		k.ball(hand, Vector3(0.105, 0.115, 0.1) * big, skin, Vector3.ZERO, 12)
		if big > 1.0:              # spread fingers for the slap
			var out := (hand - mid).normalized()
			for f in 4:
				limb(k, hand, hand + (out + Vector3.UP * (f - 1.2) * 0.33).normalized() * 0.31, 0.065, 0.05, skin)
			limb(k, hand, hand + Vector3(0.1, 0.24, 0), 0.06, 0.05, skin)
	match o.get("hold", ""):
		"glass":
			k.tube(hr + Vector3(0, 0.16, 0.05), 0.05, 0.08, 0.2, Color("ffd66b"), Vector3.ZERO, 10)
		"plate":
			k.tube(hr + Vector3(0, 0.1, 0.05), 0.17, 0.24, 0.05, Color.WHITE, Vector3.ZERO, 16)
			k.ball(hr + Vector3(0, 0.15, 0.05), Vector3(0.18, 0.05, 0.13), Color("d9932f"), Vector3.ZERO, 10)
		"bag":
			k.box(hl + Vector3(0, -0.2, 0), Vector3(0.12, 0.2, 0.26), accent.darkened(0.2))
		"camera":
			k.box(Vector3(0, 1.6, 0.52), Vector3(0.36, 0.24, 0.2), DARK)
			k.tube(Vector3(0, 1.6, 0.68), 0.1, 0.12, 0.16, Color("55606e"), Vector3(90, 0, 0), 14)
			k.box(Vector3(0, 1.79, 0.52), Vector3(0.18, 0.14, 0.12), Color("f7f3e6"))
		"accordion":
			for i in 7:
				k.box(Vector3(-0.27 + i * 0.09, 0.98, 0.5), Vector3(0.05, 0.5 - 0.04 * (i % 2), 0.26 - 0.04 * (i % 2)), Color("c92f3c") if i % 2 else Color("8e1d2b"))
			k.box(Vector3(-0.38, 0.98, 0.5), Vector3(0.15, 0.58, 0.32), Color("b5202f"))
			k.box(Vector3(0.38, 0.98, 0.5), Vector3(0.15, 0.58, 0.32), Color("b5202f"))
			for i in 6:
				k.box(Vector3(0.4, 0.78 + i * 0.08, 0.67), Vector3(0.12, 0.055, 0.03), Color.WHITE if i % 2 else DARK)
	add_child(k.instance())

	# Head, built around its own centre so it can turn.
	k = MeshKit.new()
	k.tube(Vector3(0, -0.3, 0), 0.12, 0.12, 0.2, skin.darkened(0.08))
	k.ball(Vector3.ZERO, Vector3(0.33, 0.35, 0.32), skin, Vector3.ZERO, 20)
	k.ball(Vector3(0, -0.15, 0.05), Vector3(0.29, 0.2, 0.27), skin, Vector3.ZERO, 16)       # jowls
	var red := skin.lerp(Color("e2503f"), 0.42)
	k.ball(Vector3(0, -0.02, 0.35), Vector3(0.075, 0.07, 0.08) if teta else Vector3(0.11, 0.1, 0.11), red, Vector3.ZERO, 12)
	var shut: bool = o.get("mood", "") == "hit"
	var hair: Color = o.get("hair", Color("5b3a29"))
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.33, -0.02, 0), Vector3(0.05, 0.09, 0.07), red, Vector3.ZERO, 8)
		k.ball(Vector3(s * 0.22, -0.1, 0.235), Vector3(0.08, 0.06, 0.05), red, Vector3.ZERO, 9)
		if shut:
			for r in [-32.0, 32.0]:
				k.box(Vector3(s * 0.13, 0.1 + signf(r) * s * -0.02, 0.32), Vector3(0.17, 0.045, 0.06), DARK, Vector3(0, s * 14, r))
		else:
			k.ball(Vector3(s * 0.12, 0.09, 0.262), Vector3(0.105, 0.12, 0.075), Color.WHITE, Vector3.ZERO, 14)
			var eye: Vector2 = o.get("eye", Vector2.ZERO)
			k.ball(Vector3(s * 0.112 + eye.x * 0.05, 0.085 + eye.y * 0.04, 0.325), Vector3(0.046, 0.056, 0.026), DARK, Vector3.ZERO, 10)
			if teta:
				k.ball(Vector3(s * 0.12, 0.165, 0.275), Vector3(0.11, 0.05, 0.07), accent.lerp(Color("5fa8d8"), 0.6), Vector3.ZERO, 10)
				k.ball(Vector3(s * 0.33, -0.15, 0.03), Vector3.ONE * 0.045, Color("ffd34d"), Vector3.ZERO, 8)
			var angry := 24.0 if o.get("mood", "") == "angry" else -8.0
			k.box(Vector3(s * 0.13, 0.245, 0.285), Vector3(0.18, 0.05 if not teta else 0.03, 0.05), hair.darkened(0.2), Vector3(0, s * 14, s * angry))
	if shut or o.get("mood", "") in ["angry", "sing", "wow"]:
		k.ball(Vector3(0, -0.21, 0.265), Vector3(0.12, 0.1, 0.07), Color("7a1f2b"), Vector3.ZERO, 12)
		k.box(Vector3(0, -0.15, 0.315), Vector3(0.13, 0.03, 0.03), Color.WHITE)
	elif teta:
		k.ball(Vector3(0, -0.18, 0.3), Vector3(0.09, 0.04, 0.04), Color("d42f4d"), Vector3.ZERO, 10)
	else:
		k.ball(Vector3(0, -0.21, 0.285), Vector3(0.09, 0.02, 0.03), Color("8c3a34"), Vector3.ZERO, 8)
	match o.get("hair_style", "perm" if teta else "ring"):
		"perm":
			for i in 26:
				var y := 1.0 - 1.25 * i / 25.0
				var a := i * 2.4
				var r := sqrt(maxf(1.0 - y * y, 0.0))
				var p := Vector3(cos(a) * r * 0.32, y * 0.33 + 0.08, sin(a) * r * 0.3 - 0.07)
				if p.z > 0.12 and p.y < 0.24:
					continue
				k.ball(p, Vector3.ONE * 0.13, hair.lightened(0.05 * (i % 3)), Vector3.ZERO, 9)
		"bun":
			k.ball(Vector3(0, 0.09, -0.05), Vector3(0.355, 0.33, 0.32), hair, Vector3.ZERO, 16)
			k.ball(Vector3(0, 0.42, -0.1), Vector3(0.17, 0.15, 0.17), hair.lightened(0.06), Vector3.ZERO, 12)
		"ring":                     # bald on top, a few brave hairs
			for i in 9:
				var a := PI + PI * i / 8.0
				k.ball(Vector3(cos(a) * 0.3, 0.03, sin(a) * 0.29 + 0.02), Vector3(0.09, 0.13, 0.09), hair, Vector3.ZERO, 8)
			for i in 3:
				k.box(Vector3(0, 0.352 - 0.004 * i, -0.09 + i * 0.07), Vector3(0.36, 0.018, 0.022), hair, Vector3(0, 6, 0))
		"slick":
			k.ball(Vector3(0, 0.12, -0.06), Vector3(0.35, 0.28, 0.31), hair, Vector3.ZERO, 16)
			k.ball(Vector3(0.05, 0.31, 0.12), Vector3(0.24, 0.08, 0.14), hair.lightened(0.05), Vector3(0, 0, -8), 12)
		"bald":
			pass
	if o.get("stache", not teta):
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.085, -0.125, 0.335), Vector3(0.12, 0.05, 0.05), hair, Vector3(0, s * 14, s * -14), 10)
	if o.get("veil", false):
		k.lathe(Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(0, -0.95, -0.42)), PackedVector2Array([Vector2(0.55, 0), Vector2(0.4, 0.75), Vector2(0.3, 1.2), Vector2(0.0, 1.38)]), Color("fdfbff"), 18)
		for i in 7:
			var a := PI * i / 6.0
			k.ball(Vector3(cos(a) * 0.29, 0.29 + sin(a) * 0.07, 0.1), Vector3.ONE * 0.065, Color("ff9fb5") if i % 2 else Color.WHITE, Vector3.ZERO, 8)
	var head := k.instance()
	head.position = o.get("head_at", Vector3(0, 1.66, 0.02))
	head.rotation_degrees = Vector3(o.get("nod", 0.0), o.get("look", 0.0), o.get("tilt", 0.0))
	head.scale = Vector3.ONE * 1.12
	add_child(head)
