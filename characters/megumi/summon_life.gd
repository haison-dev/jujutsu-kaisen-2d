extends Node2D

signal withdrawn
signal damaged(point: Vector2)

const FX := preload("res://characters/megumi/shadow_fx.gd")
const DogToad := preload("res://characters/megumi/dog_toad.tres")
const Nue := preload("res://characters/megumi/nue_flight.gd")
const HOP := preload("res://characters/megumi/toad_hop_atlas.tres")
const CRUISE := preload("res://characters/megumi/nue_cruise_atlas.tres")
const HOP_SECONDS := 0.32
var fx := FX.new()
var hp := 0
var maximum := 0
var ratio: float
var height: float
var age := 0.0
var rest := 0.0
var fade := 0.0
var hover := 0
var side := 1.0
var follow_frame := -1
var flight_clearance := 0.0
var _hop_age := 0.0
var _takeoff := Vector2.ZERO
var _landing := Vector2.ZERO
var _lift := 0.0

func _init(share: float, bar_height: float) -> void:
	ratio = share
	height = bar_height
	z_index = 3

func reset() -> void:
	hp = 0
	rest = 0
	fade = 0
	hover = 0
	follow_frame = -1
	queue_redraw()

func summon(owner_hp: int, at: Vector2) -> void:
	if hp > 0 or rest > 0:
		return
	maximum = maxi(1,roundi(owner_hp*ratio))
	hp = maximum
	position = at
	age = 0
	hover = 0
	follow_frame = -1
	flight_clearance = 0.0
	queue_redraw()

func take_hit(amount: int) -> void:
	if hp <= 0 or amount <= 0:
		return
	hp = maxi(0,hp-amount)
	var lift := 200.0 + flight_clearance if hover == 3 else (_lift if hover == 2 else 0.0)
	damaged.emit(position - Vector2(0, lift + (12.0 if hover == 3 else height * 0.4)))
	if hp == 0:
		fade = 0.38
		withdrawn.emit()
	queue_redraw()

func tick(dt: float) -> void:
	rest = maxf(0,rest-dt)
	if hp > 0:
		age += dt
	elif fade > 0:
		fade = maxf(0,fade-dt)
	else:
		return
	queue_redraw()

static func follow_step(at: Vector2, goal: Vector2, dt: float, speed: float) -> Vector2:
	if at.distance_squared_to(goal) < 1.0: return goal
	return at.move_toward(at.lerp(goal, 1.0 - exp(-dt * 9.0)), dt * speed)

func follow(dt: float, goal: Vector2, facing: float, kind: int) -> void:
	if hover != kind:
		follow_frame = -1
		_hop_age = 0.0
	hover = kind
	var gap := goal - position
	if kind != 2 or follow_frame < 0:
		side = signf(gap.x) if absf(gap.x) > 36 else facing
	if kind == 2:
		_hop(dt, goal)
	else:
		position = follow_step(position, goal, dt, 980.0)
		follow_frame = int(age * 20.0) % CRUISE.frame_rects.size() if gap.length_squared() > 16 else -1

func _hop(dt: float, goal: Vector2) -> void:
	if follow_frame < 0:
		if position.distance_squared_to(goal) < 36.0 * 36.0: return
		_takeoff = position
		_landing = position.move_toward(goal, 232.0)
	_hop_age += dt
	var phase := minf(_hop_age / HOP_SECONDS, 1.0)
	var flight := clampf((phase - 0.14) / 0.7, 0.0, 1.0)
	_lift = 37.0 * 4.0 * flight * (1.0 - flight)
	position = _takeoff.lerp(_landing, smoothstep(0.0, 1.0, flight))
	follow_frame = mini(int(phase * HOP.frame_rects.size()), HOP.frame_rects.size() - 1)
	if phase >= 1:
		_hop_age = 0.0
		follow_frame = -1

func _draw_follow() -> void:
	var sheet := HOP if hover == 2 else CRUISE
	var lift := _lift if hover == 2 else 200.0 + flight_clearance + sin(age * 5.0 * PI) * 7.0
	if hover == 2:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.18))
		draw_circle(Vector2.ZERO, 44.0 - lift * 0.25, Color("12112455"))
	draw_set_transform(Vector2(0,-lift), 0, Vector2(side,1))
	draw_texture_rect_region(sheet.texture, sheet.frame_destination(follow_frame,Vector2.ZERO), sheet.frame_rects[follow_frame])

func _draw() -> void:
	if hp <= 0:
		if fade > 0:
			fx.emerge(self,Vector2.ZERO,fade/0.38,88)
		return
	if hover != 0 and follow_frame >= 0:
		_draw_follow()
	elif hover == 2:
		var frame := 12 if sin(age*4) < 0.65 else 13
		var rect := Rect2(DogToad.frame_rects[frame])
		draw_set_transform(Vector2.ZERO,0,Vector2(side,1)*DogToad.scale*0.75)
		draw_texture_rect_region(DogToad.texture,Rect2(rect.position-DogToad.foot_anchors[frame],rect.size),rect)
	elif hover == 3:
		var frame := int(age*12)%6
		var source := Vector2(frame%4,floori(frame/4.0))*443
		draw_set_transform(Vector2(0,-200-flight_clearance+sin(age*5)*9),0,Vector2(side,1)*0.42)
		draw_texture_rect_region(Nue.SHEET,Rect2(source-Nue.MASKS[frame],Vector2(443,443)),Rect2(source,Vector2(443,443)))
	if hp < maximum:
		draw_set_transform(Vector2.ZERO)
		var top := -height - (flight_clearance if hover == 3 else 0.0)
		draw_rect(Rect2(-34,top,68,9),Color("0c1627"))
		draw_rect(Rect2(-32,top+2,64.0*hp/maximum,5),Color("73ebff"))
