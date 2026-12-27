class_name Token
extends Area3D
## Sun Token. Spins and bobs in the vertex shader, so idle tokens cost no script time.

const FLOAT_Y := 0.8

static var _mat: ShaderMaterial
var taken := false
var _mi: MeshInstance3D

static func coin_mesh() -> ArrayMesh:
	var m := Gp.mesh("token", func(k: MeshKit):
		k.tube(Vector3.ZERO, 0.34, 0.34, 0.1, Color("f29f05"), Vector3(90, 0, 0), 16)
		k.tube(Vector3.ZERO, 0.25, 0.25, 0.14, Color("ffd93d"), Vector3(90, 0, 0), 16)
		for side in [-1.0, 1.0]:
			k.ball(Vector3(0, 0, side * 0.07), Vector3(0.1, 0.1, 0.04), Color("fff6b0"), Vector3.ZERO, 10)
			for i in 6:
				var a := TAU * i / 6.0
				k.ball(Vector3(cos(a) * 0.17, sin(a) * 0.17, side * 0.072), Vector3(0.035, 0.035, 0.02), Color("fff6b0"), Vector3.ZERO, 6))
	if _mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded;
varying float shade;
void vertex() {
	float ph = NODE_POSITION_WORLD.x * 0.7 + NODE_POSITION_WORLD.z * 0.55;
	float a = TIME * 2.8 + ph;
	mat3 r = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	VERTEX = r * VERTEX;
	VERTEX.y += sin(TIME * 3.0 + ph) * 0.08;
	vec3 n = r * NORMAL;
	shade = 0.8 + 0.2 * abs(n.z) + 0.55 * pow(max(sin(TIME * 3.3 + ph), 0.0), 12.0);
}
void fragment() {
	ALBEDO = COLOR.rgb * shade;
}"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		m.surface_set_material(0, _mat)
	return m

func _ready() -> void:
	collision_layer = 0
	collision_mask = PlayerController.LAYER_PLAYER
	monitorable = false
	var s := SphereShape3D.new()
	s.radius = 0.6
	Gp.shape(self, s, Vector3(0, FLOAT_Y, 0))
	_mi = MeshInstance3D.new()
	_mi.mesh = coin_mesh()
	_mi.position.y = FLOAT_Y
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.visibility_range_end = 70.0
	add_child(_mi)
	body_entered.connect(_on_body)
	GameManager.register_token()

func _on_body(body: Node3D) -> void:
	if taken or not body is PlayerController or body.dead:
		return
	taken = true
	set_deferred("monitoring", false)
	GameManager.add_token()
	AudioManager.play("token", randf_range(0.95, 1.08), -4.0)
	Fx.burst(get_parent(), _mi.global_position, Color("ffe66d"), 6, 3.0, 0.1, 6.0)
	var t := create_tween()
	t.tween_property(_mi, "position:y", FLOAT_Y + 1.4, 0.22).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_mi, "scale", Vector3.ONE * 0.15, 0.22).set_ease(Tween.EASE_IN)
	t.tween_callback(_mi.hide)
