extends LevelBase
## Movement playground used by tests and screenshots.

func _init() -> void:
	level_id = "test"

func build() -> void:
	platform(Vector3(0, 0, -8), 10, 24)
	platform(Vector3(0, 0, -28), 6, 8, "stone")
	platform(Vector3(0, 1.5, -40), 6, 8, "wood")
	ramp(Vector3(0, 1.5, -44), Vector3(0, 4, -52), 5)
	platform(Vector3(0, 4, -60), 12, 16)
	scatter(["tree", "palm", "cliff"], 5, -70, 10, 18, -4.0, 70)
	scatter(["bush", "fern", "rock", "flower"], 3, -18, 3.8, 4.6, 0.0, 16, 0.8)
	water(-7, -30, 100)
