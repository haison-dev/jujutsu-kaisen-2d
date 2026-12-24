extends Node2D

const ATLAS := preload("res://characters/megumi/mahoraga.tres")
const WHEEL := ATLAS.part_rects[&"wheel"]
const CROWNS := [Vector2(253,111),Vector2(641,3),Vector2(1065,54),Vector2(302,456),Vector2(685,434),Vector2(1111,441),Vector2(261,860),Vector2(679,893)]
const RUN := preload("res://characters/megumi/mahoraga_run_atlas.tres")
const RUN_CROWNS := [Vector2(350,117),Vector2(875,109),Vector2(1422,120),Vector2(1970,110)]
const STRIDE := [3,8,9,4,5,10,11,4]
const STRIDE_LENGTH := 274.0
const FIRST_HIT := 1.0
const INTERVAL := 3.0
var fx := preload("res://characters/megumi/shadow_fx.gd").new()
var swing := 0.0
var age_seconds := 0.0
var slash := 0.0
var frame := 0
var wheel_angle := 0.0
var learned_at := -1.0
var wheel_steps := 0
var limit: Callable
var origin := Vector2.ZERO
var side := 1.0
var _stride := 0.0

func summon(center: Vector2, caster: Vector2) -> void:
	side = 1.0 if caster.x <= center.x else -1.0
	if center.x > 1440:
		side = -1.0
	elif center.x < 480:
		side = 1.0
	follow(center)
	_stride = 0.0
	scale.x = -side
	wheel_steps = 0
	learned_at = -1.0
	wheel_angle = 0
	show()
	animate(0,1)

func follow(center: Vector2) -> void:
	origin = center+Vector2(0,120) if limit.is_valid() else Vector2(center.x,clampf(center.y+120,645,830))

func adapt(hit_time: float) -> void:
	learned_at = hit_time
	wheel_steps += 1

func animate(age: float, remaining: float) -> void:
	var phase := fposmod(age - FIRST_HIT + 0.45,INTERVAL) - 0.45
	age_seconds = age
	swing = phase
	slash = smoothstep(-0.08,0.02,phase) - smoothstep(0.04,0.29,phase)
	var advance := smoothstep(0.24,0.72,age)
	var lunge := smoothstep(-0.12,0.04,phase) - smoothstep(0.17,0.46,phase)
	var previous := position
	position = origin + Vector2(side*(350 - 104*advance - 60*lunge),0)
	if limit.is_valid():
		position = limit.call(position)
	modulate.a = smoothstep(0,0.16,age) * smoothstep(0,0.45,remaining)
	if age < 0.24 or remaining < 0.35:
		frame = 0
	elif age < 0.72:
		frame = STRIDE[mini(STRIDE.size()-1,int((age-0.24)*STRIDE.size()/0.48))]
	elif phase < 0:
		frame = 6
	elif phase < 0.22:
		frame = 7
	elif phase >= 0.46 and not position.is_equal_approx(previous):
		var travel := position - previous
		var direction := -1.0 if travel.x * side > 0 else 1.0
		_stride = fposmod(_stride + direction * travel.length() / STRIDE_LENGTH, 1.0)
		frame = STRIDE[int(_stride * STRIDE.size())]
	elif phase < 0.58 or phase >= 2.14:
		frame = 2
	else:
		frame = 1
	if wheel_steps > 0:
		wheel_angle = (wheel_steps-1+smoothstep(0.05,0.72,age-learned_at))*PI/4
	queue_redraw()

func _draw() -> void:
	fx.emerge(self,Vector2.ZERO,age_seconds/0.76,182)
	var added := frame >= CROWNS.size()
	var sheet := RUN if added else ATLAS
	var index := frame - CROWNS.size() if added else frame
	var head: Vector2 = RUN_CROWNS[index] if added else CROWNS[index]
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,130,Color("11142b75"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(sheet.texture,sheet.frame_destination(index,Vector2.ZERO),sheet.frame_rects[index])
	var crown := (head-sheet.foot_anchors[index])*sheet.frame_scale(index) - Vector2(0,25)
	var plane := Transform2D(-0.12,Vector2(0.48,0.16),0,crown)
	draw_set_transform_matrix(plane * Transform2D(wheel_angle,Vector2.ZERO))
	draw_texture_rect_region(ATLAS.texture,Rect2(-Vector2(WHEEL.size)*0.5,WHEEL.size),WHEEL)
	draw_set_transform(Vector2.ZERO)
	if wheel_steps > 0:
		var spin := (age_seconds-learned_at)/0.76
		if spin < 1:
			var shine := sin(spin*PI)
			for i in 8:
				var ray := Vector2.from_angle(wheel_angle+i*PI/4)*Vector2(75,26)
				var gem := crown+ray.rotated(-0.12)
				fx.sweep(self,gem-Vector2(17,0),gem+Vector2(17,0),0,6,Color("ffdc72",shine))
				fx.sweep(self,gem-Vector2(0,16),gem+Vector2(0,16),0,4,Color(Color.WHITE,shine))
	if slash > 0:
		var travel := smoothstep(-0.08,0.19,swing)
		for i in 3:
			var a := Vector2(-26+120*travel,-398+94*travel+i*16)
			var b := Vector2(271+45*travel,-278+191*travel+i*10)
			var bow := -95.0+i*23
			fx.sweep(self,a,b,bow,48-i*14,Color("743920",0.64*slash))
			fx.sweep(self,a,b,bow,39-i*12,Color("ffbd47",0.96*slash))
			fx.sweep(self,a,b,bow,24-i*8,Color("fffde6",slash))
		fx.burst(self,Vector2(192,-193),swing/0.29,184,Color("ffc358"),23)
