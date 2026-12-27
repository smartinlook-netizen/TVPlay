extends Node
## Moves between the dashboard and the games.

const DASHBOARD := "res://scenes/dashboard/dashboard.tscn"

var running := false        # a game is being played: tune the resolution, show FPS

func goto_dashboard() -> void:
	_go(DASHBOARD)

func goto_buchty() -> void:
	_go("res://scenes/buchty/buchty.tscn")

func goto_nepozvani() -> void:
	_go("res://scenes/nepozvani/nepozvani.tscn")

func goto_pol_kona() -> void:
	_go("res://scenes/pol_kona/pol_kona.tscn")

func goto_benchmark() -> void:
	_go("res://scenes/dashboard/benchmark.tscn")

func _go(scene: String) -> void:
	get_tree().paused = false
	running = false
	get_tree().change_scene_to_file.call_deferred(scene)
