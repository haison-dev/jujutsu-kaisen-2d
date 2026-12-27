extends Node2D

# Ground fractures stay anchored at the impact even when the player moves.
const INK := Color("211627")
const EMBER := Color("ff6318")
const SUN := Color("ffcd36")
const ICE := Color("1ebdff")
const HOT := Color("fff9cf")

func flare(at: Vector2, angle: float, radius: float, tint: Color, fade: float) -> void:
	if radius < 1.0 or fade < 0.01: return
	draw_circle(at, radius * 0.53, Color(tint, 0.19 * fade))
	for i in 10:
		var axis := Vector2.from_angle(angle + i * TAU / 10.0)
		var tip := at + axis * radius * (1.2 if i % 2 == 0 else 0.56)
		var side := axis.orthogonal() * radius * 0.16
		draw_colored_polygon([at - side, tip, at + side], Color(tint, fade))
		draw_line(at, tip.lerp(at, 0.28), Color(HOT, fade), radius * 0.06, true)
	draw_circle(at, radius * 0.22, Color(HOT, fade))

func ring(at: Vector2, size: Vector2, tint: Color, fade: float, width: float) -> void:
	if fade <= 0.01: return
	draw_set_transform(at, 0, size / size.x)
	draw_arc(Vector2.ZERO, size.x, 0, TAU, 56, Color(tint, fade * 0.23), width * 3.5, true)
	draw_arc(Vector2.ZERO, size.x, 0, TAU, 56, Color(tint, fade), width, true)
	draw_arc(Vector2.ZERO, size.x, 0, TAU, 56, Color(HOT, fade), width * 0.32, true)
	draw_set_transform(Vector2.ZERO)

func fracture(at: Vector2, t: float, radius: float, projection: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.46, 1.0, t)
	var reach := radius * (1.0 - pow(1.0 - t, 6.0) * 0.8)
	draw_circle(at, 23, Color(INK, 0.6 * fade))
	for i in 13:
		var axis := Vector2.from_angle(i * 2.4) * projection
		var ray := axis * reach * (0.6 + (i * 37 % 41) * 0.01)
		var bend := axis.orthogonal() * (10 + i % 4 * 4)
		var crack := PackedVector2Array([at, at + ray * 0.4, at + ray * 0.53 + bend, at + ray * 0.7 + bend * 0.5, at + ray])
		draw_polyline(crack, Color(INK, fade), 9.0, true)
		draw_polyline(crack, Color(EMBER, fade), 4.5, true)
		draw_polyline(crack, Color(HOT, fade), 1.8, true)
		var jump := 4.0 * t * (1.0 - t)
		var rock := at + ray * (0.3 + t * 0.85) + Vector2.UP * jump * (42 + i * 51 % 99)
		var edge := Vector2.from_angle(i + t * 6) * (6.0 + i % 5 * 2)
		var normal := edge.orthogonal()
		draw_colored_polygon([rock - edge, rock + normal, rock + edge, rock - normal * 0.5], Color(INK, fade))
		draw_colored_polygon([rock - edge, rock + normal, rock], Color(SUN, fade))
	ring(at, reach * projection, EMBER, 1.0 - t, 12.0)

func rush(from: Vector2, at: Vector2, fade: float) -> void:
	var path := at - from
	if path.length_squared() < 16.0: return
	var n := path.normalized().orthogonal()
	for i in 7:
		var shift := n * (i - 3) * 19.0 + Vector2.UP * 92
		var tip := at + shift
		var tail := tip - path * (0.5 + i % 3 * 0.25)
		var side := n * (6.0 + i % 2 * 4.0)
		draw_colored_polygon([tail, tip + side, tip - side], Color(ICE, fade * 0.57))
		var zig := PackedVector2Array([tail, tail.lerp(tip, 0.36) + side, tail.lerp(tip, 0.45) - side, tip])
		draw_polyline(zig, Color(ICE, fade), 6.0, true)
		draw_polyline(zig, Color(HOT, fade), 2.0, true)

func pierce(at: Vector2, axis: Vector2, t: float, echo: bool) -> void:
	var fade := 1.0 - t
	var push := 1.0 - fade * fade * fade
	var reach := 95.0 if echo else 195.0
	draw_set_transform(at, axis.angle())
	for i in 9:
		var y := float(i - 4) * 14
		var tip := Vector2(reach * push + 34 - absf(y) * 1.3, y)
		var root := Vector2(-65 + 65 * t, y * 0.55)
		draw_line(root, tip, Color(EMBER, fade * 0.5), 16, true)
		draw_line(root, tip, Color(HOT, fade), 4, true)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var size := 26.0 + push * 56.0 - 7.0 * i
		ring(at + axis * (reach * push - 38 * i), Vector2(size * 0.4, size), SUN, fade, 7.0)

func swing(at: Vector2, axis: Vector2, combo: int, t: float) -> void:
	var fade := 1.0 - t
	var side := axis.orthogonal() * (-1.0 if combo == 1 else 1.0)
	var size := 1.32 if combo == 2 else 1.0
	var path := PackedVector2Array()
	for i in 12:
		var u := i / 11.0
		var offset := (u - 0.72) * 135.0 + 46 * t
		var sweep := sin(u * PI) * (48 if combo == 1 else 21) - 18.0
		path.append(at + (axis * offset + side * sweep) * size)
	draw_polyline(path, Color(ICE, 0.35 * fade), 21 * size, true)
	draw_polyline(path, Color(ICE, fade), 9 * size, true)
	draw_polyline(path, Color(HOT, fade), 3 * size, true)
