class_name Gp
extends RefCounted
## Shared helpers for gameplay objects: cached meshes, player lookup, debris.

const PLAYER_RADIUS := 0.36
const PLAYER_HEIGHT := 1.3
const FAR_SQ := 55.0 * 55.0   # objects further than this from the player idle

static var _meshes := {}

## Mesh built once per key; `build` receives an empty MeshKit.
static func mesh(key: String, build: Callable, glow := false) -> ArrayMesh:
	key += "@%.2f" % MeshKit.detail
	if not _meshes.has(key):
		var k := MeshKit.new()
		build.call(k)
		_meshes[key] = k.mesh(glow)
	return _meshes[key]

static func part(parent: Node, key: String, build: Callable, glow := false, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(key, build, glow)
	mi.position = pos
	if glow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func player(n: Node) -> PlayerController:
	var p := GameManager.player
	if p != null and is_instance_valid(p) and p.is_inside_tree():
		return p as PlayerController
	return n.get_tree().get_first_node_in_group("player") as PlayerController

static func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## True if the player capsule touches an axis-aligned box in world space.
static func in_box(p: Node3D, center: Vector3, half: Vector3) -> bool:
	var at := p.global_position
	return absf(at.x - center.x) < half.x + PLAYER_RADIUS * 0.7 and absf(at.z - center.z) < half.z + PLAYER_RADIUS * 0.7 \
		and at.y < center.y + half.y and at.y + PLAYER_HEIGHT > center.y - half.y

static func shape(parent: Node, s: Shape3D, pos := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.position = pos
	parent.add_child(cs)
	return cs

static func box_shape(parent: Node, size: Vector3, pos := Vector3.ZERO) -> CollisionShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return shape(parent, b, pos)

static func cylinder_shape(parent: Node, radius: float, height: float, pos := Vector3.ZERO) -> CollisionShape3D:
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	return shape(parent, c, pos)

## Area that reports the player entering it.
static func trigger(parent: Node, size: Vector3, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = PlayerController.LAYER_PLAYER
	a.monitorable = false
	box_shape(a, size)
	a.position = pos
	parent.add_child(a)
	return a

## A few chunks that fly apart and vanish.
static func debris(parent: Node3D, pos: Vector3, chunk: Mesh, count := 6) -> void:
	var n := maxi(3, int(count * SettingsManager.particle_scale() + 1.0))
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = chunk
		parent.add_child(mi)
		mi.global_position = pos
		var a := TAU * i / n + randf()
		var out := Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 2.2)
		var up := pos + out * 0.5 + Vector3.UP * randf_range(0.6, 1.4)
		var t := mi.create_tween()
		t.tween_property(mi, "global_position", up, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(mi, "global_position", pos + out + Vector3.DOWN * 0.6, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(mi, "scale", Vector3.ONE * 0.2, 0.4)
		t.tween_callback(mi.queue_free)
		mi.create_tween().tween_property(mi, "rotation", Vector3(randf() * 8.0, randf() * 8.0, randf() * 8.0), 0.62)

## Flat glowing ring of outer radius 1, for telegraphs and markers.
static func ring_mesh(key: String, color: Color, inner := 0.82) -> ArrayMesh:
	return mesh(key, func(k: MeshKit):
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(inner, 0), Vector2(inner, 0.05), Vector2(1.0, 0.05), Vector2(1.0, 0)]), color, 28), true)
