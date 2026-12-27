class_name PlayerController
extends CharacterBody3D
## Movement, jump, spin, damage and respawn.
##
## Interaction contract (implemented by gameplay objects, all optional):
##   on_spin_hit(player)     - touched by the spin attack
##   on_stomped(player)      - player landed on top of this body
##   on_head_bumped(player)  - player jumped into this body from below

signal died
signal jumped
signal spun

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_TRIGGER := 8
const LAYER_CRATE := 16
const LAYER_HAZARD := 32

const RUN_SPEED := 8.0
const WALK_SPEED := 3.5
const ACCEL := 55.0
const AIR_ACCEL := 32.0
const GRAVITY := 30.0
const FALL_GRAVITY := 40.0
const MAX_FALL := 28.0
const JUMP_SPEED := 12.5        # apex about 2.6 units
const DOUBLE_JUMP_SPEED := 11.0
const COYOTE := 0.12
const BUFFER := 0.12
const SPIN_TIME := 0.42
const SPIN_COOLDOWN := 0.18
const INVULN_TIME := 1.6

var model: HeroModel
var camera_yaw := 0.0
var control_enabled := true
var dead := false
var invulnerable := 0.0

var _spin_area: Area3D
var _spin_t := 0.0
var _spin_cd := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _air_jumps := 0
var _land_t := 0.0
var _hurt_t := 0.0
var _jump_held_possible := false
var _was_on_floor := true
var _last_dir := Vector2.ZERO
var _last_dir_age := 10.0
var _assist_dir := Vector2.ZERO
var _shadow: MeshInstance3D
var _step_t := 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = LAYER_PLAYER
	collision_mask = LAYER_WORLD | LAYER_CRATE
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.3
	cs.shape = cap
	cs.position.y = 0.65
	add_child(cs)
	model = HeroModel.new()
	add_child(model)

	_spin_area = Area3D.new()
	_spin_area.collision_layer = 0
	_spin_area.collision_mask = LAYER_ENEMY | LAYER_CRATE | LAYER_HAZARD
	_spin_area.monitoring = true
	var ss := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.15
	cyl.height = 1.2
	ss.shape = cyl
	ss.position.y = 0.7
	_spin_area.add_child(ss)
	add_child(_spin_area)

	# Blob shadow: always on, so landing spots are readable even on the Low profile.
	var k := MeshKit.new()
	k.tube(Vector3.ZERO, 0.45, 0.45, 0.02, Color.BLACK, Vector3.ZERO, 16)
	_shadow = k.instance()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0, 0, 0, 0.4)
	_shadow.material_override = sm
	_shadow.top_level = true
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)
	GameManager.player = self

func is_spinning() -> bool:
	return _spin_t > 0.0

func _physics_process(dt: float) -> void:
	invulnerable = maxf(invulnerable - dt, 0.0)
	_spin_t = maxf(_spin_t - dt, 0.0)
	_spin_cd = maxf(_spin_cd - dt, 0.0)
	_land_t = maxf(_land_t - dt, 0.0)
	_hurt_t = maxf(_hurt_t - dt, 0.0)
	model.visible = dead or invulnerable <= 0.0 or fmod(invulnerable, 0.16) > 0.06
	if dead:
		velocity.y = maxf(velocity.y - GRAVITY * dt, -MAX_FALL)
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE
		_air_jumps = 1 if GameManager.has_ability("double_jump") else 0
		_assist_dir = Vector2.ZERO
	else:
		_coyote = maxf(_coyote - dt, 0.0)

	var input := InputManager.move_vector() if control_enabled and _hurt_t <= 0.0 else Vector2.ZERO
	if input.length() > 0.2:
		_last_dir = input
		_last_dir_age = 0.0
		_assist_dir = Vector2.ZERO
	else:
		_last_dir_age += dt

	_buffer = maxf(_buffer - dt, 0.0)
	if control_enabled and _hurt_t <= 0.0:
		if Input.is_action_just_pressed("spin"):
			_try_spin()
		if Input.is_action_just_pressed("jump"):
			# Many TV remotes cannot send a direction and OK together, so a jump
			# just after letting go of a direction keeps that direction.
			if InputManager.using_remote() and input.length() < 0.2 and _last_dir_age < 0.3:
				_assist_dir = _last_dir
			if _coyote > 0.0:
				_buffer = BUFFER
			elif _air_jumps > 0:
				_air_jumps -= 1
				_do_jump(DOUBLE_JUMP_SPEED)
				Fx.burst(get_parent(), global_position, Color("bdf6ff"), 10, 3.0)
			else:
				_buffer = BUFFER
				# Remote has no spin button: OK again in the air spins.
				if InputManager.using_remote():
					_try_spin()
	if _buffer > 0.0 and _coyote > 0.0:
		_do_jump(JUMP_SPEED)

	if _assist_dir != Vector2.ZERO and input.length() < 0.2 and not on_floor:
		input = _assist_dir

	var basis_yaw := Basis(Vector3.UP, camera_yaw)
	var wish := basis_yaw * Vector3(input.x, 0, input.y)
	var top := WALK_SPEED if Input.is_action_pressed("sprint_walk") else RUN_SPEED
	var target := wish * top
	var accel := ACCEL if on_floor else AIR_ACCEL
	if _hurt_t <= 0.0:
		velocity.x = move_toward(velocity.x, target.x, accel * dt)
		velocity.z = move_toward(velocity.z, target.z, accel * dt)

	if not on_floor:
		var g := FALL_GRAVITY if velocity.y < 0.0 else GRAVITY
		velocity.y = maxf(velocity.y - g * dt, -MAX_FALL)
	# Short hop by releasing early: gamepad only, since some remotes send
	# press and release together.
	if _jump_held_possible and velocity.y > 4.0 and not InputManager.using_remote() and not Input.is_action_pressed("jump"):
		velocity.y *= 0.55
		_jump_held_possible = false

	var fall_speed := -velocity.y
	var pre_up := velocity.y
	move_and_slide()
	_resolve_contacts(fall_speed, pre_up)

	if is_on_floor() and not _was_on_floor and fall_speed > 6.0:
		_land_t = 0.16
		AudioManager.play("land", randf_range(0.95, 1.05), -6.0)
		Fx.burst(get_parent(), global_position, Color("e8dcc0"), 8, 2.0, 0.14, 4.0)
	_was_on_floor = is_on_floor()

	if _spin_t > 0.0:
		for b in _spin_area.get_overlapping_bodies() + _spin_area.get_overlapping_areas():
			if b.has_method("on_spin_hit"):
				b.on_spin_hit(self)

	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.5 and _hurt_t <= 0.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-16.0 * dt))
	_animate(flat.length(), dt)
	_update_shadow()

func _resolve_contacts(fall_speed: float, up_speed: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if other == null:
			continue
		var ny := c.get_normal().y
		if ny > 0.65 and fall_speed > 1.0 and other.has_method("on_stomped"):
			other.on_stomped(self)
		elif ny < -0.65 and up_speed > 1.0 and other.has_method("on_head_bumped"):
			other.on_head_bumped(self)

func _do_jump(v: float) -> void:
	velocity.y = v
	_buffer = 0.0
	_coyote = 0.0
	_jump_held_possible = true
	floor_snap_length = 0.0
	get_tree().create_timer(0.15, false).timeout.connect(func(): floor_snap_length = 0.3)
	AudioManager.play("jump", randf_range(0.96, 1.06))
	jumped.emit()

func _try_spin() -> void:
	if _spin_cd > 0.0 or _spin_t > 0.0:
		return
	_spin_t = SPIN_TIME
	_spin_cd = SPIN_TIME + SPIN_COOLDOWN
	# A little hang time makes air spins useful for longer gaps.
	if not is_on_floor() and velocity.y < 2.0:
		velocity.y = 2.0
	AudioManager.play("spin")
	spun.emit()

## Upward impulse from stomps and bounce crates.
func bounce(v := 10.0) -> void:
	velocity.y = v
	_coyote = 0.0
	_jump_held_possible = false
	_air_jumps = 1 if GameManager.has_ability("double_jump") else 0

func take_damage(from: Vector3, amount := 1) -> void:
	if dead or invulnerable > 0.0 or not control_enabled:
		return
	InputManager.rumble(0.4, 0.8, 0.25)
	AudioManager.play("hurt")
	if GameManager.damage(amount):
		_die()
		return
	invulnerable = INVULN_TIME
	_hurt_t = 0.3
	_spin_t = 0.0
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	velocity = away * 7.0 + Vector3.UP * 7.0

## Instant death: pits, lava.
func kill() -> void:
	if dead:
		return
	GameManager.damage(GameManager.MAX_HEALTH)
	AudioManager.play("hurt")
	_die()

func _die() -> void:
	dead = true
	_spin_t = 0.0
	velocity = Vector3(0, 6, 0)
	model.set_anim(HeroModel.Anim.DEATH)
	AudioManager.play("death")
	died.emit()

func respawn(t: Transform3D) -> void:
	global_transform = Transform3D(Basis.IDENTITY, t.origin)
	velocity = Vector3.ZERO
	dead = false
	invulnerable = INVULN_TIME
	_hurt_t = 0.0
	_buffer = 0.0
	_assist_dir = Vector2.ZERO
	_last_dir_age = 10.0
	model.set_anim(HeroModel.Anim.IDLE)
	reset_physics_interpolation()

func celebrate() -> void:
	control_enabled = false
	invulnerable = 0.0
	velocity = Vector3.ZERO
	model.rotation.y = camera_yaw + PI

func _animate(speed: float, dt: float) -> void:
	model.speed_ratio = clampf(speed / RUN_SPEED, 0.0, 1.0)
	var a := HeroModel.Anim.IDLE
	if not control_enabled and GameManager.running == false:
		a = HeroModel.Anim.VICTORY
	elif _hurt_t > 0.0:
		a = HeroModel.Anim.HURT
	elif _spin_t > 0.0:
		a = HeroModel.Anim.SPIN
	elif not is_on_floor():
		a = HeroModel.Anim.JUMP if velocity.y > 0.0 else HeroModel.Anim.FALL
	elif speed > 0.6:
		a = HeroModel.Anim.RUN
		_step_t -= dt * speed
		if _step_t <= 0.0:
			_step_t = 2.2
			AudioManager.play("step", randf_range(0.85, 1.15), -12.0)
	elif _land_t > 0.0:
		a = HeroModel.Anim.LAND
	model.set_anim(a)

func _update_shadow() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 12.0, LAYER_WORLD | LAYER_CRATE)
	var hit := space.intersect_ray(q)
	_shadow.visible = not hit.is_empty()
	if hit:
		var s := clampf(1.0 - (global_position.y - hit.position.y) * 0.08, 0.45, 1.0)
		_shadow.global_transform = Transform3D(Basis.from_scale(Vector3(s, 1, s)), hit.position + Vector3.UP * 0.03)
