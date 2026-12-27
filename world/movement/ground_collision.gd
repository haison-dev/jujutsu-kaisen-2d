extends RefCounted

# Combined foot radii in the ground plane, separate from attack hitboxes.
const NPC := 97.0
const POST := 80.0
const MOB := 64.0
const BOSS := 88.0
const SKIN := 0.05
# A detour looks at bodies this close, keeps this far from them and turns at these corners.
const DETOUR_RANGE := 520.0
const DETOUR_GAP := 6.0
const DETOUR_CORNERS := 8
# Pressed against bodies, the first move is a small step back in one of these directions.
const BACK_STEP := 20.0
const BACK_WAYS := 12
var bodies: Array = []
var fixed: Array[Vector2] = []
var projection: Vector2
var bounds: Rect2
var _time := 1.0
var _center := Vector2.ZERO
var _radius := 0.0

func _init(scale: Vector2, area: Rect2) -> void:
	projection = scale
	bounds = area

# Earliest entry of the segment into a circle. An overlapping spawn may move out.
func _test(start: Vector2, delta: Vector2, center: Vector2, radius: float) -> void:
	var offset := start-center
	var toward := -offset.dot(delta)
	if toward <= 0:
		return
	var gap := offset.length_squared()-radius*radius
	var length_sq := delta.length_squared()
	var determinant := toward*toward-length_sq*gap
	if determinant <= 0:
		return
	var entry := maxf(0,gap/(toward+sqrt(determinant)))
	if entry >= _time:
		return
	_time = entry
	_center = center
	_radius = radius

func move(origin: Vector2, requested: Vector2, campus: bool, goal := Vector2.INF) -> Vector2:
	var at := origin/projection
	var end := requested/projection
	for pass_id in 4:
		var delta := end-at
		if delta.length_squared() < 0.000001:
			return at*projection
		_time = 1.0
		if campus:
			for npc in fixed:
				_test(at,delta,npc/projection,NPC)
		for body in bodies:
			if body.hp <= 0 or not body.visible:
				continue
			var radius := POST if campus else (BOSS if body.boss else MOB)
			_test(at,delta,body.position/projection,radius)
		if _time >= 1:
			return requested if pass_id == 0 else end*projection
		at += delta*_time
		var normal := (at-_center).normalized()
		at = _center+normal*(_radius+SKIN)
		var rest := delta*(1-_time)
		var slide := rest.slide(normal)
		if goal.is_finite() and (goal/projection-_center).length() > _radius+SKIN:
			# A head-on click needs a tangential step even at zero lateral speed.
			var tangent := normal.orthogonal()
			if tangent.dot(goal/projection-at) < -0.01:
				tangent = -tangent
			var ahead := (goal / projection - _center).normalized()
			var side := normal.slide(ahead).normalized()
			if normal.dot(ahead) < 0 and not bounds.has_point((_center + side * (_radius + SKIN)) * projection):
				tangent = -tangent
			slide = tangent*minf(rest.length(),_radius)
		end = (at+slide).clamp(bounds.position/projection,bounds.end/projection)
	return at*projection

# Circles to walk around, in the ground plane. Z is the radius.
func _obstacles(at: Vector2, campus: bool) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if campus:
		for npc in fixed: found.append(Vector3(npc.x / projection.x, npc.y / projection.y, NPC))
	for body in bodies:
		if body.hp <= 0 or not body.visible: continue
		var spot: Vector2 = body.position / projection
		found.append(Vector3(spot.x, spot.y, POST if campus else (BOSS if body.boss else MOB)))
	return found.filter(func(circle: Vector3) -> bool: return at.distance_to(Vector2(circle.x, circle.y)) < DETOUR_RANGE)

static func _is_clear(from: Vector2, to: Vector2, circles: Array[Vector3]) -> bool:
	for circle in circles:
		var center := Vector2(circle.x, circle.y)
		var near := Geometry2D.get_closest_point_to_segment(center, from, to)
		if center.distance_squared_to(near) >= (circle.z + 1.0) * (circle.z + 1.0): continue
		# Someone already touching a body may still step away from it.
		if from.distance_to(center) < circle.z + 1.0 and (from - center).dot(to - from) >= 0.0: continue
		return false
	return true

# Shortest way around the bodies near the origin, ending at the goal.
# Empty when nothing is in the way or no gap is wide enough.
func find_detour(origin: Vector2, goal: Vector2, campus: bool, can_stand: Callable) -> Array[Vector2]:
	var path: Array[Vector2] = []
	var end := goal / projection
	var circles := _obstacles(origin / projection, campus)
	# A body standing on the goal must not hide every way to it.
	circles = circles.filter(func(circle: Vector3) -> bool: return end.distance_to(Vector2(circle.x, circle.y)) > circle.z + 1.0)
	var points: Array[Vector2] = [origin / projection, end]
	if _is_clear(points[0], end, circles): return path
	var corners: Array[Vector2] = []
	for i in BACK_WAYS: corners.append(points[0] + Vector2.from_angle(i * TAU / BACK_WAYS) * BACK_STEP)
	for circle in circles:
		var reach := (circle.z + DETOUR_GAP) / cos(PI / DETOUR_CORNERS)
		for i in DETOUR_CORNERS: corners.append(Vector2(circle.x, circle.y) + Vector2.from_angle(i * TAU / DETOUR_CORNERS) * reach)
	for corner in corners:
		if can_stand.call(corner * projection) and _is_clear(corner, corner, circles): points.append(corner)
	var costs := PackedFloat32Array()
	var previous := PackedInt32Array()
	costs.resize(points.size())
	costs.fill(INF)
	previous.resize(points.size())
	costs[0] = 0.0
	var open: Array = range(points.size())
	while true:
		var here := -1
		for i: int in open:
			if costs[i] < INF and (here < 0 or costs[i] + points[i].distance_to(end) < costs[here] + points[here].distance_to(end)): here = i
		if here < 0: return path
		if here == 1: break
		open.erase(here)
		for i: int in open:
			var cost := costs[here] + points[here].distance_to(points[i])
			if cost < costs[i] and _is_clear(points[here], points[i], circles):
				costs[i] = cost
				previous[i] = here
	var step := 1
	while step != 0:
		path.push_front(goal if step == 1 else points[step] * projection)
		step = previous[step]
	return path

static func stop_before(origin: Vector2, requested: Vector2, body: Vector2, scale: Vector2, radius: float) -> Vector2:
	var start := (origin-body)/scale
	var step := (requested-origin)/scale
	if start.dot(step) >= 0:
		return requested
	var t := Geometry2D.segment_intersects_circle(start,start+step,Vector2.ZERO,radius)
	if t < 0:
		return requested if start.length() >= radius else origin
	if start.length() < radius:
		return origin
	return origin.lerp(requested,t)
