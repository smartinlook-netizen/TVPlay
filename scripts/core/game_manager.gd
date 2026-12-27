extends Node
## Run state for the level being played: health, lives, collectibles, checkpoint.

signal stats_changed
signal health_changed(health: int)
signal lives_changed(lives: int)
signal level_completed(results: Dictionary)
signal game_over
signal toast(message: String)

const MAX_HEALTH := 3
const START_LIVES := 5
const TOKENS_PER_LIFE := 100

var health := MAX_HEALTH
var lives := START_LIVES
var level_id := ""
var tokens := 0
var tokens_total := 0
var crates := 0
var crates_total := 0
var relics: Array[int] = []
var deaths := 0
var time := 0.0
var running := false
var checkpoint := Transform3D.IDENTITY
var player: Node3D
var _life_bank := 0

func start_level(id: String) -> void:
	level_id = id
	health = MAX_HEALTH
	lives = START_LIVES
	tokens = 0
	tokens_total = 0
	crates = 0
	crates_total = 0
	relics = []
	deaths = 0
	time = 0.0
	_life_bank = 0
	running = true

func _process(dt: float) -> void:
	if running:
		time += dt

func register_token(n := 1) -> void:
	tokens_total += n

func add_token(n := 1) -> void:
	tokens += n
	_life_bank += n
	if _life_bank >= TOKENS_PER_LIFE:
		_life_bank -= TOKENS_PER_LIFE
		add_life()
	stats_changed.emit()

func register_crate() -> void:
	crates_total += 1

func add_crate() -> void:
	crates += 1
	stats_changed.emit()

## Relics are the three hidden collectibles per level, ids 0..2.
func add_relic(id: int) -> void:
	if not relics.has(id):
		relics.append(id)
		stats_changed.emit()

func add_life() -> void:
	lives += 1
	AudioManager.play("extra_life")
	lives_changed.emit(lives)

func heal(n := 1) -> void:
	health = mini(MAX_HEALTH, health + n)
	health_changed.emit(health)

## Returns true if this hit was fatal.
func damage(n := 1) -> bool:
	health = maxi(0, health - n)
	health_changed.emit(health)
	return health == 0

## Call after the death animation. Returns false when out of lives.
func lose_life() -> bool:
	deaths += 1
	lives -= 1
	lives_changed.emit(lives)
	if lives <= 0:
		running = false
		game_over.emit()
		return false
	health = MAX_HEALTH
	health_changed.emit(health)
	return true

func set_checkpoint(t: Transform3D) -> void:
	checkpoint = t

func has_ability(a: String) -> bool:
	if LevelManager.info(level_id).get("abilities", []).has(a):
		return true
	return SaveManager.data.abilities.get(a, false)

func complete_level() -> void:
	if not running:
		return
	running = false
	var info: Dictionary = LevelManager.info(level_id)
	var token_pct := float(tokens) / tokens_total if tokens_total > 0 else 1.0
	var crate_pct := float(crates) / crates_total if crates_total > 0 else 1.0
	var relic_pct := relics.size() / 3.0 if info.get("relics", true) else 1.0
	# 40% for finishing, 20% each for tokens, crates and relics.
	var percent := int(round(40.0 + 20.0 * (minf(token_pct, 1.0) + crate_pct + relic_pct)))
	var rec: Dictionary = SaveManager.data.levels.get(level_id, {})
	var best_time: float = rec.get("best_time", 0.0)
	var new_best := best_time <= 0.0 or time < best_time
	var all_relics: Array = rec.get("relics", []).map(func(r): return int(r))
	for r in relics:
		if not all_relics.has(r):
			all_relics.append(r)
	SaveManager.data.levels[level_id] = {
		"completed": true,
		"best_time": time if new_best else best_time,
		"best_tokens": maxi(tokens, int(rec.get("best_tokens", 0))),
		"tokens_total": tokens_total,
		"best_percent": maxi(percent, int(rec.get("best_percent", 0))),
		"relics": all_relics,
		"crates_all": rec.get("crates_all", false) or (crates_total > 0 and crates >= crates_total),
	}
	var unlocked := ""
	var grant: String = info.get("grants", "")
	if grant != "" and not has_ability(grant):
		SaveManager.data.abilities[grant] = true
		unlocked = grant
	SaveManager.save_game()
	level_completed.emit({
		"level_id": level_id, "name": info.get("name", level_id), "time": time, "new_best": new_best,
		"tokens": tokens, "tokens_total": tokens_total, "crates": crates, "crates_total": crates_total,
		"relics": relics.duplicate(), "percent": percent, "deaths": deaths, "unlocked_ability": unlocked,
		"next_level": LevelManager.next_id(level_id),
	})
