extends RefCounted
## Base for test files in tests/test_*.gd. Each method named test_* is awaited.
## Use check(cond, msg), await frames(n), tap(action), hold/release.

var tree: SceneTree
var failures: Array[String] = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func frames(n: int) -> void:
	for i in n:
		await tree.physics_frame

func hold(action: String) -> void:
	Input.action_press(action)

func release(action: String) -> void:
	Input.action_release(action)

func release_all() -> void:
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(a)

func tap(action: String) -> void:
	hold(action)
	await frames(2)
	release(action)
