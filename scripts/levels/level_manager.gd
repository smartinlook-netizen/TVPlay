extends Node
## Level catalogue, unlock rules and scene changes.

# Test demo: one level per world, both open from the start. The other level
# scripts stay in the project and return to this list for the full game
# (w1l2, w1l3, w1boss with "grants": "double_jump", w2l2, w2l3).
const LEVELS: Array[Dictionary] = [
	{"id": "w1l1", "world": 1, "name": "Jungle Awakening"},
	{"id": "w2l1", "world": 2, "name": "Crystal Path", "abilities": ["double_jump"]},
]
const ALL_OPEN := true
const WORLD_NAMES := {1: "The Lost Jungle", 2: "The Crystal Caves"}
const DASHBOARD := "res://scenes/dashboard/dashboard.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"

var menu_page := ""  # page the main menu should open on

func info(id: String) -> Dictionary:
	for l in LEVELS:
		if l.id == id:
			return l
	return {}

func scene_path(id: String) -> String:
	return "res://scenes/levels/%s.tscn" % id

func next_id(id: String) -> String:
	for i in LEVELS.size() - 1:
		if LEVELS[i].id == id:
			return LEVELS[i + 1].id
	return ""

func is_unlocked(id: String) -> bool:
	if ALL_OPEN:
		return not info(id).is_empty()
	for i in LEVELS.size():
		if LEVELS[i].id == id:
			return i == 0 or SaveManager.data.levels.get(LEVELS[i - 1].id, {}).get("completed", false)
	return false

func record(id: String) -> Dictionary:
	return SaveManager.data.levels.get(id, {})

func goto_level(id: String) -> void:
	get_tree().paused = false
	GameManager.start_level(id)
	get_tree().change_scene_to_file.call_deferred(scene_path(id))

func goto_menu(page := "") -> void:
	menu_page = page
	get_tree().paused = false
	GameManager.running = false
	get_tree().change_scene_to_file.call_deferred(MENU)

## TVPlay home screen.
func goto_dashboard() -> void:
	get_tree().paused = false
	GameManager.running = false
	get_tree().change_scene_to_file.call_deferred(DASHBOARD)

func goto_buchty() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/buchty/buchty.tscn")

func goto_benchmark() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/dashboard/benchmark.tscn")
