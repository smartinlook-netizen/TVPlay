class_name MovingPlatform
extends AnimatableBody3D
## Glides between two points, pausing at each end; carries the player.

const THICK := 0.5
const PAUSE := 0.8

var point_a := Vector3.ZERO   # top-surface centres
var point_b := Vector3.ZERO
var size := Vector2(3, 3)
var speed := 3.0
var style := "wood"
var theme: Dictionary
var _t := 0.0

func _ready() -> void:
	add_to_group("resettable")
	collision_layer = PlayerController.LAYER_WORLD
	collision_mask = 0
	sync_to_physics = true
	Gp.box_shape(self, Vector3(size.x, THICK, size.y))
	var base: Color = theme.wood if style == "wood" else (theme.stone if style == "stone" else theme.grass)
	var sz := size
	Gp.part(self, "mplat_%s_%s_%s" % [size, style, base.to_html()], func(k: MeshKit):
		var n := maxi(1, int(sz.y / 0.7))
		for i in n:
			k.box(Vector3(0, THICK / 2.0 - 0.1, -sz.y / 2.0 + (i + 0.5) * sz.y / n), Vector3(sz.x, 0.2, sz.y / n - 0.07), base.darkened((i % 3) * 0.07))
		k.box(Vector3(0, -0.07, 0), Vector3(sz.x - 0.2, 0.3, sz.y - 0.2), base.darkened(0.4))
		# Bright corner studs mark it as a moving platform.
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.ball(Vector3(x * (sz.x / 2.0 - 0.2), THICK / 2.0, z * (sz.y / 2.0 - 0.2)), Vector3(0.15, 0.08, 0.15), Color("43e8ff"), Vector3.ZERO, 8))

func travel_time() -> float:
	return maxf(point_a.distance_to(point_b) / maxf(speed, 0.1), 0.1)

func _physics_process(dt: float) -> void:
	_t += dt
	var tr := travel_time()
	var c := fmod(_t, 2.0 * (tr + PAUSE))
	var f := 0.0
	if c >= PAUSE:
		if c < PAUSE + tr:
			f = smoothstep(0.0, 1.0, (c - PAUSE) / tr)
		elif c < 2.0 * PAUSE + tr:
			f = 1.0
		else:
			f = 1.0 - smoothstep(0.0, 1.0, (c - 2.0 * PAUSE - tr) / tr)
	position = point_a.lerp(point_b, f) - Vector3.UP * THICK / 2.0

func reset() -> void:
	_t = 0.0
