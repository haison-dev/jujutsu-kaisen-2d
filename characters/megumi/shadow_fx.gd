extends RefCounted

# Coordinates are local to the caller's current draw transform.
const INK := Color("191430")
const BLUE := Color("30cce9")
const ICE := Color("ddffff")
const STEPS := 18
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
	if t < 0 or t >= 1:
		return
	for i in count:
		var ray := Vector2.from_angle(i*2.4+0.41)*size*(0.55+0.45*sin(i*43.1+1.1))
		var head := at + ray*(0.32+1.3*t-0.62*t*t) + Vector2(0,t*t*size*0.26)
		var tail := head-ray*(0.31-0.26*t)
		sweep(canvas,tail,head,0,10*(1-t),Color(color,1-t*t))
		sweep(canvas,tail,head,0,4*(1-t),Color(Color.WHITE,1-t))

func lightning(canvas: CanvasItem, a: Vector2, b: Vector2, phase: float, alpha: float) -> void:
	if alpha <= 0 or a.distance_squared_to(b) < 4:
		return
	var normal := (b-a).orthogonal()*0.13
	for i in fork.size():
		var t := i/8.0
		fork[i] = a.lerp(b,t)+normal*sin(t*PI)*sin(i*3.7+phase)
	canvas.draw_polyline(fork,Color("2442be",0.42*alpha),9,true)
	canvas.draw_polyline(fork,Color(BLUE,alpha),4,true)
	canvas.draw_polyline(fork,Color(ICE,alpha),1.7,true)

func emerge(canvas: CanvasItem, at: Vector2, t: float, size: float) -> void:
	if t < 0 or t >= 1:
		return
	var fade := 1.0-smoothstep(0.3,1,t)
	var r := size*smoothstep(0,0.28,t)
	canvas.draw_set_transform(at,0,Vector2(1,0.18))
	canvas.draw_circle(Vector2.ZERO,r,Color(INK,0.88*fade))
	canvas.draw_set_transform(Vector2.ZERO)
	for i in 13:
		var direction := Vector2.from_angle(i*2.4)
		var root := at + direction*Vector2(0.85,0.15)*r
		var reach := r*(0.45+0.32*cos(i*25.7))*(0.4+t)
		var tip := root + Vector2(direction.x*reach*0.65,-reach)
		sweep(canvas,root,tip,reach*0.27,28,Color(INK,fade))
		sweep(canvas,root,tip,reach*0.27+6,5,Color(BLUE,fade))
