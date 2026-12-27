extends "res://world/combat/combat_target.gd"

signal defeated(at: Vector2, is_boss: bool, lethal: bool)
const Kind = preload("res://world/encounters/encounter_spawn.gd").Kind
const MISSION = preload("res://world/zones/jogo/mission.tres")
const SHEET = preload("res://world/zones/jogo/curses.png")
const STEPS := preload("res://world/zones/jogo/cast_steps_atlas.tres")
const STEP_START := 3
const WING_CYCLE := [0, 1, 2, 3, 2, 1]
# Each source rectangle has an independent display height to keep the feet anchored.
const CROP := [
	[86,72,278,320,148],[412,70,384,322,149],[839,54,409,338,155],
	[22,485,375,325,119],[455,432,331,378,138],[796,518,452,284,104],
	[85,855,251,347,66],[418,948,405,254,49],[880,934,364,264,52]
]

const Motion := preload("res://characters/enemies/enemy_motion.gd")
var motion := Motion.new()
var stride := 0.0
var last_position: Vector2
var kind: int
var home: Vector2
var pose := 0
var _cast_drive := 0.0
var boss_name := "Jogo"

const Field := preload("res://world/encounters/enemy_field.gd")
const Trial := preload("res://world/zones/jogo/trial.gd")
var field: Field
var trial: Trial

func setup(at: Vector2, species: int, arena: Field, simulation: Trial) -> void:
	field = arena
	trial = simulation
	kind = species
	home = at
	boss = kind == Kind.JOGO
	rooted = kind == Kind.VENT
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
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reset()

func reset() -> void:
	super()
	position = home
	last_position = home
	motion = Motion.new(Motion.Gait.KNUCKLE if kind == Kind.ASH else Motion.Gait.WALK)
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

func set_cast_pose(skill: String, age: float, windup: float, duration: float) -> void:
	var is_claw := skill == "claw"
	var phase := age / windup if age < windup else 1.0 + (age - windup) / duration
	if is_claw:
		if phase < 0.26: pose = STEP_START + 6
		elif phase < 0.85: pose = 1
		elif phase < 1.0 or phase > 1.58: pose = STEP_START + 7
		else: pose = 2
	elif boss:
		var domain := skill == "domain"
		var first := STEP_START + (2 if domain else 0)
		if phase < 0.26 or phase > 1.85: pose = first
		elif phase < 0.68 or phase > 1.7: pose = first + 1
		else: pose = 2 if domain else 1
	else:
		pose = 1
	var charge := smoothstep(0.0, windup, age)
	var release := clampf((age - windup) / duration, 0.0, 1.0)
	var thrust := smoothstep(0.0, 0.22, release)
	var rest := 1.0 - smoothstep(0.32, 1.0, release)
	_cast_drive = lerpf(-0.5 * charge, 1.55 if is_claw else 0.65, thrust) * rest

func animate(dt: float) -> void:
	if hp <= 0 or kind == Kind.VENT: return
	var distance := position.distance_to(last_position)
	last_position = position
	stride = fmod(stride + distance / (trial.ART * 98.0), 1.0)
	var drive := _cast_drive if pose != 0 else 0.0
	var walking := distance > 0.01
	var frame := pose
	if walking and kind == Kind.ASH and pose == 0 and int(stride * 4) % 2 == 1:
		frame = STEP_START + 4 + int(stride >= 0.5)
	motion.advance(dt, frame, trial.time, stride, walking, drive, 1.0)
	queue_redraw()

static func insect(node: Node2D, time: float, at: Vector2, size: float, flip: bool, tint := Color.WHITE) -> void:
	var frame: int = 8 + WING_CYCLE[int(time * 40.0) % WING_CYCLE.size()]
	var src := Rect2(STEPS.frame_rects[frame])
	var dest := STEPS.frame_destination(frame, at, size)
	if flip:
		dest.position.x = 2.0 * at.x - dest.end.x
		dest.size.x = -dest.size.x
	node.draw_texture_rect_region(STEPS.texture, dest, src, tint)

func _draw_frame(frame: int, feet: Vector2, tint: Color) -> void:
	if frame < STEP_START:
		var crop: Array = CROP[frame if boss else frame + 3]
		var region := Rect2(crop[0], crop[1], crop[2], crop[3])
		var size := region.size * (float(crop[4]) * trial.ART / region.size.y)
		motion.draw_pose(self, SHEET, region, Rect2(feet - size * Vector2(0.5, 1), size), tint)
		return
	var id := frame - STEP_START
	var src := Rect2(STEPS.frame_rects[id])
	motion.draw_pose(self, STEPS.texture, src, STEPS.frame_destination(id, feet, trial.ART), tint)

func _draw() -> void:
	if hp <= 0: return
	var t: float = trial.time
	var flip: bool = field.hero.position.x > position.x
	var tint := Color(1.6,0.58,0.4) if flash>0 else Color.WHITE
	var k: float = trial.ART
	var radius := 99.0 if boss else 76.0
	draw_contact(radius)
	var top := -219.0
	match kind:
		Kind.JOGO, Kind.ASH:
			var feet := Vector2(0, 3 * k if boss else 0.0)
			motion.apply(self, -1 if flip else 1)
			if motion.blend < 1.0:
				_draw_frame(motion.previous, feet, motion.tint(tint, true))
			_draw_frame(motion.frame if motion.frame >= 0 else pose, feet, motion.tint(tint, false))
			draw_set_transform(Vector2.ZERO)
			if boss: top = -260
		Kind.EMBER_INSECT:
			if pose == 1: return
			insect(self,t,Vector2(0,-84+sin(t*6)*6)*k,k*1.14,flip,tint)
			top = -264
		Kind.VENT:
			top = -196
	if not boss:
		draw_name(field.font, top, title)
		draw_meter(radius, top, float(hp) / max_hp, Color("ff6847"))
	if selected: draw_target_arrow(top-41)
