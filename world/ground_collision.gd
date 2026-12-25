extends RefCounted

# Combined foot radii in the ground plane, separate from attack hitboxes.
const NPC := 97.0
const POST := 80.0
const MOB := 64.0
const BOSS := 88.0
const SKIN := 0.05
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
