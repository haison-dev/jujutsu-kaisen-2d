extends "res://characters/megumi/practice.gd"

const Curse := preload("res://world/forest_curse.gd")
const RANGE := 650.0
const MELEE := 180.0
var stage: CampusGame
var recovering := false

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
	cooldowns = stage.forest_delays
	cooldowns.resize(NAMES.size())
	setup_combat_visuals()
	for i in 2:
		spirits[i].rest = stage.hound_rest[i]
	totality_unlocked = stage.progress.story.current.area == stage.Story.JOGO
	sync_player()
	update_actor()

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
				spirit.take_hit(curse.SLAM_DAMAGE)
	return inflicted

func sync_player() -> void:
	owner_hp = stage.max_life
	player = stage.hero.position
	energy = stage.energy
	attack_bonus = stage.progress.combat_bonus("attack")

func in_pack_range(mob: Post) -> bool:
	return stage.auto_combat.contains(mob.position) and player.distance_to(mob.position) <= RANGE

func nearest_post(origin: Vector2) -> Post:
	var best: Post
	var distance := INF
	for mob in posts:
		if mob.hp <= 0 or not stage.auto_combat.contains(mob.position):
			continue
		var gap := ((origin-mob.position)/stage.PROJECT).length_squared()
		if gap < distance and player.distance_to(mob.position) <= RANGE:
			best = mob
			distance = gap
	return best

func request(slot: int) -> void:
	sync_player()
	if slot != 4 and focus.index >= 0 and player.distance_to(posts[focus.index].position) > RANGE:
		stage.hud.shop.notify_player("Mục tiêu ngoài tầm")
		return
	if slot != 4 and focus.index < 0 and not nearest_post(player):
		stage.hud.shop.notify_player("Không có mục tiêu trong tầm")
		return
	cast(slot)
	if action >= 0 or approaching:
		stage.destination = Vector2.INF
	stage.energy = energy

func avoid_boss() -> bool:
	if focus.manual or not posts.back().boss:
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
		if other.hp > 0 and stage.auto_combat.contains(other.position) and other.position.distance_to(mob.position) <= SummonMotion.TOAD_RADIUS:
			crowd += 1
	# Finish the current bind before switching targets or spending CE on another summon.
	if summons.bound_count > 0 and (summons.is_bound(mob) or mob.position.distance_to(group_center) <= LIGHTNING_RADIUS):
		if cooldowns[3] <= 0 and energy >= costs[3]:
			return 3
	if mob.hp <= damage(10) and gap <= MELEE:
		return 0
	if mob.boss and mob.hp > damage(60) and cooldowns[5] <= 0 and energy >= costs[5]:
		return 5
	var pair_cost := costs[2]+costs[3]
	var call_pack := can_call_pack() and cooldowns[1] <= 0
	var reserve := pair_cost+(costs[1] if call_pack else 0)
	if cooldowns[4] <= 0 and energy >= reserve+costs[4]:
		return 4
	var gather := crowd > 1 and cooldowns[2] <= 0 and cooldowns[3] <= 0.4
	if gather and energy >= pair_cost and (energy < reserve or not call_pack):
		return 2
	if call_pack and energy >= costs[1] and mob.hp > damage(10):
		return 1
	if gather and energy >= pair_cost:
		return 2
	if cooldowns[3] <= 0 and energy >= costs[3] and (has_mark() or mob.boss or crowd > 1 or mob.hp <= damage(16)):
		return 3
	return 0 if gap <= MELEE else -1

func approach(mob: Post) -> void:
	var offset := mob.position.direction_to(player)*148
	stage.destination = stage.constrain(mob.position+offset)

func dodge_slam() -> bool:
	for enemy in posts:
		if not enemy.boss or enemy.hp <= 0:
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
		stage.movement.advance(dt,stage.hero,old,axis,false,stage.live_targets,focus.index,stage.progress.speed_bonus)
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
