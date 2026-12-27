class_name FallingPlatform
extends StaticBody3D
## Shakes when stood on, drops, and comes back. `position` is the top surface.

const SHAKE_TIME := 0.7
const GONE_TIME := 3.0

enum State { IDLE, SHAKING, FALLING }

var size := Vector2(3, 3)
var theme: Dictionary
var state := State.IDLE
var _t := 0.0
var _v := 0.0
var _visual: MeshInstance3D

func _ready() -> void:
	add_to_group("resettable")
	collision_layer = PlayerController.LAYER_WORLD
	collision_mask = 0
	Gp.box_shape(self, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0))
	var sz := size
	var col: Color = theme.stone
	_visual = Gp.part(self, "fplat_%s_%s" % [size, col.to_html()], func(k: MeshKit):
		var nx := maxi(2, int(sz.x / 1.3))
		var nz := maxi(2, int(sz.y / 1.3))
		for ix in nx:
			for iz in nz:
				var tile := Vector3(sz.x / nx - 0.1, 0.4, sz.y / nz - 0.1)
				k.box(Vector3(-sz.x / 2.0 + (ix + 0.5) * sz.x / nx, -0.2, -sz.y / 2.0 + (iz + 0.5) * sz.y / nz), tile,
					col.lerp(Color("b0602c"), 0.65).darkened(((ix + iz) % 2) * 0.14))
				# Cracks warn that it will not hold.
				var mid := Vector3(-sz.x / 2.0 + (ix + 0.5) * sz.x / nx, 0.0, -sz.y / 2.0 + (iz + 0.5) * sz.y / nz)
				for c in 3:
					k.box(mid + Vector3((c - 1) * 0.16, 0.005, (c - 1) * 0.2), Vector3(0.05, 0.012, 0.34), Color("3a2416"), Vector3(0, 35.0 - c * 35.0 + (ix + iz) * 50.0, 0))
		k.box(Vector3(0, -0.46, 0), Vector3(sz.x * 0.6, 0.14, sz.y * 0.6), col.darkened(0.45)))

func _physics_process(dt: float) -> void:
	match state:
		State.IDLE:
			var p := Gp.player(self)
			if p and not p.dead and p.is_on_floor() and _standing(p):
				state = State.SHAKING
				_t = SHAKE_TIME
				AudioManager.play_at("crumble", get_parent(), global_position)
		State.SHAKING:
			_t -= dt
			_visual.position = Vector3(sin(_t * 61.0) * 0.07, -0.05, cos(_t * 47.0) * 0.07)
			if _t <= 0.0:
				state = State.FALLING
				_t = GONE_TIME
				_v = 0.0
				collision_layer = 0
				Fx.burst(get_parent(), global_position, theme.stone, 10, 2.0, 0.2)
		State.FALLING:
			_t -= dt
			if _visual.visible:
				_v += 25.0 * dt
				_visual.position.y -= _v * dt
				if _visual.position.y < -14.0:
					_visual.hide()
			if _t <= 0.0:
				var p := Gp.player(self)
				if p == null or not Gp.in_box(p, global_position + Vector3(0, -0.2, 0), Vector3(size.x / 2.0, 0.3, size.y / 2.0)):
					reset()

func _standing(p: PlayerController) -> bool:
	var rel := p.global_position - global_position
	return absf(rel.x) < size.x / 2.0 + 0.2 and absf(rel.z) < size.y / 2.0 + 0.2 and absf(rel.y) < 0.25

func reset() -> void:
	state = State.IDLE
	collision_layer = PlayerController.LAYER_WORLD
	_visual.position = Vector3.ZERO
	_visual.show()
