extends LevelKit
## Empty floor that tests/test_gameplay.gd fills with objects.

func _init() -> void:
	level_id = "test_gp"

func build() -> void:
	platform(Vector3(0, 0, -40), 30, 100, "stone")
