extends RefCounted

# Coordinates are projected onto the same plane as movement. Lock aim at
# telegraph start and allow only one damage event per cast, even near the apex.
const Effects := preload("res://world/enemy_fx.gd")
const RULES := preload("res://world/finger_bearer.tres")
var FAN_RANGE: float = RULES.fan_range
var FAN_WIDTH: float = RULES.fan_half_width
var NOVA_RADIUS: float = RULES.nova_radius
var HOLD: float = RULES.hold_seconds
const AMBER := Color("ff9f22")
const CORE := Color("fff193")
enum Skill { FAN, NOVA }
var skill := Skill.FAN
var aim := Vector2.LEFT
var elapsed := 0.0
var active := false
var hit := false
var cooldown := 0.45
var held := 0.0
var empowered := false

func charge() -> float:
	return RULES.fan_charge if skill == Skill.FAN else RULES.nova_charge

func duration() -> float:
	return RULES.fan_travel if skill == Skill.FAN else RULES.nova_travel

func lanes() -> int:
	return 2 if empowered else 1

func ray(i: int) -> Vector2:
	return aim.rotated(0.39*i)

func advance(dt: float, gap: Vector2, actor) -> int:
	var distance := gap.length()
	if distance <= RULES.hold_radius and (held > 0 or actor.hp < actor.max_hp):
		held = minf(HOLD, held + dt)
	cooldown = maxf(0,cooldown-dt)
	if not active and cooldown <= 0 and distance < (395 if skill == Skill.FAN else 225) and actor.windup <= 0 and actor.attack_time <= 0:
		aim = gap.normalized() if distance > 1 else Vector2.LEFT
		actor.facing = 1 if aim.x <= 0 else -1
		active = true
		empowered = held >= HOLD * 0.5
		hit = false
		elapsed = 0.0
	if not active: return 0
	var previous := maxf(elapsed - charge(), 0.0)
	elapsed += dt
	if elapsed < charge(): return 0
	var t := clampf((elapsed-charge())/duration(),0,1)
	var t0 := previous/duration()
	var damage := 0
	if not hit:
		if skill == Skill.FAN:
			for i in range(-lanes(), lanes()+1):
				var v := ray(i) * FAN_RANGE
				if Geometry2D.get_closest_point_to_segment(gap, v*t0, v*t).distance_to(gap) <= FAN_WIDTH:
					damage = RULES.fan_damage
					break
		elif distance <= NOVA_RADIUS and distance >= t0*NOVA_RADIUS-14 and distance <= t*NOVA_RADIUS+14:
			damage = RULES.nova_damage
		hit = damage > 0
	if t >= 1:
		active = false
		skill = Skill.NOVA if skill == Skill.FAN else Skill.FAN
		cooldown = RULES.empowered_cooldown if empowered else RULES.cooldown
		actor.cooldown = 0.48
	return damage

func shard_points(i: int, t: float) -> PackedVector2Array:
	var v := Vector2.from_angle(i*TAU/16.0)
	var width := v.orthogonal()*12
	var shard := v * maxf(1,t*NOVA_RADIUS)
	var height := 11.0 + sin(t*PI)*(34+37*absf(sin(i*4.4)))
	return PackedVector2Array([shard-width,shard+v*height,shard+width])

func ground(fx: Node2D, projection: Vector2) -> void:
	if not active: return
	fx.draw_set_transform(Vector2.ZERO,0,projection)
	var warm := elapsed < charge()
	var t := elapsed / charge() if warm else (elapsed-charge()) / duration()
	if skill == Skill.NOVA:
		var r := NOVA_RADIUS
		if warm:
			fx.draw_circle(Vector2.ZERO,r,Color(1,0.17,0.02,0.12+t*0.14))
			fx.draw_arc(Vector2.ZERO,r,0,TAU,80,Color("ff6133"),5,true)
			fx.draw_arc(Vector2.ZERO,r,-PI/2,TAU*t-PI/2,80,CORE,7,true)
			for i in 16:
				var p := Vector2.from_angle(i*TAU/16.0)
				fx.draw_line(p*(r-20),p*r,AMBER,4,true)
		else:
			var wave := maxf(1,t*r)
			Effects.impact(fx, Vector2.ZERO, t, r * 0.48)
			fx.draw_arc(Vector2.ZERO,wave,0,TAU,80,Color("fd601458"),45,true)
			fx.draw_arc(Vector2.ZERO,wave,0,TAU,80,AMBER,14,true)
			fx.draw_arc(Vector2.ZERO,wave,0,TAU,80,CORE,5,true)
			for i in 16:
				var v := Vector2.from_angle(i*TAU/16.0)
				var width := v.orthogonal()*12
				var tip := v*wave*(0.8+0.18*sin(i*7.0))
				var crack := PackedVector2Array([v*12,tip*0.4-width,tip*0.6+width,tip])
				fx.draw_polyline(crack,Color("351020"),10,true)
				fx.draw_polyline(crack,AMBER,3,true)
				fx.draw_colored_polygon(shard_points(i,t),Color("f96b18"))
			for i in 26:
				var v := Vector2.from_angle(i*TAU/26.0)
				fx.draw_line(v*wave*0.75,v*(wave+18*sin(i*9.0)),AMBER,3,true)
	else:
		for i in range(-lanes(),lanes()+1):
			var v := ray(i)
			if warm:
				fx.draw_line(Vector2.ZERO,v*FAN_RANGE,Color("ff592038"),FAN_WIDTH*2)
				fx.draw_line(Vector2.ZERO,v*FAN_RANGE,Color("f99035"),3,true)
				fx.draw_line(Vector2.ZERO,v*FAN_RANGE*t,CORE,4,true)
			else:
				var pos := v*FAN_RANGE*t
				fx.draw_circle(pos,FAN_WIDTH,Color("ffac307d"))
				fx.draw_line(pos-v*94,pos,Color("ffa34161"),14,true)

# Bright cores travel over their projected ground markers, with a short muzzle flash.
func bolts(node: Node2D, projection: Vector2, facing: int) -> void:
	if not active or skill != Skill.FAN or elapsed < charge(): return
	var t := (elapsed-charge())/duration()
	var palm := Vector2(-171.0*facing,-191)
	var glow := Color("ff7c2460")
	if t < 0.48:
		var burst := 1.0-t/0.48
		node.draw_circle(palm,53*burst,glow)
		for i in 9:
			var v := Vector2.from_angle(i*TAU/9.0)
			node.draw_colored_polygon([palm-v.orthogonal()*8,palm+v*burst*(54+16*sin(i)),palm+v.orthogonal()*8],AMBER)
	for i in range(-lanes(),lanes()+1):
		var v := ray(i)*projection
		var side := v.orthogonal().normalized()
		var pos := bolt_position(palm, v, t)
		var fade := 1.0 - smoothstep(0.82, 1.0, t)
		for j in range(7, 0, -1):
			var age := j / 7.0
			var trail := bolt_position(palm, v, maxf(0.0, t - age * 0.21))
			trail += side * sin(t * 26 - j * 0.9) * 9 * age
			node.draw_circle(trail, 22 - 2 * j, Color(1, 0.29, 0.06, fade * (1.0 - age) * 0.68))
		var radius := 19.0 + 2.0 * sin(t * 30.0 + i)
		node.draw_circle(pos, radius * 1.8, Color(glow, fade * 0.32))
		node.draw_circle(pos, radius, Color(AMBER, fade))
		node.draw_circle(pos + v * 4, radius * 0.68, Color(CORE, fade))
		node.draw_circle(pos + v * 8, radius * 0.36, Color(Color.WHITE, fade))
		for j in 3:
			var angle := t * 13 + TAU * j / 3
			node.draw_arc(pos, radius * 1.32, angle, angle + 1.45, 9, Color(CORE, fade), 2.5, true)
		if t > 0.8:
			Effects.impact(node, pos, (t - 0.8) * 5.0, 44.0)

func bolt_position(palm: Vector2, direction: Vector2, progress: float) -> Vector2:
	var center := direction * FAN_RANGE * progress - Vector2(0, 88)
	return palm.lerp(center, smoothstep(0.0, 0.42, progress))

func hand(node: Node2D, at: Vector2) -> void:
	if not active or elapsed >= charge(): return
	var t := elapsed/charge()
	var radius := 8 + 20*t
	for i in 3:
		var a := 3.0*t+i*TAU/3.0
		node.draw_arc(at,radius*1.55,a,a+1.4,18,AMBER,3,true)
	for i in 4:
		node.draw_circle(at,radius*(2.1-i*0.35),Color(1,0.47,0.04,0.12))
	for i in 9:
		var v := Vector2.from_angle(TAU*i/9.0 + t*4)
		var reach := radius + fmod(52.0*i+120*(1-t),66)
		node.draw_polyline(PackedVector2Array([at+v*reach, at+v*reach*0.7+v.orthogonal()*10, at+v*radius]),AMBER,3,true)
	node.draw_circle(at,radius,AMBER)
	node.draw_circle(at,radius*0.63,CORE)
