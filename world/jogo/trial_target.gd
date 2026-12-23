extends "res://world/combat_target.gd"

signal defeated(at: Vector2, is_boss: bool, lethal: bool)
const Kind = preload("res://world/encounter_spawn.gd").Kind
const MISSION = preload("res://world/jogo/mission.tres")
const SHEET = preload("res://world/jogo/curses.png")
# Each source rectangle has an independent display height to keep the feet anchored.
const CROP := [
	[86,72,278,320,148],[412,70,384,322,149],[839,54,409,338,155],
	[22,485,375,325,119],[455,432,331,378,138],[796,518,452,284,104],
	[85,855,251,347,66],[418,948,405,254,49],[880,934,364,264,52]
]

const Motion := preload("res://world/enemy_motion.gd")
var motion := Motion.new()
var stride := 0.0
var last_position: Vector2
var kind: int
var home: Vector2
var pose := 0
var boss_name := "Jogo"

const Field := preload("res://world/enemy_field.gd")
const Trial := preload("res://world/jogo/trial.gd")
var field: Field
var trial: Trial

func setup(at: Vector2, species: int, arena: Field, simulation: Trial) -> void:
	field = arena
	trial = simulation
	kind = species
	home = at
	boss = kind == Kind.JOGO
	match kind:
		Kind.ASH:
			title = MISSION.enemy
			max_hp = MISSION.mob_hp
		Kind.EMBER_INSECT:
			title = "Hỏa trùng"
			max_hp = 34
		Kind.VENT:
			title = "Nguồn chú lực"
			max_hp = 36
		Kind.JOGO:
			title = MISSION.boss
			max_hp = MISSION.boss_hp
	if kind != Kind.VENT:
		var crop: Array = CROP[0 if boss else (3 if kind == Kind.ASH else 6)]
		set_portrait(SHEET, Rect2(crop[0], crop[1], crop[2], crop[3]))
	texture_filter = TEXTURE_FILTER_LINEAR
	reset()

func reset() -> void:
	super()
	position = home
	last_position = home
	motion = Motion.new()
	stride = 0.0
	pose = 0

func take_hit(damage: int, critical := false) -> void:
	if hp <= 0: return
	# Ensure the player sees the domain even with a high-level build.
	if boss and trial.domain < 1.0: damage = mini(damage, hp - 1)
	if damage <= 0: return
	super(damage, critical)
	if hp == 0:
		trial.explode(position, 1.3 if boss else 0.62)
		defeated.emit(position, boss, true)

static func sprite(node: Node2D, id: int, feet: Vector2, factor: float, flip: bool, tint := Color.WHITE) -> void:
	var r: Array = CROP[id]
	var h: float = r[4] * factor
	var w: float = h * r[2] / r[3]
	var dest := Rect2(feet - Vector2(w/2,h),Vector2(-w if flip else w,h))
	node.draw_texture_rect_region(SHEET,dest,Rect2(r[0],r[1],r[2],r[3]),tint)

func animate(dt: float) -> void:
	if hp <= 0 or kind == Kind.VENT: return
	var distance := position.distance_to(last_position)
	last_position = position
	stride = fmod(stride + distance / (trial.ART * 98.0), 1.0)
	var drive := 0.0
	if kind == Kind.ASH:
		drive = 1.55 if pose == 2 else (-0.5 if pose == 1 else 0.0)
	elif boss and pose == 1:
		drive = 0.65
	motion.advance(dt, pose, trial.time, stride, distance > 0.01, drive, 1.0)
	queue_redraw()

static func insect(node: Node2D, time: float, at: Vector2, size: float, flip: bool, tint := Color.WHITE) -> void:
	var phase := fmod(time * 20.0, 3.0)
	var frame := int(phase)
	var blend := smoothstep(0.0, 1.0, phase - frame)
	sprite(node, 6 + frame, at, size, flip, Color(tint, 1.0 - blend * blend))
	sprite(node, 6 + (frame + 1) % 3, at, size, flip, Color(tint, blend))

func _draw() -> void:
	if hp <= 0: return
	var t: float = trial.time
	var flip: bool = field.hero.position.x > position.x
	var tint := Color(1.6,0.58,0.4) if flash>0 else Color.WHITE
	var k: float = trial.ART
	var radius := 99.0 if boss else 76.0
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.23))
	draw_circle(Vector2.ZERO, radius, Color("09061b88"))
	if selected: draw_arc(Vector2.ZERO,radius+8,0,TAU,40,Color("ffdc76"),6)
	draw_set_transform(Vector2.ZERO)
	var top := -219.0
	match kind:
		Kind.JOGO, Kind.ASH:
			var base := 0 if boss else 3
			var feet := Vector2(0, 3 * k if boss else 0.0)
			motion.apply(self, -1 if flip else 1)
			if motion.blend < 1.0:
				sprite(self, base + motion.previous, feet, k, false, motion.tint(tint, true))
			sprite(self, base + pose, feet, k, false, motion.tint(tint, false))
			draw_set_transform(Vector2.ZERO)
			if boss: top = -260
		Kind.EMBER_INSECT:
			if pose == 1: return
			insect(self,t,Vector2(0,-84+sin(t*6)*6)*k,k*1.14,flip,tint)
			top = -264
		Kind.VENT:
			top = -196
	if not boss:
		draw_name(field.font, top, title, 21)
		draw_rect(Rect2(-radius,top,2*radius,12),Color("210e1b"))
		draw_rect(Rect2(-radius+2,top+2,(2*radius-4)*hp/max_hp,8),Color("ff6847"))
	if selected: draw_target_arrow(top-41)
