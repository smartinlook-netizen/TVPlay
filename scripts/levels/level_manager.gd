extends Node
## Level catalogue, unlock rules and scene changes.

const LEVELS: Array[Dictionary] = [
	{"id": "w1l1", "world": 1, "name": "Jungle Awakening"},
	{"id": "w1l2", "world": 1, "name": "Broken Bridges"},
	{"id": "w1l3", "world": 1, "name": "Ancient Ruins"},
	{"id": "w1boss", "world": 1, "name": "The Guardian", "relics": false, "grants": "double_jump"},
	{"id": "w2l1", "world": 2, "name": "Crystal Path"},
	{"id": "w2l2", "world": 2, "name": "Underground Machinery"},
	{"id": "w2l3", "world": 2, "name": "The Forgotten Chamber"},
]
const WORLD_NAMES := {1: "The Lost Jungle", 2: "The Crystal Caves"}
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
