extends Node
## Entry point. "-- --level=w1l2" jumps straight into a level for testing.

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			LevelManager.goto_level(a.trim_prefix("--level="))
			return
	LevelManager.goto_dashboard()
