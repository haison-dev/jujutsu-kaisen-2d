extends "res://world/combat_target.gd"

const ART := preload("res://characters/forest_curses.png")
const CELLS := [
	Rect2(65,97,270,250), Rect2(427,97,350,250), Rect2(817,97,420,250),
	Rect2(78,438,285,312), Rect2(420,438,377,312), Rect2(835,438,416,312),
	Rect2(12,795,374,400), Rect2(405,795,385,400), Rect2(791,795,466,400)]
const ANCHORS := [205,622,1090,205,629,1090,201,603,1062]
const FEET := [336,738,1176]
const SIZES := [0.58,0.56,0.76]
const MOTION := preload("res://characters/forest_motion.png")
# Source columns and foot baselines for the hop, crawl, walk and slam.
const EDGES := [[35,310,641,942,1225],[42,302,616,944,1240],[0,315,622,941,1244],[15,313,615,938,1245]]
const TOP := [30,329,625,925]
const BASE := [[275,273,275,277],[583,580,575,576],[900,898,899,900],[1230,1227,1230,1230]]
const SCALE := [0.61,0.61,0.98,0.98]
const SLAM_TIME := 0.92
const SLAM_RADIUS := 155.0
const RECOVERY := 0.52
var stride := 0.0
var slam_cd := 0.0
var charging := 0.0
var recovery := 0.0
var mark := Vector2.ZERO
var ground_fx: Node2D
var kind := 0
var home := Vector2.ZERO
var clock := 0.0
var facing := 1
var cooldown := 0.0
var windup := 0.0
var attack_time := 0.0
var moving := false

func setup(point: Vector2, species: int) -> void:
	home = point
	kind = species
	boss = kind==2
	if boss:
		ground_fx = Node2D.new()
		ground_fx.z_as_relative = false
		ground_fx.z_index = -2
		ground_fx.draw.connect(draw_slam)
		add_child(ground_fx)
	max_hp = [48,62,325][kind]
	texture_filter = TEXTURE_FILTER_NEAREST
	reset()

func reset() -> void:
	super()
	position = home
	stride = 0
	slam_cd = 0
	charging = 0
	recovery = 0
	if boss: ground_fx.queue_redraw()
	clock = home.x*0.013
	cooldown = 0.45
	attack_time = 0
	windup = 0
	moving = false

func take_hit(damage: int) -> void:
	super(damage)
	if boss and hp<=0: ground_fx.queue_redraw()

func pursue(dt: float, stage) -> int:
	if hp<=0: return 0
	clock += dt
	cooldown = maxf(0,cooldown-dt)
	attack_time = maxf(0,attack_time-dt)
	queue_redraw()
	var gap: Vector2 = (stage.hero.position-position)/stage.PROJECT
	var distance := gap.length()
	var reach := 190.0 if boss else 145.0
	moving = false
	if boss:
		slam_cd = maxf(0,slam_cd-dt)
		if charging>0:
			charging = maxf(0,charging-dt)
			ground_fx.queue_redraw()
			if charging==0:
				recovery = RECOVERY
				cooldown = 1.1
				slam_cd = 4.8
				if ((stage.hero.position-mark)/stage.PROJECT).length()<=SLAM_RADIUS:
					return 22
			return 0
		if recovery>0:
			recovery = maxf(0,recovery-dt)
			ground_fx.queue_redraw()
			return 0
	if windup>0:
		windup -= dt
		if windup<=0:
			attack_time = 0.21
			cooldown = 1.35 if boss else 1.65
			if distance<reach+36 and (boss or absf(gap.y)<95):
				return 14 if boss else 4+kind
		return 0
	if attack_time>0 or (flash>0 and not boss): return 0
	var engaged: bool = distance<(495 if boss else 362) and (stage.hero.position-home).length()<615
	if boss and engaged and distance<=285 and slam_cd<=0 and cooldown<=0 and not stage.hero.vanished():
		mark = stage.hero.position
		facing = 1 if gap.x<0 else -1
		charging = SLAM_TIME
		ground_fx.queue_redraw()
		return 0
	if engaged and distance<reach and absf(gap.y)<60:
		if absf(gap.x)>1: facing = 1 if gap.x<0 else -1
		if cooldown<=0: windup = 0.66 if boss else 0.45
		return 0
	var goal := home
	if engaged:
		goal = stage.hero.position+Vector2(125 if gap.x<0 else -125,0)
	var step: Vector2 = (goal-position)/stage.PROJECT
	if step.length()>2:
		moving = true
		stride = fmod(stride+dt*[1.85,1.6,1.32][kind],1.0)
		if absf(step.x)>2: facing = 1 if step.x<0 else -1
		position = stage.constrain(position+step.limit_length(dt*(115 if boss else 103))*stage.PROJECT)
	return 0

func draw_slam() -> void:
	if hp<=0 or (charging<=0 and recovery<=0): return
	var fx := ground_fx
	var center := mark-position
	fx.draw_set_transform(center,0,get_parent().PROJECT)
	if charging>0:
		var t := 1.0-charging/SLAM_TIME
		fx.draw_circle(Vector2.ZERO,SLAM_RADIUS,Color(0.8,0.01,0.06,0.22+t*0.3))
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS,0,TAU,48,Color("520921"),10)
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS,0,TAU,48,Color("ff5736"),5)
		fx.draw_arc(Vector2.ZERO,SLAM_RADIUS*t,-PI/2,TAU-PI/2,48,Color("ffcf78"),4)
		for i in 8:
			var v := Vector2.from_angle(i*TAU/8)
			fx.draw_colored_polygon([v*127,v*162+v.orthogonal()*10,v*162-v.orthogonal()*10],Color("ffe3a3"))
		return
	var t := 1.0-recovery/RECOVERY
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

func draw_motion(row: int, frame: int, tint: Color) -> void:
	var left: int = EDGES[row][frame]
	var w: int = EDGES[row][frame+1]-left
	var base: int = BASE[row][frame]
	var src := Rect2(left,TOP[row],w,base+9-TOP[row])
	var origin: Vector2 = Vector2(-w*0.5,TOP[row]-base)*SCALE[row]
	draw_set_transform(Vector2.ZERO,0,Vector2(facing,1))
	draw_texture_rect_region(MOTION,Rect2(origin,src.size*SCALE[row]),src,tint)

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
	if charging>0:
		draw_motion(3,0 if charging>0.62 else 1,tint)
	elif recovery>0:
		draw_motion(3,2 if recovery>0.26 else 3,tint)
	elif moving:
		draw_motion(kind,int(stride*4),tint)
	else:
		var pose := 2 if attack_time>0 else (1 if windup>0 else 0)
		var id := kind*3+pose
		var src: Rect2 = CELLS[id]
		var size: float = SIZES[kind]
		var offset := Vector2(0,roundf(3*sin(clock*4)))
		if attack_time>0: offset.x = -facing*22*sin(PI*attack_time/0.21)
		var origin := (src.position-Vector2(ANCHORS[id],FEET[kind]))*size
		draw_set_transform(offset,0,Vector2(facing,1))
		draw_texture_rect_region(ART,Rect2(origin,src.size*size),src,tint)
	draw_set_transform(Vector2.ZERO)
	var y: float = [-160,-191,-318][kind]
	draw_rect(Rect2(-radius,y,radius*2,13),Color("250d21"))
	draw_rect(Rect2(-radius+3,y+3,(radius*2-6)*hp/max_hp,7),Color("ff4686") if boss else Color("ff583b"))
	if boss:
		var font = get_parent().hud.font
		var at := Vector2(-175,y-11)
		draw_string_outline(font,at,"BOSS • Quỷ Sừng Đỏ",HORIZONTAL_ALIGNMENT_CENTER,350,28,6,Color("280d21"))
		draw_string(font,at,"BOSS • Quỷ Sừng Đỏ",HORIZONTAL_ALIGNMENT_CENTER,350,28,Color("ffde98"))
