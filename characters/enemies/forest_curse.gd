extends "res://world/combat/combat_target.gd"

signal loot_roll(at: Vector2, is_boss: bool, lethal: bool)

const Ground := preload("res://world/movement/ground_collision.gd")
const Layers := preload("res://characters/enemies/story/layers/motion.gd")
const Motion := preload("res://characters/enemies/enemy_motion.gd")
const BossFX := preload("res://characters/enemies/story/boss_fx.gd")
const BlinkFX := preload("res://characters/enemies/story/blink_fx.gd")
const Signature := preload("res://characters/enemies/story/signature.gd")
var signature: Signature
var _follow_up := false
const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const DomainBackdrop := preload("res://characters/enemies/story/domain_backdrop.gd")
var _melee_hit := Vector2.INF
const Effects := preload("res://characters/enemies/enemy_fx.gd")
const Atlas := preload("res://characters/sprite_atlas.gd")
const MOTION_START := 9
const STRIDE_FRAMES := 8
const SLAM_START := MOTION_START + 3 * STRIDE_FRAMES
const STRIKE_START := SLAM_START + 8
const STEP_ATLAS := preload("res://characters/enemies/forest/forest_steps_atlas.tres")
const STRIKE_ATLAS := preload("res://characters/enemies/forest/forest_strikes_atlas.tres")
const STEP_RATE := [1.85, 1.6, 1.32]
const GAITS := [Motion.Gait.HOP, Motion.Gait.CRAWL, Motion.Gait.KNUCKLE]
# Even slots use the original sheet, odd slots the added poses.
const STEP_ORDER := [
	[0, 1, 2, 3, 4, 5, 6, 7],
	[0, 1, 2, 3, 5, 4, 6, 7],
	[0, 1, 2, 3, 4, 7, 6, 5]
]
const SLAM_ORDER := [0, 1, 3, 2, 5, 7, 4, 6]
# Eye and front knuckle positions in atlas pixels relative to the foot anchors.
const EYES := [
	[Vector2(-86,-98), Vector2(-71,-120), Vector2(-90,-140), Vector2(-72,-146),
		Vector2(-89,-167), Vector2(-66,-144), Vector2(-69,-105), Vector2(-78,-96)],
	[Vector2(-80,-175), Vector2(-80,-182), Vector2(-92,-136), Vector2(-99,-125),
		Vector2(-113,-74), Vector2(-108,-88), Vector2(-95,-148), Vector2(-92,-152)],
	[Vector2(-70,-140), Vector2(-75,-143), Vector2(-70,-138), Vector2(-73,-138),
		Vector2(-75,-139), Vector2(-84,-141), Vector2(-81,-152), Vector2(-90,-139)]
]
const KNUCKLES := [Vector2(-107,-35), Vector2(-100,-32), Vector2(-100,-48), Vector2(-115,-65),
	Vector2(-111,-60), Vector2(-99,-68), Vector2(-83,-68), Vector2(-103,-23)]
var motion := Motion.new()
var layers: Layers
const POSE_ATLAS := preload("res://characters/enemies/forest/forest_pose_atlas.tres")
const MOTION_ATLAS := preload("res://characters/enemies/forest/forest_motion_atlas.tres")
const TIMING := preload("res://characters/enemies/forest_attack_timing.tres")
const SLAM_RADIUS := 155.0
const SLAM_DAMAGE := 22
const BOSS_REACH := 190.0
const SLAM_REACH := 285.0
const DUEL_SPEED := 450.0
const CLOSE_IN_REACH := 240.0
const DUEL_GAP := 125.0
const PUNCH_DISTANCE := 145.0
const BODY_RADIUS := 48.0
const PUNCH_WINDUP := 0.18
const BLINK_REACH := 390.0
const BLINK_WARNING := 0.32
const BLINK_COOLDOWN := 6.0
# The punch recovery and kick windup must outlast the hero's 0.55 s of protection.
const KICK_WINDUP := 0.35
const COMBO_COOLDOWN := 0.85
const SPARRING_COOLDOWN := 1.2
# How far the player may be when a boss opens its special phase. Nobara fights from 520 and drifts up to 550.
const DOMAIN_SIGHT := 560.0
const Field := preload("res://world/encounters/enemy_field.gd")
var field: Field
var stride := 0.0
var slam_cd := 0.0
var charging := 0.0
var recovery := 0.0
var mark := Vector2.ZERO
var ground_fx: BossFX
var strike_fx: BossFX
const Spawn := preload("res://world/encounters/encounter_spawn.gd")
var kind := 0
var shrine_boss := false
var boss_meter_y := -318.0
var elite := false
var boss_name := "Quỷ Sừng Đỏ"
var home := Vector2.ZERO
var clock := 0.0
var facing := 1
var cooldown := 0.0
var windup := 0.0
var attack_time := 0.0
var is_kicking := false
var is_blinking := false
var blink_cd := 0.0
var blink_origin := Vector2.ZERO
var blink_landing := Vector2.ZERO
var moving := false
var patrol_side := 1
var patrol_wait := 0.0
var returning := false
const Summon := preload("res://characters/megumi/summon_life.gd")
var summon_target: Summon
var _targets_summon := false
var power := 1.0
var armor := 0.0
# Named opponents bring one sheet: stand, step, other step, wind up, strike, recover.
const SKIN_START := 1000
const SKIN_FRAMES := 6
var skin: Atlas
var sparring := false
# Named bosses open a special phase once per fight.
var boss_domain: Domain
var _domain_ticked := false

static func resource_validation_error() -> String:
	var error := POSE_ATLAS.validation_error(9)
	if not error.is_empty():
		return "Forest poses: " + error
	error = MOTION_ATLAS.validation_error(16)
	if not error.is_empty():
		return "Forest motion: " + error
	error = STEP_ATLAS.validation_error(16)
	if not error.is_empty(): return "Forest steps: " + error
	error = STRIKE_ATLAS.validation_error(12)
	if not error.is_empty(): return "Forest strikes: " + error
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
		ground_fx = BossFX.new(false)
		ground_fx.draw.connect(draw_slam)
		add_child(ground_fx)
	max_hp = 460 if shrine_boss else [48,62,325][kind]
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reset()

# Applies what one spawn adds to its kind. Call after setup.
func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	power = damage_scale
	armor = spawn.armor
	if boss and Domain.RULES.has(spawn.skin):
		boss_domain = Domain.new(spawn.skin)
		visibility_changed.connect(_on_visibility_changed)
	if health > 0: max_hp = health
	if not spawn.title.is_empty(): _rename(spawn.title)
	if spawn.has_skin():
		sparring = spawn.skin == &"todo"
		skin = load(spawn.skin_path())
		_rename(spawn.skin_title)
		set_portrait(skin.texture, skin.frame_rects[0])
		if boss and Layers.Skins.SHAPES.has(spawn.skin):
			if Signature.RANGE.has(spawn.skin): signature = Signature.new(spawn.skin)
			layers = Layers.new(spawn.skin, skin.scale)
			add_child(layers)
			strike_fx = BossFX.new(true)
			strike_fx.draw.connect(_paint_cast.bind(strike_fx))
			add_child(strike_fx)
	reset()

func _rename(label: String) -> void:
	title = label
	if boss: boss_name = label

func promote() -> void:
	if elite or boss:
		return
	elite = true
	max_hp *= 2
	hp = max_hp
	queue_redraw()

func reset() -> void:
	if elite:
		elite = false
		max_hp = maxi(1,max_hp >> 1)
	super()
	_end_combo()
	blink_cd = 0.0
	_follow_up = false
	position = home
	if layers: layers.reset(home, facing)
	motion = Motion.new(GAITS[kind])
	stride = 0
	slam_cd = 0
	charging = 0
	recovery = 0
	if boss: _redraw_cast()
	clock = home.x*0.013
	cooldown = TIMING.spawn_cooldown
	moving = false
	patrol_side = 1 if int(home.x + home.y) % 3 == 0 else -1
	patrol_wait = 0.0
	returning = false
	if boss_domain: boss_domain.reset()

func _on_visibility_changed() -> void:
	if visible: return
	_cancel_duel()
	if charging > 0.0 or recovery > 0.0:
		charging = 0.0
		recovery = 0.0
		_redraw_cast()

func _cancel_duel() -> void:
	if _is_in_combo(): _end_combo()
	_cancel_domain()

func _cancel_domain() -> void:
	if not boss_domain or not boss_domain.running: return
	boss_domain.cancel()
	_redraw_cast()

func take_hit(damage: int, critical := false) -> void:
	if hp <= 0 or damage <= 0: return
	if armor > 0.0: damage = maxi(1, roundi(damage * (1.0 - armor)))
	var above_half := hp * 2 > max_hp
	super(damage, critical)
	# One opportunity during combat, and one on defeat (including echo hits).
	if hp == 0 or (above_half and hp * 2 <= max_hp):
		loot_roll.emit(position, boss, hp == 0)
	if boss and hp<=0:
		_cancel_duel()
		_redraw_cast()

func get_target_position() -> Vector2:
	if _targets_summon:
		return summon_target.position if is_instance_valid(summon_target) and summon_target.hp > 0 else Vector2.INF
	return field.hero.position if not field.hero.vanished() else Vector2.INF

func needs_boss_target() -> bool:
	if layers and charging > 0.0: return false
	if not boss or _is_in_combo() or (charging <= 0 and windup <= 0): return false
	var reach := SLAM_REACH if charging > 0 else BOSS_REACH + 36.0
	return ((get_target_position() - position) / field.projection).length() > reach

func lock_target(spirit: Summon) -> void:
	if _is_in_combo() or (layers and charging > 0.0): return
	var targets_summon := spirit != null
	var changed := _targets_summon != targets_summon or (targets_summon and not is_same(summon_target, spirit))
	if charging > 0:
		if not spirit and field.hero.vanished(): return
		var target := spirit.position if spirit else field.hero.position
		if ((target - position) / field.projection).length() > SLAM_REACH: return
		mark = target
		if absf(target.x - position.x) > 1: facing = 1 if target.x < position.x else -1
		if changed: charging = maxf(charging, TIMING.slam_retarget_charge)
	elif boss and windup > 0 and changed:
		windup = maxf(windup, TIMING.boss_retarget_windup)
	summon_target = spirit
	_targets_summon = targets_summon

func _is_in_combo() -> bool:
	return layers != null and (windup > 0.0 or attack_time > 0.0)

func _end_combo() -> void:
	_melee_hit = Vector2.INF
	if strike_fx: _redraw_cast()
	windup = 0.0
	attack_time = 0.0
	is_kicking = false
	_targets_summon = false
	summon_target = null
	if is_blinking:
		is_blinking = false
		blink_origin = Vector2.ZERO
		blink_landing = Vector2.ZERO
		ground_fx.queue_redraw()

func _approach_point(victim: Vector2) -> Vector2:
	return victim + Vector2(DUEL_GAP if victim.x < position.x else -DUEL_GAP, 0)

func _begin_blink(victim: Vector2) -> void:
	var goal := _approach_point(victim)
	var landing := field.constrain(goal)
	if not landing.is_equal_approx(goal):
		landing = field.constrain(2.0 * victim - goal)
	lock_target(null)
	facing = 1 if victim.x < landing.x else -1
	blink_origin = position
	blink_landing = landing
	blink_cd = BLINK_COOLDOWN
	is_blinking = true
	windup = BLINK_WARNING + PUNCH_WINDUP
	ground_fx.queue_redraw()

func _land_blink() -> bool:
	# Never shift the promised landing or overlap a player who stepped onto it.
	var clearance := (field.hero.position - blink_landing) / field.projection
	if move_factor() == 0.0 or clearance.length() < Ground.BOSS:
		_end_combo()
		cooldown = TIMING.boss_attack_cooldown
		return false
	position = blink_landing
	returning = true
	patrol_wait = 0.0
	layers.reset(position, facing)
	return true

func blink_phase() -> float:
	if windup > PUNCH_WINDUP: return 1.0 - (windup - PUNCH_WINDUP) / BLINK_WARNING
	return 1.0 + attack_phase()

func _advance_combo(dt: float) -> int:
	_redraw_cast()
	if attack_time > 0.0:
		attack_time = maxf(0.0, attack_time - dt)
		if attack_time > 0.0: return 0
		if is_kicking or is_blinking:
			_end_combo()
		else:
			_melee_hit = Vector2.INF
			is_kicking = true
			windup = KICK_WINDUP
		return 0
	var was_warning := is_blinking and windup > PUNCH_WINDUP
	windup = maxf(0.0, windup - dt)
	if is_blinking:
		# At 30 and 60 Hz, half a second can leave a sub-frame rounding residue.
		if is_zero_approx(windup): windup = 0.0
		ground_fx.queue_redraw()
		if was_warning and windup <= PUNCH_WINDUP and not _land_blink(): return 0
	if windup > 0.0: return 0
	attack_time = TIMING.attack_pose_duration
	if is_blinking:
		cooldown = TIMING.boss_attack_cooldown
	elif is_kicking:
		_follow_up = true
		cooldown = SPARRING_COOLDOWN if sparring else COMBO_COOLDOWN
	# Hold the original target and facing through both blows, even after a dodge.
	var target := get_target_position()
	if not target.is_finite(): return 0
	var gap := (target - position) / field.projection
	if not _can_contact(gap, -facing, is_kicking): return 0
	_melee_hit = target - position
	var amount := roundi((9 if is_kicking else 7) * power)
	if not _targets_summon: return amount
	summon_target.take_hit(amount)
	return 0

# Vertical rig coordinates are height above the floor, not depth on the ground.
func _can_contact(gap: Vector2, side: int, kick: bool) -> bool:
	if gap.x * side <= 0.0: return false
	var tip := Vector2(side * layers.contact_reach(kick), 0.0)
	var closest := Geometry2D.get_closest_point_to_segment(gap, Vector2.ZERO, tip)
	return gap.distance_squared_to(closest) <= BODY_RADIUS * BODY_RADIUS

func pursue(dt: float) -> int:
	if hp<=0: return 0
	if boss_domain and boss_domain.running: return _hold_domain(dt)
	if stun_left > 0.0:
		moving = false
		return 0
	hit_curse_weight = 0.0
	cooldown = maxf(0,cooldown-dt)
	moving = false
	if boss: slam_cd = maxf(0,slam_cd-dt)
	if layers: blink_cd = maxf(0.0, blink_cd - dt)
	if _is_in_combo(): return _advance_combo(dt)
	attack_time = maxf(0,attack_time-dt)
	var attacking_spirit := is_instance_valid(summon_target) and summon_target.hp > 0
	var can_target_hero := not field.hero.vanished()
	var victim: Vector2 = summon_target.position if attacking_spirit else field.hero.position
	var gap: Vector2 = (victim-position)/field.projection
	var distance := gap.length()
	var reach := BOSS_REACH if boss else 145.0
	if windup > 0 and needs_boss_target():
		windup = 0.0
		lock_target(null)
		cooldown = TIMING.post_slam_attack_cooldown
		return 0
	if boss:
		if charging>0:
			charging = maxf(0,charging-dt)
			_redraw_cast()
			if charging==0:
				recovery = TIMING.slam_recovery_duration
				cooldown = TIMING.post_slam_attack_cooldown
				slam_cd = TIMING.slam_cooldown
				if signature and signature.landing != signature.origin and move_factor() > 0.0:
					var clearance := (field.hero.position - signature.landing) / field.projection
					if clearance.length() >= Ground.BOSS:
						position = signature.landing
						facing = 1 if mark.x < position.x else -1
						layers.reset(position, facing)
				var damage := cast_damage_at(field.hero.position) if can_target_hero else 0
				if damage > 0:
					hit_curse_weight = boss_domain.rules.curse if boss_domain else 1.0
					return roundi(damage * power)
			return 0
		if recovery>0:
			recovery = maxf(0,recovery-dt)
			_redraw_cast()
			return 0
		if _can_open_domain():
			boss_domain.open(position, field.hero.position)
			windup = 0.0
			lock_target(null)
			facing = 1 if field.hero.position.x < position.x else -1
			return _hold_domain(0.0)
	if windup>0:
		if _targets_summon and not attacking_spirit:
			windup = 0
			_targets_summon = false
			return 0
		if absf(gap.x)>1: facing = 1 if gap.x<0 else -1
		windup = maxf(0, windup - dt)
		if windup>0: return 0
		attack_time = TIMING.attack_pose_duration
		cooldown = TIMING.boss_attack_cooldown if boss else TIMING.curse_attack_cooldown
		var spirit := summon_target if _targets_summon else null
		_targets_summon = false
		if distance>=reach+36 or (not boss and absf(gap.y)>=95): return 0
		var amount := roundi((14 if boss else 4+kind+int(elite)*2) * power)
		if spirit:
			spirit.take_hit(amount)
			return 0
		return amount if can_target_hero else 0
	if attack_time>0 or (flash>0 and not boss): return 0
	var engaged: bool = distance<(495 if boss else 362) and (victim-home).length()<615
	if layers and engaged and distance > SLAM_REACH and distance <= BLINK_REACH \
			and not attacking_spirit and can_target_hero and cooldown <= 0.0 and blink_cd <= 0.0 and move_factor() > 0.0:
		_begin_blink(victim)
		return 0
	var can_cast := boss and engaged and distance <= cast_reach() and slam_cd <= 0.0 and cooldown <= 0.0
	if can_cast and (not layers or distance > CLOSE_IN_REACH or _follow_up) and (attacking_spirit or can_target_hero):
		begin_cast(victim, attacking_spirit)
		return 0
	if layers and engaged:
		var side := 1 if gap.x > 0.0 else -1
		# Hounds keep their distance from the boss as it moves, even within fist reach.
		if (not attacking_spirit and absf(gap.x) > PUNCH_DISTANCE) or not _can_contact(gap, side, false):
			_approach_duel(dt, victim, gap)
		elif attacking_spirit or can_target_hero:
			facing = -side
			if cooldown <= 0.0:
				_targets_summon = attacking_spirit
				windup = PUNCH_WINDUP
		return 0
	if engaged and distance<reach and absf(gap.y)<60:
		if absf(gap.x)>1: facing = 1 if gap.x<0 else -1
		if cooldown<=0 and (attacking_spirit or can_target_hero):
			_targets_summon = attacking_spirit
			windup = TIMING.boss_windup if boss else TIMING.curse_windup
		return 0
	if engaged:
		returning = true
		patrol_wait = 0.0
		_walk_to(dt, _approach_point(victim), 115.0 if boss else 103.0)
	else:
		patrol(dt)
	return 0

func _approach_duel(dt: float, victim: Vector2, gap: Vector2) -> void:
	returning = true
	patrol_wait = 0.0
	var goal := _approach_point(victim)
	# Step around the feet first when approaching from above or below.
	if absf(gap.x) < Ground.BOSS:
		goal.y = position.y
		if absf(field.constrain(goal).x - victim.x) < Ground.BOSS:
			goal.x = 2.0 * victim.x - goal.x
	_walk_to(dt, goal, DUEL_SPEED)

func begin_cast(victim: Vector2, attacking_spirit := false) -> void:
	_follow_up = false
	_targets_summon = attacking_spirit
	facing = 1 if victim.x < position.x else -1
	mark = cast_mark(victim)
	if signature: signature.aim(position, mark, field)
	charging = TIMING.slam_charge_duration
	_redraw_cast()

func cast_reach() -> float:
	return Signature.RANGE[signature.who] if signature else SLAM_REACH

func cast_mark(victim: Vector2) -> Vector2:
	return victim

func cast_damage_at(point: Vector2) -> int:
	if signature: return signature.damage_at(point)
	return SLAM_DAMAGE if ((point - mark) / field.projection).length() <= SLAM_RADIUS else 0

func _can_open_domain() -> bool:
	if not boss_domain or not boss_domain.ready(hp, max_hp) or attack_time > 0.0 or field.hero.vanished(): return false
	var at: Vector2 = field.hero.position
	return ((at - position) / field.projection).length() < DOMAIN_SIGHT and (at - home).length() < 615.0

# The boss stands still for the whole phase. A stun does not close it.
func _hold_domain(dt: float) -> int:
	moving = false
	_domain_ticked = true
	var before := boss_domain.phase
	var cuts := boss_domain.advance(dt)
	if before == Domain.Phase.WINDUP and boss_domain.phase != before and boss_domain.rules.get("blink", false): _swap_sides()
	_redraw_cast()
	if not boss_domain.running:
		cooldown = TIMING.post_slam_attack_cooldown
		slam_cd = TIMING.slam_cooldown
	if cuts == 0 or field.hero.vanished(): return 0
	hit_curse_weight = boss_domain.rules.curse
	return roundi(cuts * boss_domain.rules.damage * power)

# Land opposite the marked target when Todo claps.
func _swap_sides() -> void:
	var center := boss_domain.center
	var side := 1.0 if position.x <= center.x else -1.0
	var goal := field.constrain(center + Vector2(side * 150.0, 0))
	if absf(goal.x - center.x) < 100.0: goal = field.constrain(center - Vector2(side * 150.0, 0))
	position = goal
	facing = 1 if center.x < position.x else -1
	if layers: layers.reset(position, facing)

func patrol(dt: float) -> void:
	if hp <= 0 or charging > 0 or recovery > 0 or windup > 0 or attack_time > 0: return
	moving = false
	var goal: Vector2
	var speed := DUEL_SPEED if layers else (115.0 if boss else 103.0)
	if returning:
		goal = home
		if position.distance_to(home) <= 2:
			returning = false
	else:
		if patrol_wait > 0:
			patrol_wait = maxf(0.0, patrol_wait - dt)
			return
		var span := 190.0 if layers else (75.0 if boss else 90.0 + fmod(home.x, 46.0))
		goal = field.constrain(home + Vector2(patrol_side * span, 0))
		if not layers: speed = [55.0, 46.0, 38.0][kind]
		if position.distance_to(goal) <= 2:
			patrol_side = -patrol_side
			patrol_wait = 0.45 + fmod(home.y * 0.01, 0.45)
			return
	_walk_to(dt, goal, speed)

func _walk_to(dt: float, goal: Vector2, speed: float) -> void:
	speed *= move_factor()
	if speed == 0.0: return
	var step: Vector2 = (goal-position)/field.projection
	if step.length_squared() <= 4: return
	var next := field.constrain(position + step.limit_length(dt * speed) * field.projection)
	next = Ground.stop_before(position,next,field.hero.position,field.projection,Ground.BOSS if boss else Ground.MOB)
	var travel := (next - position) / field.projection
	if travel.is_zero_approx(): return
	moving = true
	stride = fmod(stride + travel.length() * STEP_RATE[kind] / (115.0 if boss else 103.0), 1.0)
	if absf(step.x) > 2: facing = 1 if step.x < 0 else -1
	position = next

func _redraw_cast() -> void:
	ground_fx.queue_redraw()
	if strike_fx: strike_fx.queue_redraw()

func _paint_cast(canvas: BossFX) -> void:
	if hp <= 0: return
	if boss_domain and boss_domain.running:
		if canvas == ground_fx: DomainBackdrop.paint(canvas, boss_domain)
		canvas.domain(layers, boss_domain, field.hero.position - position, field.projection)
	elif _is_in_combo():
		if not is_blinking or blink_phase() >= 1.0:
			canvas.melee(layers, attack_phase(), is_kicking, _melee_hit, is_blinking)
	elif signature and (charging > 0 or recovery > 0):
		canvas.signature_skill(layers, signature, position, attack_phase())
	elif charging > 0 or recovery > 0:
		canvas.skill(layers, mark - position, field.projection, SLAM_RADIUS, attack_phase())

func draw_slam() -> void:
	if hp <= 0: return
	if is_blinking:
		BlinkFX.draw(ground_fx, blink_origin - position, blink_landing - position, field.projection, layers.who, blink_phase())
		_paint_cast(ground_fx)
		return
	if signature and (charging > 0 or recovery > 0):
		signature.draw_ground(ground_fx, position, attack_phase())
		_paint_cast(ground_fx)
		return
	var center := mark - position
	if charging > 0:
		var tint: Color = BossFX.COLORS[layers.who][0] if layers else Color("ff8839")
		Effects.draw_aim(ground_fx, Vector2.ZERO, center, attack_phase(), tint)
		return
	if layers:
		_paint_cast(ground_fx)
		return
	if recovery <= 0: return
	var t := 1.0 - recovery / TIMING.slam_recovery_duration
	ground_fx.draw_set_transform(center, 0.0, field.projection)
	Effects.wave(ground_fx, SLAM_RADIUS * sqrt(t), t)
	ground_fx.draw_set_transform(center)
	Effects.impact(ground_fx, Vector2(0, -36), t, SLAM_RADIUS * 0.68)

func animate(dt: float, on_screen := true) -> void:
	if hp <= 0:
		# A dungeon that runs out of time dismisses the boss without a last blow.
		_cancel_duel()
		return
	clock += dt
	# The fight paused after a revival. Do not resume the cuts without a new warning.
	if not _domain_ticked: _cancel_domain()
	_domain_ticked = false
	if layers:
		if _is_in_combo() and field.hero.is_respawning(): _end_combo()
		layers.advance(dt, self, on_screen)
	else:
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

# 0..1 prepares the strike, 1 is contact and 2 ends the follow-through.
func attack_phase() -> float:
	if charging > 0: return 1.0 - charging / TIMING.slam_charge_duration
	if recovery > 0: return 2.0 - recovery / TIMING.slam_recovery_duration
	if windup > 0:
		if layers: return maxf(0.0, 1.0 - windup / (KICK_WINDUP if is_kicking else PUNCH_WINDUP))
		return 1.0 - windup / (TIMING.boss_windup if boss else TIMING.curse_windup)
	if attack_time > 0: return 2.0 - attack_time / TIMING.attack_pose_duration
	return -1.0

func _skin_frame() -> int:
	var phase := attack_phase()
	if phase >= 1.5: return SKIN_START + 5
	if phase >= 0.85: return SKIN_START + 4
	if phase >= 0.0: return SKIN_START + 3
	if not moving: return SKIN_START
	return SKIN_START + [0, 1, 0, 2][int(stride * 4) % 4]

func animation_frame() -> int:
	if skin: return _skin_frame()
	var phase := attack_phase()
	if charging > 0 and not shrine_boss:
		if phase < 0.20: return SLAM_START
		if phase < 0.34: return SLAM_START + 1
		if phase < 0.48: return SLAM_START + 2
		if phase < 0.80: return SLAM_START + 3
		return SLAM_START + (4 if phase < 0.91 else 5)
	if recovery > 0 and not shrine_boss:
		return SLAM_START + (6 if phase < 1.5 else 7)
	if phase >= 0:
		var start := STRIKE_START + kind * 4
		if phase < 0.22: return start
		if phase < 0.71: return kind * 3 + 1
		if phase < 0.88: return start + 1
		if phase < 1.0: return start + 2
		if phase < 1.49: return kind * 3 + 2
		return start + 3
	if moving: return MOTION_START + kind * STRIDE_FRAMES + int(stride * STRIDE_FRAMES)
	return kind * 3

func draw_frame(id: int, tint: Color) -> void:
	if id >= SKIN_START:
		draw_atlas(skin, id - SKIN_START, tint)
		return
	var factor := 1.85 if shrine_boss else 1.0
	if id < MOTION_START:
		draw_atlas(POSE_ATLAS, id, tint, factor)
	elif id >= STRIKE_START:
		draw_atlas(STRIKE_ATLAS, id - STRIKE_START, tint, factor)
	elif id >= SLAM_START:
		var source: int = SLAM_ORDER[id - SLAM_START]
		draw_atlas(MOTION_ATLAS if source % 2 == 0 else STEP_ATLAS, 12 + (source >> 1), tint)
	else:
		var step := (id - MOTION_START) % STRIDE_FRAMES
		var source: int = STEP_ORDER[kind][step]
		draw_atlas(MOTION_ATLAS if source % 2 == 0 else STEP_ATLAS, kind * 4 + (source >> 1), tint, factor, step)

func _sample_stride(track: Array) -> Vector2:
	var phase := fposmod(stride * STRIDE_FRAMES - 0.5, STRIDE_FRAMES)
	var i := int(phase)
	var point: Vector2 = track[i]
	return point.cubic_interpolate(track[(i + 1) % STRIDE_FRAMES], track[i - 1], track[(i + 2) % STRIDE_FRAMES], phase - i)

func draw_atlas(atlas: Atlas, id: int, tint: Color, factor := 1.0, step := -1) -> void:
	var src := Rect2(atlas.frame_rects[id])
	var dest := atlas.frame_destination(id, Vector2.ZERO, factor)
	var head := Vector2.ZERO
	var paw := Vector2.ZERO
	if step >= 0:
		var size := atlas.frame_scale(id) * factor
		head = (_sample_stride(EYES[kind]) - EYES[kind][step]) * size
		if kind == Spawn.Kind.FOREST_BOSS:
			paw = (_sample_stride(KNUCKLES) - KNUCKLES[step]) * size
	motion.draw_pose(self, atlas.texture, src, dest, tint, head, paw)

func draw_body(tint: Color) -> void:
	if layers:
		layers.modulate = tint
		return
	motion.apply(self, facing)
	if motion.blend < 1.0:
		draw_frame(motion.previous, motion.tint(tint, true))
	draw_frame(motion.frame if motion.frame >= 0 else animation_frame(), motion.tint(tint, false))

func _draw() -> void:
	if layers: layers.visible = hp > 0
	if hp <= 0:
		# Dungeon dismissal can pause combat before another animation tick.
		if boss: _redraw_cast()
		return
	var radius := 138.0 if boss else 68.0
	draw_contact(radius, layers.position if layers else Vector2.ZERO)
	var tint := Color(1.7,0.6,0.6) if flash>0 else Color.WHITE
	if shrine_boss and not skin and flash <= 0: tint = Color(1.3,0.85,0.78)
	draw_body(tint)
	draw_set_transform(Vector2.ZERO)
	var y: float = -355 if shrine_boss and not skin else (boss_meter_y if boss else [-184,-191][kind])
	var accent := Color("f64781") if boss else Color("ee5444")
	draw_meter(radius, y, float(hp) / max_hp, Color("ffa435") if elite else accent, boss or elite)
	var label := "BOSS • " + boss_name if boss else ("TINH ANH" if elite else "")
	draw_name(field.font, y, label)
	if layers and charging > 0.0:
		draw_name(field.font, y - 58.0, Signature.NAMES[layers.who], field.minimap_bounds.call())
	if selected: draw_target_arrow(y - (48 if boss else 38))
