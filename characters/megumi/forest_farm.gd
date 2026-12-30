extends "res://characters/megumi/practice.gd"

# Megumi as the player's fighter. The stage makes a new one in every zone and
# carries the cooldowns over.
const AREA_SLOTS := [2, 3, RITUAL, ELEPHANT]
const Curse := preload("res://characters/enemies/forest_curse.gd")
const RANGE := 650.0
const MELEE := 180.0
# The domain keeps its own numbers. It is not a skill of the bar, so it has no rank and no mastery.
# Its cooldown is one more entry after the skills in the array that every zone shares.
const DOMAIN := RITUAL + 1
const RABBIT := 7
const ELEPHANT := 8
# Slots of the skill bar that hold another skill than the same number here.
const BAR_CODES: Dictionary[int, int] = {5: RABBIT, 6: ELEPHANT, 7: RITUAL, 8: DOMAIN}
const RABBIT_TIME := 0.70
const RABBIT_IMPACT := 0.30
const RABBIT_RADIUS := 320.0
const RABBIT_SLOW := 0.30
const RABBIT_SLOW_SECONDS := 3.0
const RABBIT_DODGE := 0.30
const ELEPHANT_RADIUS := 260.0
const ELEPHANT_TARGETS := 6
const ELEPHANT_TIME := 1.05
const ELEPHANT_IMPACT := 0.60
const ELEPHANT_PUSH := 110.0
const PUSH_SECONDS := 0.22
const DOMAIN_RADIUS := 420.0
const DOMAIN_DURATION := 12.0
const DOMAIN_COOLDOWN := 180.0
const DOMAIN_COST := 50
const DOMAIN_SEAL := 1.2
const DOMAIN_BEATS := [1.0, 3.0, 5.0, 7.0, 9.0, 11.0]
const DOMAIN_DAMAGE := 130
# The most one beat takes from the full health of a boss and of anyone else.
const DOMAIN_BOSS_SHARE := 0.02
const DOMAIN_MOB_SHARE := 0.5
const DOMAIN_CROWD := 5
# The seal reuses the ritual pose, held between these two parts of it.
const SEAL_DRAW := 0.18
const SEAL_RELEASE := 0.22
var stage: CampusGame
var recovering := false
# The skill behind the blow being dealt, or -1.
var striking := -1
var ritual_unlocked: bool:
	get: return stage.progress.forest_complete
var _punches := 0
var _practised := false
var domain_center := Vector2.ZERO
# Zero until the seal is done.
var domain_left := 0.0
var domain_cooldown: float:
	get: return cooldowns[DOMAIN]
	set(value): cooldowns[DOMAIN] = value
# For the effects: 0..1 while the hands form the seal, and seconds since the last beat.
var domain_seal: float:
	get: return clampf(_seal_age / DOMAIN_SEAL, 0.0, 1.0) if action == DOMAIN else 0.0
var domain_pulse_age := INF
var _seal_age := 0.0
var _beat := 0

func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	stage = get_parent()
	hit_fx = stage.hit_fx
	bounds = stage.yard
	if stage.zone.walk_y != Vector2.ZERO:
		bounds.position.y = stage.zone.walk_y.x
		bounds.end.y = stage.zone.walk_y.y
	black.limit = stage.constrain
	white.limit = stage.constrain
	mahoraga.limit = stage.constrain
	summons.limit = stage.constrain
	posts.assign(stage.targets)
	focus = stage.auto_combat.focus
	cooldowns = stage.spirit_delays
	buff = stage.spirit_buff
	cooldowns.resize(ELEPHANT + 1)
	costs.resize(cooldowns.size())
	delays.resize(cooldowns.size())
	delays[4] = stage.combat.cooldown_duration(4, stage.progress)
	stage.combat.cancel_skills()
	setup_combat_visuals()
	preload("res://characters/megumi/summon_light.gd").new().attach(stage)
	preload("res://characters/megumi/rabbit_escape.gd").new().attach(stage)
	preload("res://characters/megumi/max_elephant.gd").new().attach(stage)
	for i in 2:
		spirits[i].rest = stage.hound_rest[i]
	totality_unlocked = stage.progress.story.completed(stage.Story.EISHU)
	enter()

# Follow the hero after they were placed somewhere else.
func enter() -> void:
	sync_player()
	facing = stage.movement.facing
	update_actor()

# Spirits return to the shadow. Those that were already resting keep their wait.
func fall() -> void:
	end_domain()
	stage.combat.cancel_skills()
	for spirit in spirits:
		var rest := spirit.rest
		spirit.reset()
		spirit.rest = rest
	black.stop()
	white.stop()
	summons.clear()
	nue.hide()
	mahoraga.hide()
	ritual_left = 0
	recovery_left = 0
	group_seconds = 0
	pursuit = 0
	action = -1
	queued_slots.clear()
	approaching = false
	moving = false
	pose.reset()
	pose.recoil(1.0, true)
	flames.hide()
	flames.front.hide()
	actor.material = null
	actor.modulate = Color(0.72, 0.86, 1.0, 0.8)
	actor.rotation = -facing * PI * 0.46
	actor.position = player - Vector2(0, 30)
	queue_redraw()

func stand() -> void:
	actor.rotation = 0
	actor.modulate = Color.WHITE
	pose.reset()
	enter()

func pursue_target(curse: Curse, dt: float) -> int:
	if curse.hp <= 0:
		return 0
	var should_retarget := curse.needs_boss_target()
	if should_retarget or (curse.windup <= 0 and curse.charging <= 0):
		var chosen: Curse.Summon
		var nearest := INF if stage.hero.vanished() else ((stage.hero.position-curse.position)/stage.PROJECT).length_squared()
		for spirit in spirits:
			if spirit.hp <= 0 or spirit.position.distance_to(curse.home) >= 615:
				continue
			var gap := ((spirit.position-curse.position)/stage.PROJECT).length_squared()
			if gap < nearest:
				nearest = gap
				chosen = spirit
		curse.lock_target(chosen)
	var slamming := curse.charging > 0
	var inflicted := curse.pursue(dt)
	if slamming and curse.recovery > 0:
		for spirit in spirits:
			if spirit.hp > 0 and ((spirit.position-curse.mark)/stage.PROJECT).length() <= curse.SLAM_RADIUS:
				spirit.take_hit(roundi(curse.SLAM_DAMAGE * curse.power))
	return inflicted

func sync_player() -> void:
	owner_hp = stage.max_life
	player = stage.hero.position
	energy = stage.energy
	attack_speed = stage.progress.stat("attack_speed")
	delays[0] = PUNCH_DELAY / attack_speed
	for slot: int in [1, 2, 3, 4, RABBIT, ELEPHANT]:
		costs[slot] = stage.combat.energy_cost(profile_slot(slot), stage.progress)
	for slot: int in [RABBIT, ELEPHANT]:
		delays[slot] = stage.combat.cooldown_duration(profile_slot(slot), stage.progress)
	var dogs := stage.progress.branch("divine_dogs")
	hunt_radius = RANGE * 2.0 if dogs.get("separate_targets", false) else (0.0 if dogs.get("focus", false) else SummonMotion.TOAD_RADIUS)
	var toad := stage.progress.branch("toad")
	summons.toad_radius = SummonMotion.TOAD_RADIUS * float(toad.get("radius_scale", 1.0))
	summons.bind_seconds = SummonMotion.BIND * float(toad.get("bind_scale", 1.0))
	lightning_radius = LIGHTNING_RADIUS * float(stage.progress.branch("nue").get("radius_scale", 1.0))

func cooldown_share(slot: int) -> float:
	return stage.combat.cooldown_duration(slot, stage.progress) / profile.cooldowns[slot]

func return_delay(index: int) -> float:
	return RETURN_DELAY[index] * (cooldown_share([1,1,2,3][index]) if index < 4 else 1.0)

# Where the shared rules keep a skill of this number.
func profile_slot(slot: int) -> int:
	return BAR_CODES.find_key(slot) if slot in [RABBIT, ELEPHANT] else slot

func skill_id(slot: int) -> String:
	return String(profile.skill_slots[profile_slot(slot)])

func title(slot: int) -> String:
	return stage.progress.lessons.book[skill_id(slot)].title if slot in [RABBIT, ELEPHANT] else super(slot)

func impact_of(slot: int) -> float:
	match slot:
		RABBIT: return RABBIT_IMPACT
		ELEPHANT: return ELEPHANT_IMPACT
	return super(slot)

func time_of(slot: int) -> float:
	match slot:
		RABBIT: return RABBIT_TIME
		ELEPHANT: return ELEPHANT_TIME
	return super(slot)

func needs_target(slot: int) -> bool:
	return slot != RABBIT and super(slot)

func can_use(slot: int) -> bool:
	if slot == RITUAL: return ritual_unlocked
	return slot == 0 or stage.progress.lessons.is_learned(skill_id(slot))

func damage(base: int) -> int:
	return maxi(1, roundi(base * _multiplier(0) * stage.progress.stat("physical_attack") / stage.progress.BUILDS.base["first_rating"] * stage.progress.damage_scale))

# Everything except critical hits, for choosing the next skill.
func expected(mob: Post, base: int, slot: int) -> int:
	var amount := base * (stage.progress.lessons.basic_damage() if slot == 0 else 1.0)
	return stage.combat.outgoing(amount, _curse_weight(slot), _multiplier(slot, mob), mob, stage.progress)

func _curse_weight(slot: int) -> float:
	return stage.progress.class_stat("skill_curse" if slot > 0 else "basic_curse", 0.0)

func _multiplier(slot: int, mob: Post = null) -> float:
	var progress := stage.progress
	var result := 0.75 if recovery_left > 0 else 1.0
	if slot in [1,2,3,ELEPHANT]: result *= 1.0 + progress.lessons.power(skill_id(slot)) / 100.0
	if buff > 0.0:
		var bonus: float = progress.branch("energy_buff").get("summon_damage" if slot > 0 else "self_damage", 0.0)
		result *= profile.buff_multiplier + progress.lessons.power("energy_buff") / 100.0 + bonus
	if slot > 0 and mob and mob.level > 0 and not mob.boss: result *= 1.0 + progress.class_stat("summon_mob_bonus", 0.0)
	if slot == 0 and _punches % 3 == 2: result *= 1.0 + progress.stat("combo_finisher")
	return result

func strike_post(post: Post, base: int, slot: int) -> void:
	var progress := stage.progress
	var multiplier := _multiplier(slot, post)
	var branch := progress.branch("divine_dogs") if slot == 1 else {}
	var hunting_together := spirits[0].hp > 0 and spirits[1].hp > 0
	if hunting_together and branch.get("focus" if black.prey == white.prey else "separate_targets", false):
		multiplier *= 1.0 + float(branch.bite_bonus)
	if slot == 3: multiplier *= 1.0 + float(progress.branch("nue").get("primary_bonus", 0.0))
	var near: Array[Post] = []
	if slot == 1: near = stage.combat.neighbors("divine_dogs", post, stage.targets, posts.filter(_is_spared))
	striking = slot
	stage.combat.land(post, base, _curse_weight(slot), multiplier, progress, 0.0, slot == 0)
	if slot == 1: stage.combat.spread("divine_dogs", post, near, base, _curse_weight(slot), multiplier, progress)
	striking = -1
	if slot == 0:
		_punches += 1
		return
	post.press()
	if slot == 3 and post.hp > 0:
		var bolt := progress.branch("nue")
		if bolt.has("slow"): post.apply_control(post.ControlKind.SLOW, bolt.seconds, progress.stat("control"), bolt.slow)
	# A cast counts once however many it hits. The hounds stay out, so each bite counts.
	if slot == 1 or (slot in [2,3] and not _practised):
		if slot != 1: _practised = true
		stage.skill_landed(slot)

func struck_by_lightning() -> Array[Post]:
	if not stage.progress.branch("nue").get("focus", false): return super()
	var single: Array[Post] = []
	if target and target.hp > 0: single.append(target)
	return single

func cast(slot: int) -> void:
	if slot == DOMAIN:
		_begin_seal()
		return
	if not can_use(slot): return
	if slot in [2,3,4]: delays[slot] = stage.combat.cooldown_duration(slot, stage.progress)
	var before := cooldowns[slot]
	super(slot)
	if action != slot or cooldowns[slot] <= before: return
	_practised = false
	if slot in [RABBIT, ELEPHANT]:
		cooldowns[slot] = stage.combat.begin_cooldown(profile_slot(slot), stage.progress)
		stage.combat.begin_skill(profile_slot(slot), player if slot == RABBIT else aim, skill_radius(slot))
	elif slot in [2,3]: cooldowns[slot] = stage.combat.begin_cooldown(slot, stage.progress)
	elif slot == 4 and (stage.auto_enabled or stage.combat.engaged > 0.0): stage.skill_landed(4)

func skill_radius(slot: int) -> float:
	return (RABBIT_RADIUS if slot == RABBIT else ELEPHANT_RADIUS) * (1.0 + float(stage.progress.branch(skill_id(slot)).get("radius_bonus", 0.0)))

func _reached(center: Vector2, radius: float, limit := 0) -> Array[Post]:
	return stage.combat.around(center, radius, posts, limit, stage.auto_combat.focus.spared())

func resolve_hit() -> void:
	match action:
		RABBIT: _release_rabbits()
		ELEPHANT: _drop_elephant()
		_: super()

func _release_rabbits() -> void:
	var branch := stage.progress.branch(skill_id(RABBIT))
	var points: Array[Vector2] = []
	for mob in _reached(player, skill_radius(RABBIT)):
		points.append(mob.position)
		mob.apply_control(mob.ControlKind.SLOW, RABBIT_SLOW_SECONDS, stage.progress.stat("control"), RABBIT_SLOW + float(branch.get("slow", 0.0)))
	var slot := profile_slot(RABBIT)
	stage.combat.last(slot, stage.progress.lessons.value(skill_id(RABBIT)) + float(branch.get("seconds", 0.0)), "dodge", RABBIT_DODGE)
	stage.combat.skill_struck.emit(slot, 0, player, skill_radius(RABBIT), points)
	# Practising takes an opponent.
	if not points.is_empty(): stage.skill_landed(slot)

func _drop_elephant() -> void:
	var branch := stage.progress.branch(skill_id(ELEPHANT))
	var radius := skill_radius(ELEPHANT)
	var points: Array[Vector2] = []
	for mob in _reached(aim, radius, ELEPHANT_TARGETS + int(branch.get("targets", 0))):
		if not is_instance_valid(mob) or mob.hp <= 0: continue
		points.append(mob.position)
		strike_post(mob, profile.action_damage[profile_slot(ELEPHANT) + 2], ELEPHANT)
		if not is_instance_valid(mob) or mob.hp <= 0: continue
		var way := Vector2(facing, 0) if mob.position.is_equal_approx(aim) else ((mob.position - aim) / stage.PROJECT).normalized()
		mob.shove(stage.constrain(mob.position + way * ELEPHANT_PUSH * stage.PROJECT), PUSH_SECONDS)
		if branch.has("slow"): mob.apply_control(mob.ControlKind.SLOW, branch.seconds, stage.progress.stat("control"), branch.slow)
	stage.combat.skill_struck.emit(profile_slot(ELEPHANT), 0, aim, radius, points)
	if not points.is_empty(): stage.skill_landed(profile_slot(ELEPHANT))

# Empty when the domain can open.
func domain_blocked() -> String:
	var domain := stage.progress.domain
	if not domain.unlocked: return "Chưa học " + domain.title(stage.progress)
	if stage.map_index in [0, stage.Story.JOGO]: return "Không mở được ở đây"
	if stage.encounters.active == null: return "Khu an toàn  ·  Không có mục tiêu"
	if stage.revival.waiting: return "Đang gục"
	if stage.dungeons.active and stage.dungeons.over: return "Trận đã kết thúc"
	if action == DOMAIN: return "Đang kết ấn"
	if domain_left > 0.0: return "Lãnh địa đang mở"
	if domain_cooldown > 0.0: return "Hồi chiêu  ·  %d giây" % ceili(domain_cooldown)
	if stage.energy < DOMAIN_COST: return "Chưa đủ chú lực"
	return ""

# A punch gives way. Any other skill finishes first.
func cast_domain() -> bool:
	sync_player()
	if not domain_blocked().is_empty(): return false
	if action <= 0: _begin_seal()
	elif DOMAIN not in queued_slots: queued_slots.push_front(DOMAIN)
	return true

func end_domain() -> void:
	domain_left = 0.0
	domain_pulse_age = INF
	queued_slots.erase(DOMAIN)
	if action == DOMAIN: action = -1

func _begin_seal() -> void:
	# The energy may be gone if this waited for another skill.
	stage.energy = energy
	if not domain_blocked().is_empty(): return
	energy -= DOMAIN_COST
	stage.energy = energy
	domain_cooldown = DOMAIN_COOLDOWN
	domain_center = player
	action = DOMAIN
	cast_age = 0.0
	_seal_age = 0.0
	approaching = false
	stage.destination = Vector2.INF
	pose.begin_cast(DOMAIN, elapsed)

func advance_attacks(dt: float, casting_toad: bool) -> void:
	if action == DOMAIN:
		_seal_age += dt
		cast_age = maxf(minf(_seal_age, SEAL_DRAW), _seal_age - DOMAIN_SEAL + SEAL_DRAW + SEAL_RELEASE)
		if _seal_age < DOMAIN_SEAL:
			update_spirits(dt)
			return
		action = -1
		domain_left = DOMAIN_DURATION
		_beat = 0
		_advance_domain(_seal_age - DOMAIN_SEAL)
	else:
		if action == ELEPHANT and cast_age < ELEPHANT_IMPACT:
			# The elephant falls on wherever the target is by then.
			if target.hp <= 0:
				var next := nearest_post(aim)
				if next: target = next
			aim = target.position
		_advance_domain(dt)
	var falling := action == ELEPHANT
	super(dt, casting_toad)
	if falling and action != ELEPHANT: stage.combat.end_skill(profile_slot(ELEPHANT))

func _advance_domain(dt: float) -> void:
	if domain_left <= 0.0: return
	domain_left -= dt
	domain_pulse_age += dt
	var age := DOMAIN_DURATION - domain_left
	while _beat < DOMAIN_BEATS.size() and age >= DOMAIN_BEATS[_beat]:
		domain_pulse_age = age - DOMAIN_BEATS[_beat]
		_beat += 1
		_strike_domain()
	if domain_left <= 0.0: end_domain()

func _in_domain(mob: Post, center: Vector2) -> bool:
	return mob.hp > 0 and mob.level > 0 and not _is_spared(mob) and ((mob.position - center) / stage.PROJECT).length() <= DOMAIN_RADIUS

func _strike_domain() -> void:
	var progress := stage.progress
	# Pick everyone first, because a kill can bring new enemies onto the field.
	for mob in posts.filter(_in_domain.bind(domain_center)):
		stage.combat.engaged = progress.class_stat("chain_window", 2.0)
		var limit := maxi(1, floori(mob.max_hp * (DOMAIN_BOSS_SHARE if mob.boss else DOMAIN_MOB_SHARE)))
		var amount := stage.combat.outgoing(DOMAIN_DAMAGE, _curse_weight(DOMAIN), 1.0, mob, progress)
		# Like reflected damage, a beat is not a blow and must not heal.
		stage.reflecting = true
		mob.take_hit(mini(amount, limit))
		stage.reflecting = false

func _wants_domain() -> bool:
	if not domain_blocked().is_empty(): return false
	var inside := posts.filter(_in_domain.bind(player))
	return inside.size() >= DOMAIN_CROWD or inside.any(func(mob: Post) -> bool: return mob.boss)

# Auto leaves the optional world boss alone until the player picks it.
func _is_spared(mob: Post) -> bool:
	return mob == focus.manual_only and not (focus.manual and mob.selected)

func in_pack_range(mob: Post) -> bool:
	if _is_spared(mob): return false
	return stage.auto_combat.contains(mob.position) and player.distance_to(mob.position) <= RANGE

func nearest_post(origin: Vector2) -> Post:
	var best: Post
	var distance := INF
	for mob in posts:
		if mob.hp <= 0 or not in_pack_range(mob): continue
		var gap := ((origin-mob.position)/stage.PROJECT).length_squared()
		if gap < distance:
			best = mob
			distance = gap
	return best

func request(slot: int) -> void:
	sync_player()
	if not can_use(slot):
		stage.hud.shop.notify_player("Hoàn thành Rừng trúc để mở Ma Hư La" if slot == RITUAL \
			else "Chưa học %s  ·  Mở bảng Kỹ năng" % title(slot))
		return
	if needs_target(slot) and focus.index >= 0 and player.distance_to(posts[focus.index].position) > RANGE:
		stage.hud.shop.notify_player("Mục tiêu ngoài tầm")
		return
	if needs_target(slot) and focus.index < 0 and not nearest_post(player):
		stage.hud.shop.notify_player("Không có mục tiêu trong tầm")
		return
	cast(slot)
	if action >= 0 or approaching:
		stage.destination = Vector2.INF
	stage.energy = energy

func avoid_boss() -> bool:
	if focus.manual or posts.is_empty() or not posts.back() is Curse or not posts.back().boss:
		return false
	if stage.life*100 <= stage.max_life*48:
		recovering = true
	elif stage.life*100 >= stage.max_life*82:
		recovering = false
	if not recovering:
		return false
	var boss := posts.back() as Curse
	if boss.hp > 0 and ((player-boss.position)/stage.PROJECT).length() < 500:
		var escape := boss.home-Vector2(730,0)
		if stage.auto_combat.contains(escape):
			stage.destination = escape
			return true
	if focus.index >= 0 and posts[focus.index].boss:
		var best := -1
		var distance := INF
		for i in posts.size():
			var mob := posts[i]
			if mob.hp <= 0 or mob.boss or not stage.auto_combat.contains(mob.position):
				continue
			if mob.position.distance_to(boss.home) < 620:
				continue
			var gap := ((player-mob.position)/stage.PROJECT).length()
			if gap < distance:
				distance = gap
				best = i
		if best >= 0:
			stage.auto_combat.select_target(best,posts)
	return false

func plan(mob: Post) -> int:
	var gap := player.distance_to(mob.position)
	if gap > RANGE:
		return -1
	var crowd := 0
	for other in posts:
		if other.hp > 0 and stage.auto_combat.contains(other.position) and other.position.distance_to(mob.position) <= summons.toad_radius:
			crowd += 1
	# Finish the current bind before switching targets or spending CE on another summon.
	if summons.bound_count > 0 and (summons.is_bound(mob) or mob.position.distance_to(group_center) <= lightning_radius):
		if can_use(3) and cooldowns[3] <= 0 and energy >= costs[3]:
			return 3
	if mob.hp <= expected(mob, 10, 0) and gap <= MELEE:
		return 0
	if mob.boss and can_use(RITUAL) and mob.hp > expected(mob, 60, RITUAL) and cooldowns[5] <= 0 and energy >= costs[5]:
		return 5
	var pair_cost := costs[2]+costs[3]
	var call_pack := can_use(1) and can_call_pack() and cooldowns[1] <= 0
	var reserve := pair_cost+(costs[1] if call_pack else 0)
	if can_use(4) and cooldowns[4] <= 0 and energy >= reserve+costs[4]:
		return 4
	var gather := can_use(2) and can_use(3) and crowd > 1 and cooldowns[2] <= 0 and cooldowns[3] <= 0.4
	if gather and energy >= pair_cost and (energy < reserve or not call_pack):
		return 2
	if call_pack and energy >= costs[1] and mob.hp > expected(mob, 10, 0):
		return 1
	if gather and energy >= pair_cost:
		return 2
	if can_use(ELEPHANT) and cooldowns[ELEPHANT] <= 0 and energy >= reserve+costs[ELEPHANT] and (mob.boss or crowd > 1):
		return ELEPHANT
	if can_use(RABBIT) and cooldowns[RABBIT] <= 0 and energy >= reserve+costs[RABBIT] and stage.combat.engaged > 0.0 \
		and stage.life * 10 < stage.max_life * 8 and _reached(player, RABBIT_RADIUS).size() > 1:
		return RABBIT
	if can_use(3) and cooldowns[3] <= 0 and energy >= costs[3] and (has_mark() or mob.boss or crowd > 1 or mob.hp <= expected(mob, 16, 3)):
		return 3
	return 0 if gap <= MELEE else -1

func approach(mob: Post) -> void:
	var offset := mob.position.direction_to(player)*148
	stage.destination = stage.constrain(mob.position+offset)

func dodge_slam() -> bool:
	for enemy in posts:
		if not enemy.boss or enemy.hp <= 0 or not enemy is Curse:
			continue
		var boss := enemy as Curse
		if boss.charging <= 0:
			continue
		var offset := (player-boss.mark)/stage.PROJECT
		if offset.length() > boss.SLAM_RADIUS+16:
			stage.destination = Vector2.INF
			return true
		var away := offset.normalized() if offset.length() > 1 else boss.position.direction_to(player)
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		for i in 4:
			var point := boss.mark+away.rotated(i*PI/2)*200*stage.PROJECT
			if bounds.has_point(point) and stage.auto_combat.contains(point):
				stage.destination = point
				return true
	return false

func automate() -> void:
	if dodge_slam():
		return
	if avoid_boss():
		return
	if _wants_domain():
		cast(DOMAIN)
		return
	var mob := posts[focus.index] if focus.index >= 0 else null
	var pickup := stage.auto_pickup()
	if pickup.is_finite() and (not mob or player.distance_to(mob.position) > 230) and summons.bound_count == 0:
		stage.destination = pickup
		return
	if not mob:
		stage.destination = Vector2.INF
		return
	if pack_active and in_pack_range(mob):
		focus_pack(mob)
	var slot := plan(mob)
	if slot < 0:
		approach(mob)
	else:
		stage.destination = Vector2.INF
		cast(slot)

func advance(dt: float, axis: Vector2, attack_pressed := false) -> void:
	sync_player()
	var casting_toad := advance_timers(dt)
	if axis != Vector2.ZERO:
		approaching = false
		stage.destination = Vector2.INF
	if action < 0:
		if stage.auto_enabled:
			automate()
		elif approaching:
			if target.hp <= 0 or player.distance_to(target.position) <= MELEE:
				stage.destination = Vector2.INF
				cast(0)
			if approaching: approach(target)
		elif attack_pressed:
			cast(0)
			# Held Space clears the previous approach before each movement tick.
			if approaching: approach(target)
	# Auto can begin a cast after this frame's restraint update.
	advance_attacks(dt,casting_toad)
	stage.energy = energy
	var old := player
	if action < 0:
		# Attacks turn Megumi toward the target without telling the movement code.
		stage.movement.facing = facing
		stage.movement.advance(dt,stage.hero,old,axis,not stage.npcs.is_empty(),stage.live_targets,focus.index,stage.move_bonus())
		stage.hero.position = stage.auto_combat.limit_position(stage.hero.position)
		if stage.zone.walk_y != Vector2.ZERO:
			stage.hero.position = stage.constrain(stage.hero.position)
	player = stage.hero.position
	moving = old != player
	if moving or (action < 0 and axis != Vector2.ZERO):
		facing = stage.movement.facing
	actor.modulate = Color(1.5,0.55,0.55) if stage.hurt > 0.40 else Color.WHITE
	# Undo projection once. Practice already supplies world distance.
	update_actor(dt, (player - old) / stage.PROJECT)
	queue_redraw()
