extends "res://world/forest_curse.gd"

const Skills := preload("res://world/finger_bearer_skills.gd")
const ATLASES := [preload("res://world/roppongi_atlas.tres"), preload("res://world/eishu_atlas.tres")]
var chapter := 0
var special: Skills

func setup(point: Vector2, species: int) -> void:
	chapter = int(species in [Spawn.Kind.DETENTION_CURSE, Spawn.Kind.FINGER_BEARER])
	var is_boss := species in [Spawn.Kind.HOSTAGE_CURSE, Spawn.Kind.FINGER_BEARER]
	if species == Spawn.Kind.FINGER_BEARER: special = Skills.new()
	super(point, Spawn.Kind.FOREST_BOSS if is_boss else Spawn.Kind.HOPPING_CURSE)

const Mission := preload("res://world/story_mission.gd")

func configure_mission(mission: Mission) -> void:
	title = mission.boss if boss else mission.enemy
	set_portrait(ATLASES[chapter].texture, ATLASES[chapter].frame_rects[0 if boss else 3])
	boss_name = mission.boss
	max_hp = mission.boss_hp if boss else mission.mob_hp
	reset()

func reset() -> void:
	if special: special = Skills.new()
	super()

func take_hit(damage: int, critical := false) -> void:
	# Yuji stalls the special grade. Only the retreat signal ends this fight.
	if special: damage = mini(damage, hp - 1)
	if damage > 0: super(damage, critical)

func patrol(dt: float) -> void:
	if special and special.active: return
	super(dt)

func pursue(dt: float) -> int:
	if not special or hp <= 0: return super(dt)
	slam_cd = 10.0
	var gap: Vector2 = (field.hero.position - position) / field.projection
	var damage := special.advance(dt, gap, self)
	ground_fx.queue_redraw()
	if special.held >= special.HOLD:
		_finish_hold()
		return 0
	if special.active or damage > 0:
		moving = false
		return damage
	return super(dt)

func _finish_hold() -> void:
	special.active = false
	# End the encounter through its ordinary loot and progression signals.
	hp = 0
	loot_roll.emit(position, true, true)
	queue_redraw()

func draw_slam() -> void:
	if not special:
		super()
	elif hp > 0:
		special.ground(ground_fx, field.projection)

func attack_drive() -> float:
	if not special or not special.active: return super()
	var age := special.elapsed - special.charge()
	if age < 0: return -0.45 * smoothstep(-special.charge(), 0, age)
	return 0.9 * (1.0 - smoothstep(0, special.duration(), age))

func animation_frame() -> int:
	var pose := attack_pose()
	if special and special.active:
		pose = 1 if special.elapsed < special.charge() else 2
	return pose if boss else pose + 3

func draw_frame(id: int, tint: Color) -> void:
	draw_atlas(ATLASES[chapter], id, tint)

func _draw() -> void:
	if hp <= 0: return
	var r := 117.0 if boss else 62.0
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.23))
	draw_circle(Vector2.ZERO,r,Color("160b21a8"))
	if selected or windup > 0:
		draw_arc(Vector2.ZERO,r+10,0,TAU,36,Color("ff542e") if windup > 0 else Color("ffdb77"),6)
	draw_body(Color(1.65,0.61,0.45) if flash>0 else Color.WHITE)
	if special: special.hand(self,Vector2(30,-296))
	draw_set_transform(Vector2.ZERO)
	if special: special.bolts(self,field.projection,facing)
	var y: float = ([-317,-393] if boss else [-231,-182])[chapter]
	var caption := title
	if special:
		if special.active:
			caption = "Liên xạ" if special.skill == Skills.Skill.FAN else "Sóng xung kích"
			if special.empowered: caption = "Đặc cấp  ·  " + caption
		elif special.held > 0: caption = "Cầm chân  ·  %.1f s" % (special.HOLD-special.held)
	draw_name(field.font, y, caption, 26 if boss else 21)
	draw_rect(Rect2(-r,y,2*r,13),Color("210e1b"))
	var ratio := 1.0-special.held/special.HOLD if special else float(hp)/max_hp
	draw_rect(Rect2(-r+3,y+3,(2*r-6)*ratio,7),Color("ffad2e") if special else Color("ff534b"))
	if selected: draw_target_arrow(y-46)
