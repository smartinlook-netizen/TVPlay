class_name Rotator
extends Node3D
## Spinning log on a post: a bar reaching `arm_length` each way, 0.24..0.8 high.

const BAR_Y := 0.52
const BAR_R := 0.28

var arm_length := 3.0
var speed_deg := 90.0
var angle := 0.0
var _bar: Node3D

func _ready() -> void:
	add_to_group("resettable")
	var post := StaticBody3D.new()
	post.collision_layer = PlayerController.LAYER_WORLD
	post.collision_mask = 0
	Gp.cylinder_shape(post, 0.45, 1.15, Vector3(0, 0.575, 0))
	add_child(post)
	Gp.part(self, "rot_post", func(k: MeshKit):
		k.tube(Vector3(0, 0.58, 0), 0.52, 0.45, 1.15, Color("8c8674"), Vector3.ZERO, 12)
		k.ball(Vector3(0, 1.18, 0), Vector3(0.45, 0.2, 0.45), Color("ffd23f"), Vector3.ZERO, 12))
	_bar = Node3D.new()
	add_child(_bar)
	var l := arm_length
	Gp.part(_bar, "rot_bar_%s" % l, func(k: MeshKit):
		k.tube(Vector3(0, BAR_Y, 0), BAR_R, BAR_R, l * 2.0, Color("9c6536"), Vector3(0, 0, 90), 10)
		var i := 1.0
		while i < l:
			for s in [-1.0, 1.0]:
				k.tube(Vector3(s * i, BAR_Y, 0), BAR_R + 0.04, BAR_R + 0.04, 0.22, Color("d9b27a"), Vector3(0, 0, 90), 10)
			i += 1.1
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * l, BAR_Y, 0), Vector3(0.25, 0.42, 0.42), Color("e0453a"), Vector3.ZERO, 10))

func reset() -> void:
	angle = 0.0
	_bar.rotation.y = 0.0

func _physics_process(dt: float) -> void:
	angle = wrapf(angle + deg_to_rad(speed_deg) * dt, -PI, PI)
	_bar.rotation.y = angle
	var p := Gp.player(self)
	if p == null or p.dead:
		return
	var rel := p.global_position - global_position
	if rel.y > BAR_Y + BAR_R - 0.05 or rel.y + Gp.PLAYER_HEIGHT < BAR_Y - BAR_R:
		return
	var axis := Basis(Vector3.UP, angle).x
	var along := rel.dot(axis)
	if absf(along) > arm_length + 0.2:
		return
	var off := Vector3(rel.x, 0, rel.z) - axis * along
	if off.length() < BAR_R + Gp.PLAYER_RADIUS * 0.8:
		# Knock the player the way the bar is travelling.
		var push := Vector3.UP.cross(axis * along).normalized() * signf(speed_deg)
		p.take_damage(p.global_position - push)
