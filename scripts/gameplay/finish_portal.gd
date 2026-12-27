class_name FinishPortal
extends Node3D
## Level exit: a stone ring with a swirling light.

static var _swirl: ShaderMaterial
var arm_delay := 0.0
var done := false

func _ready() -> void:
	Gp.part(self, "portal_ring", func(k: MeshKit):
		k.box(Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 1.4), Color("8c8674"))
		for i in 14:
			var a := TAU * i / 14.0
			k.ball(Vector3(cos(a) * 1.65, 1.85 + sin(a) * 1.65, 0), Vector3(0.4, 0.4, 0.34), Color("b6b09a").darkened((i % 3) * 0.1), Vector3(0, 0, rad_to_deg(a)), 8))
	Gp.part(self, "portal_gems", func(k: MeshKit):
		for i in 5:
			var a := PI * (i + 0.5) / 5.0
			k.ball(Vector3(cos(a) * 1.65, 1.85 + sin(a) * 1.65, 0.34), Vector3(0.14, 0.14, 0.1), Color("ffe66d"), Vector3.ZERO, 6), true)
	if _swirl == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 p;
void vertex() { p = VERTEX.xy / 1.45; }
void fragment() {
	float r = length(p);
	float s = sin(atan(p.y, p.x) * 4.0 + r * 9.0 - TIME * 5.0) * 0.5 + 0.5;
	vec3 c = mix(vec3(0.02, 0.45, 0.6), vec3(1.0, 0.82, 0.2), s * s);
	ALBEDO = mix(vec3(1.0, 0.97, 0.75), c, smoothstep(0.0, 0.55, r));
}"""
		_swirl = ShaderMaterial.new()
		_swirl.shader = sh
	var disc := Gp.part(self, "portal_disc", func(k: MeshKit):
		k.tube(Vector3.ZERO, 1.45, 1.45, 0.04, Color.WHITE, Vector3(90, 0, 0), 24), true, Vector3(0, 1.85, 0))
	disc.material_override = _swirl

func _physics_process(dt: float) -> void:
	arm_delay = maxf(arm_delay - dt, 0.0)
	if done or arm_delay > 0.0:
		return
	var p := Gp.player(self)
	if p and not p.dead and Gp.in_box(p, global_position + Vector3(0, 1.5, 0), Vector3(1.1, 1.5, 0.5)):
		done = true
		Fx.burst(get_parent(), global_position + Vector3.UP * 1.8, Color("ffe66d"), 30, 7.0, 0.2, 4.0)
		GameManager.complete_level()
