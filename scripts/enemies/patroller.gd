class_name Patroller
extends EnemyBase
## Walks back and forth between two points.

var point_a := Vector3.ZERO
var point_b := Vector3.ZERO
var speed := 2.2
var pause := 0.0      # > 0 freezes the walk (stunned)
var _to_b := true

func think(_player: PlayerController, dt: float) -> void:
	if pause > 0.0:
		pause -= dt
		return
	var goal := point_b if _to_b else point_a
	position = position.move_toward(goal, speed * dt)
	face(goal - position, dt)
	if position.distance_squared_to(goal) < 0.01:
		_to_b = not _to_b

func on_reset() -> void:
	_to_b = true
	pause = 0.0
