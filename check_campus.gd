extends SceneTree

const COMBAT_PROFILE := preload("res://world/campus_combat.tres")
const Hero := preload("res://characters/yuji/yuji.gd")
const ForestCurse := preload("res://world/forest_curse.gd")
const HuntSave := preload("res://world/hunt_save.gd")
const Economy := preload("res://world/hunt_economy.gd")
const LocalAccounts := preload("res://world/local_accounts.gd")
var test_dir := "user://campus_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize():
	run.call_deferred()

func create_test_stage(save_path: String) -> CampusGame:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.combat.profile = COMBAT_PROFILE.duplicate()
	stage.combat.profile.critical_chance = 0.0
	stage.save_path = save_path
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

func check_zones() -> void:
	const Catalog := preload("res://world/zones/catalog.gd")
	var zones := Catalog.load_zones()
	assert(Catalog.validation_error(CampusGame.YARD, zones).is_empty())
	assert(zones.is_read_only() and zones[0].destination == 1)
	for i in range(1, zones.size()):
		assert(zones[i].destination == 0)
	var invalid := zones.duplicate()
	invalid[1] = zones[1].duplicate()
	invalid[1].menu_row = zones[0].menu_row
	assert(not Catalog.validation_error(CampusGame.YARD, invalid).is_empty())
	invalid[1].menu_row = zones[1].menu_row
	invalid[1].destination = zones.size()
	assert(not Catalog.validation_error(CampusGame.YARD, invalid).is_empty())
	invalid[1].destination = 0
	invalid[1].walk_y = Vector2(1200, 1100)
	assert(not Catalog.validation_error(CampusGame.YARD, invalid).is_empty())
	invalid[1].walk_y = Vector2.ZERO
	invalid[1].gate = Vector2.ZERO
	assert(not Catalog.validation_error(CampusGame.YARD, invalid).is_empty())
	assert(Catalog.validation_error(CampusGame.YARD, zones).is_empty())
	print("OK: zone routes, menu rows, gate positions and movement limits")

func check_combat_profile() -> void:
	assert(COMBAT_PROFILE.validation_error().is_empty())
	var costs: Array[int] = []
	for slot in COMBAT_PROFILE.skill_slots.size():
		costs.append(COMBAT_PROFILE.energy_cost(slot))
	assert(costs == [0, 8, 12, 20, 25])
	assert(COMBAT_PROFILE.cooldowns == [0.0, 5.0, 8.0, 12.0, 60.0])
	assert(COMBAT_PROFILE.rotation_slots() == [1, 4, 0, 0, 0, 2, 3])
	assert(COMBAT_PROFILE.action_damage == [10, 12, 15, 22, 13, 39])
	var invalid_profile = COMBAT_PROFILE.duplicate(true)
	invalid_profile.auto_rotation.append(&"unknown_skill")
	assert(not invalid_profile.validation_error().is_empty())
	print("OK: baseline combat data and unknown skill validation")

func check_animation_resources() -> void:
	assert(Hero.animation_validation_error().is_empty())
	var profile := Hero.Locomotion.PROFILE
	assert(profile.validation_error().is_empty())
	var invalid_rig = profile.duplicate(true)
	invalid_rig.pivots[&"shoe"] = Vector2(-1,0)
	assert(not invalid_rig.validation_error().is_empty() and profile.validation_error().is_empty())
	invalid_rig.pivots[&"shoe"] = profile.pivots[&"shoe"] + Vector2(0, 0.5)
	assert(not invalid_rig.validation_error().is_empty())
	invalid_rig = profile.duplicate()
	invalid_rig.far_fist_texture = null
	assert(not invalid_rig.validation_error().is_empty())
	var run_profile := Hero.Locomotion.StrideSkin.PROFILE
	invalid_rig = run_profile.duplicate(true)
	invalid_rig.outlines[&"thigh"] = PackedVector2Array([Vector2(-1, 0), Vector2.ZERO, Vector2.ONE])
	assert(not invalid_rig.validation_error().is_empty())
	invalid_rig = run_profile.duplicate(true)
	invalid_rig.rear_cuff_width = 0
	assert(not invalid_rig.validation_error().is_empty())
	invalid_rig = run_profile.duplicate(true)
	invalid_rig.sizes[&"far_shoe"] += Vector2(1,0)
	assert(not invalid_rig.validation_error().is_empty())
	invalid_rig = run_profile.duplicate(true)
	invalid_rig.atlas = null
	assert(not invalid_rig.validation_error().is_empty())
	assert(ForestCurse.resource_validation_error().is_empty())
	var invalid_atlas = Hero.ATLAS.duplicate(true)
	invalid_atlas.frame_rects[0] = Rect2i(-1, 0, 1, 1)
	assert(not invalid_atlas.validation_error(12).is_empty())
	var undeclared_bleed = ForestCurse.POSE_ATLAS.duplicate(true)
	undeclared_bleed.right_bleed_pixels.clear()
	assert(not undeclared_bleed.validation_error(9).is_empty())
	var invalid_timing = ForestCurse.TIMING.duplicate()
	invalid_timing.slam_cooldown = -1.0
	assert(not invalid_timing.validation_error().is_empty())
	print("OK: animation resources and invalid atlas/cooldown validation")

func check_cloth_joint(limb: Hero.Locomotion.Limb) -> void:
	var seam := limb.cloth.fabric
	var border := limb.cloth.outline
	assert(seam.global_position.distance_to(limb.lower.global_position) < 0.001)
	assert(border.global_position.distance_to(seam.global_position) < 0.001)
	assert(border.global_transform.x.distance_to(seam.global_transform.x) < 0.001)
	assert(border.global_transform.y.distance_to(seam.global_transform.y) < 0.001)
	assert(is_equal_approx(border.rotation, limb.lower.rotation * 0.5))

func check_shoes(rig: Hero.Locomotion) -> void:
	# Measure the sprite edges, independently of the IK target and sole_depth().
	var head_range := Vector2(INF, -INF)
	var flight := 0
	for tick in 480:
		rig.run(rig.PROFILE.stride / 480.0, Vector2.RIGHT)
		if rig.run_weight == 1.0:
			var height := rig.head.global_position.y
			head_range = Vector2(minf(head_range.x, height), maxf(head_range.y, height))
			if not rig.legs[0].planted and not rig.legs[1].planted:
				flight += 1
				# Measure extension from each hip, independent of the stance width.
				var step := (rig.legs[0].ankle.x - rig.legs[0].upper.position.x) - (rig.legs[1].ankle.x - rig.legs[1].upper.position.x)
				var reach := rig.arms[0].end.global_position.x - rig.arms[1].end.global_position.x
				assert(absf(step) > rig.PROFILE.stride * rig.PROFILE.contact and step * reach < 0)
		for leg in rig.legs:
			var shoe := leg.end.get_node("Skin") as Sprite2D
			var collar := leg.collar
			assert(collar.region_rect.end.y == shoe.region_rect.position.y)
			for x in [shoe.offset.x, shoe.offset.x + shoe.region_rect.size.x]:
				var seam := collar.to_global(Vector2(x, collar.offset.y + collar.region_rect.size.y))
				assert(seam.distance_to(shoe.to_global(Vector2(x, shoe.offset.y))) < 0.001)
				var edge := shoe.to_global(Vector2(x, shoe.offset.y + shoe.region_rect.size.y))
				var height := -rig.to_local(edge).y
				assert(height >= -0.001 and (not leg.planted or height < 0.001))
			if leg.follow_shin > 0.75:
				assert(absf(leg.end.rotation) < 0.4)
	assert(flight > 120 and head_range.y - head_range.x < 10)
	rig.idle(0)
	print("OK: heel, toe, collar seam and ankle alignment over 480 stride samples")

func check_guard_art(rig: Hero.Locomotion) -> void:
	var guard := rig.guard
	var frame := Rect2(Hero.ATLAS.frame_rects[0])
	var factor := Hero.ATLAS.frame_scale(0)
	var origin := ((frame.position - Hero.ATLAS.foot_anchors[0]) * factor).round()
	assert(guard.visible and not rig.hips.visible)
	assert(guard.position == origin and guard.scale == Vector2.ONE * factor)
	var row := frame.position.y
	for piece in [guard.upper, guard.legs, guard.shoes]:
		assert(piece.texture == Hero.ATLAS.texture and piece.region_enabled)
		assert(piece.region_rect.position == Vector2(frame.position.x, row))
		assert(piece.region_rect.size.x == frame.size.x and piece.scale == Vector2.ONE)
		assert(piece.position == piece.region_rect.position - frame.position)
		row = piece.region_rect.end.y
	assert(row == frame.end.y)
	var feet := guard.shoes.global_transform
	for tick in 64:
		rig.idle(tick * PI / 128.0)
		assert(guard.shoes.global_transform == feet)
		assert(is_equal_approx(guard.upper.position.y + guard.upper.region_rect.size.y, guard.legs.position.y))
		assert(is_equal_approx(guard.legs.position.y + guard.legs.region_rect.size.y * guard.legs.scale.y, guard.shoes.position.y))
		if tick == 16: assert(guard.upper.position.y > 0)
		if tick == 48: assert(guard.upper.position.y < 0)
	rig.idle(0)
	print("OK: skill guard art, original scale and anchor, breathing seams and planted shoes")

func check_run_art(actor: Hero) -> void:
	var rig := actor.rig
	var cycle := rig.run_cycle
	var sheet := cycle.texture.get_image()
	assert(sheet.get_size() == Vector2i(256 * 8,232))
	var guard := Hero.ATLAS.texture.get_image()
	var guard_origin := Vector2i((-Hero.ATLAS.foot_anchors[0]*Hero.ATLAS.scale).round())
	# Offsets of the face and scarf from the guard pose in each drawing.
	var shifts := [
		Vector2i(20,6), Vector2i(15,10), Vector2i(16,14), Vector2i(13,4),
		Vector2i(20,7), Vector2i(15,12), Vector2i(10,16), Vector2i(19,9)
	]
	var landing_x := 0
	for i in 8:
		var pose := sheet.get_region(Rect2i(256*i,0,256,232))
		var bounds := pose.get_used_rect()
		assert(bounds.position.x > 0 and bounds.end.x < 256 and bounds.position.y > 0)
		var ground_gap := 216 - bounds.end.y
		# Flight, landing, support, toe-off. Match the planted sole to travel.
		if i%4 == 0:
			assert(ground_gap > 0 and ground_gap <= 5)
		else:
			assert(ground_gap == 0)
			var sole := pose.get_region(Rect2i(0,215,256,1)).get_used_rect()
			if i%4 == 1:
				landing_x = sole.position.x
			elif i%4 == 2:
				assert(landing_x - sole.position.x == rig.PROFILE.stride / cycle.hframes)
			else:
				assert(sole.end.x < 128)
		# Whole poses have their own shading. Check coverage and average colour
		# against the guard face and scarf after allowing for the running lean.
		var top_left: Vector2i = -Vector2i(cycle.position) + guard_origin + shifts[i]
		var error := 0.0
		var samples := 0
		var covered := 0
		for y in range(30,110,2):
			for x in range(116,162,2):
				var uv := Vector2i((Vector2(x,y)+Vector2(.5,.5))/Hero.ATLAS.scale)
				var original := guard.get_pixelv(uv)
				if original.a <= 0.99: continue
				var pixel := pose.get_pixelv(top_left+Vector2i(x,y))
				if pixel.a > 0.5: covered += 1
				error += absf(pixel.r-original.r)+absf(pixel.g-original.g)+absf(pixel.b-original.b)
				samples += 1
		assert(samples > 300 and covered >= 0.95*samples and error/(3*samples) < 0.16)
	for facing in [-1.0, 1.0]:
		actor.scale.x = facing
		actor.pose(0,0,false)
		for i in 16:
			actor.pose(0.08,rig.PROFILE.stride/8, true)
			assert(cycle.is_visible_in_tree() and not rig.hips.visible and not rig.guard.visible)
			assert(cycle.frame == (i+1)%8)
			assert(cycle.position == Vector2(-128,-216))
			assert(signf(cycle.global_transform.x.x) == facing)
		actor.pose(0.016,0,false)
		assert(not cycle.visible and rig.guard.is_visible_in_tree())
		actor.pose(0.08,40,true)
		actor.cast(0)
		actor.pose(0.016,0,false)
		assert(not cycle.visible and rig.base_head.is_visible_in_tree())
		actor.pose(0.5,0,false)
	print("OK: eight running frames, loop, mirrored stride, stop and attack transition")
	# Exercise the original skeletal renderer as a fallback.
	rig.use_run_sprites = false
	var stride := rig.stride_skin
	assert(not stride.active and rig.guard.is_visible_in_tree())
	assert(stride.replacements.size() == 13)
	for facing in [-1.0, 1.0]:
		actor.scale.x = facing
		actor.pose(0.1, 41, true)
		assert(stride.active and not rig.guard.visible)
		for base in stride.replacements:
			var layer := stride.replacements[base]
			assert(not base.visible and layer.is_visible_in_tree())
			var piece = layer.get_node("Skin")
			assert(piece.texture == Hero.ATLAS.texture)
			if piece is Polygon2D:
				for i in piece.uv.size():
					assert(Rect2(Hero.ATLAS.frame_rects[0]).has_point(piece.uv[i]))
		for leg in rig.legs:
			assert(leg.collar.texture == Hero.ATLAS.texture)
		assert(rig.legs[0].collar.region_rect != rig.legs[1].collar.region_rect)
		assert(rig.legs[1].collar.region_rect.size.x == stride.PROFILE.rear_cuff_width)
		assert(absf(rig.spine.rotation - deg_to_rad(19)) < deg_to_rad(1))
		var jacket := rig.spine.get_node("Stride/Skin") as Polygon2D
		assert(rig.spine.rotation + jacket.rotation > deg_to_rad(5))
		assert(absf(rig.spine.rotation + rig.head.rotation) < deg_to_rad(5))
		actor.pose(0.02, 0, false)
		assert(stride.active)
		actor.pose(0.15, 0, false)
		assert(not stride.active and rig.guard.is_visible_in_tree())
	for action in 3:
		actor.pose(0.1, 41, true)
		actor.combo = action
		actor.cast(0)
		actor.pose(0.01, 0, false)
		assert(not stride.active and rig.base_head.is_visible_in_tree())
		for base in stride.replacements:
			assert(base.visible and not stride.replacements[base].visible)
		for leg in rig.legs:
			assert(leg.end.get_node("Skin").texture == rig.PROFILE.texture)
			assert(leg.collar.texture == rig.PROFILE.texture)
		actor.pose(actor.impact_time() - actor.elapsed, 0, false)
		assert(not stride.active)
		actor.pose(actor.TIMES[action], 0, false)
		assert(rig.guard.is_visible_in_tree())
	rig.use_run_sprites = true
	print("OK: separate running skin, original idle and three combat poses")

func check_stride_stop(rig: Hero.Locomotion) -> void:
	for sample in 32:
		rig.idle(0)
		rig.run(rig.PROFILE.stride * (1.0 + sample / 32.0), Vector2.RIGHT)
		var lead := 0 if rig.legs[0].ankle.x >= rig.legs[1].ankle.x else 1
		for tick in 7:
			rig.idle(0, 1.0 / 60.0)
			assert(rig.legs[lead].ankle.x >= rig.legs[1 - lead].ankle.x)
		assert(absf(rig.legs[lead].ankle.x - 42) < 2)
		assert(absf(rig.legs[1 - lead].ankle.x + 55) < 2)
		rig.idle(0, 1.0 / 60.0)
		assert(rig.guard.visible and not rig.hips.visible and rig.run_weight == 0)
	print("OK: guard stance without crossing feet at 32 stride phases")

func check_locomotion(stage) -> void:
	var actor := Hero.new()
	root.add_child(actor)
	var rig := actor.rig
	assert(rig != null and rig.get_bone_count() == 15 and rig.visible)
	check_guard_art(rig)
	check_shoes(rig)
	var far_hand := rig.arms[0].end.get_node("Skin") as Sprite2D
	var near_hand := rig.arms[1].end.get_node("Skin") as Sprite2D
	assert(far_hand.texture != near_hand.texture and far_hand.z_index < near_hand.z_index)
	assert(far_hand.global_position.distance_to(near_hand.global_position) > 10)
	for limb in rig.legs + rig.arms:
		check_cloth_joint(limb)
	var sole := Vector2(0, rig.PROFILE.sole_depth())
	var idle_foot := rig.legs[0].end.to_global(sole)
	var idle_head := rig.head.global_position
	actor.pose(0.4, 0, false)
	assert(rig.legs[0].end.to_global(sole).distance_to(idle_foot) < 0.001)
	assert(rig.head.global_position.distance_to(idle_head) > 0.5)
	var motion = stage.Movement.new(stage.PROJECT, stage.YARD, stage.NPC_POSITIONS)
	var drift := 0.0
	var samples := 0
	for fps in [30,60,120]:
		for x in [-1,0,1]:
			for y in [-1,0,1]:
				if x == 0 and y == 0:
					continue
				var axis := Vector2(x,y).normalized()
				motion.direction = axis
				actor.position = Vector2(1800,1050)
				actor.pose(0, 0, false)
				var planted := [Vector2.INF, Vector2.INF]
				for tick in fps:
					motion.advance(1.0/fps, actor, actor.position, axis, false, stage.live_targets)
					if rig.run_weight == 1.0:
						# Lead with the shoulders, keeping the hips high through flight.
						var neck := rig.to_local(rig.head.global_position) - rig.hips.position
						assert(neck.x > 0.39 * rig.PROFILE.spine_length and neck.x < 0.44 * rig.PROFILE.spine_length)
						assert(-neck.y > 0.90 * rig.PROFILE.spine_length)
						assert(rig.hips.position.y <= -82.0)
					if tick == 0:
						assert(rig.run_cycle.is_visible_in_tree() and not rig.hips.visible)
						assert(rig.run_weight > 0 and rig.run_weight < 1)
						if x != 0:
							assert(signf(actor.global_transform.x.x) == x)
					for i in 2:
						var leg := rig.legs[i]
						check_cloth_joint(leg)
						check_cloth_joint(rig.arms[i])
						assert(is_equal_approx(leg.lower.position.length(),rig.PROFILE.thigh_length))
						assert(is_equal_approx(leg.end.position.length(),rig.PROFILE.shin_length))
						if not leg.planted:
							planted[i] = Vector2.INF
							continue
						var contact := leg.end.to_global(sole)
						if planted[i].is_finite():
							drift = maxf(drift, contact.distance_to(planted[i]))
							samples += 1
						else:
							planted[i] = contact
				assert(actor.position.distance_to(Vector2(1800,1050)+axis*stage.PROJECT*motion.SPEED) < 0.05)
				var stopped_at := actor.position
				actor.pose(1.0/fps, 0, false)
				assert(rig.run_weight > 0 and rig.run_weight < 1)
				actor.pose(0.15, 0, false)
				assert(rig.run_weight == 0 and rig.phase == 0 and actor.position == stopped_at)
				assert(rig.guard.is_visible_in_tree() and not rig.hips.visible)
				assert(rig.legs[0].end.to_global(sole).distance_to(actor.to_global(idle_foot)) < 0.001)
	assert(samples > 500 and drift < 0.01)
	actor.cast(1)
	assert(not rig.visible)
	actor.pose(actor.TIMES[actor.action], 0, false)
	assert(rig.visible and actor.frame == 0)
	check_run_art(actor)
	check_stride_stop(rig)
	actor.free()
	print("OK: 15 bones, idle, eight directions at 30/60/120 Hz, %d planted samples, max drift %.6f px, combat switch" % [samples,drift])

func check_skeletal_combo(stage) -> void:
	for facing in [-1.0, 1.0]:
		var actor := Hero.new()
		root.add_child(actor)
		var target := preload("res://world/combat_target.gd").new()
		var rig := actor.rig
		actor.scale.x = facing
		var toe := rig.PROFILE.toe_tip()
		var rear := rig.legs[1].end.to_global(toe)
		var front := rig.legs[0].end.global_transform
		var origin := actor.global_transform
		target.position = Vector2(125 * facing, 0)
		for action in 3:
			actor.cast(0)
			assert(actor.action == action and rig.visible)
			assert(actor.TIMES[action] == [0.31, 0.36, 0.44][action])
			assert(is_equal_approx(actor.impact_time(), [0.124, 0.144, 0.176][action]))
			var hp := target.hp
			var hits := 0
			var fist := rig.arms[1 if action == 1 else 0].end
			for sample in range(1, 101):
				var sample_time: float = actor.TIMES[action] * (sample / 100.0)
				actor.pose(sample_time - actor.elapsed, 0, false)
				assert(actor.global_transform == origin and rig.visible)
				assert(rig.legs[1].end.to_global(toe).distance_to(rear) < 0.001)
				assert(rig.legs[0].end.global_transform.is_equal_approx(front))
				var tip := actor.to_local(fist.to_global(Vector2(20, 0)))
				if sample == 40:
					assert(rig.hips.is_visible_in_tree() and rig.base_head.is_visible_in_tree())
					assert(actor.frame == [2, 3, 9][action] and rig.legs[1].end.global_position.y < -18)
					if action == 2:
						assert(tip.x > 85 and tip.y < -130)
					else:
						assert(tip.distance_to(actor.CONTACT) < (1.0 if action == 0 else 4.0))
				if action == 2 and sample == 16:
					assert(tip.y > -100)
				if action == 2 and sample == 58:
					assert(tip.y < -175)
				var hit: int = stage.combat.resolve_hit(actor, [target], actor.position, facing)
				if hit != -1:
					assert(hit == action and sample == 40)
					hits += 1
			assert(hits == 1 and hp - target.hp == [10, 12, 15][action])
			assert(actor.action == -1 and actor.frame == 0)
		actor.pose(0.1, 50, true)
		actor.cast(0)
		actor.pose(1.0 / 60, 0, false)
		assert(actor.action == 0 and rig.visible and rig.run_weight > 0)
		actor.pose(actor.impact_time() - actor.elapsed, 0, false)
		target.position = Vector2(189 * facing, 0)
		assert(stage.combat.resolve_hit(actor, [target], actor.position, facing) == -1)
		assert(rig.run_weight == 0 and actor.global_transform == origin)
		target.free()
		actor.free()
	print("OK: skeletal combo, both directions, foot contact, damage, reach and timing")

func check_reactions() -> void:
	const Kind := Hero.ReactionPose.Kind
	for facing in [-1.0, 1.0]:
		var hero := Hero.new()
		root.add_child(hero)
		hero.scale.x = facing
		var rig := hero.rig
		var toe := rig.PROFILE.toe_tip()
		var front := rig.legs[0].end.global_transform
		var rear := rig.legs[1].end.to_global(toe)
		var origin := hero.global_transform
		for mode in [Kind.HIT, Kind.HEAVY]:
			hero.reaction.hit(120 * facing, mode == Kind.HEAVY)
			assert(hero.reaction.kind == mode)
			for frame in 66:
				hero.pose(1.0 / 120, 0, false)
				assert(hero.global_transform == origin and hero.action == -1)
				assert(rig.legs[0].end.global_transform.is_equal_approx(front))
				assert(rig.legs[1].end.to_global(toe).distance_to(rear) < 0.001)
				if frame == 7:
					assert(rig.hips.is_visible_in_tree() and rig.base_head.is_visible_in_tree())
					assert(rig.spine.rotation < 0)
			assert(hero.reaction.kind == Kind.NONE)
		hero.reaction.hit(-100 * facing, false)
		hero.pose(0.06, 0, false)
		assert(rig.spine.rotation > 0.45)
		hero.cast(0)
		assert(hero.reaction.kind == Kind.NONE)
		hero.reaction.hit(100 * facing, true)
		hero.pose(hero.impact_time(), 0, false)
		assert(hero.reaction.kind == Kind.NONE and hero.frame == 2)
		assert(rig.arms[0].end.to_global(Vector2(20, 0)).distance_to(hero.to_global(hero.CONTACT)) < 1)
		hero.free()
	print("OK: hit direction, planted feet and immediate attack")

func check_respawn_effect() -> void:
	var hero := Hero.new()
	root.add_child(hero)
	hero.scale.x = -1
	var original := hero.global_transform
	var skin := hero.rig.head.get_node("Skin") as Sprite2D
	hero.pose(0.1, 41, true)
	assert(hero.rig.stride_skin.active and not hero.rig.base_head.visible)
	hero.begin_respawn()
	var effect := hero.respawn
	assert(effect.visible and not hero.rig.visible and effect.stone.texture != null)
	assert(effect.head.texture == skin.texture and effect.head.region_rect == skin.region_rect)
	assert(effect.head.texture == hero.rig.PROFILE.texture and effect.head.texture != Hero.ATLAS.texture)
	assert(effect.head.offset == skin.offset and effect.head.scale == skin.scale)
	var start := effect.head.global_position
	hero.pose(0.80, 0, false)
	assert(effect.head.is_visible_in_tree() and effect.robe.is_visible_in_tree())
	assert(effect.head.global_position.y < start.y - 65 and not hero.rig.visible)
	hero.pose(0.54, 0, false)
	assert(hero.rig.visible and not effect.spirit.visible)
	assert(effect.head.global_position.distance_to(skin.global_position) < 0.001)
	hero.pose(0.30, 0, false)
	assert(not effect.visible and hero.rig.visible and hero.global_transform == original)
	hero.begin_respawn()
	hero.pose(1.0 / 60, 7, true)
	assert(not effect.visible and hero.rig.visible and hero.rig.run_weight > 0)
	hero.begin_respawn()
	hero.cast(0)
	assert(not effect.visible and hero.rig.visible and hero.action == 0)
	hero.free()
	print("OK: tombstone, ghost head, return to guard, movement and attack interruption")

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_diagonals(stage):
	for horizontal in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		var x := -1 if horizontal in [KEY_A,KEY_LEFT] else 1
		for vertical in ([KEY_W,KEY_S] if horizontal in [KEY_A,KEY_D] else [KEY_UP,KEY_DOWN]):
			var y := -1 if vertical in [KEY_W,KEY_UP] else 1
			stage.hero.position = stage.SPAWN
			key(vertical,true)
			key(horizontal,true)
			for i in 12: stage._physics_process(1.0/60)
			var delta: Vector2 = (stage.hero.position-stage.SPAWN)/stage.PROJECT
			var expected: float = stage.Movement.SPEED * 12.0 / 60.0
			assert(delta.distance_to(Vector2(x,y).normalized()*expected)<0.01)
			assert(signf(stage.hero.scale.x)==x)
			key(horizontal,false)
			assert(stage.input_axis()==Vector2(0,y))
			key(vertical,false)
			assert(stage.input_axis()==Vector2.ZERO)
	stage.hero.position = stage.SPAWN
	print("OK: WASD and arrows, diagonal movement, speed, facing and key release")

func click_npc(stage, at: Vector2) -> void:
	stage.layout()
	click_at(stage, (root.canvas_transform * (at - Vector2(0,90))) / stage.hud.scale)

func click_maki_service(stage, service: int) -> void:
	click_npc(stage, stage.MAKI)
	assert(stage.dialogue and stage.speaker == stage.Npc.VENDOR and not stage.shop_open)
	click_at(stage, stage.hud.service_button(service).get_center())
	assert(stage.shop_open and not stage.dialogue)

func click_at(stage, point: Vector2, button:=MOUSE_BUTTON_LEFT):
	var event := InputEventMouseButton.new()
	event.position = point*stage.hud.scale
	event.button_index = button
	for state in [true,false]:
		event.pressed = state
		stage._unhandled_input(event)

func hover_at(stage, point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point * stage.hud.scale
	stage._unhandled_input(motion)

func check_legacy_save() -> void:
	var path := test_dir + "/legacy.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("hunt", "level", 7)
	legacy.set_value("hunt", "armor", 2)
	legacy.set_value("other", "keep", "original")
	assert(legacy.save(path) == OK)
	var save := HuntSave.new(path)
	assert(save.progress.max_life == 216 and save.progress.level == 7)
	assert(save.progress.free_points == 18 and save.progress.allocated.is_empty())
	assert(not save.progress.tutorial.accept_training())
	assert(save.progress.record_hit(true, 3))
	assert(save.checkpoint() == OK)
	var restored := HuntSave.new(path)
	assert(restored.load_error == OK and restored.progress.tutorial.progress == 2)
	assert(not restored.progress.tutorial.accept_training() and restored.progress.tutorial.progress == 2)
	assert(restored.progress.record_hit(true, 5))
	assert(restored.progress.exp == 25 and restored.checkpoint() == OK)
	assert(legacy.load(path) == OK)
	assert(legacy.get_value("other", "keep") == "original" and legacy.get_value("hunt", "armor") == 2)
	assert(legacy.get_value("campus_progress", "class_id") == "brawler")
	legacy.erase_section_key("campus_progress", "yen")
	legacy.erase_section_key("campus_progress", "gear")
	legacy.erase_section_key("campus_progress", "gear_levels")
	legacy.erase_section_key("campus_progress", "equipped")
	legacy.erase_section_key("campus_progress", "bag_upgrades")
	for key in ["lessons","imprint","imprint_until","potential","exp_required"]:
		legacy.erase_section_key("campus_progress",key)
	assert(legacy.save(path) == OK)
	var pre_economy := HuntSave.new(path)
	assert(pre_economy.progress.lessons.learned.is_empty() and pre_economy.progress.tools.remaining() == 0)
	assert(pre_economy.load_error == OK and pre_economy.progress.yen == 0)
	assert(pre_economy.progress.bag_capacity == 32)
	assert(pre_economy.progress.gear.owned == ["wraps"] and pre_economy.progress.gear.equipped.is_empty())
	assert(pre_economy.progress.max_life == 216)
	assert(pre_economy.progress.free_points == 18 and pre_economy.progress.allocated.is_empty())
	assert(pre_economy.progress.exp == 25 and pre_economy.progress.tutorial.progress == 3)
	legacy.set_value("campus_progress", "bag_upgrades", -1)
	assert(legacy.save(path) == OK)
	assert(HuntSave.new(path).load_error == ERR_INVALID_DATA)
	legacy.erase_section_key("campus_progress", "bag_upgrades")
	legacy.set_value("campus_progress", "version", 999)
	assert(legacy.save(path) == OK)
	var future := HuntSave.new(path)
	assert(future.load_error != OK and future.checkpoint() != OK)
	assert(legacy.load(path) == OK and legacy.get_value("campus_progress", "version") == 999)
	DirAccess.remove_absolute(path)
	print("OK: legacy armor, level, unknown keys, tutorial resume and future save protection")

# Ignore almost transparent fringe pixels around the painted silhouette.
func opaque_rows(image: Image, region: Rect2i) -> Vector2i:
	var rows := Vector2i(region.size.y, -1)
	for y in region.size.y:
		for x in range(0,region.size.x,3):
			if image.get_pixel(region.position.x + x, region.position.y + y).a >= 0.5:
				rows.x = mini(rows.x, y)
				rows.y = y
				break
	return rows

func check_npc_art(stage) -> void:
	assert(stage.GOJO.y == stage.MAKI.y and stage.IJICHI.y == stage.GOJO.y)
	assert(stage.get_node("CoordinatorShadow").position == stage.IJICHI)
	assert(stage.get_node("TeacherShadow").position == stage.GOJO)
	assert(stage.get_node("VendorShadow").position == stage.MAKI)
	var sheet = stage.NPC_ART
	assert(sheet.validation_error(stage.NPC_POSITIONS.size()).is_empty())
	assert(not sheet.frame_rects[0].intersects(sheet.frame_rects[1]))
	var guard := Hero.ATLAS
	var pose := opaque_rows(guard.texture.get_image(), guard.frame_rects[0])
	var player_height: float = (pose.y - pose.x + 1) * guard.frame_scale(0) * stage.Movement.HERO_SCALE
	var source: Image = sheet.texture.get_image()
	for i in sheet.frame_rects.size():
		var sprite: Sprite2D = stage.get_node(["Gojo","Maki","Coordinator"][i])
		assert(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		var frame: AtlasTexture = sprite.texture
		assert(frame.atlas == sheet.texture and frame.region == Rect2(sheet.frame_rects[i]))
		assert(sprite.scale.is_equal_approx(Vector2.ONE * sheet.scale))
		var anchor: Vector2 = sheet.foot_anchors[i] - frame.region.position
		assert(is_equal_approx(anchor.x * 2, frame.region.size.x))
		assert(sprite.to_global(sprite.offset + anchor).is_equal_approx(stage.NPC_POSITIONS[i]))
		var visible := opaque_rows(source, sheet.frame_rects[i])
		assert(absf((visible.y - visible.x + 1) * sprite.scale.y - player_height) < player_height * 0.10)
		assert(absf(visible.y - anchor.y) * sprite.scale.y < 4.0)
	print("OK: uniform NPC scale, height relative to Yuji and centered foot anchors")

# Returns the EXP gained from one hit by a hero at the start of the given level.
func gain_from_hit(stage, actor, hero_level: int, damage: int) -> int:
	stage.progress.level = hero_level
	stage.progress.exp = 0
	stage.progress.exp_cents = 0
	actor.reset()
	actor.take_hit(damage)
	assert(actor.hp < actor.max_hp and stage.progress.level == hero_level)
	return stage.progress.exp

func check_area_levels(stage) -> void:
	var story = stage.progress.story
	var levels := {1: [1, 5], stage.SHRINE: [5, 10], story.ROPPONGI: [10, 15], story.EISHU: [15, 20], story.JOGO: [20, 25]}
	for area in levels:
		stage.transfer(area)
		assert(stage.map_index == area)
		for actor in stage.targets:
			# Energy vents are objectives, so they have no level and give no EXP.
			var is_vent: bool = area == story.JOGO and actor.kind == actor.Kind.VENT
			if not is_vent:
				assert(not actor.title.is_empty() and actor.portrait != null)
				assert(Rect2(Vector2.ZERO, actor.portrait.atlas.get_size()).encloses(actor.portrait.region))
			assert(actor.level == (0 if is_vent else levels[area][int(actor.boss)]))
		var mob = stage.targets[0]
		assert(gain_from_hit(stage, mob, mob.level, mob.max_hp / 2) == 5)
	print("OK: enemy levels and half HP EXP in all five areas")

func check_level_gap(stage) -> void:
	var story = stage.progress.story
	# Each case is area, boss, hero level and the EXP for a full kill.
	var cases := [
		[1, false, 1, 10], [1, false, 2, 10], [1, false, 11, 10], [1, false, 12, 0],
		[1, true, 1, 60], [1, true, 3, 55], [1, true, 5, 50], [1, true, 15, 50], [1, true, 16, 0],
		[stage.SHRINE, false, 1, 12],
		[story.EISHU, false, 5, 15], [story.EISHU, false, 4, 0],
	]
	for case in cases:
		stage.transfer(case[0])
		var actor = stage.targets.back() if case[1] else stage.targets[0]
		assert(gain_from_hit(stage, actor, case[2], actor.max_hp) == case[3])
		assert(actor.hp == 0)
	print("OK: 5% EXP per higher enemy level, both 10/11 limits and damage at every gap")

func check_damage_exp(stage) -> void:
	stage.transfer(1)
	var progress = stage.progress
	var mob = stage.targets[0]
	for case in [[mob, 10], [stage.targets.back(), 60]]:
		var actor = case[0]
		var reward: int = case[1]
		progress.level = 1
		progress.exp = 0
		progress.exp_cents = 0
		actor.reset()
		for dealt in range(1, actor.max_hp + 1):
			var before: int = progress.exp
			actor.take_hit(1)
			assert(progress.exp >= before and absf(progress.exp - float(reward) * dealt / actor.max_hp) < 1.0)
		assert(actor.hp == 0 and progress.exp == reward)
	print("OK: single damage hits add up to the exact mob and boss EXP")

	assert(gain_from_hit(stage, mob, 1, 9999) == 10)
	mob.take_hit(9999)
	assert(progress.exp == 10)
	assert(gain_from_hit(stage, mob, 1, mob.max_hp - 1) <= 10)
	mob.take_hit(9999)
	assert(mob.hp == 0 and progress.exp == 10)
	assert(gain_from_hit(stage, mob, 1, mob.max_hp / 2) == 5)
	mob.echo_timer = 0.01
	mob.echo_damage = 9999
	for i in 2: mob.tick(0.02, stage.hero.position.y)
	assert(mob.hp == 0 and progress.exp == 10)
	# A new life starts from zero, including after a partial fight.
	assert(gain_from_hit(stage, mob, 1, mob.max_hp / 2) == 5)
	mob.reset()
	mob.take_hit(9999)
	assert(progress.exp == 15)
	print("OK: overkill, dead target, echo and reset count only HP actually lost")

func check_punch_audio() -> void:
	var stage := create_test_stage(test_dir + "/punch.cfg")
	var sound := stage.settings
	assert(sound.impacts.size() == 3)
	stage.hero.position = Vector2.ZERO
	stage.cast(0)
	assert(sound.effects.stream == preload("res://world/audio/swing.wav"))
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(sound.next_impact == 0)
	stage.hero.action = -1
	var post = stage.targets[0]
	stage.hero.position = post.position - Vector2(125, 0)
	stage.cast(2)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	stage.check_hit()
	assert(sound.next_impact == 1 and sound.impacts[0].stream == sound.POST[1])
	post.tick(stage.hero.ECHO_DELAY, stage.hero.position.y)
	assert(sound.next_impact == 2 and sound.impacts[1].stream == sound.POST[1])
	stage.transfer(1)
	stage.hero.action = 0
	stage.targets[0].take_hit(1)
	assert(sound.next_impact == 0 and sound.impacts[2].stream == sound.PUNCH[0])
	stage.targets[0].take_hit(1, true)
	assert(sound.impacts[0].stream == sound.PUNCH[1])
	sound.set_audio({"music": 25, "effects": 0})
	stage.targets[0].take_hit(1)
	assert(sound.next_impact == 1 and sound.impacts[0].volume_linear == 0)
	stage.free()
	print("OK: swing, miss, training post, delayed hit, impact pool and mute")

func check_critical_hits() -> void:
	assert(is_equal_approx(COMBAT_PROFILE.critical_chance, 0.05))
	var stage := create_test_stage(test_dir + "/critical.cfg")
	var notice := stage.hud.growth
	var target = stage.targets[0]
	stage.hero.position = target.position - Vector2(125, 0)
	for critical in [false, true]:
		stage.combat.profile.critical_chance = 1.0 if critical else 0.0
		stage.hero.cast(2)
		stage.hero.elapsed = stage.hero.impact_time()
		stage.check_hit()
		assert(notice.hits.back().critical == critical)
		assert(notice.hits.back().label == ("26" if critical else "13"))
		target.tick(stage.hero.ECHO_DELAY, stage.hero.position.y)
		assert(notice.hits.back().critical == critical)
		assert(notice.hits.back().label == ("36" if critical else "18"))
	assert(notice.hits.size() == 4 and notice.exp_time == 0)
	for i in range(1, notice.hits.size()):
		assert(notice.hits[i].at.y - notice.hits[i-1].at.y >= 36)
	stage.transfer(1)
	assert(notice.hits.is_empty())
	var mob = stage.targets[0]
	mob.hp = 3
	mob.take_hit(100, true)
	mob.take_hit(5)
	assert(notice.hits.size() == 1 and notice.hits[0].label == "3")
	assert(notice.exp_gain > 0 and is_equal_approx(notice.exp_gain, stage.progress.current_exp))
	notice.tick(2)
	assert(notice.hits.is_empty() and notice.exp_time == 0)
	stage.free()
	print("OK: critical and regular hits, echoes, HP cap, EXP feedback and expiry")

func check_enemy_exp() -> void:
	var stage = create_test_stage(test_dir + "/enemy_exp.cfg")
	var progress = stage.progress
	var story = progress.story
	stage.training = progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.quests.counts[progress.quests.MAIN.id] = 0
	# Finished chapters unlock every area without changing the story on each kill.
	assert(story.restore({"id": "jogo", "step": story.Step.COMPLETE}, true))
	check_area_levels(stage)
	check_level_gap(stage)
	check_damage_exp(stage)
	var mob = stage.targets[0]
	mob.reset()
	mob.take_hit(1)
	var partial: float = progress.current_exp
	assert(partial > 15 and partial < 16 and stage.exp_save_in > 0)
	# Closing the stage flushes pending EXP, so delete the save afterwards.
	var save_path: String = stage.save_path
	stage.free()
	var restored := HuntSave.new(save_path)
	assert(restored.load_error == OK and restored.progress.current_exp == partial)
	print("OK: partial damage EXP survives leaving mid-fight")
	DirAccess.remove_absolute(save_path)

func check_accounts() -> void:
	var folder := test_dir + "/accounts"
	assert(DirAccess.make_dir_absolute(folder) == OK)
	var password := "mat-khau-gia-01"
	var accounts = LocalAccounts.new(folder)
	assert(not accounts.authenticate("test_yuji", password, false).is_empty())
	assert(accounts.authenticate("test_yuji", password, true) == "")
	assert(accounts.create_character("Nguyễn Ánh") == "" and accounts.nickname == "Nguyễn Ánh")
	var first_path: String = accounts.save_path
	assert(ProjectSettings.globalize_path(first_path).begins_with(ProjectSettings.globalize_path(folder)))
	var first := HuntSave.new(first_path)
	first.progress.yen = 77
	assert(first.checkpoint() == OK)

	# New instances read from disk, as they would after restarting the game.
	accounts = LocalAccounts.new(folder)
	assert(not accounts.authenticate("test_yuji", "mat-khau-gia-02", true).is_empty())
	accounts = LocalAccounts.new(folder)
	assert(not accounts.authenticate("test_yuji", "mat-khau-gia-02", false).is_empty())
	assert(accounts.nickname != "Nguyễn Ánh" and accounts.save_path != first_path)
	assert(accounts.authenticate("test_yuji", password, false) == "")
	assert(accounts.nickname == "Nguyễn Ánh" and accounts.save_path == first_path)
	assert(HuntSave.new(accounts.save_path).progress.yen == 77)
	print("OK: account registration, duplicate, wrong password, Vietnamese name and login after restart")

	accounts = LocalAccounts.new(folder)
	assert(accounts.authenticate("test_maki", "mat-khau-gia-03", true) == "")
	assert(accounts.create_character("Trần Đức") == "" and accounts.nickname == "Trần Đức")
	assert(accounts.save_path != first_path)
	var second := HuntSave.new(accounts.save_path)
	assert(second.load_error == OK and second.progress.yen == 0 and second.progress.level == 1)
	second.progress.yen = 5
	assert(second.checkpoint() == OK)
	assert(HuntSave.new(first_path).progress.yen == 77 and HuntSave.new(accounts.save_path).progress.yen == 5)
	remove_folder(folder)
	print("OK: a new account starts a fresh save without changing the first one")

func remove_folder(path: String) -> void:
	for folder in DirAccess.get_directories_at(path): remove_folder(path + "/" + folder)
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

func check_growth() -> void:
	var rules := HuntSave.Progress.GROWTH
	assert(rules.validation_error().is_empty() and rules.required_exp(1) == 100)
	assert(rules.required_exp(11) == 960)
	var bad = rules.duplicate()
	bad.exp_steps = PackedInt32Array([100,100])
	assert(not bad.validation_error().is_empty())
	bad = rules.duplicate()
	bad.points_per_level = 0
	assert(not bad.validation_error().is_empty())
	var progress := HuntSave.Progress.new()
	progress._gain_exp(466)
	assert(progress.level == 4 and progress.exp == 16 and progress.free_points == 9)
	print("OK: growth table validation, overflow and multiple levels")

	var stage := create_test_stage(test_dir + "/growth.cfg")
	progress = stage.progress
	stage.targets[0].take_hit(999)
	assert(progress.exp == 0)
	stage.transfer()
	var mob = stage.targets[0]
	mob.take_hit(mob.hp / 2)
	assert(progress.exp == 5)
	mob.echo_timer = 0.01
	mob.echo_damage = mob.hp
	mob.tick(0.02,stage.hero.position.y)
	mob.take_hit(999)
	assert(progress.exp == 10 and HuntSave.new(stage.save_path).progress.exp == 10)
	assert(stage.encounters.tick_respawn(5.1,false))
	mob.take_hit(999)
	stage.targets.back().take_hit(999)
	assert(progress.exp == 80 and stage.remaining_spawns() == 11)
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	assert(progress.try_clear_forest(0) and not progress.try_clear_forest(0))
	stage.checkpoint()
	assert(stage.level == 2 and progress.exp == 80 and progress.free_points == 3)
	assert(stage.hud.growth.levels == 1 and stage.max_life == 112)
	progress._gain_exp(195)
	stage.checkpoint()
	assert(progress.level == 3 and progress.exp == 125 and progress.free_points == 6)
	print("OK: dummy, half HP, echo kill, respawn, boss, quest and level-up notice")

	assert(stage.allocate_potential({"strength":1}) == ERR_UNAVAILABLE)
	var bag = stage.hud.bag
	var ui = bag.character.potential
	var p: Vector2 = bag.origin()
	bag.toggle(bag.Filter.ALL,bag.View.CHARACTER)
	var panel = bag.character
	var stats: Dictionary = panel.stats(stage)
	assert(stats["Sinh lực"] == "%d / %d" % [stage.life, stage.max_life])
	assert(stats["Công cộng thêm"] == "+%d" % progress.combat_bonus("attack"))
	var list_center: Vector2 = p + panel.LIST.get_center()
	click_at(stage, p + Vector2(200, 300), MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first_row == 0)
	for i in 5: click_at(stage, list_center, MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first_row == stats.size() - panel.VISIBLE_ROWS and panel.first_row > 0)
	click_at(stage, list_center, MOUSE_BUTTON_WHEEL_UP)
	assert(panel.first_row == stats.size() - panel.VISIBLE_ROWS - 1)
	click_at(stage,ui.tab(p,true).get_center())
	click_at(stage, list_center, MOUSE_BUTTON_WHEEL_DOWN)
	assert(ui.editing and panel.first_row == 0 and ui.pending.is_empty())
	print("OK: character stats, scroll bounds, tab reset and potential isolation")
	for invalid in [{"strength":-1},{"strength":4,"spirit":3},{"hack":1},{"agility":1.5},{}]:
		assert(stage.allocate_potential(invalid) == ERR_INVALID_PARAMETER)
	for i in 9:
		click_at(stage,ui.adjust_button(p,0,true).get_center())
	assert(ui.remaining(progress) == 0 and ui.pending.strength == 6 and progress.free_points == 6)
	click_at(stage,ui.adjust_button(p,0,false).get_center())
	assert(ui.pending.strength == 5)
	click_at(stage,ui.action(p,false).get_center())
	assert(ui.pending.is_empty() and progress.combat_bonus("attack") == 0)
	for i in 4:
		click_at(stage,ui.adjust_button(p,i,true).get_center())
	assert(ui.remaining(progress) == 2 and progress.allocated.is_empty())
	await process_frame
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,ui.action(p,true).get_center())
	assert(progress.allocated.is_empty() and ui.pending.size() == 4 and stage.max_life == 124)
	stage.save.load_error = OK
	click_at(stage,ui.action(p,true).get_center())
	click_at(stage,ui.action(p,true).get_center())
	assert(progress.free_points == 2 and ui.pending.is_empty())
	assert(progress.combat_bonus("attack") == 1 and progress.max_energy == 105)
	assert(stage.max_life == 132 and stage.life == 124 and progress.speed_bonus == 2)
	click_at(stage,ui.adjust_button(p,0,true).get_center())
	press_in_scene(stage, KEY_ESCAPE)
	assert(ui.pending.is_empty() and progress.free_points == 2)
	stage.hero.action = -1
	var start: Vector2 = stage.hero.position
	stage.destination = start + Vector2(500,0)
	stage.move_player(0.25)
	assert(is_equal_approx(stage.hero.position.x - start.x, (stage.Movement.SPEED + progress.speed_bonus) * 0.25))
	stage.transfer()
	var dummy = stage.targets[0]
	stage.hero.position = dummy.position - Vector2(125,0)
	stage.movement.facing = 1
	stage.hero.cast(0)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(dummy.hp == dummy.max_hp - 11)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.load_error == OK and restored.progress.allocated == progress.allocated)
	assert(restored.progress.free_points == 2 and restored.progress.exp == 125)
	var file := ConfigFile.new()
	assert(file.load(stage.save_path) == OK)
	# A lower threshold on reload carries EXP forward, preserving prior allocations.
	file.set_value("campus_progress","exp_required", 400)
	file.set_value("campus_progress","exp", 213)
	assert(file.save(stage.save_path) == OK)
	var rebalanced := HuntSave.new(stage.save_path)
	assert(rebalanced.load_error == OK and rebalanced.progress.level == 4 and rebalanced.progress.exp == 13)
	assert(rebalanced.progress.free_points == 5 and rebalanced.progress.allocated == progress.allocated)
	assert(rebalanced.checkpoint() == OK and HuntSave.new(stage.save_path).progress.free_points == 5)
	print("OK: lower EXP threshold preserves points, overflow and melee damage")
	file.set_value("campus_progress","potential",{"earned":6,"allocated":{"strength":7}})
	assert(file.save(stage.save_path) == OK)
	var invalid_save := HuntSave.new(stage.save_path)
	assert(invalid_save.load_error == ERR_INVALID_DATA and invalid_save.checkpoint() != OK)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: potential preview, limits, cancel, rollback, stat effects, save and reload")

func check_skill_cooldowns() -> void:
	var stage := create_test_stage(test_dir + "/cooldowns.cfg")
	var hero := stage.hero
	stage.energy = 0
	stage.cast(1)
	assert(hero.cooldown(1) == 0 and hero.action == -1)
	stage.energy = 100
	for slot in range(1, 5):
		stage.cast(slot)
		assert(hero.action == slot + 2)
		stage.cast(slot)
		assert(stage.queued_skill == 0)
		hero.pose(0.3, 0, false)
		hero.pose(0.5, 0, false)
		var energy: float = stage.energy
		stage.cast(slot)
		assert(hero.action == -1 and stage.energy == energy)
	hero.position = stage.training_post_position - Vector2(250, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.toggle_auto()
	stage.move_player(0.01)
	assert(stage.destination.is_finite() and hero.action == -1)
	hero.position = stage.training_post_position - Vector2(hero.STRIKE_GAP, 0)
	stage.move_player(0.01)
	assert(hero.action == 0)
	stage.toggle_auto()
	assert(hero.cooldown(1) > 0)
	for slot in range(1, 5):
		hero.pose(hero.cooldown(slot) - 0.01, 0, false)
		stage.energy = 100
		stage.cast(slot)
		assert(hero.action == -1 and stage.energy == 100)
		hero.pose(hero.cooldown(slot), 0, false)
		stage.cast(slot)
		assert(hero.action == slot + 2)
	stage.free()
	print("OK: repeated skills blocked during cast and recovery")

func check_energy_cloak() -> void:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/cloak.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	var hero = stage.hero
	var cloak = stage.energy_cloak
	var sprite = stage.get_node("Sprite")
	var child_count: int = sprite.get_child_count()
	assert(sprite.material == null and cloak is ShaderMaterial)
	stage.cast(4)
	assert(stage.energy == 75)
	hero.pose(hero.impact_time() - 0.01, 0, false)
	stage.layout()
	assert(sprite.material == null and hero.buff == 0)
	hero.pose(0.02, 0, false)
	stage.layout()
	assert(sprite.material == cloak and hero.buff == 60)
	assert(cloak.get_shader_parameter("burst") == 1.0)
	hero.pose(0.49, 0, false)
	stage.layout()
	assert(sprite.material == cloak)
	hero.scale.x = -absf(hero.scale.x)
	for i in 80:
		hero.pose(1.0/60, 6, true)
	stage.layout()
	assert(sprite.material == cloak and cloak.get_shader_parameter("burst") == 0.0)
	assert(sprite.get_child_count() == child_count and hero.rig.run_weight > 0)
	for facing in [-1.0,1.0]:
		hero.scale.x = facing * absf(hero.scale.x)
		for action in 3:
			hero.cast(0)
			hero.pose(hero.impact_time(),0,false)
			stage.layout()
			assert(hero.action == action and cloak.get_shader_parameter("punching"))
			var arm = hero.rig.arms[1 if action == 1 else 0]
			var tip: Vector2 = cloak.get_shader_parameter("knuckles")
			assert(tip.is_equal_approx(arm.end.to_global(Vector2(9,0))-sprite.global_position))
			assert(tip.x*facing > 55 and cloak.get_shader_parameter("contact") == 0.0)
			hero.connected = true
			stage.layout()
			assert(cloak.get_shader_parameter("contact") > 0.99)
			hero.pose(hero.TIMES[action],0,false)
			stage.layout()
			assert(not cloak.get_shader_parameter("punching"))
	for slot in [1, 2, 3]:
		hero.cast(slot)
		var saw_blink := false
		while hero.action >= 0:
			hero.pose(1.0 / 60, 0, false)
			stage.layout()
			assert(hero.buff > 0 and not cloak.get_shader_parameter("punching"))
			assert(sprite.material == (null if hero.vanished() else cloak))
			saw_blink = saw_blink or hero.vanished()
		assert(saw_blink == (slot == 1))
	hero.begin_respawn(true)
	stage.layout()
	assert(sprite.material == null)
	hero.stop_respawn()
	stage.layout()
	assert(sprite.material == cloak)
	hero.buff = 0.01
	hero.cast(2)
	hero.pose(0.005, 0, false)
	stage.layout()
	assert(sprite.material == cloak)
	hero.pose(0.02, 0, false)
	stage.layout()
	assert(sprite.material == null)
	stage.free()
	print("OK: skill 4 body aura, both facing combos, hit glow, run, skills 1-3, revival and expiry")

func wait_for_area(stage, area: int, frame_limit: int) -> void:
	for i in frame_limit:
		stage._physics_process(1.0/60)
		if stage.map_index == area and not stage.transition.visible: break
	assert(stage.map_index == area and not stage.transition.visible)

# Call with the hero already walking to the forest gate.
func check_gate_transition(stage) -> void:
	assert(not stage.transition.visible)
	for i in 120:
		stage._physics_process(1.0/60)
		if stage.transition.visible: break
	assert(stage.transition.visible)
	var hud = stage.hud
	var destination: Vector2 = stage.destination
	# Exclude Escape, which quits the game when nothing blocks it.
	for code in [KEY_I, KEY_M, KEY_Q, KEY_1, KEY_SPACE]: press_in_scene(stage, code)
	for point in [hud.auto_center(), hud.skill_center(1), hud.minimap().get_center(), hud.size_ui() * 0.5]:
		click_at(stage, point)
	assert(stage.transition.visible and stage.destination == destination)
	var arrival: Vector2 = stage.zones[1].gate + Vector2(260, 0)
	key(KEY_D, true)
	for i in 50:
		stage._physics_process(1.0/60)
		if not stage.transition.visible: break
		assert(stage.map_index == 0 or stage.hero.position == arrival)
	key(KEY_D, false)
	assert(not stage.transition.visible and stage.map_index == 1)
	assert(stage.targets.size() == 13 and stage.live_targets().size() == 13 and stage.targets.back().boss)
	assert(not stage.get_node("Gojo").visible and stage.get_node("Portal").position == stage.zones[1].gate)
	# Neither blocked input nor the arrival gate may trigger anything afterwards.
	for i in 30: stage._physics_process(1.0/60)
	assert(stage.map_index == 1 and not stage.transition.visible)
	assert(not hud.bag.open and not hud.atlas.visible and not stage.auto_enabled)
	assert(stage.hero.action == -1 and stage.queued_skill == 0)
	press_in_scene(stage, KEY_I)
	assert(hud.bag.open)
	press_in_scene(stage, KEY_I)
	for area in [0, 1]:
		stage.transfer(area)
		assert(stage.map_index == area and not stage.transition.visible)
	assert(stage.hero.position == arrival)
	print("OK: gate transition blocks input, opens a ready forest and keeps direct transfer immediate")

func check_shrine() -> void:
	var stage = create_test_stage(test_dir + "/shrine.cfg")
	var hud = stage.hud
	var panel = hud.quest_panel
	var q = stage.progress.quests
	var atlas = hud.atlas
	var old_destination: Vector2 = stage.destination
	assert(panel.ICON.size.x == panel.ICON.size.y and panel.ICON.get_center().y > 182)
	click_at(stage,panel.ICON.get_center())
	assert(hud.expanded and not hud.buff_rect().intersects(panel.PANEL))
	click_at(stage,panel.MINIMIZE.get_center())
	assert(not hud.expanded and stage.destination == old_destination)
	click_at(stage,panel.expand_button().get_center())
	assert(hud.expanded and stage.destination == old_destination)
	var right_tab: Vector2 = panel.PANEL.position + Vector2(175, 11)
	var offset: Vector2 = panel.social_offset(hud)
	assert(panel.ICONS.get_width() == 3 * panel.ICONS.get_height())
	assert(panel.ICON.end.y <= panel.LIST.position.y)
	assert(panel.ICON.position.y + offset.y >= panel.PANEL.end.y)
	click_at(stage, right_tab)
	click_at(stage, right_tab + offset)
	assert(panel.daily and panel.guild and panel.social_open)
	click_at(stage, panel.LIST.get_center())
	click_at(stage, panel.LIST.get_center() + offset)
	assert(stage.destination == old_destination and not stage.approaching)
	click_at(stage, panel.MINIMIZE.get_center() + offset)
	assert(hud.expanded and not panel.social_open)
	click_at(stage, panel.MINIMIZE.get_center())
	assert(not hud.expanded and not panel.social_open)
	click_at(stage, panel.expand_button().get_center() + panel.social_offset(hud))
	assert(panel.social_open and not hud.expanded)
	click_at(stage, panel.ICON.get_center())
	click_at(stage, right_tab - Vector2(110, 0))
	assert(hud.expanded and not panel.daily and panel.guild)
	print("OK: quest and social tabs, independent collapse and inactive placeholder clicks")
	stage.transfer(stage.SHRINE)
	assert(stage.map_index == 0 and atlas.zone_title(stage.SHRINE).contains("Khóa"))
	atlas.open_map(true)
	click_at(stage,atlas.position+atlas.link(stage.SHRINE).get_center())
	assert(stage.map_index == 0 and not stage.approaching)
	assert(stage.progress.interact_quest(q.MAIN,stage.save.checkpoint) == ERR_UNAVAILABLE)
	print("OK: square quest widget, minimize, reopen and locked shrine")
	stage.training = 3
	assert(panel.click(hud, panel.LIST.end - Vector2(70, 18)))
	assert(stage.destination == stage.zone.gate and not atlas.visible)
	stage.destination = Vector2.INF
	assert(stage.progress.try_clear_forest(0))
	assert(panel.objectives(stage).size() == 3)
	var point: Vector2 = panel.LIST.end - Vector2(70, 18)
	click_at(stage, Vector2(500, 288), MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first == 0)
	for i in 2: click_at(stage, point, MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first == 1 and stage.destination == Vector2.INF)
	click_at(stage, point)
	assert(stage.heading_to_shop)
	stage.approaching = false
	stage.destination = Vector2.INF
	click_at(stage, point, MOUSE_BUTTON_WHEEL_UP)
	assert(panel.first == 0)
	print("OK: quest scroll limits, outside wheel and Maki row after scroll")
	stage.checkpoint()
	var cfg := ConfigFile.new()
	assert(cfg.load(stage.save_path) == OK)
	cfg.erase_section_key("campus_progress", "shrine_quests")
	assert(cfg.save(stage.save_path) == OK)
	var legacy := HuntSave.new(stage.save_path)
	assert(legacy.load_error == OK and legacy.progress.forest_complete and legacy.progress.quests.counts.is_empty())
	var fail := func(): return ERR_CANT_CREATE
	assert(stage.progress.interact_quest(q.MAIN,fail) == ERR_CANT_CREATE and not q.accepted(q.MAIN))
	stage.hero.position = stage.GOJO + Vector2(155,0)
	stage.talk()
	click_at(stage,hud.shrine_button().get_center())
	assert(q.accepted(q.MAIN) and not q.accepted(q.SIDE) and not stage.dialogue)
	assert(atlas.zone_title(stage.SHRINE) == "Đền hoang")
	stage.hero.position = stage.MAKI + Vector2(155,0)
	click_maki_service(stage, hud.shop.Service.QUEST)
	assert(hud.shop.quest_open)
	click_at(stage,hud.shop.quest_action().get_center())
	assert(q.accepted(q.SIDE) and not stage.shop_open)
	stage.transfer()
	stage.targets[0].take_hit(9999)
	stage.targets.back().take_hit(9999)
	assert(q.counts[q.SIDE.id] == 0 and q.counts[q.MAIN.id] == 0)
	stage.transfer()
	stage.hero.position = stage.GOJO + Vector2(155,0)
	atlas.open_map(true)
	click_at(stage,atlas.position+atlas.link(stage.SHRINE).get_center())
	assert(not stage.dialogue and stage.destination == stage.SHRINE_GATE)
	wait_for_area(stage, stage.SHRINE, 350)
	assert(stage.map_index == stage.SHRINE and not stage.get_node("Gojo").visible)
	var boss = stage.targets.back()
	assert(boss.boss and boss.boss_name == q.MAIN.title)
	click_at(stage, panel.LIST.position + Vector2(120, panel.ROW_HEIGHT / 2))
	assert(stage.destination == boss.position - Vector2(130,0))
	stage.targets[0].take_hit(9999)
	var saved := HuntSave.new(stage.save_path)
	assert(saved.load_error == OK and saved.progress.quests.counts[q.SIDE.id] == 1)
	print("OK: old save, Gojo, Maki, world route, forest exclusion and partial shrine save")
	for i in range(1,q.SIDE.goal):
		stage.targets[i].take_hit(9999)
	assert(q.ready(q.SIDE) and not q.ready(q.MAIN))
	boss.take_hit(9999)
	assert(q.ready(q.MAIN))
	stage.encounters.tick_respawn(12.1,false)
	assert(boss.hp == boss.max_hp)
	boss.take_hit(9999)
	assert(q.counts[q.MAIN.id] == q.MAIN.goal)
	stage.transfer()
	assert(stage.map_index == 0 and stage.hero.position == stage.SHRINE_GATE + Vector2(260, 0))
	var before := [stage.level,stage.progress.exp,stage.progress.yen,stage.progress.free_points]
	assert(stage.progress.interact_quest(q.MAIN,fail) == ERR_CANT_CREATE)
	assert(q.ready(q.MAIN) and before == [stage.level,stage.progress.exp,stage.progress.yen,stage.progress.free_points])
	stage.hero.position = stage.GOJO + Vector2(155,0)
	stage.talk()
	click_at(stage,hud.shrine_button().get_center())
	assert(q.paid(q.MAIN) and stage.max_life == stage.progress.max_life)
	stage.hero.position = stage.MAKI + Vector2(155,0)
	click_maki_service(stage, hud.shop.Service.QUEST)
	click_at(stage,hud.shop.quest_action().get_center())
	saved = HuntSave.new(stage.save_path)
	assert(saved.load_error == OK and saved.progress.quests.paid(q.MAIN) and saved.progress.quests.paid(q.SIDE))
	assert(saved.progress.yen == before[2] + q.MAIN.yen + q.SIDE.yen)
	stage.transfer(stage.SHRINE)
	stage.economy.rng.seed = 1234
	stage.toggle_auto()
	for i in 8500:
		stage._physics_process(1.0/60)
		if stage.revival.waiting or stage.encounters.defeated.has(stage.targets.size()-1): break
	assert(stage.encounters.defeated.has(stage.targets.size()-1) and stage.progress.yen > saved.progress.yen)
	assert(q.paid(q.MAIN) and q.paid(q.SIDE))
	print("OK: shrine auto combat, loot and boss after turn-in")
	for quest in q.ALL:
		assert(saved.progress.interact_quest(quest,saved.checkpoint) == ERR_UNAVAILABLE)
	assert(cfg.load(stage.save_path) == OK)
	cfg.set_value("campus_progress","shrine_quests",{q.MAIN.id: -2})
	assert(cfg.save(stage.save_path) == OK)
	assert(HuntSave.new(stage.save_path).load_error == ERR_INVALID_DATA)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: independent shrine quests, boss respawn, rollback, unique rewards and corruption guard")

func check_story() -> void:
	var stage = create_test_stage(test_dir + "/story.cfg")
	var s = stage.progress.story
	var hud = stage.hud
	var fail := func(): return ERR_CANT_CREATE
	assert(s.valid() and stage.progress.interact_story(fail) == ERR_UNAVAILABLE)
	var invalid_wave = load("res://world/eishu.tres").duplicate(true)
	invalid_wave.spawns.reverse()
	assert(not invalid_wave.validation_error().is_empty())
	var invalid_rules = load("res://world/finger_bearer.tres").duplicate()
	invalid_rules.fan_charge = 0
	assert(not invalid_rules.valid())
	var invalid_mission = s.current.duplicate()
	invalid_mission.encounter = PackedStringArray()
	assert(not invalid_mission.valid())
	print("OK: invalid mission, spawn order and attack data rejected")
	stage.transfer(s.EISHU)
	assert(stage.map_index == 0 and stage.zone_locked(s.EISHU))
	stage.training = 3
	assert(stage.progress.interact_story(fail) == ERR_CANT_CREATE and s.step == s.Step.OFFER)
	stage.hero.position = stage.GOJO + Vector2(150,0)
	stage.talk()
	click_at(stage,hud.choice().get_center())
	assert(stage.map_index == s.ROPPONGI and not stage.progress.forest_complete)
	assert(s.step == s.Step.SEARCH and not stage.targets.back().hp and stage.live_targets().size() == 3)
	assert(not stage.get_node("Gojo").visible and not stage.get_node("Maki").visible)
	stage.targets[0].take_hit(100)
	assert(s.step == s.Step.BOSS and stage.targets.back().hp > 0)
	assert(stage.director.scene == stage.director.Scene.ENCOUNTER)
	click_at(stage,stage.director.button(hud).get_center())
	assert(stage.director.scene == stage.director.Scene.NONE)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.load_error == OK and restored.progress.story.step == s.Step.BOSS)
	stage.transfer()
	stage.transfer(s.ROPPONGI)
	assert(stage.live_targets().size() == 1 and stage.targets.back().boss)
	stage.targets.back().take_hit(900)
	assert(s.step == s.Step.REPORT and stage.director.scene == stage.director.Scene.RESCUE)
	for i in 2: click_at(stage,stage.director.button(hud).get_center())
	assert(stage.director.scene == stage.director.Scene.NONE)
	stage.transfer()
	var before: int = stage.progress.yen
	assert(stage.progress.interact_story(fail) == ERR_CANT_CREATE and s.step == s.Step.REPORT)
	assert(stage.progress.yen == before and not s.unlocked(s.EISHU))
	stage.hero.position = stage.GOJO + Vector2(150,0)
	stage.talk()
	stage.choose_training()
	assert(stage.progress.yen == before+s.chapters[0].yen and s.step == s.Step.OFFER)
	assert(s.current.area == s.EISHU and not s.unlocked(s.EISHU))
	print("OK: solo Roppongi, staged boss, quest recovery, unlock and payout rollback")
	stage.talk()
	stage.choose_training()
	assert(stage.map_index == s.EISHU)
	stage.targets[0].take_hit(100)
	stage.director.proceed()
	var boss = stage.targets.back()
	assert(boss.special != null and boss.boss_name == "Finger Bearer")
	check_special_skills(boss)
	boss.reset()
	boss.take_hit(99999)
	assert(boss.hp == 1 and s.step == s.Step.BOSS)
	boss.pursue(0.1)
	assert(boss.special.held == 0)
	stage.hero.position = boss.position - Vector2(190,0)
	stage.hud.bag.toggle()
	stage._physics_process(0.1)
	assert(boss.special.held == 0)
	stage.hud.bag.toggle()
	stage.safe_time = 0
	stage.life = stage.max_life
	stage.economy.rng.seed = 42
	stage.progress.inventory[Economy.HP] = 1
	stage.toggle_auto()
	for i in 1900:
		if stage.life <= 60 and stage.progress.inventory.has(Economy.HP):
			stage.use_potion(Economy.HP)
		stage._physics_process(1.0/60)
		if stage.revival.waiting or s.step == s.Step.REPORT: break
	print("Eishu: time ",boss.special.held," hp ",stage.life," step ",s.step)
	assert(not stage.revival.waiting and s.step == s.Step.REPORT and boss.hp == 0)
	for i in 2: stage.director.proceed()
	stage.transfer()
	stage.hero.position = stage.GOJO + Vector2(150,0)
	stage.talk()
	stage.choose_training()
	assert(s.step == s.Step.OFFER and s.current.area == s.JOGO and not s.unlocked(s.JOGO))
	restored = HuntSave.new(stage.save_path)
	assert(restored.progress.story.step == s.Step.OFFER and restored.progress.story.current.area == s.JOGO and restored.progress.yen == stage.progress.yen)
	assert(s.restore({"id":"eishu","step":s.Step.COMPLETE,"domain_complete":true},true))
	assert(s.action() == "Đến đường núi" and s.step == s.Step.OFFER)
	hud.atlas.open_map(true)
	click_at(stage,hud.atlas.position+hud.atlas.link(s.EISHU).get_center())
	assert(stage.map_index == s.EISHU and stage.director.replay)
	stage.transfer()
	hud.atlas.open_map(true)
	click_at(stage,hud.atlas.position+hud.atlas.link(s.ROPPONGI).get_center())
	assert(stage.map_index == s.ROPPONGI and stage.director.replay and not hud.atlas.visible)
	stage.targets[0].take_hit(999)
	assert(stage.targets.back().hp > 0)
	stage.targets.back().take_hit(999)
	assert(s.step == s.Step.OFFER and s.current.area == s.JOGO and stage.director.scene == stage.director.Scene.NONE)
	stage.transfer()
	assert(stage.progress.yen == restored.progress.yen)
	assert(not restored.progress.forest_complete and restored.progress.quests.counts.is_empty())
	assert(not s.restore({"id":"eishu","step":99},true))
	assert(not s.restore({"id":"roppongi","step":s.Step.COMPLETE},true))
	var cfg := ConfigFile.new()
	assert(cfg.load(stage.save_path) == OK)
	cfg.erase_section_key("campus_progress","main_story")
	assert(cfg.save(stage.save_path) == OK)
	restored = HuntSave.new(stage.save_path)
	assert(restored.load_error == OK and restored.progress.story.step == s.Step.OFFER and restored.progress.story.chapter == 0)
	assert(restored.progress.yen == stage.progress.yen)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: Eishu survival, pause, solo auto combat, chapter replay guard and legacy migration")

func check_special_skills(boss) -> void:
	var skills = boss.special
	for avoid in [true,false]:
		for nova in [false,true]:
			boss.reset()
			skills = boss.special
			skills.skill = skills.Skill.NOVA if nova else skills.Skill.FAN
			skills.cooldown = 0.0
			var origin := Vector2(-182,0)
			assert(skills.advance(0.01,origin,boss) == 0 and skills.active)
			var hits := 0
			var gap := Vector2(0,336) if avoid else origin
			for i in 130:
				var damage: int = skills.advance(1.0/60,gap,boss)
				if damage > 0:
					assert(skills.elapsed >= skills.charge() and damage == (25 if nova else 18))
					hits += 1
			assert(hits == (0 if avoid else 1))
	boss.reset()
	skills = boss.special
	skills.held = skills.HOLD/2
	skills.cooldown = 0.0
	skills.advance(0.01,Vector2.LEFT*120,boss)
	assert(skills.active and skills.empowered and skills.lanes() == 2)
	# Every eruption shard must remain non-degenerate throughout the blast.
	for frame in 33:
		for i in 16:
			var triangle: PackedVector2Array = skills.shard_points(i,frame/33.0)
			assert(Geometry2D.triangulate_polygon(triangle).size() == 3)
	print("OK: telegraph lock, fan spread, safe movement and one hit per special")

func check_jogo_attacks(stage) -> void:
	var actor = stage.targets.back()
	var origin: Vector2 = actor.position
	var target := origin-Vector2(500,0)
	for fps in [30,60,120]:
		for skill in ["jet","claw","bug","flock","rock"]:
			for dodge in [false,true]:
				var sim = stage.Trial.new()
				var end := origin-Vector2(900,0) if skill=="jet" else target
				sim.cast(actor,skill,origin,end,0.7,0.67)
				var attack: Dictionary=sim.casts[0]
				var total := 0
				for tick in int(1.4*fps):
					attack.age = float(tick)/fps
					var pos := target+Vector2(0,155) if dodge and attack.age>0.5 else target
					total += sim.strike(attack,pos)
					if attack.age<0.7: assert(total==0)
				assert(total==(0 if dodge else 23 if skill in ["rock","jet"] else 14))
	print("OK: Jogo and road enemies, 30 hit/dodge cases at 30/60/120 Hz")

func check_jogo() -> void:
	var stage = create_test_stage(test_dir + "/jogo.cfg")
	var s = stage.progress.story
	var hud = stage.hud
	var phases = stage.Trial.Phase
	var fail := func(): return ERR_CANT_CREATE
	stage.training = 3
	assert(not s.restore({"id":"eishu","step":s.Step.COMPLETE},false))
	stage.transfer(s.JOGO)
	assert(stage.map_index == 0 and stage.zone_locked(s.JOGO))
	# Load an actual save from before the addition of chapter four.
	stage.checkpoint()
	var cfg := ConfigFile.new()
	assert(cfg.load(stage.save_path)==OK)
	cfg.set_value("campus_progress","main_story",{"id":"eishu","step":s.Step.COMPLETE})
	assert(cfg.save(stage.save_path)==OK)
	var legacy = HuntSave.new(stage.save_path)
	assert(legacy.load_error==OK and legacy.progress.story.current.area==s.JOGO)
	assert(legacy.progress.story.step==s.Step.OFFER and legacy.progress.yen==stage.progress.yen)
	assert(s.restore(legacy.progress.story.snapshot(),true))
	assert(stage.progress.interact_story(fail)==ERR_CANT_CREATE and s.step==s.Step.OFFER)
	stage.hero.position=stage.GOJO+Vector2(150,0)
	stage.talk()
	click_at(stage,hud.choice().get_center())
	assert(stage.map_index==s.JOGO and stage.hero.position==Vector2(590,1050))
	assert(stage.get_node("Interface/HUD")==hud and stage.live_targets().keys()==[0,1])
	assert(stage.trial.phase==phases.ROAD and stage.director.scene==stage.director.Scene.NONE)
	assert(stage.constrain(Vector2.ZERO)==stage.YARD.position and stage.constrain(stage.MAP_SIZE)==Vector2(3324,1550))
	assert(stage.zones[0].background.get_size()==stage.zones[s.JOGO].background.get_size() and stage.TrialFX.DOMAIN.get_size()==stage.zones[0].background.get_size())
	var yen: int=stage.progress.yen
	var xp: int=stage.progress.exp
	var stock: Dictionary=stage.progress.inventory.duplicate(true)
	check_jogo_attacks(stage)
	stage.layout()
	stage.cycle_target()
	assert(stage.selected_target==0)
	stage.stop_auto(true)
	stage.safe_time=0
	stage.trial.cooldown=0
	stage._physics_process(0.1)
	assert(stage.trial.casts[0].name=="claw")
	var age: float=stage.trial.casts[0].age
	hud.atlas.open_map(true)
	assert(hud.atlas.link(s.JOGO).end.y<=584 and hud.atlas.link(2).end.y<=584)
	stage._physics_process(1.0)
	assert(stage.trial.casts[0].age==age)
	hud.atlas.hide()
	stage.targets[0].take_hit(900)
	assert(stage.trial.casts.is_empty() and stage.live_targets().keys()==[1])
	stage.targets[1].take_hit(900)
	assert(stage.trial.phase==phases.SEALS and stage.live_targets().keys()==[2,3])
	stage.targets[2].take_hit(900)
	assert(stage.targets.back().hp==0)
	stage.targets[3].take_hit(900)
	assert(stage.trial.phase==phases.BOSS and stage.live_targets().keys()==[4])
	var boss = stage.targets.back()
	stage.hero.position = boss.position-Vector2(545,0)
	stage.trial.cooldown=0
	stage._physics_process(1.0/60)
	assert(stage.trial.casts[0].name=="jet")
	var aim: Vector2=stage.trial.casts[0].b
	stage.hero.position.y-=165
	for i in 105:
		stage._physics_process(1.0/60)
		if not stage.trial.casts.is_empty(): assert(stage.trial.casts[0].b==aim)
		if i%15==0: await process_frame
	assert(stage.life==stage.max_life)
	boss.take_hit(9999)
	assert(boss.hp==1)
	for i in 156:
		stage._physics_process(1.0/60)
		if i%15==0: await process_frame
	assert(stage.trial.domain==1.0 and stage.trial.phase==phases.BOSS)
	for i in 111:
		stage._physics_process(1.0/60)
		await process_frame
	assert(stage.life<stage.max_life and stage.trial.domain==1.0)
	stage.life=1
	for i in 240:
		stage._physics_process(1.0/60)
		if stage.revival.waiting: break
	assert(stage.revival.waiting)
	await process_frame
	stage.revival.choose(stage,true)
	assert(not stage.revival.waiting and stage.trial.domain==0 and stage.trial.casts.is_empty())
	assert(stage.trial.phase==phases.ROAD and stage.live_targets().keys()==[0,1])
	assert(stage.progress.inventory==stock and stage.life==stage.max_life and stage.loot.piles.is_empty())
	print("OK: Jogo migration, gates, two waves, pause, telegraph lock, domain and free retry")
	stage.toggle_auto()
	for i in 3600:
		stage._physics_process(1.0/60)
		if i%30==0: await process_frame
		if stage.revival.waiting or s.step==s.Step.REPORT: break
	print("Jogo Auto: ",stage.trial.phase," HP ",stage.life," targets ",stage.live_targets())
	assert(s.step==s.Step.REPORT and stage.trial.phase==phases.FINISHED and not stage.auto_enabled)
	assert(stage.progress.yen==yen and stage.progress.exp==xp and stage.progress.inventory==stock)
	assert(HuntSave.new(stage.save_path).progress.story.step==s.Step.REPORT)
	stage.transfer()
	assert(stage.map_index==0 and stage.trial.domain==0 and not stage.trial_layers[0].visible)
	assert(stage.progress.interact_story(fail)==ERR_CANT_CREATE and s.step==s.Step.REPORT and stage.progress.yen==yen)
	stage.hero.position=stage.GOJO+Vector2(150,0)
	stage.talk()
	click_at(stage,hud.choice().get_center())
	assert(s.step==s.Step.COMPLETE and stage.progress.yen==yen+s.current.yen)
	assert(stage.progress.interact_story(stage.save.checkpoint)==ERR_UNAVAILABLE)
	assert(HuntSave.new(stage.save_path).progress.story.step==s.Step.COMPLETE)
	stage.talk()
	click_at(stage,hud.choice().get_center())
	assert(stage.map_index==s.JOGO and stage.director.replay)
	for i in 4: stage.targets[i].take_hit(9999)
	stage.trial.domain=1.0
	stage.trial.attack_pattern(stage)
	assert(stage.trial.casts.size()==3)
	stage.transfer()
	assert(stage.trial.casts.is_empty() and stage.trial.events.is_empty() and stage.trial.domain==0)
	assert(stage.get_node("Ground").material==stage.ground_grade)
	hud.atlas.open_map(true)
	click_at(stage,hud.atlas.position+hud.atlas.link(s.JOGO).get_center())
	assert(stage.map_index==s.JOGO and stage.director.replay)
	for target in stage.targets: target.take_hit(9999)
	stage.trial.domain=1.0
	boss.take_hit(1)
	assert(s.step==s.Step.COMPLETE and stage.progress.yen==yen+s.current.yen)
	stage.transfer()
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: S04 Auto, reward rollback, save, replay and return to campus")

func run():
	assert(DirAccess.make_dir_absolute(test_dir) == OK)
	check_legacy_save()
	check_accounts()
	check_shrine()
	check_story()
	await check_jogo()
	await check_enemy_motion()
	await check_dungeon_panel()
	await check_growth()
	check_punch_audio()
	check_critical_hits()
	check_enemy_exp()
	check_zones()
	check_combat_profile()
	check_animation_resources()
	check_skill_cooldowns()
	check_energy_cloak()
	check_revival()
	await check_targeting()
	var stage = create_test_stage(test_dir + "/hunt.cfg")
	check_npc_art(stage)
	check_locomotion(stage)
	check_skeletal_combo(stage)
	check_reactions()
	check_respawn_effect()
	await process_frame
	stage._physics_process(1.0/60)
	assert(stage.has_node("Interface/HUD") and not stage.has_node("Field"))
	await snap("campus")
	var hud = stage.hud
	for slot in range(1,5):
		var pos: Vector2 = hud.skill_center(slot)
		assert(is_equal_approx(pos.distance_to(hud.skill_center(0)),hud.ARC_RADIUS))
		assert(hud.over_skill(slot,hud.key_rect(slot).get_center()))
		assert(Rect2(Vector2.ZERO,hud.size_ui()).encloses(hud.key_rect(slot)))
		if slot>1:
			assert(is_equal_approx(pos.distance_to(hud.skill_center(slot-1)),2*hud.ARC_RADIUS*sin(deg_to_rad(hud.ARC_STEP/2))))
	print("OK: radial alignment and key hit areas")
	await check_shortcuts(stage)
	for old_key in [KEY_J,KEY_ENTER]:
		key(old_key,true)
		stage._physics_process(1.0/60)
		key(old_key,false)
		assert(stage.hero.action==-1)
	key(KEY_SPACE,true)
	var combo_frames := {}
	for frame in 52:
		stage._physics_process(1.0/60)
		if stage.hero.action>=0: combo_frames[stage.hero.action] = true
		if frame==8:
			await snap("punch")
			# Window focus changes during capture can release simulated keys.
			if not Input.is_key_pressed(KEY_SPACE): key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	for frame in 35: stage._physics_process(1.0/60)
	assert(combo_frames.keys()==[0,1,2] and stage.hero.action==-1)
	print("OK: Space combo, release and removed bindings")
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for j in 48:
		stage._physics_process(1.0/60)
		assert(stage.hero.position==Vector2(1030,510))
		if j==10: await snap("static")
	stage.hero.position = stage.GOJO-Vector2(289,12)
	stage._physics_process(1.0/60)
	await snap("house")
	stage.hero.position = stage.SPAWN
	stage._physics_process(1.0/60)
	var atlas = stage.hud.atlas
	var mini: Rect2 = stage.hud.minimap()
	var frame: Rect2 = stage.hud.minimap_frame()
	assert(absf(frame.size.x - frame.size.y) < 0.12 * frame.size.x and frame.encloses(mini))
	var fraction := Vector2(0.56, 0.43)
	click_at(stage, mini.position + mini.size * fraction)
	assert(stage.destination.distance_to(stage.constrain(stage.MAP_SIZE * fraction)) < 0.01)
	stage.destination = Vector2.INF
	click_at(stage, stage.hud.area_badge().get_center())
	assert(atlas.visible)
	atlas.hide()
	var arrow: Vector2 = mini.position+Vector2(15,-17)
	click_at(stage,arrow)
	assert(stage.hud.collapsed and not stage.hud.minimap_frame().has_point(mini.get_center()))
	click_at(stage,arrow)
	assert(not stage.hud.collapsed)
	print("OK: compact minimap, coordinate projection, badge and collapse")
	click_at(stage,arrow+Vector2(90,0))
	assert(atlas.visible)
	await snap("local")
	click_at(stage,atlas.position+atlas.AREA.get_center(),MOUSE_BUTTON_WHEEL_UP)
	assert(atlas.zoom>1)
	click_at(stage,atlas.position+atlas.TABS[1].get_center())
	assert(atlas.world)
	await snap("world")
	click_at(stage,atlas.position+atlas.AREA.position+atlas.AREA.size*stage.zones[1].landmark)
	assert(not atlas.visible and stage.destination==stage.zones[0].gate)
	stage.hero.position = stage.GOJO-Vector2(220,0)
	wait_for_area(stage, 1, 350)
	atlas.open_map(true)
	atlas.go_to(0)
	wait_for_area(stage, 0, 150)
	stage.hero.position = stage.SPAWN
	stage.destination = Vector2.INF
	atlas.open_map()
	click_at(stage,atlas.position+atlas.LINKS[0].get_center())
	assert(stage.approaching)
	stage.approaching = false
	stage.destination = Vector2.INF
	check_diagonals(stage)
	for side in [-1,1]:
		stage.destination = stage.hero.position + Vector2(60*side,0)
		for i in 12: stage._physics_process(1.0/60)
		for vertical in [-1,1]:
			var start: Vector2 = stage.hero.position
			stage.destination = start + Vector2(0,120*vertical)
			for i in 15: stage._physics_process(1.0/60)
			assert(signf(stage.hero.scale.x)==side)
			assert(stage.hero.position.x==start.x and signf(stage.hero.position.y-start.y)==vertical)
			assert(stage.hero.frame in [4,5,6,7])
			await snap("move%d_%d" % [side,vertical])
			for i in 16: stage._physics_process(1.0/60)
			assert(signf(stage.hero.scale.x)==side and stage.hero.frame==0)
	var initial := root.canvas_transform
	var width: float = stage.get_viewport_rect().size.x/initial.x.x
	var screen: Vector2 = stage.get_viewport_rect().size
	assert(is_equal_approx(width,minf(stage.MAP_SIZE.x,stage.VIEW_HEIGHT*screen.aspect())))
	assert(absf(stage.YARD.size.x/(stage.VIEW_HEIGHT*16.0/9.0)-1.31)<0.01)
	stage.destination = stage.constrain(Vector2(stage.hero.position.x,stage.MAP_SIZE.y))
	for i in 260: stage._physics_process(1.0/60)
	assert(stage.hero.position.y==stage.YARD.end.y)
	assert(root.canvas_transform.origin.y<initial.origin.y)
	await snap("pond")
	for corner in [Vector2.ZERO,stage.MAP_SIZE]:
		assert(stage.constrain(corner)==(stage.YARD.position if corner==Vector2.ZERO else Vector2(3324,1550)))
	stage.destination = stage.zones[0].gate-Vector2(345,0)
	for i in 370: stage._physics_process(1.0/60)
	assert(stage.map_index==0 and root.canvas_transform.origin.x<initial.origin.x)
	await snap("exit")
	var event := InputEventMouseButton.new()
	event.position = root.canvas_transform*(stage.zones[0].gate-Vector2(0,55))
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	stage._unhandled_input(event)
	check_gate_transition(stage)
	assert(stage.map_index==1 and not stage.get_node("Gojo").visible)
	await snap("bamboo")
	atlas.open_map()
	await snap("bmap")
	click_at(stage,atlas.position+atlas.CLOSE)
	assert(not atlas.visible)
	assert(root.canvas_transform.x==initial.x)
	var arrival: Vector2 = stage.hero.position
	for y in [stage.YARD.position.y,stage.YARD.end.y]:
		stage.destination = Vector2(arrival.x+250,y)
		for i in 300: stage._physics_process(1.0/60)
		assert(stage.hero.position.y==y)
		if y==stage.YARD.position.y:
			assert(root.canvas_transform.origin.y==0)
			await snap("btop")
		else:
			assert(root.canvas_transform.origin.y==roundf(screen.y-stage.MAP_SIZE.y*initial.x.x))
			await snap("bstream")
	for corner in [Vector2.ZERO,stage.MAP_SIZE]:
		assert(stage.constrain(corner)==(stage.YARD.position if corner==Vector2.ZERO else Vector2(3324,1550)))
	print("OK: shared map bounds, camera scale and vertical scrolling")
	stage.destination = stage.zones[1].gate
	wait_for_area(stage, 0, 290)
	assert(stage.map_index==0 and stage.get_node("Gojo").visible)
	assert(stage.hero.position.distance_to(stage.zones[0].gate)>200)
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	for i in 320: stage._physics_process(1.0/60)
	assert(stage.dialogue and stage.near_teacher())
	await snap("dialogue")
	event.position = stage.hud.close_at()*stage.hud.scale
	stage._unhandled_input(event)
	assert(not stage.dialogue)
	stage.hero.position = stage.GOJO+Vector2(145,0)
	stage._physics_process(1.0/60)
	await snap("scale")
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	assert(stage.dialogue)
	event.position = stage.hud.choice().get_center()*stage.hud.scale
	stage._unhandled_input(event)
	assert(stage.map_index==0 and not stage.dialogue)
	for i in 160: stage._physics_process(1.0/60)
	stage.cast(3)
	for i in 45:
		stage._physics_process(1.0/60)
		assert(not stage.hero.connected and stage.hit_pause==0)
	stage.hero.pose(stage.hero.cooldown(3), 0, false)
	var entry: Vector2 = stage.hero.position
	var origin: Vector2 = stage.training_post_position-Vector2(130,0)
	for slot in [1,2,3]:
		event.position = stage.hud.skill_center(slot)*stage.hud.scale
		stage._unhandled_input(event)
		for i in 50:
			stage._physics_process(1.0/60)
			if slot==1:
				assert(stage.hero.position==(entry if i<4 else origin))
				if i==9: await snap("blink")
				if i==1: key(KEY_D,true)
				if i==3: await snap("flash")
				if i==26: await snap("finish")
				if i==18:
					assert(stage.hero.vanished() and stage.hero.connected)
					await snap("slash")
				if i==37:
					assert(not stage.hero.vanished())
					key(KEY_D,false)
				if i==46: await snap("return")
			if slot==2 and i==16: await snap("physical")
			if slot==2 and i==27: await snap("pulse")
			if slot==3 and i==24: await snap("storm")
			if slot==2 and i==14: assert(stage.targets[0].echo_timer>0 and stage.targets[0].flash>0)
			if slot==2 and i==25:
				assert(stage.targets[0].echo_timer<=0 and stage.targets[0].flash>0)
				await snap("echo")
			if slot==3 and i==17:
				assert(stage.hit_pause>0 and stage.hero.connected)
				await snap("black")
	assert(stage.training==3)
	assert(stage.progress.exp == 25 and HuntSave.new(stage.save_path).progress.exp == 25)
	stage.cast(4)
	for i in 46:
		stage._physics_process(1.0/60)
		if i==30: await snap("aura")
	assert(stage.hero.buff>0)
	stage.hero.pose(stage.hero.cooldown(1), 0, false)
	stage.hero.position = stage.training_post_position+Vector2(170,260)
	stage.cast(1)
	for i in 48: stage._physics_process(1.0/60)
	assert(stage.hero.position==stage.training_post_position+Vector2(130,0) and stage.hero.scale.x<0)
	stage.hero.pose(stage.hero.cooldown(1), 0, false)
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for i in 48: stage._physics_process(1.0/60)
	assert(stage.hero.position==Vector2(1030,510) and not stage.hero.connected)
	stage.hero.position = origin
	print("OK: stationary, left and right blink, range and buff")
	var choice := {0:origin+Vector2(450,0),1:origin-Vector2(315,0),2:origin+Vector2(0,280)}
	var look: Vector2 = stage.hero.blink_to_nearest(choice,stage.PROJECT,stage.constrain,1)
	assert(look==Vector2.LEFT and stage.hero.cut_ids[0]==1)
	assert(stage.hero.position==origin-Vector2(185,0))
	stage.hero.position = origin
	var targets := {}
	for i in 6:
		targets[i] = origin+Vector2.from_angle(i)*stage.PROJECT*(300-i*45)
	stage.hero.cast(1)
	stage.hero.aim_cuts(targets,stage.PROJECT)
	assert(stage.hero.cut_ids==[5,4,3,2])
	var hits := []
	for i in 45:
		stage.hero.pose(1.0/60,0,false)
		var id: int = stage.hero.next_cut()
		if id>=0: hits.append(id)
	assert(hits==[5,4,3,2] and not stage.hero.vanished())
	stage.hero.aim_cuts({1:origin+Vector2(0,500)},stage.PROJECT)
	assert(stage.hero.cut_ids.is_empty() and stage.hero.cut_offsets.size()==4)
	print("OK: four nearest targets, one hit each, range cutoff")
	print("OK: travel, facing, NPC approach, close, map selection and training buttons")
	await check_punch(stage)
	await check_auto(stage)
	check_field_loot()
	check_gameplay_settings()
	await check_options_panel()
	await check_forest(stage)
	check_respawn_rules(stage)
	var resumed = create_test_stage(stage.save_path)
	assert(resumed.training == 3 and resumed.progress.forest_complete)
	assert(resumed.level >= 3 and resumed.level == stage.level and resumed.progress.exp == stage.progress.exp)
	assert(resumed.max_life == 100 + 12 * (resumed.level - 1))
	assert(resumed.progress.free_points == 3 * (resumed.level - 1))
	assert(resumed.progress.inventory[resumed.Progress.CHARM] == 2)
	resumed.transfer()
	for actor in resumed.targets:
		actor.hp = 0
	resumed._physics_process(1.0/60)
	assert(resumed.level == stage.level and resumed.progress.exp == stage.progress.exp)
	assert(resumed.progress.inventory[resumed.Progress.CHARM] == 2)
	await check_economy(resumed)
	await check_equipment(resumed)
	await check_enhancement(resumed)
	check_npc_services()
	DirAccess.remove_absolute(stage.save_path)
	DirAccess.remove_absolute(test_dir)
	print("OK: quest, Brawler, EXP, inventory, reload and one-time forest reward")
	quit()

func check_hud_art(stage) -> void:
	const Art := preload("res://world/hud_art.gd")
	const Gear := preload("res://world/hunt_equipment.gd")
	var atlas := Rect2(Vector2.ZERO, Art.CONTROLS.get_size())
	for region in [Art.PAPER, Art.GOLD, Art.RED, Art.PLUM]:
		assert(atlas.encloses(region))
	var used := {}
	for id in Gear.ITEMS.keys() + Economy.CATALOG.keys() + Economy.Tools.CATALOG.keys() + [stage.Progress.CHARM, Economy.STONE, "yen"]:
		var matches := 0
		for index in Art.SHEETS.size():
			var sheet: Dictionary = Art.SHEETS[index]
			if not sheet.cells.has(id):
				continue
			matches += 1
			var cell: Vector2 = sheet.cells[id]
			var key := Vector3i(int(cell.x), int(cell.y), index)
			assert(Rect2(Vector2.ZERO, sheet.grid).has_point(cell) and not used.has(key))
			used[key] = id
		assert(matches == 1)
	print("OK: HUD control regions and unique inventory, shop and currency artwork")

func check_professions(stage) -> void:
	const Gear := preload("res://world/hunt_equipment.gd")
	const Tip := preload("res://world/campus_item_tooltip.gd")
	var legacy := Gear.new(&"brawler")
	assert(legacy.restore(["seal"], {"charm":"seal"}, {"seal":8}))
	assert(Gear.ITEMS.seal.name == "Ngón tay Sukuna" and Gear.rarity("seal").sockets == 3)
	assert(Tip.stats(legacy,"seal",false).contains("+35 CE") and Tip.stats(legacy,"seal",true).contains("+8 CE"))
	assert(legacy.bonus("attack") == 5 and legacy.bonus("ce") == 43)
	assert(legacy.toggle("seal", 1, func(): return OK))
	assert(not legacy.toggle("seal", 8, func(): return OK))
	assert(legacy.toggle("seal", 9, func(): return OK))
	for corner in [Vector2.ZERO, Vector2(1439,809)]:
		var box := Tip.bounds(corner, Vector2(1440,810), 247)
		assert(Rect2(0,0,1440,810).encloses(box) and not box.has_point(corner))
	print("OK: legacy seal, socket count, base and enhanced stats, level gating and tooltip bounds")
	var colors := {}
	for rarity in Gear.RARITIES:
		assert(not colors.has(rarity.color))
		colors[rarity.color] = rarity.name
	assert(colors.size() == 6 and Gear.CLASSES.size() == 5)
	for id in Gear.ITEMS:
		var item: Dictionary = Gear.ITEMS[id]
		assert(Gear.SLOTS.has(item.slot) and item.tier >= 0 and item.tier < Gear.RARITIES.size())
		for profession in item.get("classes", []):
			assert(Gear.CLASSES.has(profession))
		assert(not Gear.supports(id, &"unknown"))
	for profession in Gear.CLASSES:
		var gear := Gear.new(profession)
		for boss in [false, true]:
			while not gear.next_drop(boss).is_empty():
				gear.owned.append(gear.next_drop(boss))
		for id in Gear.ITEMS:
			assert((id in gear.owned) == Gear.supports(id, profession))
		for id in gear.owned:
			var rarity := Gear.rarity(id)
			assert(not gear.toggle(id, rarity.required_level - 1, func(): return OK))
			assert(gear.toggle(id, rarity.required_level, func(): return OK))
		assert(gear.equipped.size() == 6)
	var off_class := HuntSave.new(test_dir + "/other_gear.cfg")
	off_class.progress.yen = 200
	off_class.progress.inventory[Economy.STONE] = 4
	assert(off_class.progress.gear.restore(["fox_charm"], {}))
	assert(not off_class.progress.gear.restore(["fox_charm"], {"charm":"fox_charm"}))
	assert(not off_class.progress.gear.toggle("fox_charm", 9, off_class.checkpoint))
	stage.economy.enhance(off_class, "fox_charm", 1)
	assert(off_class.progress.yen == 200 and off_class.progress.inventory[Economy.STONE] == 4)
	assert(off_class.progress.gear.levels.is_empty())
	print("OK: five professions, six distinct rarities, class loot, equip and upgrade eligibility")

func check_gear_filters(stage) -> void:
	var bag = stage.hud.bag
	var filters = bag.gear_filter
	var p: Vector2 = bag.origin()
	var used: int = stage.progress.used_slots
	var before: Dictionary = stage.progress.gear.equipped.duplicate()
	click_at(stage, filters.source_button(p, true).get_center())
	assert(bag.contents().size() == 16 and not bag.forging and bag.selected.is_empty())
	click_at(stage, filters.selector(p,filters.Menu.PROFESSION).get_center())
	await process_frame
	click_at(stage, filters.option(p, 1).get_center())
	assert(filters.profession == &"brawler" and bag.contents().size() == 12)
	click_at(stage, filters.selector(p,filters.Menu.PROFESSION).get_center())
	click_at(stage, filters.option(p, 2).get_center())
	click_at(stage, filters.selector(p,filters.Menu.RARITY).get_center())
	await process_frame
	click_at(stage, filters.option(p, 4).get_center())
	assert(bag.contents() == ["tengu", "fox_charm"])
	click_at(stage, bag.cell(1).get_center())
	await process_frame
	assert(bag.selected == "fox_charm" and bag.pinned)
	click_at(stage, bag.forge_button().get_center())
	click_at(stage, bag.action().get_center())
	assert(not bag.forging and stage.progress.gear.equipped == before and stage.progress.used_slots == used)
	click_at(stage, filters.source_button(p, false).get_center())
	assert(bag.contents() == ["tengu"] and bag.selected.is_empty())
	click_at(stage, filters.selector(p,filters.Menu.RARITY).get_center())
	click_at(stage, filters.option(p, 0).get_center())
	click_at(stage, filters.selector(p,filters.Menu.PROFESSION).get_center())
	click_at(stage, filters.option(p, 0).get_center())
	assert(bag.contents() == stage.progress.gear.owned)
	print("OK: combined profession and rarity filters, catalog, owned gear and locked actions")

func fill_bag(progress: HuntSave.Progress, extras: Array[String], slot_count: int) -> void:
	while progress.used_slots < slot_count:
		var extra := "test_slot_%d" % extras.size()
		extras.append(extra)
		progress.inventory[extra] = 1

func check_full_bag_save(progress: HuntSave.Progress) -> void:
	var path := test_dir + "/full_bag.cfg"
	var full := HuntSave.new(path)
	full.progress.bag_upgrades = progress.bag_upgrades
	full.progress.inventory.assign(progress.inventory)
	assert(full.progress.gear.restore(progress.gear.owned, {}))
	assert(full.checkpoint() == OK)
	var loaded := HuntSave.new(path)
	assert(loaded.load_error == OK and loaded.progress.used_slots == progress.used_slots)
	assert(loaded.progress.inventory == progress.inventory and loaded.progress.gear.owned == progress.gear.owned)
	for id in loaded.progress.collection.ENTRIES:
		assert(not loaded.progress.inventory.has(id))
	DirAccess.remove_absolute(path)
	print("OK: full bag survives save and reload without cosmetic entries")

func check_bag_layout(bag) -> void:
	var outer := Rect2(bag.origin(), bag.SIZE)
	var controls: Array[Rect2] = [bag.detail_box(), bag.sort_button(), bag.page_button(false), bag.page_button(true), bag.close_button()]
	for index in bag.Filter.size():
		controls.append(bag.tab(index))
	for index in bag.View.size():
		controls.append(bag.side_tab(index))
	for index in bag.Collection.ENTRIES.size():
		controls.append(bag.character.collection_cell(bag.origin(), index))
	for index in bag.Gear.SLOTS.size():
		controls.append(bag.character.equipped_cell(bag.origin(), index))
	if bag.filter == bag.Filter.GEAR:
		var filters = bag.gear_filter
		for all_items in [false, true]:
			controls.append(filters.source_button(bag.origin(), all_items))
		for kind in [filters.Menu.PROFESSION, filters.Menu.RARITY]:
			controls.append(filters.selector(bag.origin(), kind))
	for i in bag.PAGE_SIZE:
		var box: Rect2 = bag.cell(i)
		assert(outer.encloses(box) and box.has_area())
		# Five columns share each row, and four rows share each column.
		assert(box.position == Vector2(bag.cell(i % 5).position.x, bag.cell(i - i % 5).position.y))
		assert(i % 5 == 0 or box.position.x >= bag.cell(i - 1).end.x)
		assert(i < 5 or box.position.y >= bag.cell(i - 5).end.y)
		for control in controls:
			assert(not box.intersects(control))

func check_bag_hits(stage) -> void:
	var bag = stage.hud.bag
	var ids: Array = bag.contents()
	for i in bag.PAGE_SIZE:
		var index: int = bag.page * bag.PAGE_SIZE + i
		var expected: String = ids[index] if index < ids.size() else ""
		var box: Rect2 = bag.cell(i).grow(-2)
		for point in [box.position, box.get_center(), box.end]:
			click_at(stage, point)
			assert(bag.selected == expected and bag.pinned != expected.is_empty())

func check_hidden_slots(stage, hidden_ids: Array[String]) -> void:
	var saved := HuntSave.new(stage.save_path)
	assert(saved.load_error == OK)
	for id in stage.progress.collection.ENTRIES:
		assert(stage.progress.collection.is_hidden(id) == (id in hidden_ids))
		assert(saved.progress.collection.is_hidden(id) == (id in hidden_ids))
		assert((stage.progress.collection.visible_item(id) == null) == (id in hidden_ids))
	assert(saved.progress.gear.equipped == stage.progress.gear.equipped)
	assert(saved.progress.gear.owned == stage.progress.gear.owned)
	assert(saved.progress.inventory == stage.progress.inventory)

func check_visibility_popup(stage) -> void:
	var bag = stage.hud.bag
	var panel = bag.character
	var origin: Vector2 = bag.origin()
	var frame := Rect2(origin, bag.SIZE)
	var eye: Rect2 = panel.eye_button(origin)
	var outside := origin + Vector2(8, 8)
	var collection = stage.progress.collection
	var ids: Array = collection.ENTRIES.keys()
	var worn: Dictionary = stage.progress.gear.equipped.duplicate()
	var owned: Array = stage.progress.gear.owned.duplicate()
	var items: Dictionary = stage.progress.inventory.duplicate()
	assert(ids.size() == 3 and not worn.is_empty())
	assert(eye.has_area() and frame.encloses(eye))
	for gear_index in stage.progress.gear.SLOTS.size():
		assert(not eye.intersects(panel.equipped_cell(origin, gear_index)))
	for i in ids.size():
		var row: Rect2 = panel.visibility_row(origin, i)
		assert(row.has_area() and frame.encloses(row) and not row.has_point(outside))
		assert(not row.intersects(eye) and not eye.intersects(panel.collection_cell(origin, i)))
		for other in i:
			assert(not row.intersects(panel.visibility_row(origin, other)))
		collection.equipped[ids[i]] = bag.Collection.Item.new("Test", ids[i])
	var cosmetics: Dictionary = collection.equipped.duplicate()
	assert(not collection.toggle_visibility(ids[0], func(): return ERR_CANT_CREATE))
	assert(not collection.is_hidden(ids[0]))
	assert(not collection.toggle_visibility("unknown", func(): return OK))
	stage.checkpoint()
	var hidden_ids: Array[String] = []
	check_hidden_slots(stage, hidden_ids)
	for view in bag.View.values():
		click_at(stage, bag.side_tab(view).get_center())
		assert(bag.view == view and not bag.visibility_open)
		click_at(stage, eye.get_center())
		assert(bag.visibility_open)
		click_at(stage, eye.get_center())
		assert(not bag.visibility_open)
		# Hide every entry, then show them again without reopening the popup.
		for should_hide in [true, false]:
			click_at(stage, eye.get_center())
			assert(bag.visibility_open)
			for i in ids.size():
				click_at(stage, panel.visibility_row(origin, i).get_center())
				if should_hide:
					hidden_ids.append(ids[i])
				else:
					hidden_ids.erase(ids[i])
				assert(bag.open and bag.visibility_open and bag.view == view)
				assert(bag.selected.is_empty() and not bag.pinned)
				assert(collection.equipped == cosmetics and stage.progress.gear.equipped == worn)
				assert(stage.progress.gear.owned == owned and stage.progress.inventory == items)
				check_hidden_slots(stage, hidden_ids)
				await process_frame
			click_at(stage, outside)
			assert(bag.open and bag.view == view and not bag.visibility_open)
			check_hidden_slots(stage, hidden_ids)
	click_at(stage, eye.get_center())
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage, panel.visibility_row(origin, 0).get_center())
	stage.save.load_error = OK
	assert(bag.visibility_open)
	check_hidden_slots(stage, hidden_ids)
	click_at(stage, outside)
	click_at(stage, panel.visibility_row(origin, 0).get_center())
	assert(not bag.visibility_open)
	check_hidden_slots(stage, hidden_ids)
	click_at(stage, eye.get_center())
	press_in_scene(stage, KEY_I)
	press_in_scene(stage, KEY_I)
	assert(bag.open and not bag.visibility_open)
	collection.equipped.clear()
	# The following gear checks start from the equipment filter.
	click_at(stage, bag.tab(bag.Filter.GEAR).get_center())
	print("OK: visibility popup toggles, stays open, closes outside, saves and rolls back in both bag views")

func check_equipment(stage) -> void:
	while stage.level < 9: stage.progress.restore_exp(stage.progress.exp_required)
	stage.max_life = stage.progress.max_life
	check_hud_art(stage)
	check_professions(stage)
	var gear = stage.progress.gear
	var bag = stage.hud.bag
	assert(gear.owned.has("wraps") and gear.owned.has("jacket") and gear.owned.has("amulet"))
	press_in_scene(stage, KEY_I)
	assert(bag.open and not stage.toggle_gear("unknown"))
	await process_frame
	assert(bag.selected.is_empty() and bag.page_count() == 2)
	var panel = bag.character
	var hero_clock: float = stage.hero.clock
	assert(panel.rig != null and panel.rig.visible and panel.rig != stage.hero.rig)
	assert(panel.rig.guard.is_visible_in_tree() and not panel.rig.hips.visible)
	var idle: Vector2 = panel.rig.head.global_position
	var foot: Vector2 = panel.rig.legs[0].end.global_position
	stage._physics_process(0.4)
	assert(panel.rig.head.global_position.distance_to(idle) > 0.1)
	assert(panel.rig.legs[0].end.global_position.distance_to(foot) < 0.001)
	assert(stage.hero.clock == hero_clock)
	var view := Rect2(Vector2.ZERO,stage.hud.size_ui())
	for side in bag.View.size():
		assert(view.encloses(bag.side_tab(side).grow(2)))
		assert(not bag.side_tab(side).intersects(bag.detail_box()))
	click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
	assert(bag.view == bag.View.CHARACTER and panel.rig.visible)
	await process_frame
	hover_at(stage, bag.cell(0).get_center())
	click_at(stage, bag.cell(0).get_center())
	click_at(stage, bag.action().get_center())
	assert(bag.selected.is_empty() and gear.equipped.is_empty())
	click_at(stage, bag.side_tab(bag.View.ITEMS).get_center())
	assert(bag.view == bag.View.ITEMS and panel.rig.visible)
	print("OK: persistent idle and six gear slots, no hidden grid input")
	var used: int = stage.progress.used_slots
	var collection = stage.progress.collection
	var fixture_icons := ["mantle", "collection_mount", "seal"]
	for i in bag.Collection.ENTRIES.size():
		var id: String = bag.Collection.ENTRIES.keys()[i]
		var slot: Rect2 = panel.collection_cell(bag.origin(), i)
		assert(Rect2(bag.origin(), bag.SIZE).encloses(slot))
		for gear_index in gear.SLOTS.size():
			assert(not slot.intersects(panel.equipped_cell(bag.origin(), gear_index)))
		assert(collection.icon_for(id) == id and not collection.equipped.has(id))
		hover_at(stage, slot.get_center())
		assert(bag.selected == id and not bag.pinned)
		collection.equipped[id] = bag.Collection.Item.new("Test", fixture_icons[i])
		assert(collection.icon_for(id) == fixture_icons[i] and collection.name_for(id) == "Test")
		for filter_id in bag.Filter.values():
			click_at(stage, bag.tab(filter_id).get_center())
			assert(id not in bag.contents())
			click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
			click_at(stage, slot.get_center())
			assert(bag.view == bag.View.ITEMS and bag.selected == id and bag.pinned)
			assert(bag.page >= 0 and bag.page < bag.page_count())
			assert(not bag.sell_button().has_area())
			await process_frame
			click_at(stage, bag.action().get_center())
			assert(bag.selected == id and not bag.forging and stage.progress.used_slots == used)
		collection.equipped.erase(id)
		assert(collection.icon_for(id) == id)
		click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	assert(stage.progress.used_slots == used and gear.equipped.is_empty())
	print("OK: three independent cosmetic slots show active icons and open bag details")
	for filter_id in [bag.Filter.ALL, bag.Filter.SUPPLIES]:
		click_at(stage, bag.tab(filter_id).get_center())
		var item_count: int = used if filter_id == bag.Filter.ALL else stage.progress.inventory.size()
		assert(bag.contents().size() == item_count)
		assert(item_count < bag.PAGE_SIZE)
		for index in range(item_count, bag.PAGE_SIZE):
			hover_at(stage, bag.cell(index).get_center())
			assert(bag.selected.is_empty())
			click_at(stage, bag.cell(index).get_center())
			assert(bag.selected.is_empty() and not bag.pinned)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	var extras: Array[String] = []
	var upgrades: int = stage.progress.bag_upgrades
	# A full base bag needs two pages. The cosmetic slots must not add another.
	stage.progress.bag_upgrades = 0
	fill_bag(stage.progress, extras, stage.progress.bag_capacity)
	assert(stage.progress.used_slots == 32 and bag.page_count() == 2 and bag.visible_slots() == 20)
	check_bag_hits(stage)
	click_at(stage, bag.page_button(true).get_center())
	assert(bag.page == 1 and bag.visible_slots() == 12)
	assert(bag.item_at(bag.cell(11).get_center()) == extras.back())
	check_bag_hits(stage)
	click_at(stage, bag.page_button(true).get_center())
	assert(bag.page == 1)
	stage.progress.bag_upgrades = upgrades
	fill_bag(stage.progress, extras, stage.progress.bag_capacity)
	assert(stage.progress.used_slots == 40 and bag.page_count() == 2 and bag.visible_slots() == 20)
	assert(bag.item_at(bag.cell(19).get_center()) == extras.back())
	check_bag_hits(stage)
	click_at(stage, bag.page_button(true).get_center())
	assert(bag.page == 1)
	for i in bag.Collection.ENTRIES.size():
		click_at(stage, panel.collection_cell(bag.origin(), i).get_center())
		assert(bag.selected == bag.Collection.ENTRIES.keys()[i] and bag.pinned)
		assert(bag.page >= 0 and bag.page < bag.page_count())
		await process_frame
	# Shard exchanges can exceed capacity, so the extra item must stay reachable.
	fill_bag(stage.progress, extras, stage.progress.bag_capacity + 1)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	for page in [1, 2]:
		click_at(stage, bag.page_button(true).get_center())
		assert(bag.page == page)
	assert(stage.progress.used_slots == 41 and bag.page_count() == 3 and bag.visible_slots() == 1)
	check_bag_hits(stage)
	click_at(stage, bag.cell(0).get_center())
	assert(bag.selected == extras.back() and bag.pinned)
	check_full_bag_save(stage.progress)
	# Removing the only item on the last page returns to the previous page.
	stage.progress.inventory.erase(extras.pop_back())
	bag.clear_empty_stack()
	assert(bag.page == 1 and bag.page_count() == 2 and bag.selected.is_empty() and not bag.pinned)
	assert(bag.item_at(bag.cell(19).get_center()) == extras.back())
	for extra in extras:
		stage.progress.inventory.erase(extra)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	assert(bag.page == 0 and stage.progress.used_slots == used)
	print("OK: cosmetics only in character slots, full and overfull bags remain accessible")
	var original: Array = bag.contents()
	click_at(stage, bag.cell(0).get_center())
	click_at(stage, bag.sort_button().get_center())
	assert(bag.sorted and not bag.pinned and bag.selected.is_empty())
	assert(gear.ITEMS[bag.contents()[0]].tier > gear.ITEMS["wraps"].tier)
	click_at(stage, bag.sort_button().get_center())
	assert(not bag.sorted and original == bag.contents())
	print("OK: reversible bag sorting preserves inventory order")
	assert(bag.PAGE_SIZE == 20)
	for filter_id in bag.Filter.values():
		click_at(stage, bag.tab(filter_id).get_center())
		assert(bag.page == 0 and bag.visible_slots() == 20)
		assert(bag.page_count() == (1 if filter_id == bag.Filter.GEAR else 2))
		check_bag_layout(bag)
		check_bag_hits(stage)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	for i in bag.PAGE_SIZE:
		assert(not bag.cell(i).intersects(bag.action()))
	click_at(stage, bag.action().get_center())
	assert(gear.equipped.is_empty())
	hover_at(stage, bag.cell(0).get_center())
	assert(bag.selected == "wraps" and not bag.pinned and gear.equipped.is_empty())
	hover_at(stage, bag.cell(19).get_center())
	stage._physics_process(0.5)
	assert(bag.selected.is_empty())
	hover_at(stage, bag.cell(0).get_center())
	hover_at(stage, bag.cell(19).get_center())
	hover_at(stage, bag.action().get_center())
	stage._physics_process(0.5)
	assert(bag.selected == "wraps")
	hover_at(stage, Vector2.ZERO)
	assert(bag.selected.is_empty())
	click_at(stage, bag.cell(0).get_center())
	hover_at(stage, bag.cell(1).get_center())
	assert(bag.pinned and bag.selected == "wraps" and gear.equipped.is_empty())
	assert(bag.hovered == bag.contents()[1])
	click_at(stage, bag.cell(19).get_center())
	assert(not bag.pinned and bag.selected.is_empty())
	click_at(stage, bag.page_button(true).get_center())
	assert(bag.page == 1 and bag.visible_slots() == 20 and bag.item_at(bag.cell(0).get_center()).is_empty())
	click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
	assert(bag.view == bag.View.CHARACTER)
	click_at(stage, bag.side_tab(bag.View.ITEMS).get_center())
	assert(bag.page == 1 and bag.view == bag.View.ITEMS)
	await process_frame
	click_at(stage, bag.page_button(false).get_center())
	assert(bag.page == 0)
	click_at(stage, bag.tab(1).get_center())
	assert(bag.contents() == gear.owned)
	print("OK: 5 by 4 icon grid, hover, pin, deselect, page navigation and gear filter")
	var previous_hp: int = stage.life
	var base_hp: int = stage.max_life
	for id in ["wraps", "jacket", "amulet"]:
		click_at(stage, bag.cell(gear.owned.find(id)).get_center())
		assert(bag.selected == id)
		click_at(stage, bag.action().get_center())
	assert(stage.max_life == base_hp + 18 and stage.life == previous_hp)
	assert(stage.progress.max_energy == 120 and gear.bonus("defense") == 1)
	assert(gear.bonus("attack") == 2)
	click_at(stage, bag.cell(gear.owned.find("gauntlets")).get_center())
	await process_frame
	click_at(stage, bag.action().get_center())
	assert(gear.equipped.size() == 3 and gear.bonus("attack") == 6)
	var loaded := HuntSave.new(stage.save_path)
	assert(loaded.load_error == OK and loaded.progress.gear.equipped == gear.equipped)
	assert(loaded.progress.gear.owned == gear.owned and loaded.progress.max_life == base_hp + 18)
	assert(not loaded.progress.gear.restore(["wraps"], {"body": "wraps"}))
	assert(not loaded.progress.gear.restore(["wraps"], {"hands": "gauntlets"}))
	assert(not gear.toggle("jacket", stage.level, func(): return ERR_CANT_CREATE))
	assert(gear.equipped.body == "jacket")
	for boss in [false, true]:
		while not gear.next_drop(boss).is_empty():
			gear.owned.append(gear.next_drop(boss))
	assert(gear.owned.size() == 12 and gear.SLOTS.size() == 6)
	for id in ["headband", "tabi", "jade_ring", "tengu", "wing_boots", "ruby_ring"]:
		click_at(stage, bag.cell(gear.owned.find(id)).get_center())
		click_at(stage, bag.action().get_center())
		assert(gear.equipped[gear.ITEMS[id].slot] == id)
	assert(gear.equipped.size() == 6 and gear.bonus("attack") == 8)
	assert(stage.max_life == base_hp + 54 and stage.progress.max_energy == 145 and gear.bonus("defense") == 4)
	assert(HuntSave.new(stage.save_path).progress.gear.equipped == gear.equipped)
	await process_frame
	await check_visibility_popup(stage)
	await check_gear_filters(stage)
	click_at(stage, bag.cell(0).get_center())
	click_at(stage, bag.forge_button().get_center())
	assert(bag.forging)
	click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
	assert(not bag.forging and not bag.pinned and bag.selected.is_empty())
	click_at(stage, bag.action().get_center())
	assert(gear.equipped.size() == 6)
	click_at(stage, panel.equipped_cell(bag.origin(), 0).get_center())
	assert(bag.view == bag.View.ITEMS and bag.filter == bag.Filter.GEAR)
	assert(bag.selected == gear.equipped.head and bag.pinned)
	for slot in ["head", "feet", "ring"]:
		click_at(stage, panel.equipped_cell(bag.origin(), gear.SLOTS.keys().find(slot)).get_center())
		click_at(stage, bag.action().get_center())
	assert(gear.equipped.size() == 3)
	print("OK: twelve drops and starting items, six simultaneous slots, replacement, bonuses and reload")
	stage.life = base_hp + 18
	stage.energy = 120
	for id in ["jacket", "amulet"]:
		click_at(stage, panel.equipped_cell(bag.origin(), gear.SLOTS.keys().find(gear.ITEMS[id].slot)).get_center())
		assert(bag.selected == id)
		click_at(stage, bag.action().get_center())
	assert(stage.max_life == base_hp and stage.life == base_hp and stage.energy == 100)
	assert(gear.bonus("defense") == 0)
	click_at(stage, bag.tab(2).get_center())
	await process_frame
	assert(bag.selected.is_empty() and bag.filter == bag.Filter.SUPPLIES)
	assert(Rect2(Vector2.ZERO,stage.hud.size_ui()).encloses(Rect2(bag.origin(),bag.SIZE)))
	stage.economy.cooldown = 0
	stage.life -= 20
	stage.progress.inventory[Economy.HP] = 1
	hover_at(stage, bag.cell(bag.contents().find(Economy.HP)).get_center())
	await process_frame
	click_at(stage, bag.action().get_center())
	assert(stage.life == base_hp and not stage.progress.inventory.has(Economy.HP))
	click_at(stage, bag.close_button().get_center())
	assert(not bag.open)
	stage.load_ground()
	stage.hero.position = stage.training_post_position - Vector2(130,0)
	stage.hero.buff = 0
	stage.movement.facing = 1
	stage.hero.combo = 0
	stage.hero.cast(0)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(stage.targets[0].hp == stage.targets[0].max_hp - 16)
	click_at(stage, bag.entry().get_center())
	assert(bag.open)
	press_in_scene(stage, KEY_ESCAPE)
	assert(not bag.open)
	stage.transfer()
	press_in_scene(stage, KEY_I)
	assert(stage.toggle_gear("jacket"))
	press_in_scene(stage, KEY_I)
	stage.safe_time = 0
	stage.hero.position = stage.targets[0].position + Vector2(120,0)
	stage.targets[0].windup = 0.01
	var hp_before: int = stage.life
	stage.update_targets(1.0/60)
	assert(stage.life == hp_before - 3)
	assert(stage.hero.reaction.kind == Hero.ReactionPose.Kind.HIT)
	print("OK: equipment drops, bag tabs, slots, swap, stats, damage, removal, rollback and reload")

func check_enhancement(stage) -> void:
	const Effect := preload("res://world/gear_effect.gd")
	const Gear := preload("res://world/hunt_equipment.gd")
	var rules := Gear.RULES
	assert(rules.valid())
	var bad = rules.duplicate()
	bad.chance = rules.chance.duplicate()
	bad.chance[14] = 101
	assert(not bad.valid() and rules.valid())
	var bands := [-1, 0,0,0, 1,1,1,1, 2,2,2,2, 3,3,3, 4]
	for level in bands.size():
		assert(Effect.band(level) == bands[level])
	for rank in Effect.COLORS.size():
		var halo := Effect.halo_image(rank)
		assert(halo.get_pixel(54,54).a < 0.01)
		assert(halo.get_pixel(54,18).a > 0.9)
		assert(halo.get_pixel(54,13).a > 0.25)
	var path := test_dir + "/forge.cfg"
	var save := HuntSave.new(path)
	var p := save.progress
	var economy := Economy.new()
	p.inventory[Economy.STONE] = 4
	p.yen = 0
	economy.enhance(save, "wraps", 1)
	assert(p.inventory[Economy.STONE] == 4 and p.gear.levels.is_empty())
	p.yen = 3000
	p.inventory.erase(Economy.STONE)
	economy.enhance(save, "wraps", 1)
	assert(p.yen == 3000 and p.gear.levels.is_empty())
	p.inventory[Economy.STONE] = 150
	economy.enhance(save, "jacket", 1)
	assert(p.yen == 3000 and p.inventory[Economy.STONE] == 150)
	for level in rules.MAX_LEVEL:
		var balance := p.yen
		var stones: int = p.inventory[Economy.STONE]
		if rules.chance[level] < 100:
			economy.enhance(save, "wraps", rules.chance[level] + 1)
			assert(p.gear.levels.get("wraps", 0) == level)
			balance -= rules.yen[level]
			stones -= rules.stones[level]
			var failed := HuntSave.new(path).progress
			assert(failed.yen == balance and failed.inventory[Economy.STONE] == stones)
			assert(failed.gear.levels.get("wraps", 0) == level)
		economy.enhance(save, "wraps", rules.chance[level])
		assert(p.gear.levels.wraps == level + 1 and p.yen == balance - rules.yen[level])
		assert(p.inventory[Economy.STONE] == stones - rules.stones[level])
	var max_balance := p.yen
	economy.enhance(save, "wraps", 1)
	assert(p.gear.levels.wraps == 15 and p.yen == max_balance)
	assert(HuntSave.new(path).progress.gear.levels.wraps == 15)
	assert(not p.gear.restore(["wraps"], {}, {"wraps": 16}))
	assert(not p.gear.restore(["wraps"], {}, {"jacket": 1}))
	assert(p.gear.levels.wraps == 15 and p.gear.item_bonus("wraps","attack") == 7)
	DirAccess.remove_absolute(path)
	print("OK: all 15 levels, five effect colors, exact odds, costs, failure and level cap")
	var blocked := HuntSave.new(test_dir + "/missing/forge.cfg")
	blocked.progress.yen = 10
	blocked.progress.inventory[Economy.STONE] = 1
	assert(economy.enhance(blocked, "wraps", 1) == Economy.SAVE_ERROR)
	assert(blocked.progress.yen == 10 and blocked.progress.inventory[Economy.STONE] == 1)
	assert(blocked.progress.gear.levels.is_empty())
	var bag = stage.hud.bag
	stage.progress.yen = rules.yen[0]
	stage.progress.inventory[Economy.STONE] = 1
	var hp: int = stage.max_life
	press_in_scene(stage, KEY_I)
	click_at(stage, bag.cell(bag.contents().find("jacket")).get_center())
	click_at(stage, bag.forge_button().get_center())
	assert(bag.forging and bag.pinned and stage.progress.yen == rules.yen[0])
	await process_frame
	click_at(stage, bag.action().get_center())
	assert(stage.progress.yen == 0 and not stage.progress.inventory.has(Economy.STONE))
	assert(stage.max_life == hp + 1 and HuntSave.new(stage.save_path).progress.gear.levels.jacket == 1)
	await process_frame
	click_at(stage, bag.forge_button().get_center())
	assert(not bag.forging and bag.selected == "jacket")
	press_in_scene(stage, KEY_I)
	print("OK: forging UI, equipped bonus, last stone, save, reload and rollback")

func press_in_scene(stage, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	stage._unhandled_input(event)

func check_targeting() -> void:
	var stage = create_test_stage(test_dir + "/targeting.cfg")
	await process_frame
	var hud = stage.hud
	var view := Rect2(Vector2.ZERO, hud.size_ui())
	assert(hud.over_target(view.end - Vector2.ONE))
	assert(hud.over_target(view.end - Vector2(1, 93)))
	assert(hud.over_target(view.end - Vector2(93, 1)))
	for vertex in hud.target_contour():
		# Rect2.has_point excludes the right and bottom edges of a flush button.
		assert(vertex == vertex.clamp(view.position, view.end))
		for i in 5: assert(not hud.over_skill(i, vertex))
	assert(hud.over_target(hud.target_center()))
	assert(hud.over_target(hud.target_center() + Vector2(0, 28)))
	assert(not hud.over_target(hud.key_rect(0).get_center()))
	var origin := Vector2(1500, 1000)
	stage.hero.position = origin
	stage.layout()
	var posts = stage.targets
	posts[0].position = origin - Vector2(100, 0)
	posts[1].position = origin - Vector2(145, 0)
	posts[2].position = origin - Vector2(300, 0)
	posts[3].position = origin + Vector2(65, 0)
	posts[3].hp = 0
	posts[4].position = origin + Vector2(5000, 0)
	posts[5].position = origin + Vector2(18, 0)
	posts[5].hide()
	key(KEY_TAB, true)
	key(KEY_TAB, false)
	assert(stage.selected_target == 0 and posts[0].selected)
	click_at(stage, hud.target_center())
	assert(stage.selected_target == 1 and posts[1].selected and not posts[0].selected)
	assert(stage.auto_target == -1 and not stage.auto_enabled)
	stage._physics_process(1.0/60)
	assert(stage.hero.position == origin and stage.hero.action == -1 and not stage.destination.is_finite())
	press_in_scene(stage, KEY_TAB)
	assert(stage.selected_target == 2)
	click_at(stage, hud.target_center() + Vector2(0, 28))
	assert(stage.selected_target == 0)
	press_in_scene(stage, KEY_I)
	press_in_scene(stage, KEY_TAB)
	assert(stage.selected_target == 0)
	press_in_scene(stage, KEY_ESCAPE)
	press_in_scene(stage, KEY_TAB)
	await process_frame
	stage.cast(0)
	for i in 24: stage._physics_process(1.0/60)
	assert(stage.movement.facing == -1 and posts[0].hp == posts[0].max_hp)
	assert(posts[1].hp == posts[1].max_hp - 10 and stage.selected_target == 1)
	press_in_scene(stage, KEY_TAB)
	stage.cast(1)
	for i in 6: stage._physics_process(1.0/60)
	assert(stage.hero.cut_ids[0] == 2 and stage.hero.position == posts[2].position + Vector2(130, 0))
	for i in 42: stage._physics_process(1.0/60)
	stage.toggle_auto()
	assert(stage.auto_target == 2)
	press_in_scene(stage, KEY_TAB)
	assert(stage.auto_enabled and stage.auto_target == 1)
	press_in_scene(stage, KEY_ESCAPE)
	assert(not stage.auto_enabled and stage.selected_target == -1)
	press_in_scene(stage, KEY_TAB)
	posts[stage.selected_target].hp = 0
	stage.update_targets(0.01)
	assert(stage.selected_target == -1)
	press_in_scene(stage, KEY_TAB)
	assert(stage.selected_target >= 0)
	stage.transfer()
	assert(stage.selected_target == -1 and posts.all(func(post): return not post.selected))
	stage.hero.position = stage.targets.back().position - Vector2(170, 0)
	stage.layout()
	press_in_scene(stage, KEY_TAB)
	assert(stage.targets.back().selected)
	assert(hud.framed_target() == stage.targets.back())
	assert(hud.target_frame().get_center().x == view.get_center().x)
	await process_frame
	press_in_scene(stage, KEY_ESCAPE)
	assert(hud.framed_target() == null)
	stage.toggle_auto()
	assert(hud.framed_target() == stage.targets[stage.auto_target])
	stage.targets[stage.auto_target].hp = 0
	assert(hud.framed_target() == null)
	stage.stop_auto(true)
	assert(stage.selected_target == -1 and not stage.targets.back().selected)
	for mob in stage.targets: mob.hp = 0
	click_at(stage, hud.target_center())
	assert(stage.selected_target == -1 and not stage.auto_enabled)
	if FileAccess.file_exists(stage.save_path): DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: Tab key, corner button, lock cycle, melee priority, flash cut, Auto, boss and release")

func check_shortcuts(stage) -> void:
	var hud = stage.hud
	var bar = hud.shortcuts
	var view := Rect2(Vector2.ZERO, hud.size_ui())
	var menus: Array[Rect2] = []
	for index in bar.Menu.size():
		var box: Rect2 = bar.menu(hud, index)
		var hitbox: Rect2 = bar.menu_hitbox(box)
		assert(not hud.target_frame().intersects(hitbox))
		if index == 4:
			assert(box.position.x == menus[0].position.x and box.position.y > menus[0].end.y)
		elif index < 4 and index > 0:
			assert(box.position.y == menus[0].position.y and box.position.x > menus.back().end.x)
		assert(view.encloses(hitbox) and hitbox.end.x < hud.minimap_frame().position.x)
		assert(hitbox.has_point(box.get_center() + Vector2(0, bar.LABEL_BASELINE)))
		for other in menus: assert(not hitbox.intersects(bar.menu_hitbox(other)))
		menus.append(box)
	var hp: Rect2 = hud.shop.quick_button(0)
	var ce: Rect2 = hud.shop.quick_button(1)
	assert(hp.end.x < ce.position.x and ce.end.x < hud.skill_center(4).x - hud.skill_radius(4) - 9)
	assert(is_equal_approx(hp.get_center().y, hud.skill_center(4).y))
	for box in [hp, ce]:
		assert(view.encloses(box.grow(10)))
		for i in 5: assert(not hud.over_skill(i, box.get_center()))
		click_at(stage, box.get_center())
	assert(not stage.destination.is_finite() and stage.hero.action == -1)
	assert(bar.NAMES[bar.Menu.BAG] == "Túi đồ")
	click_at(stage, menus[bar.Menu.BAG].get_center() + Vector2(0, bar.LABEL_BASELINE - 6))
	assert(hud.bag.open and hud.bag.filter == hud.bag.Filter.ALL and hud.bag.view == hud.bag.View.ITEMS)
	press_in_scene(stage, KEY_ESCAPE)
	click_at(stage, menus[bar.Menu.CHARACTER].get_center())
	assert(hud.bag.open and hud.bag.filter == hud.bag.Filter.ALL)
	assert(hud.bag.character.rig.visible and hud.bag.view == hud.bag.View.CHARACTER)
	press_in_scene(stage, KEY_I)
	assert(not stage.near_teacher())
	click_at(stage, menus[bar.Menu.SHOP].get_center())
	assert(stage.shop_open and not stage.dialogue)
	var balance: int = stage.progress.yen
	stage.progress.yen = 500
	click_at(stage, hud.shop.buy_button(0).get_center())
	assert(stage.progress.yen == 500 and not stage.progress.inventory.has(Economy.HP))
	stage.progress.yen = balance
	for key in [KEY_I, KEY_M, KEY_SPACE, KEY_Q]: press_in_scene(stage, key)
	assert(not hud.bag.open and not hud.atlas.visible and not stage.auto_enabled and stage.hero.action == -1)
	var before: float = stage.clock
	stage._physics_process(1.0/60)
	assert(stage.clock == before)
	await process_frame
	press_in_scene(stage, KEY_ESCAPE)
	assert(not stage.shop_open and not stage.dialogue and not stage.destination.is_finite())
	print("OK: HUD shortcuts, potion spacing, bag, character, remote browsing and shop input")

func check_economy(stage) -> void:
	var shop = stage.hud.shop
	var items = stage.progress.inventory
	# Isolate shop/UI fixtures from the random forest rewards.
	stage.progress.yen = 200
	items[Economy.SHARD] = 16
	items[Economy.STONE] = 4
	for piece in ["jacket", "amulet", "gauntlets"]:
		if piece not in stage.progress.gear.owned:
			stage.progress.gear.owned.append(piece)
	var before: int = stage.progress.yen
	stage.load_ground()
	stage.economy.rng.seed = 3
	var mob = stage.targets[0]
	mob.echo_damage = mob.hp
	mob.echo_timer = 0.01
	stage._physics_process(1.0/60)
	assert(mob.hp == 0 and stage.progress.yen == before)
	assert(stage.loot.piles.size() == 1 and stage.loot.piles[0].items.get(Economy.YEN, 0) == 10)
	mob.take_hit(1)
	assert(stage.loot.piles.size() == 1)
	stage.hero.position = mob.position
	for i in 20: stage._physics_process(1.0/60)
	assert(stage.progress.yen == before + 10 and stage.loot.piles.is_empty())
	var boss = stage.targets.back()
	boss.take_hit(999)
	assert(stage.progress.yen == before + 10)
	stage.hero.position = boss.position
	for i in 20: stage._physics_process(1.0/60)
	assert(HuntSave.new(stage.save_path).progress.yen == before + 60)
	stage.transfer()
	stage.targets[0].take_hit(999)
	assert(stage.loot.piles.is_empty() and stage.progress.yen == before + 60)
	print("OK: ground loot, echo kill, manual pickup, no duplicate or training rewards")

	stage.hero.position = stage.MAKI + Vector2(150, 0)
	press_in_scene(stage, KEY_F)
	press_in_scene(stage, KEY_B)
	assert(not stage.shop_open and not stage.dialogue)
	click_maki_service(stage, shop.Service.BUY)
	assert(not shop.quest_open and not shop.exchanging)
	assert(stage.shop_open and not stage.dialogue and stage.near_vendor())
	await process_frame
	var viewport := Rect2(Vector2.ZERO, stage.hud.size_ui())
	assert(viewport.encloses(Rect2(shop.origin(), shop.PANEL)))
	assert(not stage.hud.lessons.entry().intersects(stage.hud.choice()))
	assert(shop.font.get_string_size(shop.FOOTER % Economy.POTION_DELAY, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < 730)
	assert(shop.card(0).position.y == shop.card(1).position.y)
	assert(shop.card(0).position.x == shop.card(2).position.x)
	assert(shop.card(1).position.x == shop.card(3).position.x)
	assert(shop.products == [Economy.HP, Economy.CE, Economy.BAG, Economy.REVIVE])
	for index in shop.products.size():
		var box: Rect2 = shop.product_card(index)
		assert(Rect2(shop.origin(), shop.PANEL).encloses(box))
		for previous in index:
			assert(not box.intersects(shop.product_card(previous)))
		assert(box.encloses(shop.buy_button(index)))
	print("OK: two-column shop, separate cards, button spacing and Vietnamese footer width")
	var bag = stage.hud.bag
	var shards: int = items[Economy.SHARD]
	click_at(stage, shop.buy_button(0).get_center())
	click_at(stage, shop.buy_button(1).get_center())
	assert(stage.progress.yen == before + 5 and items[Economy.HP] == 1 and items[Economy.CE] == 1)
	# The old sell area must not trigger either a sale or a purchase.
	click_at(stage, shop.card(0).position + Vector2(390,106))
	stage.sell_from_bag(Economy.HP)
	assert(items[Economy.HP] == 1 and stage.progress.yen == before + 5)
	press_in_scene(stage, KEY_ESCAPE)
	press_in_scene(stage, KEY_I)
	assert(bag.open and not stage.shop_open)
	click_at(stage, bag.cell(bag.contents().find(Economy.STONE)).get_center())
	assert(not bag.sell_button().has_area())
	click_at(stage, bag.cell(bag.contents().find(Economy.SHARD)).get_center())
	assert(bag.detail_box().encloses(bag.sell_button()))
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards and stage.progress.yen == before + 5 and bag.notice == Economy.SAVE_ERROR)
	stage.save.load_error = OK
	click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards - 1 and stage.progress.yen == before + 13)
	click_at(stage, bag.tab(bag.Filter.SUPPLIES).get_center())
	click_at(stage, bag.cell(bag.contents().find(Economy.HP)).get_center())
	assert(not bag.sell_button().intersects(bag.action()))
	var sell_at: Vector2 = bag.sell_button().get_center()
	var nearby: Vector2 = stage.hero.position
	stage.hero.position = stage.SPAWN
	click_at(stage, sell_at)
	assert(items[Economy.HP] == 1 and stage.progress.yen == before + 13)
	stage.hero.position = nearby
	click_at(stage, sell_at)
	assert(bag.selected.is_empty() and not bag.pinned)
	click_at(stage, sell_at)
	assert(not items.has(Economy.HP) and stage.progress.yen == before + 28)
	assert(HuntSave.new(stage.save_path).progress.yen == before + 28)
	click_at(stage, bag.cell(bag.contents().find(Economy.CE)).get_center())
	assert(bag.sell_button().has_area() and not bag.sell_button().intersects(bag.action()))
	click_at(stage, bag.cell(bag.contents().find(Economy.SHARD)).get_center())
	for i in 5:
		click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards - 6 and stage.progress.yen == before + 68)
	press_in_scene(stage, KEY_I)
	print("OK: bag-only sales, vendor range, rollback, repeated sales and last item")
	click_maki_service(stage, shop.Service.BUY)
	click_at(stage, shop.buy_button(0).get_center())
	var bag_row: int = shop.products.find(Economy.BAG)
	assert(stage.progress.bag_capacity == 32)
	var balance: int = stage.progress.yen
	var used: int = stage.progress.used_slots
	click_at(stage, shop.buy_button(bag_row).get_center())
	assert(stage.progress.yen == balance - 200 and stage.progress.bag_capacity == 40)
	assert(stage.progress.used_slots == used and not items.has(Economy.BAG))
	assert(HuntSave.new(stage.save_path).progress.bag_capacity == 40)
	click_at(stage, shop.card(bag_row).position + Vector2(390,106))
	assert(stage.progress.yen == balance - 200 and stage.progress.bag_capacity == 40)
	print("OK: shop expansion, immediate extra slots, wallet and reload")
	press_in_scene(stage, KEY_ESCAPE)
	assert(not stage.shop_open and not stage.dialogue)
	click_maki_service(stage, shop.Service.BUY)
	for k in [KEY_F, KEY_B]: press_in_scene(stage,k)
	assert(stage.shop_open)
	click_at(stage, shop.close_button().get_center())
	assert(not stage.dialogue and not stage.shop_open)
	var wallet: int = stage.progress.yen
	stage.buy(Economy.HP)
	assert(stage.progress.yen == wallet)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.progress.yen == wallet and restored.progress.inventory == items)
	print("OK: Maki shop controls, buying, selling, empty stack and wallet reload")

	press_in_scene(stage, KEY_H)
	assert(items[Economy.HP] == 1 and stage.economy.cooldown == 0)
	stage.life -= 10
	stage.energy = 10
	press_in_scene(stage, KEY_H)
	assert(stage.life == stage.max_life and not items.has(Economy.HP))
	click_at(stage, shop.quick_button(1).get_center())
	assert(stage.energy == 10 and items[Economy.CE] == 1)
	for tick in 181: stage._physics_process(1.0/60)
	stage.energy = 10
	press_in_scene(stage, KEY_C)
	assert(stage.energy == 45 and not items.has(Economy.CE))
	assert(HuntSave.new(stage.save_path).progress.inventory == items)
	print("OK: potion cap, shared cooldown, HP and CE consumption persisted")

	var blocked := HuntSave.new(test_dir + "/missing/blocked.cfg")
	var economy := Economy.new()
	economy.trade(blocked, Economy.HP, true)
	assert(blocked.progress.yen == 0 and blocked.progress.inventory.is_empty())
	blocked.progress.yen = 30
	assert(economy.trade(blocked, Economy.HP, true) == Economy.SAVE_ERROR)
	assert(blocked.progress.yen == 30 and blocked.progress.inventory.is_empty())
	blocked.progress.inventory[Economy.HP] = 1
	assert(economy.consume(blocked, Economy.HP, 30) < 0)
	assert(blocked.progress.inventory[Economy.HP] == 1 and economy.cooldown == 0)
	economy.trade(blocked, Economy.BAG, true)
	assert(blocked.progress.bag_capacity == 32 and blocked.progress.yen == 30)
	blocked.progress.yen = 200
	assert(economy.trade(blocked, Economy.BAG, true) == Economy.SAVE_ERROR)
	assert(blocked.progress.yen == 200 and blocked.progress.bag_capacity == 32)
	var full := HuntSave.new(test_dir + "/full.cfg")
	full.progress.yen = 500
	for i in 30:
		full.progress.inventory["item_%d" % i] = 1
	economy.trade(full, Economy.HP, true)
	economy.trade(full, Economy.HP, true)
	assert(full.progress.used_slots == 32 and full.progress.inventory[Economy.HP] == 2)
	economy.trade(full, Economy.CE, true)
	assert(full.progress.yen == 440 and not full.progress.inventory.has(Economy.CE))
	economy.trade(full, Economy.BAG, true)
	economy.trade(full, Economy.CE, true)
	assert(full.progress.used_slots == 33 and full.progress.yen == 215)
	assert(HuntSave.new(test_dir + "/full.cfg").progress.inventory[Economy.CE] == 1)
	DirAccess.remove_absolute(test_dir + "/full.cfg")
	print("OK: full bag, existing stacks, expansion rollback and 33rd item")
	print("OK: insufficient yen and rollback on failed purchase or potion save")

func check_npc_services() -> void:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/services.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	var panel = stage.hud.lessons
	var shop = stage.hud.shop
	var progress = stage.progress
	var items = progress.inventory
	stage.hero.position = stage.GOJO - Vector2(150,0)
	press_in_scene(stage, KEY_F)
	press_in_scene(stage, KEY_B)
	assert(not stage.dialogue and not stage.shop_open)
	click_npc(stage, stage.GOJO)
	for k in [KEY_F, KEY_B, KEY_K]: press_in_scene(stage,k)
	assert(stage.dialogue and stage.speaker == stage.Npc.TEACHER and not panel.open)
	click_at(stage,panel.entry().get_center())
	assert(panel.open)
	click_at(stage,panel.action(1).get_center())
	assert(progress.lessons.learned.is_empty())
	click_at(stage,shop.close_button().get_center())
	assert(not panel.open and stage.dialogue)
	click_at(stage,stage.hud.close_at())
	stage.hero.position = stage.MAKI + Vector2(150,0)
	click_npc(stage,stage.MAKI)
	assert(shop.available_services() == 2 and stage.dialogue)
	click_at(stage,stage.hud.service_button(shop.Service.QUEST).get_center())
	assert(stage.dialogue and not stage.shop_open)
	click_at(stage,stage.hud.close_at())
	assert(not stage.dialogue and not stage.shop_open)
	stage.hero.position = stage.GOJO - Vector2(150,0)
	click_npc(stage,stage.GOJO)
	click_at(stage,panel.entry().get_center())
	stage.training = 1
	click_at(stage,panel.action(1).get_center())
	click_at(stage,panel.action(1).get_center())
	click_at(stage,panel.action(2).get_center())
	assert(progress.lessons.learned == ["flash_cut"])
	stage.training = 3
	click_at(stage,panel.action(4).get_center())
	assert(progress.lessons.learned.size() == 1)
	progress.forest_complete = true
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,panel.action(2).get_center())
	assert(progress.lessons.learned.size() == 1)
	stage.save.load_error = OK
	for i in [2,3,4]: click_at(stage,panel.action(i).get_center())
	assert(HuntSave.new(stage.save_path).progress.lessons.learned.size() == 4)
	press_in_scene(stage, KEY_ESCAPE)
	assert(not panel.open and stage.dialogue)
	press_in_scene(stage, KEY_ESCAPE)
	print("OK: Gojo lessons, quest gates, duplicate protection, rollback and reload")

	items[Economy.SHARD] = 13
	shop.toggle()
	click_at(stage,shop.tab(true).get_center())
	click_at(stage,shop.action_button(0).get_center())
	assert(items[Economy.SHARD] == 13)
	shop.toggle()
	stage.hero.position = stage.SPAWN
	click_npc(stage,stage.MAKI)
	for i in 240: stage._physics_process(1.0/60)
	assert(stage.dialogue and stage.speaker == stage.Npc.VENDOR and not stage.shop_open)
	assert(shop.available_services() == 3)
	click_at(stage,stage.hud.service_button(shop.Service.EXCHANGE).get_center())
	assert(stage.shop_open and stage.near_vendor() and not stage.dialogue)
	assert(shop.exchanging and not shop.quest_open)
	print("OK: click-only NPC choices, range, locked quests, Maki exchange and Gojo lessons")
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,shop.action_button(0).get_center())
	assert(items[Economy.SHARD] == 13 and not items.has("cloud_imprint"))
	stage.save.load_error = OK
	click_at(stage,shop.action_button(0).get_center())
	click_at(stage,shop.action_button(0).get_center())
	click_at(stage,shop.action_button(1).get_center())
	assert(items["cloud_imprint"] == 1 and items["glasses_imprint"] == 1 and not items.has(Economy.SHARD))
	press_in_scene(stage,KEY_ESCAPE)
	press_in_scene(stage,KEY_I)
	var bag = stage.hud.bag
	click_at(stage,bag.cell(bag.contents().find("cloud_imprint")).get_center())
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,bag.action().get_center())
	assert(items["cloud_imprint"] == 1 and progress.tools.remaining() == 0)
	stage.save.load_error = OK
	click_at(stage,bag.action().get_center())
	assert(not items.has("cloud_imprint") and progress.combat_bonus("attack") == 5)
	click_at(stage,bag.cell(bag.contents().find("glasses_imprint")).get_center())
	click_at(stage,bag.action().get_center())
	assert(items["glasses_imprint"] == 1 and progress.combat_bonus("defense") == 0)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.progress.tools.expires == progress.tools.expires and restored.progress.combat_bonus("attack") == 5)
	press_in_scene(stage,KEY_I)
	var hud = stage.hud
	var timer: String = progress.tools.countdown()
	assert(timer.length() == 5 and timer[2] == ":" and progress.tools.status().ends_with(timer))
	hud.expanded = false
	var compact: Rect2 = hud.buff_rect()
	assert(compact.position.x > 58 + 40 and compact.size.y > compact.size.x)
	assert(hud.click(compact.get_center()) and not hud.expanded)
	hud.expanded = true
	assert(hud.buff_rect().position.y > 282 and hud.click(hud.buff_rect().get_center()))
	hud.expanded = false
	stage.hero.position = stage.training_post_position - Vector2(130,0)
	stage.movement.facing = 1
	stage.hero.buff = 10
	stage.hero.cast(2)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(stage.targets[0].hp == stage.targets[0].max_hp-roundi((13+3+5)*1.4))
	assert(stage.targets[0].echo_damage == roundi((18+3+5)*1.4))
	progress.tools.expires = 1
	assert(progress.combat_bonus("attack") == 0)
	assert(progress.tools.countdown().is_empty() and not hud.click(compact.get_center()))
	print("OK: compact buff timer, quest clearance and expired hit area")
	stage.economy.activate(stage.save, "glasses_imprint")
	assert(progress.combat_bonus("defense") == 3)
	stage.transfer()
	assert(not stage.get_node("Maki").visible and not stage.near_vendor())
	stage.free()
	DirAccess.remove_absolute(test_dir + "/services.cfg")
	print("OK: Maki approach, range, exchange, activation, rollback, timer, combat and non-stacking")
	var full := HuntSave.new(test_dir + "/full_imprint.cfg")
	var economy := Economy.new()
	full.progress.inventory[Economy.SHARD] = 9
	while full.progress.used_slots < full.progress.bag_capacity:
		full.progress.inventory["fill%d" % full.progress.used_slots] = 1
	economy.exchange(full,"cloud_imprint")
	assert(full.progress.inventory[Economy.SHARD] == 9 and not full.progress.inventory.has("cloud_imprint"))
	full.progress.inventory[Economy.SHARD] = 8
	economy.exchange(full,"cloud_imprint")
	assert(full.progress.inventory["cloud_imprint"] == 1 and not full.progress.inventory.has(Economy.SHARD))
	DirAccess.remove_absolute(test_dir + "/full_imprint.cfg")
	print("OK: full bag prevents exchange unless the last shard frees a slot")

func check_revival() -> void:
	var stage = create_test_stage(test_dir + "/revival.cfg")
	stage.hero.position = stage.MAKI + Vector2(150, 0)
	var shop = stage.hud.shop
	var bar = stage.hud.shortcuts
	click_at(stage, bar.menu(stage.hud, bar.Menu.SHOP).get_center())
	assert(stage.shop_open and not stage.dialogue and stage.near_vendor())
	var price: int = Economy.CATALOG[Economy.REVIVE].buy
	stage.progress.yen = price * 2
	var row: int = shop.products.find(Economy.REVIVE)
	for i in 2:
		click_at(stage, shop.buy_button(row).get_center())
	assert(stage.progress.yen == 0)
	assert(HuntSave.new(stage.save_path).progress.inventory[Economy.REVIVE] == 2)
	press_in_scene(stage, KEY_ESCAPE)
	assert(not stage.shop_open and not stage.dialogue)
	stage.transfer()
	var mob = stage.targets[0]
	mob.hp -= 3
	var hp: int = mob.hp
	stage.hero.position = mob.position + Vector2(120, 0)
	var here: Vector2 = stage.hero.position
	stage.toggle_auto()
	stage.life = 1
	stage.safe_time = 0
	mob.windup = 0.01
	stage._physics_process(1.0/60)
	assert(stage.revival.waiting and stage.life == 0 and not stage.auto_enabled)
	var panel = stage.hud.revival_panel
	var paid: Vector2 = panel.button(stage.hud, true).get_center()
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage, paid)
	assert(stage.revival.waiting and stage.life == 0 and not stage.revival.message.is_empty())
	assert(stage.progress.inventory[Economy.REVIVE] == 2)
	stage.save.load_error = OK
	click_at(stage, paid)
	stage.revival.choose(stage, true)
	assert(not stage.revival.waiting and stage.life == stage.max_life)
	assert(stage.map_index == 1 and stage.targets[0] == mob and mob.hp == hp)
	assert(stage.hero.position == here and stage.safe_time == stage.revival.PROTECTION)
	assert(HuntSave.new(stage.save_path).progress.inventory[Economy.REVIVE] == 1)
	for i in 60: stage._physics_process(1.0/60)
	assert(stage.life == stage.max_life and stage.hero.rig.visible and not stage.hero.respawn.visible)
	stage.life = 0
	stage.revival.begin(stage)
	click_at(stage, panel.button(stage.hud, false).get_center())
	assert(stage.map_index == 0 and stage.progress.inventory[Economy.REVIVE] == 1)
	stage.transfer()
	stage.life = 0
	stage.revival.begin(stage)
	click_at(stage, panel.button(stage.hud, true).get_center())
	assert(not stage.progress.inventory.has(Economy.REVIVE))
	assert(not HuntSave.new(stage.save_path).progress.inventory.has(Economy.REVIVE))
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: revival shop, rollback, single charge, in-place recovery, protection and reload")

func check_dungeon_panel() -> void:
	var stage := create_test_stage(test_dir + "/dungeons.cfg")
	var hud := stage.hud
	var panel := hud.dungeons
	stage.hero.position = stage.IJICHI + Vector2(150, 60)
	stage.layout()
	click_npc(stage, stage.IJICHI)
	assert(panel.visible and not stage.dialogue)
	await process_frame
	var origin := (hud.size_ui() - panel.SIZE) * 0.5
	var before := [stage.clock, stage.life, stage.energy, stage.progress.yen]
	for i in panel.BANDS.size():
		click_at(stage, origin + panel.row(i).get_center())
		stage._physics_process(1.0/60)
		assert(panel.visible and panel.selected == i and stage.map_index == 0)
	assert(before == [stage.clock, stage.life, stage.energy, stage.progress.yen])
	click_at(stage, origin + panel.CLOSE)
	assert(not panel.visible)
	panel.open(35)
	assert(panel.selected == 1)
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	stage._unhandled_input(event)
	assert(not panel.visible)
	stage.free()
	print("OK: dungeon selection, pause, close and escape without spending or transfer")

func check_enemy_motion() -> void:
	var stage := create_test_stage(test_dir + "/motion.cfg")
	var dt := 1.0 / 60.0
	stage.hero.position = Vector2(1600,1550)
	for area in range(1, stage.Story.JOGO):
		stage.map_index = area
		stage.load_ground()
		var boss = stage.targets.back()
		for actor in [stage.targets[0], boss]:
			actor.reset()
			var last: Vector2 = actor.motion.offset
			var changes := 0
			for i in 60:
				actor.patrol(dt)
				var feet: Vector2 = actor.position
				actor.animate(dt)
				assert(actor.position == feet and actor.motion.offset.is_finite())
				if not last.is_equal_approx(actor.motion.offset): changes += 1
				last = actor.motion.offset
			assert(changes == 60 and actor.motion.gait > 0.99)
			actor.moving = false
			actor.windup = actor.TIMING.curse_windup * 0.5
			actor.animate(dt)
			assert(actor.motion.blend > 0 and actor.motion.blend < 1)
			actor.windup = 0
			actor.attack_time = actor.TIMING.attack_pose_duration * 0.6
			actor.animate(dt)
		await process_frame
		boss.reset()
		assert(boss.motion.offset == Vector2.ZERO and boss.motion.frame == -1)
		if area == stage.Story.EISHU:
			var special = boss.special
			special.active = true
			for skill in [special.Skill.FAN, special.Skill.NOVA]:
				special.skill = skill
				special.elapsed = special.charge() + 0.55 * special.duration()
				boss.animate(dt)
				boss.ground_fx.queue_redraw()
				await process_frame
		else:
			boss.mark = boss.position + Vector2(120,0)
			boss.recovery = boss.TIMING.slam_recovery_duration * 0.7
			boss.animate(dt)
			boss.ground_fx.queue_redraw()
			await process_frame
	stage.map_index = stage.Story.JOGO
	stage.load_ground()
	var trial := stage.trial
	var caster = stage.targets.back()
	caster.reset()
	trial.phase = trial.Phase.BOSS
	stage.safe_time = 0
	trial.cast(caster, "jet", caster.position, caster.position - Vector2(650,0), 0.4, 0.68)
	for i in 42: stage.update_targets(dt)
	assert(caster.motion.frame == 1 and caster.motion.offset.length() > 0)
	await process_frame
	stage.free()
	print("OK: enemy patrol at 60 Hz, pose blends, reset, slam, fan, nova and jet")

func check_field_loot() -> void:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/field.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.transfer()
	var mob = stage.targets[0]
	var boss = stage.targets.back()
	stage.hero.position = Vector2(1600, 1550)
	var left: float = mob.home.x
	var right := left
	for i in 600:
		mob.pursue(1.0/60)
		boss.pursue(1.0/60)
		left = minf(left, mob.position.x)
		right = maxf(right, mob.position.x)
		assert(absf(mob.position.x - mob.home.x) <= 136 and boss.position.distance_to(boss.home) <= 76)
	assert(left < mob.home.x - 40 and right > mob.home.x + 40)
	stage.hero.position = mob.position + Vector2(220, 0)
	var start: Vector2 = mob.position
	mob.pursue(0.1)
	assert(mob.returning and mob.position.x > start.x)
	stage.hero.position = Vector2(1600, 1550)
	for i in 110: mob.pursue(1.0/60)
	assert(not mob.returning)
	print("OK: patrol reverses at bounds, chase and return to spawn")

	stage.load_ground()
	stage.safe_time = 60.0
	stage.hero.position = mob.position - Vector2(240,0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.toggle_auto()
	stage.economy.rng.seed = 6
	mob.take_hit(mob.hp / 2)
	mob.take_hit(1)
	assert(stage.loot.piles.size() == 1 and stage.progress.yen == 0)
	var hp: int = mob.hp
	stage._physics_process(1.0/60)
	assert(stage.auto_combat.collecting and stage.auto_target == 0 and stage.destination == mob.position)
	for i in 140:
		stage._physics_process(1.0/60)
		assert(stage.auto_target == 0)
		if mob.hp < hp: break
	assert(mob.hp < hp and stage.progress.yen == 5 and stage.loot.piles.is_empty())
	assert(HuntSave.new(stage.save_path).progress.yen == 5)
	stage.stop_auto(true)
	stage.hero.action = -1
	stage.loot.drop(stage.hero.position + Vector2(300,0), {Economy.YEN: 1})
	stage.toggle_auto()
	stage._physics_process(1.0/60)
	stage.toggle_auto()
	assert(not stage.destination.is_finite() and not stage.auto_combat.collecting)
	print("OK: Auto detour for a half-health drop, resume original enemy, cancel with Q")

	stage.load_ground()
	stage.economy.rng.seed = 1
	mob.take_hit(999)
	assert(stage.loot.piles.is_empty())
	for i in [1, 2]:
		stage.economy.rng.seed = 3
		stage.targets[i].take_hit(999)
	assert(stage.loot.reserved == ["jacket","amulet"] and stage.progress.gear.owned == ["wraps"])
	stage.loot.tick(stage.loot.LIFETIME)
	assert(stage.loot.piles.is_empty() and stage.loot.reserved.is_empty())
	var p = stage.progress
	p.inventory[Economy.SHARD] = 1
	while p.used_slots < p.bag_capacity:
		p.inventory["fill_%d" % p.used_slots] = 1
	stage.loot.drop(stage.hero.position, {Economy.YEN: 10, Economy.SHARD: 1, "jacket": 1})
	stage._physics_process(0.3)
	assert(p.yen == 15 and p.inventory[Economy.SHARD] == 2 and not p.gear.owned.has("jacket"))
	assert(not stage.loot.nearest(stage.hero.position, p).is_finite())
	p.inventory.erase("fill_2")
	stage._physics_process(0.1)
	assert(p.gear.owned.has("jacket") and stage.loot.piles.is_empty() and p.yen == 15)
	assert(HuntSave.new(stage.save_path).progress.gear.owned == p.gear.owned)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: empty rolls, unique gear, expiry, partial pickup, full bag and reload")

func check_auto_radius(stage, anchor: Vector2) -> void:
	var auto = stage.auto_combat
	var values: Dictionary = stage.settings.values
	for actor in stage.targets: actor.position = anchor + Vector2(900, 0)
	stage.targets[0].position = anchor + Vector2(300, 0)
	stage.hero.position = anchor
	values.radius = 500
	stage.toggle_auto()
	assert(stage.auto_enabled and stage.auto_target == 0)
	# Ground distance divides the vertical axis by the projection.
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		assert(auto.contains(anchor + direction * stage.PROJECT * 499))
		assert(not auto.contains(anchor + direction * stage.PROJECT * 501))
	# The other enemies are near the hero now, but still outside the starting area.
	stage.hero.position = anchor + Vector2(450, 0)
	assert(auto.contains(anchor - Vector2(499, 0)) and not auto.contains(anchor + Vector2(501, 0)))
	stage.targets[0].hp = 0
	stage.update_targets(0.01)
	assert(stage.auto_enabled and stage.auto_target == -1)
	stage.toggle_auto()
	stage.toggle_auto()
	assert(auto.contains(anchor + Vector2(900, 0)) and stage.auto_target > 0)
	stage.toggle_auto()
	stage.hero.position = anchor
	values.radius = 0
	stage.toggle_auto()
	assert(stage.auto_target > 0)
	for corner in [stage.YARD.position, stage.YARD.end]: assert(auto.contains(corner))
	stage.toggle_auto()
	print("OK: Auto radius stays at its starting point, restarts and covers the whole map at zero")

func check_loot_settings(stage, anchor: Vector2) -> void:
	var values: Dictionary = stage.settings.values
	var progress = stage.progress
	var items := {Economy.YEN: 10, Economy.SHARD: 1, Economy.STONE: 1, "jacket": 1}
	var kinds := ["yen", "gear", "materials"]
	stage.hero.position = anchor
	values.radius = 0
	stage.toggle_auto()
	for enabled_kind in kinds + [""]:
		for kind in kinds: values[kind] = kind == enabled_kind
		progress.yen = 0
		progress.gear.owned.erase("jacket")
		progress.inventory.clear()
		stage.loot.clear()
		stage.loot.drop(anchor, items.duplicate())
		stage.loot.tick(stage.loot.LAND_TIME)
		var changed: bool = stage.loot.collect(anchor, progress, stage.hud.shop.notify_player, stage.auto_combat)
		assert(changed != enabled_kind.is_empty())
		assert(stage.loot.piles.size() == 1)
		assert(progress.yen == (10 if enabled_kind == "yen" else 0))
		assert(progress.gear.owned.has("jacket") == (enabled_kind == "gear"))
		assert(stage.loot.reserved.has("jacket") == (enabled_kind != "gear"))
		for id in [Economy.SHARD, Economy.STONE]:
			assert(progress.inventory.get(id, 0) == (1 if enabled_kind == "materials" else 0))
		# Manual pickup ignores the filters and takes whatever Auto left behind.
		assert(stage.loot.collect(anchor, progress, stage.hud.shop.notify_player))
		assert(stage.loot.piles.is_empty() and progress.yen == 10 and progress.gear.owned.has("jacket"))
		assert(progress.inventory[Economy.SHARD] == 1 and progress.inventory[Economy.STONE] == 1)
	stage.toggle_auto()

	# Exercise the same rules through the game loop, away from every enemy.
	for kind in kinds: values[kind] = false
	values.radius = 500
	stage.toggle_auto()
	assert(stage.auto_target == -1)
	stage.loot.drop(anchor, {Economy.YEN: 5})
	stage._physics_process(0.3)
	assert(progress.yen == 10 and not stage.auto_combat.collecting and stage.hero.position == anchor)
	stage.toggle_auto()
	stage._physics_process(1.0/60)
	assert(progress.yen == 15 and stage.loot.piles.is_empty())
	stage.toggle_auto()
	values.yen = true
	stage.loot.drop(anchor + Vector2(600, 0), {Economy.YEN: 5})
	stage._physics_process(1.0/60)
	assert(not stage.auto_combat.collecting and stage.hero.position == anchor)
	stage.loot.drop(anchor + Vector2(300, 0), {Economy.YEN: 5})
	stage._physics_process(1.0/60)
	assert(stage.auto_combat.collecting and stage.destination == anchor + Vector2(300, 0))
	stage.toggle_auto()
	stage.loot.clear()
	print("OK: Auto loot filters, radius detour and unrestricted manual pickup")

func check_auto_potions(stage, anchor: Vector2) -> void:
	var values: Dictionary = stage.settings.values
	var items: Dictionary = stage.progress.inventory
	stage.hero.position = anchor
	values.radius = 500
	items[Economy.HP] = 3
	items[Economy.CE] = 3
	stage.economy.cooldown = 0
	stage.life = 1
	stage.energy = 1
	stage.toggle_auto()
	stage.auto_potion()
	assert(items[Economy.HP] == 3 and items[Economy.CE] == 3)
	stage.toggle_auto()
	values.hp = 50
	values.ce = 50
	stage.auto_potion()
	assert(items[Economy.HP] == 3 and items[Economy.CE] == 3 and stage.life == 1)
	stage.toggle_auto()
	stage.life = 60
	stage.energy = 60
	stage.auto_potion()
	assert(items[Economy.HP] == 3 and items[Economy.CE] == 3 and stage.economy.cooldown == 0)
	stage.life = 40
	stage.energy = 40
	stage.save.load_error = ERR_CANT_CREATE
	stage.auto_potion()
	assert(items[Economy.HP] == 3 and items[Economy.CE] == 3 and stage.life == 40 and stage.energy == 40)
	stage.save.load_error = OK
	# HP goes first, then CE waits for the shared cooldown.
	stage.auto_potion()
	assert(items[Economy.HP] == 2 and items[Economy.CE] == 3 and stage.life == 80)
	assert(stage.economy.cooldown == Economy.POTION_DELAY)
	stage.auto_potion()
	assert(items[Economy.CE] == 3 and stage.energy == 40)
	stage.economy.cooldown = 0
	stage.auto_potion()
	assert(items[Economy.HP] == 2 and items[Economy.CE] == 2 and stage.energy == 75)
	assert(HuntSave.new(stage.save_path).progress.inventory == items)
	# Missing HP potions must not block CE recovery.
	items.erase(Economy.HP)
	stage.economy.cooldown = 0
	stage.life = 40
	stage.energy = 40
	stage.auto_potion()
	assert(items[Economy.CE] == 1 and stage.life == 40 and stage.energy == 75)
	items[Economy.HP] = 1
	stage.economy.cooldown = 0
	stage._physics_process(1.0/60)
	assert(not items.has(Economy.HP) and items[Economy.CE] == 1 and stage.life >= 80)
	stage.toggle_auto()
	print("OK: Auto potion thresholds, HP priority, shared cooldown, rollback and game loop")

func check_options_panel() -> void:
	var path := test_dir + "/preferences.cfg"
	var stage := create_test_stage(path)
	var theme := stage.settings.music.stream as AudioStreamOggVorbis
	assert(theme != null and theme.loop and theme.get_length() > 0)
	var hud := stage.hud
	var panel := hud.options
	var bar := hud.shortcuts
	var at := panel.origin(hud)
	click_at(stage, bar.menu(hud, bar.Menu.SETTINGS).get_center())
	assert(panel.open and not panel.gameplay)
	var before := stage.clock
	stage._physics_process(1.0/60)
	await process_frame
	assert(stage.clock == before)
	click_at(stage, panel.track(panel.row(at, 1)).get_center())
	assert(panel.draft.music == 50 and is_equal_approx(stage.settings.music.volume_linear, 0.5))
	press_in_scene(stage, KEY_ESCAPE)
	assert(not panel.open and stage.settings.values.music == 25)
	click_at(stage, bar.menu(hud, bar.Menu.GAMEPLAY).get_center())
	assert(panel.open and panel.gameplay)
	stage._physics_process(1.0/60)
	await process_frame
	var bar_rect := panel.track(panel.row(at, 0))
	var pointer := InputEventMouseButton.new()
	pointer.button_index = MOUSE_BUTTON_LEFT
	pointer.position = bar_rect.get_center() * hud.scale
	pointer.pressed = true
	stage._unhandled_input(pointer)
	var goal := bar_rect.position + Vector2(bar_rect.size.x * 500.0 / stage.settings.max_radius, 4)
	hover_at(stage, goal)
	pointer.pressed = false
	stage._unhandled_input(pointer)
	assert(panel.draft.radius == 500 and stage.settings.values.radius == 0)
	click_at(stage, panel.track(panel.row(at, 1)).get_center())
	click_at(stage, panel.row(at, 3).get_center())
	click_at(stage, panel.button(at, true).get_center())
	assert(not panel.open and stage.auto_combat.options.hp == 50 and not stage.auto_combat.options.yen)
	stage.free()
	stage = create_test_stage(path)
	assert(stage.settings.values.hp == 50 and not stage.settings.values.yen and stage.settings.values.radius == 500)
	DirAccess.remove_absolute(stage.settings.path)
	stage.free()
	print("OK: settings pause, preview, cancel, apply and reload")

func check_gameplay_settings() -> void:
	var stage = create_test_stage(test_dir + "/gameplay.cfg")
	var values: Dictionary = stage.settings.values
	assert(values.has_all(["hp", "ce", "radius", "yen", "gear", "materials"]))
	assert(values.hp == 0 and values.ce == 0)
	for kind in ["yen", "gear", "materials"]: assert(values[kind] is bool)
	stage.transfer()
	stage.safe_time = 60.0
	var anchor := Vector2(1600, 1000)
	check_auto_radius(stage, anchor)
	check_loot_settings(stage, anchor)
	check_auto_potions(stage, anchor)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()

func check_forest(stage):
	stage.transfer()
	assert(stage.targets.size()==13 and stage.targets.back().boss)
	var boss = stage.targets.back()
	var boss_home: Vector2 = boss.home
	assert(boss_home == Vector2(3010, 963))
	stage.hero.position = boss_home-Vector2(360,0)
	for i in 30: stage._physics_process(1.0/60)
	await snap("boss")
	for i in 115: stage._physics_process(1.0/60)
	assert(boss.moving and boss.position.x<boss_home.x)
	await snap("walk")
	for i in 42: stage._physics_process(1.0/60)
	assert(boss.charging>0 and boss.mark==stage.hero.position)
	await snap("charge")
	stage.hero.position.y += 160
	for i in 35:
		stage._physics_process(1.0/60)
		assert(stage.hero.reaction.kind == Hero.ReactionPose.Kind.NONE)
	assert(boss.recovery>0 and stage.life==stage.max_life)
	await snap("slam")
	stage.load_ground()
	stage.hero.position = boss_home-Vector2(128,0)
	var staggered := false
	for i in 215:
		stage._physics_process(1.0/60)
		if stage.hero.reaction.kind == Hero.ReactionPose.Kind.HEAVY:
			staggered = true
	assert(staggered and stage.life<stage.max_life)
	stage.life = 1
	for i in 240:
		stage._physics_process(1.0/60)
		if stage.revival.waiting: break
	assert(stage.map_index == 1 and stage.revival.waiting and stage.life == 0)
	var panel = stage.hud.revival_panel
	var village: Rect2 = panel.button(stage.hud, false)
	var paid: Rect2 = panel.button(stage.hud, true)
	assert(Rect2(Vector2.ZERO, stage.hud.size_ui()).encloses(panel.bounds(stage.hud)))
	assert(not village.intersects(paid))
	var position_before: Vector2 = stage.hero.position
	var boss_before: Vector2 = stage.targets.back().position
	click_at(stage, paid.get_center())
	for key in [KEY_I, KEY_Q, KEY_M, KEY_SPACE]: press_in_scene(stage, key)
	for i in 180: stage._physics_process(1.0/60)
	assert(stage.revival.waiting and stage.life == 0 and not stage.auto_enabled)
	assert(not stage.hud.bag.open and not stage.hud.atlas.visible and stage.hero.action == -1)
	assert(stage.hero.position == position_before and stage.targets.back().position == boss_before)
	assert(stage.hero.respawn.visible and not stage.hero.rig.visible)
	assert(stage.get_node("Sprite").z_index > stage.loot.z_index)
	assert(stage.get_node("Sprite").z_index > boss.z_index)
	await snap("revival")
	click_at(stage, panel.button(stage.hud, false).get_center())
	assert(stage.map_index==0 and stage.life==stage.max_life and not stage.revival.waiting)
	assert(stage.get_node("Sprite").z_index == 0)
	assert(not stage.hero.respawn.visible and stage.hero.rig.visible)
	stage.transfer()
	assert(not stage.hero.respawn.visible and stage.hero.rig.visible)
	assert(stage.hero.reaction.kind == Hero.ReactionPose.Kind.NONE)
	stage.economy.rng.seed = 1234
	stage.toggle_auto()
	var saw_respawn := false
	for i in 7800:
		stage._physics_process(1.0/60)
		for index in stage.encounters.defeated:
			if stage.targets[index].hp > 0: saw_respawn = true
		if stage.progress.forest_complete or stage.revival.waiting: break
	print("Forest: ",stage.map_index," remaining ",stage.remaining_spawns()," life ",stage.life," at ",stage.hero.position)
	assert(stage.map_index == 1 and stage.remaining_spawns() == 0 and saw_respawn)
	assert(stage.progress.forest_complete and stage.auto_enabled and stage.progress.yen > 0)
	for i in 180: stage._physics_process(1.0/60)
	assert(stage.auto_enabled and stage.auto_target >= 0)
	await snap("resume")
	stage.toggle_auto()
	assert(not stage.auto_enabled and stage.auto_target == -1)
	print("OK: forest boss, defeat, Auto sweep with independent respawns")

func check_respawn_rules(stage) -> void:
	stage.transfer()
	assert(stage.targets.size() == 6 and stage.training_post_position == stage.targets[0].position)
	var columns: Array[float] = []
	for dummy in stage.targets:
		assert(dummy.position.y == stage.training_post_position.y and dummy.position.y > stage.YARD.get_center().y)
		assert(stage.YARD.has_point(dummy.position))
		columns.append(dummy.position.x)
	columns.sort()
	for i in range(1, columns.size()):
		assert(columns[i] - columns[i-1] == columns[1] - columns[0])
		assert(columns[i] - columns[i-1] > stage.hero.STRIKE_GAP + stage.hero.SLASH_RADIUS)
	print("OK: six evenly spaced straw dummies in a single lower row")
	var post = stage.targets[0]
	post.hp = 0
	assert(not stage.encounters.tick_respawn(5.5, false))
	assert(not stage.encounters.tick_respawn(0.5, true))
	assert(not stage.encounters.tick_respawn(0.5, false) and post.hp == 0)
	assert(stage.encounters.tick_respawn(5.5, false) and post.hp == post.max_hp)

	post.hp = 0
	assert(not stage.encounters.tick_respawn(5.5, false))
	stage.load_ground()
	post.hp = 0
	assert(not stage.encounters.tick_respawn(0.5, false) and post.hp == 0)

	stage.transfer()
	var first = stage.targets[0]
	var second = stage.targets[1]
	var boss = stage.targets.back()
	first.position += Vector2(60, 0)
	first.take_hit(999)
	boss.take_hit(999)
	stage.targets[2].take_hit(1)
	var wounded: int = stage.targets[2].hp
	assert(not stage.encounters.tick_respawn(2, true))
	second.take_hit(999)
	assert(not stage.encounters.tick_respawn(2.99, true))
	assert(stage.encounters.tick_respawn(0.01, true))
	assert(first.hp == first.max_hp and first.position == first.home and second.hp == 0 and boss.hp == 0)
	assert(stage.targets[2].hp == wounded and stage.remaining_spawns() == 10)
	assert(stage.encounters.tick_respawn(2.0, false) and second.hp == second.max_hp and boss.hp == 0)
	assert(stage.encounters.tick_respawn(1.0, false) and boss.hp == boss.max_hp)
	first.take_hit(999)
	assert(stage.remaining_spawns() == 10)
	stage.load_ground()
	assert(stage.remaining_spawns() == 13 and stage.loot.piles.is_empty())
	print("OK: training timer, staggered forest spawns, home position and unique quest credit")

func check_auto(stage):
	stage.load_ground()
	assert(stage.targets.size()==6)
	stage.energy = 100
	stage.hero.buff = 0
	# Replay training with a fresh profile to exercise the automatic route.
	DirAccess.remove_absolute(stage.save_path)
	stage.save = HuntSave.new(stage.save_path)
	stage.training = 1
	stage.hero.position = Vector2(3100,720)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_target==5)
	stage._physics_process(1.0/60)
	assert(stage.destination.is_finite())
	key(KEY_D,true)
	stage._physics_process(1.0/60)
	key(KEY_D,false)
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.training_post_position-Vector2(130,260)
	click_at(stage,stage.hud.auto_center())
	assert(stage.auto_target==0)
	var actions := {}
	var second := false
	for tick in 5400:
		stage._physics_process(1.0/60)
		actions[stage.hero.action] = true
		if tick==105: await snap("auto")
		if stage.auto_target>0: second = true
		if stage.auto_target<0: break
	assert(second and stage.auto_target==-1 and stage.live_targets().is_empty())
	assert(stage.training==3)
	for action in 7: assert(actions.has(action))
	assert(stage.auto_enabled)
	click_at(stage,stage.hud.auto_center())
	assert(not stage.auto_enabled)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_enabled and stage.auto_target==-1)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(not stage.auto_enabled)
	for tick in 450: stage._physics_process(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1 and stage.live_targets().size()==6)
	stage.hero.position = Vector2(3100,720)
	var button: Vector2 = stage.hud.auto_center()
	assert(not stage.hud.over_auto(button + Vector2(0,25)))
	assert(not stage.hud.over_auto(stage.hud.skill_center(1)))
	click_at(stage,button - Vector2(34,0))
	assert(stage.auto_enabled)
	stage._physics_process(1.0/60)
	assert(stage.destination.is_finite())
	click_at(stage,button + Vector2(34,0))
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.training_post_position-Vector2(130,0)
	stage.energy = 0
	click_at(stage,button)
	stage._physics_process(1.0/60)
	assert(stage.hero.action in [0,1,2])
	key(KEY_Q,true)
	key(KEY_Q,false)
	for tick in 45: stage._physics_process(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1)
	print("OK: button cancels travel, empty energy fallback and Q stop")
	print("OK: Auto toggle, movement override, full kit, retarget, stop and reset")

func check_punch(stage):
	stage.hero.buff = 0
	var sheet := Image.create(1440,630,false,Image.FORMAT_RGBA8)
	for row in 3:
		var side := -1 if row==2 else 1
		stage.hero.position = stage.training_post_position-Vector2(130*side if row>0 else 400,0)
		stage.direction = Vector2(side,0)
		stage.energy = 100
		stage.hero.pose(stage.hero.cooldown(3), 0, false)
		stage.cast(3)
		var frames := {}
		var ticks := [2,7,11,14,17,25] if row==0 else [2,7,11,14,17,31]
		for tick in range(1,51):
			stage._physics_process(1.0/60)
			if stage.hero.action==5:
				frames[stage.hero.frame] = true
			if tick==17:
				assert(stage.hero.connected==(row>0))
				assert(stage.hero.frame==4 and stage.hero.scale.x*side>0)
			if tick not in ticks or DisplayServer.get_name()=="headless": continue
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var at: Vector2 = root.canvas_transform*stage.hero.position
			var extent := Vector2(240,210)*root.canvas_transform.x.x
			var rect := Rect2(at-extent*Vector2(0.41 if side>0 else 0.59,0.90),extent)
			var cell := img.get_region(Rect2i(rect))
			cell.resize(240,210,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cell,Rect2i(0,0,240,210),Vector2i(ticks.find(tick)*240,row*210))
		assert(frames.size()==6 and stage.hero.action==-1)
	if DisplayServer.get_name()!="headless":
		sheet.save_png(OS.get_environment("TEMP")+"/huntpunchposes.png")
	print("OK: six punch poses, miss and contact in both directions")

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	if tag=="scale":
		img = img.get_region(Rect2i(640,110,510,413))
	else:
		img.resize(1120,630,Image.INTERPOLATE_NEAREST)
	img.save_png(OS.get_environment("TEMP")+"/hunt"+tag+".png")
