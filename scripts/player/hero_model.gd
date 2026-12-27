class_name HeroModel
extends Node3D
## Tavi, the axolotl explorer. Original procedural model with a jointed rig,
## animated in code. Faces -Z. Feet at y = 0. Height about 1.6.

const SKIN := Color("ff8fa3")
const BELLY := Color("ffd9c7")
const GILL := Color("e83e8c")
const GILL_TIP := Color("ffb347")
const SCARF := Color("12b5a5")
const SHORTS := Color("2d5d9f")
const BOOT := Color("8a5a35")
const PACK := Color("f2c14e")
const EYE := Color("22223b")

enum Anim { IDLE, RUN, JUMP, FALL, LAND, SPIN, HURT, DEATH, VICTORY }

var anim: Anim = Anim.IDLE
var speed_ratio := 0.0
var _t := 0.0
var _anim_t := 0.0
var _blink := 2.0

var root: Node3D
var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var tail: Node3D
var scarf: Node3D
var gills: Array[Node3D] = []
var eyes: Node3D
var _whirl: MeshInstance3D

func _ready() -> void:
	_build()

func _joint(parent: Node3D, pos: Vector3, kit: MeshKit = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	if kit:
		n.add_child(kit.instance())
	return n

func _build() -> void:
	root = _joint(self, Vector3.ZERO)
	var bk := MeshKit.new()
	bk.ball(Vector3(0, 0.12, 0), Vector3(0.27, 0.30, 0.23), SKIN, Vector3.ZERO, 14)
	bk.ball(Vector3(0, 0.08, -0.09), Vector3(0.20, 0.23, 0.16), BELLY)
	bk.ball(Vector3(0, -0.08, 0), Vector3(0.26, 0.17, 0.22), SHORTS)
	bk.tube(Vector3(0, 0.36, 0), 0.22, 0.19, 0.11, SCARF, Vector3.ZERO, 14)
	bk.ball(Vector3(0, 0.14, 0.22), Vector3(0.18, 0.21, 0.13), PACK)
	bk.tube(Vector3(0, 0.34, 0.25), 0.07, 0.07, 0.34, GILL_TIP, Vector3(0, 0, 90), 8)
	body = _joint(root, Vector3(0, 0.55, 0), bk)

	var hk := MeshKit.new()
	hk.ball(Vector3(0, 0.30, 0), Vector3(0.46, 0.34, 0.38), SKIN, Vector3.ZERO, 18)
	hk.ball(Vector3(0, 0.20, -0.16), Vector3(0.32, 0.20, 0.26), BELLY, Vector3.ZERO, 14)
	hk.ball(Vector3(0, 0.17, -0.40), Vector3(0.13, 0.028, 0.04), Color("9b2c4d"))
	for sx in [-1.0, 1.0]:
		hk.ball(Vector3(sx * 0.29, 0.21, -0.27), Vector3(0.075, 0.045, 0.04), Color("ff5d7d"), Vector3(0, sx * -35, 0))
		hk.ball(Vector3(sx * 0.05, 0.26, -0.415), Vector3(0.012, 0.016, 0.012), Color("9b2c4d"), Vector3.ZERO, 6)
	# Explorer goggles pushed up on the forehead.
	hk.tube(Vector3(0, 0.53, -0.02), 0.39, 0.34, 0.08, BOOT, Vector3(-8, 0, 0), 16)
	for sx in [-1.0, 1.0]:
		hk.tube(Vector3(sx * 0.14, 0.56, -0.31), 0.10, 0.10, 0.07, PACK, Vector3(78, 0, 0), 12)
		hk.ball(Vector3(sx * 0.14, 0.565, -0.335), Vector3(0.075, 0.075, 0.04), Color("8ee3f5"), Vector3(-12, 0, 0))
	head = _joint(body, Vector3(0, 0.38, 0), hk)

	var ek := MeshKit.new()
	for sx in [-1.0, 1.0]:
		ek.ball(Vector3(sx * 0.19, 0.0, 0.0), Vector3(0.10, 0.125, 0.06), Color.WHITE, Vector3(0, sx * -22, 0), 12)
		ek.ball(Vector3(sx * 0.20, -0.005, -0.048), Vector3(0.062, 0.086, 0.03), EYE, Vector3(0, sx * -22, 0))
		ek.ball(Vector3(sx * 0.18, 0.035, -0.078), Vector3(0.022, 0.026, 0.012), Color.WHITE, Vector3.ZERO, 6)
	eyes = _joint(head, Vector3(0, 0.36, -0.335), ek)

	# Three frilly gills per side: the silhouette that reads from the sofa.
	for sx in [-1.0, 1.0]:
		for k in 3:
			var ang := deg_to_rad([48.0, 12.0, -22.0][k])
			var dir := Vector3(sx * cos(ang), sin(ang), 0.18).normalized()
			var gk := MeshKit.new()
			var length: float = [0.40, 0.44, 0.34][k]
			gk.blade(Vector3.ZERO, dir * length, 0.075, 0.04, GILL)
			for j in 3:
				var at := dir * length * (0.45 + 0.2 * j)
				gk.ball(at + Vector3(0, -0.045, 0), Vector3(0.035, 0.05, 0.02), GILL, Vector3.ZERO, 6)
			gk.ball(dir * length * 0.98, Vector3(0.055, 0.055, 0.035), GILL_TIP, Vector3.ZERO, 8)
			gills.append(_joint(head, Vector3(sx * 0.38, [0.40, 0.30, 0.19][k], 0.04), gk))

	for sx in [-1.0, 1.0]:
		var ak := MeshKit.new()
		ak.tube(Vector3(0, -0.13, 0), 0.062, 0.085, 0.28, SKIN)
		ak.ball(Vector3(0, -0.29, 0), Vector3(0.095, 0.09, 0.09), SKIN)
		for f in [-1.0, 0.0, 1.0]:
			ak.ball(Vector3(f * 0.05, -0.36, -0.02), Vector3(0.028, 0.045, 0.028), BELLY, Vector3.ZERO, 6)
		var arm := _joint(body, Vector3(sx * 0.27, 0.27, 0), ak)
		arm.rotation.z = sx * 0.35
		var lk := MeshKit.new()
		lk.tube(Vector3(0, -0.14, 0), 0.085, 0.11, 0.28, SKIN)
		lk.ball(Vector3(0, -0.33, -0.05), Vector3(0.14, 0.11, 0.20), BOOT)
		lk.tube(Vector3(0, -0.25, 0), 0.11, 0.11, 0.07, PACK)
		var leg := _joint(root, Vector3(sx * 0.14, 0.44, 0), lk)
		if sx < 0:
			arm_l = arm
			leg_l = leg
		else:
			arm_r = arm
			leg_r = leg

	var tk := MeshKit.new()
	tk.tube(Vector3(0, 0, 0.18), 0.13, 0.07, 0.36, SKIN, Vector3(90, 0, 0))
	tk.ball(Vector3(0, 0.02, 0.44), Vector3(0.045, 0.17, 0.22), GILL)
	tk.ball(Vector3(0, 0.02, 0.40), Vector3(0.065, 0.10, 0.20), SKIN)
	tail = _joint(body, Vector3(0, -0.08, 0.18), tk)

	var sk := MeshKit.new()
	sk.blade(Vector3.ZERO, Vector3(0.10, -0.05, 0.42), 0.10, 0.025, SCARF)
	sk.blade(Vector3.ZERO, Vector3(-0.06, -0.14, 0.34), 0.08, 0.02, SCARF.darkened(0.15))
	scarf = _joint(body, Vector3(0.08, 0.36, 0.19), sk)

	var wk := MeshKit.new()
	for k in 3:
		for j in 9:
			var a := TAU * k / 3.0 + j * 0.16
			wk.ball(Vector3(cos(a) * 0.85, 0.45 + k * 0.28, sin(a) * 0.85), Vector3(0.11, 0.035, 0.11) * (0.4 + j * 0.075), Color("fff3b0"), Vector3.ZERO, 6)
	_whirl = wk.instance(true)
	_whirl.visible = false
	add_child(_whirl)

func set_anim(a: Anim) -> void:
	if a != anim:
		anim = a
		_anim_t = 0.0

func _process(dt: float) -> void:
	_t += dt
	_anim_t += dt
	var k := 1.0 - exp(-18.0 * dt)
	var arm_lx := 0.0
	var arm_rx := 0.0
	var arm_z := 0.35
	var leg_lx := 0.0
	var leg_rx := 0.0
	var body_x := 0.0
	var body_y := 0.55
	var head_x := 0.0
	var scl := Vector3.ONE
	var tail_y := sin(_t * 2.2) * 0.25
	var scarf_x := 0.3
	match anim:
		Anim.IDLE:
			body_y += sin(_t * 2.4) * 0.012
			head_x = sin(_t * 1.2) * 0.04
			arm_lx = sin(_t * 2.4) * 0.06
			arm_rx = -arm_lx
		Anim.RUN:
			var phase := _t * (7.0 + 7.0 * speed_ratio)
			var sw := sin(phase) * lerpf(0.35, 1.0, speed_ratio)
			leg_lx = sw
			leg_rx = -sw
			arm_lx = -sw
			arm_rx = sw
			body_x = -0.22 * speed_ratio
			body_y += absf(cos(phase)) * 0.07 * speed_ratio
			head_x = 0.12 * speed_ratio
			tail_y = sin(phase) * 0.45
			scarf_x = -0.25 + sin(phase * 2.0) * 0.18
		Anim.JUMP:
			arm_lx = 2.4
			arm_rx = 2.4
			leg_lx = 0.7
			leg_rx = -0.35
			scl = Vector3(0.93, 1.09, 0.93)
			scarf_x = -0.6
		Anim.FALL:
			arm_z = 1.5 + sin(_t * 18.0) * 0.15
			leg_lx = -0.3
			leg_rx = 0.3
			scarf_x = 1.2
		Anim.LAND:
			var s := clampf(1.0 - _anim_t / 0.16, 0.0, 1.0)
			scl = Vector3(1.0 + 0.2 * s, 1.0 - 0.22 * s, 1.0 + 0.2 * s)
			arm_z = 0.35 + s
		Anim.SPIN:
			arm_z = 1.57
			leg_lx = 0.15
			leg_rx = -0.15
		Anim.HURT:
			arm_lx = 1.2
			arm_rx = 1.2
			arm_z = 1.2
			body_x = 0.45
			head_x = 0.3
		Anim.DEATH:
			body_x = minf(_anim_t * 4.0, 1.5)
			arm_z = 1.4
			scl = Vector3.ONE * maxf(1.0 - maxf(_anim_t - 0.7, 0.0) * 2.0, 0.05)
		Anim.VICTORY:
			arm_lx = 2.8
			arm_rx = 2.8
			arm_z = 0.6 + sin(_t * 9.0) * 0.35
			body_y += absf(sin(_t * 6.0)) * 0.16
			tail_y = sin(_t * 9.0) * 0.6
	arm_l.rotation.x = lerpf(arm_l.rotation.x, arm_lx, k)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, arm_rx, k)
	arm_l.rotation.z = lerpf(arm_l.rotation.z, -arm_z, k)
	arm_r.rotation.z = lerpf(arm_r.rotation.z, arm_z, k)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, leg_lx, k)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, leg_rx, k)
	body.rotation.x = lerpf(body.rotation.x, body_x, k)
	body.position.y = lerpf(body.position.y, body_y, k)
	head.rotation.x = lerpf(head.rotation.x, head_x, k)
	root.scale = root.scale.lerp(scl, k)
	tail.rotation.y = lerpf(tail.rotation.y, tail_y, k)
	scarf.rotation.x = lerpf(scarf.rotation.x, scarf_x, k)
	for i in gills.size():
		gills[i].rotation.z = sin(_t * (3.0 + speed_ratio * 8.0) + i * 0.9) * (0.07 + speed_ratio * 0.08)
		gills[i].rotation.y = lerpf(gills[i].rotation.y, (1.0 if i < 3 else -1.0) * -0.35 * speed_ratio, k)
	_blink -= dt
	eyes.scale.y = 0.12 if (_blink < 0.12 or anim == Anim.DEATH) else 1.0
	if _blink < 0.0:
		_blink = randf_range(1.5, 4.5)
	_whirl.visible = anim == Anim.SPIN
	if anim == Anim.SPIN:
		root.rotation.y += dt * 26.0
		_whirl.rotation.y -= dt * 19.0
	else:
		root.rotation.y = 0.0
