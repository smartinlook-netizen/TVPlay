extends Node
## Versioned, checksummed JSON save with a backup copy. Never crashes on bad data.

const VERSION := 1
const PATH := "user://save.json"
const BACKUP := "user://save.bak"

signal saved

var data: Dictionary = {}
var path := PATH
var backup := BACKUP
var load_warning := ""

func _ready() -> void:
	load_game()

static func defaults() -> Dictionary:
	return {
		"levels": {},        # id -> {completed, best_time, best_tokens, best_percent, relics, crates_all}
		"abilities": {"double_jump": false},
		"settings": {},
		"boss_defeated": [],
	}

func load_game() -> void:
	load_warning = ""
	var d: Variant = _read(path)
	if d == null and FileAccess.file_exists(path):
		load_warning = "Save file was damaged."
	if d == null:
		d = _read(backup)
		if d != null and load_warning != "":
			load_warning = "Save file was damaged. Backup restored."
	data = _merge(defaults(), d if d != null else {})

func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var txt := FileAccess.get_file_as_string(p)
	var json := JSON.new()
	if json.parse(txt) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	var w: Dictionary = json.data
	if not w.has("payload") or typeof(w.payload) != TYPE_STRING or w.get("checksum", "") != w.payload.md5_text():
		return null
	var inner := JSON.new()
	if inner.parse(w.payload) != OK or typeof(inner.data) != TYPE_DICTIONARY:
		return null
	return _migrate(inner.data, int(w.get("version", 0)))

func _migrate(d: Dictionary, _from: int) -> Dictionary:
	return d  # v1 is the first format; add steps here when VERSION grows.

## Keeps default keys and types; ignores values of the wrong type.
func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	for k in over:
		if base.has(k) and typeof(base[k]) == TYPE_DICTIONARY:
			if typeof(over[k]) == TYPE_DICTIONARY:
				base[k] = _merge(base[k], over[k])
		elif not base.has(k) or typeof(base[k]) == typeof(over[k]):
			base[k] = over[k]
	return base

func save_game() -> bool:
	var payload := JSON.stringify(data)
	var text := JSON.stringify({"version": VERSION, "checksum": payload.md5_text(), "payload": payload})
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write save: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(text)
	f.close()
	if _read(path) != null:
		DirAccess.copy_absolute(path, backup)
	var ok := DirAccess.rename_absolute(tmp, path) == OK
	if ok:
		saved.emit()
	return ok

func reset_progress() -> void:
	var keep: Dictionary = data.get("settings", {})
	data = defaults()
	data.settings = keep
	save_game()

func _notification(what: int) -> void:
	# Android may kill the app at any time after it is backgrounded.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
