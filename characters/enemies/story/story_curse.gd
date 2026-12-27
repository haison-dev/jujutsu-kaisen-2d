extends "res://characters/enemies/forest_curse.gd"

const Skills := preload("res://world/zones/eishu/finger_bearer/finger_bearer_skills.gd")
const ATLASES := [preload("res://world/zones/roppongi/roppongi_atlas.tres"), preload("res://world/zones/eishu/eishu_atlas.tres")]
const STORY_STEPS := preload("res://characters/enemies/story/story_steps_atlas.tres")
const STORY_STRIDE := preload("res://characters/enemies/story/story_stride_atlas.tres")
const STORY_CAST := preload("res://characters/enemies/story/story_cast_atlas.tres")
const FINGER_CAST := preload("res://world/zones/eishu/finger_bearer/finger_cast_atlas.tres")
const BOSS_CAST := preload("res://characters/enemies/story/boss_cast_atlas.tres")
const STEP_START := 6
const PASS_START := STEP_START + 16
const CAST_START := PASS_START + 6
const FINGER_START := CAST_START + 16
const BOSS_START := FINGER_START + 16
const METER_Y := [-317.0, -249.0, -393.0, -232.0]
# Charge and release have separate clocks. The first release pose is the contact.
const FAN_CHARGE := [FINGER_START, FINGER_START+1, BOSS_START, FINGER_START+2,
	BOSS_START+1, BOSS_START+2, FINGER_START+3, BOSS_START+2, BOSS_START+1, BOSS_START+3, FINGER_START+4]
const FAN_RELEASE := [FINGER_START+5, FINGER_START+6, FINGER_START+7, FINGER_START]
const NOVA_CHARGE := [FINGER_START+8, FINGER_START+9, BOSS_START+4, FINGER_START+10,
	FINGER_START+11, BOSS_START+5, FINGER_START+11, FINGER_START+12, BOSS_START+6, BOSS_START+7]
const NOVA_RELEASE := [FINGER_START+13, FINGER_START+14, BOSS_START+7, BOSS_START+6, FINGER_START+15]
const SLAM_CHARGE := [BOSS_START+8, CAST_START, BOSS_START+9, CAST_START+1,
	BOSS_START+9, CAST_START+2, BOSS_START+10]
const SLAM_RELEASE := [CAST_START+3, BOSS_START+11, BOSS_START+10, CAST_START+2, BOSS_START+8]
var chapter := 0
var special: Skills
# The special grade at Eishu outlasts any blow. Later ones with their own health can fall.
var endures := true

func setup(point: Vector2, species: int) -> void:
	chapter = int(species in [Spawn.Kind.DETENTION_CURSE, Spawn.Kind.FINGER_BEARER])
	var is_boss := species in [Spawn.Kind.HOSTAGE_CURSE, Spawn.Kind.FINGER_BEARER]
	if species == Spawn.Kind.FINGER_BEARER: special = Skills.new()
	super(point, Spawn.Kind.FOREST_BOSS if is_boss else Spawn.Kind.HOPPING_CURSE)

const Mission := preload("res://world/story/story_mission.gd")

func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	endures = spawn.hp == 0
	super(spawn, health, damage_scale)

func configure_mission(mission: Mission) -> void:
	title = mission.boss if boss else mission.enemy
	set_portrait(ATLASES[chapter].texture, ATLASES[chapter].frame_rects[0 if boss else 3])
	boss_name = mission.boss
	max_hp = mission.boss_hp if boss else mission.mob_hp
	reset()

func reset() -> void:
	if special: special = Skills.new()
	super()
	motion.style = Motion.Gait.KNUCKLE if chapter == 1 and not boss else Motion.Gait.WALK

func take_hit(damage: int, critical := false) -> void:
	# Yuji stalls the special grade. Only the retreat signal ends this fight.
	if special and endures: damage = mini(damage, hp - 1)
	if damage > 0: super(damage, critical)

func press() -> void:
	if special: special.pressure = special.PRESSURE_SECONDS

func patrol(dt: float) -> void:
	if special and special.active: return
	super(dt)

func pursue(dt: float) -> int:
	if not special or hp <= 0: return super(dt)
	slam_cd = 10.0
	var gap: Vector2 = (field.hero.position - position) / field.projection
	var damage := roundi(special.advance(dt, gap, self, not field.hero.vanished()) * power)
	ground_fx.queue_redraw()
	if endures and special.held >= special.HOLD:
		_finish_hold()
		return 0
	if special.active or damage > 0:
		moving = false
		hit_curse_weight = 1.0
		return damage
	return super(dt)

func _finish_hold() -> void:
	special.active = false
	# End the encounter through its ordinary loot and progression signals.
	hp = 0
	loot_roll.emit(position, true, true)
	queue_redraw()

func draw_slam() -> void:
	if layers and hp > 0:
		if charging > 0: draw_warning()
		elif recovery > 0: _stitches()
		return
	if not special:
		super()
	elif hp > 0:
		special.ground(ground_fx, field.projection)

# Mahito's stitches close across the marked area during recovery.
func _stitches() -> void:
	var t := 1.0 - recovery / TIMING.slam_recovery_duration
	var alpha := 1.0 - smoothstep(0.40, 0.96, t)
	ground_fx.draw_set_transform(mark - position, 0, field.projection)
	ground_fx.draw_circle(Vector2.ZERO, SLAM_RADIUS, Color(0.19, 0.08, 0.28, 0.52 * alpha))
	for i in 3:
		var axis := Vector2.from_angle(float(i) * PI / 3.0 + 0.25)
		ground_fx.draw_line(-axis * SLAM_RADIUS, axis * SLAM_RADIUS, Color(0.08, 0.03, 0.14, alpha), 12, true)
		for j in range(-5, 6):
			var center := axis * j * 26.0
			var half := axis.rotated(1.26) * (16.0 + 12.0 * (1.0 - smoothstep(0.0, 0.45, t)))
			ground_fx.draw_line(center - half, center + half, Color(0.71, 0.90, 1.0, alpha), 5, true)
	ground_fx.draw_set_transform(Vector2.ZERO)

func attack_drive() -> float:
	if not special or not special.active: return super()
	var age := special.elapsed - special.charge()
	if age < 0: return -0.45 * smoothstep(-special.charge(), 0, age)
	return 0.9 * (1.0 - smoothstep(0, special.duration(), age))

func attack_phase() -> float:
	if special and special.active:
		if special.elapsed < special.charge(): return special.elapsed / special.charge()
		return 1.0 + (special.elapsed - special.charge()) / special.duration()
	return super()

func _cast_frame(phase: float, charge: Array, release: Array) -> int:
	if phase < 1.0: return charge[int(phase * charge.size())]
	return release[mini(int((phase - 1.0) * release.size()), release.size() - 1)]

func _attack_frame(phase: float, row: int, idle: int, step: int) -> int:
	if special and special.active:
		if special.skill == Skills.Skill.NOVA: return _cast_frame(phase, NOVA_CHARGE, NOVA_RELEASE)
		return _cast_frame(phase, FAN_CHARGE, FAN_RELEASE)
	if charging > 0 or recovery > 0: return _cast_frame(phase, SLAM_CHARGE, SLAM_RELEASE)
	var cast := CAST_START + row * 4
	if phase < 0.16: return cast
	if phase < 0.32: return step + 2
	if phase < 0.52: return idle + 1
	if phase < 0.71: return cast + 1
	if phase < 0.87: return cast + 2
	if phase < 1.0: return step + 3
	if phase < 1.36: return idle + 2
	if phase < 1.7: return BOSS_START + 10 if row == 0 else cast + 3
	return cast

func animation_frame() -> int:
	if skin: return _skin_frame()
	var idle := 0 if boss else 3
	var row := chapter * 2 + int(not boss)
	var step := STEP_START + row * 4
	var phase := attack_phase()
	if phase >= 0: return _attack_frame(phase, row, idle, step)
	if not moving: return idle
	if motion.style == Motion.Gait.KNUCKLE:
		return step + int(stride >= 0.5) if int(stride * 4) % 2 else idle
	var passing := PASS_START + row * 2
	match int(stride * 6):
		1, 3: return step
		2: return step + 1
		4: return passing
		5: return passing + 1
	return idle

func draw_frame(id: int, tint: Color) -> void:
	if id >= SKIN_START:
		super(id, tint)
	elif id >= BOSS_START:
		draw_atlas(BOSS_CAST, id - BOSS_START, tint)
	elif id >= FINGER_START:
		draw_atlas(FINGER_CAST, id - FINGER_START, tint)
	elif id >= CAST_START:
		draw_atlas(STORY_CAST, id - CAST_START, tint)
	elif id >= PASS_START:
		draw_atlas(STORY_STRIDE, id - PASS_START, tint)
	elif id >= STEP_START:
		draw_atlas(STORY_STEPS, id - STEP_START, tint)
	else:
		draw_atlas(ATLASES[chapter], id, tint)

func _draw() -> void:
	if layers: layers.visible = hp > 0
	if hp <= 0: return
	var r := 117.0 if boss else 62.0
	draw_contact(r, layers.position if layers else Vector2.ZERO)
	draw_body(Color(1.65,0.61,0.45) if flash>0 else Color.WHITE)
	if special: special.hand(self)
	draw_set_transform(Vector2.ZERO)
	if special: special.bolts(self,field.projection,facing)
	var y: float = METER_Y[chapter * 2 + int(not boss)]
	var caption := title
	if special:
		if special.active:
			match special.skill:
				Skills.Skill.FAN: caption = "Liên xạ"
				Skills.Skill.NOVA: caption = "Sóng xung kích"
				Skills.Skill.BOLT: caption = "Chú lực đạn"
			if special.empowered: caption = "Đặc cấp  ·  " + caption
		elif endures and special.held > 0: caption = "Cầm chân  ·  %.1f s" % (special.HOLD-special.held)
	if armor > 0.0 and exposed_left > 0.0: caption += "  ·  LỘ SƠ HỞ"
	draw_name(field.font, y, caption)
	var ratio := 1.0 - special.held / special.HOLD if special and endures else float(hp) / max_hp
	draw_meter(r, y, ratio, Color("ffad2e") if special else Color("ff534b"), boss)
	if selected: draw_target_arrow(y-46)
