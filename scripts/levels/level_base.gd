class_name LevelBase
extends Node3D
## Base of every level: environment, player, camera, UI, terrain and scenery
## helpers, and the death/respawn loop. Subclasses override build() and set
## level_id, theme, spawn and kill_y in _init().
##
## Coordinates: the path runs toward -Z, +X is right, "top" means walkable surface.

const THEMES := {
	"jungle": {
		"sky_top": Color("3fa9f5"), "sky_horizon": Color("c8f0ff"), "fog": Color("b7e4d8"), "fog_density": 0.006,
		"ambient": Color("cfe8ff"), "ambient_energy": 0.54, "sun": Color("fff1d0"), "sun_energy": 1.1,
		"grass": Color("479c30"), "dirt": Color("9a6a3c"), "stone": Color("a9a48f"), "stone_dark": Color("77735f"),
		"wood": Color("a86f3d"), "leaf": Color("2f9e44"), "leaf2": Color("7ac943"), "water": Color("2bb3c0"), "music": "jungle",
	},
	"ruins": {
		"sky_top": Color("5a6fd8"), "sky_horizon": Color("ffd9a0"), "fog": Color("e8c89a"), "fog_density": 0.008,
		"ambient": Color("ffe4c4"), "ambient_energy": 0.4, "sun": Color("ffd59a"), "sun_energy": 0.85,
		"grass": Color("8ab84a"), "dirt": Color("8d6b4a"), "stone": Color("c2b08a"), "stone_dark": Color("8c7a5c"),
		"wood": Color("8f5c34"), "leaf": Color("3d8b3d"), "leaf2": Color("96b83d"), "water": Color("3a9fb0"), "music": "ruins",
	},
	"caves": {
		"sky_top": Color("0d0b26"), "sky_horizon": Color("2a2458"), "fog": Color("241f52"), "fog_density": 0.016,
		"ambient": Color("9a8cff"), "ambient_energy": 1.0, "sun": Color("b9c6ff"), "sun_energy": 1.0,
		"grass": Color("5b5f9e"), "dirt": Color("3d3766"), "stone": Color("6e6aa8"), "stone_dark": Color("464275"),
		"wood": Color("7a5a48"), "leaf": Color("2ec4b6"), "leaf2": Color("c77dff"), "water": Color("43e8ff"), "music": "caves",
	},
}

var level_id := "test"
var theme_name := "jungle"
var theme: Dictionary
var spawn := Vector3(0, 0.1, 0)
var kill_y := -10.0
var music_override := ""

var player: PlayerController
var camera_rig: CameraController
var rng := RandomNumberGenerator.new()
var _scenery := {}      # key -> {mesh, transforms}
var _respawning := false

func _ready() -> void:
	if GameManager.level_id != level_id:
		GameManager.start_level(level_id)   # scene run directly from the editor
	theme = THEMES[theme_name]
	rng.seed = hash(level_id)
	_make_environment()
	player = PlayerController.new()
	player.position = spawn
	camera_rig = CameraController.new()
	add_child(player)
	add_child(camera_rig)
	camera_rig.target = player
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, spawn))
	player.died.connect(_on_player_died)
	GameManager.level_completed.connect(_on_completed)
	build()
	_flush_scenery()
	var ui_path := "res://scripts/ui/game_ui.gd"
	if ResourceLoader.exists(ui_path):
		add_child(load(ui_path).new())
	AudioManager.music(music_override if music_override != "" else theme.music)
	SettingsManager.apply_graphics()
	camera_rig.snap()

## Override.
func build() -> void:
	pass

func _physics_process(_dt: float) -> void:
	if player and not player.dead and player.position.y < kill_y:
		player.kill()

func _on_player_died() -> void:
	if _respawning:
		return
	_respawning = true
	await get_tree().create_timer(1.4, false).timeout
	_respawning = false
	if not GameManager.lose_life():
		return  # game over screen takes over
	get_tree().call_group("resettable", "reset")
	player.respawn(GameManager.checkpoint)
	camera_rig.snap()

func _on_completed(_results: Dictionary) -> void:
	player.celebrate()
	AudioManager.play("level_complete")

func _make_environment() -> void:
	var sky := LevelBase.simple_sky(theme.sky_top, theme.sky_horizon)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme.ambient
	env.ambient_light_energy = theme.ambient_energy
	env.fog_enabled = true
	env.fog_light_color = theme.fog
	env.fog_density = theme.fog_density
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 32, 0)
	sun.light_color = theme.sun
	# Shadowed light is added in a second pass that comes out brighter.
	sun.light_energy = theme.sun_energy * (0.7 if SettingsManager.shadows_enabled() else 1.0)
	sun.shadow_enabled = SettingsManager.shadows_enabled()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 32.0
	sun.add_to_group("sun")
	add_child(sun)
	MeshKit.set_light(sun, env, theme.sky_horizon, SettingsManager.view_distance())

## Two-colour sky; far cheaper per pixel than ProceduralSkyMaterial.
static func simple_sky(top: Color, horizon: Color) -> Sky:
	var sh := Shader.new()
	sh.code = """shader_type sky;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
void sky() {
	COLOR = mix(horizon, top, clamp(EYEDIR.y * 1.7, 0.0, 1.0));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("horizon", horizon)
	var sky := Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	return sky

# ---------------------------------------------------------------- terrain ---

## Static body with a box collider; `visual` is drawn at the box centre.
func solid(center: Vector3, size: Vector3, visual: MeshKit = null, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = PlayerController.LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = center
	body.rotation_degrees = rot_deg
	if visual:
		body.add_child(visual.instance())
	add_child(body)
	return body

## Walkable block. `top` is the centre of its upper face.
## style: "ground" (grass over dirt), "stone", "wood".
func platform(top: Vector3, width: float, length: float, style := "ground", depth := 2.0) -> StaticBody3D:
	var k := MeshKit.new()
	var hy := depth / 2.0
	match style:
		"ground":
			k.box(Vector3(0, hy - 0.15, 0), Vector3(width, 0.3, length), theme.grass)
			# Mottled patches and tufts break up the flat top and help judge distance.
			for i in int(width * length / 7.0):
				var at := Vector3(rng.randf_range(-width / 2.0 + 0.7, width / 2.0 - 0.7), hy - 0.004 + (i % 7) * 0.001, rng.randf_range(-length / 2.0 + 0.7, length / 2.0 - 0.7))
				var shade: Color = theme.grass.darkened(rng.randf() * 0.14) if i % 3 else theme.grass.lightened(rng.randf() * 0.16)
				k.tube(at, rng.randf_range(0.35, 0.65), 0.3, 0.012, shade, Vector3.ZERO, 7)
				if i % 4 == 0:
					for j in 3:
						k.cone(at + Vector3(j * 0.09 - 0.09, 0.09, 0), 0.05, 0.2, theme.leaf2, Vector3((j - 1) * 6, 0, (1 - j) * 16), 4)
			k.box(Vector3(0, -0.15, 0), Vector3(width - 0.2, depth - 0.3, length - 0.2), theme.dirt)
			for side in [-1.0, 1.0]:
				var n := int(length / 1.1)
				for i in n:
					var z := -length / 2.0 + (i + 0.5) * length / n
					k.ball(Vector3(side * width / 2.0, hy - 0.22, z), Vector3(0.28, 0.2 + rng.randf() * 0.12, 0.6), theme.grass.darkened(rng.randf() * 0.12), Vector3.ZERO, 8)
					if rng.randf() < 0.3:
						k.ball(Vector3(side * width / 2.0, rng.randf_range(-hy, hy - 0.8), z), Vector3(0.35, 0.4, 0.5), theme.dirt.darkened(0.2), Vector3.ZERO, 6)
		"stone":
			k.box(Vector3(0, -0.1, 0), Vector3(width - 0.1, depth - 0.2, length - 0.1), theme.stone_dark)
			var nx := maxi(1, int(round(width / 1.8)))
			var nz := maxi(1, int(round(length / 1.8)))
			for ix in nx:
				for iz in nz:
					var sz := Vector3(width / nx - 0.08, 0.22, length / nz - 0.08)
					var at := Vector3(-width / 2.0 + (ix + 0.5) * width / nx, hy - 0.11, -length / 2.0 + (iz + 0.5) * length / nz)
					k.box(at, sz, theme.stone.darkened(rng.randf() * 0.12))
		"wood":
			var n := maxi(1, int(length / 0.55))
			for i in n:
				var z := -length / 2.0 + (i + 0.5) * length / n
				k.box(Vector3(0, hy - 0.11, z), Vector3(width, 0.22, length / n - 0.08), theme.wood.darkened(rng.randf() * 0.15), Vector3(0, rng.randf_range(-2, 2), 0))
			for side in [-1.0, 1.0]:
				k.box(Vector3(side * (width / 2.0 - 0.2), hy - 0.32, 0), Vector3(0.2, 0.2, length), theme.wood.darkened(0.35))
			depth = 0.5
	var size := Vector3(width, depth, length)
	if style == "wood":
		# Thin collider, planks keep their place at the top.
		var body := solid(top - Vector3(0, 0.15, 0), Vector3(width, 0.3, length))
		var mi := k.instance()
		mi.position.y = 0.15 - hy
		body.add_child(mi)
		return body
	return solid(top - Vector3(0, hy, 0), size, k)

## Sloped walkway between two surface points that differ mainly in Z and Y.
func ramp(from: Vector3, to: Vector3, width: float, style := "stone") -> void:
	var d := to - from
	var length := d.length()
	var mid := (from + to) / 2.0
	var b := Basis.looking_at(d.normalized(), Vector3.UP)
	var k := MeshKit.new()
	var col: Color = theme.stone if style == "stone" else (theme.wood if style == "wood" else theme.grass)
	k.box(Vector3.ZERO, Vector3(width, 0.4, length), col.darkened(0.2))
	var n := maxi(1, int(length / 0.9))
	for i in n:
		k.box(Vector3(0, 0.21, -length / 2.0 + (i + 0.5) * length / n), Vector3(width - 0.15, 0.04, length / n - 0.15), col)
	var body := solid(Vector3.ZERO, Vector3(width, 0.4, length), k)
	body.transform = Transform3D(b, mid - b.y * 0.2)

## Solid wall or block, centred on `center`.
func block(center: Vector3, size: Vector3, style := "stone") -> StaticBody3D:
	var k := MeshKit.new()
	var col: Color = theme.stone if style == "stone" else (theme.wood if style == "wood" else theme.dirt)
	k.box(Vector3.ZERO, size, col, Vector3.ZERO, theme.grass if style == "ground" else col.lightened(0.08))
	return solid(center, size, k)

## Large flat plane far below: river, chasm mist.
func water(y: float, z_center: float, length: float, width := 90.0) -> void:
	var k := MeshKit.new()
	LevelBase.sheet(k, Vector3.ZERO, width, length, theme.water)
	var mi := k.instance()
	mi.position = Vector3(0, y, z_center)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Flat surface split into tiles, because the TV shader works out fog per vertex.
static func sheet(k: MeshKit, center: Vector3, width: float, length: float, color: Color) -> void:
	var nx := maxi(1, int(width / 12.0))
	var nz := maxi(1, int(length / 12.0))
	for x in nx:
		for z in nz:
			k.quad_up(center + Vector3((x + 0.5) * width / nx - width / 2.0, 0.05, (z + 0.5) * length / nz - length / 2.0), Vector2(width / nx, length / nz), color)

# ---------------------------------------------------------------- scenery ---

## Scenery, merged into one mesh per stretch and side of the path. No collision.
## kinds: tree, palm, bush, fern, rock, flower, mushroom, crystal, pillar,
##        broken_pillar, arch, stalagmite, stalactite, vine, cliff
func deco(kind: String, pos: Vector3, scale := 1.0, yaw := -1000.0) -> void:
	var variant := rng.randi() % 2
	var key := "%s/%d/%d/%d" % [kind, variant, int(floor(pos.z / 24.0)), int(pos.x > 0.0)]
	if not _scenery.has(key):
		_scenery[key] = {"mesh": Scenery.mesh(kind, variant, theme), "xf": []}
	var y := deg_to_rad(yaw) if yaw > -999.0 else rng.randf() * TAU
	_scenery[key].xf.append(Transform3D(Basis(Vector3.UP, y).scaled(Vector3.ONE * scale), pos))

## Random scenery along both sides of the path, outside |x| = inner.
func scatter(kinds: Array, z_start: float, z_end: float, inner: float, outer: float, y: float, count: int, scale := 1.0) -> void:
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(inner, outer), y + rng.randf_range(-0.4, 0.4), rng.randf_range(minf(z_start, z_end), maxf(z_start, z_end)))
		deco(kinds[rng.randi() % kinds.size()], pos, scale * rng.randf_range(0.8, 1.35))

func _flush_scenery() -> void:
	# Everything shares one or two materials, so a whole stretch is one draw call.
	var merged := {}
	for key: String in _scenery:
		var e: Dictionary = _scenery[key]
		var mat: Material = e.mesh.surface_get_material(0)
		var parts := key.split("/")
		var chunk := "%s/%s/%d" % [parts[2], parts[3], int(mat == MeshKit.glow_material())]
		if not merged.has(chunk):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			merged[chunk] = [st, mat]
		for xf: Transform3D in e.xf:
			(merged[chunk][0] as SurfaceTool).append_from(e.mesh, 0, xf)
	for chunk in merged:
		var mi := MeshInstance3D.new()
		mi.mesh = merged[chunk][0].commit()
		mi.mesh.surface_set_material(0, merged[chunk][1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_scenery.clear()
