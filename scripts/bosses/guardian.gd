class_name Guardian
extends Node3D
## The Guardian, a mossy stone colossus. It stands at the far (-Z) side of the
## arena. After each attack cycle it kneels and its crystal core can be spun.
## Four core hits (three phases and a finisher) bring it down.

signal defeated
signal phase_changed(phase: int)

enum State { WAITING, INTRO, TELEGRAPH, ATTACK, PAUSE, KNEEL, HIT, DYING, DEFEATED }

const MAX_HEALTH := 4
const TELEGRAPH := {"slam": 1.1, "boulders": 0.9, "sweep": 1.2}
const CYCLES := [
	["slam", "boulders"],
	["boulders", "sweep", "slam"],
	["sweep", "slam", "boulders", "slam"],
	["slam", "sweep"],
]
const KNEEL_TIME := 4.0
const WAVE_SPEED := 9.0
const BOULDER_WARN := 1.2
const BOULDER_RADIUS := 1.5
const SWEEP_TIME := 1.6
const SWEEP_ARC := 1.9          # radians either side of facing
const SEGMENTS := 36
const STONE := Color("979480")

var arena_center := Vector3.ZERO
var arena_radius := 12.0
var health := MAX_HEALTH
var state := State.WAITING
var attack := ""
var core: GuardianCore
var wave_radius := -1.0
var sweep_angle := 0.0
var boulders: Array[Dictionary] = []
var portal: FinishPortal

var _t := 0.0
var _step := 0
var _clock := 0.0
var _root: Node3D          # turns to face the player
var _torso: Node3D
var _arms: Array[Node3D] = []
var _eyes: MeshInstance3D
var _wave: MultiMeshInstance3D
var _wave_origin := Vector3.ZERO
var _sweep_arm: Node3D
var _sweep_mark: Node3D
var _slam_mark: MeshInstance3D
var _to_throw := 0
var _throw_t := 0.0

func _ready() -> void:
	add_to_group("resettable")
	add_to_group("guardian")
	position = arena_center + Vector3(0, 0, -arena_radius * 0.65)
	_root = Node3D.new()
	add_child(_root)
	_build_body()
	var body := StaticBody3D.new()
	body.collision_layer = PlayerController.LAYER_WORLD
	body.collision_mask = 0
	Gp.cylinder_shape(body, 1.5, 5.0, Vector3(0, 2.5, 0))
	add_child(body)
	core = GuardianCore.new()
	core.boss = self
	_root.add_child(core)
	_build_effects()
	_pose_instant()

func _build_body() -> void:
	Gp.part(_root, "g_legs", func(k: MeshKit):
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 1.1, 0.45, 0.2), Vector3(0.85, 0.5, 1.0), STONE.darkened(0.25), Vector3.ZERO, 9)
			k.ball(Vector3(s * 0.95, 1.3, 0), Vector3(0.65, 0.85, 0.65), STONE.darkened(0.1), Vector3(0, 0, s * 12), 8))
	_torso = Node3D.new()
	_root.add_child(_torso)
	Gp.part(_torso, "g_torso", func(k: MeshKit):
		k.ball(Vector3(0, 0, -0.1), Vector3(1.9, 1.45, 1.25), STONE, Vector3.ZERO, 11)
		k.ball(Vector3(0, -1.25, 0), Vector3(1.15, 0.75, 0.9), STONE.darkened(0.18), Vector3.ZERO, 9)
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 1.55, 0.85, 0), Vector3(0.95, 0.8, 0.95), STONE.lightened(0.08), Vector3(0, 0, s * 20), 8)
			k.ball(Vector3(s * 1.6, 1.5, 0), Vector3(0.75, 0.3, 0.75), Color("4f9e3a"), Vector3.ZERO, 8)
		# Head with a heavy brow and a jaw.
		k.ball(Vector3(0, 1.75, 0.35), Vector3(0.95, 0.85, 0.85), STONE.lightened(0.12), Vector3.ZERO, 10)
		k.box(Vector3(0, 2.1, 1.1), Vector3(1.55, 0.35, 0.4), STONE.darkened(0.3), Vector3(10, 0, 0))
		k.box(Vector3(0, 1.25, 1.02), Vector3(1.1, 0.34, 0.4), STONE.darkened(0.2))
		for i in 4:
			k.box(Vector3(-0.36 + i * 0.24, 1.45, 1.18), Vector3(0.17, 0.2, 0.1), Color("e8e0c4"))
		k.ball(Vector3(0, 2.55, 0.2), Vector3(0.8, 0.3, 0.7), Color("4f9e3a"), Vector3.ZERO, 9)
		for i in 3:
			k.blade(Vector3((i - 1) * 0.3, 2.7, 0.2), Vector3((i - 1) * 0.8, 3.45, 0.0), 0.2, 0.06, Color("7ac943"))
		# Core socket.
		for i in 8:
			var a := TAU * i / 8.0
			k.ball(Vector3(cos(a) * 0.72, -0.15 + sin(a) * 0.72, 1.08), Vector3(0.24, 0.24, 0.2), STONE.darkened(0.35), Vector3.ZERO, 6))
	_eyes = Gp.part(_torso, "g_eyes", func(k: MeshKit):
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.38, 1.82, 1.15), Vector3(0.24, 0.16, 0.1), Color("ffb020"), Vector3.ZERO, 10), true)
	for s in [-1.0, 1.0]:
		var arm := Node3D.new()      # shoulder pivot
		arm.position = Vector3(s * 2.2, 0.7, 0)
		_torso.add_child(arm)
		_arms.append(arm)
		Gp.part(arm, "g_arm", func(k: MeshKit):
			k.ball(Vector3(0, -0.8, 0), Vector3(0.55, 0.9, 0.55), STONE.darkened(0.12), Vector3.ZERO, 8)
			k.ball(Vector3(0, -2.1, 0.15), Vector3(0.85, 0.85, 0.85), STONE, Vector3.ZERO, 9)
			k.ball(Vector3(0, -1.55, 0.1), Vector3(0.7, 0.22, 0.7), Color("4f9e3a"), Vector3.ZERO, 8))

func _build_effects() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Gp.mesh("g_wave", func(k: MeshKit):
		k.cone(Vector3(0, 0.25, 0), 0.45, 0.55, Color("ffb347"), Vector3.ZERO, 5)
		k.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 0.7), Color("fff0b8")), true)
	mm.instance_count = SEGMENTS
	_wave = MultiMeshInstance3D.new()
	_wave.multimesh = mm
	_wave.top_level = true
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 6, 120))
	add_child(_wave)
	_wave.hide()
	_slam_mark = MeshInstance3D.new()
	_slam_mark.mesh = Gp.ring_mesh("g_slam_mark", Color("ff4d3a"), 0.75)
	_slam_mark.position = Vector3(0, 0.05, 2.6)
	_slam_mark.scale = Vector3(1.8, 1, 1.8)
	_root.add_child(_slam_mark)
	_slam_mark.hide()

	var reach := _sweep_reach()
	_sweep_arm = Node3D.new()
	_root.add_child(_sweep_arm)
	Gp.part(_sweep_arm, "g_sweep_%s" % reach, func(k: MeshKit):
		var z := 2.0
		var i := 0
		while z < reach - 1.0:
			k.ball(Vector3(0, 0.55, z), Vector3(0.45, 0.4, 0.8), STONE.darkened((i % 2) * 0.15), Vector3.ZERO, 8)
			z += 1.25
			i += 1
		k.ball(Vector3(0, 0.6, reach - 0.6), Vector3(0.75, 0.55, 0.85), STONE, Vector3.ZERO, 9))
	Gp.part(_sweep_arm, "g_sweep_edge_%s" % reach, func(k: MeshKit):
		k.box(Vector3(0, 0.06, reach / 2.0 + 0.8), Vector3(0.5, 0.04, reach - 1.6), Color("ff4d3a")), true)
	_sweep_arm.hide()
	_sweep_mark = Node3D.new()
	_root.add_child(_sweep_mark)
	Gp.part(_sweep_mark, "g_sweep_mark_%s" % reach, func(k: MeshKit):
		for i in 25:
			var a := -SWEEP_ARC + 2.0 * SWEEP_ARC * i / 24.0
			for r in [reach * 0.4, reach * 0.7, reach - 0.5]:
				k.box(Vector3(sin(a) * r, 0.05, cos(a) * r), Vector3(0.5, 0.04, 0.2), Color("ff4d3a"), Vector3(0, rad_to_deg(a), 0)), true)
	_sweep_mark.hide()

func _sweep_reach() -> float:
	return arena_radius * 1.65 + 1.0

# ------------------------------------------------------------------ logic ---

func phase() -> int:
	return MAX_HEALTH - health

func floor_y() -> float:
	return arena_center.y

func _physics_process(dt: float) -> void:
	var p := Gp.player(self)
	if p == null:
		return
	_clock += dt
	_t -= dt
	_animate(dt)
	match state:
		State.WAITING:
			if not p.dead and Gp.flat_dist(p.global_position, arena_center) < arena_radius:
				_engage()
		State.INTRO:
			_face(p, dt)
			if _t <= 0.0:
				_next_attack()
		State.TELEGRAPH:
			if attack != "sweep":
				_face(p, dt)
			if attack == "slam":
				_slam_mark.visible = fmod(_t, 0.24) > 0.08
			elif attack == "sweep":
				_sweep_mark.visible = fmod(_t, 0.3) > 0.08
			if _t <= 0.0:
				_strike()
		State.ATTACK:
			_attack_step(p, dt)
		State.PAUSE:
			_face(p, dt)
			if _t <= 0.0:
				_next_attack()
		State.KNEEL:
			if _t <= 0.0:
				_stand_up()
		State.HIT:
			if _t <= 0.0:
				_step = 0
				_next_attack()
		State.DYING:
			if fmod(_t, 0.25) < dt:
				Fx.burst(get_parent(), global_position + Vector3(randf_range(-2, 2), randf_range(0.5, 4), randf_range(-1, 2)), Color("fff0a0") if randf() < 0.5 else STONE, 14, 7.0, 0.35)
			if _t <= 0.0:
				_finish()
	if state != State.DEFEATED and state != State.DYING:
		_update_wave(p, dt)
		_update_boulders(p, dt)

func _engage() -> void:
	state = State.INTRO
	_t = 1.6
	_step = 0
	AudioManager.play("boss_roar")
	AudioManager.music("boss")
	GameManager.toast.emit("The Guardian awakes!")
	_shake(0.4)
	var cam := get_tree().get_first_node_in_group("camera_rig")
	if cam:
		cam.extra_distance = 3.5
		cam.base_pitch = 0.42

func _face(p: PlayerController, dt: float) -> void:
	var to := p.global_position - global_position
	var yaw := clampf(atan2(to.x, to.z), -1.2, 1.2)
	_root.rotation.y = lerp_angle(_root.rotation.y, yaw, 1.0 - exp(-4.0 * dt))

func _next_attack() -> void:
	var cycle: Array = CYCLES[phase()]
	if _step >= cycle.size():
		_kneel()
		return
	attack = cycle[_step]
	_step += 1
	state = State.TELEGRAPH
	_t = TELEGRAPH[attack]
	if attack == "sweep":
		sweep_angle = -SWEEP_ARC
		_sweep_arm.rotation.y = sweep_angle
		_sweep_arm.show()
		_sweep_mark.show()
	AudioManager.play("boss_roar", 1.3, -6.0)

func _strike() -> void:
	state = State.ATTACK
	_slam_mark.hide()
	_sweep_mark.hide()
	match attack:
		"slam":
			_t = 1.0
			_wave_origin = _slam_mark.global_position
			_wave_origin.y = floor_y()
			wave_radius = 1.0
			_wave.global_position = _wave_origin
			_wave.show()
			AudioManager.play("boss_slam")
			InputManager.rumble(0.5, 0.9, 0.3)
			_shake(0.5)
			Fx.burst(get_parent(), _wave_origin + Vector3.UP * 0.3, Color("d8ccb0"), 24, 7.0, 0.3)
		"boulders":
			_to_throw = 3 + mini(phase(), 2)
			_throw_t = 0.0
		"sweep":
			_t = SWEEP_TIME
			AudioManager.play("boss_slam", 1.5)

func _attack_step(p: PlayerController, dt: float) -> void:
	match attack:
		"slam":
			# Wait for the wave to pass the player before the next move.
			if _t <= 0.0 and (wave_radius < 0.0 or wave_radius > Gp.flat_dist(p.global_position, _wave_origin) + 2.0):
				_pause(0.6)
		"boulders":
			_throw_t -= dt
			if _to_throw > 0 and _throw_t <= 0.0:
				_throw_t = 0.6
				var at := p.global_position
				if _to_throw % 2 == 0:
					var a := randf() * TAU
					at = arena_center + Vector3(cos(a), 0, sin(a)) * randf_range(0.15, 0.8) * arena_radius
				throw_boulder(at)
				_to_throw -= 1
			if _to_throw == 0 and boulders.is_empty():
				_pause(0.5)
		"sweep":
			sweep_angle = -SWEEP_ARC + 2.0 * SWEEP_ARC * clampf(1.0 - _t / SWEEP_TIME, 0.0, 1.0)
			_sweep_arm.rotation.y = sweep_angle
			_sweep_hit(p)
			if _t <= 0.0:
				_sweep_arm.hide()
				_pause(0.6)

func _sweep_hit(p: PlayerController) -> void:
	if p.dead or p.global_position.y > floor_y() + 0.7:
		return
	var rel := p.global_position - global_position
	var dist := Vector2(rel.x, rel.z).length()
	if dist > _sweep_reach() or dist < 0.5:
		return
	var diff := wrapf(atan2(rel.x, rel.z) - (_root.rotation.y + sweep_angle), -PI, PI)
	if absf(diff) * dist < 0.75:
		p.take_damage(global_position)

func _pause(time: float) -> void:
	state = State.PAUSE
	_t = time

## Marks the ground, then drops a rock there.
func throw_boulder(at: Vector3) -> void:
	at.y = floor_y()
	var mark := MeshInstance3D.new()
	mark.mesh = Gp.ring_mesh("g_boulder_mark", Color("ff4d3a"), 0.72)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.top_level = true
	mark.position = at + Vector3.UP * 0.06
	add_child(mark)
	var rock := Gp.part(self, "g_boulder", func(k: MeshKit):
		k.ball(Vector3.ZERO, Vector3(1.0, 0.9, 1.0), STONE.darkened(0.15), Vector3.ZERO, 7)
		k.ball(Vector3(0.5, 0.4, 0.3), Vector3(0.5, 0.45, 0.5), STONE, Vector3.ZERO, 6)
		k.ball(Vector3(-0.4, 0.6, 0.1), Vector3(0.45, 0.2, 0.45), Color("4f9e3a"), Vector3.ZERO, 6))
	rock.top_level = true
	rock.position = global_position + Vector3.UP * 7.0
	boulders.append({"mark": mark, "rock": rock, "at": at, "from": rock.position, "t": 0.0})

func _update_boulders(p: PlayerController, dt: float) -> void:
	var i := boulders.size() - 1
	while i >= 0:
		var b := boulders[i]
		b.t += dt
		var f: float = minf(b.t / BOULDER_WARN, 1.0)
		var rock: MeshInstance3D = b.rock
		var pos: Vector3 = (b.from as Vector3).lerp(b.at + Vector3.UP * 0.8, f)
		pos.y += sin(f * PI) * 5.0
		rock.position = pos
		rock.rotate_x(dt * 5.0)
		var s := BOULDER_RADIUS * (1.0 + 0.12 * sin(b.t * 18.0))
		(b.mark as MeshInstance3D).scale = Vector3(s, 1, s)
		if f >= 1.0:
			if not p.dead and Gp.flat_dist(p.global_position, b.at) < BOULDER_RADIUS and p.global_position.y < floor_y() + 1.8:
				p.take_damage(b.at)
			Fx.burst(get_parent(), b.at + Vector3.UP * 0.4, STONE, 14, 6.0, 0.3)
			AudioManager.play_at("crate_break", get_parent(), b.at, 0.6)
			_shake(0.2)
			rock.queue_free()
			b.mark.queue_free()
			boulders.remove_at(i)
		i -= 1

func _update_wave(p: PlayerController, dt: float) -> void:
	if wave_radius < 0.0:
		return
	var before := wave_radius
	wave_radius += WAVE_SPEED * dt
	if wave_radius > arena_radius * 2.0:
		clear_wave()
		return
	var mm := _wave.multimesh
	var width := maxf(TAU * wave_radius / SEGMENTS, 0.3)
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var at := Vector3(sin(a) * wave_radius, 0, cos(a) * wave_radius)
		var world := _wave_origin + at
		var size := 1.0 if Gp.flat_dist(world, arena_center) <= arena_radius + 0.5 else 0.001
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(minf(width, 1.8), 1, 1) * size), at))
	var d := Gp.flat_dist(p.global_position, _wave_origin)
	if not p.dead and d > before - 0.55 and d < wave_radius + 0.55 and p.global_position.y < floor_y() + 0.4:
		p.take_damage(_wave_origin)

func clear_wave() -> void:
	wave_radius = -1.0
	_wave.hide()

func _clear_attacks() -> void:
	clear_wave()
	for b in boulders:
		b.rock.queue_free()
		b.mark.queue_free()
	boulders.clear()
	_sweep_arm.hide()
	_sweep_mark.hide()
	_slam_mark.hide()

func _kneel() -> void:
	_clear_attacks()
	state = State.KNEEL
	attack = ""
	_t = KNEEL_TIME + (1.5 if health == 1 else 0.0)
	core.set_open(true)
	AudioManager.play("crumble", 0.7)
	GameManager.toast.emit("Spin the crystal core!" if health > 1 else "Finish it!")
	_shake(0.25)

func _stand_up() -> void:
	core.set_open(false)
	_step = 0
	_pause(1.2)

## Called by the core when spun while open.
func hit_core() -> void:
	if state != State.KNEEL:
		return
	core.set_open(false)
	health -= 1
	AudioManager.play("boss_hit")
	InputManager.rumble(0.6, 0.6, 0.3)
	Fx.burst(get_parent(), core.global_position, Color("7dfff0"), 34, 9.0, 0.25)
	_shake(0.4)
	_knock_back()
	if health <= 0:
		state = State.DYING
		_t = 2.4
		_clear_attacks()
		AudioManager.play("boss_defeat")
		return
	state = State.HIT
	_t = 1.8
	phase_changed.emit(phase())
	AudioManager.play("boss_roar", 1.1)

## Push the player clear so the roar never turns into a free hit.
func _knock_back() -> void:
	var p := Gp.player(self)
	if p:
		var away := p.global_position - global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else Vector3.BACK
		p.velocity = away * 10.0 + Vector3.UP * 7.0

func _finish() -> void:
	state = State.DEFEATED
	core.hide()
	_restore_camera()
	var at := global_position + Vector3.UP * 2.0
	Fx.burst(get_parent(), at, Color("fff6b0"), 60, 12.0, 0.4, 3.0)
	Fx.burst(get_parent(), at, STONE, 30, 8.0, 0.5)
	portal = FinishPortal.new()
	portal.arm_delay = 1.2
	portal.position = arena_center
	get_parent().add_child(portal)
	Fx.burst(get_parent(), arena_center + Vector3.UP * 1.8, Color("ffe66d"), 30, 6.0)
	GameManager.toast.emit("The Guardian has fallen!")
	defeated.emit()

func _shake(amount: float) -> void:
	get_tree().call_group("camera_rig", "shake", amount)

func _restore_camera() -> void:
	var cam := get_tree().get_first_node_in_group("camera_rig")
	if cam:
		cam.extra_distance = 0.0
		cam.base_pitch = CameraController.PITCH

# -------------------------------------------------------------- animation ---

func _targets() -> Array:
	# [torso y, torso lean, arm x, arm z]
	match state:
		State.WAITING:
			return [2.6, 0.25, 0.0, 0.15]
		State.TELEGRAPH:
			match attack:
				"slam": return [3.9, -0.25, -2.7, 0.25]
				"boulders": return [3.6, -0.15, -2.2, 0.6]
				_: return [2.8, 0.35, -0.5, 1.4]
		State.ATTACK:
			match attack:
				"slam": return [2.4, 0.55, -0.9, 0.15]
				"boulders": return [3.4, 0.1, -1.4 - sin(_clock * 10.0), 0.4]
				_: return [2.6, 0.4, -1.2, 0.9]
		State.KNEEL:
			return [2.0, 0.3, -0.5, 0.7]
		State.INTRO, State.HIT:
			return [3.7, -0.3, -0.6, 1.9]
		State.DYING, State.DEFEATED:
			return [0.9, 1.0, 0.2, 1.3]
	return [3.4, 0.0, 0.0, 0.2]

func _pose_instant() -> void:
	_apply_pose(1.0)

func _apply_pose(w: float) -> void:
	var g := _targets()
	_torso.position.y = lerpf(_torso.position.y, g[0] + (sin(_clock * 2.0) * 0.08 if state < State.DYING else 0.0), w)
	_torso.rotation.x = lerpf(_torso.rotation.x, g[1], w)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, g[2], w)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, s * g[3], w)
	# The core rides on the chest.
	var at := _torso.transform * Vector3(0, -0.15, 1.3)
	if state == State.KNEEL:
		at = Vector3(0, 1.0, 2.15)
	core.position = core.position.lerp(at, w)

func _animate(dt: float) -> void:
	var fast := state == State.ATTACK and attack == "slam"
	_apply_pose(1.0 - exp(-(20.0 if fast else 6.0) * dt))
	_eyes.visible = state != State.WAITING and state != State.DEFEATED and (state != State.KNEEL or fmod(_clock, 0.5) > 0.25)
	_torso.position.x = sin(_clock * 50.0) * 0.12 if state == State.DYING or (state == State.HIT and _t > 1.2) else 0.0
	if state == State.DEFEATED:
		_root.scale = _root.scale.lerp(Vector3(1.15, 0.3, 1.15), 1.0 - exp(-2.0 * dt))

## Full restart of the fight (a defeated Guardian stays down).
func reset() -> void:
	if state == State.DEFEATED or state == State.DYING:
		return
	_clear_attacks()
	core.set_open(false)
	health = MAX_HEALTH
	state = State.WAITING
	attack = ""
	_step = 0
	_root.rotation = Vector3.ZERO
	_restore_camera()
	_pose_instant()
	phase_changed.emit(0)
