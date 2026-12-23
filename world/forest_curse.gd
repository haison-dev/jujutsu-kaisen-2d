extends "res://world/combat_target.gd"

signal loot_roll(at: Vector2, is_boss: bool, lethal: bool)

const Motion := preload("res://world/enemy_motion.gd")
const Effects := preload("res://world/enemy_fx.gd")
const Atlas := preload("res://characters/sprite_atlas.gd")
const MOTION_START := 9
const STEP_RATE := [1.85, 1.6, 1.32]
var motion := Motion.new()
const POSE_ATLAS := preload("res://characters/forest_pose_atlas.tres")
const MOTION_ATLAS := preload("res://characters/forest_motion_atlas.tres")
const TIMING := preload("res://world/forest_attack_timing.tres")
const SLAM_RADIUS := 155.0
const Field := preload("res://world/enemy_field.gd")
var field: Field
var stride := 0.0
var slam_cd := 0.0
var charging := 0.0
var recovery := 0.0
var mark := Vector2.ZERO
var ground_fx: Node2D
const Spawn := preload("res://world/encounter_spawn.gd")
var kind := 0
var shrine_boss := false
var boss_name := "Quỷ Sừng Đỏ"
var home := Vector2.ZERO
var clock := 0.0
var facing := 1
var cooldown := 0.0
var windup := 0.0
var attack_time := 0.0
var moving := false
var patrol_side := 1
var patrol_wait := 0.0
var returning := false

static func resource_validation_error() -> String:
	var error := POSE_ATLAS.validation_error(9)
	if not error.is_empty():
		return "Forest poses: " + error
	error = MOTION_ATLAS.validation_error(16)
	if not error.is_empty():
		return "Forest motion: " + error
	error = TIMING.validation_error()
	return "" if error.is_empty() else "Forest attack timing: " + error

func setup(point: Vector2, species: int) -> void:
	home = point
	shrine_boss = species == Spawn.Kind.SHRINE_BOSS
	if shrine_boss: boss_name = "Bách Túc Nguyền"
	kind = Spawn.Kind.CRAWLING_CURSE if shrine_boss else species
	boss = shrine_boss or kind == Spawn.Kind.FOREST_BOSS
	title = boss_name if boss else ("Chú linh nhảy" if kind == Spawn.Kind.HOPPING_CURSE else "Chú linh bò")
	set_portrait(POSE_ATLAS.texture, POSE_ATLAS.frame_rects[kind * 3])
	if boss:
		ground_fx = Node2D.new()
		ground_fx.z_as_relative = false
		ground_fx.z_index = -2
		ground_fx.draw.connect(draw_slam)
		add_child(ground_fx)
	max_hp = 460 if shrine_boss else [48,62,325][kind]
	texture_filter = TEXTURE_FILTER_LINEAR
	reset()

func reset() -> void:
	super()
	position = home
	motion = Motion.new()
	stride = 0
	slam_cd = 0
	charging = 0
	recovery = 0
	if boss: ground_fx.queue_redraw()
	clock = home.x*0.013
	cooldown = TIMING.spawn_cooldown
	attack_time = 0
	windup = 0
	moving = false
	patrol_side = 1 if int(home.x + home.y) % 3 == 0 else -1
	patrol_wait = 0.0
	returning = false

func take_hit(damage: int, critical := false) -> void:
	if hp <= 0: return
	var above_half := hp * 2 > max_hp
	super(damage, critical)
	# One opportunity during combat, and one on defeat (including echo hits).
	if hp == 0 or (above_half and hp * 2 <= max_hp):
		loot_roll.emit(position, boss, hp == 0)
	if boss and hp<=0: ground_fx.queue_redraw()

func pursue(dt: float) -> int:
	if hp<=0: return 0
	cooldown = maxf(0,cooldown-dt)
	attack_time = maxf(0,attack_time-dt)
	var gap: Vector2 = (field.hero.position-position)/field.projection
	var distance := gap.length()
	var reach := 190.0 if boss else 145.0
	moving = false
	if boss:
		slam_cd = maxf(0,slam_cd-dt)
		if charging>0:
			charging = maxf(0,charging-dt)
			ground_fx.queue_redraw()
			if charging==0:
				recovery = TIMING.slam_recovery_duration
				cooldown = TIMING.post_slam_attack_cooldown
				slam_cd = TIMING.slam_cooldown
				if ((field.hero.position-mark)/field.projection).length()<=SLAM_RADIUS:
					return 22
			return 0
		if recovery>0:
			recovery = maxf(0,recovery-dt)
			ground_fx.queue_redraw()
			return 0
	if windup>0:
		windup -= dt
		if windup<=0:
			attack_time = TIMING.attack_pose_duration
			cooldown = TIMING.boss_attack_cooldown if boss else TIMING.curse_attack_cooldown
			if distance<reach+36 and (boss or absf(gap.y)<95):
				return 14 if boss else 4+kind
		return 0
	if attack_time>0 or (flash>0 and not boss): return 0
	var engaged: bool = distance<(495 if boss else 362) and (field.hero.position-home).length()<615
	if boss and engaged and distance<=285 and slam_cd<=0 and cooldown<=0 and not field.hero.vanished():
		mark = field.hero.position
		facing = 1 if gap.x<0 else -1
		charging = TIMING.slam_charge_duration
		ground_fx.queue_redraw()
		return 0
	if engaged and distance<reach and absf(gap.y)<60:
		if absf(gap.x)>1: facing = 1 if gap.x<0 else -1
		if cooldown<=0: windup = TIMING.boss_windup if boss else TIMING.curse_windup
		return 0
	if engaged:
		returning = true
		patrol_wait = 0.0
		var goal: Vector2 = field.hero.position+Vector2(125 if gap.x<0 else -125,0)
		_walk_to(dt, goal, 115.0 if boss else 103.0)
	else:
		patrol(dt)
	return 0

func patrol(dt: float) -> void:
	if hp <= 0 or charging > 0 or recovery > 0 or windup > 0 or attack_time > 0: return
	moving = false
	var goal: Vector2
	var speed := 115.0 if boss else 103.0
	if returning:
		goal = home
		if position.distance_to(home) <= 2:
			returning = false
	else:
		if patrol_wait > 0:
			patrol_wait = maxf(0.0, patrol_wait - dt)
			return
		var span := 75.0 if boss else 90.0 + fmod(home.x, 46.0)
		goal = field.constrain(home + Vector2(patrol_side * span, 0))
		speed = [55.0, 46.0, 38.0][kind]
		if position.distance_to(goal) <= 2:
			patrol_side = -patrol_side
			patrol_wait = 0.45 + fmod(home.y * 0.01, 0.45)
			return
	_walk_to(dt, goal, speed)

func _walk_to(dt: float, goal: Vector2, speed: float) -> void:
	var step: Vector2 = (goal-position)/field.projection
	if step.length_squared() <= 4: return
	var next := field.constrain(position + step.limit_length(dt * speed) * field.projection)
	var travel := (next - position) / field.projection
	if travel.is_zero_approx(): return
	moving = true
	stride = fmod(stride + travel.length() * STEP_RATE[kind] / (115.0 if boss else 103.0), 1.0)
	if absf(step.x) > 2: facing = 1 if step.x < 0 else -1
	position = next

func draw_slam() -> void:
	if hp<=0 or (charging<=0 and recovery<=0): return
	var fx := ground_fx
	var center := mark-position
	fx.draw_set_transform(center,0,field.projection)
	if charging>0:
		var t := 1.0-charging/TIMING.slam_charge_duration
		fx.draw_circle(Vector2.ZERO,SLAM_RADIUS,Color(0.8,0.01,0.06,0.22+t*0.3))
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS,0,TAU,48,Color("520921"),10)
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS,0,TAU,48,Color("ff5736"),5)
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS*t,-PI/2,TAU-PI/2,48,Color("ffcf78"),4)
		for i in 8:
			var v := Vector2.from_angle(i*TAU/8)
			var mote := v.rotated(t * 2.2) * SLAM_RADIUS * (1.0 - t)
			fx.draw_circle(mote, 3.0 + t * 6.0, Effects.CORE)
			fx.draw_colored_polygon([v*127,v*162+v.orthogonal()*10,v*162-v.orthogonal()*10],Color("ffe3a3"))
		return
	var t := 1.0-recovery/TIMING.slam_recovery_duration
	var glow := Color(1,0.24,0.08,1-t)
	fx.draw_circle(Vector2.ZERO,SLAM_RADIUS,Color(0.22,0.01,0.09,0.84*(1-t)))
	fx.draw_arc(Vector2.ZERO,SLAM_RADIUS*sqrt(t),0,TAU,32,glow,16*(1-t)+2)
	for i in 15:
		var v := Vector2.from_angle(i*TAU/15)
		var d := v.orthogonal()
		var tip := v*(105+48*sin(i*7.2))*minf(1,t*6)
		var crack := PackedVector2Array([v*14,tip*0.56+d*13,tip*0.65-d*4,tip])
		fx.draw_polyline(crack,Color(0.12,0.02,0.09,1-t),12)
		fx.draw_polyline(crack,glow,5)
		var p := tip-d*4-Vector2(0,sin(t*PI)*(60+60*cos(i*3.3)))
		fx.draw_colored_polygon([p-v*12,p+d*8,p+v*19,p-d*8],Color(1,0.76,0.29,1-t))
	Effects.impact(fx, Vector2.ZERO, t, SLAM_RADIUS * 0.94)

func animate(dt: float, on_screen := true) -> void:
	if hp <= 0: return
	clock += dt
	motion.advance(dt, animation_frame(), clock, stride, moving, attack_drive(), 1.45 if boss else 1.0)
	if on_screen: queue_redraw()

func attack_drive() -> float:
	if windup > 0:
		return -0.5 * (1.0 - windup / (TIMING.boss_windup if boss else TIMING.curse_windup))
	elif attack_time > 0:
		return sin(PI * pow(1.0 - attack_time / TIMING.attack_pose_duration, 0.6))
	elif charging > 0:
		return -0.75 * smoothstep(0.0, 1.0, 1.0 - charging / TIMING.slam_charge_duration)
	elif recovery > 0:
		return smoothstep(0.0, TIMING.slam_recovery_duration, recovery)
	return 0.0

func attack_pose() -> int:
	if attack_time > 0 or recovery > 0: return 2
	return 1 if windup > 0 or charging > 0 else 0

func animation_frame() -> int:
	if charging > 0 and not shrine_boss: return MOTION_START + 12 + int(charging <= 0.62)
	if recovery > 0 and not shrine_boss: return MOTION_START + 14 + int(recovery <= 0.26)
	if moving: return MOTION_START + kind * 4 + int(stride * 4)
	return kind * 3 + attack_pose()

func draw_frame(id: int, tint: Color) -> void:
	var atlas := MOTION_ATLAS if id >= MOTION_START else POSE_ATLAS
	draw_atlas(atlas, id - MOTION_START if id >= MOTION_START else id, tint, 1.85 if shrine_boss else 1.0)

func draw_atlas(atlas: Atlas, id: int, tint: Color, factor := 1.0) -> void:
	var src := Rect2(atlas.frame_rects[id])
	var size := atlas.frame_scale(id) * factor
	var origin := (src.position - atlas.foot_anchors[id]) * size
	draw_texture_rect_region(atlas.texture, Rect2(origin, src.size * size), src, tint)

func draw_body(tint: Color) -> void:
	motion.apply(self, facing)
	if motion.blend < 1.0:
		draw_frame(motion.previous, motion.tint(tint, true))
	draw_frame(motion.frame if motion.frame >= 0 else animation_frame(), motion.tint(tint, false))
	if attack_time > 0:
		Effects.swipe(self, 1.0 - attack_time / TIMING.attack_pose_duration, 190.0 if boss else 145.0)

func _draw() -> void:
	if hp<=0: return
	var radius := 138.0 if boss else 68.0
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.22))
	draw_circle(Vector2.ZERO,radius,Color("150c2599"))
	if selected or windup>0:
		draw_arc(Vector2.ZERO,radius+12,0,TAU,36,Color("ff3428") if windup>0 else Color("ffdb77"),6)
	if windup>0:
		draw_circle(Vector2.ZERO,radius+50,Color("ec133945"))
	var tint := Color(1.7,0.6,0.6) if flash>0 else Color.WHITE
	if shrine_boss and flash <= 0: tint = Color(1.3,0.85,0.78)
	draw_body(tint)
	draw_set_transform(Vector2.ZERO)
	var y: float = -355 if shrine_boss else [-160,-191,-318][kind]
	draw_rect(Rect2(-radius,y,radius*2,13),Color("250d21"))
	draw_rect(Rect2(-radius+3,y+3,(radius*2-6)*hp/max_hp,7),Color("ff4686") if boss else Color("ff583b"))
	draw_name(field.font, y, "BOSS • " + boss_name if boss else "", 27 if boss else 21)
	if selected: draw_target_arrow(y - (48 if boss else 38))
