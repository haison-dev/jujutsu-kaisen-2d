extends Node2D

const Dummy := preload("res://world/zones/campus/training_post.gd")
const HitFX := preload("res://characters/enemies/enemy_fx.gd")
var hit_fx: HitFX
const Post := preload("res://world/combat/combat_target.gd")
const Mahoraga := preload("res://characters/megumi/mahoraga.gd")
const SummonMotion := preload("res://characters/megumi/summon_motion.gd")
var summons := SummonMotion.new()
var mahoraga := Mahoraga.new()
const SCHOOL := preload("res://world/zones/campus/background.png")
var shadow_fx := preload("res://characters/megumi/shadow_fx.gd").new()
const Motion := preload("res://characters/megumi/motion.gd")
const NueFlight := preload("res://characters/megumi/nue_flight.gd")
var nue := NueFlight.new()
const ICONS := preload("res://characters/megumi/skills.png")
const Classes := preload("res://characters/character_classes.gd")
const CombatProfile := preload("res://world/combat/combat_profile.gd")
const CENTERS := [Vector2(269,253), Vector2(765,253), Vector2(1261,253), Vector2(269,756), Vector2(1257,756)]
const NAMES := ["Thể thuật", "Ngọc Khuyển", "Cóc", "Nue", "Chú lực", "Ma Hư La"]
const RITUAL := 5
const RITUAL_SECONDS := 15.0
const RITUAL_RADIUS := 360.0
const RECOVERY_SECONDS := 5.0
const COUNTERS := ["Chém","Chém","Lửa","Lửa","Chém"]
const GOLD := Color("ffda89")
const PUNCH_REACH := 205.0
const GATHER_OFFSETS := [Vector2(-135,72), Vector2(135,-146), Vector2(135,72)]
const LIGHTNING_RADIUS := NueFlight.RADIUS
const Life := preload("res://characters/megumi/summon_life.gd")
const RETURN_DELAY := [12.0,12.0,18.0,20.0,180.0]
var spirits: Array[Life] = [Life.new(0.60,148),Life.new(0.50,148),Life.new(0.80,115),Life.new(0.40,310),Life.new(2.5,460)]
var owner_hp := 100
const NUE_IMPACT := NueFlight.IMPACT
const CYAN := Color("73ebff")
const INK := Color("0e182bf2")
const Ground := preload("res://world/movement/ground_collision.gd")
var footing := Ground.new(Vector2(1,0.7071),Rect2(90,435,1740,430))
var bounds := Rect2(140,345,1640,505)
var attack_bonus := 0
var posts: Array[Post] = []
const PUNCH_DELAY := 0.42
var profile: CombatProfile = Classes.profile(Classes.MEGUMI)
var costs: Array[int] = [0,profile.energy_cost(1),profile.energy_cost(2),profile.energy_cost(3),profile.energy_cost(4),80]
var delays: Array[float] = [PUNCH_DELAY,profile.cooldowns[1],profile.cooldowns[2],profile.cooldowns[3],profile.cooldowns[4],180.0]
# Speed of the basic attack. Skills keep their timing.
var attack_speed := 1.0
var lightning_radius := LIGHTNING_RADIUS
# How far from the marked target the white hound may pick its own.
var hunt_radius := SummonMotion.TOAD_RADIUS
var ritual_center := Vector2.ZERO
var ritual_left := 0.0
var recovery_left := 0.0
var pulse_count := 0
var adapted: Array[String] = []
var feedback := ""
var cooldowns: Array[float] = []
var buff := 0.0
var player := Vector2(740,625)
var destination := Vector2.INF
var facing := 1.0
var energy := 100.0
var elapsed := 0.0
var moving := false
var cast_age := 0.0
var action := -1
var queued_slots: Array[int] = []
var focus := preload("res://world/combat/campus_targeting.gd").new(Vector2.ONE)
var approaching := false
var holds_group := false
var tracking := false
var debug_ranges := false
var target: Post
var aim := Vector2.ZERO
var pack_active: bool:
	get: return spirits[0].hp > 0 or spirits[1].hp > 0
const Hound := preload("res://characters/megumi/hound.gd")
var white_motion := SummonMotion.new()
var black := Hound.new(summons,false)
var white := Hound.new(white_motion,true)
var marked: Post:
	get: return black.prey
var next_prey_scan := 0.0
var totality_unlocked := false
var group_center := Vector2.ZERO
var group_seconds := 0.0
var pursuit := 0.0
var aura := ShaderMaterial.new()
var flames := preload("res://characters/figure/energy_aura.gd").new(Classes.MEGUMI)
var flow := flames.flow
var actor := Sprite2D.new()
var pose := Motion.new()
var font := SystemFont.new()
var overlay: Node2D
var message := "Thử ngay   ·   1 Đánh dấu   →   2 Gom nhóm   →   5 Nghi thức"

func _ready() -> void:
	get_window().title = "Jujutsu Kaisen • Megumi Fushiguro • Sân tập"
	font.font_names = PackedStringArray(["Tahoma","Segoe UI","Arial"])
	font.font_weight = 700
	var ground := Sprite2D.new()
	ground.texture = SCHOOL
	ground.centered = false
	ground.scale = Vector2(2710,1645) / SCHOOL.get_size()
	ground.position = Vector2(-380,-208)
	ground.z_index = -3
	add_child(ground)
	hit_fx = HitFX.new()
	add_child(hit_fx)
	setup_combat_visuals()
	for i in 4:
		var post := Dummy.new()
		# Here they fall, to rehearse a group that thins out. R sets them up again.
		post.falls = true
		post.max_hp = 200
		post.hp = 200
		post.damaged.connect(hit_fx.on_damage.bind(post))
		posts.append(post)
		add_child(post)
	footing.bodies = posts
	overlay = Node2D.new()
	overlay.texture_filter = TEXTURE_FILTER_LINEAR
	overlay.z_index = 3
	overlay.draw.connect(draw_interface)
	add_child(overlay)
	reset_yard()

func setup_combat_visuals() -> void:
	setup_actor()
	var fur := ShaderMaterial.new()
	fur.shader = preload("res://characters/megumi/white_hound.gdshader")
	white_motion.material = fur
	add_child(white_motion)
	add_child(summons)
	add_child(nue)
	mahoraga.hide()
	mahoraga.z_index = 2
	add_child(mahoraga)
	for i in spirits.size():
		spirits[i].withdrawn.connect(withdraw.bind(i))
		spirits[i].damaged.connect(hit_fx.spark)
		add_child(spirits[i])

func setup_actor() -> void:
	# Isolate the current frame so the shared aura samples only Megumi's silhouette.
	var pixels := SubViewport.new()
	const DENSITY := 2
	pixels.size = Vector2i(384, 384) * DENSITY
	pixels.transparent_bg = true
	pixels.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(pixels)
	pixels.add_child(pose)
	pixels.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * DENSITY)
	actor.scale = Vector2.ONE / DENSITY
	actor.texture_filter = TEXTURE_FILTER_LINEAR
	actor.texture = pixels.get_texture()
	aura.shader = preload("res://characters/yuji/energy_rim.gdshader")
	aura.set_shader_parameter("density", float(DENSITY))
	add_child(flames)
	add_child(actor)
	# Draw the sweep immediately after Megumi, in his depth layer even during the seal.
	flames.front.reparent(self, false)

func reset_yard() -> void:
	hit_fx.clear_hits()
	select_post(-1)
	debug_ranges = false
	tracking = false
	mahoraga.hide()
	summons.clear()
	nue.hide()
	white_motion.clear()
	black.stop()
	white.stop()
	group_seconds = 0
	pursuit = 0
	moving = false
	player = Vector2(740,625)
	destination = Vector2.INF
	facing = 1
	energy = 100
	action = -1
	queued_slots.clear()
	target = null
	pose.reset()
	for spirit in spirits:
		spirit.reset()
	cooldowns.resize(NAMES.size())
	cooldowns.fill(0.0)
	buff = 0.0
	ritual_left = 0
	recovery_left = 0
	pulse_count = 0
	adapted.clear()
	feedback = ""
	for i in posts.size():
		posts[i].position = Vector2(900 + 155*i,625 + [0,-110,70,-35][i])
		posts[i].reset()
	update_actor()

func skill_center(slot: int) -> Vector2:
	return Vector2(410 + slot * 220,963)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			cast(event.keycode - KEY_1 + 1)
		elif event.keycode == KEY_R:
			reset_yard()
			message = "Đã đặt lại sân tập"
		elif event.keycode == KEY_SPACE:
			cast(0)
		elif event.keycode == KEY_TAB:
			var view := Rect2(-position,get_viewport_rect().size)
			select_post(focus.next_visible(posts,player,view))
		elif event.keycode == KEY_F3 and OS.is_debug_build():
			debug_ranges = not debug_ranges
		elif event.keycode == KEY_ESCAPE:
			if focus.manual:
				select_post(-1)
				return
			get_tree().change_scene_to_file("res://world/ui/entrance/entrance.tscn")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		for slot in NAMES.size():
			if point.distance_to(skill_center(slot)) <= 66:
				cast(slot)
				return
		var hit := -1
		var best := INF
		for i in posts.size():
			var offset := point - posts[i].position + Vector2(0,Dummy.HEIGHT/2)
			if posts[i].hp <= 0 or absf(offset.x) > 65 or absf(offset.y) > Dummy.HEIGHT/2 + 8:
				continue
			if offset.length_squared() < best:
				hit = i
				best = offset.length_squared()
		if hit >= 0:
			select_post(hit)
			return
		approaching = false
		destination = point.clamp(Vector2(90,435),Vector2(1830,865))

func select_post(index: int) -> void:
	approaching = false
	focus.select(index,posts,true)
	if index < 0:
		return
	destination = Vector2.INF
	if pack_active:
		focus_pack(posts[index])

func focus_pack(prey: Post) -> void:
	if spirits[0].hp > 0 and prey != marked:
		black.follow(prey)
		pursuit = 0
		next_prey_scan = 0

func in_pack_range(_mob: Post) -> bool:
	return true

func second_prey() -> Post:
	var best: Post
	for mob in posts:
		if mob == marked or mob.hp <= 0 or mob.boss or not in_pack_range(mob):
			continue
		if marked.position.distance_to(mob.position) > hunt_radius:
			continue
		if not best or mob.hp < best.hp or (mob.hp == best.hp and white.at.distance_to(mob.position) < white.at.distance_to(best.position)):
			best = mob
	return best if best else marked

func nearest_post(origin: Vector2) -> Post:
	var index := focus.nearest(posts,origin)
	return posts[index] if index >= 0 else null

func title(slot: int) -> String:
	return NAMES[slot]

# The older skill that lends its pose.
func pose_of(slot: int) -> int:
	return slot

func impact_of(slot: int) -> float:
	return NUE_IMPACT if slot == 3 else SummonMotion.WINDUP

# Whole length of a cast.
func time_of(slot: int) -> float:
	return impact_of(slot) + 0.22

func needs_target(slot: int) -> bool:
	return slot != 4

# How long a fallen spirit rests before it can be called again.
func return_delay(index: int) -> float:
	return RETURN_DELAY[index]

func cooldown_total(slot: int) -> float:
	return return_delay(slot) if slot == 1 or (slot in [2,3] and spirits[slot].rest > 0) else delays[slot]

func cooldown_fraction(slot: int) -> float:
	return clampf(cooldowns[slot]/cooldown_total(slot),0,1)

func can_call_pack() -> bool:
	if black.totality and spirits[0].hp > 0:
		return false
	for i in 2:
		if spirits[i].hp == 0 and spirits[i].rest <= 0:
			return true
	return false

func withdraw(index: int) -> void:
	var spirit := spirits[index]
	spirit.rest = return_delay(index)
	var slot: int = [1,1,2,3,5][index]
	cooldowns[slot] = spirit.rest
	match index:
		0,1:
			var hound := black if index == 0 else white
			hound.stop()
			if not pack_active and not black.totality:
				cooldowns[1] = minf(spirits[0].rest,spirits[1].rest)
		2:
			summons.release_toad()
			group_seconds = 0
		3:
			nue.hide()
		4:
			ritual_left = 0
			mahoraga.hide()
			recovery_left = RECOVERY_SECONDS
	if action == slot and slot in [2,3]:
		action = -1
	message = NAMES[slot]+" · Thu về bóng"

func cast(slot: int) -> void:
	if slot == 1 and not can_call_pack():
		return
	if cooldowns[slot] > 0 or slot in queued_slots:
		return
	if action >= 0:
		queued_slots.append(slot)
		return
	if energy < costs[slot]:
		message = "Chưa đủ chú lực"
		return
	if needs_target(slot):
		tracking = focus.index >= 0 and posts[focus.index].hp > 0
		if tracking:
			target = posts[focus.index]
		else:
			target = marked if slot != 0 and has_mark() else nearest_post(player)
		if not target:
			approaching = false
			message = "Nhấn R để dựng lại người rơm"
			return
		if slot == 0 and player.distance_to(target.position) > PUNCH_REACH:
			approaching = true
			return
		holds_group = not tracking and slot in [3,RITUAL] and group_seconds > 0
		aim = group_center if holds_group else target.position
		if aim.x != player.x:
			facing = signf(aim.x - player.x)
	approaching = false
	energy -= costs[slot]
	cooldowns[slot] = delays[slot]
	if slot == profile.BOOST_SLOT:
		buff = profile.BOOST_SECONDS
	action = slot
	cast_age = 0
	destination = Vector2.INF
	message = title(slot)
	if slot == RITUAL:
		ritual_center = aim
		mahoraga.summon(aim,player)
		spirits[4].summon(owner_hp,mahoraga.position)
		ritual_left = RITUAL_SECONDS
		pulse_count = 0
		adapted.clear()
		feedback = "Đang kết ấn"
	pose.begin_cast(pose_of(slot), elapsed)
	if slot == 2:
		spirits[2].summon(owner_hp,aim)
		spirits[2].hover = 0
		summons.start_toad(aim,facing,posts,target)
	if slot == 3:
		spirits[3].summon(owner_hp,player)
		spirits[3].hover = 0
		nue.begin(player,aim,facing)
	if slot == 1:
		group_seconds = 0
		cooldowns[1] = 0
		if spirits[0].hp == 0 and spirits[0].rest <= 0:
			black.start(player,facing,totality_unlocked and target.boss and not pack_active)
			spirits[0].summon(owner_hp,black.at)
		if not black.totality and spirits[1].hp == 0 and spirits[1].rest <= 0:
			white.start(player,facing)
			spirits[1].summon(owner_hp,white.at)
		focus_pack(target)
		cooldowns[1] = maxf(spirits[0].rest,spirits[1].rest)
		message = "Ngọc Khuyển · Hồn" if black.totality else "Song Khuyển"

func has_mark() -> bool:
	return spirits[0].hp > 0 and marked != null and marked.hp > 0

func damage(base: int) -> int:
	var multiplier := profile.buff_multiplier if buff > 0.0 else 1.0
	return roundi(base * (1.0+attack_bonus/10.0) * multiplier * (0.75 if recovery_left > 0 else 1.0))

# Every blow of Megumi and the spirits passes here. The slot tells which skill dealt it.
func strike_post(post: Post, base: int, _slot: int) -> void:
	post.take_hit(damage(base))

func update_ritual(dt: float) -> void:
	if ritual_left <= 0:
		recovery_left = maxf(0,recovery_left - dt)
		return
	var prey := posts[focus.index] if focus.index >= 0 else null
	if not prey and not reaches_any(ritual_center,RITUAL_RADIUS):
		prey = nearest_post(ritual_center)
	if prey:
		ritual_center = ritual_center.move_toward(prey.position,dt*680)
		mahoraga.follow(ritual_center)
	ritual_left -= dt
	var age := RITUAL_SECONDS - ritual_left
	while pulse_count < COUNTERS.size() and age >= Mahoraga.FIRST_HIT + Mahoraga.INTERVAL*pulse_count:
		resolve_pulse(COUNTERS[pulse_count])
		pulse_count += 1
	mahoraga.animate(age,ritual_left)
	if ritual_left <= 0 or is_zero_approx(ritual_left):
		spirits[4].reset()
		mahoraga.hide()
		recovery_left = maxf(0,RECOVERY_SECONDS + ritual_left)
		ritual_left = 0
		adapted.clear()
		message = "Nghi thức kết thúc"

func reaches_any(center: Vector2, radius: float) -> bool:
	return posts.any(func(post: Post): return post.hp > 0 and center.distance_to(post.position) <= radius)

func resolve_pulse(kind: String) -> void:
	# Step onto the nearest enemy when everyone left the circle.
	if not reaches_any(ritual_center,RITUAL_RADIUS):
		var prey := nearest_post(ritual_center)
		if prey:
			ritual_center = prey.position
			mahoraga.follow(ritual_center)
	var blocked := kind in adapted
	if not blocked:
		adapted.append(kind)
		mahoraga.adapt(Mahoraga.FIRST_HIT + Mahoraga.INTERVAL*pulse_count)
	var power := damage(32 if blocked else 20)
	var hits := 0
	for post in posts:
		if post.hp > 0 and ritual_center.distance_to(post.position) <= RITUAL_RADIUS:
			strike_post(post, 32 if blocked else 20, RITUAL)
			hits += 1
	var result := "Chặn và phản đòn" if blocked else "Trúng đòn, đã thích nghi"
	feedback = "%s  ·  %s  ·  %d sát thương × %d" % [kind,result,power,hits]

func gather_posts() -> void:
	group_center = aim
	group_seconds = 3.0
	var index := 0
	for post in summons.starts:
		if post.hp <= 0:
			continue
		strike_post(post, 6, 2)
		if post.hp <= 0:
			continue
		if post.boss:
			continue
		if post == target:
			summons.catch_post(post,aim)
		elif index < GATHER_OFFSETS.size():
			var anchor: Vector2 = aim + GATHER_OFFSETS[index]
			anchor = anchor.clamp(bounds.position,bounds.end)
			summons.catch_post(post,anchor)
			index += 1

func resolve_hit() -> void:
	match action:
		0:
			# The target was in reach when the strike began, so it always lands.
			if target.hp <= 0:
				var next := nearest_post(player)
				if next and player.distance_to(next.position) <= PUNCH_REACH: target = next
			strike_post(target, 10, 0)
		2:
			gather_posts()
		3:
			if not reaches_any(aim,lightning_radius):
				var next := nearest_post(aim)
				if next:
					aim = next.position
					nue.track(aim)
			for post in struck_by_lightning():
				if post.hp > 0:
					nue.contacts.append(post.position)
					var follow_up := post == marked and has_mark()
					strike_post(post, 16, 3)
					if follow_up:
						summons.bite(post.position,black.side,true)
						strike_post(post, 20, 1)
						pursuit = SummonMotion.PURSUIT
						message = "Nue  +  Ngọc Khuyển · Truy kích"

func struck_by_lightning() -> Array[Post]:
	return posts.filter(func(post: Post) -> bool: return post.hp > 0 and post.position.distance_to(aim) <= lightning_radius)

func update_dog(dt: float) -> void:
	if spirits[0].hp > 0 and (not has_mark() or not in_pack_range(marked)):
		focus_pack(nearest_post(player))
	var combo := INF
	if pursuit > 0:
		combo = pursuit-SummonMotion.PURSUIT
	elif has_mark() and action == 3 and cast_age < NUE_IMPACT and aim.distance_to(marked.position) <= lightning_radius:
		combo = NUE_IMPACT-cast_age
	if spirits[0].hp > 0:
		black.advance(dt,spirits[0].age,player,facing,combo,strike_post)
		spirits[0].position = black.at
	if spirits[1].hp <= 0:
		return
	if not has_mark():
		var primary := posts[focus.index] if focus.index >= 0 else null
		white.follow(primary if primary and primary.hp > 0 and in_pack_range(primary) else nearest_post(player))
	elif elapsed >= next_prey_scan or not white.prey or white.prey.hp <= 0 or not in_pack_range(white.prey):
		var other := second_prey()
		white.follow(other,-black.side if other == marked else 0.0)
		next_prey_scan = elapsed+0.24
	white.advance(dt,spirits[1].age,player,facing,INF,strike_post)
	spirits[1].position = white.at

func move_player(dt: float) -> void:
	var origin := player
	var goal := target.position if approaching else destination
	var axis := Vector2(Input.get_axis("ui_left","ui_right"),Input.get_axis("ui_up","ui_down"))
	axis += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if axis != Vector2.ZERO:
		approaching = false
		goal = Vector2.INF
		destination = Vector2.INF
	elif approaching:
		axis = target.position - player
		if axis.length() <= 165 + dt*475:
			player = footing.move(origin,origin+axis.limit_length(maxf(0,axis.length()-165)),true,goal)
			moving = false
			cast(0)
			return
	elif destination.is_finite():
		axis = destination - player
		if axis.length() <= dt*475:
			player = destination
			destination = Vector2.INF
			axis = Vector2.ZERO
	moving = axis != Vector2.ZERO
	# A completed click can still have a final step that needs collision checks.
	if not moving and player == origin:
		return
	if axis.x != 0:
		facing = signf(axis.x)
	var requested := (player + axis.normalized()*475*dt).clamp(Vector2(90,435),Vector2(1830,865))
	player = footing.move(origin,requested,true,goal)
	if player.is_equal_approx(origin):
		moving = false
		destination = Vector2.INF

func _process(dt: float) -> void:
	hit_fx.tick(dt)
	var old := player
	position = (get_viewport_rect().size - Vector2(1920,1080))*0.5
	energy = minf(100,energy+dt*6)
	var casting_toad := advance_timers(dt)
	if action < 0:
		move_player(dt)
		if not approaching and not moving and Input.is_key_pressed(KEY_SPACE):
			cast(0)
	advance_attacks(dt,casting_toad)
	for post in posts:
		post.tick(dt,player.y)
	update_actor(dt,player-old)
	queue_redraw()
	overlay.queue_redraw()

func advance_timers(dt: float) -> bool:
	elapsed += dt
	for spirit in spirits:
		spirit.tick(dt)
	summons.bite_age += dt
	white_motion.bite_age += dt
	group_seconds = maxf(0,group_seconds-dt)
	pursuit = maxf(0,pursuit-dt)
	for i in cooldowns.size():
		var step := maxf(0.0, dt - buff) if i == profile.BOOST_SLOT else dt
		cooldowns[i] = maxf(0.0, cooldowns[i] - step)
	buff = maxf(0.0, buff - dt)
	if focus.manual and posts[focus.index].hp <= 0:
		select_post(-1)
	# Resolve existing restraints before any attack samples the target position.
	var casting_toad := action == 2
	if not casting_toad:
		summons.update_toad(dt,player,footing.projection)
	update_ritual(dt)
	return casting_toad

func advance_attacks(dt: float, casting_toad: bool) -> void:
	if action >= 0:
		var impact := impact_of(action)
		if action == 3 and cast_age < impact and not holds_group:
			if target.hp <= 0:
				var next := nearest_post(aim)
				if next: target = next
			aim = target.position
			nue.track(aim)
		var next_age := cast_age + dt * (attack_speed if action == 0 else 1.0)
		if is_equal_approx(next_age,impact):
			next_age = impact
		if cast_age < impact and next_age >= impact:
			resolve_hit()
		cast_age = next_age
		if action == 3:
			nue.advance(cast_age)
		if cast_age >= time_of(action):
			action = -1
	if casting_toad:
		summons.update_toad(dt,player,footing.projection)
	update_spirits(dt)
	if focus.manual and posts[focus.index].hp <= 0:
		select_post(-1)
	while action < 0 and not queued_slots.is_empty():
		cast(queued_slots.pop_front())

func update_spirits(dt: float) -> void:
	if pack_active:
		update_dog(dt)
	if spirits[2].hp > 0:
		if summons.toad_age >= 0 and summons.toad_age < 0.82:
			spirits[2].position = summons.center-Vector2(summons.toad_side*184,0)
		else:
			var behind := 312.0 if pack_active else 110.0
			spirits[2].follow(dt,(player+Vector2(-behind*facing,72)).clamp(bounds.position,bounds.end),facing,2)
	if spirits[3].hp > 0:
		if nue.visible:
			spirits[3].position = nue.bird_at(nue.age)+Vector2(0,180)
		else:
			spirits[3].flight_clearance = move_toward(spirits[3].flight_clearance, 76.0 if pack_active else 0.0, dt * 320.0)
			spirits[3].follow(dt,(player-Vector2(110*facing,0)).clamp(bounds.position,bounds.end),facing,3)
	spirits[4].position = mahoraga.position

func update_actor(dt := 0.0, delta := Vector2.ZERO) -> void:
	pose.sample(dt, elapsed, delta, facing, pose_of(action), cast_age)
	var feet := player
	if action == 0: feet.x += facing * pose.step_in(cast_age, (aim.x - player.x) * facing)
	actor.position = feet - Vector2(0,98)
	actor.flip_h = facing < 0
	# Let both hounds pass behind the hand seal during their initial rush.
	actor.z_index = 3 if action == 1 else 0
	flames.position = feet + Vector2(facing * pose.support_offset(), 0)
	flames.sync(profile.BOOST_SECONDS - buff, buff, aura)
	flames.front.visible = flames.visible
	flames.front.transform = flames.transform
	flames.front.z_index = actor.z_index
	actor.material = aura if flames.visible else null

func _draw() -> void:
	var feet := flames.position if action == 0 else player
	draw_set_transform(feet,0,Vector2(1,0.2))
	draw_circle(Vector2.ZERO,75,Color("12112470"))
	draw_set_transform(Vector2.ZERO)
	if buff > 0.0:
		shadow_fx.cloak(self, feet, profile.BOOST_SECONDS - buff, flames.self_modulate.a)
	elif action > 0:
		shadow_fx.emerge(self, player, cast_age / 0.4, 99)
	if focus.manual:
		draw_set_transform(posts[focus.index].position,0,Vector2(1,0.27))
		draw_arc(Vector2.ZERO,69,0,TAU,56,Color(GOLD,0.32+0.12*sin(elapsed*5)),12,true)
		draw_arc(Vector2.ZERO,69,0,TAU,56,GOLD,4,true)
		draw_set_transform(Vector2.ZERO)
	if debug_ranges:
		if action == 2:
			draw_arc(aim,SummonMotion.TOAD_RADIUS,0,TAU,96,CYAN,3,true)
		if ritual_left > 0:
			draw_arc(ritual_center,RITUAL_RADIUS,0,TAU,96,GOLD,3,true)
		if action == 3:
			draw_arc(aim,LIGHTNING_RADIUS,0,TAU,96,CYAN,3,true)
	if action == 3 and cast_age >= NUE_IMPACT:
		var fade := 1.0-smoothstep(NUE_IMPACT,NueFlight.DURATION,cast_age)
		draw_set_transform(aim,0,Vector2(1,0.31))
		draw_arc(Vector2.ZERO,25+125*(1-fade),0,TAU,64,Color(NueFlight.VIOLET,fade),5,true)

func caption(value: String, at: Vector2, size: int, color := Color.WHITE) -> void:
	at.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5
	overlay.draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,INK)
	overlay.draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_interface() -> void:
	overlay.draw_rect(Rect2(0,0,1920,100),INK)
	caption("Megumi Fushiguro",Vector2(218,44),32)
	caption("TRIỆU HỒI SƯ   ·   SÂN TẬP",Vector2(218,77),18,CYAN)
	caption("CE   %d / 100" % energy,Vector2(565,46),23)
	overlay.draw_rect(Rect2(445,65,240,9),Color("344961"))
	overlay.draw_rect(Rect2(445,65,energy*2.4,9),CYAN)
	caption("Chuột trái   Khóa mục tiêu      Tab   Đổi mục tiêu      Esc   Bỏ khóa / Thoát",Vector2(1440,40),21)
	caption("WASD / Bấm đất   Di chuyển       Space   Đánh thường       R   Đặt lại",Vector2(1440,76),20,CYAN)
	caption(message,Vector2(960,154),24,CYAN)
	if ritual_left > 0:
		caption("Nghi thức  %d s   ·   %s" % [ceili(ritual_left),feedback],Vector2(960,201),25,GOLD)
	elif recovery_left > 0:
		caption("Suy yếu  ·  −25%% sát thương  ·  %d s" % ceili(recovery_left),Vector2(960,201),25,GOLD)
	elif summons.bound_count > 0:
		caption("Cóc  ·  Trói %d mục tiêu  ·  %.1f s" % [summons.bound_count,summons.bind_left()],Vector2(960,201),24,CYAN)
	if pack_active:
		caption("Hắc %d  ·  Bạch %d HP" % [spirits[0].hp,spirits[1].hp],Vector2(225,154),21,CYAN)
	if buff > 0.0:
		var bonus := roundi((profile.buff_multiplier - 1.0)*100)
		caption("Chú lực  +%d%%   ·   %d giây" % [bonus,ceili(buff)],Vector2(866,62),22,CYAN)
	for slot in NAMES.size():
		var at := skill_center(slot)
		if slot in queued_slots:
			overlay.draw_circle(at,59,CYAN)
		overlay.draw_circle(at,54,INK)
		if slot == RITUAL:
			overlay.draw_arc(at,51,0,TAU,64,GOLD,3,true)
			overlay.draw_texture_rect_region(Mahoraga.ATLAS.texture,Rect2(at-Vector2(45,45),Vector2(90,90)),Mahoraga.WHEEL)
			if cooldowns[slot] > 0:
				overlay.draw_circle(at,49,Color("0a1223ba"))
			var status := "80 CE" if cooldowns[slot] == 0 else "%d s" % ceili(cooldowns[slot])
			caption(status,at+Vector2(0,8 if cooldowns[slot] > 0 else -65),22,GOLD)
		else:
			overlay.draw_texture_rect_region(ICONS,Rect2(at-Vector2(50,50),Vector2(100,100)),Rect2(CENTERS[slot]-Vector2(245,245),Vector2(490,490)))
		if slot == RITUAL and ritual_left > 0:
			overlay.draw_arc(at,56,-PI/2,TAU*ritual_left/RITUAL_SECONDS-PI/2,64,CYAN,5,true)
		elif slot == profile.BOOST_SLOT and buff > 0.0:
			overlay.draw_arc(at,54,-PI/2,TAU*buff/profile.BOOST_SECONDS-PI/2,64,CYAN,5,true)
		elif slot != RITUAL and cooldowns[slot] > 0:
			overlay.draw_circle(at,49,Color("0a1223ba"))
			caption(str(ceili(cooldowns[slot])),at+Vector2(0,10),30)
		var key := "Space" if slot == 0 else str(slot)
		caption(key+"  "+NAMES[slot],at+Vector2(0,80),21)
