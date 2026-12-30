extends Node2D

const SHEET := preload("res://characters/megumi/nue.png")
const MASKS := [Vector2(291,228),Vector2(731,228),Vector2(1173,228),Vector2(1616,228),
	Vector2(287,636),Vector2(730,636),Vector2(1196,636),Vector2(1621,636)]
const CLIP := [0,1,2,3,4,5,0,1,6,6,6,7,7,7,2,3,4,5]
const RELEASE := 0.28
const GATE_TIME := 0.36
var gate := preload("res://characters/megumi/shadow_gate.gd").new()
const IMPACT := 0.60
const DURATION := IMPACT + 0.22
const RADIUS := 280.0
const VIOLET := Color("c495ff")
const DEEP := Color("6720bb")
var fx := preload("res://characters/megumi/shadow_fx.gd").new()
var age := 0.0
var side := 1.0
var start := Vector2.ZERO
var target := Vector2.ZERO
var launch := Vector2.ZERO
var bend := Vector2.ZERO
var contacts := PackedVector2Array()
var trail := PackedVector2Array()

func _ready() -> void:
	# The near wing crosses the caster's face as the strike lands at short range.
	show_behind_parent = true
	trail.resize(29)
	hide()

func begin(caster: Vector2, aim: Vector2, facing: float) -> void:
	contacts.clear()
	side = facing
	start = caster + Vector2(-90*side,-176)
	age = 0
	track(aim)
	show()
	advance(0)

func track(aim: Vector2) -> void:
	target = aim
	if age >= RELEASE:
		return
	launch = bird_at(RELEASE) + Vector2(0,16)
	var delta := target - launch
	bend = launch.lerp(target,0.5) + delta.orthogonal().normalized()*side*minf(115,delta.length()*0.27)

func advance(seconds: float) -> void:
	age = seconds
	visible = seconds < DURATION
	if seconds < GATE_TIME or gate.opening > 0.0:
		gate.sample(start + Vector2(-208 * side, 176), side, Vector2(83, 230), age / GATE_TIME)
	queue_redraw()

func bird_at(seconds: float) -> Vector2:
	var t := smoothstep(0,IMPACT,seconds)
	var dive := target + Vector2(-side*45,-174)
	var crest := maxf(252,minf(start.y,dive.y)-220)
	var at := start.bezier_interpolate(Vector2(start.x,crest),Vector2(dive.x,crest),dive,t)
	var exit := smoothstep(IMPACT,DURATION,seconds)
	return at + Vector2(125*side,-131)*exit

func visible_bird() -> Vector2:
	var flight := bird_at(age)
	if age >= GATE_TIME or gate.crossing >= 1.0: return flight
	# Break the plane already airborne, then flap up onto the original dive path.
	return gate.passage(flight + Vector2(0, 152), 137, 48) - Vector2(0, 152)

func bolt_at(seconds: float) -> Vector2:
	var t := clampf((seconds-RELEASE)/(IMPACT-RELEASE),0,1)
	var travel := t*(0.68+0.32*t)
	return launch.lerp(bend,travel).lerp(bend.lerp(target,travel),travel)

func draw_bolt() -> void:
	var head := minf(age,IMPACT)
	var tail := maxf(RELEASE,age-0.18)
	if tail >= head:
		return
	var normal := (target-launch).orthogonal().normalized()
	for i in trail.size():
		var t := float(i)/(trail.size()-1)
		var seconds := lerpf(tail,head,t)
		var spark := sin(163*seconds+age*9) + 0.45*sin(293*seconds)
		trail[i] = bolt_at(seconds)+normal*6.0*spark*sin(PI*t)
	var alpha := 1.0-smoothstep(IMPACT,IMPACT+0.18,age)
	for i in 4:
		var branch := trail[5+i*6]
		var reach := (trail[-1]-trail[0]).limit_length(85)
		var tip := branch+reach*0.45+normal*(1-2*(i%2))*reach.length()*0.6
		fx.lightning(self,branch,tip,age*40+i,alpha*0.87)
	draw_polyline(trail,Color(DEEP,0.36*alpha),18,true)
	draw_polyline(trail,Color(VIOLET,0.86*alpha),8,true)
	draw_polyline(trail,Color(Color.WHITE,alpha),3,true)
	fx.paint(self, 8, trail[-1], Vector2.ONE * 126, alpha, age * 7.0)

func draw_discharge() -> void:
	var t := (age-IMPACT)/(DURATION-IMPACT)
	var alpha := 1.0-smoothstep(0.32,1,t)
	var core := target-Vector2(0,85)
	fx.discharge(self, target, t)
	fx.burst(self, core, t, 190, VIOLET, 12)
	for i in contacts.size():
		var tip := contacts[i] - Vector2(0,82)
		var delta := tip-core
		if delta.length_squared() > 9:
			var junction := core.lerp(tip,0.5)+delta.orthogonal()*0.24
			fx.lightning(self,core,junction,age*53+i,alpha)
			fx.lightning(self,junction,tip,age*59+i,alpha)
			fx.burst(self,tip,t,78,VIOLET,8)
		var arc := Vector2(47*sin(i*12+age*18),40)
		fx.lightning(self,tip,tip+arc,age*53,alpha)
		fx.lightning(self,tip+arc,contacts[i],age*57,alpha)

func _draw() -> void:
	var frame: int = CLIP[mini(CLIP.size()-1,int(age*CLIP.size()/DURATION))]
	var source := Vector2(frame%4,floori(frame/4.0))*Vector2(443,443)
	var alpha := 1.0 - smoothstep(IMPACT + 0.03, DURATION, age)
	var at := visible_bird()
	if age < GATE_TIME: gate.behind(self)
	var tangent := bird_at(age+0.01)-bird_at(age-0.01)
	var tilt := atan2(tangent.y,absf(tangent.x)+1.0)*0.32
	for i in (3 if age >= RELEASE else 0):
		var tail := bird_at(maxf(0,age-0.13-i*0.025))+Vector2(-side*82,-38+i*19)
		var end := bird_at(age)+Vector2(-side*33,-42+i*22)
		fx.sweep(self,tail,end,-side*(12+i*6),9,Color(DEEP,alpha*0.6))
		fx.sweep(self,tail,end,-side*(12+i*6),4,Color(VIOLET,alpha))
	var pose := Transform2D(side * tilt, Vector2(side, 1) * 0.6, 0, at)
	var src := Rect2(source, Vector2(443, 443))
	var dst := Rect2(source - MASKS[frame], src.size)
	if age < GATE_TIME and gate.crossing < 1.0:
		gate.layer(self, SHEET, dst, src, pose)
	else:
		draw_set_transform_matrix(pose)
		draw_texture_rect_region(SHEET, dst, src, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	if age < GATE_TIME: gate.in_front(self)
	if age < RELEASE:
		var charge := smoothstep(0.14, RELEASE, age)
		fx.paint(self, 8, at + Vector2(0, 16), Vector2.ONE * (55 + 142 * charge), charge, age * 4.5)
	else:
		draw_bolt()
		if age >= IMPACT:
			draw_discharge()
