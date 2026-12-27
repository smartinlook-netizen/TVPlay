class_name VillageMap
extends RefCounted
## Where everything in the village stands. Shared by the rules and the graphics.
## Coordinates are x and z; tall buildings stand only behind the north edge, so
## they never hide the horse from the camera.

const AREA := Rect2(-34, -7.4, 68, 22.4)
const CART := Vector2(3, 12.6)
const DROP := 3.5                          # delivery distance from the cart

## name, area on the ground
const PLACES := [
	["Gazdovský dvor", Rect2(-34, -7.4, 16, 12.6)],
	["Kostol", Rect2(-18, -7.4, 14, 11.4)],
	["Námestie", Rect2(-4, -7.4, 18, 13.4)],
	["Dom starostu", Rect2(14, -7.4, 20, 9.4)],
	["Jarmok", Rect2(14, 2, 20, 13)],
	["Sad", Rect2(-34, 5.2, 24, 9.8)],
]

const TREES := [Vector2(-31, 9), Vector2(-27, 12.4), Vector2(-23.5, 8.8), Vector2(-19.5, 12.2), Vector2(-16, 9), Vector2(-13.5, 13)]
const STALLS := [Vector2(18, 5.2), Vector2(23.6, 5.2), Vector2(29.2, 5.2), Vector2(20.6, 11.4), Vector2(26.4, 11.4)]
const TABLES := [Vector2(-0.5, -3.4), Vector2(9.6, -3.6), Vector2(10.6, 1.2)]
const CRATES := [Vector2(-19.6, -6.2), Vector2(-20.6, 3.6), Vector2(12.6, -6.4), Vector2(31.8, 13.2), Vector2(-5.6, 6.4), Vector2(16, -1.2)]
const HORSES := [Vector3(-29.2, -0.4, 20), Vector3(-26.0, 2.4, 170), Vector3(12.6, 8.6, 200)]     # x, z, yaw
const WELL := Vector2(4.6, -0.4)
const POND := Vector2(-9.4, 9.6)
const HAY := [Vector2(-32, -5.6), Vector2(-30.4, -6.0), Vector2(-22.4, -1.6)]

## Fences and other long obstacles that do not block the view.
const LOW := [
	Rect2(-18.2, -7.4, 0.4, 5.8), Rect2(-18.2, 1.6, 0.4, 3.8),
	Rect2(-34, 5.0, 7.0, 0.4), Rect2(-23.4, 5.0, 5.2, 0.4),
	Rect2(13.8, -7.4, 0.4, 3.4), Rect2(13.8, 0.0, 0.4, 2.0), Rect2(25, 1.8, 9.0, 0.4),
	Rect2(1.6, 13.2, 2.8, 1.5),
]

## Where things to steal can lie: x, z, height, what may be there.
const SPOTS := [
	[-24.6, -7.6, 1.2, ["kolac"]], [-27.5, -6.8, 1.9, ["klobasy", "trenky"]], [-33, 3.6, 0.0, ["tekvica"]], [-21.4, 1.4, 0.0, ["tekvica", "syr"]],
	[-30.6, 1.8, 0.0, ["sliepka"]], [-25, -3.6, 0.0, ["sliepka"]], [-22, 3.4, 0.0, ["sliepka"]],
	[-11.2, -7.0, 0.0, ["svietnik"]], [-15.6, -5.0, 0.0, ["zvonec", "svietnik"]], [-7, -4.6, 0.0, ["zvonec", "obraz"]], [-6.2, 2.6, 0.0, ["kolac", "klobasy"]],
	[-0.5, -3.4, 0.85, ["klobasy", "syr"]], [9.6, -3.6, 0.85, ["kolac", "klobasy"]], [10.6, 1.2, 0.85, ["syr", "pernik"]], [2.6, -7.0, 1.2, ["kolac"]], [0.4, 3.6, 0.0, ["sliepka"]],
	[20.5, -7.2, 1.9, ["trenky"]], [23.4, -7.2, 1.9, ["trenky", "klobasy"]], [28.4, -7.4, 1.2, ["obraz", "kolac"]], [32.4, -4.6, 0.0, ["tekvica"]], [18, -4.2, 0.0, ["obraz"]],
	[18, 5.2, 1.0, ["pernik"]], [23.6, 5.2, 1.0, ["syr"]], [29.2, 5.2, 1.0, ["klobasy"]], [20.6, 11.4, 1.0, ["pernik", "zvonec"]], [26.4, 11.4, 1.0, ["obraz", "svietnik"]],
	[-31.8, 14, 0.0, ["tekvica"]], [-11, 5.2, 0.0, ["sliepka"]],
]

## Who watches: name, looks (WeddingGuest kind), walk.
const GUARDS := [
	["Gazda", 4, [Vector2(-24.4, -5.4), Vector2(-24.4, 0.4), Vector2(-32, 1.0), Vector2(-28.4, -3.6)]],
	["Krčmár", 6, [Vector2(6.4, -5.6), Vector2(1.2, -5.6), Vector2(0.6, 1.6), Vector2(7.6, 3.2)]],
	["Trhovníčka", 5, [Vector2(17, 8.4), Vector2(30, 8.4), Vector2(30, 9.0), Vector2(17, 8.8)]],
	["Kostolník", 10, [Vector2(-14.6, -2.6), Vector2(-6.4, -2.6), Vector2(-7.6, 2.8), Vector2(-14.6, 1.6)]],
	["Starosta", 8, [Vector2(17, -5.6), Vector2(31, -5.6), Vector2(30, -1.0), Vector2(19, -1.6)]],
]

static func place_at(p: Vector2) -> String:
	for x in PLACES:
		if (x[1] as Rect2).has_point(p.clamp(AREA.position, AREA.end - Vector2(0.01, 0.01))):
			return x[0]
	return ""

static func circles() -> Array:
	var c := [[WELL, 1.25], [POND, 2.7]]
	for t in TREES:
		c.append([t, 0.45])
	for h in HAY:
		c.append([h, 0.95])
	for t in TABLES:
		c.append([t, 0.8])
	for h in HORSES:
		c.append([Vector2(h.x, h.y), 0.8])
	return c

## Solid boxes; stalls also block the view.
static func boxes() -> Array:
	return LOW + stalls()

static func stalls() -> Array:
	return STALLS.map(func(s: Vector2) -> Rect2: return Rect2(s.x - 1.5, s.y - 0.7, 3.0, 1.4))
