extends RefCounted

# Coordinates are local to the caller's current draw transform.
const INK := Color("191430")
const BLUE := Color("30cce9")
const ICE := Color("ddffff")
const STEPS := 18
const SPLASH := preload("res://characters/megumi/toad_splash.png")
const WATERLINE := [Vector2(312,462), Vector2(307,461), Vector2(314,502), Vector2(302,503)]
var blade := PackedVector2Array()
var fork := PackedVector2Array()
var shard := PackedVector2Array()

func _init() -> void:
	blade.resize(STEPS*2)
	fork.resize(9)
	shard.resize(4)

func sweep(canvas: CanvasItem, a: Vector2, b: Vector2, bow: float, width: float, tint: Color) -> void:
	if tint.a <= 0 or width < 0.15 or a.distance_squared_to(b) < 1:
		return
	var normal := (b-a).orthogonal().normalized()
	# Short sparks need only four vertices. Near the end of a burst the
	# extra samples on a curved blade can round to coincident positions.
	if is_zero_approx(bow):
		var center := a.lerp(b,0.64)
		shard[0] = a
		shard[1] = center+normal*width*0.55
		shard[2] = b
		shard[3] = center-normal*width*0.55
		canvas.draw_colored_polygon(shard,tint)
		return
	blade[0] = a
	blade[STEPS] = b
	for i in range(1,STEPS):
		var t := float(i)/STEPS
		var curve := 4*t*(1-t)
		var mid := a.lerp(b,t) + normal*bow*curve
		var edge := normal*width*curve*t
		blade[i] = mid + edge
		blade[2*STEPS-i] = mid - edge
	canvas.draw_colored_polygon(blade,tint)

func burst(canvas: CanvasItem, at: Vector2, t: float, size: float, color: Color, count := 14) -> void:
	if t < 0 or t >= 1: return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in count:
		var ray := Vector2.from_angle(i * 2.4 + 0.41) * size * (0.75 + 0.25 * sin(i * 43.1))
		var head := at + ray * (0.32 + 1.3 * t - 0.62 * t * t) + Vector2(0, t * t * size * 0.26)
		var tail := head - ray * (0.36 - 0.27 * t)
		var mid := tail.lerp(head, 0.6)
		var normal := ray.orthogonal().normalized() * (4.0 * (1.0 - t))
		var edge := Color(color, 1.0 - t * t)
		var n := i * 4
		points.append_array([tail, mid + normal, head, mid - normal])
		colors.append_array([Color(color,0.0), edge, Color(Color.WHITE, 1.0 - t), edge])
		indices.append_array([n,n+1,n+2,n,n+2,n+3])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)

func lightning(canvas: CanvasItem, a: Vector2, b: Vector2, phase: float, alpha: float) -> void:
	if alpha <= 0 or a.distance_squared_to(b) < 4:
		return
	var normal := (b-a).orthogonal()*0.13
	for i in fork.size():
		var t := i/8.0
		fork[i] = a.lerp(b,t)+normal*sin(t*PI)*sin(i*3.7+phase)
	canvas.draw_polyline(fork,Color("5627ae",0.55*alpha),9,true)
	canvas.draw_polyline(fork,Color("ad80ff",alpha),4,true)
	canvas.draw_polyline(fork,Color(ICE,alpha),1.7,true)

# Tight cells exclude the neighboring paint. Each pivot is in sheet coordinates.
const SHEET := preload("res://characters/megumi/shadow_bursts.png")
const CELLS := [
	Rect2(16, 145, 282, 135), Rect2(316, 88, 303, 194), Rect2(629, 0, 319, 284), Rect2(960, 52, 296, 226),
	Rect2(48, 380, 224, 188), Rect2(318, 335, 297, 267), Rect2(622, 295, 334, 309), Rect2(962, 328, 295, 264),
	Rect2(54, 650, 232, 228), Rect2(330, 610, 275, 295), Rect2(616, 606, 343, 298), Rect2(968, 612, 285, 292),
	Rect2(37, 950, 223, 156), Rect2(304, 913, 304, 334), Rect2(608, 913, 346, 334), Rect2(954, 913, 307, 334)
]
const PIVOTS := [
	Vector2(159,229), Vector2(470,228), Vector2(790,239), Vector2(1106,237),
	Vector2(154,468), Vector2(458,462), Vector2(787,460), Vector2(1100,467),
	Vector2(161,779), Vector2(460,865), Vector2(777,857), Vector2(1106,858),
	Vector2(129,1025), Vector2(464,1082), Vector2(780,1082), Vector2(1104,1082)
]

func paint(canvas: CanvasItem, id: int, point: Vector2, size: Vector2, alpha := 1.0, angle := 0.0) -> void:
	if alpha < 0.01: return
	var cell: Rect2 = CELLS[id]
	canvas.draw_set_transform(point, angle, size / 315.0)
	canvas.draw_texture_rect_region(SHEET, Rect2(cell.position - PIVOTS[id], cell.size), cell, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)

func emerge(canvas: CanvasItem, at: Vector2, t: float, size: float) -> void:
	if t < 0 or t >= 1: return
	var span := size * (1.32 + 1.24 * smoothstep(0.0, 0.45, t))
	var fade := 1.0 - smoothstep(0.54, 1.0, t)
	paint(canvas, 0, at, Vector2(span, span * 0.78), fade)
	var frame := 1 if t < 0.28 else (2 if t < 0.65 else 3)
	paint(canvas, frame, at, Vector2(span, span * (0.55 + 0.25 * sin(PI * t))), fade * smoothstep(0.0, 0.22, t))

const EMBERS := 14
const JADE := Color("00e7b9")
var ember_points := PackedVector2Array()
var ember_colors := PackedColorArray()
var ember_indices := PackedInt32Array()

func cloak(canvas: CanvasItem, at: Vector2, age: float, fade: float) -> void:
	paint(canvas, 0, at, Vector2(212, 162), 0.9 * fade)
	if age < 0.5:
		paint(canvas, 3, at, Vector2(215 + age * 600, 328), 1.0 - age * 2)
	# Only the player needs these buffers. Reuse one batch for the whole minute.
	if ember_indices.is_empty():
		ember_points.resize(EMBERS * 4)
		ember_colors.resize(EMBERS * 4)
		for i in EMBERS:
			var n := i * 4
			ember_indices.append_array([n, n+1, n+2, n, n+2, n+3])
	for i in EMBERS:
		var u := fposmod(age * (1.1 + 0.26 * sin(i * 3.7)) + i * 0.618, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var center := at + Vector2(side * (61 + 49 * u + 19 * sin(i + 7 * u)), -235 * u)
		var ray := Vector2(side * (2 + 4 * cos(i + 7 * u)), -8 - 4 * sin(i * 2.3))
		var edge := ray.orthogonal().normalized() * 2.4
		var alpha := fade * sin(PI * u)
		var n := i * 4
		ember_points[n] = center - ray * 1.7
		ember_points[n+1] = center + edge
		ember_points[n+2] = center + ray
		ember_points[n+3] = center - edge
		ember_colors[n] = Color(INK, 0)
		ember_colors[n+1] = Color(JADE, alpha)
		ember_colors[n+2] = Color(ICE, alpha)
		ember_colors[n+3] = Color(JADE, alpha)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), ember_indices, ember_points, ember_colors)

func bind_splash(canvas: CanvasItem, at: Vector2, t: float, width: float) -> void:
	if t < 0 or t >= 1: return
	var frame := mini(3, floori(t * 4))
	var cell := Vector2(627, 627)
	var origin := Vector2(frame % 2, frame / 2) * cell
	var size := Vector2(width, width * (0.65 + 0.24 * sin(t * PI)))
	var dest := Rect2(at - WATERLINE[frame] * size / cell, size)
	canvas.draw_texture_rect_region(SPLASH, dest, Rect2(origin, cell), Color(Color.WHITE, 1.0 - smoothstep(0.67, 1.0, t)))

func claws(canvas: CanvasItem, at: Vector2, t: float, side: float, power: float) -> void:
	if t < 0 or t >= 1: return
	var u := 1.0 - pow(1.0 - t, 4)
	var point := at + Vector2(side * (28 * u - 14), 12 - u * 22)
	var size := Vector2(side * (157 + 84 * u), 147 + 77 * u) * power
	var frame := 4 if t < 0.10 else (5 if t < 0.3 else (6 if t < 0.60 else 7))
	paint(canvas, frame, point, size, 1.0 - smoothstep(0.45, 1.0, t))
	paint(canvas, 4, at, size * 0.67, 1.0 - smoothstep(0.0, 0.48, t), side * 1.5)

func discharge(canvas: CanvasItem, at: Vector2, t: float) -> void:
	var frame := 9 if t < 0.28 else (10 if t < 0.67 else 11)
	var fade := 1.0 - smoothstep(0.54, 1.0, t)
	paint(canvas, frame, at, Vector2(258 + t * 162, 362 + 54 * t), fade)
	paint(canvas, 8, at, Vector2.ONE * (153 + 109 * t), 1.0 - smoothstep(0.10, 0.75, t), t * 0.8)

func blade_arc(canvas: CanvasItem, at: Vector2, t: float) -> void:
	var u := smoothstep(0.0, 0.85, t)
	var frame := 12 if t < 0.15 else (13 if t < 0.38 else (14 if t < 0.72 else 15))
	var fade := 1.0 - smoothstep(0.55, 1.0, t)
	paint(canvas, frame, at, Vector2(-378 - u * 148, 310 + u * 120), fade, -1.18 + 1.6 * u)
	paint(canvas, 12, at, Vector2(-264, 217), fade * 0.85, -0.4 + u * 1.12)
