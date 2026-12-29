extends "res://characters/figure/energy_stroke.gd"

const ICE := Color("28dfff")
const SUN := Color("ffbe25")
const INK := Color("362038")

func _ready() -> void:
	super()
	prepare_stroke(ICE, Color("3156ea"))
	prepare_stroke(SUN, Color("ff4b12"))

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

func rush(from: Vector2, at: Vector2, fade: float) -> void:
	var path := at - from
	if path.length_squared() < 16.0 or fade <= 0.01: return
	var n := path.normalized().orthogonal()
	var shoulder := at + Vector2.UP * 87
	var length := minf(path.length(), 390) * sqrt(fade)
	var back := -path.normalized() * length
	glow(shoulder + back * .33, Vector2(154, 88), ICE, fade * .66)
	streak(shoulder + back, shoulder, 10, 46, ICE, fade)
	for i: int in [-1, 1]:
		var side := n * i
		var start := shoulder + back * (.82 + i * .12)
		streak(start + side * 11, shoulder + side * 20, i * 44, 23, ICE, fade)
		streak(start + side * 43, shoulder + side * 27, i * 29, 8, ICE, fade)
		streak(start - side * 22, shoulder + side * 47, i * 5, 9, ICE, fade * .82)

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
