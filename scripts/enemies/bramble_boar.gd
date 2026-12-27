class_name BrambleBoar
extends EnemyBase
## Scrapes the ground, charges in a straight line, then sits dazed. Only a
## dazed boar can be beaten; jump over the charge.

enum State { IDLE, SCRAPE, CHARGE, DAZED, RETURN }

const SCRAPE_TIME := 0.9
const DAZED_TIME := 2.6
const CHARGE_SPEED := 11.0

var charge_range := 10.0
var state := State.IDLE
var _t := 0.0
var _dir := Vector3.BACK
var _run := 0.0
var _body: MeshInstance3D
var _stars: Node3D
var _mark: MeshInstance3D

func setup() -> void:
	radius = 0.8
	height = 1.25
	burst_color = Color("7ac943")
	model.rotation.y = PI     # waits facing back down the path
	_body = Gp.part(model, "boar", func(k: MeshKit):
		k.ball(Vector3(0, 0.72, 0.12), Vector3(0.68, 0.55, 0.85), Color("8a4b32"), Vector3.ZERO, 14, Color("a8623e"))
		k.ball(Vector3(0, 0.68, -0.62), Vector3(0.48, 0.44, 0.42), Color("a8623e"), Vector3.ZERO, 12)
		k.tube(Vector3(0, 0.56, -1.05), 0.24, 0.22, 0.22, Color("e59a86"), Vector3(-90, 0, 0), 12)
		for s in [-1.0, 1.0]:
			k.ball(Vector3(s * 0.09, 0.57, -1.17), Vector3(0.055, 0.07, 0.03), Color("4a2118"), Vector3.ZERO, 6)
			k.cone(Vector3(s * 0.34, 0.55, -0.98), 0.09, 0.45, Color("fff4d6"), Vector3(-35, 0, -s * 35), 6)
			k.cone(Vector3(s * 0.36, 1.12, -0.5), 0.15, 0.35, Color("6b3624"), Vector3(0, 0, -s * 35), 6)
			for z in [-0.38, 0.55]:
				k.tube(Vector3(s * 0.4, 0.18, z), 0.13, 0.17, 0.38, Color("4a2a1c"), Vector3.ZERO, 8)
		eyes(k, Vector3(0, 0.88, -0.95), 0.2, 0.13, 28.0, Color("3a1a10"))
		# Bramble mane.
		for i in 9:
			var z := -0.35 + (i % 5) * 0.27
			var x := ((i % 3) - 1) * 0.27
			k.ball(Vector3(x, 1.2 - absf(x) * 0.3, z), Vector3(0.24, 0.18, 0.24), Color("3d8b3d"), Vector3.ZERO, 7)
			k.cone(Vector3(x * 1.3, 1.4 - absf(x) * 0.35, z), 0.07, 0.3, Color("7ac943"), Vector3(30, 0, -x * 80), 5)
			if i % 3 == 0:
				k.ball(Vector3(x + 0.1, 1.38, z), Vector3.ONE * 0.08, Color("ff4f81"), Vector3.ZERO, 6))
	_stars = Node3D.new()
	_stars.position = Vector3(0, 1.75, 0)
	add_child(_stars)
	Gp.part(_stars, "boar_stars", func(k: MeshKit):
		for i in 3:
			var at := Vector3(cos(TAU * i / 3.0) * 0.6, 0, sin(TAU * i / 3.0) * 0.6)
			for j in 3:
				k.box(at, Vector3(0.3, 0.08, 0.08), Color("ffe66d"), Vector3(0, 0, j * 60)), true)
	_stars.hide()
	_mark = Gp.part(self, "boar_mark", func(k: MeshKit):
		k.box(Vector3(0, 0.6, 0), Vector3(0.22, 0.6, 0.12), Color("ff4d3a"))
		k.box(Vector3(0, 0.1, 0), Vector3(0.22, 0.2, 0.12), Color("ff4d3a")), true, Vector3(0, 1.75, 0))
	_mark.hide()

func think(player: PlayerController, dt: float) -> void:
	_t -= dt
	var to := player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	match state:
		State.IDLE:
			_body.position.y = sin(clock * 2.5) * 0.03
			if flat.length() < charge_range and absf(to.y) < 2.0 and not player.dead:
				_set_state(State.SCRAPE, SCRAPE_TIME)
				AudioManager.play_at("boar_charge", get_parent(), global_position)
		State.SCRAPE:
			# Aim is locked for the last 0.3 s so a sidestep also works.
			if _t > 0.3:
				_dir = flat.normalized() if flat.length() > 0.1 else Vector3.BACK
			face(_dir, dt)
			_body.position = Vector3(sin(clock * 45.0) * 0.04, 0, 0)
			_body.rotation.x = -0.18
			if fmod(_t, 0.25) < dt:
				Fx.burst(get_parent(), global_position - _dir * 0.7, Color("c9a26b"), 5, 3.0, 0.14)
			if _t <= 0.0:
				_run = 0.0
				_set_state(State.CHARGE, 4.0)
		State.CHARGE:
			face(_dir, dt, 30.0)
			var step := CHARGE_SPEED * dt
			_body.position.y = absf(sin(clock * 22.0)) * 0.1
			if _run >= charge_range or _blocked():
				_set_state(State.DAZED, DAZED_TIME)
				AudioManager.play_at("stomp", get_parent(), global_position)
				Fx.burst(get_parent(), global_position + _dir * 0.9 + Vector3.UP * 0.5, Color("d8ccb0"), 10, 3.0)
			else:
				position += _dir * step
				_run += step
		State.DAZED:
			_stars.rotation.y += dt * 5.0
			_body.rotation.z = sin(clock * 6.0) * 0.14
			if _t <= 0.0:
				_set_state(State.RETURN, 0.0)
		State.RETURN:
			var back := home - position
			face(back, dt)
			position = position.move_toward(home, 3.0 * dt)
			if position.distance_to(home) < 0.05:
				model.rotation.y = PI
				_set_state(State.IDLE, 0.0)

## Wall, crate or drop ahead?
func _blocked() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.5
	var mask := PlayerController.LAYER_WORLD | PlayerController.LAYER_CRATE
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + _dir * 1.2, mask)):
		return true
	var ahead := from + _dir * 1.1
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 1.2, mask)).is_empty()

func _set_state(s: State, time: float) -> void:
	state = s
	_t = time
	_stars.visible = s == State.DAZED
	_mark.visible = s == State.SCRAPE
	_body.position = Vector3.ZERO
	_body.rotation = Vector3.ZERO

func on_spin_hit(player: Node) -> void:
	if state == State.DAZED:
		die("spin")
	elif state == State.CHARGE:
		(player as PlayerController).take_damage(global_position)
	elif not defeated:
		var p := player as PlayerController
		var away := p.global_position - global_position
		away.y = 0.0
		p.velocity.x = away.normalized().x * 9.0
		p.velocity.z = away.normalized().z * 9.0

func player_stomp(p: PlayerController) -> void:
	if state == State.DAZED:
		super.player_stomp(p)
	else:
		# Landing on its bramble back just springs you off.
		p.bounce(10.0)
		AudioManager.play("bounce")

func player_touch(p: PlayerController) -> void:
	if state != State.DAZED:
		p.take_damage(global_position)

func on_defeated() -> void:
	_stars.hide()
	_mark.hide()

func on_reset() -> void:
	_set_state(State.IDLE, 0.0)
	model.rotation.y = PI
