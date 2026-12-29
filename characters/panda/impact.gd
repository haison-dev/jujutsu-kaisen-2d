extends "res://characters/figure/energy_stroke.gd"

const ICE := Color("28dfff")
const SUN := Color("ffbe25")
const INK := Color("362038")
const HORN_ROOTS := [Vector2(1480, 274), Vector2(1436, 234), Vector2(1519, 367)]
const HORN_AXES := [Vector2(201, -102), Vector2(209, -187), Vector2(75, -86)]
const HORN_WIDTHS := [34.0, 49.0, 24.0]
static var _horn_edge := PackedVector2Array([Vector2(-0.06,-0.9), Vector2(0.19,-1.1), Vector2(0.45,-1.06), Vector2(0.76,-0.6),
	Vector2(1.08,0.07), Vector2(0.65,-0.01), Vector2(0.37,0.33), Vector2(0.05,1.06), Vector2(-0.04,0.62)])
static var _horn_side := PackedVector2Array([Vector2(-0.03,-0.76), Vector2(0.14,-0.9), Vector2(0.49,-0.87), Vector2(0.95,-0.06),
	Vector2(0.64,-0.17), Vector2(0.35,0.19), Vector2(0.06,0.86), Vector2(-0.01,0.40)])
static var _horn_shine := PackedVector2Array([Vector2(-0.02,-0.7), Vector2(0.17,-0.87), Vector2(0.47,-0.84),
	Vector2(0.94,-0.07), Vector2(0.54,-0.47), Vector2(0.26,-0.2), Vector2(0.035,0.48)])
static var _crest_profile := PackedVector2Array([Vector2(870, 486), Vector2(1004, 419), Vector2(842, 337),
	Vector2(928, 304), Vector2(776, 131), Vector2(932, 170), Vector2(865, 24), Vector2(1053, 90),
	Vector2(1086, -6), Vector2(1204, 125), Vector2(1250, 65), Vector2(1325, 185), Vector2(1448, 231),
	Vector2(1531, 376), Vector2(1580, 406), Vector2(1557, 500), Vector2(1518, 446), Vector2(1370, 442),
	Vector2(1500, 498), Vector2(1455, 539), Vector2(1308, 483), Vector2(1206, 497), Vector2(987, 607),
	Vector2(1069, 474)])
static var _crest_eye := PackedVector2Array([Vector2(1284, 286), Vector2(1401, 330), Vector2(1346, 355), Vector2(1318, 340)])

func _ready() -> void:
	super()
	prepare_stroke(ICE, Color("3156ea"))
	prepare_stroke(SUN, Color("ff4b12"))

static func crest_weight(elapsed: float, start: float, impact: float, end: float) -> float:
	return smoothstep(start, impact - 0.04, elapsed) * (1.0 - smoothstep(impact + 0.04, end, elapsed))

# Coordinates on the charge painting, relative to the moving chin.
func draw_frill(weight: float) -> void:
	var center := Vector2(1230, 310)
	var size := Vector2(410, 375) * weight
	glow(center, size * 1.15, SUN, weight * 0.52)
	for i in 7:
		var angle := 2.62 + i * 0.44
		var rim := center + Vector2.from_angle(angle) * size
		streak(center, rim + Vector2(-165, -80) * weight, 32, 64, SUN, weight * 0.8)
		crescent(center, size, angle, 0.58, 34, SUN, weight)

func draw_horns(weight: float) -> void:
	for i in 3:
		var axis: Vector2 = HORN_AXES[i]
		var basis := Transform2D(axis.angle(), HORN_ROOTS[i]).scaled_local(Vector2(axis.length(), HORN_WIDTHS[i]) * weight)
		draw_colored_polygon(basis.scaled_local(Vector2(1.05, 1.19)) * _horn_edge, SUN)
		draw_colored_polygon(basis * _horn_edge, INK)
		draw_colored_polygon(basis * _horn_side, Color("c69565") if i == 0 else Color("f3cb95"))
		draw_colored_polygon(basis * _horn_shine, Color("fff2cf") if i == 0 else HOT)

func draw_horn_shadow(weight: float) -> void:
	draw_colored_polygon(_crest_profile, Color(INK, weight * 0.83))
	draw_polyline(_crest_profile, Color(SUN, weight), 16, true)
	for i in 4:
		streak(_crest_profile[4 + 2 * i], Vector2(1227, 362), -47, 30, SUN, weight)
	draw_colored_polygon(_crest_eye, Color(HOT, weight))
	streak(Vector2(1295, 292), Vector2(1468, 334), 3, 17, SUN, weight)
	streak(Vector2(1143, 448), Vector2(1498, 479), -32, 31, SUN, weight)
	draw_horns(weight)

func draw_pull(at: Vector2, t: float, radius: float, projection: Vector2, points: Array[Vector2], gap: float) -> void:
	var fade := 1.0 - smoothstep(0.42, 1.0, t)
	var size := radius * projection * (1.0 - 0.90 * pow(1.0 - t, 5.0))
	for i in 4:
		var angle := i * PI * 0.5 + t * 0.83
		crescent(at, size, angle, 1.75, 15 * fade, SUN, fade)
		crescent(at, size * (0.83 + 0.12 * t), angle - 0.38, 1.18, 6, SUN, fade * 0.7)
	for point in points:
		var direction := (point - at) / projection
		if direction.length() > gap:
			var stop := at + direction.limit_length(gap) * projection
			streak(point, point.lerp(stop, smoothstep(0.0, 0.46, t)), 11, 9, SUN, fade)
		crescent(point, Vector2(29, 12) * (1.0 + t), -t * TAU, 4.8, 8, SUN, fade)

func fracture(at: Vector2, t: float, radius: float, projection: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.4, 1.0, t)
	glow(at, projection * radius, SUN, fade * .52)
	var reach := radius * (1.0 - pow(1.0 - t, 6.0) * 0.78)
	for i in 11:
		var axis := Vector2.from_angle(i * 2.4) * projection
		var ray := axis * reach * (0.52 + (i * 37 % 41) * 0.01)
		var bend := axis.orthogonal() * (11 + i % 4 * 4)
		var mid := at + ray * 0.55 + bend
		var first := at + ray * 0.4
		var tip := at + ray
		draw_polyline([at, first, mid, tip], Color(INK, fade), 5, true)
		streak(at, first, -2, 11, SUN, fade)
		streak(mid, tip, 2, 5, SUN, fade * 0.8)
		var jump := 4.0 * t * (1.0 - t)
		var rock := at + ray * (0.4 + t * 0.8) + Vector2.UP * jump * (46 + i * 51 % 106)
		var edge := Vector2.from_angle(i + t * 6) * (5.0 + i % 5 * 2)
		var normal := edge.orthogonal()
		draw_colored_polygon([rock - edge, rock + normal, rock + edge, rock - normal * 0.5], Color(INK, fade))
		draw_colored_polygon([rock - edge, rock + normal, rock], Color(SUN, fade))
		if i % 2 == 0:
			var base := at + ray * 0.92
			streak(base, base + ray * 0.35 + Vector2.UP * (52 + i * 8) * jump, 10, 21 * fade, SUN, fade)
	for i in 5:
		var phase := i * TAU / 5 + t * 0.58
		crescent(at, reach * projection, phase, 1.38, 26 * (1 - t), SUN, fade)
		crescent(at, reach * projection * .84, phase + .33, .96, 8, SUN, fade * .83)

func aftershock(at: Vector2, t: float, inner: float, radius: float, projection: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.44, 1.0, t)
	var spread := 1.0 - pow(1.0 - t, 4.0)
	var reach := lerpf(inner, radius, spread)
	for i in 11:
		var axis := Vector2.from_angle(i * 2.4) * projection
		# Continue from the same eleven crack tips left by the first wave.
		var root := at + axis * inner * (0.52 + (i * 37 % 41) * 0.01)
		var tip := root.lerp(at + axis * radius, spread)
		var fork := root.lerp(tip, 0.48) + axis.orthogonal() * spread * (17 + i % 3 * 6)
		var branch := fork + (tip - fork).rotated(0.74) * 0.72
		draw_polyline([root, fork, tip], Color(INK, fade), 7, true)
		streak(root, fork, -2, 5, SUN, fade)
		streak(fork, tip, 1, 8, SUN, fade)
		streak(fork, branch, -2, 4, SUN, fade)
		var jump := 4.0 * t * (1.0 - t)
		streak(tip, tip + Vector2.UP * (44 + i * 31 % 86) * jump, 9, 16 * fade, SUN, fade)
	for i in 6:
		crescent(at, reach * projection, i * TAU / 6.0 - 0.54 * t, 1.21, 18, SUN, fade)

func rush(from: Vector2, at: Vector2, fade: float, tint := ICE) -> void:
	var path := at - from
	if path.length_squared() < 16.0 or fade <= 0.01: return
	var n := path.normalized().orthogonal()
	var shoulder := at + Vector2.UP * 87
	var length := minf(path.length(), 390) * sqrt(fade)
	var back := -path.normalized() * length
	glow(shoulder + back * .33, Vector2(154, 88), tint, fade * .66)
	streak(shoulder + back, shoulder, 10, 46, tint, fade)
	for i: int in [-1, 1]:
		var side := n * i
		var start := shoulder + back * (.82 + i * .12)
		streak(start + side * 11, shoulder + side * 20, i * 44, 23, tint, fade)
		streak(start + side * 43, shoulder + side * 27, i * 29, 8, tint, fade)
		streak(start - side * 22, shoulder + side * 47, i * 5, 9, tint, fade * .82)

func pierce(at: Vector2, axis: Vector2, t: float, echo: bool) -> void:
	var fade := 1.0 - t
	var push := 1.0 - fade * fade * fade
	var reach := 114.0 if echo else 212.0
	draw_set_transform(at, axis.angle())
	var head := Vector2.RIGHT * (30 + reach * push)
	var tail := Vector2.RIGHT * (reach * t * t - 40)
	glow(head.lerp(tail, .5), Vector2(130, 76), SUN, .7 * fade)
	streak(tail, head, 0, 36 * fade, SUN, fade)
	for i: int in [-1, 1]:
		var tip := head - Vector2(27, i * 14)
		streak(tail, tip, i * (26 + 10 * push), 14 * fade, SUN, fade)
		streak(tail, tip + Vector2(28, i * 30), -i * 20, 6, SUN, fade)
		crescent(head * 0.42, Vector2(28, 68) * (push + 0.34), i * 0.94, 2.4, 14, SUN, fade)
	draw_set_transform(Vector2.ZERO)

func swing(at: Vector2, axis: Vector2, combo: int, t: float) -> void:
	var power := 1.36 if combo == 2 else 1.0
	var side := -1.0 if combo == 1 else 1.0
	var start := at - axis * (100 - 122 * t) * power
	var end := at + axis * (35 + 56 * t) * power
	streak(start, end, 28 * side, 15 * power * (1 - t), ICE, 1 - t)
	streak(start, end, 46 * side, 5 * power, ICE, 1 - t)
