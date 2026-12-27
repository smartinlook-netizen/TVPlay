class_name MenuBackdrop
extends Node3D
## Live 3D title scene: Tavi on a floating jungle island.

## Camera position and look target per view.
const VIEWS := {
	"title": [Vector3(-1.55, 1.75, 4.9), Vector3(-1.55, 0.95, 0)],
	"character": [Vector3(-1.05, 1.35, 3.6), Vector3(-1.05, 0.82, 0)],
}

var hero: HeroModel
var camera: Camera3D
var view := "title"
var _pos: Vector3
var _look: Vector3
var _t := 0.0

func _ready() -> void:
	var t: Dictionary = LevelBase.THEMES.jungle
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = t.sky_top
	sky_mat.sky_horizon_color = t.sky_horizon
	sky_mat.ground_horizon_color = t.sky_horizon
	sky_mat.ground_bottom_color = t.water
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = t.ambient
	env.ambient_light_energy = t.ambient_energy
	env.fog_enabled = true
	env.fog_light_color = t.fog
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = t.sun
	sun.light_energy = t.sun_energy
	sun.shadow_enabled = SettingsManager.shadows_enabled()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.add_to_group("sun")
	add_child(sun)

	var k := MeshKit.new()
	k.tube(Vector3(0, -0.2, -1.0), 4.3, 4.5, 0.4, t.grass, Vector3.ZERO, 28)
	k.tube(Vector3(0, -1.8, -1.0), 1.2, 4.2, 2.9, t.dirt, Vector3.ZERO, 20)
	k.tube(Vector3(0, 0.0, 0), 0.95, 0.9, 0.06, t.stone, Vector3.ZERO, 24)
	k.box(Vector3(0, -3.6, -30), Vector3(140, 0.1, 100), t.water)
	add_child(k.instance())

	var props := [
		["palm", Vector3(-3.2, 0, -2.6), 1.0], ["palm", Vector3(3.0, 0, -3.2), 0.85],
		["bush", Vector3(-2.3, 0, -1.2), 0.8], ["bush", Vector3(2.5, 0, -1.6), 1.0],
		["fern", Vector3(1.9, 0, 0.3), 0.7], ["fern", Vector3(-1.9, 0, 0.6), 0.6],
		["flower", Vector3(-1.4, 0, 0.9), 0.9], ["flower", Vector3(1.3, 0, 1.0), 0.8],
		["rock", Vector3(2.9, 0, 0.0), 0.6], ["mushroom", Vector3(-3.0, 0, 0.2), 0.6],
		["arch", Vector3(0.4, 0, -4.4), 0.62],
		["cliff", Vector3(-14, -3.5, -24), 1.6], ["cliff", Vector3(11, -3.5, -28), 2.0],
		["cliff", Vector3(-2, -3.5, -40), 2.4], ["tree", Vector3(-12, 3.0, -23), 1.0],
		["tree", Vector3(12, 4.0, -28), 1.2],
	]
	for i in props.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Scenery.mesh(props[i][0], i % 2, t)
		mi.position = props[i][1]
		mi.scale = Vector3.ONE * props[i][2]
		mi.rotation.y = i * 1.7 if props[i][0] != "arch" else 0.0
		add_child(mi)

	hero = HeroModel.new()
	hero.position.y = 0.03
	hero.rotation.y = PI + 0.3
	add_child(hero)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.current = true
	add_child(camera)
	_pos = VIEWS.title[0]
	_look = VIEWS.title[1]
	_place()

func set_view(v: String) -> void:
	view = v if VIEWS.has(v) else "title"

func _place() -> void:
	camera.position = _pos
	camera.look_at_from_position(_pos, _look)

func _process(dt: float) -> void:
	_t += dt
	var k := 1.0 - exp(-5.0 * dt)
	_pos = _pos.lerp(VIEWS[view][0], k)
	_look = _look.lerp(VIEWS[view][1], k)
	_place()
	if view == "character":
		hero.rotation.y += dt * 0.9
		hero.set_anim(HeroModel.Anim.IDLE)
	else:
		hero.rotation.y = lerp_angle(hero.rotation.y, PI + 0.3, k)
		# A cheerful hop now and then.
		hero.set_anim(HeroModel.Anim.VICTORY if fmod(_t, 9.0) > 7.6 else HeroModel.Anim.IDLE)
