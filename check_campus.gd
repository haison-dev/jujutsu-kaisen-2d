extends SceneTree

# Load the scene before its shared scripts so Megumi's atlas has its script on first use.
const CAMPUS := preload("res://world/campus.tscn")
const COMBAT_PROFILE := preload("res://characters/yuji/combat.tres")
const Hero := preload("res://characters/yuji/yuji.gd")
const ForestCurse := preload("res://characters/enemies/forest_curse.gd")
const StoryCurse := preload("res://characters/enemies/story/story_curse.gd")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const LocalAccounts := preload("res://world/accounts/local_accounts.gd")
var test_dir := "user://campus_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize():
	# Random crits and dodges would make exact HP checks unreliable.
	var rules := HuntSave.Progress.BUILDS
	rules.base["crit"] = 0.0
	rules.base["dodge"] = 0.0
	run.call_deferred()

func create_test_stage(save_path: String, class_id := HuntSave.Progress.Classes.YUJI) -> CampusGame:
	var stage = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.combat.profile = stage.combat.profile.duplicate()
	stage.combat.profile.critical_chance = 0.0
	stage.save_path = save_path
	root.add_child(stage)
	stage.set_physics_process(false)
	if stage.progress.lessons.levels.is_empty(): learn_all(stage)
	return stage

# A Megumi character past the training, so every area of the first region is open for fights.
func create_megumi_stage(file_name: String) -> CampusGame:
	var stage := create_test_stage(test_dir + "/" + file_name, HuntSave.Progress.Classes.MEGUMI)
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	return stage

# Most checks are about fighting, not about learning, so they start with every skill at level 1.
func learn_all(stage: CampusGame) -> void:
	for id: String in stage.progress.lessons.book: stage.progress.lessons.levels[id] = 1

# Grants a piece with fixed lines. HP, crit and dodge lines would change exact values.
func give_gear(gear, id: String) -> String:
	return gear.grant(id, 1, fixed_lines(gear, id))

func fixed_lines(gear, id: String) -> Dictionary:
	var row: Dictionary = gear.item(id)
	var lines := {}
	for stat in gear.AFFIXES.pools[row.slot]:
		if lines.size() == gear.AFFIXES.lines_per_rarity[row.tier]: break
		if stat not in ["hp", "crit", "dodge"]: lines[stat] = gear.AFFIXES.maximums[stat]
	return lines

func check_zones() -> void:
	const Catalog := preload("res://world/zones/catalog.gd")
	var zones := Catalog.load_zones()
	assert(Catalog.validation_error(zones).is_empty())
	assert(zones.is_read_only() and zones[0].destination == 1)
	for i in range(1, zones.size()):
		assert((zones[i].floor_light != Vector4.ZERO) == (i in range(CampusGame.SHRINE, CampusGame.KAWASAKI + 1)))
		# From Kawasaki on the road runs straight from zone to zone.
		assert(zones[i].destination == ([1, 0, 1, 2, 3, 6, 4, 5, 1, 7][i] if i < 10 else i - 1))
		assert(zones[i].is_side_area == (i == CampusGame.FOREST_BOSS))
		for exit in zones[i].gates: assert(zones[exit.destination].gate_to(i) != null)
	assert(zones[CampusGame.FOREST].gates.map(func(exit) -> int: return exit.destination) == [0, CampusGame.SHRINE, CampusGame.FOREST_BOSS])
	assert(zones[CampusGame.DETENTION_WING].region == Catalog.Zone.Region.TOKYO)
	assert(zones[CampusGame.KAWASAKI].region == Catalog.Zone.Region.KAWASAKI)
	assert(Catalog.Zone.REGION_LEVELS[Catalog.Zone.Region.KAWASAKI] == Vector2i(20, 29))
	var invalid := zones.duplicate()
	invalid[1] = zones[1].duplicate()
	invalid[1].region = Catalog.Zone.Region.KAWASAKI
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid[1].region = Catalog.Zone.Region.TOKYO
	invalid[1].menu_row = zones[0].menu_row
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid[1].menu_row = zones[1].menu_row
	invalid[1].gates = zones[1].gates.duplicate()
	invalid[1].gates.append(zones[2].gates[1])
	assert(Catalog.validation_error(invalid).contains("route order"))
	invalid[1].gates.pop_back()
	invalid[1].gates[0] = zones[1].gates[0].duplicate()
	invalid[1].gates[0].destination = zones.size()
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid[1].gates[0].destination = 0
	invalid[1].walk_y = Vector2(1200, 1100)
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid[1].walk_y = Vector2.ZERO
	invalid[1].gates[0].at = Vector2.ZERO
	assert(not Catalog.validation_error(invalid).is_empty())
	assert(Catalog.validation_error(zones).is_empty())
	invalid[1] = zones[1].duplicate()
	invalid[1].trail_offsets = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.UP])
	assert(Catalog.validation_error(invalid).is_empty())
	invalid[1].trail_offsets.append(Vector2.DOWN)
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid[1].trail_offsets = PackedVector2Array([Vector2.ZERO, Vector2.INF, Vector2.UP])
	assert(not Catalog.validation_error(invalid).is_empty())
	# A side area is a dead end behind the last gate of its parent, in the same region.
	invalid = zones.duplicate()
	var forest := zones[CampusGame.FOREST].duplicate()
	invalid[CampusGame.FOREST] = forest
	var exits: Array = forest.gates.duplicate()
	for order in [[0, 2, 1], [0, 1]]:
		forest.gates = forest.gates.duplicate()
		forest.gates.assign(order.map(func(slot: int) -> Resource: return exits[slot]))
		assert(not Catalog.validation_error(invalid).is_empty())
	forest.gates.assign(exits)
	assert(Catalog.validation_error(invalid).is_empty())
	var side := zones[CampusGame.FOREST_BOSS].duplicate()
	invalid[CampusGame.FOREST_BOSS] = side
	side.region = Catalog.Zone.Region.KAWASAKI
	assert(Catalog.validation_error(invalid).contains("main route"))
	side.region = Catalog.Zone.Region.TOKYO
	side.gates = side.gates.duplicate()
	side.gates.append(zones[CampusGame.SHRINE].gates[1])
	assert(Catalog.validation_error(invalid).contains("exactly one gate"))
	side.gates.pop_back()
	assert(Catalog.validation_error(invalid).is_empty())
	# A zone on the main route cannot lose its landmark.
	invalid[CampusGame.SHRINE] = zones[CampusGame.SHRINE].duplicate()
	invalid[CampusGame.SHRINE].landmark_art = null
	assert(not Catalog.validation_error(invalid).is_empty())
	invalid = zones.duplicate()
	for zone in zones:
		var enlarged := zone.area == CampusGame.FOREST or (zone.area > CampusGame.FOREST_BOSS and zone.encounter != null)
		assert(zone.map_size == (Vector2(4224, 2563) if enlarged else CampusGame.MAP_SIZE))
		assert(enlarged or zone.yard == CampusGame.YARD)
	for size in [Vector2(3000, 1820), Vector2(4224, 2136), Vector2(INF, 2563)]:
		invalid[1] = zones[1].duplicate()
		invalid[1].map_size = size
		assert(Catalog.validation_error(invalid).contains("map size"))
	print("OK: zone routes, trail offsets, menu rows, gate positions, map sizes and movement limits")

func check_forest_layout() -> void:
	var stage := create_test_stage(test_dir + "/forest_layout.cfg")
	assert(stage.map_size == stage.MAP_SIZE and stage.yard == stage.YARD)
	stage.transfer()
	var spawns: Array = stage.zone.encounter.spawns
	assert(spawns.size() == 36 and stage.targets.all(func(actor) -> bool: return not actor.boss))
	assert(stage.map_size == Vector2(4224, 2563) and stage.yard.get_area() > stage.YARD.get_area() * 1.4)
	assert(stage.ground_grade.get_shader_parameter("map_size") == stage.map_size)
	# The same part of the painting stays walkable in every zone.
	for fraction in [Vector2.ZERO, Vector2(0.06, 1), Vector2(0.15, 1), Vector2(0.5, 1), Vector2.ONE]:
		var here: Vector2 = stage.constrain(stage.map_size * fraction) / stage.map_size
		var movement := stage.Movement.new(stage.PROJECT, stage.YARD, [])
		assert(here.distance_to(movement.constrain(stage.MAP_SIZE * fraction) / stage.MAP_SIZE) < 0.0005)
	for i in spawns.size():
		var at: Vector2 = spawns[i].position
		assert(stage.yard.grow(-60).has_point(at) and stage.constrain(at) == at)
		for exit in stage.zone.gates:
			for spot: Vector2 in [exit.at, exit.arrival]:
				assert(((at - spot) / stage.PROJECT).length() > 500.0)
		for j in i: assert(((at - spawns[j].position) / stage.PROJECT).length() > 150.0)
	# Everyone in a party of five has a pack nearby.
	for i in spawns.size():
		var pack := 0
		for j in spawns.size():
			if i != j and ((spawns[i].position - spawns[j].position) / stage.PROJECT).length() < 300.0: pack += 1
		assert(pack >= 1 and pack <= 3)
	stage.transfer(stage.FOREST_BOSS)
	assert(stage.map_index == stage.FOREST_BOSS and stage.map_size == stage.MAP_SIZE and stage.yard == stage.YARD)
	assert(stage.targets.size() == 1 and stage.targets[0].boss and stage.targets[0].boss_name == stage.forest_boss_name())
	var home: Vector2 = stage.targets[0].home
	assert(stage.constrain(home) == home)
	for spot: Vector2 in [stage.zone.gate, stage.zone.gates[0].arrival]:
		assert(((home - spot) / stage.PROJECT).length() > 500.0)
	stage.transfer(0)
	assert(stage.map_size == stage.MAP_SIZE and stage.constrain(stage.MAP_SIZE) == Vector2(3324, 1550))
	assert(stage.ground_grade.get_shader_parameter("map_size") == stage.MAP_SIZE)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: larger forest, packs away from gates and original size after leaving")

# Drive the real damage and reward paths, including bosses that must survive at 1 HP.
func hit_for_max_hp(target: HuntSave.Progress.Target) -> void:
	target.take_hit(target.max_hp)

func check_forest_goal() -> void:
	var stage := create_test_stage(test_dir + "/forest_goal.cfg")
	var tally: RefCounted = stage.encounters
	# Kills made before the training ends are forgotten on leaving.
	stage.transfer(stage.FOREST)
	hit_for_max_hp(stage.targets[0])
	stage.transfer(stage.FOREST_BOSS)
	assert(tally.mobs_owed() == 12)
	stage.transfer(0)
	stage.progress.tutorial.progress = stage.progress.Tutorial.Progress.COMPLETE
	stage.transfer(stage.FOREST)
	var definition: Resource = stage.zone.encounter
	assert(definition.clear_goal == 12 and stage.remaining_spawns() == 13)
	assert(definition.respawn_seconds == 4.0 and stage.zones[stage.FOREST_BOSS].encounter.boss_respawn_seconds == 8.0)
	assert(tally.mobs_owed() == 12 and tally.boss_owed() == 1)
	for i in 11: hit_for_max_hp(stage.targets[i])
	assert(tally.mobs_owed() == 1 and tally.boss_owed() == 1 and not stage.auto_skip().has(20))
	# A second kill of the same spawn does not count.
	stage.targets[0].reset()
	assert(stage.auto_skip().has(0))
	hit_for_max_hp(stage.targets[0])
	assert(stage.remaining_spawns() == 2)
	# Neither the other zone nor the village forgets the kills.
	for area in [stage.FOREST_BOSS, 0]:
		stage.transfer(area)
		stage.transfer(stage.FOREST)
		assert(tally.mobs_owed() == 1 and tally.boss_owed() == 1 and stage.auto_skip().size() == 11)
	stage.life = 0
	stage.revival.begin(stage)
	stage.revival.choose(stage, false)
	assert(stage.map_index == 0)
	stage.transfer(stage.FOREST)
	assert(stage.remaining_spawns() == 2)
	hit_for_max_hp(stage.targets[11])
	assert(tally.mobs_owed() == 0 and tally.boss_owed() == 1)
	assert(not stage.progress.try_clear_forest(stage.remaining_spawns()))
	# The rest of the quest is behind the gate. Auto keeps farming here and never leaves.
	stage.hero.position = stage.zone.gate_to(stage.FOREST_BOSS).arrival
	stage.toggle_auto()
	for i in 600:
		stage.life = stage.max_life
		stage.advance(1.0 / 60)
		assert(stage.map_index == stage.FOREST and not stage.transition.visible)
	assert(stage.auto_enabled and stage.auto_target >= 0 and stage.remaining_spawns() == 1)
	stage.stop_auto(true)
	stage.transfer(stage.FOREST_BOSS)
	assert(tally.mobs_owed() == 0 and stage.targets[0].hp > 0)
	hit_for_max_hp(stage.targets[0])
	assert(stage.remaining_spawns() == 0)
	stage.advance(1.0 / 60)
	assert(stage.progress.forest_complete and stage.auto_skip().is_empty())
	# The boss may also fall first.
	stage.progress.forest_complete = false
	stage.transfer(0)
	stage.progress.forest_complete = true
	stage.transfer(stage.FOREST_BOSS)
	stage.progress.forest_complete = false
	stage.load_ground()
	assert(stage.remaining_spawns() == 13)
	hit_for_max_hp(stage.targets[0])
	assert(tally.mobs_owed() == 12 and tally.boss_owed() == 0)
	stage.toggle_auto()
	for i in 540: stage.advance(1.0 / 60)
	assert(stage.map_index == stage.FOREST_BOSS and stage.auto_enabled and stage.auto_target == 0)
	stage.stop_auto(true)
	stage.transfer(stage.FOREST)
	assert(tally.mobs_owed() == 12 and tally.boss_owed() == 0)
	for i in 12: hit_for_max_hp(stage.targets[i])
	assert(stage.remaining_spawns() == 0)
	stage.advance(1.0 / 60)
	assert(stage.progress.forest_complete)
	# The reward is saved. Progress toward it only lasts for the session.
	assert(HuntSave.new(stage.save_path).progress.forest_complete)
	for goal in [-1, 37]:
		var invalid: Resource = definition.duplicate()
		invalid.clear_goal = goal
		assert(invalid.validation_error().contains("clear goal"))
	stage.free()
	stage = create_test_stage(test_dir + "/forest_goal.cfg")
	assert(stage.progress.forest_complete and stage.map_index == 0)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: first forest clear needs twelve different enemies and the boss next door, in any order")

func check_forest_map_clicks() -> void:
	var stage := create_test_stage(test_dir + "/forest_map.cfg")
	stage.transfer()
	stage.safe_time = 60.0
	# Beyond the right edge of the original map size.
	var goal := Vector2(3800, 900)
	assert(goal.x > stage.YARD.end.x and stage.constrain(goal) == goal)
	stage.hero.position = goal - Vector2(500, 0)
	var atlas = stage.hud.atlas
	atlas.open_map()
	click_at(stage, atlas.position + atlas.AREA.position + goal / stage.map_size * atlas.AREA.size)
	assert(not atlas.visible and stage.destination.distance_to(goal) < 0.01)
	for i in 120: stage.advance(1.0 / 60)
	assert(stage.hero.position.distance_to(goal) < 1.0)
	# Both markers lie within reach of the cursor, so the nearer one wins in either order.
	var scale: Vector2 = atlas.AREA.size / stage.map_size
	for order in [[0, 1], [1, 0]]:
		var near: Node2D = stage.targets[order[0]]
		var other: Node2D = stage.targets[order[1]]
		near.position = Vector2(2000, 900)
		other.position = near.position + Vector2(40, 0)
		atlas.open_map()
		assert(atlas.zoom == 1.0 and atlas.pan == Vector2.ZERO)
		click_at(stage, atlas.position + atlas.AREA.position + (near.position - Vector2(8, 0)) * scale)
		assert(not atlas.visible and stage.destination.distance_to(near.position - Vector2(130, 0)) < 0.01)
	# The third button walks to the side gate. Only the forest has it.
	stage.hero.position = stage.zone.gate_to(stage.FOREST_BOSS).arrival - Vector2(200, 0)
	stage.destination = Vector2.INF
	stage.toggle_auto()
	atlas.open_map()
	var button: Vector2 = atlas.position + atlas.link(2).get_center()
	assert(atlas.link(2).has_point(button - atlas.position) and not atlas.link(1).has_point(button - atlas.position))
	click_at(stage, button)
	assert(not atlas.visible and not stage.auto_enabled and not stage.transition.visible)
	assert(stage.route_target == stage.FOREST_BOSS and stage.destination == stage.zone.gate_to(stage.FOREST_BOSS).at)
	wait_for_area(stage, stage.FOREST_BOSS, 360)
	for area in [stage.FOREST_BOSS, stage.SHRINE]:
		if area == stage.SHRINE:
			stage.progress.quests.counts[stage.progress.quests.MAIN.id] = 0
			stage.transfer(area)
		assert(stage.map_index == area)
		stage.destination = Vector2.INF
		atlas.open_map()
		click_at(stage, button)
		assert(atlas.visible and stage.route_target == -1 and not stage.destination.is_finite())
		atlas.hide()
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: area map reaches the added ground, picks the nearest of two close enemies and leads to the side gate")

# The minimap only opens the current area. M always leads to the world map.
func check_map_shortcuts() -> void:
	var stage := create_test_stage(test_dir + "/map_shortcuts.cfg")
	stage.progress.tutorial.progress = stage.progress.Tutorial.Progress.COMPLETE
	stage.progress.story.chapter = 2
	stage.progress.story.step = stage.Story.Step.COMPLETE
	var hud := stage.hud
	var atlas = hud.atlas
	for area in [0, stage.KAWASAKI, 1]:
		stage.transfer(area)
		stage.safe_time = 60.0
		var spots: Array[Vector2] = [Vector2(0.5, 0.7) * stage.map_size]
		for id in stage.npcs: spots.append(stage.npcs[id].feet)
		for exit in stage.zone.gates: spots.append(exit.at)
		if area == 1: spots.append(stage.targets[0].position)
		assert(spots.size() > 2)
		var mini: Rect2 = hud.minimap()
		var points: Array[Vector2] = [hud.area_badge().get_center(), hud.place_tab().get_center()]
		for spot in spots: points.append(mini.position + spot / stage.map_size * mini.size)
		for point in points:
			var start: Vector2 = stage.hero.position
			click_at(stage, point)
			assert(atlas.visible and not atlas.world)
			for i in 20: stage.advance(1.0 / 60)
			assert(stage.hero.position == start and not stage.destination.is_finite())
			assert(not stage.approaching and stage.route_target == -1 and not stage.dialogue)
			press_in_scene(stage, KEY_ESCAPE)
			assert(not atlas.visible)
		for local in [false, true]:
			if local: click_at(stage, mini.get_center())
			press_in_scene(stage, KEY_M)
			assert(atlas.visible and atlas.world)
			assert(atlas.regions.active and atlas.regions.selected == stage.zone.region)
			press_in_scene(stage, KEY_M)
			assert(not atlas.visible)
		press_in_scene(stage, KEY_M)
		press_in_scene(stage, KEY_ESCAPE)
		assert(not atlas.visible)
	# Looking at the map stops neither Auto nor a walk already under way.
	stage.toggle_auto()
	click_at(stage, hud.minimap().get_center())
	assert(atlas.visible and stage.auto_enabled)
	atlas.hide()
	stage.walk_to_zone(0)
	var goal: Vector2 = stage.destination
	click_at(stage, hud.minimap().get_center())
	press_in_scene(stage, KEY_M)
	assert(atlas.world and stage.route_target == 0 and stage.destination == goal)
	click_at(stage, atlas.position + atlas.regions.tab_rect(6).get_center())
	assert(atlas.regions.selected == 6 and stage.route_target == 0 and stage.destination == goal)
	click_at(stage, atlas.position + atlas.regions.LOCATE.get_center())
	assert(atlas.selected_stop == stage.map_index and stage.route_target == 0 and stage.destination == goal)
	atlas.hide()
	# Collapsed, the remaining strip still opens the area map.
	click_at(stage, hud.minimap_toggle().get_center())
	assert(hud.collapsed and not atlas.visible)
	click_at(stage, hud.place_tab().get_center())
	assert(atlas.visible and not atlas.world)
	atlas.hide()
	click_at(stage, hud.minimap_toggle().get_center())
	assert(not hud.collapsed and not atlas.visible)
	stage.transfer(0)
	# The full area map still walks to residents and gates.
	stage.hero.position = stage.SPAWN
	for spot: Vector2 in [stage.MAKI, stage.zone.gate]:
		click_at(stage, hud.minimap().get_center())
		click_at(stage, atlas.position + atlas.AREA.position + spot / stage.map_size * atlas.AREA.size)
		assert(not atlas.visible and stage.destination.is_finite())
		assert(stage.approaching == (spot == stage.MAKI))
		assert(stage.route_target == (-1 if spot == stage.MAKI else 1))
	stage.cancel_route()
	stage.hero.position = stage.GOJO + Vector2(120, 60)
	stage.talk()
	assert(stage.dialogue)
	press_in_scene(stage, KEY_M)
	click_at(stage, hud.minimap().get_center())
	assert(stage.dialogue and not atlas.visible)
	stage.free()
	DirAccess.remove_absolute(test_dir + "/map_shortcuts.cfg")
	print("OK: minimap opens the current area without moving, M opens and closes the world map")

# Puts the hero beside the straw dummy, ready to use any skill at once.
func ready_to_cast(stage: CampusGame) -> void:
	stage.stop_auto(true)
	stage.strike.clear()
	stage.queued_skill = 0
	stage.destination = Vector2.INF
	stage.targets[0].reset()
	stage.hero.position = stage.targets[0].position - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.direction = Vector2.RIGHT
	stage.movement.facing = 1.0
	stage.hero.action = -1
	stage.hero.combo = 0
	stage.hero.buff = 0.0
	stage.hero.cooldowns.fill(0.0)
	stage.energy = stage.progress.max_energy

# Returns the skill that went on cooldown, or 0 if none did.
func skill_from_key(stage: CampusGame, key: Key) -> int:
	ready_to_cast(stage)
	press_in_scene(stage, key)
	for slot in range(1, 5):
		if stage.hero.cooldown(slot) > 0.0: return slot
	return 0

func check_skill_preview() -> void:
	const EXPECTED := {
		&"brawler": ["39", "20 CE", "47", "79", "13 + 18"],
		&"summoner": ["16", "18 CE", "19,2", "32", "6"],
		&"caster": ["40", "20 CE", "48", "80", "17"],
	}
	assert(EXPECTED.size() == HuntSave.Progress.Classes.PROFILES.size())
	for id: StringName in HuntSave.Progress.Classes.PROFILES:
		var expected: Array = EXPECTED[id]
		var stage := create_test_stage(test_dir + "/preview_%s.cfg" % id, id)
		var panel := stage.hud.lessons
		panel.selected = 3
		assert(panel.rank_values(1)[0] == expected[0])
		assert(panel.rank_values(1)[1] == expected[1])
		assert(panel.rank_values(2)[0] == expected[2])
		assert(stage.bindings.assign_skill(1, 3) == OK)
		assert(panel.rank_values(10)[0] == expected[3])
		panel.selected = 2
		assert(panel.rank_values(1)[0] == expected[4])
		panel.selected = 4
		assert(panel.rank_values(1)[0] == "+30%")
		stage.free()
	print("OK: all three classes show combat values through rank ten regardless of key bindings")

func check_bindings() -> void:
	const Bindings := preload("res://world/settings/campus_bindings.gd")
	var path := test_dir + "/bindings.cfg"
	var stage := create_test_stage(path)
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	var bindings: Bindings = stage.bindings
	var labels := func() -> Array: return range(10).map(bindings.label)
	assert(labels.call() == ["1", "2", "3", "4", "5", "6", "7", "8", "H", "G"])
	assert(range(5).map(bindings.skill) == [0, 1, 2, 3, 4])
	assert([bindings.item(0), bindings.item(1)] == [Economy.HP, Economy.CE])
	for slot in range(1, 5): assert(skill_from_key(stage, KEY_0 + slot) == slot)

	# Skills trade places. Cooldowns belong to the skill, not to its slot.
	var rotation: Array[int] = stage.auto_combat.rotation.duplicate()
	assert(bindings.assign_skill(1, 3) == OK)
	assert(range(5).map(bindings.skill) == [0, 3, 2, 1, 4])
	assert(bindings.skill_label(3) == "1" and bindings.skill_label(1) == "3")
	assert(skill_from_key(stage, KEY_1) == 3 and stage.hero.cooldown(1) == 0.0)
	assert(skill_from_key(stage, KEY_3) == 1)
	ready_to_cast(stage)
	stage.use_bound_skill(1)
	assert(stage.hero.cooldown(3) > 0.0)
	ready_to_cast(stage)
	press_in_scene(stage, KEY_SPACE)
	assert(stage.hero.action == 0)
	ready_to_cast(stage)
	stage.use_bound_skill(0)
	assert(stage.hero.action == 0)
	assert(stage.auto_combat.rotation == rotation)
	ready_to_cast(stage)
	stage.toggle_auto()
	for i in 240: stage.advance(1.0 / 60)
	assert(stage.auto_enabled and stage.hero.cooldown(1) > 0.0)
	stage.progress.lessons.levels.erase("black_flash")
	assert(skill_from_key(stage, KEY_1) == 0 and stage.hud.shop.message.begins_with("Chưa học"))
	stage.progress.lessons.levels["black_flash"] = 1
	for bad in [[0, 1], [9, 1], [1, 0], [1, 9]]: assert(bindings.assign_skill(bad[0], bad[1]) == ERR_INVALID_PARAMETER)

	# A key belongs to its slot. The old key is free again after a change.
	assert(bindings.assign_key(0, KEY_Z) == OK and bindings.label(0) == "Z")
	assert(skill_from_key(stage, KEY_Z) == 3 and skill_from_key(stage, KEY_1) == 0)
	assert(bindings.assign_key(8, KEY_1) == OK and bindings.assign_key(8, KEY_1) == OK)
	assert(bindings.assign_key(1, KEY_Z) == OK)
	assert(labels.call() == ["2", "Z", "3", "4", "5", "6", "7", "8", "1", "G"])
	assert(skill_from_key(stage, KEY_2) == 3 and skill_from_key(stage, KEY_Z) == 2)
	var keys: Array = labels.call()
	for key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_I, KEY_M, KEY_Q, KEY_B, KEY_C, KEY_K]:
		assert(bindings.assign_key(0, key) == ERR_ALREADY_IN_USE and Bindings.RESERVED[key] is String)
	for key in [KEY_NONE, KEY_SPACE, KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_UP, KEY_F6, KEY_F11, KEY_SHIFT, KEY_MINUS, KEY_KP_1]:
		assert(bindings.assign_key(0, key) == ERR_INVALID_PARAMETER)
	for index in [-1, 10]: assert(bindings.assign_key(index, KEY_Z) == ERR_INVALID_PARAMETER)
	assert(labels.call() == keys)

	# Items: the first slot now answers to 1 and the second to G.
	var imprint: String = Economy.Tools.CATALOG.keys()[0]
	assert(bindings.assign_item(0, Economy.CE) == OK)
	assert([bindings.item(0), bindings.item(1)] == [Economy.CE, Economy.HP])
	assert(bindings.assign_item(0, imprint) == OK and bindings.item(1) == Economy.HP)
	for bad in ["", Economy.STONE, Economy.REVIVE, "unknown"]: assert(bindings.assign_item(0, bad) == ERR_INVALID_PARAMETER)
	for index in [-1, 2]: assert(bindings.assign_item(index, imprint) == ERR_INVALID_PARAMETER)
	press_in_scene(stage, KEY_1)
	assert(stage.progress.tools.remaining() == 0 and stage.hud.shop.message == "Chưa có ấn này.")
	stage.progress.inventory[imprint] = 2
	stage.progress.inventory[Economy.HP] = 2
	stage.hud.atlas.open_map()
	stage.use_bound_item(0)
	stage.hud.atlas.hide()
	stage.hud.bag.toggle()
	press_in_scene(stage, KEY_1)
	stage.hud.bag.toggle()
	assert(stage.progress.tools.remaining() == 0 and stage.progress.inventory[imprint] == 2)
	press_in_scene(stage, KEY_1)
	assert(stage.progress.tools.active == imprint and stage.progress.inventory[imprint] == 1)
	stage.life = 1
	press_in_scene(stage, KEY_H)
	assert(stage.progress.inventory[Economy.HP] == 2)
	stage.use_bound_item(1)
	assert(stage.progress.inventory[Economy.HP] == 1 and stage.life > 1)

	# Megumi arranges the same slots and keys. The ritual uses its assigned slot.
	var summoner := create_megumi_stage("bindings_megumi.cfg")
	summoner.progress.forest_complete = true
	assert(summoner.bindings.assign_skill(1, 3) == OK and summoner.bindings.assign_key(1, KEY_Z) == OK)
	summoner.transfer(1)
	for case in [[KEY_1, 3], [KEY_Z, 2], [KEY_3, 1], [KEY_4, 4], [KEY_7, summoner.megumi.RITUAL]]:
		summoner.megumi.action = -1
		summoner.megumi.cooldowns.fill(0.0)
		summoner.energy = summoner.progress.max_energy
		summoner.hero.position = summoner.targets[0].position - Vector2(160, 0)
		press_in_scene(summoner, case[0])
		assert(summoner.megumi.action == case[1])
	summoner.free()

	# Every accepted change is already on disk, beside the options.
	var chosen := [range(5).map(bindings.skill), [bindings.item(0), bindings.item(1)], labels.call()]
	var options: Dictionary = stage.settings.values.duplicate()
	options.music = 40
	assert(stage.settings.save(options))
	stage.free()
	stage = create_test_stage(path)
	bindings = stage.bindings
	assert([range(5).map(bindings.skill), [bindings.item(0), bindings.item(1)], range(10).map(bindings.label)] == chosen)
	assert(bindings.assign_key(9, KEY_X) == OK and stage.settings.values.music == 40)
	var other := create_test_stage(test_dir + "/bindings_other.cfg")
	assert(range(10).map(other.bindings.label) == ["1", "2", "3", "4", "5", "6", "7", "8", "H", "G"])
	assert(range(5).map(other.bindings.skill) == [0, 1, 2, 3, 4])
	other.free()

	# A failed write changes nothing.
	var settings_path: String = stage.settings.path
	chosen = [range(5).map(bindings.skill), [bindings.item(0), bindings.item(1)], range(10).map(bindings.label)]
	stage.settings.path = test_dir + "/missing/settings.cfg"
	assert(bindings.assign_skill(1, 4) != OK and bindings.assign_item(0, Economy.HP) != OK)
	assert(bindings.assign_key(0, KEY_X) != OK and bindings.assign_key(0, KEY_V) != OK)
	assert([range(5).map(bindings.skill), [bindings.item(0), bindings.item(1)], range(10).map(bindings.label)] == chosen)
	stage.free()
	stage = create_test_stage(path)
	assert(stage.settings.values.music == 40 and stage.bindings.label(9) == "X")

	# Only the damaged list returns to its defaults.
	for case in [["skills", [1, 1, 2, 3]], ["skills", [1, 2, 3]], ["items", ["hp_potion", "hp_potion"]], ["items", 5],
			["keys", [KEY_W, KEY_2, KEY_3, KEY_4, KEY_H, KEY_C]], ["keys", [KEY_2, KEY_2, KEY_3, KEY_4, KEY_H, KEY_C]], ["keys", ["1", 2, 3, 4, 5, 6]]]:
		var file := ConfigFile.new()
		file.set_value("bindings", "skills", [4, 3, 2, 1])
		file.set_value("bindings", "items", [Economy.CE, Economy.HP])
		file.set_value("bindings", "keys", [KEY_4, KEY_3, KEY_2, KEY_1, KEY_C, KEY_H])
		file.set_value("bindings", case[0], case[1])
		assert(file.save(settings_path) == OK)
		var loaded := Bindings.new()
		loaded.setup(stage.settings)
		assert(range(5).map(loaded.skill) == ([0, 1, 2, 3, 4] if case[0] == "skills" else [0, 4, 3, 2, 1]))
		assert(loaded.item(0) == (Economy.HP if case[0] == "items" else Economy.CE))
		assert(loaded.label(0) == ("1" if case[0] == "keys" else "4"))
	for old_keys in [[KEY_6, KEY_8, KEY_Y, KEY_1, KEY_7, KEY_5], [KEY_1, KEY_2, KEY_3, KEY_4, KEY_H, KEY_C], [KEY_G, KEY_B, KEY_K, KEY_Z, KEY_X, KEY_C]]:
		assert(stage.settings.write_section("bindings", {"keys": old_keys}) == OK)
		var migrated := Bindings.new()
		migrated.setup(stage.settings)
		for i in old_keys.size():
			if old_keys[i] not in Bindings.PANEL_KEYS: assert(migrated.find_key(old_keys[i]) == (i if i < 4 else i + 4))
		for i in 10:
			assert(migrated.find_key(OS.find_keycode_from_string(migrated.label(i))) == i)
		for key in Bindings.PANEL_KEYS: assert(migrated.find_key(key) == -1)
		if old_keys[5] == KEY_C and KEY_G not in old_keys: assert(migrated.label(9) == "G")
	stage.free()
	for name in ["/bindings.cfg", "/bindings_settings.cfg", "/bindings_other.cfg"]:
		if FileAccess.file_exists(test_dir + name): DirAccess.remove_absolute(test_dir + name)
	print("OK: skill, item and key slots swap, reject reserved keys, survive a reload and a failed save")

func drag_binding(stage: CampusGame, start: Vector2, finish: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = start * stage.hud.scale
	event.pressed = true
	stage._unhandled_input(event)
	hover_at(stage, finish)
	event.position = finish * stage.hud.scale
	event.pressed = false
	stage._unhandled_input(event)

func check_binding_panel() -> void:
	var path := test_dir + "/binding_panel.cfg"
	var stage := create_test_stage(path)
	var hud := stage.hud
	var panel = hud.binding_panel
	var book = hud.lessons
	var bag = hud.bag
	var keys := stage.bindings
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	book.toggle()
	click_at(stage, book.row(3).get_center())
	assert(book.selected == 3 and not panel.open)
	click_at(stage, book.assign_button().get_center())
	assert(panel.open)
	drag_binding(stage, panel.source(), Vector2(20, 20))
	assert(keys.skill(1) == 1 and keys.skill(3) == 3)
	drag_binding(stage, panel.source(), panel.card(0).get_center())
	assert(keys.skill(1) == 3 and keys.skill(3) == 1)
	click_at(stage, panel.key_button(0).get_center())
	for key in [KEY_M, KEY_B, KEY_I, KEY_C, KEY_K]: press_in_scene(stage, key)
	assert(keys.label(0) == "1" and panel.open and book.open and not hud.atlas.visible and not bag.open)
	press_in_scene(stage, KEY_Z)
	assert(keys.skill_label(3) == "Z" and keys.find_key(KEY_1) == -1)
	click_at(stage, panel.key_button(1).get_center())
	press_in_scene(stage, KEY_ESCAPE)
	assert(panel.open and keys.label(1) == "2")
	press_in_scene(stage, KEY_ESCAPE)
	assert(book.open and not panel.open)
	drag_binding(stage, book.row(4).get_center(), hud.skill_center(2))
	assert(panel.open and keys.skill(2) == 4)
	click_at(stage, panel.close_button())
	assert(book.open and not panel.open)
	stage.progress.lessons.levels.erase("double_hit")
	drag_binding(stage, book.row(2).get_center(), hud.skill_center(1))
	assert(not panel.open and keys.skill(1) == 3)
	book.toggle()
	ready_to_cast(stage)
	click_at(stage, hud.skill_center(1))
	assert(stage.hero.cooldown(3) > 0 and stage.hero.cooldown(1) == 0)
	var imprint: String = Economy.Tools.CATALOG.keys()[0]
	stage.progress.inventory[imprint] = 2
	stage.progress.inventory[Economy.HP] = 3
	stage.progress.inventory[Economy.SHARD] = 4
	bag.toggle()
	click_at(stage, bag.cell(bag.contents().find(Economy.SHARD)).get_center())
	assert(not bag.assign_button().has_area())
	click_at(stage, bag.tab(bag.Filter.SUPPLIES).get_center())
	click_at(stage, bag.cell(bag.contents().find(imprint)).get_center())
	click_at(stage, bag.assign_button().get_center())
	assert(panel.open)
	click_at(stage, panel.card(1).get_center())
	assert(keys.item(1) == imprint and stage.progress.inventory[imprint] == 2)
	click_at(stage, panel.key_button(1).get_center())
	press_in_scene(stage, KEY_Z)
	assert(keys.label(9) == "Z" and keys.label(0) == "G")
	press_in_scene(stage, KEY_ESCAPE)
	assert(bag.open and not panel.open)
	click_at(stage, bag.tab(bag.Filter.SUPPLIES).get_center())
	var hp: Vector2 = bag.cell(bag.contents().find(Economy.HP)).get_center()
	drag_binding(stage, hp, hud.shortcuts.potion(hud, 1).get_center())
	assert(keys.item(1) == Economy.HP and keys.item(0) == imprint)
	assert(stage.progress.inventory[Economy.HP] == 3)
	press_in_scene(stage, KEY_ESCAPE)
	bag.toggle()
	click_at(stage, hud.shortcuts.potion(hud, 0).get_center())
	assert(stage.progress.inventory[imprint] == 1 and stage.progress.tools.active == imprint)
	stage.free()
	for suffix in [".cfg", "_settings.cfg"]:
		DirAccess.remove_absolute(test_dir + "/binding_panel" + suffix)
	print("OK: assign buttons, drag to panel and HUD, cancel, rebind and use skills and items")

func check_boss_approach() -> void:
	var stage := create_test_stage(test_dir + "/boss_approach.cfg")
	stage.progress.tutorial.progress = stage.progress.Tutorial.Progress.COMPLETE
	stage.transfer()
	for i in 12: hit_for_max_hp(stage.targets[i])
	assert(stage.encounters.mobs_owed() == 0 and stage.encounters.boss_owed() == 1)
	# The first quest row leads through the gate, then to the boss.
	stage.hud.expanded = true
	var panel = stage.hud.quest_panel
	var row: Vector2 = panel.LIST.position + Vector2(20, panel.ROW_HEIGHT * 0.5)
	assert(panel.click(stage.hud, row))
	assert(stage.route_target == stage.FOREST_BOSS and stage.destination == stage.zone.gate_to(stage.FOREST_BOSS).at)
	stage.safe_time = 60.0
	wait_for_area(stage, stage.FOREST_BOSS, 900)
	var boss: Node2D = stage.targets[0]
	assert(boss.boss and stage.encounters.mobs_owed() == 0 and stage.encounters.boss_owed() == 1)
	assert(panel.click(stage.hud, row) and stage.route_target == -1)
	assert(stage.destination.distance_to(stage.constrain(boss.position - Vector2(130, 0))) < 0.01)
	# Enemies that no longer count but stand in the way are fought before Auto goes on to the rest or to
	# earlier drops. Without the dash only basic attacks can open a path.
	stage.progress.forest_complete = true
	stage.transfer(stage.FOREST)
	stage.progress.forest_complete = false
	var wall := range(18, 24)
	var fallen: Array = wall + range(5)
	for case in [[false, true], [true, true], [false, false], [true, false]]:
		var keep_drops: bool = case[0]
		if case[1]: learn_all(stage)
		else: stage.progress.lessons.levels.clear()
		stage.stop_auto(true)
		stage.transfer(0)
		stage.progress.forest_complete = true
		stage.transfer(stage.FOREST)
		stage.progress.forest_complete = false
		stage.load_ground()
		assert(stage.encounters.mobs_owed() == 12)
		stage.economy.rng.seed = 7
		for i in fallen: hit_for_max_hp(stage.targets[i])
		if not keep_drops: stage.loot.clear()
		assert(stage.loot.piles.is_empty() != keep_drops)
		stage.safe_time = 0.0
		stage.hero.position = Vector2(2700, 1150)
		# Six bodies leave no gap around the hero.
		for i in 6:
			stage.targets[wall[i]].reset()
			stage.targets[wall[i]].position = stage.hero.position + Vector2.from_angle(i * TAU / 6) * 66 * stage.PROJECT
		stage.toggle_auto()
		assert(stage.auto_target >= 0 and stage.auto_target not in fallen)
		var fought := false
		var held := 0
		for i in 3600:
			var before: Vector2 = stage.hero.position
			stage.life = stage.max_life
			stage.advance(1.0 / 60)
			if stage.auto_target in wall: fought = true
			held = held + 1 if stage.hero.position == before and stage.hero.action < 0 else 0
			assert(held < 60)
			if stage.encounters.mobs_owed() == 0: break
		assert(fought and stage.encounters.mobs_owed() == 0)
		if keep_drops: assert(stage.loot.piles.size() < 12)
	stage.stop_auto()
	assert(stage.blocker == -1)
	# An enemy that leaves the Auto radius is let go.
	stage.hero.position = Vector2(2700, 1150)
	stage.settings.values.radius = 500
	stage.toggle_auto()
	stage.targets[20].reset()
	stage.targets[20].position = stage.hero.position + Vector2(66, 0)
	stage.movement.blocked = true
	assert(stage.nearest_target() == 20 and stage.blocker == 20)
	stage.movement.blocked = false
	stage.hero.position.x += 400
	stage.targets[20].position = stage.auto_combat.anchor + Vector2(490, 0)
	assert(stage.nearest_target() == 20)
	stage.targets[20].position.x += 20
	assert(stage.nearest_target() != 20 and stage.blocker == -1)
	# After the quest Auto simply takes the nearest enemy.
	stage.progress.forest_complete = true
	stage.movement.blocked = true
	stage.nearest_target()
	assert(stage.blocker == -1)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: quest row leads through the gate to the boss and Auto clears enemies blocking the way")

# A walk between gates goes around the packs that chase the hero and never through them.
func check_crowded_walks() -> void:
	for class_id in HuntSave.Progress.Classes.PROFILES: _walk_past_crowds(class_id)
	print("OK: walks between gates go around chasing packs at 30/60/120 Hz without passing through them")

func _walk_past_crowds(class_id: StringName) -> void:
	var stage := create_test_stage(test_dir + "/crowded_%s.cfg" % class_id, class_id)
	stage.training = 3
	stage.progress.quests.counts[stage.progress.quests.MAIN.id] = 0
	var gates: Array = stage.zones[stage.FOREST].gates
	var routes := []
	for from in gates:
		for to in gates:
			if from != to: routes.append([from.arrival, to.destination])
	# From the middle of a pack, where the walk used to stop.
	for spot in [Vector2(689, 590), Vector2(1294, 1102), Vector2(3562, 557), Vector2(1975, 1055), Vector2(2082, 1741), Vector2(3319, 1739)]:
		routes.append([spot, stage.FOREST_BOSS if routes.size() % 2 else 0])
	for fps in [60] if stage.megumi else [30, 60, 120]:
		for route in routes:
			if stage.map_index == stage.FOREST: stage.transfer(0)
			stage.transfer(stage.FOREST)
			stage.hero.position = stage.constrain(route[0])
			stage.safe_time = 0.0
			# Let the pack close in first.
			for i in fps:
				stage.life = stage.max_life
				stage.advance(1.0 / fps)
			stage.walk_to_zone(route[1])
			var gate: Vector2 = stage.destination
			var context := "%s to %d at %d Hz" % [route[0], route[1], fps]
			assert(gate == stage.zone.gate_to(route[1]).at, context)
			var nearest := INF
			var held := 0.0
			for i in fps * 15:
				var before := stage.hero.position
				stage.life = stage.max_life
				stage.advance(1.0 / fps)
				if stage.map_index != stage.FOREST: break
				assert(((stage.hero.position - before) / stage.PROJECT).length() <= stage.Movement.SPEED * 1.4 / fps + 1.0, context)
				for body in stage.targets:
					var gap: float = ((stage.hero.position - body.position) / stage.PROJECT).length()
					var gap_before: float = ((before - body.position) / stage.PROJECT).length()
					if gap < gap_before: assert(gap >= stage.movement.ground.MOB - 0.1, context)
				var left := stage.hero.position.distance_to(gate)
				held = 0.0 if left < nearest - 5.0 or stage.transition.visible else held + 1.0 / fps
				if held == 0.0: nearest = left
				assert(held < 1.5, context)
			assert(stage.map_index == route[1], context)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()

func check_combat_profile() -> void:
	assert(COMBAT_PROFILE.validation_error().is_empty())
	var costs: Array[int] = []
	for slot in COMBAT_PROFILE.skill_slots.size():
		costs.append(COMBAT_PROFILE.energy_cost(slot))
	assert(costs == [0, 8, 12, 20, 25, 10, 15, 22, 35])
	assert(COMBAT_PROFILE.cooldowns == [0.0, 5.0, 8.0, 12.0, 60.0, 10.0, 14.0, 20.0, 45.0])
	assert(COMBAT_PROFILE.rotation_slots() == [1, 4, 8, 7, 0, 0, 0, 2, 6, 3, 5])
	assert(COMBAT_PROFILE.action_damage == [10, 12, 15, 22, 13, 39, 0, 16, 13, 36, 42])
	var invalid_profile = COMBAT_PROFILE.duplicate(true)
	invalid_profile.auto_rotation.append(&"unknown_skill")
	assert(not invalid_profile.validation_error().is_empty())
	print("OK: baseline combat data and unknown skill validation")

func check_animation_resources() -> void:
	assert(Hero.animation_validation_error().is_empty())
	var parts: Array = Hero.Figure.Skins.parts()
	var broken: Resource = Hero.Figure.parts.duplicate(true)
	broken.boxes.erase(&"jab_far_arm")
	assert(parts.has(&"jab_far_arm") and not broken.validation_error(parts).is_empty())
	broken = Hero.Figure.parts.duplicate(true)
	broken.spots[&"head"] = Vector2i(-1, 0)
	assert(not broken.validation_error(parts).is_empty())
	broken = Hero.Figure.parts.duplicate(true)
	broken.texture = null
	assert(not broken.validation_error(parts).is_empty() and Hero.animation_validation_error().is_empty())
	check_proportions()
	assert(ForestCurse.resource_validation_error().is_empty())
	var undeclared_bleed = ForestCurse.POSE_ATLAS.duplicate(true)
	undeclared_bleed.right_bleed_pixels.clear()
	assert(not undeclared_bleed.validation_error(9).is_empty())
	var invalid_timing = ForestCurse.TIMING.duplicate()
	invalid_timing.slam_cooldown = -1.0
	assert(not invalid_timing.validation_error().is_empty())
	print("OK: animation resources and invalid atlas/cooldown validation")

# Every picture set must show the same person. The running set is the approved master.
func check_proportions() -> void:
	var sizes := {}
	for id in Hero.Figure.Skins.SETS:
		var d: Dictionary = Hero.Figure.Skins.of(id)
		var head: Rect2i = Hero.Figure.parts.boxes[StringName(d.art.head)]
		var axis: Vector2 = (d.neck - d.origin).normalized()
		var row := [head.size.x * d.head_size]
		row.append(((d.shoulder[0] + d.shoulder[1] - d.hip[0] - d.hip[1]) * 0.5).dot(axis) * d.spine * d.scale)
		for side in 2:
			row.append((d.hip[side].distance_to(d.knee[side]) + d.knee[side].distance_to(d.ankle[side])) * d.leg[side] * d.scale)
		sizes[id] = row
	for id in sizes:
		for i in 4:
			var ratio: float = sizes[id][i] / sizes[&"run"][i]
			assert(absf(ratio - 1.0) < 0.06, "%s part %d is %.2f of the running set" % [id, i, ratio])
	print("OK: head, trunk and legs keep one size in all picture sets")

func hand(rig: Hero.Figure, index: int) -> Vector2:
	return rig.to_local(rig.mark(index))

func check_guard(rig: Hero.Figure) -> void:
	assert(is_equal_approx(rig.CYCLE, 1.35))
	var initial := rig.transform
	var drift := 0.0
	for facing in [-1.0, 1.0]:
		rig.scale.x = facing
		rig.idle(0.0)
		var feet := [rig.foot(0), rig.foot(1)]
		var fist := rig.mark(0)
		var min_x := fist.x
		var max_x := fist.x
		var neck := rig.neck()
		for tick in range(1, 289):
			rig.idle(tick * rig.CYCLE / 288.0)
			assert(rig.look == "stand" and rig.planted(0) and rig.planted(1))
			for side in 2: drift = maxf(drift, rig.foot(side).distance_to(feet[side]))
			min_x = minf(min_x, rig.mark(0).x)
			max_x = maxf(max_x, rig.mark(0).x)
			if tick == 72 or tick == 216: assert(rig.neck().distance_to(neck) > 0.1)
		assert(max_x - min_x > 6.0 and max_x - min_x < 6.2)
		assert(rig.mark(0).distance_to(fist) < 0.01)
	rig.transform = initial
	assert(drift < 0.01)
	print("OK: Yuji idle, both directions, loop and foot drift ", drift)

func check_guard_transition() -> void:
	var actor := Hero.new()
	root.add_child(actor)
	var rig := actor.rig
	var drift := 0.0
	for facing in [-1.0, 1.0]:
		actor.scale.x = facing
		for tick in 48:
			actor.clock = rig.CYCLE * tick / 48.0
			actor.pose(0.0, 0.0, false)
			var before := [rig.neck(), rig.foot(0), rig.foot(1), rig.mark(0), rig.mark(1)]
			actor.cast(0)
			actor.combo = 0
			actor.pose(0.0, 0.0, false)
			var after := [rig.neck(), rig.foot(0), rig.foot(1)]
			after.append_array([rig.mark(0), rig.mark(1)] if rig.Moves.SIDES[actor.action] == 0 else [rig.mark(1), rig.mark(0)])
			for i in before.size(): drift = maxf(drift, before[i].distance_to(after[i]))
			actor.pose(actor.TIMES[actor.action], 0.0, false)
			assert(actor.action == -1 and rig.look == "stand")
	assert(drift < 0.01)
	actor.free()
	print("OK: starting attacks at 48 breathing phases in both directions, joint drift ", drift)

func check_run_cycle(rig: Hero.Figure) -> void:
	assert(is_equal_approx(rig.STRIDE, 440.0 / 0.30 * rig.UNIT))
	rig.idle(0.0)
	rig.run(rig.STRIDE, Vector2.RIGHT)
	var start := hand(rig, 1)
	var last := start
	var necks := Vector2(INF, -INF)
	var nods := Vector2(INF, -INF)
	var flight := 0
	for tick in 480:
		rig.run(rig.STRIDE / 480.0, Vector2.RIGHT)
		var next := hand(rig, 1)
		assert(next.distance_to(last) > 0.001 and next.distance_to(last) < 2.4)
		last = next
		var height := rig.to_local(rig.neck()).y
		necks = Vector2(minf(necks.x, height), maxf(necks.y, height))
		nods = Vector2(minf(nods.x, rig.pose.head), maxf(nods.y, rig.pose.head))
		for side in 2:
			assert(rig.to_local(rig.foot(side)).y < 0.5)
			# Keep the recovering heel away from the hip so the shin stays visible.
			var leg_phase := fposmod(rig.phase + 0.5 * side, 1.0)
			var gap := rig.pose.ankle[side] - rig.pose.hip[side]
			assert(gap.length() > 225.0)
			if absf(leg_phase - 0.62) < 0.002:
				assert(gap.x < -220.0 and gap.y > 185.0)
		if not rig.planted(0) and not rig.planted(1):
			flight += 1
			# The hands mirror the feet.
			var step := rig.to_local(rig.foot(0)).x - rig.to_local(rig.foot(1)).x
			var reach := hand(rig, 0).x - hand(rig, 1).x
			if absf(step) > 110.0: assert(step * reach < 0.0)
	assert(last.distance_to(start) < 0.01 and flight > 120)
	assert(necks.y - necks.x < 10.0 and nods.y - nods.x > 0.04)
	rig.idle(0.0)
	print("OK: 480 running samples, continuous hands, flight, head motion and cycle wrap")

func check_stride_stop(rig: Hero.Figure) -> void:
	rig.idle(0.0)
	var feet := [rig.foot(0), rig.foot(1)]
	for sample in 32:
		rig.idle(0.0)
		rig.run(rig.STRIDE * (1.0 + sample / 32.0), Vector2.RIGHT)
		var last := rig.neck()
		for tick in 8:
			rig.idle(0.0, 1.0 / 60.0)
			assert(rig.neck().distance_to(last) < 12.0)
			last = rig.neck()
		assert(rig.run_weight == 0.0 and rig.look == "stand")
		for side in 2: assert(rig.foot(side).distance_to(feet[side]) < 0.01)
	print("OK: settling into the guard from 32 stride phases")

# One visible picture set. Resting poses share a separate atlas across classes.
func check_picture_sets(actor: Hero) -> void:
	var rig := actor.rig
	var seen := {}
	for facing in [-1.0, 1.0]:
		actor.scale.x = facing
		for slot in 6:
			actor.pose(0, 0, false)
			for tick in 48:
				if tick == 16: actor.cast(slot)
				var running := tick < 16
				actor.pose(1.0 / 40, rig.STRIDE / 16 if running else 0.0, running)
				seen[rig.look] = true
				var shown := 0
				for set_node in rig._canvas.get_children():
					if set_node.visible: shown += 1
				assert(shown == 1 and rig._sets[rig.look].is_visible_in_tree())
				if tick > 4 and running: assert(rig.look == "run")
				var sheet := rig.Stand.parts if rig.look == "stand" else rig.parts
				for part: MeshInstance2D in rig._sets[rig.look].get_children(): assert(part.texture == sheet.texture)
			assert(actor.action == -1 and rig.position == Vector2.ZERO and rig.look == "stand")
	for combo in 3:
		actor.combo = combo
		actor.elapsed = 0.0
		actor.cast(0)
		actor.pose(actor.impact_time(), 0, false)
		seen[rig.look] = true
		actor.pose(1.0, 0, false)
	for id in rig.Skins.SETS: assert(seen.has(String(id)))
	assert(seen.has("stand"))
	print("OK: one visible picture set at a time, including the standing set")

func check_vertical_stride(projection: Vector2) -> void:
	var straight := Hero.Figure.Stride.new()
	var diagonal := Hero.Figure.Stride.new()
	for depth: float in [1.0, projection.y]:
		for vertical: float in [-depth, depth]:
			var axis := Vector2(0, vertical)
			var reference := Vector2(1, vertical) / sqrt(2.0)
			diagonal.solve(0.0, reference)
			# The airborne foot matches the diagonal. Ground contact follows actual motion.
			for swing: float in [0.33, 0.52, 0.70]:
				var phase := lerpf(diagonal.contact, 1.0, swing)
				straight.solve(phase, axis)
				diagonal.solve(phase, reference)
				assert(straight.ankle[0].distance_to(diagonal.ankle[0]) < 0.1)

func check_locomotion(stage) -> void:
	check_vertical_stride(stage.PROJECT)
	var actor := Hero.new()
	root.add_child(actor)
	var rig := actor.rig
	assert(rig != null and rig.visible)
	check_guard(rig)
	check_guard_transition()
	check_run_cycle(rig)
	actor.pose(0, 0, false)
	var stand := [rig.foot(0), rig.foot(1)]
	var neck := rig.neck()
	actor.pose(0.4, 0, false)
	assert(rig.foot(0).distance_to(stand[0]) < 0.01 and rig.neck().distance_to(neck) > 0.1)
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
					if tick == 0:
						assert(rig.is_visible_in_tree() and rig.run_weight > 0 and rig.run_weight < 1)
						if x != 0:
							assert(signf(actor.global_transform.x.x) == x)
					if rig.run_weight < 1.0: continue
					# The leg always reaches the foot, so no shoe floats away from its sock.
					assert(rig._stride.reach < 0.99)
					for i in 2:
						# The foot rolls from the heel for the first quarter, then stands still.
						var share: float = fposmod(rig.phase + 0.5 * i, 1.0) / rig._stride.contact
						if share < 0.23 or share > 1.0:
							planted[i] = Vector2.INF
							continue
						assert(rig.planted(i))
						if planted[i].is_finite():
							drift = maxf(drift, rig.foot(i).distance_to(planted[i]))
							samples += 1
						else:
							planted[i] = rig.foot(i)
				assert(actor.position.distance_to(Vector2(1800,1050)+axis*stage.PROJECT*motion.SPEED) < 0.05)
				var stopped_at := actor.position
				actor.pose(1.0/fps, 0, false)
				assert(rig.run_weight > 0 and rig.run_weight < 1)
				actor.pose(0.15, 0, false)
				assert(rig.run_weight == 0 and actor.position == stopped_at and rig.look == "stand")
	assert(samples > 300 and drift < 0.05)
	actor.cast(1)
	assert(rig.is_visible_in_tree())
	actor.pose(actor.TIMES[actor.action], 0, false)
	assert(rig.visible and actor.frame == 0)
	check_picture_sets(actor)
	actor.position = Vector2.ZERO
	actor.scale = Vector2.ONE
	check_stride_stop(rig)
	actor.free()
	print("OK: idle, eight directions at 30/60/120 Hz, %d planted samples, max drift %.6f units, combat switch" % [samples,drift])

func check_skeletal_combo(stage) -> void:
	for facing in [-1.0, 1.0]:
		var actor := Hero.new()
		root.add_child(actor)
		var target := preload("res://world/combat/combat_target.gd").new()
		var rig := actor.rig
		actor.scale.x = facing
		actor.pose(0.0, 0, false)
		var origin := actor.global_transform
		var feet := [rig.foot(0), rig.foot(1)]
		target.position = Vector2(125 * facing, 0)
		for action in 3:
			actor.cast(0)
			assert(actor.action == action and rig.visible)
			assert(actor.TIMES[action] == [0.31, 0.36, 0.44][action])
			assert(is_equal_approx(actor.impact_time(), [0.124, 0.144, 0.176][action]))
			var hp := target.hp
			var hits := 0
			var last := rig.neck()
			for sample in range(1, 101):
				var sample_time: float = actor.TIMES[action] * (sample / 100.0)
				actor.pose(sample_time - actor.elapsed, 0, false)
				assert(actor.global_transform == origin and rig.visible and rig.position == Vector2.ZERO)
				assert(rig.neck().distance_to(last) < 14.0)
				last = rig.neck()
				# The lunge steps along the ground, no sole sinks into it.
				for side in 2: assert(rig.to_local(rig.foot(side)).y < 1.0)
				var strike := actor.to_local(rig.mark(0))
				if sample == 40:
					assert(rig.look == ["jab", "cross", "upper"][action])
					assert(actor.to_local(rig.mark(2)).x < strike.x and actor.fist_position() == strike)
					if action == 2:
						assert(strike.x > 80 and strike.y < -130)
					else:
						# CONTACT lies just beyond the knuckles.
						var gap := actor.CONTACT - strike
						assert(gap.x > 0 and gap.x < 14 and absf(gap.y) < 9)
					assert(actor.frame == [2, 3, 9][action])
				if action == 2 and sample == 16: assert(strike.y > -115 and rig.look == "guard")
				if action == 2 and sample == 58: assert(strike.y < -155 and rig.look == "upper")
				var hit: int = stage.combat.resolve_hit(actor, [target], actor.position, facing)
				if hit != -1:
					assert(hit == action and sample == 40)
					hits += 1
			assert(hits == 1 and hp - target.hp == [10, 12, 15][action])
			assert(actor.action == -1 and actor.frame == 0 and rig.look == "stand")
			for side in 2: assert(rig.foot(side).distance_to(feet[side]) < 0.01)
		actor.pose(0.1, 50, true)
		var moving := rig.neck()
		actor.cast(0)
		actor.pose(0.0, 0, false)
		assert(rig.neck().distance_to(moving) < 0.01)
		actor.pose(1.0 / 60, 0, false)
		assert(actor.action == 0 and rig.visible)
		actor.pose(actor.impact_time() - actor.elapsed, 0, false)
		target.position = Vector2(189 * facing, 0)
		assert(stage.combat.resolve_hit(actor, [target], actor.position, facing) == -1)
		assert(rig.run_weight == 0 and actor.global_transform == origin)
		target.free()
		actor.free()
	print("OK: combo, both directions, foot contact, damage, reach and timing")

# The rush crosses the blink distance with three tinted copies, then lands on the impact point.
func check_skill_poses() -> void:
	for facing in [-1.0, 1.0]:
		var actor := Hero.new()
		root.add_child(actor)
		actor.scale.x = facing
		for slot in [1, 2, 3]:
			actor.pose(0, 0, false)
			actor.cast(slot)
			var impact: float = actor.CUT_IMPACT if slot == 1 else actor.impact_time()
			var goal: Vector2 = [actor.RUSH_CONTACT, Vector2(125, -113), actor.CONTACT][slot - 1]
			actor.pose(impact, 0, false)
			var gap := goal - actor.to_local(actor.rig.mark(0))
			assert(gap.x > 0 and gap.x < 14 and absf(gap.y) < 9)
			actor.pose(2.0, 0, false)
			assert(actor.action == -1 and actor.rig.position == Vector2.ZERO)
		for i in range(1, 4): actor.rig.show_trail(i, Vector2.LEFT * 15 * i, Color(1, 0, 0, 0.2))
		assert(actor.rig._ghosts.size() == 3 and actor.rig._ghosts[2].visible)
		actor.pose(0.1, 0, false)
		for ghost in actor.rig._ghosts: assert(not ghost.visible)
		actor.free()
	print("OK: skill fists meet their impact points and trails clear")

func check_reactions() -> void:
	const Kind := Hero.ReactionPose.Kind
	for facing in [-1.0, 1.0]:
		var hero := Hero.new()
		root.add_child(hero)
		hero.scale.x = facing
		hero.pose(0, 0, false)
		var rig := hero.rig
		var feet := [rig.foot(0), rig.foot(1)]
		var origin := hero.global_transform
		for mode in [Kind.HIT, Kind.HEAVY]:
			hero.reaction.hit(120 * facing, mode == Kind.HEAVY)
			assert(hero.reaction.kind == mode)
			for frame in 66:
				hero.pose(1.0 / 120, 0, false)
				assert(hero.global_transform == origin and hero.action == -1)
				for side in 2: assert(rig.foot(side).distance_to(feet[side]) < 0.6)
				if frame == 7: assert(rig.is_visible_in_tree() and rig.look == "stand" and rig.pose.lean < -0.1)
			assert(hero.reaction.kind == Kind.NONE)
		hero.reaction.hit(-100 * facing, false)
		hero.pose(0.06, 0, false)
		assert(rig.pose.lean > 0.1)
		hero.reaction.clear()
		hero.pose(0.1, 80, true)
		var upright := rig.pose.lean
		hero.reaction.hit(100 * facing, true)
		hero.pose(0.07, 0.001, true)
		assert(rig.look == "run" and rig.pose.lean < upright - 0.05)
		hero.cast(0)
		assert(hero.reaction.kind == Kind.NONE)
		hero.reaction.hit(100 * facing, true)
		hero.pose(hero.impact_time(), 0, false)
		assert(hero.reaction.kind == Kind.NONE and hero.frame == 2)
		assert(absf(hero.CONTACT.x - hero.to_local(rig.mark(0)).x) < 14)
		hero.free()
	print("OK: hit direction, planted feet and immediate attack")

func check_respawn_effect() -> void:
	var hero := Hero.new()
	root.add_child(hero)
	hero.scale.x = -1
	var original := hero.global_transform
	hero.pose(0.1, 41, true)
	assert(hero.rig.is_visible_in_tree())
	hero.begin_respawn()
	var effect := hero.respawn
	assert(effect.visible and not hero.rig.visible and effect.stone.texture != null)
	assert(effect.head.texture == Hero.Figure.Stand.parts.texture)
	assert(effect.head.region_rect == Hero.Figure.Stand.parts.region(&"yuji_head"))
	var start := effect.head.global_position
	hero.pose(0.80, 0, false)
	assert(effect.head.is_visible_in_tree() and effect.robe.is_visible_in_tree())
	assert(effect.head.global_position.y < start.y - 65 and not hero.rig.visible)
	hero.pose(0.54, 0, false)
	assert(hero.rig.visible and not effect.spirit.visible)
	assert(effect.head.global_position.distance_to(hero.rig.neck()) < 0.01)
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
			for i in 12: stage.advance(1.0/60)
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

func check_route_stops(stage: CampusGame) -> void:
	var atlas = stage.hud.atlas
	var prior := stage.destination
	var origin: Vector2 = atlas.position + atlas.AREA.position
	for i in atlas.world_areas.slice(1):
		var point: Vector2 = atlas.stop_center(i)
		var path: PackedVector2Array = atlas.trails[i].knots
		var middle: Vector2 = path[path.size() >> 1] / atlas.Trail.SIZE
		assert((atlas.pan + middle * atlas.AREA.size * atlas.zoom).is_equal_approx(point))
		for j in atlas.world_areas:
			assert(not atlas.landmark_rect(j).grow(atlas.STOP_RADIUS).has_point(point))
			assert(not atlas.caption_rect(j).grow(atlas.STOP_RADIUS).has_point(point))
		hover_at(stage, origin + point)
		assert(atlas.hovered_stop == i and atlas.hovered == i)
		click_at(stage, origin + point)
		assert(atlas.selected_stop == i and atlas.visible and stage.destination == prior)
		atlas.magnify(1.5, point)
		assert(atlas.stop_at(point) == i and atlas.selected_stop == i)
		atlas.magnify(-1.5, point)
		if stage.zone_locked(i):
			assert(not atlas.route_requirement(i).is_empty())
			click_at(stage, atlas.position + atlas.CONTINUE_BUTTON.get_center())
			assert(atlas.visible and stage.map_index == 0 and stage.destination == prior)
	click_at(stage, origin + Vector2(50, 400))
	assert(atlas.selected_stop == -1)
	click_at(stage, origin + atlas.stop_center(1))
	assert(atlas.selected_stop == 1 and stage.destination == prior)
	click_at(stage, atlas.position + atlas.CONTINUE_BUTTON.get_center())
	assert(not atlas.visible and stage.destination == stage.zones[0].gate)
	print("OK: route markers, selection, zoom, locked stops, cancellation and continue to forest")

func check_legacy_save() -> void:
	var path := test_dir + "/legacy.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("hunt", "level", 7)
	legacy.set_value("hunt", "armor", 2)
	legacy.set_value("other", "keep", "original")
	assert(legacy.save(path) == OK)
	var save := HuntSave.new(path)
	assert(save.progress.max_life == 233 and save.progress.level == 7)
	assert(save.progress.free_points == 18 and save.progress.allocated.is_empty())
	assert(not save.progress.tutorial.accept_training())
	assert(save.progress.record_hit(true, &"flash_cut"))
	assert(save.checkpoint() == OK)
	var restored := HuntSave.new(path)
	assert(restored.load_error == OK and restored.progress.tutorial.progress == 2)
	assert(not restored.progress.tutorial.accept_training() and restored.progress.tutorial.progress == 2)
	assert(restored.progress.record_hit(true, &"black_flash"))
	assert(restored.progress.exp == 365000 and restored.checkpoint() == OK)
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
	# Six old skill points buy one level for each open skill and a second one. The last point is half of a bar.
	assert(pre_economy.progress.lessons.levels == {"flash_cut": 3, "double_hit": 2, "black_flash": 2})
	assert(pre_economy.progress.lessons.mastery == {"double_hit": 30} and pre_economy.progress.tools.remaining() == 0)
	assert(pre_economy.load_error == OK and pre_economy.progress.yen == 0)
	assert(pre_economy.progress.bag_capacity == 32)
	assert(pre_economy.progress.gear.owned == ["wraps"] and pre_economy.progress.gear.equipped.is_empty())
	assert(pre_economy.progress.max_life == 233)
	assert(pre_economy.progress.free_points == 18 and pre_economy.progress.allocated.is_empty())
	assert(pre_economy.progress.exp == 365000 and pre_economy.progress.tutorial.progress == 3)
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

func check_npc_art(stage: CampusGame) -> void:
	assert(stage.GOJO.y == stage.MAKI.y and stage.IJICHI.y == stage.GOJO.y)
	assert(stage.get_node("CoordinatorShadow").position == stage.IJICHI)
	assert(stage.get_node("TeacherShadow").position == stage.GOJO)
	assert(stage.get_node("VendorShadow").position == stage.MAKI)
	var sheet := stage.NPC_ART
	var staff := stage.STAFF
	assert(staff.validation_error(3).is_empty())
	assert(sheet.validation_error(stage.NPC_POSITIONS.size()).is_empty())
	for i in sheet.frame_rects.size():
		for j in i:
			assert(not sheet.frame_rects[i].intersects(sheet.frame_rects[j]))
	var player_height := Hero.Figure.HEIGHT * stage.Movement.HERO_SCALE
	var source := sheet.texture.get_image()
	for i in stage.NPC_POSITIONS.size():
		var npc := stage.npcs[i]
		assert(npc.feet == stage.NPC_POSITIONS[i])
		check_npc_frame(npc, sheet, source, i, player_height)
	var roles := [stage.Npc.NANAMI, stage.Npc.DOCTOR, stage.Npc.PRINCIPAL]
	var people := staff.texture.get_image()
	var field := stage.FIELD_STAFF
	assert(field.validation_error(6).is_empty())
	var assistants := field.texture.get_image()
	var groups: Dictionary[int, Array] = {}
	for npc in stage.residents:
		var frame: AtlasTexture = npc.sprite.texture
		var key := [frame.atlas, frame.region]
		if not groups.has(npc.area): groups[npc.area] = []
		assert(key not in groups[npc.area] and npc.turns and not npc.title.is_empty(), npc.title)
		groups[npc.area].append(key)
		if npc.id in roles:
			check_npc_frame(npc, staff, people, roles.find(npc.id), player_height)
		elif npc.id == stage.Npc.MEDIC:
			check_npc_frame(npc, staff, people, 1, player_height)
		elif npc.id == stage.Npc.COORDINATOR:
			check_npc_frame(npc, sheet, source, stage.Npc.COORDINATOR, player_height)
		elif npc.area != 0:
			var index := stage.HavenStaff.NAMES.find(npc.title)
			assert(index >= 0, npc.title)
			check_npc_frame(npc, field, assistants, index, player_height)
	assert(groups.size() == 7)
	print("OK: unique staff per area, mipmap filtering, proportions, foot anchors and facing")

func check_school_services() -> void:
	var old_size := root.size
	root.size = Vector2i(1920, 1080)
	var stage := create_test_stage(test_dir + "/school_services.cfg")
	var hud := stage.hud
	var panel := hud.quest_panel
	stage.hero.position = stage.SHOKO + Vector2(-165, 52)
	stage.layout()
	var offset := panel.social_offset(hud)
	var hover := panel.PANEL.get_center() + offset
	assert(panel.opacity(hud, offset, true, Vector2.INF) < 0.5)
	assert(panel.opacity(hud, offset, true, hover) == 1.0)
	assert(hud.click(panel.ICON.get_center()) and hud.expanded)
	assert(hud.click(panel.social_offset(hud) + panel.MINIMIZE.get_center()) and not panel.social_open)
	stage.hero.position = stage.SHOKO + Vector2(940, 30)
	stage.layout()
	var doctor := (stage.get_viewport().canvas_transform * (stage.SHOKO - Vector2(0, 128))) / hud.scale
	assert(panel.LIST.has_point(doctor) and not panel.click(hud, doctor))
	stage.hero.position = stage.SHOKO + Vector2(120, 60)
	stage.layout()
	stage.open_npc(stage.Npc.DOCTOR)
	stage.life = 1
	stage.energy = 0
	var inventory := stage.progress.inventory.duplicate()
	hud.station.click(hud, hud.choice().get_center())
	assert(stage.life == stage.max_life and stage.energy == stage.progress.max_energy)
	assert(inventory == stage.progress.inventory)
	stage.hero.position = stage.YAGA + Vector2(120, 60)
	stage.open_npc(stage.Npc.PRINCIPAL)
	assert(hud.station.record == -1)
	stage.progress.story.chapter = 2
	stage.open_npc(stage.Npc.PRINCIPAL)
	assert(hud.station.record == 1)
	hud.station.click(hud, hud.service_button(2).get_center())
	assert(hud.station.record == 1)
	hud.station.click(hud, hud.choice().get_center())
	assert(hud.station.page == 1 and stage.progress.story.chapter == 2)
	stage.free()
	root.size = old_size

# Each panel shows one of three levels: 18% over the player, 50% over an NPC only, else 100%.
func check_panel_opacity() -> void:
	var old_size := root.size
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		_check_panel_opacity_at("panel_opacity_%d.cfg" % size.y)
	root.size = old_size
	print("OK: quest and party panel opacity over player and NPCs, hover, tabs, collapse and clicks at 720p and 1080p")

func _check_panel_opacity_at(file_name: String) -> void:
	var stage := create_test_stage(test_dir + "/" + file_name)
	var hud := stage.hud
	var panel := hud.quest_panel
	var shoko := stage.npcs[stage.Npc.DOCTOR]
	var shoko_feet := shoko.feet
	hud.expanded = true
	panel.social_open = true
	# Walking along the row of NPCs passes each level without flicker.
	for social in 2:
		var changes := 0
		var seen: Array[float] = []
		var last := -1.0
		for x in range(200, 3300, 5):
			stage.hero.position = Vector2(x, 585)
			stage.layout()
			var value := panel.opacity(hud, panel.social_offset(hud) * social, true, Vector2.INF)
			if value != last: changes += 1
			last = value
			if value not in seen: seen.append(value)
		seen.sort()
		assert(seen == [0.18, 0.5, 1.0], str(seen))
		assert(changes <= 2 + 2 * stage.npcs.size(), "Flicker: %d changes" % changes)
	for social in 2:
		for opened in [true, false]:
			hud.expanded = opened if social == 0 else true
			panel.social_open = opened if social == 1 else true
			var offset := panel.social_offset(hud) * social
			var button := (panel.MINIMIZE if opened else panel.expand_button()).get_center() + offset
			# Hide the other NPCs far away and put one figure at a time behind the panel.
			var feet := {}
			for id in stage.npcs:
				feet[id] = stage.npcs[id].feet
				stage.npcs[id].feet = Vector2(9000, 9000)
			stage.hero.position = Vector2(1700, 900)
			stage.layout()
			var behind: Vector2 = stage.get_viewport().canvas_transform.affine_inverse() * (button * hud.scale) + Vector2(0, 150)
			assert(panel.opacity(hud, offset, opened, Vector2.INF) == 1.0)
			shoko.feet = behind
			assert(panel.opacity(hud, offset, opened, Vector2.INF) == 0.5)
			stage.hero.position = behind
			assert(panel.opacity(hud, offset, opened, Vector2.INF) == 0.18)
			shoko.feet = Vector2(9000, 9000)
			assert(panel.opacity(hud, offset, opened, Vector2.INF) == 0.18)
			for spot in [panel.ICON.get_center() + offset, button]:
				assert(panel.opacity(hud, offset, opened, spot) == 1.0)
			# The hidden body of a collapsed panel does not react.
			assert(panel.opacity(hud, offset, opened, panel.LIST.get_center() + offset) == (1.0 if opened else 0.18))
			for id in feet: stage.npcs[id].feet = feet[id]
	hud.expanded = true
	panel.social_open = true
	# Hover over an NPC behind either list reads at 100%, and the click still reaches the NPC.
	for social in 2:
		var offset := panel.social_offset(hud) * social
		var list := Rect2(panel.LIST.position + offset, panel.LIST.size)
		var found := false
		for x in range(1200, 1700, 20):
			stage.hero.position = Vector2(x, 470)
			stage.layout()
			var box: Rect2 = stage.get_viewport().canvas_transform * shoko.hitbox
			var shared := Rect2(box.position / hud.scale, box.size / hud.scale).intersection(list)
			if shared.size.x < 40 or shared.size.y < 6: continue
			found = true
			var point := shared.get_center()
			assert(panel.opacity(hud, offset, true, Vector2.INF) == 0.5)
			assert(panel.opacity(hud, offset, true, point) == 1.0)
			stage.approaching = false
			click_at(stage, point)
			assert(stage.approaching and stage.npc_target == stage.Npc.DOCTOR)
			stage.approaching = false
			stage.destination = Vector2.INF
			# Tabs stay with the panel even when the NPC stands behind them.
			var tab := Vector2(panel.PANEL.position.x + 175, panel.PANEL.position.y + 11) + offset
			click_at(stage, tab)
			assert((panel.guild if social else panel.daily) and not stage.approaching)
			assert(panel.opacity(hud, offset, true, Vector2.INF) == 0.5)
			click_at(stage, tab - Vector2(110, 0))
			assert(not panel.guild and not panel.daily and not stage.approaching)
			break
		assert(found)
	assert(shoko.feet == shoko_feet)
	# Other zones have no NPC row to look through.
	stage.progress.tutorial.progress = stage.progress.Tutorial.Progress.COMPLETE
	stage.transfer()
	assert(panel.opacity(hud, Vector2.ZERO, true, Vector2.INF) == 1.0)
	stage.free()

func opaque_columns(source: Image, region: Rect2i) -> Vector2i:
	var strip := source.get_region(region)
	strip.rotate_90(CLOCKWISE)
	return opaque_rows(strip, Rect2i(Vector2i.ZERO, strip.get_size()))

func check_npc_frame(npc: CampusGame.ZoneNpc, sheet: Resource, source: Image, index: int, player_height: float) -> void:
	var sprite := npc.sprite
	assert(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, npc.title)
	assert(source.has_mipmaps())
	var frame: AtlasTexture = sprite.texture
	var rect: Rect2i = sheet.frame_rects[index]
	assert(frame.atlas == sheet.texture and frame.region == Rect2(rect))
	assert(sprite.scale.is_equal_approx(Vector2.ONE * sheet.scale))
	var anchor: Vector2 = sheet.foot_anchors[index] - frame.region.position
	assert(is_equal_approx(anchor.x * 2, frame.region.size.x))
	var visible := opaque_rows(source, rect)
	var height := visible.y - visible.x + 1
	assert(absf(height * sprite.scale.y - player_height) < player_height * 0.10)
	# Measure the head above the shoulders, ignoring faint alpha around the outline.
	var head := opaque_columns(source, Rect2i(rect.position.x, rect.position.y + visible.x, rect.size.x, int(height * 0.21)))
	assert(head.y - head.x + 1 >= height * 0.28, npc.title)
	var soles := opaque_columns(source, Rect2i(rect.position.x, rect.position.y + visible.y - 19, rect.size.x, 20))
	var center := (soles.x + soles.y + 1) * 0.5
	assert(npc.shadow.position == npc.feet)
	assert(sprite.to_global(sprite.offset + anchor).is_equal_approx(npc.feet))
	var original_flip := sprite.flip_h
	var original_z := sprite.z_index
	for side in [-1, 1]:
		npc.face_player(npc.feet + Vector2(side * 300, 60))
		assert(sprite.flip_h == ((side > 0) == npc.faces_left) and sprite.z_index == -1)
		var sole := sprite.to_global(sprite.offset + Vector2(rect.size.x - center if sprite.flip_h else center, visible.y))
		assert(sole.distance_to(npc.shadow.global_position) < 4.0)
	npc.face_player(npc.feet + Vector2(0, -70))
	assert(sprite.z_index == 1)
	sprite.flip_h = original_flip
	sprite.z_index = original_z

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
	var levels := {1: [1, 5], stage.SHRINE: [5, 10], story.ROPPONGI: [10, 15],
		story.EISHU: [15, 20], story.JOGO: [20, 25], stage.DETENTION_WING: [20], stage.FOREST_BOSS: [1, 5]}
	for area in levels:
		stage.transfer(area)
		if stage.director.passing: stage.replay_story()
		assert(stage.map_index == area)
		for actor in stage.targets:
			# Energy vents are objectives, so they have no level and give no EXP.
			var is_vent: bool = area == story.JOGO and actor.kind == actor.Kind.VENT
			if not is_vent:
				assert(not actor.title.is_empty() and actor.portrait != null)
				assert(Rect2(Vector2.ZERO, actor.portrait.atlas.get_size()).encloses(actor.portrait.region))
			assert(actor.level == (0 if is_vent else levels[area][int(actor.boss)]))
		var mob = stage.targets[0]
		if mob.boss: continue
		var reward: int = {1: 3000, 5: 5400, 10: 8400, 15: 11400, 20: 14400}[mob.level]
		# Scaled enemies can have odd HP. Pay exactly for the HP removed, down to cents.
		var dealt: int = mob.max_hp / 2
		gain_from_hit(stage, mob, mob.level, dealt)
		assert(stage.progress.exp * 100 + stage.progress.exp_cents == reward * 100 * dealt / mob.max_hp)
	print("OK: enemy levels and half HP EXP in all seven combat areas")

func check_level_gap(stage) -> void:
	var story = stage.progress.story
	# Each case is area, boss, hero level and the EXP for a full kill.
	var cases := [
		[1, false, 1, 3000], [1, false, 2, 3000], [1, false, 11, 3000], [1, false, 12, 0],
		[stage.FOREST_BOSS, true, 1, 32400], [stage.FOREST_BOSS, true, 3, 29700], [stage.FOREST_BOSS, true, 5, 27000],
		[stage.FOREST_BOSS, true, 15, 27000], [stage.FOREST_BOSS, true, 16, 0],
		[stage.SHRINE, false, 1, 6480],
		[story.EISHU, false, 5, 17100], [story.EISHU, false, 4, 0],
		[stage.DETENTION_WING, false, 9, 0], [stage.DETENTION_WING, false, 10, 21600],
		[stage.DETENTION_WING, false, 15, 18000], [stage.DETENTION_WING, false, 30, 14400],
		[stage.DETENTION_WING, false, 31, 0],
	]
	for case in cases:
		stage.transfer(case[0])
		if stage.director.passing: stage.replay_story()
		assert(stage.map_index == case[0])
		var actor = stage.targets.back() if case[1] else stage.targets[0]
		assert(gain_from_hit(stage, actor, case[2], actor.max_hp) == case[3])
		assert(actor.hp == 0)
	print("OK: 5% EXP per higher enemy level, both 10/11 limits and damage at every gap")

func check_damage_exp(stage) -> void:
	var progress = stage.progress
	for case in [[stage.FOREST_BOSS, 32400], [stage.FOREST, 3000]]:
		stage.transfer(case[0])
		var actor = stage.targets[0]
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

	var mob = stage.targets[0]
	assert(gain_from_hit(stage, mob, 1, mob.max_hp * 2) == 3000)
	hit_for_max_hp(mob)
	assert(progress.exp == 3000)
	assert(gain_from_hit(stage, mob, 1, mob.max_hp - 1) < 3000)
	hit_for_max_hp(mob)
	assert(mob.hp == 0 and progress.exp == 3000)
	assert(gain_from_hit(stage, mob, 1, mob.max_hp / 2) == 1500)
	mob.echo_timer = 0.01
	mob.echo_damage = mob.max_hp * 2
	for i in 2: mob.tick(0.02, stage.hero.position.y)
	assert(mob.hp == 0 and progress.exp == 3000)
	# A new life starts from zero, including after a partial fight.
	assert(gain_from_hit(stage, mob, 1, mob.max_hp / 2) == 1500)
	mob.reset()
	hit_for_max_hp(mob)
	assert(progress.exp == 4500)
	print("OK: overkill, dead target, echo and reset count only HP actually lost")

func check_punch_audio() -> void:
	var stage := create_test_stage(test_dir + "/punch.cfg")
	var sound := stage.settings
	assert(sound.impacts.size() == 3)
	stage.hero.position = Vector2.ZERO
	stage.cast(0)
	assert(stage.hero.action == -1 and sound.wind.stream == null)
	var post = stage.targets[0]
	stage.hero.position = post.position - Vector2(125, 0)
	stage.cast(0)
	assert(sound.wind.stream == preload("res://world/audio/swing.wav"))
	assert(sound.next_impact == 0 and stage.hit_fx.hits.is_empty())
	stage.hero.action = -1
	stage.cast(2)
	assert(sound.wind.stream == preload("res://characters/yuji/audio/double_wind.wav"))
	assert(sound.voice.stream == preload("res://characters/yuji/audio/yuji_counter.wav"))
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	stage.check_hit()
	assert(stage.hit_fx.hits.size() == 1)
	assert(sound.next_impact == 1 and sound.impacts[0].stream == sound.POST[1])
	assert(sound.burst.stream == null)
	post.tick(stage.hero.ECHO_DELAY, stage.hero.position.y)
	assert(sound.burst.stream == preload("res://world/audio/echo.wav"))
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
	print("OK: swing, no target, training post, delayed hit, impact pool and mute")

func check_skill_audio() -> void:
	var stage := create_test_stage(test_dir + "/skill_audio.cfg")
	var sound := stage.settings
	var hero := stage.hero
	stage.energy = 0
	stage.cast(1)
	assert(sound.wind.stream == null and sound.voice.stream == null)
	stage.energy = 100
	hero.position = stage.targets[0].position - Vector2(125, 0)
	stage.cast(1)
	assert(sound.wind.stream == preload("res://characters/yuji/audio/rush.wav"))
	assert(sound.voice.stream == preload("res://characters/yuji/audio/yuji_shout.wav"))
	hero.elapsed = hero.CUT_IMPACT
	stage.check_hit()
	assert(sound.burst.stream == preload("res://characters/yuji/audio/rush_burst.wav"))
	sound.play_attack(4)
	assert(sound.voice.stream == preload("res://characters/yuji/audio/yuji_shout.wav"))
	sound.tick_combat_audio(2, false)
	hero.action = -1
	hero.position = Vector2.ZERO
	var energy := stage.energy
	stage.cast(3)
	assert(hero.action == -1 and stage.energy == energy)
	hero.position = stage.targets[0].position - Vector2(125, 0)
	stage.cast(3)
	assert(sound.wind.stream == preload("res://characters/yuji/audio/flash_wind.wav"))
	var music_gain := sound.music.volume_linear
	assert(sound.burst.stream != preload("res://characters/yuji/audio/flash.wav"))
	hero.elapsed = hero.impact_time()
	stage.check_hit()
	assert(sound.burst.stream == preload("res://characters/yuji/audio/flash.wav"))
	assert(sound.voice.stream == preload("res://characters/yuji/audio/yuji_strike.wav"))
	assert(is_equal_approx(sound.music.volume_linear, music_gain * db_to_linear(-4.0)))
	sound.tick_combat_audio(0.25, false)
	assert(is_equal_approx(sound.music.volume_linear, music_gain))
	hero.action = -1
	stage.energy = 100
	stage.cast(4)
	assert(sound.wind.stream == preload("res://world/audio/charge.wav"))
	hero.pose(hero.impact_time() + 0.001, 0, false)
	sound.tick_combat_audio(0.15, hero.buff > 0)
	assert(sound.aura.stream == preload("res://world/audio/aura.wav"))
	assert(sound.aura.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	sound.tick_combat_audio(0.075, false)
	assert(is_equal_approx(sound.aura.volume_linear, sound.effects.volume_linear * 0.5))
	sound.tick_combat_audio(0.08, false)
	assert(sound.aura.stream == null)
	sound.set_audio({"music": 25, "effects": 0})
	sound.tick_combat_audio(2, true)
	sound.play_attack(3)
	sound.play_confirmed_hit(5)
	assert(sound.aura.stream == null and sound.wind.stream == preload("res://world/audio/charge.wav"))
	assert(sound.voice.volume_linear == 0 and sound.burst.volume_linear == 0)
	assert(is_equal_approx(sound.music.volume_linear, 0.25))
	stage.free()
	print("OK: Yuji skill sounds, energy gate, voice cooldown, no target, ducking, aura fade and mute")

func check_sure_hits() -> void:
	var stage := create_test_stage(test_dir + "/sure.cfg")
	var hero := stage.hero
	var post = stage.targets[0]
	for i in range(1, stage.targets.size()): stage.targets[i].hp = 0
	var spot: Vector2 = post.position
	# Front, behind, above and overlapping, against a still and a retreating target.
	for fps in [30, 60, 120]:
		for slot in [0, 1, 2, 3]:
			for offset in [Vector2(-420, 0), Vector2(380, 0), Vector2(-60, -180), Vector2(-20, 0)]:
				for drift in [0.0, 260.0]:
					post.position = spot
					post.hp = post.max_hp
					post.echo_timer = 0.0
					hero.action = -1
					hero.cooldowns.fill(0.0)
					hero.position = stage.constrain(spot + offset)
					stage.movement.facing = 1.0
					stage.energy = 100.0
					stage.cast(slot)
					var landed := false
					for tick in fps * 3:
						if hero.action >= 0 and not hero.connected: post.position.x += drift / fps
						stage.move_player(1.0 / fps)
						stage.check_hit()
						if hero.action >= 0 and hero.connected:
							landed = true
							break
					assert(landed and post.hp < post.max_hp and stage.strike.pending == -1)
					assert(is_equal_approx(stage.energy, 100.0 - stage.combat.energy_cost(slot, stage.progress)))
					if slot != 1: assert(stage.strike.in_reach(0, hero.position, post.position))
	# With nobody in range nothing swings and no energy or cooldown is spent.
	post.position = spot
	post.hp = post.max_hp
	hero.action = -1
	hero.cooldowns.fill(0.0)
	stage.energy = 100.0
	hero.position = spot - Vector2(900, 0)
	for slot in 4:
		stage.cast(slot)
		assert(hero.action == -1 and stage.strike.pending == -1 and stage.energy == 100.0 and hero.cooldown(slot) == 0.0)
	# Steering away or Escape cancels an attack that is still on its way.
	hero.position = spot - Vector2(420, 0)
	stage.cast(2)
	assert(stage.strike.pending == 2 and stage.destination.is_finite())
	key(KEY_A, true)
	stage.move_player(1.0 / 60)
	key(KEY_A, false)
	assert(stage.strike.pending == -1 and hero.action == -1)
	stage.cast(2)
	press_in_scene(stage, KEY_ESCAPE)
	assert(stage.strike.pending == -1 and not stage.destination.is_finite())
	# Fight moving curses by hand. Every finished attack must have connected.
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.transfer(1)
	hero.position = stage.targets[0].position - Vector2(300, 0)
	var swings := 0
	var was_attacking := false
	var connected := false
	for tick in 60 * 40:
		stage.life = stage.max_life
		stage.energy = 100.0
		if tick % 7 == 0: stage.cast([0, 2, 0, 1, 3][(tick / 7) % 5])
		stage.advance(1.0 / 60)
		var attacking: bool = hero.action >= 0 and hero.action < 6
		if was_attacking and not attacking:
			swings += 1
			assert(connected)
		connected = hero.connected
		was_attacking = attacking
	assert(swings > 12)
	stage.stop_auto(true)
	stage.free()
	# Megumi follows the same rule without a lock.
	stage = create_megumi_stage("sure_hits_megumi.cfg")
	stage.progress.forest_complete = true
	stage.transfer(1)
	hero = stage.hero
	var farm := stage.megumi
	stage.safe_time = 999.0
	var mob = stage.targets[0]
	for i in range(1, stage.targets.size()): stage.targets[i].hp = 0
	mob.max_hp = 100000
	# Exercise the scene input path. Holding Space cancels Auto on every tick.
	var previous_position: Vector2 = mob.position
	for fps in [30, 60, 120]:
		mob.reset()
		mob.position = stage.YARD.get_center()
		hero.position = mob.position - Vector2(600, 0)
		farm.action = -1
		farm.cooldowns.fill(0.0)
		var hits := 0
		key(KEY_SPACE, true)
		for tick in fps * 4:
			var hp: int = mob.hp
			stage.move_player(1.0 / fps)
			if mob.hp < hp: hits += 1
		key(KEY_SPACE, false)
		assert(hits >= 2 and hero.position.distance_to(mob.position) <= farm.PUNCH_REACH)
	mob.position = previous_position
	for slot in [0, 2, 3, 5]:
		mob.reset()
		farm.action = -1
		farm.cooldowns.fill(0.0)
		hero.position = mob.position - Vector2(450, 0)
		stage.energy = 100.0
		stage.cast(slot)
		for tick in 60 * 3:
			mob.position.x += 200.0 / 60
			farm.advance(1.0 / 60, Vector2.ZERO)
		assert(mob.hp < mob.max_hp)
	# The toad cannot pull a boss, but still hurts it.
	stage.transfer(stage.FOREST_BOSS)
	farm = stage.megumi
	var boss = stage.targets[0]
	assert(boss.boss)
	farm.action = -1
	farm.cooldowns.fill(0.0)
	hero.position = boss.position - Vector2(300, 0)
	stage.energy = 100.0
	var at: Vector2 = boss.position
	stage.cast(2)
	for tick in 60: farm.advance(1.0 / 60, Vector2.ZERO)
	assert(boss.hp < boss.max_hp and boss.position == at)
	boss.hp = 0
	stage.energy = 50.0
	farm.action = -1
	farm.cooldowns.fill(0.0)
	stage.cast(3)
	assert(farm.action == -1 and stage.energy == 50.0)
	stage.free()
	print("OK: every attack lands for Yuji (%d live swings) and Megumi, none starts without a target" % swings)

func critical_seed(chance: float) -> int:
	var probe := RandomNumberGenerator.new()
	for number in 1000:
		probe.seed = number
		if probe.randf() < chance and probe.randf() < chance: return number
	return -1

func check_critical_hits() -> void:
	var rules := HuntSave.Progress.BUILDS
	var stage := create_test_stage(test_dir + "/critical.cfg")
	var notice := stage.hud.growth
	var target = stage.targets[0]
	stage.hero.position = target.position - Vector2(125, 0)
	for critical in [false, true]:
		# The crit cap is 60%, so pick a seed whose next two rolls both succeed.
		rules.base.crit = 1.0 if critical else 0.0
		stage.combat.rng.seed = critical_seed(rules.limits.crit)
		stage.hero.cast(2)
		stage.hero.elapsed = stage.hero.impact_time()
		stage.check_hit()
		assert(notice.hits.back().critical == critical)
		assert(notice.hits.back().label == ("28" if critical else "14"))
		target.tick(stage.hero.ECHO_DELAY, stage.hero.position.y)
		assert(notice.hits.back().critical == critical)
		assert(notice.hits.back().label == ("40" if critical else "20"))
	rules.base.crit = 0.0
	assert(notice.hits.size() == 4 and notice.exp_time == 0)
	var fx := stage.hit_fx
	assert(fx.hits.size() == 4 and fx.hits[2].radius > fx.hits[0].radius)
	var contact: Vector2 = target.position - Vector2(0, 83)
	assert(fx.hits[0].point == contact and fx.hits[3].point == contact)
	for i in range(1, notice.hits.size()):
		assert(notice.hits[i].at.y - notice.hits[i-1].at.y >= 36)
	stage.transfer(1)
	assert(notice.hits.is_empty() and fx.hits.is_empty())
	var mob = stage.targets[0]
	mob.hp = 3
	mob.take_hit(100, true)
	mob.take_hit(5)
	assert(notice.hits.size() == 1 and notice.hits[0].label == "3")
	assert(fx.hits.size() == 1)
	fx.tick(fx.HIT_SECONDS)
	assert(fx.hits.is_empty())
	stage.hero.action = -1
	stage.receive_damage(0, mob.position, false)
	assert(fx.hits.is_empty())
	stage.receive_damage(1, mob.position, true)
	stage.receive_damage(1, mob.position, true)
	assert(fx.hits.size() == 1 and fx.hits[0].point == stage.hero.position - Vector2(0, 98))
	assert(notice.exp_gain > 0 and is_equal_approx(notice.exp_gain, stage.progress.current_exp))
	notice.tick(2)
	assert(notice.hits.is_empty() and notice.exp_time == 0)
	stage.free()
	print("OK: critical and regular hits, echoes, HP cap, EXP feedback and expiry")

func check_station() -> void:
	var path := test_dir + "/station.cfg"
	var stage := create_test_stage(path)
	var hud := stage.hud
	var n := stage.Npc
	var station := stage.KAWASAKI
	stage.training = 3
	stage.transfer(station)
	assert(stage.map_index == 0 and stage.zone_locked(station))
	stage.progress.story.chapter = 2
	assert(stage.zone_locked(station) and not stage.zone_locked(stage.DETENTION_WING))
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.transfer(stage.DETENTION_WING)
	var exit := stage.zone.gate_to(stage.Story.JOGO)
	stage.hero.position = exit.arrival
	hud.atlas.open_map(true)
	click_at(stage, hud.atlas.position + hud.atlas.regions.tab_rect(stage.zones[station].region).get_center())
	click_at(stage, hud.atlas.position + hud.atlas.link(station).get_center())
	assert(stage.destination == exit.at and not hud.atlas.visible)
	wait_for_area(stage, stage.Story.JOGO, 180)
	assert(stage.director.passing and not stage.trial_layers[0].visible)
	wait_for_area(stage, station, 550)
	assert(stage.npcs.size() == 4 + stage.INSTRUCTORS.size() and stage.npcs.has(n.NANAMI) and stage.npcs.has(n.COORDINATOR))
	hud.atlas.open_map(true)
	assert(stage.level < 20 and hud.atlas.regions.active and hud.atlas.regions.selected == stage.zone.region)
	assert(hud.atlas.AREA.encloses(hud.atlas.link(station)))
	hud.atlas.hide()
	assert(not stage.near_teacher() and not stage.near_vendor() and stage.targets.is_empty())
	assert(not stage.receive_damage(100, stage.hero.position, true) and stage.life == stage.max_life)
	stage.toggle_auto()
	assert(not stage.auto_enabled)
	var q := stage.progress.quests
	var board := stage.npcs[n.NITTA]
	var desk := stage.npcs[n.COORDINATOR]
	assert(desk.sprite.texture.atlas != board.sprite.texture.atlas and desk.turns and board.turns)
	assert(stage.npc_at(desk.feet - Vector2(0, 80)) == n.COORDINATOR)
	assert(board.title == "Kudo Aya" and hud.service_label(board) == "Việc săn")
	assert(stage.npc_at(board.feet - Vector2(0, 80)) == n.NITTA)
	hud.atlas.open_map(false)
	assert(hud.atlas.select_campus_point(board.feet, 100) and stage.approaching)
	for i in 100: stage.advance(1.0 / 60)
	assert(stage.dialogue and stage.speaker == n.NITTA)
	click_at(stage, hud.choice().get_center())
	assert(q.accepted(q.HUNT) and not stage.dialogue)
	assert(hud.service_label(board).contains(q.tally(q.HUNT)))
	stage.approach(n.MEI_MEI)
	for i in 160: stage.advance(1.0 / 60)
	assert(stage.dialogue and stage.near_vendor() and not stage.near_npc(true))
	stage.progress.yen = 100
	click_at(stage, hud.choice().get_center())
	assert(stage.shop_open and not hud.shop.exchanging and not hud.shop.quest_open)
	stage.buy(stage.Economy.HP)
	assert(stage.progress.yen == 70)
	hud.shop.toggle()
	stage.open_npc(n.MEI_MEI)
	click_at(stage, hud.service_button(1).get_center())
	assert(hud.bag.open)
	hud.bag.selected = stage.Economy.HP
	assert(stage.sell_from_bag(stage.Economy.HP).contains("Đã bán") and stage.progress.yen == 85)
	hud.bag.toggle()
	stage.approach(n.NITTA)
	for tick in 180: stage.advance(1.0 / 60)
	assert(stage.dialogue and stage.speaker == n.NITTA)
	click_at(stage, hud.choice().get_center())
	assert(stage.route_target == stage.DETENTION_WING)
	wait_for_area(stage, stage.Story.JOGO, 330)
	wait_for_area(stage, stage.DETENTION_WING, 550)
	assert(stage.npcs.is_empty() and stage.hero.position.x > 2800)
	assert(not board.sprite.visible and not board.shadow.visible)
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.transfer(station)
	check_distant_npc_click(stage, n.NANAMI)
	assert(hud.npc_name_position(stage.npcs[n.NANAMI]).y < stage.npcs[n.NANAMI].feet.y - 195)
	assert(stage.dialogue and stage.speaker == n.NANAMI)
	click_at(stage, hud.service_button(1).get_center())
	assert(hud.station.tactic_page == 1 and stage.save.tactics_seen)
	var saved := stage.HuntSave.new(path)
	assert(saved.load_error == OK and saved.tactics_seen and saved.progress.quests.accepted(q.HUNT))
	stage.free()
	DirAccess.remove_absolute(path)
	print("OK: Kawasaki gates, protected plaza, resident visibility, hunt, buying, selling and saved tactics")

# Verify the actual mouse paths, including intermediate gates on multi-zone walks.
# The third forest gate, with Auto standing in both of its ends.
func check_side_gate(stage: CampusGame) -> void:
	for trip in [[stage.FOREST, stage.FOREST_BOSS], [stage.FOREST_BOSS, stage.FOREST]]:
		stage.transfer(trip[0])
		var gate := stage.zone.gate_to(trip[1])
		assert(not stage.zone_locked(trip[1]) and not gate.bottom_edge)
		stage.hero.position = gate.at
		stage.toggle_auto()
		stage.advance(1.0 / 60)
		assert(stage.auto_enabled and not stage.transition.visible)
		stage.hero.position = gate.arrival
		stage.layout()
		click_at(stage, (root.canvas_transform * gate.at) / stage.hud.scale)
		assert(not stage.auto_enabled and stage.route_target == trip[1])
		wait_for_area(stage, trip[1], 360)
		assert(stage.hero.position == stage.zone.gate_to(trip[0]).arrival)
		assert(stage.portals.map(func(portal) -> bool: return portal.visible) == ([true, false, false] if trip[1] == stage.FOREST_BOSS else [true, true, true]))
		for i in 30: stage.advance(1.0 / 60)
		assert(stage.map_index == trip[1] and not stage.transition.visible)

func check_vertical_gates() -> void:
	var path := test_dir + "/vertical-gates.cfg"
	var stage := create_test_stage(path)
	stage.training = 3
	stage.progress.story.chapter = 2
	stage.progress.story.step = stage.Story.Step.COMPLETE
	assert(stage.zone.gates.size() == 1 and stage.zone.gate.x > stage.YARD.get_center().x)
	stage.hero.position = Vector2(1110, 480)
	stage.walk_to_zone(1)
	wait_for_area(stage, 1, 420)
	var gate := stage.zone.gate_to(stage.SHRINE)
	assert(gate.bottom_edge)
	stage.hero.position = gate.at
	stage.toggle_auto()
	stage.advance(1.0 / 60)
	assert(stage.auto_enabled and not stage.transition.visible)
	stage.hero.position = gate.arrival
	stage.layout()
	click_at(stage, (root.canvas_transform * gate.at) / stage.hud.scale)
	assert(not stage.auto_enabled and stage.route_target == stage.SHRINE)
	wait_for_area(stage, stage.SHRINE, 360)
	stage.walk_to_zone(1)
	wait_for_area(stage, 1, 360)
	assert(stage.hero.position == gate.arrival and stage.movement.direction == Vector2.UP)
	assert(stage.hero.heading == Vector2.UP and stage.hero.scale.x < 0)
	check_side_gate(stage)
	stage.transfer(stage.DETENTION_WING)
	stage.walk_to_zone(stage.Story.EISHU)
	wait_for_area(stage, stage.Story.EISHU, 360)
	assert(stage.movement.direction == Vector2.DOWN and stage.hero.heading == Vector2.DOWN)
	stage.transfer(0)
	for i in stage.targets.size():
		var post = stage.targets[i]
		stage.hero.position = post.position - Vector2(0, 200)
		stage.toggle_auto()
		assert(stage.auto_target == i)
		for tick in 120:
			stage.advance(1.0 / 60)
			assert(stage.map_index == 0 and not stage.transition.visible)
		assert(post.hp < post.max_hp)
		stage.stop_auto(true)
	stage.free()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("OK: vertical gates, arrival headings and Auto at all six training posts")

func check_world_map_walks() -> void:
	var path := test_dir + "/world-map-walks.cfg"
	var stage := create_test_stage(path)
	var atlas := stage.hud.atlas
	stage.training = 3
	stage.progress.forest_complete = true
	stage.progress.quests.counts[stage.progress.quests.MAIN.id] = 0
	stage.progress.story.chapter = 2
	stage.progress.story.step = stage.Story.Step.COMPLETE
	atlas.open_map(true)
	assert(atlas.world_areas.size() == stage.FOREST_BOSS)
	for area in atlas.world_areas.slice(1):
		assert(not stage.zone_locked(area))
		for source in ["list", "caption", "landmark", "stop"]:
			stage.transfer(0)
			stage.hero.position = stage.SPAWN
			stage.layout()
			atlas.open_map(true)
			click_at(stage, atlas.position + atlas.CAMPUS.get_center())
			var origin := atlas.position + atlas.AREA.position
			match source:
				"list": click_at(stage, atlas.position + atlas.link(area).get_center())
				"caption": click_at(stage, origin + atlas.caption_rect(area).get_center())
				"landmark": click_at(stage, origin + atlas.landmark_rect(area).get_center())
				"stop":
					click_at(stage, origin + atlas.stop_center(area))
					assert(atlas.selected_stop == area and stage.map_index == 0)
					click_at(stage, atlas.position + atlas.CONTINUE_BUTTON.get_center())
			var context := "%s via %s" % [stage.zones[area].title, source]
			assert(not atlas.visible and not stage.transition.visible, context)
			assert(stage.map_index == 0 and stage.hero.position == stage.SPAWN, context)
			assert(stage.destination == stage.Zones.next_gate(stage.zones, 0, area).at, context)
			check_walk_until_arrival(stage, area, context)
	stage.free()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("OK: all unlocked destinations require walking from campus via list, caption, landmark and route stop")

func check_walk_until_arrival(stage: CampusGame, goal: int, context: String) -> void:
	var tick := 1.0 / 60
	var max_stride: float = stage.Movement.SPEED * (1.0 + stage.Progress.BUILDS.limits["move_speed"]) * tick + 1.0
	for frame in 55 * 60:
		var origin := stage.map_index
		var feet := stage.hero.position
		var crossing := stage.transition.visible
		stage.advance(tick)
		if stage.map_index != origin:
			assert(crossing and stage.transition.target.area == stage.map_index, context)
			var gate := stage.zones[origin].gate_to(stage.map_index)
			assert(gate != null and ((feet - gate.at) / stage.PROJECT).length() < 91, context)
			assert(stage.hero.position == stage.zone.gate_to(origin).arrival, context)
		else:
			assert(((stage.hero.position - feet) / stage.PROJECT).length() <= max_stride, context)
		if stage.map_index == goal and not stage.transition.visible: return
	assert(false, "Did not reach " + context)

func check_walking_route() -> void:
	var path := test_dir + "/walking-route.cfg"
	var stage := create_test_stage(path)
	var atlas := stage.hud.atlas
	stage.training = 3
	stage.progress.story.step = stage.Story.Step.SEARCH
	assert(not stage.zone_locked(stage.SHRINE) and not stage.progress.quests.accepted(stage.progress.quests.MAIN))
	stage.transfer(stage.Story.ROPPONGI)
	stage.hero.position = stage.zone.gate_to(stage.Story.EISHU).at
	stage.advance(0.1)
	assert(not stage.transition.visible and stage.map_index == stage.Story.ROPPONGI)
	stage.progress.story.chapter = 1
	stage.progress.story.step = stage.Story.Step.SEARCH
	wait_for_area(stage, stage.Story.EISHU, 100)
	assert(not stage.director.passing and not stage.targets.is_empty())
	stage.hero.position = stage.zone.gate_to(stage.DETENTION_WING).at
	stage.advance(0.1)
	assert(not stage.transition.visible and stage.zone_locked(stage.DETENTION_WING))
	stage.transfer(0)
	stage.progress.story.chapter = 2
	stage.progress.story.step = stage.Story.Step.COMPLETE
	var story := stage.progress.story.snapshot()
	atlas.open_map(true)
	atlas.go_to(stage.KAWASAKI)
	assert(stage.route_target == stage.KAWASAKI and stage.map_index == 0)
	press_in_scene(stage, KEY_W)
	assert(stage.route_target == -1 and not stage.destination.is_finite())
	for hz in [30, 60, 120]:
		for goal in [stage.KAWASAKI, 0]:
			var visited := [stage.map_index]
			atlas.open_map(true)
			atlas.go_to(goal)
			assert(stage.route_target == goal and not atlas.visible)
			for i in 55 * hz:
				stage.advance(1.0 / hz)
				if stage.map_index != visited.back(): visited.append(stage.map_index)
				if stage.progress.story.has_area(stage.map_index):
					assert(stage.director.passing and stage.targets.is_empty() and stage.live_targets().is_empty())
				if stage.map_index == goal and not stage.transition.visible: break
			assert(visited == ([0, 1, 2, 3, 4, 6, 5, 7] if goal else [7, 5, 6, 4, 3, 2, 1, 0]))
			assert(stage.route_target == -1 and stage.progress.story.snapshot() == story)
	# The side area joins the route in the forest, from either end.
	for case in [[stage.FOREST_BOSS, [0, 1, 8]], [stage.SHRINE, [8, 1, 2]], [stage.FOREST_BOSS, [2, 1, 8]], [0, [8, 1, 0]]]:
		var visited := [stage.map_index]
		stage.walk_to_zone(case[0])
		for i in 55 * 60:
			stage.advance(1.0 / 60)
			if stage.map_index != visited.back(): visited.append(stage.map_index)
			if stage.map_index == case[0] and not stage.transition.visible: break
		assert(visited == case[1] and stage.route_target == -1)
	stage.transfer(stage.DETENTION_WING)
	stage.walk_to_zone(stage.KAWASAKI)
	stage.revival.begin(stage)
	stage.revival.choose(stage, false)
	assert(stage.map_index == 0 and stage.life == stage.max_life and stage.route_target == -1)
	stage.free()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("OK: locked gates, route cancellation, Tokyo to Kawasaki and back at 30/60/120 Hz, direct village revival")

func check_detention_access() -> void:
	var path := test_dir + "/detention-access.cfg"
	var stage := create_test_stage(path)
	var area := stage.DETENTION_WING
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.progress.forest_complete = true
	stage.progress.quests.counts[stage.progress.quests.SIDE.id] = 0
	stage.progress.story.chapter = 1
	stage.progress.story.step = stage.Story.Step.REPORT
	assert(stage.save.checkpoint() == OK)
	stage.free()
	stage = create_test_stage(path)
	var atlas := stage.hud.atlas
	atlas.open_map(true)
	click_at(stage, atlas.position + atlas.link(area).get_center())
	assert(atlas.visible and atlas.selected_stop == area and atlas.route_requirement(area).contains("Eishu"))
	stage.transfer(area)
	assert(stage.map_index == 0)
	assert(stage.progress.interact_story(stage.save.checkpoint) == OK)
	stage.free()
	stage = create_test_stage(path)
	assert(not stage.zone_locked(area) and stage.progress.story.chapter == 2)
	atlas = stage.hud.atlas
	atlas.open_map(true)
	click_at(stage, atlas.position + atlas.link(area).get_center())
	assert(stage.map_index == 0 and not atlas.visible and stage.route_target == area)
	wait_for_area(stage, stage.Story.EISHU, 1800)
	assert(stage.director.passing and stage.targets.is_empty() and stage.route_target == area)
	wait_for_area(stage, area, 300)
	assert(stage.route_target == -1)
	assert(stage.hud.quest_panel.objectives(stage)[0] == "Tìm quái cấp 20")
	assert(stage.progress.interact_story(stage.save.checkpoint) == OK)
	var story := stage.progress.story.snapshot()
	var quests := stage.progress.quests.counts.duplicate()
	_clear_wing(stage)
	assert(stage.progress.story.snapshot() == story and stage.progress.quests.counts == quests)
	assert(stage.director.scene == stage.director.Scene.NONE)
	stage.free()
	DirAccess.remove_absolute(path)
	stage = create_megumi_stage("detention-megumi.cfg")
	stage.progress.story.chapter = 2
	stage.transfer(area)
	stage.life = stage.max_life / 3
	stage.hero.position = stage.targets.back().position
	stage.megumi.sync_player()
	assert(not stage.megumi.avoid_boss())
	stage.life = stage.max_life
	stage.hero.position.y = stage.zone.walk_y.x
	stage.megumi.advance(0.1, Vector2.UP)
	assert(stage.hero.position.y == stage.zone.walk_y.x)
	_clear_wing(stage)
	stage.free()
	print("OK: detention gate before and after Eishu reward, saved unlock, quests and both Auto modes")

# Auto waits for the next curse instead of giving up when the wing is empty.
func _clear_wing(stage: CampusGame) -> void:
	for actor in stage.targets: actor.take_hit(actor.max_hp)
	stage.toggle_auto()
	assert(stage.auto_enabled and stage.auto_target < 0)
	stage.encounters.tick_respawn(stage.zone.encounter.respawn_seconds - 0.01, false)
	stage.advance(0.02)
	assert(stage.auto_enabled and stage.auto_target >= 0 and stage.auto_skip().is_empty())
	stage.stop_auto(true)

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
	assert(absf(partial - 4500 - 3000.0 / mob.max_hp) < 0.011 and stage.exp_save_in > 0)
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
	print("OK: a new account starts a fresh save without changing the first one")
	_check_team(folder, password, first_path)
	remove_folder(folder)
	_check_old_account(test_dir + "/old_accounts", password)

# Four characters per account, each with its own name, class, save and settings.
func _check_team(folder: String, password: String, first_path: String) -> void:
	const Classes := HuntSave.Progress.Classes
	var accounts := LocalAccounts.new(folder)
	assert(not accounts.create_character("Chưa Vào", Classes.YUJI).is_empty())
	assert(accounts.authenticate("test_yuji", password, false) == "")
	assert(accounts.characters.size() == 1 and accounts.slot == 0 and accounts.class_id == Classes.YUJI)
	for taken in ["Nguyễn Ánh", "  nguyễn   ánh ", "Trần Đức"]: assert(not accounts.create_character(taken, Classes.MEGUMI).is_empty())
	for bad in ["", "A", "Tên quá dài hơn mười sáu", "a/b", "../hunt"]: assert(not accounts.create_character(bad, Classes.MEGUMI).is_empty())
	assert(accounts.create_character("Ảnh Pháp", &"support") == LocalAccounts.BAD_CLASS)
	assert(accounts.characters.size() == 1 and accounts.slot == 0)
	assert(accounts.create_character("Ảnh  Pháp", Classes.MEGUMI) == "")
	assert(accounts.slot == 1 and accounts.nickname == "Ảnh Pháp" and accounts.class_id == Classes.MEGUMI)
	assert(accounts.create_character("Hổ Trượng") == "" and accounts.class_id == Classes.YUJI)
	assert(accounts.create_character("Búa Gỗ", Classes.NOBARA) == "" and accounts.class_id == Classes.NOBARA)
	assert(not accounts.create_character("Người Thứ Năm").is_empty() and accounts.characters.size() == 4)
	var paths := accounts.characters.map(func(row: Dictionary) -> String: return row.save_path)
	assert(paths[0] == first_path and paths[1] != paths[2] and paths[3] not in paths.slice(0, 3) and first_path not in paths.slice(1))

	# Play each one through the real scene, then read everything back from disk.
	for i in 4:
		assert(accounts.select_character(i) == "")
		var stage := create_test_stage(accounts.save_path, accounts.class_id)
		assert((stage.megumi != null) == (i == 1))
		stage.progress.yen = 100 + i
		stage.progress.level = 4 + i
		stage.progress.earned_points = (3 + i) * 3
		assert(stage.save.checkpoint() == OK)
		var options: Dictionary = stage.settings.values.duplicate()
		options.music = 10 + i
		assert(stage.settings.save(options))
		assert(stage.bindings.assign_key(0, [KEY_X, KEY_Y, KEY_Z, KEY_U][i]) == OK)
		stage.free()
	accounts = LocalAccounts.new(folder)
	assert(accounts.authenticate("test_yuji", password, false) == "")
	assert(accounts.characters.map(func(row: Dictionary) -> Array: return [row.slot, row.name, row.class_id, row.level]) == [
		[0, "Nguyễn Ánh", Classes.YUJI, 4], [1, "Ảnh Pháp", Classes.MEGUMI, 5], [2, "Hổ Trượng", Classes.YUJI, 6], [3, "Búa Gỗ", Classes.NOBARA, 7]])
	for i in 4:
		assert(accounts.select_character(i) == "")
		var stage := create_test_stage(accounts.save_path, accounts.class_id)
		assert(not stage.save_failed and stage.progress.yen == 100 + i and stage.level == 4 + i)
		assert(stage.settings.values.music == 10 + i and stage.bindings.label(0) == OS.get_keycode_string([KEY_X, KEY_Y, KEY_Z, KEY_U][i]))
		stage.free()
	assert(not accounts.select_character(4).is_empty() and accounts.slot == 3)

	# The wrong class cannot open a save, and trying leaves the file alone.
	var before := FileAccess.get_file_as_bytes(paths[1])
	var wrong := HuntSave.new(paths[1], Classes.YUJI)
	assert(wrong.load_error != OK and wrong.checkpoint() != OK and FileAccess.get_file_as_bytes(paths[1]) == before)
	assert(HuntSave.new(paths[0], Classes.MEGUMI).load_error != OK)
	# A failed write keeps the slot free. A folder in the way of the temporary file blocks it.
	assert(accounts.authenticate("test_maki", "mat-khau-gia-03", false) == "")
	var blocker := accounts._path + ".tmp"
	assert(DirAccess.make_dir_absolute(blocker) == OK)
	assert(accounts.create_character("Chân Hy") == LocalAccounts.WRITE_ERROR and accounts.characters.size() == 1)
	assert(DirAccess.remove_absolute(blocker) == OK)
	assert(accounts.create_character("Chân Hy") == "" and accounts.slot == 1)
	print("OK: four characters per account with separate names, classes, saves, options and keys")

# An account from before the character list: one section, one save and one settings file.
func _check_old_account(folder: String, password: String) -> void:
	assert(DirAccess.make_dir_absolute(folder) == OK)
	var accounts := LocalAccounts.new(folder)
	assert(not accounts.open_recent() and accounts.authenticate("lau_nam", password, true) == "")
	var prefix := folder + "/" + "lau_nam".sha256_text()
	var file := ConfigFile.new()
	assert(file.load(prefix + ".cfg") == OK)
	file.set_value("character", "name", "Người Cũ")
	file.set_value("character", "class_id", "brawler")
	assert(file.save(prefix + ".cfg") == OK)
	var old := HuntSave.new(prefix + "_hunt.cfg")
	old.progress.yen = 321
	assert(old.checkpoint() == OK)
	# Nothing is learned yet, so only the stored class can give the mismatch away.
	assert(HuntSave.new(prefix + "_hunt.cfg", HuntSave.Progress.Classes.MEGUMI).load_error != OK)
	var options := ConfigFile.new()
	options.set_value("settings", "music", 35)
	assert(options.save(prefix + "_hunt_settings.cfg") == OK)
	var kept := [FileAccess.get_file_as_bytes(prefix + "_hunt.cfg"), FileAccess.get_file_as_bytes(prefix + "_hunt_settings.cfg")]
	for reopen in [false, true]:
		accounts = LocalAccounts.new(folder)
		if reopen: assert(accounts.open_recent())
		else: assert(accounts.authenticate("lau_nam", password, false) == "")
		assert(accounts.slot == 0 and accounts.nickname == "Người Cũ" and accounts.save_path == prefix + "_hunt.cfg")
		assert(HuntSave.new(accounts.save_path).progress.yen == 321)
	assert(accounts.create_character("Người Mới", HuntSave.Progress.Classes.MEGUMI) == "")
	assert(accounts.save_path not in [prefix + ".cfg", prefix + "_hunt.cfg"])
	assert(kept == [FileAccess.get_file_as_bytes(prefix + "_hunt.cfg"), FileAccess.get_file_as_bytes(prefix + "_hunt_settings.cfg")])
	# The character played last opens first, whichever slot it sits in.
	await_newer_file(prefix + "_hunt.cfg")
	assert(HuntSave.new(accounts.save_path, accounts.class_id).checkpoint() == OK)
	accounts = LocalAccounts.new(folder)
	assert(accounts.open_recent() and accounts.slot == 1 and accounts.nickname == "Người Mới")
	assert(accounts.authenticate("lau_nam", password, false) == "" and accounts.slot == 1)
	remove_folder(folder)
	print("OK: an older account keeps its character, save and options in the first slot")

# File times are whole seconds, so wait until a new file would count as newer.
func await_newer_file(path: String) -> void:
	while int(Time.get_unix_time_from_system()) <= int(FileAccess.get_modified_time(path)): OS.delay_msec(20)

# Plays Megumi from the first lesson. F6 and defeat used to bring Yuji back.
func check_megumi_character() -> void:
	var stage := create_test_stage(test_dir + "/megumi.cfg", HuntSave.Progress.Classes.MEGUMI)
	var lessons := stage.progress.lessons
	lessons.levels.clear()
	var farm := stage.megumi
	assert(farm and not stage.get_node("Sprite").visible and stage.max_life == 90)
	assert(stage.progress.training_skill() == "")
	stage.progress.tutorial.accept_training()
	var post = stage.targets[0]
	var spot: Vector2 = post.position
	for step in [[2, "toad", 1], [3, "nue", 2]]:
		assert(stage.training == step[2] and stage.progress.training_skill() == step[1])
		stage.hero.position = spot - Vector2(300, 0)
		stage.auto_combat.select_target(0, stage.targets, true)
		stage.cast(step[0])
		assert(farm.action == -1 and stage.skill_title(step[0]) in stage.hud.shop.message)
		assert(lessons.learn(stage.progress.lesson_step, step[1], stage.save.checkpoint) == OK)
		# Other blows do not count for the lesson.
		stage.cast(0)
		for i in 90: stage.advance(1.0 / 60)
		assert(stage.training == step[2] and post.hp < post.max_hp)
		stage.energy = 100
		stage.cast(step[0])
		for i in 90: stage.advance(1.0 / 60)
		assert(stage.training == step[2] + 1 and post.position == spot)
		stage.stop_auto(true)
	assert(stage.progress.training_skill() == "" and stage.progress.exp == 365000 and lessons.mastery.is_empty())
	assert(not farm.ritual_unlocked)
	stage.cast(5)
	assert(farm.action == -1 and farm.cooldowns[5] == 0)

	# Megumi stays through gates, F6, defeat, both revivals and a reload.
	learn_all(stage)
	stage.walk_to_zone(stage.FOREST)
	wait_for_area(stage, stage.FOREST, 1200)
	assert(stage.megumi != farm and stage.megumi.player == stage.hero.position)
	press_in_scene(stage, KEY_F6)
	assert(stage.megumi)
	for on_site in [true, false]:
		stage.progress.inventory[Economy.REVIVE] = 1
		stage.hero.position = stage.targets[0].position - Vector2(150, 0)
		stage.energy = 100
		stage.cast(1)
		for i in 60: stage.advance(1.0 / 60)
		assert(stage.megumi.pack_active)
		stage.safe_time = 0
		stage.hurt = 0
		while not stage.revival.waiting:
			stage.receive_damage(9999, stage.targets[0].position, false)
			stage.hurt = 0
		assert(stage.megumi and not stage.megumi.pack_active and stage.megumi.action == -1)
		press_in_scene(stage, KEY_1)
		assert(stage.megumi.action == -1)
		for i in 30: stage.advance(1.0 / 60)
		stage.revival.choose(stage, on_site)
		assert(not stage.revival.waiting and stage.life == stage.max_life and stage.megumi)
		assert(stage.megumi.actor.rotation == 0 and stage.map_index == (stage.FOREST if on_site else 0))
		for i in 30: stage.advance(1.0 / 60)
		stage.megumi.cooldowns.fill(0.0)
		for spirit in stage.megumi.spirits: spirit.rest = 0
	stage.checkpoint()
	var path := stage.save_path
	stage.free()
	stage = create_test_stage(path, HuntSave.Progress.Classes.MEGUMI)
	assert(not stage.save_failed and stage.megumi and stage.training == 3 and stage.progress.lessons.is_learned("nue"))
	stage.free()
	var yuji := create_test_stage(test_dir + "/yuji_f6.cfg")
	yuji.training = 3
	yuji.transfer(1)
	press_in_scene(yuji, KEY_F6)
	assert(not yuji.megumi and yuji.get_node("Sprite").visible)
	yuji.free()
	print("OK: Megumi's own lessons, no F6, and the same character through gates, defeat and reload")

# Auto clears every chapter as Megumi, including the special grade and all phases against Jogo.
func check_megumi_story() -> void:
	var stage := create_megumi_stage("megumi-story.cfg")
	var story := stage.progress.story
	# The later chapters have their own checks in tools/check_regions.gd.
	for chapter in story.index_of("s05"):
		stage.progress.level = maxi(stage.level, stage.zones[story.current.area].encounter.mob_level)
		stage.max_life = stage.progress.max_life
		assert(stage.progress.interact_story(stage.save.checkpoint) == OK and story.chapter == chapter)
		stage.transfer(story.current.area)
		var context := "chapter %d" % chapter
		var time := 0.0
		while story.step != story.Step.REPORT:
			stage.life = stage.max_life
			while stage.director.scene != stage.director.Scene.NONE: stage.director.proceed()
			if not stage.auto_enabled: stage.toggle_auto()
			stage.advance(1.0 / 60)
			time += 1.0 / 60
			assert(time < 240.0 and stage.megumi, context)
		while stage.director.scene != stage.director.Scene.NONE: stage.director.proceed()
		if stage.map_index == story.JOGO:
			for i in 4: assert(stage.targets[i].position == stage.targets[i].home or not stage.targets[i].rooted)
		stage.transfer(0)
		assert(stage.progress.interact_story(stage.save.checkpoint) == OK)
	assert(story.completed(story.JOGO) and stage.megumi.totality_unlocked)
	stage.free()
	print("OK: Megumi clears Roppongi, Eishu and the trial against Jogo on Auto")

# Skill levels, both branches, class bonuses and attributes change Megumi's blows.
func check_megumi_builds() -> void:
	var rules := HuntSave.Progress.BUILDS
	var crit: float = rules.base["crit"]
	rules.base["crit"] = 0.0
	var stage := create_megumi_stage("megumi-builds.cfg")
	stage.progress.forest_complete = true
	stage.transfer(1)
	var farm := stage.megumi
	var progress := stage.progress
	var lessons := progress.lessons
	var mob = stage.targets[0]
	var other = stage.targets[1]
	var blow := func(base: int, slot: int, target = mob) -> int:
		target.reset()
		target.max_hp = 1000000
		target.hp = target.max_hp
		farm.strike_post(target, base, slot)
		return target.max_hp - target.hp
	farm.sync_player()
	var fist: int = blow.call(1000, 0)
	var bolt: int = blow.call(1000, 3)
	# Spirits hit common curses 30% harder.
	assert(is_equal_approx(bolt, roundi(stage.combat.outgoing(1000, 0.8, 1.3, mob, progress))))
	assert(fist == stage.combat.outgoing(1000, progress.class_stat("basic_curse", 0.0), 1.0, mob, progress))
	for rank in [2, 10]:
		lessons.levels["nue"] = rank
		assert(absi(blow.call(1000, 3) - roundi(bolt * (1.2 if rank == 2 else 2.0))) <= 1)
	lessons.levels["nue"] = 5
	assert(stage.combat.strength(3, 1) == "16" and stage.combat.strength(3, 10) == "32" and stage.combat.strength(4, 1) == "+30%")
	# Every use of a skill counts once. Bites count one by one.
	lessons.mastery.clear()
	for case in [[2, "toad"], [3, "nue"], [1, "divine_dogs"]]:
		farm._practised = false
		for i in 3: blow.call(10, case[0])
		assert(lessons.mastery.get(case[1], 0) == (3 if case[0] == 1 else 1))
	blow.call(10, 0)
	assert(lessons.mastery.size() == 3)
	# Branches open at level 5 and change the skill they belong to.
	for id in progress.BUILDS.branches.summoner:
		lessons.levels[id] = 5
		for choice in ["a", "b"]: assert(not String(progress.branch_options(id)[choice].note).is_empty())
	progress.skill_branches = {}
	var plain: int = blow.call(1000, 3)
	progress.skill_branches.assign({"nue": "b", "toad": "a", "energy_buff": "a"})
	farm.sync_player()
	assert(absi(blow.call(1000, 3) - roundi(plain * 1.6)) <= 1 and mob.slow_left > 0.0)
	farm.target = mob
	farm.aim = mob.position
	assert(farm.struck_by_lightning() == [mob])
	assert(farm.summons.toad_radius == 650.0 and farm.summons.bind_seconds == 2.0)
	farm.buff = 30.0
	var rank_bonus := lessons.power("energy_buff") / 100.0
	assert(absi(blow.call(1000, 2) - roundi(stage.combat.outgoing(1000, 0.8, 1.5 * 1.3 * (1.5 + rank_bonus), mob, progress))) <= 1)
	assert(absi(blow.call(1000, 0) - roundi(fist * (1.3 + rank_bonus))) <= 1)
	progress.skill_branches.assign({"nue": "a", "toad": "b", "energy_buff": "b", "divine_dogs": "a"})
	farm.sync_player()
	assert(farm.lightning_radius == 350.0 and is_equal_approx(farm.summons.bind_seconds, 2.8))
	assert(absi(blow.call(1000, 0) - roundi(fist * (1.5 + rank_bonus))) <= 1)
	farm.buff = 0.0
	# Hounds on two targets, then both on the locked one.
	for spirit in farm.spirits.slice(0, 2): spirit.hp = 10
	farm.black.prey = mob
	farm.white.prey = other
	var apart: int = blow.call(1000, 1)
	farm.white.prey = mob
	assert(absi(roundi(blow.call(1000, 1) * 1.25) - apart) <= 1)
	assert(farm.second_prey() != mob)
	progress.skill_branches["divine_dogs"] = "b"
	farm.sync_player()
	assert(farm.second_prey() == mob and absi(blow.call(1000, 1) - apart) <= 1)
	farm.black.prey = null
	farm.white.prey = null
	for spirit in farm.spirits: spirit.reset()
	# Agility speeds up the fists. Spirit shortens the waits.
	var punches := func() -> int:
		var count := 0
		for target in stage.targets.slice(1): target.hp = 0
		farm.fall()
		assert(not farm.flames.front.visible)
		farm.stand()
		farm.cooldowns.fill(0.0)
		for i in 600:
			mob.reset()
			mob.stun_left = 1.0
			stage.life = stage.max_life
			stage.hero.position = mob.position - Vector2(150, 0)
			farm.sync_player()
			var hp: int = mob.hp
			farm.cast(0)
			farm.advance_timers(1.0 / 60)
			farm.advance_attacks(1.0 / 60, false)
			if mob.hp < hp: count += 1
		return count
	var slow: int = punches.call()
	progress.allocated["agility"] = 80
	assert(float(punches.call()) / slow > 1.3)
	var wait := stage.combat.cooldown_duration(3, progress)
	progress.allocated["spirit"] = 80
	assert(stage.combat.cooldown_duration(3, progress) < wait)
	stage.free()
	rules.base["crit"] = crit
	print("OK: Megumi's skill levels, branches, class bonus and attributes reach the damage")

func remove_folder(path: String) -> void:
	for folder in DirAccess.get_directories_at(path): remove_folder(path + "/" + folder)
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

func check_combat_numbers() -> void:
	const Panel := preload("res://world/ui/inventory/campus_character_panel.gd")
	assert(Panel._number(38_000.0) == "38.000" and Panel._number(39_990.25) == "39.990,25")
	var label := CampusHUD.health_label(39_960_000, 40_000_000)
	assert(label == "39.960.000 / 40.000.000")
	assert(CampusHUD.health_label(1, 100_000) == "1 / 100.000")
	var widest := CampusHUD.health_label(88_888_888, 88_888_888)
	assert(CampusHUD.FONT.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 10 <= 238)
	var notice := preload("res://world/ui/campus_growth_notice.gd").new()
	notice.on_hit(Vector2.ZERO, true, 38_000, false)
	notice.on_hit(Vector2(100, 0), true, 114_000, true)
	assert(notice.hits[0].label == "38.000" and notice.hits[1].label == "114.000")
	assert(notice.hits[1].at.y - notice.hits[0].at.y >= notice.LINE_STEP - 0.001)
	notice.on_hit(Vector2(480, 0), true, 999, false)
	assert(notice.hits[2].label == "999" and notice.hits[2].at.y == notice.hits[1].at.y)
	print("OK: full boss HP fits the bar and adjacent large damage numbers stay readable")

# Compare the same opening combo at every level, without random procs or temporary buffs.
func check_basic_progression() -> void:
	const Combat := preload("res://world/combat/campus_combat.gd")
	var boss := HuntSave.Progress.Target.new()
	boss.boss = true
	var rules := HuntSave.Progress.BUILDS
	var guard: Dictionary = rules.enemy_stats.story_boss
	for profession: StringName in HuntSave.Progress.Classes.PROFILES:
		var progress := HuntSave.Progress.new(profession)
		var combat := Combat.new(HuntSave.Progress.Classes.profile(profession))
		var previous := 0
		for level in range(1, progress.GROWTH.MAX_LEVEL + 1):
			progress.level = level
			boss.level = level
			boss.guards = Vector2(guard.physical_guard, guard.curse_guard) * rules.rating(level)
			var total := 0
			for action in Hero.COMBO_LENGTH:
				var weight := progress.class_stat("basic_curse", 0.0)
				total += combat.outgoing(combat.profile.action_damage[action], weight, 1.0, boss, progress)
			assert(total > previous, "%s level %d" % [profession, level])
			if level == 1: assert(total >= 200 * Hero.COMBO_LENGTH and total < 1000 * Hero.COMBO_LENGTH)
			previous = total
	boss.free()
	print("OK: basic damage against an equal-level boss rises at all 80 levels for all three classes")

func check_exp_format() -> void:
	var format := preload("res://world/progression/exp_format.gd")
	for case in [[0.0, "0"], [31.25, "31,25"], [999.0, "999"], [1000.0, "1 nghìn"], [999949.0, "999,9 nghìn"],
			[999950.0, "1 triệu"], [7200000.0, "7,2 triệu"], [999950000.0, "1 tỷ"], [2860000000.0, "2,9 tỷ"], [49500000000.0, "49,5 tỷ"]]:
		assert(format.compact(case[0]) == case[1])
	print("OK: compact EXP numbers and rounding between units")

func check_exp_cap() -> void:
	var progress := HuntSave.Progress.new()
	progress.level = 79
	progress.exp = progress.exp_required - 1
	progress.exp_cents = 50
	var gains := []
	progress.experience_gained.connect(func(amount, levels): gains.append([amount, levels]))
	# Large 64-bit rewards must stop exactly at the cap.
	progress._gain_exp(9000000000)
	assert(progress.level == 80 and progress.exp == 0 and progress.exp_cents == 0 and progress.at_level_cap)
	assert(gains.size() == 1 and gains[0][1] == 1 and absf(gains[0][0] - 0.5) < 0.001)
	progress._gain_exp(1000)
	var boss := HuntSave.Progress.Target.new()
	boss.level = 80
	boss.hp = 0
	assert(not progress.record_damage(boss, boss.max_hp))
	assert(progress.exp == 0 and gains.size() == 1)
	boss.free()
	assert(progress._reward(500, 40, func(): return OK) == OK and progress.yen == 40 and progress.level == 80)
	var fresh := HuntSave.Progress.new()
	var total := 0
	for level in range(1, 80): total += fresh.GROWTH.required_exp(level)
	fresh._gain_exp(total - 1)
	assert(fresh.level == 79 and fresh.exp == fresh.exp_required - 1)
	assert(fresh.earned_points == 78 * 3)
	fresh._gain_exp(1)
	assert(fresh.level == 80 and fresh.earned_points == 237 and fresh.lessons.levels.is_empty())
	print("OK: 64-bit EXP, whole curve in one gain, level cap, points and Yen at the cap")

func write_exp_save(path: String, version: int, level: int, exp: int, cents: int, goal := -1) -> HuntSave:
	var base := HuntSave.new(path)
	base.progress.level = level
	base.progress.earned_points = (level - 1) * 3
	assert(base.progress.lessons.restore([], level, 0) and base.checkpoint() == OK)
	var file := ConfigFile.new()
	assert(file.load(path) == OK)
	file.set_value("campus_progress", "version", version)
	if version < HuntSave.BUILD_VERSION:
		file.set_value("campus_progress", "potential", {"earned": base.progress.earned_points, "allocated": {}})
	file.set_value("campus_progress", "exp", exp)
	file.set_value("campus_progress", "exp_cents", cents)
	if goal >= 0: file.set_value("campus_progress", "exp_required", goal)
	else: file.erase_section_key("campus_progress", "exp_required")
	assert(file.save(path) == OK)
	var loaded := HuntSave.new(path)
	DirAccess.remove_absolute(path)
	return loaded

func check_exp_migration() -> void:
	var path := test_dir + "/exp_v1.cfg"
	# Level, old EXP, hundredths, old goal and the EXP expected on the new scale.
	for case in [[7, 25, 0, 100, 1170000], [7, 0, 0, 100, 0], [11, 480, 0, 960, 4100000], [1, 0, 1, 100, 146]]:
		var save := write_exp_save(path, 1, case[0], case[1], case[2], case[3])
		assert(save.load_error == OK and save.progress.level == case[0] and save.progress.exp == case[4])
		assert(save.checkpoint() == OK)
		var again := HuntSave.new(path)
		assert(again.load_error == OK and again.progress.exp == case[4] and again.progress.exp_cents == save.progress.exp_cents)
		assert(again.progress.level == case[0] and again.progress.free_points == (case[0] - 1) * 3)
		DirAccess.remove_absolute(path)
	var flat := write_exp_save(path, 1, 7, 25, 0)
	assert(flat.load_error == OK and flat.progress.exp == 1170000)
	# A nearly full bar must not turn into a free level.
	var full := write_exp_save(path, 1, 79, 99, 99, 100)
	assert(full.load_error == OK and full.progress.level == 79 and full.progress.exp < full.progress.exp_required)
	assert(full.progress.exp == 4949505000)
	var capped := write_exp_save(path, 1, 80, 50, 0, 100)
	assert(capped.load_error == OK and capped.progress.exp == 0 and capped.progress.at_level_cap)
	assert(write_exp_save(path, 1, 7, 100, 0, 100).load_error == ERR_INVALID_DATA)
	assert(write_exp_save(path, 2, 7, 5000000, 0, 4680000).load_error == ERR_INVALID_DATA)
	assert(write_exp_save(path, HuntSave.VERSION + 1, 7, 0, 0, 100).load_error == ERR_INVALID_DATA)
	print("OK: old EXP converts by percent exactly once, near-full bars, cap and invalid versions")

func check_growth() -> void:
	var rules := HuntSave.Progress.GROWTH
	assert(rules.validation_error().is_empty() and rules.required_exp(1) == 1460000)
	assert(rules.required_exp(11) == 8200000 and rules.required_exp(79) == 4950000000)
	assert(rules.required_exp(0) == 0 and rules.required_exp(80) == 0)
	var bad = rules.duplicate()
	bad.exp_steps = PackedInt64Array([100,100])
	assert(not bad.validation_error().is_empty())
	bad = rules.duplicate()
	bad.points_per_level = 0
	assert(not bad.validation_error().is_empty())
	var progress := HuntSave.Progress.new()
	progress._gain_exp(5630016)
	assert(progress.level == 4 and progress.exp == 16 and progress.free_points == 9)
	print("OK: growth table validation, overflow and multiple levels")

	var stage := create_test_stage(test_dir + "/growth.cfg")
	progress = stage.progress
	stage.targets[0].take_hit(999)
	assert(progress.exp == 0)
	stage.transfer()
	var mob = stage.targets[0]
	mob.take_hit(mob.hp / 2)
	assert(progress.exp == 1500)
	mob.echo_timer = 0.01
	mob.echo_damage = mob.hp
	mob.tick(0.02,stage.hero.position.y)
	mob.take_hit(999)
	assert(progress.exp == 3000 and HuntSave.new(stage.save_path).progress.exp == 3000)
	assert(stage.encounters.tick_respawn(5.1,false))
	hit_for_max_hp(mob)
	assert(stage.remaining_spawns() == 12)
	# Before the training ends, kills in one zone are not kept for the other.
	stage.transfer(stage.FOREST_BOSS)
	assert(stage.remaining_spawns() == 13)
	hit_for_max_hp(stage.targets[0])
	assert(progress.exp == 38400 and stage.remaining_spawns() == 12)
	stage.transfer(stage.FOREST)
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	assert(progress.try_clear_forest(0) and not progress.try_clear_forest(0))
	stage.checkpoint()
	assert(stage.level == 2 and progress.exp == 38400 and progress.free_points == 3)
	assert(stage.hud.growth.levels == 1 and stage.max_life == 123)
	progress._gain_exp(1821725)
	stage.checkpoint()
	assert(progress.level == 3 and progress.exp == 125 and progress.free_points == 6)
	print("OK: dummy, half HP, echo kill, respawn, boss, quest and level-up notice")

	assert(stage.allocate_potential({"strength":1}) == ERR_UNAVAILABLE)
	var bag = stage.hud.bag
	var ui = bag.character.potential
	var p: Vector2 = bag.profile_origin()
	bag.toggle(bag.Filter.ALL,bag.View.CHARACTER)
	var panel = bag.character
	var stats: Dictionary = panel.stats(stage)
	assert(stats["Sinh lực"] == CampusHUD.health_label(stage.life, stage.max_life))
	assert(stats["Công thể thuật"] == "13,51" and stats["Sức mạnh"] == "0")
	var list_center: Vector2 = p + panel.LIST.get_center()
	click_at(stage, p + Vector2(200, 300), MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first_row == 0)
	for i in stats.size(): click_at(stage, list_center, MOUSE_BUTTON_WHEEL_DOWN)
	assert(panel.first_row == stats.size() - panel.VISIBLE_ROWS and panel.first_row > 0)
	click_at(stage, list_center, MOUSE_BUTTON_WHEEL_UP)
	assert(panel.first_row == stats.size() - panel.VISIBLE_ROWS - 1)
	click_at(stage,ui.tab(p,true).get_center())
	click_at(stage, list_center, MOUSE_BUTTON_WHEEL_DOWN)
	assert(ui.editing and panel.first_row == 0 and ui.pending.is_empty())
	print("OK: character stats, scroll bounds, tab reset and potential isolation")
	var attack: float = progress.stat("physical_attack")
	for invalid in [{"strength":-1},{"strength":4,"spirit":3},{"hack":1},{"agility":1.5},{}]:
		assert(stage.allocate_potential(invalid) == ERR_INVALID_PARAMETER)
	for i in 9:
		click_at(stage,ui.adjust_button(p,0,true).get_center())
	assert(ui.remaining(progress) == 0 and ui.pending.strength == 6 and progress.free_points == 6)
	click_at(stage,ui.adjust_button(p,0,false).get_center())
	assert(ui.pending.strength == 5)
	click_at(stage,ui.action(p,false).get_center())
	assert(ui.pending.is_empty() and is_equal_approx(progress.stat("physical_attack"), attack))
	for i in 4:
		click_at(stage,ui.adjust_button(p,i,true).get_center())
	assert(ui.remaining(progress) == 2 and progress.allocated.is_empty())
	await process_frame
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,ui.action(p,true).get_center())
	assert(progress.allocated.is_empty() and ui.pending.size() == 4 and stage.max_life == 136)
	stage.save.load_error = OK
	click_at(stage,ui.action(p,true).get_center())
	click_at(stage,ui.action(p,true).get_center())
	assert(progress.free_points == 2 and ui.pending.is_empty())
	assert(is_equal_approx(progress.stat("physical_attack"), attack * 1.01) and progress.max_energy == 103)
	assert(stage.max_life == 138 and stage.life == 136 and is_equal_approx(progress.stat("move_speed"), 0.001))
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
	# The point in agility still grants crit even with zero base crit. Test a normal hit.
	stage.combat.rng.seed = 42
	stage.hero.cast(0)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(dummy.hp == dummy.max_hp - 14)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.load_error == OK and restored.progress.allocated == progress.allocated)
	assert(restored.progress.free_points == 2 and restored.progress.exp == 125)
	var file := ConfigFile.new()
	assert(file.load(stage.save_path) == OK)
	# A lower threshold on reload carries EXP forward, preserving prior allocations.
	file.set_value("campus_progress","exp_required", 4000000)
	file.set_value("campus_progress","exp", 2310013)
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
	hero.position = stage.training_post_position - Vector2(hero.STRIKE_GAP, 0)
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
		if slot == COMBAT_PROFILE.BOOST_SLOT:
			assert(hero.buff > 0 and hero.cooldown(slot) == 60.0)
			hero.pose(hero.buff, 0, false)
			assert(hero.buff == 0 and hero.cooldown(slot) == 60.0)
		hero.pose(hero.cooldown(slot) - 0.01, 0, false)
		stage.energy = 100
		stage.cast(slot)
		assert(hero.action == -1 and stage.energy == 100)
		hero.pose(hero.cooldown(slot), 0, false)
		stage.cast(slot)
		assert(hero.action == slot + 2)
	# A skip proc cannot bypass recovery. Critical hits still help the other skills.
	var progress := stage.progress
	progress.allocated["spirit"] = 120
	progress.allocated["agility"] = 80
	progress.lessons.levels["energy_buff"] = 10
	assert(progress.stat("skip_cooldown") > 0.0)
	var roll := stage.combat.rng.state
	assert(stage.combat.begin_cooldown(4, progress) == 50.0 and stage.combat.rng.state == roll)
	hero.pose(0.3, 0, false)
	hero.cooldowns[1] = 5.0
	stage.combat.reduce_cooldowns(hero.cooldowns, [1, 4], progress, hero.buff > 0)
	assert(hero.cooldown(1) == 4.5 and hero.cooldown(4) == 60.0)
	hero.pose(hero.buff + 0.25, 0, false)
	assert(hero.buff == 0.0 and hero.cooldown(4) == 59.75)
	stage.free()
	print("OK: repeated skills blocked during cast and recovery")

const EnergyAura := preload("res://characters/figure/energy_aura.gd")

func check_aura_clock(flames: EnergyAura, rim: ShaderMaterial, age: float) -> void:
	for layer: ShaderMaterial in [flames.flow, flames.wrap, rim]:
		assert(is_equal_approx(layer.get_shader_parameter("seconds"), 1.5 * age))

func check_aura_layers(flames: EnergyAura, id: StringName, style: int) -> void:
	var front := flames.front
	assert(flames.material == flames.flow and front.material == flames.wrap)
	assert(flames.flow.shader == flames.wrap.shader and flames.flow != flames.wrap)
	assert(not flames.flow.get_shader_parameter("foreground") and flames.wrap.get_shader_parameter("foreground"))
	assert(flames.hframes == 4 and flames.vframes == 2 and front.texture == flames.texture)
	var cell := flames.texture.get_size() / Vector2(flames.hframes, flames.vframes)
	assert(front.region_enabled and front.region_rect == Rect2(0, cell.y * 0.5, cell.x, cell.y * 0.5))
	var palette: Array = EnergyAura.PALETTES[id]
	assert(flames.edge == palette[0] and flames.light == palette[1])
	for layer: ShaderMaterial in [flames.flow, flames.wrap]:
		assert(layer.get_shader_parameter("style_id") == style, "Wrong aura for " + id)
		assert(layer.get_shader_parameter("edge") == palette[0] and layer.get_shader_parameter("light_color") == palette[1])

func check_aura_palette() -> void:
	const Classes := HuntSave.Progress.Classes
	const ORDER := [Classes.YUJI, Classes.MEGUMI, Classes.NOBARA]
	for style in ORDER.size():
		var id: StringName = ORDER[style]
		var stage := create_test_stage(test_dir + "/" + id + "_aura.cfg", id)
		var hero := stage.hero
		var farm := stage.megumi
		assert((farm != null) == (id == Classes.MEGUMI))
		var flames: EnergyAura = farm.flames if farm else hero.flames
		var actor: Sprite2D = farm.actor if farm else stage.get_node("Sprite")
		var rim: ShaderMaterial = farm.aura if farm else stage.energy_cloak
		var duration := COMBAT_PROFILE.BOOST_SECONDS
		assert(not flames.visible and not flames.front.is_visible_in_tree())
		check_aura_layers(flames, id, style)
		if farm:
			# Megumi's sweep follows the actor into the same depth layer during a seal.
			assert(flames.front.get_parent() == farm and flames.front.z_index == actor.z_index)
			assert(flames.get_index() < actor.get_index() and flames.front.get_index() == actor.get_index() + 1)
		else:
			var body: Node = hero.class_fighter.get_parent() if hero.class_fighter else hero.rig
			assert(flames.get_index() < body.get_index() and flames.front.get_parent() == flames and flames.front.z_index > 0)
		var tint := flames.light
		match id:
			Classes.YUJI: assert(tint.b > tint.g and tint.g > tint.r)
			Classes.MEGUMI: assert(tint.g > tint.b and tint.b > tint.r)
			Classes.NOBARA: assert(tint.r > 0.9 and tint.b > tint.g)
		for left: float in [duration, duration - 2.0, 0.18, 0.0]:
			if farm:
				farm.buff = left
				farm.update_actor()
			else:
				hero.buff = left
				stage.layout()
			if left == 0.0:
				assert(not flames.visible and not flames.front.is_visible_in_tree() and actor.material == null)
				continue
			assert(flames.visible and flames.front.is_visible_in_tree() and actor.material == rim)
			assert(flames.front.global_transform.is_equal_approx(flames.global_transform))
			check_aura_clock(flames, rim, duration - left)
			var fade := 0.5 if left == 0.18 else 1.0
			assert(is_equal_approx(flames.self_modulate.a, fade) and is_equal_approx(flames.front.self_modulate.a, fade))
			assert(rim.get_shader_parameter("rim_base").is_equal_approx(Color(flames.edge, fade)))
			assert(rim.get_shader_parameter("rim_light") == flames.light.lerp(Color.WHITE, 0.32))
		stage.free()
	print("OK: three skill 4 aura styles, palettes, layers, clocks, rim, fade and expiry")


func check_energy_cloak() -> void:
	var stage := create_test_stage(test_dir + "/cloak.cfg")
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
	check_aura_clock(hero.flames, cloak, hero.buff_seconds - hero.buff)
	assert(cloak.get_shader_parameter("burst") > 0.0)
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
			hero.pose(hero.impact_time() / hero.attack_speed,0,false)
			stage.layout()
			assert(hero.action == action and cloak.get_shader_parameter("punching"))
			var tip: Vector2 = cloak.get_shader_parameter("knuckles")
			assert(tip.is_equal_approx(hero.rig.mark(0)-sprite.global_position))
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
		stage.advance(1.0/60)
		if stage.map_index == area and not stage.transition.visible: break
	assert(stage.map_index == area and not stage.transition.visible)

# Call with the hero already walking to the forest gate.
func check_gate_transition(stage) -> void:
	assert(not stage.transition.visible)
	for i in 120:
		stage.advance(1.0/60)
		if stage.transition.visible: break
	assert(stage.transition.visible)
	var hud = stage.hud
	var destination: Vector2 = stage.destination
	# Exclude Escape, which quits the game when nothing blocks it.
	for code in [KEY_I, KEY_M, KEY_Q, KEY_1, KEY_SPACE]: press_in_scene(stage, code)
	for point in [hud.auto_center(), hud.skill_center(1), hud.minimap().get_center(), hud.size_ui() * 0.5]:
		click_at(stage, point)
	assert(stage.transition.visible and stage.destination == destination)
	var arrival: Vector2 = stage.zones[1].gates[0].arrival
	key(KEY_D, true)
	for i in 50:
		stage.advance(1.0/60)
		if not stage.transition.visible: break
		assert(stage.map_index == 0 or stage.hero.position == arrival)
	key(KEY_D, false)
	assert(not stage.transition.visible and stage.map_index == 1)
	assert(stage.targets.size() == 36 and stage.live_targets().size() == 36)
	assert(not stage.get_node("Gojo").visible and stage.portals.all(func(portal) -> bool: return portal.visible))
	assert(stage.portals.map(func(portal) -> Vector2: return portal.position) == stage.zones[1].gates.map(func(exit) -> Vector2: return exit.at))
	# Neither blocked input nor the arrival gate may trigger anything afterwards.
	for i in 30: stage.advance(1.0/60)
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
	# Empty rows must be clear of Shoko. A square headless viewport puts her under the social tab.
	var old_size := root.size
	root.size = Vector2i(1920, 1080)
	_check_shrine_at_1080p()
	root.size = old_size

func _check_shrine_at_1080p() -> void:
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
	for area in [stage.FOREST, stage.FOREST_BOSS]:
		stage.transfer(area)
		hit_for_max_hp(stage.targets[0])
		assert(q.counts[q.SIDE.id] == 0 and q.counts[q.MAIN.id] == 0)
	stage.transfer(0)
	stage.hero.position = stage.GOJO + Vector2(155,0)
	atlas.open_map(true)
	click_at(stage,atlas.position+atlas.link(stage.SHRINE).get_center())
	assert(not stage.dialogue and stage.destination == stage.zone.gate and stage.route_target == stage.SHRINE)
	wait_for_area(stage, stage.SHRINE, 900)
	assert(stage.map_index == stage.SHRINE and not stage.get_node("Gojo").visible)
	var boss = stage.targets.back()
	assert(boss.boss and boss.boss_name == q.MAIN.title)
	click_at(stage, panel.LIST.position + Vector2(120, panel.ROW_HEIGHT / 2))
	assert(stage.destination == boss.position - Vector2(130,0))
	hit_for_max_hp(stage.targets[0])
	var saved := HuntSave.new(stage.save_path)
	assert(saved.load_error == OK and saved.progress.quests.counts[q.SIDE.id] == 1)
	print("OK: old save, Gojo, Maki, world route, forest exclusion and partial shrine save")
	for i in range(1,q.SIDE.goal):
		hit_for_max_hp(stage.targets[i])
	assert(q.ready(q.SIDE) and not q.ready(q.MAIN))
	hit_for_max_hp(boss)
	assert(q.ready(q.MAIN))
	stage.encounters.tick_respawn(12.1,false)
	assert(boss.hp == boss.max_hp)
	hit_for_max_hp(boss)
	assert(q.counts[q.MAIN.id] == q.MAIN.goal)
	stage.transfer()
	assert(stage.map_index == 1 and stage.hero.position == stage.zone.gate_to(stage.SHRINE).arrival)
	stage.walk_to_zone(0)
	wait_for_area(stage, 0, 440)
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
		stage.advance(1.0/60)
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
	var invalid_wave = load("res://world/zones/eishu/encounter.tres").duplicate(true)
	invalid_wave.spawns.reverse()
	assert(not invalid_wave.validation_error().is_empty())
	var invalid_rules = load("res://world/zones/eishu/finger_bearer/finger_bearer.tres").duplicate()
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
	assert(stage.map_index == 0 and stage.destination == stage.zone.gate and stage.route_target == s.ROPPONGI)
	wait_for_area(stage, s.ROPPONGI, 2700)
	assert(not stage.progress.forest_complete)
	assert(s.step == s.Step.SEARCH and not stage.targets.back().hp and stage.live_targets().size() == 3)
	assert(not stage.get_node("Gojo").visible and not stage.get_node("Maki").visible)
	hud.shop.toggle()
	hit_for_max_hp(stage.targets[0])
	assert(s.step == s.Step.BOSS and stage.targets.back().hp > 0)
	assert(stage.director.scene == stage.director.Scene.ENCOUNTER)
	click_at(stage,stage.director.button(hud).get_center())
	assert(stage.director.scene == stage.director.Scene.NONE and stage.shop_open)
	press_in_scene(stage, KEY_ESCAPE)
	var restored := HuntSave.new(stage.save_path)
	assert(restored.load_error == OK and restored.progress.story.step == s.Step.BOSS)
	stage.transfer(0)
	stage.transfer(s.ROPPONGI)
	assert(stage.live_targets().size() == 1 and stage.targets.back().boss)
	hit_for_max_hp(stage.targets.back())
	assert(s.step == s.Step.REPORT and stage.director.scene == stage.director.Scene.RESCUE)
	for i in 2: click_at(stage,stage.director.button(hud).get_center())
	assert(stage.director.scene == stage.director.Scene.NONE)
	stage.transfer(0)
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
	assert(stage.map_index == 0 and stage.destination == stage.zone.gate and stage.route_target == s.EISHU)
	wait_for_area(stage, s.EISHU, 2700)
	hit_for_max_hp(stage.targets[0])
	stage.director.proceed()
	var boss = stage.targets.back()
	assert(boss.special != null and boss.boss_name == "Finger Bearer")
	check_special_skills(boss)
	check_target_bolt(boss)
	boss.reset()
	hit_for_max_hp(boss)
	assert(boss.hp == 1 and s.step == s.Step.BOSS)
	boss.pursue(0.1)
	assert(boss.special.held == 0)
	stage.safe_time = 0
	stage.hero.position = boss.position - Vector2(190,0)
	stage.hud.bag.toggle()
	stage.advance(0.1)
	assert(boss.special.held > 0)
	stage.hud.bag.toggle()
	stage.life = stage.max_life
	stage.economy.rng.seed = 42
	stage.progress.inventory[Economy.HP] = 1
	stage.toggle_auto()
	for i in 1900:
		if stage.life <= 60 and stage.progress.inventory.has(Economy.HP):
			stage.use_potion(Economy.HP)
		stage.advance(1.0/60)
		if stage.revival.waiting or s.step == s.Step.REPORT: break
	print("Eishu: time ",boss.special.held," hp ",stage.life," step ",s.step)
	assert(not stage.revival.waiting and s.step == s.Step.REPORT and boss.hp == 0)
	for i in 2: stage.director.proceed()
	stage.transfer(0)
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
	wait_for_area(stage, s.EISHU, 2700)
	assert(stage.director.passing and not stage.director.replay and stage.targets.is_empty())
	assert(hud.quest_panel.click(hud, hud.quest_panel.LIST.end - Vector2(70, 18)))
	assert(stage.director.replay and not stage.director.passing and not stage.targets.is_empty())
	hit_for_max_hp(stage.targets[0])
	assert(stage.targets.back().hp > 0 and s.step == s.Step.OFFER)
	stage.transfer(0)
	hud.atlas.open_map(true)
	click_at(stage,hud.atlas.position+hud.atlas.link(s.ROPPONGI).get_center())
	wait_for_area(stage, s.ROPPONGI, 2700)
	assert(stage.director.passing and stage.targets.is_empty() and not hud.atlas.visible)
	assert(hud.quest_panel.click(hud, hud.quest_panel.LIST.end - Vector2(70, 18)))
	assert(stage.director.replay)
	hit_for_max_hp(stage.targets[0])
	assert(stage.targets.back().hp > 0)
	hit_for_max_hp(stage.targets.back())
	assert(s.step == s.Step.OFFER and s.current.area == s.JOGO and stage.director.scene == stage.director.Scene.NONE)
	stage.transfer(0)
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
	print("OK: Eishu survival during browsing, solo auto combat, chapter replay guard and legacy migration")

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

func check_target_bolt(boss) -> void:
	var start := Vector2(-182, 0)
	for fps in [30, 60, 120]:
		var reach: float = boss.special.FAN_RANGE
		var width: float = boss.special.FAN_WIDTH
		# Aim follows the first spot until the release. The second spot is taken in flight.
		for case in [[start, start, true], [Vector2(0, 336), Vector2(0, 336), true], [Vector2(182, 0), Vector2(182, 0), true],
				[start, start + Vector2(0, width - 1), true], [start, start + Vector2(0, width + 1), false],
				[start, Vector2(182, 0), false], [Vector2(-reach + 1, 0), Vector2(-reach + 1, 0), true],
				[Vector2(-reach - 1, 0), Vector2(-reach - 1, 0), false]]:
			for vanished in [false, true]:
				boss.reset()
				var skills = boss.special
				skills.skill = skills.Skill.BOLT
				skills.cooldown = 0.0
				assert(skills.advance(0.001, start, boss, false) == 0 and not skills.active)
				assert(skills.advance(0.001, start, boss) == 0 and skills.active)
				var hits := []
				while skills.active:
					var released: bool = skills.elapsed >= skills.charge()
					var gap: Vector2 = case[1] if released else case[0]
					var damage: int = skills.advance(1.0 / fps, gap, boss, not (released and vanished))
					if damage > 0:
						hits.append(damage)
						assert(not skills.active)
					assert(skills.bolt_target.is_equal_approx(case[0].limit_length(reach)))
				assert(hits == ([skills.RULES.fan_damage] if case[2] and not vanished else []))
				assert(skills.skill == skills.Skill.FAN and skills.cooldown > 0)
	boss.reset()
	print("OK: bolt aim locks on release, sidestep, range edge, vanish and one hit at 30/60/120 Hz")

func check_jogo_attacks(stage) -> void:
	var actor = stage.targets.back()
	var origin: Vector2 = actor.position
	var target := origin-Vector2(500,0)
	for fps in [30,60,120]:
		for skill in ["jet","flock","rock"]:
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
	print("OK: Jogo area attacks, 18 hit/dodge cases at 30/60/120 Hz")

func check_jogo_locks(stage) -> void:
	var actor = stage.targets.back()
	var from: Vector2 = actor.position
	var start := Vector2(-0.5, 0)
	for fps in [30, 60, 120]:
		for skill in ["claw", "bug"]:
			var sim = stage.Trial.new()
			var reach: Vector2 = sim.CLAW_REACH if skill == "claw" else sim.BUG_REACH
			var impact: Vector2 = sim.BUG_IMPACT / reach
			# Spots before and after the release in units of reach, and whether it lands.
			var cases := [[Vector2(-0.5, 0), Vector2(-0.5, 0), true], [Vector2(0.5, 0), Vector2(0.5, 0), true],
				[Vector2(0, 0.99), Vector2(0, 0.99), true], [Vector2(-1.01, 0), Vector2(-1.01, 0), false],
				[Vector2(0, 1.01), Vector2(0, 1.01), false]]
			# The claw lands at once. The insect has to fly to the locked spot.
			if skill == "bug":
				cases.append_array([[start, start + impact * Vector2(0.98, 0), true],
					[start, start + impact * Vector2(1.02, 0), false], [start, Vector2(0.5, 0), false]])
			for case in cases:
				for vanished in [false, true]:
					sim.casts.clear()
					sim.cast(actor, skill, from, from + start * reach, 0.7, 0.3)
					var attack: Dictionary = sim.casts[0]
					var hits := []
					for tick in roundi(1.1 * fps) + 1:
						attack.age = float(tick) / fps
						var unit: Vector2 = case[1] if attack.fired else (case[0] if attack.age > 0.35 else start)
						var can_target: bool = not (vanished and attack.age > 0.35)
						var damage: int = sim.strike(attack, from + unit * reach, can_target)
						if damage > 0:
							hits.append(damage)
							assert(attack.age >= attack.wind + (attack.life if skill == "bug" else 0.0))
						if attack.fired and not vanished:
							assert(attack.b.distance_to(from + case[0].limit_length() * reach) < 0.1)
					assert(hits == ([14] if case[2] and not vanished else []))
	print("OK: Jogo claw and insect aim locks on release, sidestep, range edge, vanish and one hit at 30/60/120 Hz")

# Every boss phase must mix a targeted cast with at least one area cast.
func check_jogo_pattern(stage) -> void:
	for domain in [0.0, 1.0]:
		var sim = stage.Trial.new()
		sim.phase = sim.Phase.BOSS
		sim.domain = domain
		var used := {}
		for i in 6:
			sim.casts.clear()
			sim.attack_pattern(stage)
			assert(not sim.casts.is_empty())
			used[sim.casts[0].name] = sim.casts.size()
		assert(used == ({"rock": 3, "bug": 1} if domain else {"jet": 1, "flock": 3, "bug": 1}))
	print("OK: Jogo alternates targeted and area casts in both phases")

# One level below the S05 gate, with the unenhanced set available from the shop.
func equip_for_jogo(stage: CampusGame) -> void:
	var p := stage.progress
	p.level = 19
	p.earned_points = (p.level - 1) * p.GROWTH.points_per_level
	p.allocated.assign(p.BUILDS.suggested_points(String(stage.class_id), "farm", p.earned_points, {}))
	for id in Economy.ShopSets.stock(stage.class_id, 10):
		var item: Dictionary = Economy.ShopSets.pieces[id]
		var piece := p.gear.grant(id, item.band, item.lines)
		assert(not piece.is_empty() and p.gear.required_level(piece) <= p.level)
		p.gear.equipped[item.slot] = piece
	assert(p.gear.equipped.size() == 6)
	stage.max_life = p.max_life
	stage.life = stage.max_life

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
	assert(stage.map_index == 0 and stage.destination == stage.zone.gate and stage.route_target == s.JOGO)
	wait_for_area(stage, s.JOGO, 2700)
	assert(stage.hero.position==Vector2(590,1050))
	assert(stage.get_node("Interface/HUD")==hud and stage.live_targets().keys()==[0,1])
	assert(stage.trial.phase==phases.ROAD and stage.director.scene==stage.director.Scene.NONE)
	hit_for_max_hp(stage.targets[0])
	stage.walk_to_zone(stage.DETENTION_WING)
	wait_for_area(stage, stage.DETENTION_WING, 180)
	assert(s.step == s.Step.SEARCH and not stage.trial_layers[0].visible)
	stage.walk_to_zone(s.JOGO)
	wait_for_area(stage, s.JOGO, 180)
	assert(stage.trial.phase == phases.ROAD and stage.live_targets().keys() == [0, 1])
	assert(stage.constrain(Vector2.ZERO)==stage.YARD.position and stage.constrain(stage.MAP_SIZE)==Vector2(3324,1550))
	assert(stage.zones[0].background.get_size()==stage.zones[s.JOGO].background.get_size() and stage.TrialFX.DOMAIN.get_size()==stage.zones[0].background.get_size())
	var yen: int=stage.progress.yen
	var xp: int=stage.progress.exp
	var stock: Dictionary=stage.progress.inventory.duplicate(true)
	check_jogo_attacks(stage)
	check_jogo_locks(stage)
	stage.layout()
	stage.cycle_target()
	assert(stage.selected_target==0)
	stage.stop_auto(true)
	stage.safe_time=0
	stage.trial.cooldown=0
	stage.advance(0.1)
	assert(stage.trial.casts[0].name=="claw")
	var age: float=stage.trial.casts[0].age
	hud.atlas.open_map(true)
	assert(hud.atlas.link(s.JOGO).end.y<=584 and hud.atlas.link(2).end.y<=584)
	stage.advance(0.1)
	assert(stage.trial.casts[0].age > age)
	hud.atlas.hide()
	hit_for_max_hp(stage.targets[0])
	assert(stage.trial.casts.is_empty() and stage.live_targets().keys()==[1])
	hit_for_max_hp(stage.targets[1])
	assert(stage.trial.phase==phases.SEALS and stage.live_targets().keys()==[2,3])
	hit_for_max_hp(stage.targets[2])
	assert(stage.targets.back().hp==0)
	hit_for_max_hp(stage.targets[3])
	assert(stage.trial.phase==phases.BOSS and stage.live_targets().keys()==[4])
	check_jogo_pattern(stage)
	var boss = stage.targets.back()
	stage.hero.position = boss.position-Vector2(545,0)
	stage.trial.cooldown=0
	stage.advance(1.0/60)
	assert(stage.trial.casts[0].name=="jet")
	var aim: Vector2=stage.trial.casts[0].b
	stage.hero.position.y-=165
	for i in 105:
		stage.advance(1.0/60)
		if not stage.trial.casts.is_empty(): assert(stage.trial.casts[0].b==aim)
		if i%15==0: await process_frame
	assert(stage.life==stage.max_life)
	hit_for_max_hp(boss)
	assert(boss.hp==1)
	for i in 156:
		stage.advance(1.0/60)
		if i%15==0: await process_frame
	assert(stage.trial.domain==1.0 and stage.trial.phase==phases.BOSS)
	assert(stage.get_node("Ground").material == null)
	for i in 111:
		stage.advance(1.0/60)
		await process_frame
	assert(stage.life<stage.max_life and stage.trial.domain==1.0)
	stage.life=1
	for i in 240:
		stage.advance(1.0/60)
		if stage.revival.waiting: break
	assert(stage.revival.waiting)
	await process_frame
	stage.revival.choose(stage,true)
	assert(not stage.revival.waiting and stage.trial.domain==0 and stage.trial.casts.is_empty())
	assert(stage.get_node("Ground").material == stage.ground_grade)
	assert(stage.ground_grade.get_shader_parameter("floor_light") == stage.zone.floor_light)
	assert(stage.trial.phase==phases.ROAD and stage.live_targets().keys()==[0,1])
	assert(stage.progress.inventory==stock and stage.life==stage.max_life and stage.loot.piles.is_empty())
	assert(stage.progress.exp == xp and stage.progress.yen == yen)
	print("OK: Jogo migration, gates, live telegraphs with map open, domain and free retry")
	equip_for_jogo(stage)
	stage.toggle_auto()
	for i in 3600:
		stage.advance(1.0/60)
		if i%30==0: await process_frame
		if stage.revival.waiting or s.step==s.Step.REPORT: break
	print("Jogo Auto: ",stage.trial.phase," HP ",stage.life," targets ",stage.live_targets())
	assert(s.step==s.Step.REPORT and stage.trial.phase==phases.FINISHED and not stage.auto_enabled)
	# Two level 20 mobs (+5%) and a level 25 boss (+30%). The two vents award nothing.
	assert(stage.progress.current_exp == xp + 2 * 15_120 + 113_100)
	assert(stage.progress.yen == yen and stage.progress.inventory == stock)
	assert(HuntSave.new(stage.save_path).progress.story.step==s.Step.REPORT)
	stage.transfer(0)
	assert(stage.map_index==0 and stage.trial.domain==0 and not stage.trial_layers[0].visible)
	assert(stage.ground_grade.get_shader_parameter("floor_light") == Vector4.ZERO)
	assert(stage.progress.interact_story(fail)==ERR_CANT_CREATE and s.step==s.Step.REPORT and stage.progress.yen==yen)
	stage.hero.position=stage.GOJO+Vector2(150,0)
	stage.talk()
	click_at(stage,hud.choice().get_center())
	# The next chapter waits in Kawasaki, and Gojo keeps offering the rematch.
	var pay: int = s.chapters[2].yen
	assert(s.completed(s.JOGO) and s.current.id=="s05" and s.step==s.Step.OFFER and stage.progress.yen==yen+pay)
	assert(stage.level<20 and stage.progress.interact_story(stage.save.checkpoint)==ERR_UNAVAILABLE)
	assert(HuntSave.new(stage.save_path).progress.story.current.id=="s05")
	stage.talk()
	click_at(stage,hud.choice().get_center())
	wait_for_area(stage, s.JOGO, 2700)
	assert(stage.director.replay)
	stage.revival.begin(stage)
	stage.revival.choose(stage, true)
	assert(stage.director.replay and stage.live_targets().keys() == [0, 1])
	for i in 4: hit_for_max_hp(stage.targets[i])
	stage.trial.domain=1.0
	stage.trial.attack_pattern(stage)
	assert(stage.trial.casts.size()==3)
	stage.transfer(0)
	assert(stage.trial.casts.is_empty() and stage.trial.events.is_empty() and stage.trial.domain==0)
	assert(stage.get_node("Ground").material==stage.ground_grade)
	hud.atlas.open_map(true)
	click_at(stage,hud.atlas.position+hud.atlas.link(s.JOGO).get_center())
	wait_for_area(stage, s.JOGO, 2700)
	assert(stage.director.passing and stage.targets.is_empty() and stage.trial.time == 0)
	assert(hud.quest_panel.click(hud, hud.quest_panel.LIST.end - Vector2(70, 18)))
	assert(stage.director.replay)
	for target in stage.targets: hit_for_max_hp(target)
	stage.trial.domain=1.0
	boss.take_hit(1)
	assert(s.current.id=="s05" and s.step==s.Step.OFFER and stage.progress.yen==yen+pay)
	stage.transfer(0)
	DirAccess.remove_absolute(stage.save_path)
	stage.free()
	print("OK: S04 Auto, reward rollback, save, replay and return to campus")

func check_ground_collision() -> void:
	const Ground := preload("res://world/movement/ground_collision.gd")
	var scale := CampusGame.PROJECT
	var area := CampusGame.YARD
	var solver := Ground.new(scale,area)
	var npc := CampusGame.GOJO
	solver.fixed.append(npc)
	var start := npc-Vector2(280,0)
	var end := npc+Vector2(280,0)
	var hit := solver.move(start,end,true)
	assert(absf(hit.x-(npc.x-Ground.NPC)) < 0.1)
	assert(solver.move(start,end,false).is_equal_approx(end))
	var slide := solver.move(start+Vector2(0,30),end+Vector2(0,30),true)
	assert(slide.y > npc.y+30 and ((slide-npc)/scale).length() >= Ground.NPC)
	var dummy := preload("res://world/zones/campus/training_post.gd").new()
	dummy.position = Vector2(1200,1450)
	solver.bodies.append(dummy)
	for fps in [30,60,120]:
		for obstacle in [npc,dummy.position]:
			var radius := Ground.NPC if obstacle == npc else Ground.POST
			var at: Vector2 = obstacle-Vector2(260,0)
			var goal: Vector2 = obstacle+Vector2(260,0)
			for tick in fps*3:
				var next := solver.move(at,at.move_toward(goal,450.0/fps),true,goal)
				assert(((next-obstacle)/scale).length() >= radius-0.01)
				at = next
				if at.is_equal_approx(goal):
					break
			assert(at.is_equal_approx(goal))
	var foot := dummy.position
	assert(solver.move(foot-Vector2(0,240),foot+Vector2(0,240),true).y < foot.y-Ground.POST*scale.y+0.1)
	dummy.hp = 0
	assert(solver.move(foot-Vector2(300,0),foot+Vector2(300,0),true).x == foot.x+300)
	dummy.free()
	# Two touching bodies hold back a plain slide. The way around keeps clear of both.
	var pair: Array = []
	for side in [-1, 1]:
		var post := preload("res://world/zones/campus/training_post.gd").new()
		post.position = Vector2(1600, 1100) + Vector2(0, 60 * side) * scale
		pair.append(post)
	solver.bodies = pair
	var origin := Vector2(1600, 1100) - Vector2(Ground.POST, 0)
	var goal := Vector2(1900, 1100)
	var everywhere := func(_point: Vector2) -> bool: return true
	var path: Array[Vector2] = solver.find_detour(origin, goal, true, everywhere)
	assert(path.size() >= 3 and path.back() == goal)
	var stop := origin
	for corner in path:
		for post in pair:
			var near := Geometry2D.get_closest_point_to_segment(post.position / scale, stop / scale, corner / scale)
			assert(near.distance_to(post.position / scale) >= Ground.POST - 0.1)
		stop = corner
	# Only the side that can be walked on is used.
	path = solver.find_detour(origin, goal, true, func(point: Vector2) -> bool: return point.y < 1110)
	assert(not path.is_empty() and path.all(func(point: Vector2) -> bool: return point.y < 1110))
	assert(solver.find_detour(origin, goal, true, func(_point: Vector2) -> bool: return false).is_empty())
	assert(solver.find_detour(origin, origin - Vector2(300, 0), true, everywhere).is_empty())
	# A closed ring has no way out.
	for i in 6:
		var post := preload("res://world/zones/campus/training_post.gd").new()
		post.position = origin + Vector2.from_angle(i * TAU / 6) * (Ground.POST + 2) * scale
		pair.append(post)
	solver.bodies = pair.slice(2)
	assert(solver.find_detour(origin, goal, true, everywhere).is_empty())
	for post in pair: post.free()
	var pulled := Ground.stop_before(start,end,npc,scale,Ground.MOB)
	assert(absf(pulled.x-(npc.x-Ground.MOB)) < 0.1)
	assert(Ground.stop_before(pulled,start,npc,scale,Ground.MOB) == start)
	print("OK: ground collision, swept steps, sliding, detours, closed rings and forced movement at 30/60/120 FPS")

func check_megumi_motion() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	var skin := yard.pose
	var rig := skin.fighter
	var sheet := skin.SHEET
	assert(sheet.validation_error(sheet.boxes.keys()).is_empty())
	assert(sheet.boxes.size() == 52 and skin.HEAD.get_width() >= 400)
	var head_size := Vector2(sheet.boxes[&"run_head"].size) * float(rig.moves.of("run").head_size)
	for name: String in rig.moves.rows:
		var data := rig.moves.of(name)
		var ratio := Vector2(sheet.boxes[data.art.head].size) * float(data.head_size) / head_size
		assert(absf(ratio.x - 1.0) < 0.06 and absf(ratio.y - 1.0) < 0.06)
		for leg in 2:
			var length: float = data.hip[leg].distance_to(data.knee[leg]) + data.knee[leg].distance_to(data.ankle[leg])
			assert(absf(length * data.leg[leg] * data.scale - 472.0) < 4.0)
	for side: float in [-1.0, 1.0]:
		# Measure both directions from the same point in the breathing cycle.
		yard.elapsed = 0.0
		yard.reset_yard()
		yard.player = yard.posts[0].position - Vector2(160 * side, 0)
		yard.select_post(0)
		yard.facing = side
		yard.update_actor()
		assert(yard.actor.flip_h == (side < 0) and rig.look == "stand")
		var feet := rig.skin().feet.duplicate()
		var hips := rig.pose.hips
		var amplitude: float = rig.Stand.BENDS.megumi.x
		# A beat spans 40.5 frames at 60 Hz. Round each boundary separately to avoid drift.
		var cycle: float = rig.Stand.CYCLE
		assert(is_equal_approx(cycle, 1.35))
		var beat_ticks := cycle * 60.0 / 2.0
		for beat in 4:
			var peak := 0.0
			var previous := 0.0
			var rises := 0
			for tick in range(roundi(beat * beat_ticks) + 1, roundi((beat + 1) * beat_ticks) + 1):
				skin.sample(1.0 / 60, tick / 60.0, Vector2.ZERO, side, -1, 0)
				for leg in 2: assert(rig.skin().feet[leg].distance_to(feet[leg]) < 0.1)
				var lift := hips.y - rig.pose.hips.y
				if previous < amplitude * 0.5 and lift >= amplitude * 0.5: rises += 1
				peak = maxf(peak, lift)
				previous = lift
			assert(rises == 1 and peak > 5.0 and absf(peak - amplitude) < 0.1)
			assert(rig.pose.hips.distance_to(hips) < 0.1)
		# Measure the stride after the transition from standing to running.
		skin.reset()
		var travel := skin.STRIDE * skin.SCALE / 32.0
		for beat in 64:
			skin.sample(1.0 / 60, 0, Vector2(side * travel, 0), side, -1, 0)
			assert(absf(wrapf(rig.phase - (beat + 1) / 32.0, -0.5, 0.5)) < 0.0001)
			if beat < 32: continue
			assert(rig.look == "run" and rig.skin().short < 0.1)
			for leg in 2:
				if rig.moves.planted(rig.phase, leg):
					var target := rig.moves.ball(rig.pose, "run", leg)
					assert(rig.skin().feet[leg].distance_to(target) < 0.1)
		skin.sample(0.2, 0, Vector2.ZERO, side, -1, 0)
		assert(rig.look == "stand" and rig.run_weight == 0.0)
		for action in 3:
			yard.cast(0)
			var hp := yard.posts[0].hp
			yard._process(0.05)
			assert(rig.action == action and rig.moves.actions[action].impact == 0.18)
			yard._process(0.12)
			assert(yard.posts[0].hp == hp)
			yard._process(0.01)
			assert(yard.posts[0].hp == hp-10 and skin.combo == action and yard.facing == side)
			assert(rig.look == ["punch", "kick", "kick"][action])
			assert(yard.flames.front.position == yard.flames.position)
			if action == 0:
				assert(yard.actor.position.x == yard.flames.position.x)
			else:
				var ankle := rig.pose.ankle[0].x * skin.SCALE * rig.UNIT
				assert(absf(yard.flames.position.x - yard.actor.position.x - side * ankle) < 1.0)
				assert(yard.actor.position.x == yard.player.x)
				assert(skin.step_in(yard.cast_age, 150.0) == 0.0)
			assert(skin.step_in(yard.cast_age, 60.0) == 0.0)
			assert(skin.step_in(yard.cast_age, 180.0) > 0.0 and skin.step_in(0.40, 180.0) == 0.0)
			if action == 2: assert(rig.pose.ankle[1].x > rig.pose.hip[1].x + 350)
			yard._process(0.26)
	for slot in range(1,6):
		yard.reset_yard()
		yard.cast(slot)
		yard._process(0.05)
		assert(rig.action == slot + 2 and rig.look == "guard")
		yard._process((yard.NUE_IMPACT if slot == 3 else 0.18)-0.05)
		assert(rig.look == ("power" if slot == 4 else "seal"))
		assert(is_equal_approx(rig.moves.actions[slot + 2].impact, yard.cast_age))
		yard._process(0.3)
		assert(rig.action == -1 and rig.look == "stand")
	for side in [-1.0,1.0]:
		yard.facing = side
		for front in [true,false]:
			skin.reaction.hit(10*side*(1 if front else -1),front)
			yard._process(0.05)
			assert(skin.reaction.active() and skin.reaction.from_front == front)
			assert(rig.pose.hips.x < -20 if front else rig.pose.hips.x > 20)
			yard._process(0.5)
			assert(rig.look == "stand" and not skin.reaction.active())
	yard.free()
	print("Megumi motion OK: continuous stride, return to stance, three strikes, five seals and recoil")

func check_megumi_lock() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_TAB
	yard._unhandled_input(key)
	assert(yard.posts[0].selected)
	yard._unhandled_input(key)
	assert(yard.posts[1].selected and not yard.posts[0].selected)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.get_global_transform_with_canvas() * (yard.posts[3].position-Vector2(0,85))
	yard._unhandled_input(click)
	assert(yard.posts[3].selected and not yard.posts[1].selected)
	yard.cast(0)
	assert(yard.approaching and yard.cooldowns[0] == 0)
	key.keycode = KEY_ESCAPE
	yard._unhandled_input(key)
	assert(not yard.approaching and not yard.focus.manual)
	yard._unhandled_input(click)
	yard.cast(0)
	for i in 90:
		yard._process(1.0/60)
	assert(yard.posts[3].hp == 190 and yard.posts[0].hp == 200)
	yard.cast(1)
	yard.select_post(1)
	assert(yard.marked == yard.posts[1])
	yard.cast(2)
	for i in 60:
		yard._process(1.0/60)
	assert(yard.group_center == yard.posts[1].position)
	yard.select_post(2)
	yard.cast(3)
	yard.posts[2].position += Vector2(15,0)
	yard.select_post(0)
	yard._process(0.6)
	assert(yard.aim == yard.posts[2].position and yard.nue.target == yard.aim)
	for post in yard.posts:
		assert(yard.nue.contacts.has(post.position) == (post.position.distance_to(yard.aim) <= yard.LIGHTNING_RADIUS))
	yard.reset_yard()
	assert(not yard.focus.manual)
	yard.select_post(3)
	yard.cast(5)
	yard.select_post(0)
	yard._process(1.01)
	assert(yard.ritual_center == yard.posts[0].position and yard.posts[3].hp == 200)
	yard.posts[0].take_hit(200)
	yard._process(0.02)
	assert(not yard.hit_fx.hits.is_empty())
	yard.hit_fx.tick(yard.hit_fx.HIT_SECONDS)
	assert(yard.hit_fx.hits.is_empty())
	assert(not yard.focus.manual and not yard.posts[0].selected)
	yard.free()
	print("Megumi target lock OK")

func check_summon_paths() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	var bird := yard.nue
	var motion := yard.summons
	var samples := PackedVector2Array()
	for fps in [30,60,120]:
		yard.reset_yard()
		yard.cast(3)
		assert(bird.visible and bird.bolt_at(0).is_equal_approx(bird.launch))
		var last := bird.launch
		for tick in range(1, fps+1):
			yard._process(1.0/fps)
			var head := bird.bolt_at(bird.age)
			assert(head.is_finite() and head.distance_to(last) < 2100.0/fps)
			last = head
			if tick*5 < fps*3:
				assert(yard.posts[0].hp == 200)
			elif tick*5 == fps*3:
				assert(head.is_equal_approx(yard.aim) and yard.posts[0].hp == 184)
			if tick*10 % fps == 0 and tick*10 <= fps*6:
				if fps == 30:
					samples.append(head)
				else:
					assert(head.distance_to(samples[roundi(tick*10.0/fps)-1]) < 0.01)
		assert(not bird.visible and yard.posts[0].hp == 184)
		yard.reset_yard()
		yard.cast(2)
		var mouth := Vector2(650,310)
		var chest := yard.posts[1].position-Vector2(0,81)
		assert(motion.tongue_point(mouth,chest,1).is_equal_approx(mouth))
		yard._process(0.13)
		var tip := motion.tongue_point(mouth,chest,1)
		assert(tip != mouth and tip != chest and yard.posts[1].hp == 200)
		yard._process(0.05)
		assert(motion.tongue_point(mouth,chest,1).is_equal_approx(chest) and yard.posts[1].hp == 194)
		yard._process(0.5)
		assert(motion.tongue_point(mouth,chest,1).is_equal_approx(mouth))
	for side in [-1.0,1.0]:
		var destination := Vector2(960+side*750,745)
		bird.begin(Vector2(960,520),destination,side)
		assert(bird.bolt_at(bird.IMPACT).is_equal_approx(destination))
		assert(bird.bird_at(0.3).y < bird.start.y)
		assert(bird.bolt_at(0.44).distance_to(bird.launch.lerp(destination,0.5)) > 20)
	yard.reset_yard()
	assert(not bird.visible)
	yard.free()
	print("OK: Nue flight and impact at 30/60/120 FPS, mirrored shots, tongue contact and retraction")

func check_summon_follow() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	for sheet in [yard.summons.RUN, yard.Life.HOP, yard.Life.CRUISE, yard.mahoraga.RUN]:
		assert(sheet.validation_error(4 if sheet == yard.mahoraga.RUN else 8).is_empty())
		for i in sheet.frame_rects.size():
			for j in i:
				assert(not sheet.frame_rects[i].intersects(sheet.frame_rects[j]))
	for fps: int in [30, 60, 120]:
		var dt := 1.0 / fps
		yard.reset_yard()
		yard.cast(1)
		for post in yard.posts: post.take_hit(post.hp)
		for i in [2, 3]: yard.spirits[i].summon(100, yard.player)
		for direction: int in [1, -1]:
			yard.facing = direction
			var black: Dictionary[int, bool] = {}
			var white: Dictionary[int, bool] = {}
			var hops: Dictionary[int, bool] = {}
			var wings: Dictionary[int, bool] = {}
			for tick in fps:
				yard.player.x += direction * 420.0 * dt
				yard.advance_timers(dt)
				yard.update_spirits(dt)
				black[yard.summons.dog_frame] = true
				white[yard.white_motion.dog_frame] = true
				hops[yard.spirits[2].follow_frame] = true
				wings[yard.spirits[3].follow_frame] = true
			assert(not yard.has_mark() and yard.pack_active)
			assert(yard.summons.dog_running and yard.white_motion.dog_running)
			assert(yard.summons.dog_side == direction and yard.white_motion.dog_side == direction)
			for i in 8:
				assert(black.has(yard.summons.RUN_START+i) and white.has(yard.summons.RUN_START+i))
				assert(hops.has(i) and wings.has(i))
		for tick in fps:
			yard.advance_timers(dt)
			yard.update_spirits(dt)
		assert(not yard.summons.dog_running and not yard.white_motion.dog_running)
		assert(yard.spirits[2].follow_frame == -1 and yard.spirits[3].follow_frame == -1)
		assert(yard.black.at.is_equal_approx(yard.player + Vector2(148,52)))
		var ritual := yard.mahoraga
		ritual.summon(yard.player, yard.player)
		var steps: Dictionary[int, bool] = {}
		for tick in fps:
			ritual.follow(yard.player + Vector2(tick * 320.0 * dt,0))
			ritual.animate(1.6 + tick * dt, 10.0)
			steps[ritual.frame] = true
		for frame in ritual.STRIDE: assert(steps.has(frame))
		ritual.animate(2.7, 10.0)
		assert(ritual.frame == 1)
		# He runs head first both ways, then turns back to the target to stand and strike.
		for caster in [Vector2(-1, 0), Vector2(1, 0)]:
			for heading in [-1.0, 1.0]:
				ritual.summon(yard.player, yard.player + caster)
				for tick in fps:
					ritual.follow(yard.player + Vector2(heading * tick * 320.0 * dt, 0))
					ritual.animate(1.6 + tick * dt, 10.0)
					if tick * dt > 0.1: assert(signf(ritual.scale.x) == heading)
				ritual.animate(2.9, 10.0)
				assert(ritual.frame in [1, 2] and ritual.scale.x == -ritual.side)
				for tick in int(fps * 0.4):
					ritual.follow(yard.player + Vector2(heading * tick * 320.0 * dt, 0))
					ritual.animate(3.7 + tick * dt, 10.0)
					assert(ritual.scale.x == -ritual.side)
	yard.free()
	print("OK: hound strides, toad hops, Nue cruising, turns, stops and ritual pursuit both ways at 30/60/120 Hz")

func check_summon_motion() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	var motion := yard.summons
	assert(motion.ATLAS.validation_error(16).is_empty())
	var fx := motion.fx
	var bounds := Rect2(Vector2.ZERO, fx.SHEET.get_size())
	assert(fx.CELLS.size() == 16 and fx.PIVOTS.size() == 16)
	assert(fx.SPLASH.get_size() == Vector2(1254,1254))
	for i in fx.CELLS.size():
		assert(bounds.encloses(fx.CELLS[i]) and fx.CELLS[i].has_point(fx.PIVOTS[i]))
		for j in i:
			assert(not fx.CELLS[i].intersects(fx.CELLS[j]))
	for i in 16:
		for j in i:
			assert(not motion.ATLAS.frame_rects[i].intersects(motion.ATLAS.frame_rects[j]))
	for fps in [30,60,120]:
		yard.reset_yard()
		yard.cast(1)
		var seen: Dictionary[int,bool] = {}
		var hits := 0
		var assists := 0
		for tick in fps*6:
			var hp := yard.posts[0].hp
			var other := yard.posts[1].hp
			yard._process(1.0/fps)
			seen[motion.dog_frame] = true
			if hp != yard.posts[0].hp:
				assert(motion.dog_frame == 10 and motion.bite_age == 0)
				hits += 1
			if other != yard.posts[1].hp:
				assert(yard.white_motion.dog_frame == 10 and yard.white_motion.bite_age == 0)
				assists += 1
		assert(hits == 3 and assists == 2 and yard.posts[0].hp == 185 and yard.posts[1].hp == 192)
		assert(motion.dog_frame >= 0 and yard.white_motion.dog_frame >= 0)
		yard.reset_yard()
		for i in range(1,4):
			yard.posts[i].take_hit(200)
		yard.cast(1)
		for tick in fps*6:
			yard.posts[0].position.x += 30.0/fps
			yard._process(1.0/fps)
			if tick == fps:
				assert(yard.white.prey == yard.marked and yard.white.side == -yard.black.side)
		assert(yard.posts[0].hp == 177)
		for frame in [4,5,6,7,8,9,10,11]:
			assert(seen.has(frame))
	yard.reset_yard()
	yard.cast(1)
	yard._process(0.1)
	yard.white.prey.take_hit(200)
	yard._process(0.1)
	assert(yard.white.prey == yard.posts[2])
	for mob in yard.posts:
		mob.take_hit(200)
	yard._process(0.2)
	assert(yard.pack_active and not yard.marked and not yard.white.prey)
	yard.posts[0].reset()
	yard._process(0.1)
	assert(yard.marked == yard.posts[0] and yard.white.prey == yard.marked)
	yard.reset_yard()
	yard.player = Vector2(1700,625)
	yard.cast(1)
	yard._process(0.1)
	assert(motion.dog_side == -1)
	yard.posts[3].take_hit(200)
	yard._process(0.1)
	assert(yard.marked == yard.posts[2])
	yard.reset_yard()
	yard.posts[3].position = Vector2(1480,625)
	var pulled := yard.posts[1]
	var start := pulled.position
	yard.cast(2)
	yard._process(0.3)
	assert(pulled.position != start and not motion.is_bound(pulled))
	yard._process(0.2)
	assert(motion.bound_count == 3 and motion.is_bound(yard.posts[0]))
	assert(not motion.is_bound(yard.posts[3]) and yard.posts[3].hp == 200)
	var anchor := pulled.position
	pulled.position.x += 70
	yard.cast(3)
	yard._process(0.65)
	assert(pulled.position == anchor and pulled.hp == 178 and motion.is_bound(pulled))
	yard.posts[2].take_hit(200)
	yard._process(0.1)
	assert(motion.bound_count == 2)
	yard._process(1.24)
	assert(not motion.is_bound(pulled) and motion.anchors.is_empty())
	pulled.position.x += 70
	yard._process(0.1)
	assert(pulled.position.x == anchor.x+70)
	yard.reset_yard()
	yard.cast(2)
	yard._process(0.5)
	assert(motion.bound_count == 4)
	yard.reset_yard()
	assert(motion.bound_count == 0 and motion.anchors.is_empty() and motion.toad_age < 0)
	yard.free()
	print("OK: summon frames, continuous bite contacts at 30/60/120 FPS, retarget, gather, bind, Nue and release")

func check_megumi_practice() -> void:
	var yard := preload("res://characters/megumi/practice.tscn").instantiate()
	root.add_child(yard)
	yard.set_process(false)
	# Fractional coordinates used to move slightly on the first stationary tick.
	for fps in [30, 60, 120]:
		yard.player = Vector2(736.99, 726.53)
		key(KEY_S, true)
		yard._process(1.0 / fps)
		key(KEY_S, false)
		var stopped: Vector2 = yard.player
		assert(yard.pose.fighter.run_weight > 0)
		yard._process(1.0 / fps)
		assert(yard.player == stopped and yard.pose.fighter.look == "stand")
		yard.reset_yard()
		yard.cast(4)
		assert(yard.flames.hframes * yard.flames.vframes == 8)
		for tick in 2 * fps:
			if tick == fps:
				yard.destination = yard.player + Vector2.LEFT * 140
			yard._process(1.0 / fps)
			assert(yard.flames.visible and yard.flames.position == yard.player)
			check_aura_clock(yard.flames, yard.aura, (tick + 1.0) / fps)
		yard.buff = 0.2
		yard._process(0.05)
		assert(yard.flames.self_modulate.a > 0.0 and yard.flames.self_modulate.a < 1.0)
		yard._process(0.16)
		assert(not yard.flames.visible and not yard.flames.front.visible and yard.actor.material == null)
		assert(yard.buff == 0.0 and is_equal_approx(yard.cooldowns[4], 59.99))
		assert(yard.damage(10) == 10)
	yard.reset_yard()
	yard.cast(4)
	yard._process(0.6)
	var sweep: Sprite2D = yard.flames.front
	assert(sweep.visible and sweep.transform.is_equal_approx(yard.flames.transform))
	assert(sweep.get_parent() == yard and sweep.get_index() == yard.actor.get_index() + 1)
	assert(sweep.z_index == yard.actor.z_index and sweep.z_index < 1)
	yard.cast(1)
	yard._process(0.1)
	assert(sweep.visible and sweep.z_index == yard.actor.z_index and sweep.z_index == 3)
	yard.reset_yard()
	for slot in [1,2,2,3]:
		yard.cast(slot)
	assert(yard.queued_slots == [2,3])
	assert(yard.energy == 88)
	for i in 20:
		yard._process(0.1)
	assert(yard.queued_slots.is_empty() and yard.cooldowns[2] > 0 and yard.cooldowns[3] > 0)
	yard.reset_yard()
	yard.cast(1)
	yard.cast(2)
	yard.reset_yard()
	assert(yard.queued_slots.is_empty() and yard.action == -1)
	yard.energy = 17
	yard.cast(3)
	assert(yard.action == -1 and yard.energy == 17)
	yard.reset_yard()
	yard.cast(3)
	yard._process(0.59)
	assert(yard.posts[0].hp == 200)
	yard._process(0.3)
	assert(yard.posts[0].hp == 184 and yard.posts[3].hp == 200)
	yard.cast(3)
	assert(yard.action == -1)
	yard.cast(2)
	yard._process(0.2)
	assert(yard.posts[3].hp == 194)
	yard.reset_yard()
	yard.cast(1)
	for i in 61:
		yard._process(0.1)
	assert(yard.posts[0].hp == 185 and yard.posts[1].hp == 192 and yard.pack_active)
	yard.cast(4)
	yard._process(0.5)
	yard.cast(0)
	yard._process(0.5)
	assert(yard.posts[0].hp == 172 and yard.actor.material == yard.aura)
	yard.reset_yard()
	assert(yard.posts[0].hp == 200 and yard.energy == 100 and yard.cooldowns.max() == 0)
	assert(not yard.flames.visible and yard.actor.material == null and yard.marked == null)
	yard.energy = 24
	yard.cast(4)
	assert(yard.action == -1 and yard.cooldowns[4] == 0)
	yard.reset_yard()
	yard.cast(4)
	assert(yard.energy == 75 and yard.cooldowns[4] == 60)
	yard._process(0.5)
	yard.cast(1)
	yard._process(0.5)
	assert(yard.posts[0].hp == 193)
	yard.player = Vector2(1550,625)
	yard.cast(2)
	yard._process(0.5)
	assert(yard.posts[0].position == Vector2(900,625))
	assert(yard.posts[3].position.distance_to(yard.posts[0].position) <= yard.LIGHTNING_RADIUS)
	yard.cast(3)
	assert(yard.aim == Vector2(900,625))
	yard._process(0.61)
	assert(yard.posts[0].hp == 138 and yard.posts[3].hp == 171)
	yard._process(0.25)
	assert(yard.posts[0].hp == 138)
	yard._process(60.0)
	assert(yard.actor.material == null and yard.damage(10) == 10)
	yard.reset_yard()
	yard.energy = 79
	yard.cast(5)
	assert(yard.mahoraga.ATLAS.validation_error(8).is_empty())
	assert(not yard.mahoraga.visible)
	assert(yard.energy == 79 and yard.action == -1 and yard.cooldowns[5] == 0)
	yard.energy = 80
	yard.cast(5)
	assert(yard.energy == 0 and yard.ritual_left == 15 and yard.cooldowns[5] == 180)
	assert(yard.mahoraga.visible and yard.mahoraga.frame == 0)
	yard._process(0.5)
	assert(yard.mahoraga.frame in [3,4,5])
	yard._process(0.5)
	assert(yard.mahoraga.frame == 7 and yard.mahoraga.wheel_steps == 1)
	assert(yard.posts[0].hp == 180 and yard.posts[3].hp == 200)
	yard._process(3.0)
	assert(yard.posts[0].hp == 148 and yard.adapted.size() == 1)
	assert(is_equal_approx(yard.mahoraga.wheel_angle,PI/4))
	yard._process(3.0)
	assert(yard.posts[0].hp == 128 and yard.adapted.size() == 2)
	assert(yard.mahoraga.wheel_steps == 2)
	yard._process(0.1)
	yard._process(7.9)
	assert(yard.posts[0].hp == 64 and yard.posts[3].hp == 200)
	assert(yard.pulse_count == 5 and yard.ritual_left == 0 and yard.damage(20) == 15)
	assert(not yard.mahoraga.visible)
	yard._process(5.0)
	yard.cast(5)
	assert(yard.damage(20) == 20 and yard.action == -1 and yard.cooldowns[5] == 160)
	yard.reset_yard()
	for slot in [1,2,5]:
		yard.cast(slot)
	for i in 21:
		yard._process(0.1)
	assert(yard.posts[3].hp == 174 and yard.ritual_left > 0)
	yard.reset_yard()
	assert(yard.ritual_left == 0 and yard.adapted.is_empty() and yard.pulse_count == 0)
	assert(not yard.mahoraga.visible)
	for post in yard.posts:
		post.take_hit(post.hp)
	yard.cast(5)
	assert(yard.action == -1 and yard.energy == 100)
	yard.cast(4)
	assert(yard.action == 4 and yard.energy == 75)
	yard.free()
	print("OK: Megumi practice, skill timings, CE, cooldown and reset")

func check_summon_life() -> void:
	var yard := preload("res://characters/megumi/practice.gd").new()
	root.add_child(yard)
	yard.set_process(false)
	yard.owner_hp = 200
	yard.cast(1)
	yard._process(0.5)
	var dark := yard.spirits[0]
	var light := yard.spirits[1]
	assert(dark.hp == 120 and light.hp == 100)
	light.take_hit(20)
	dark.take_hit(120)
	assert(not yard.has_mark() and yard.pack_active and yard.summons.dog_frame == -1)
	var ce := yard.energy
	yard.cast(1)
	assert(yard.energy == ce and yard.cooldowns[1] == 12)
	yard._process(12)
	yard.cast(1)
	assert(dark.hp == 120 and light.hp == 80)
	yard._process(0.5)
	light.take_hit(80)
	yard._process(3)
	dark.take_hit(120)
	assert(not yard.pack_active and yard.cooldowns[1] == 9)
	yard._process(9)
	yard.cast(1)
	assert(light.hp == 100 and dark.hp == 0 and dark.rest == 3)
	yard._process(3)
	yard.cast(1)
	assert(dark.hp == 120 and light.hp == 100)
	yard.reset_yard()
	yard.cast(2)
	yard._process(0.6)
	assert(yard.summons.bound_count > 0)
	yard.spirits[2].take_hit(160)
	assert(yard.cooldowns[2] == 18 and yard.summons.anchors.is_empty())
	yard.cast(3)
	yard._process(0.3)
	var hp := yard.posts[0].hp
	yard.spirits[3].take_hit(80)
	yard._process(0.5)
	assert(not yard.nue.visible and yard.posts[0].hp == hp and yard.cooldowns[3] == 19.5)
	yard.reset_yard()
	yard.cast(5)
	yard._process(0.5)
	yard.spirits[4].take_hit(500)
	assert(yard.ritual_left == 0 and not yard.mahoraga.visible and yard.cooldowns[5] == 180)
	yard.free()
	print("OK: summon health, staggered returns, bind release, interrupted lightning and ritual")

func check_spirit_aggro() -> void:
	var stage := create_megumi_stage("spirit-aggro.cfg")
	stage.transfer(1)
	var farm := stage.megumi
	var mob: ForestCurse = stage.targets[0]
	stage.hero.position = mob.home+Vector2(260,0)
	stage.auto_combat.select_target(0,stage.targets,true)
	stage.cast(1)
	var dark := farm.spirits[0]
	var light := farm.spirits[1]
	dark.position = mob.home+Vector2(55,0)
	light.position = mob.home+Vector2(90,0)
	mob.cooldown = 0
	assert(farm.pursue_target(mob,0.01) == 0 and mob.summon_target == dark)
	light.position = mob.home
	assert(farm.pursue_target(mob,mob.windup+0.01) == 0)
	assert(dark.hp == dark.maximum-4-mob.kind and light.hp == light.maximum)
	stage.transfer(stage.FOREST_BOSS)
	assert(stage.megumi != farm)
	farm = stage.megumi
	var boss: ForestCurse = stage.targets[0]
	stage.hero.position = boss.home+Vector2(260,0)
	farm.sync_player()
	farm.energy = 100
	stage.energy = 100
	stage.auto_combat.select_target(0,stage.targets,true)
	stage.cast(1)
	dark = farm.spirits[0]
	light = farm.spirits[1]
	stage.hero.position = boss.home+Vector2(900,0)
	boss.mark = boss.home
	boss.charging = 0.01
	dark.position = boss.home
	light.position = boss.home+Vector2(0,200)
	var hp := dark.hp
	assert(farm.pursue_target(boss,0.02) == 0)
	assert(dark.hp == hp and is_equal_approx(boss.charging,boss.TIMING.slam_retarget_charge-0.02))
	assert(farm.pursue_target(boss,boss.charging) == 0)
	assert(dark.hp == hp - roundi(boss.SLAM_DAMAGE * boss.power) and light.hp == light.maximum)
	farm.advance(0.45,Vector2.ZERO)
	dark.take_hit(dark.hp)
	# A new visit does not call the fallen hounds back early.
	stage.transfer(stage.FOREST)
	stage.transfer(stage.FOREST_BOSS)
	stage.hero.position = boss.home+Vector2(260,0)
	stage.cast(1)
	assert(stage.megumi.cooldowns[1] > 0 and not stage.megumi.pack_active)
	stage.megumi.advance(12.1,Vector2.ZERO)
	stage.energy = 100
	stage.toggle_auto()
	for slot in [4, 5]: stage.megumi.cooldowns[slot] = 30
	stage.megumi.advance(0.02,Vector2.ZERO)
	assert(stage.megumi.pack_active)
	stage.free()
	print("OK: curse aggro, locked windup, boss splash, cooldown across zones and Auto recall")

# Drive one attack to its end. The victim moves once, halfway through the telegraph.
func play_attack(curse: ForestCurse, fps: int, halfway: Callable, step := Callable()) -> Array[int]:
	var hits: Array[int] = []
	var telegraph := maxf(curse.windup, curse.charging)
	assert(telegraph > 0)
	if step.is_null(): step = curse.pursue
	var elapsed := 0.0
	var moved := false
	while curse.windup > 0 or curse.charging > 0 or curse.attack_time > 0 or curse.recovery > 0:
		if not moved and elapsed >= telegraph * 0.5:
			moved = true
			halfway.call()
		var damage: int = step.call(1.0 / fps)
		elapsed += 1.0 / fps
		if damage > 0:
			assert(elapsed >= telegraph - 0.001)
			hits.append(damage)
		assert(elapsed < 5.0)
	assert(moved)
	return hits

func ready_attack(stage: CampusGame, curse: ForestCurse, slam: bool) -> void:
	curse.reset()
	curse.cooldown = 0
	curse.slam_cd = 0.0 if slam else 99.0
	stage.hero.position = curse.home - Vector2(110, 0) * stage.PROJECT

func check_target_lock() -> void:
	var stage := create_test_stage(test_dir + "/target-lock.cfg")
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.transfer(1)
	for area in [stage.FOREST, stage.FOREST_BOSS]:
		stage.transfer(area)
		var curse: ForestCurse = stage.targets[0]
		for fps in [30, 60, 120]:
			var amount := roundi((14 if curse.boss else 4 + curse.kind) * curse.power)
			var reach := (190.0 if curse.boss else 145.0) + 36.0
			# Offset from the curse after the move, and whether the strike lands.
			for case in [[-110.0, true], [110.0, true], [-reach + 4, true], [-reach - 4, false], [-500.0, false]]:
				ready_attack(stage, curse, false)
				assert(curse.pursue(0.001) == 0 and curse.windup > 0 and curse.charging <= 0)
				var spot := curse.position + Vector2(case[0], 0) * stage.PROJECT
				var hits := play_attack(curse, fps, func(): stage.hero.position = spot)
				assert(hits == ([amount] if case[1] else []))
				# Out of range the curse resumes its patrol and may turn around.
				if absf(case[0]) < 300: assert(curse.facing == (1 if case[0] < 0 else -1))
			if curse.boss: check_slam_area(stage, curse, fps)
			else: check_spirit_lock(stage, curse, fps)
	print("OK: strikes follow the locked victim, slam area stays put, one hit per attack at 30/60/120 Hz")
	stage.free()
	stage = create_megumi_stage("target-lock-megumi.cfg")
	stage.transfer(stage.FOREST_BOSS)
	for fps in [30, 60, 120]:
		check_boss_retarget(stage, stage.targets[0], fps)
		check_retarget_limits(stage, stage.targets[0], fps)
		check_late_retarget(stage, stage.targets[0], fps)
	stage.transfer(stage.FOREST)
	for fps in [30, 60, 120]: check_kept_target(stage, stage.targets[0], fps)
	stage.free()
	for field in ["boss_retarget_windup", "slam_retarget_charge"]:
		for value in [0.0, 5.0]:
			var bad = ForestCurse.TIMING.duplicate()
			bad.set(field, value)
			assert(not bad.validation_error().is_empty())
	print("OK: boss swaps between hero and spirit, keeps locks in reach and gives up alone at 30/60/120 Hz")
	print("OK: a late switch leaves time to run and never delays a kept target")

func check_slam_area(stage: CampusGame, boss: ForestCurse, fps: int) -> void:
	for case in [[0.0, true], [boss.SLAM_RADIUS - 3, true], [boss.SLAM_RADIUS + 3, false], [-boss.SLAM_RADIUS - 3, false]]:
		ready_attack(stage, boss, true)
		assert(boss.pursue(0.001) == 0 and boss.charging > 0 and boss.windup <= 0)
		var mark: Vector2 = stage.hero.position
		assert(boss.mark == mark)
		var spot := mark + Vector2(0, case[0]) * stage.PROJECT
		var hits := play_attack(boss, fps, func(): stage.hero.position = spot)
		assert(hits == ([roundi(boss.SLAM_DAMAGE * boss.power)] if case[1] else []))
		assert(boss.mark == mark)

func check_spirit_lock(stage: CampusGame, mob: ForestCurse, fps: int) -> void:
	for case in ["stay", "retreat", "withdraw"]:
		ready_attack(stage, mob, false)
		stage.hero.position = mob.home + Vector2(140, 0) * stage.PROJECT
		var spirit := ForestCurse.Summon.new(1.0, 90.0)
		stage.add_child(spirit)
		spirit.summon(100, mob.home - Vector2(60, 0) * stage.PROJECT)
		mob.summon_target = spirit
		assert(mob.pursue(0.001) == 0 and mob.windup > 0)
		# The hero steps closer than the spirit. The strike must not switch to them.
		var hits := play_attack(mob, fps, func():
			stage.hero.position = mob.position + Vector2(30, 0) * stage.PROJECT
			if case == "retreat": spirit.position = mob.position - Vector2(500, 0) * stage.PROJECT
			if case == "withdraw": spirit.take_hit(spirit.hp)
		)
		assert(hits.is_empty())
		assert(spirit.hp == {"stay": 96 - mob.kind, "retreat": 100, "withdraw": 0}[case])
		if case == "withdraw": assert(mob.windup == 0 and mob.attack_time == 0)
		mob.reset()
		spirit.free()

# The first victim is locked, then an event decides who the boss should strike.
func check_boss_retarget(stage: CampusGame, boss: ForestCurse, fps: int) -> void:
	var farm := stage.megumi
	var spirit := farm.spirits[0]
	var near := boss.home - Vector2(110, 0) * stage.PROJECT
	var other := boss.home + Vector2(150, 0) * stage.PROJECT
	for slam in [false, true]:
		var amount := roundi((boss.SLAM_DAMAGE if slam else 14) * boss.power)
		for hero_first in [false, true]:
			for event in ["closer", "far", "gone", "nobody"]:
				ready_attack(stage, boss, slam)
				for summon in farm.spirits: summon.reset()
				spirit.summon(100, other if hero_first else near)
				stage.hero.position = near if hero_first else other
				var full := spirit.hp
				assert(farm.pursue_target(boss, 0.001) == 0)
				assert(boss.charging > 0 if slam else boss.windup > 0)
				assert(boss.get_target_position() == near)
				var hits := play_attack(boss, fps, func():
					var first: Node2D = stage.hero if hero_first else spirit
					var second: Node2D = spirit if hero_first else stage.hero
					match event:
						"closer": second.position = boss.home + Vector2(60, 0) * stage.PROJECT
						"far": first.position = boss.home - Vector2(600, 0) * stage.PROJECT
						"gone":
							if hero_first:
								stage.hero.action = 3
								stage.hero.elapsed = stage.hero.VANISH
								assert(stage.hero.vanished())
							else: spirit.take_hit(spirit.hp)
						"nobody":
							first.position = boss.home - Vector2(400, 0) * stage.PROJECT
							second.position = boss.home + Vector2(430, 0) * stage.PROJECT
				, func(dt: float) -> int: return farm.pursue_target(boss, dt))
				stage.hero.action = -1
				var hero_struck: bool = event != "nobody" and hero_first == (event == "closer")
				var spirit_struck: bool = event != "nobody" and not hero_struck
				assert(hits == ([amount] if hero_struck else []))
				assert(boss.slam_cd > 0 and boss.charging <= 0 and boss.windup <= 0)
				if event == "gone" and not hero_first: assert(spirit.hp == 0)
				else: assert(spirit.hp == full - (amount if spirit_struck else 0))
				# A slam without a new victim still lands on the old mark. A strike is dropped.
				if slam: assert(boss.mark == (other if event in ["far", "gone"] else near))
				elif event == "nobody":
					assert(boss.cooldown > 0 and boss.attack_time <= 0)
					farm.pursue_target(boss, 1.0 / fps)
					assert(boss.moving and boss.position.x < boss.home.x)
	for summon in farm.spirits: summon.reset()
	boss.reset()

# A switch right before the hit must leave the new victim time to run.
func check_late_retarget(stage: CampusGame, boss: ForestCurse, fps: int) -> void:
	var farm := stage.megumi
	var spirit := farm.spirits[0]
	var dt := 1.0 / fps
	for slam in [false, true]:
		var least: float = boss.TIMING.slam_retarget_charge if slam else boss.TIMING.boss_retarget_windup
		var amount := roundi((boss.SLAM_DAMAGE if slam else 14) * boss.power)
		for left in [0.01, 0.1, least - 0.05, least + 0.1]:
			for runs in [false, true]:
				ready_attack(stage, boss, slam)
				for summon in farm.spirits: summon.reset()
				spirit.summon(100, boss.home - Vector2(110, 0) * stage.PROJECT)
				stage.hero.position = boss.home + Vector2(150, 0) * stage.PROJECT
				assert(farm.pursue_target(boss, 0.001) == 0)
				# Without a switch the remaining telegraph only runs down.
				if slam: boss.charging = left + dt
				else: boss.windup = left + dt
				assert(farm.pursue_target(boss, dt) == 0)
				assert(is_equal_approx(boss.charging if slam else boss.windup, left))
				spirit.take_hit(spirit.hp)
				var damage := farm.pursue_target(boss, dt)
				var wait := boss.charging if slam else boss.windup
				assert(damage == 0 and is_equal_approx(wait, maxf(left, least) - dt))
				var hits := []
				while boss.charging > 0 or boss.windup > 0:
					if runs: stage.hero.position.x += stage.movement.SPEED * dt
					damage = farm.pursue_target(boss, dt)
					if damage > 0: hits.append(damage)
				assert(hits == ([] if runs else [amount]))
	boss.reset()

# A lock survives up to the edge of its reach.
func check_retarget_limits(stage: CampusGame, boss: ForestCurse, fps: int) -> void:
	var farm := stage.megumi
	var spirit := farm.spirits[0]
	for slam in [false, true]:
		var reach := boss.SLAM_REACH if slam else boss.BOSS_REACH + 36.0
		for beyond in [false, true]:
			ready_attack(stage, boss, slam)
			spirit.reset()
			spirit.summon(100, boss.home + Vector2(150, 0) * stage.PROJECT)
			assert(farm.pursue_target(boss, 0.001) == 0)
			stage.hero.position = boss.home - Vector2(reach + (2.0 if beyond else -2.0), 0) * stage.PROJECT
			farm.pursue_target(boss, 1.0 / fps)
			assert(boss.charging > 0 if slam else boss.windup > 0)
			assert(boss.get_target_position() == (spirit.position if beyond else stage.hero.position))
	# With nobody left in reach the strike stops at once instead of swinging at air.
	ready_attack(stage, boss, false)
	spirit.reset()
	assert(farm.pursue_target(boss, 0.001) == 0 and boss.windup > 0)
	stage.hero.position = boss.home - Vector2(400, 0) * stage.PROJECT
	assert(farm.pursue_target(boss, 1.0 / fps) == 0)
	assert(boss.windup == 0 and boss.attack_time == 0 and boss.cooldown > 0)
	spirit.reset()
	boss.reset()

# Common curses never switch.
func check_kept_target(stage: CampusGame, mob: ForestCurse, fps: int) -> void:
	var farm := stage.megumi
	var spirit := farm.spirits[0]
	ready_attack(stage, mob, false)
	spirit.reset()
	spirit.summon(100, mob.home + Vector2(130, 0) * stage.PROJECT)
	assert(farm.pursue_target(mob, 0.001) == 0 and mob.windup > 0)
	var full := spirit.hp
	var hits := play_attack(mob, fps, func(): stage.hero.position = mob.home - Vector2(330, 0) * stage.PROJECT, func(dt: float) -> int: return farm.pursue_target(mob, dt))
	assert(hits.is_empty() and spirit.hp == full)
	spirit.reset()
	mob.reset()

func check_megumi_facing(stage: CampusGame) -> void:
	var farm := stage.megumi
	var start: Vector2 = stage.YARD.get_center()
	stage.hero.position = start
	# Diagonals turn too. Vertical steps keep the last side.
	for step in [[Vector2.LEFT, true], [Vector2.UP, true], [Vector2.RIGHT, false], [Vector2.DOWN, false],
			[Vector2(-1, 1).normalized(), true], [Vector2(1, -1).normalized(), false]]:
		farm.advance(1.0 / 60, step[0])
		assert(farm.moving and farm.actor.flip_h == step[1])
		farm.advance(1.0 / 60, Vector2.ZERO)
		assert(not farm.moving and farm.actor.flip_h == step[1])
	# Clicking the ground turns as well.
	stage.destination = stage.hero.position - Vector2(200, 0)
	farm.advance(1.0 / 60, Vector2.ZERO)
	assert(farm.moving and farm.actor.flip_h)
	stage.destination = Vector2.INF
	# An attack may turn the other way. Stepping straight up must not undo it.
	farm.facing = 1.0
	farm.advance(1.0 / 60, Vector2.UP)
	assert(farm.moving and not farm.actor.flip_h)
	# Turn even when the edge of the yard blocks the step.
	stage.hero.position = stage.constrain(Vector2(stage.YARD.position.x, start.y))
	farm.advance(1.0 / 60, Vector2.LEFT)
	assert(farm.actor.flip_h)
	stage.hero.position = start
	print("OK: Megumi faces the walking direction by keyboard and click in the forest")

func check_forest_farm() -> void:
	var path := test_dir + "/megumi-forest.cfg"
	var stage := create_megumi_stage("megumi-forest.cfg")
	stage.economy.rng.seed = 1234
	stage.loot._gear_rng.seed = 1234
	stage.transfer(1)
	var farm := stage.megumi
	assert(farm and not stage.get_node("Sprite").visible)
	assert(not farm.mahoraga.visible and not farm.nue.visible)
	assert(farm.white_motion.material.shader == preload("res://characters/megumi/white_hound.gdshader"))
	check_megumi_facing(stage)
	var mob: Node2D = stage.targets[0]
	stage.hero.position = mob.position-Vector2(155,0)
	farm.sync_player()
	farm.energy = 0
	assert(farm.plan(mob) == 0)
	var nearby: Node2D = stage.targets[1]
	var home := nearby.position
	nearby.position = mob.position+Vector2(200,0)
	farm.energy = 26
	assert(farm.plan(mob) == 2)
	farm.energy = 38
	assert(farm.plan(mob) == 1)
	nearby.position = home
	stage.energy = 100
	stage.toggle_auto()
	var used := {}
	for i in 7200:
		# Auto stays in the forest, so go for the boss by hand once its share is done.
		if stage.map_index == stage.FOREST and stage.encounters.mobs_owed() == 0 and farm.action < 0:
			stage.transfer(stage.FOREST_BOSS)
			assert(stage.encounters.mobs_owed() == 0)
			farm = stage.megumi
			stage.toggle_auto()
		stage.advance(1.0/60)
		assert(stage.megumi and stage.auto_enabled and not stage.revival.waiting)
		if farm.action == farm.RITUAL: assert(stage.progress.forest_complete)
		if farm.action >= 0 and farm.cast_age >= 0.18 and not used.has(farm.action):
			assert(farm.pose.fighter.action == (farm.pose.combo if farm.action == 0 else farm.action + 2))
			match farm.action:
				1: assert(farm.summons.dog_frame >= 0 and farm.white_motion.dog_frame >= 0)
				2: assert(farm.summons.toad_age > 0)
				3: assert(farm.nue.visible)
				4: assert(farm.actor.material == farm.aura)
				5: assert(farm.mahoraga.visible)
			used[farm.action] = true
		if stage.progress.forest_complete and stage.level > 1 and used.size() == 6 and farm.action < 0:
			break
	assert(stage.level > 1 and stage.progress.forest_complete)
	for slot in 6:
		assert(used.has(slot))
	stage.stop_auto(true)
	var remaining := farm.cooldowns[5]
	assert(remaining > 0)
	assert(not stage.megumi.totality_unlocked)
	stage.checkpoint()
	assert(HuntSave.new(path, stage.class_id).progress.level == stage.level)
	stage.transfer(stage.FOREST)
	stage.transfer(0)
	assert(stage.megumi and stage.megumi.cooldowns[5] == remaining and not stage.megumi.mahoraga.visible)
	assert(not stage.auto_enabled and not stage.get_node("Sprite").visible)
	stage.free()
	var late := create_megumi_stage("pack-eishu.cfg")
	late.progress.story.chapter = 1
	late.progress.story.report()
	late.transfer(1)
	var far: ForestCurse = late.targets.back()
	late.hero.position = far.position+Vector2(180,0)
	late.auto_combat.select_target(late.targets.size()-1,late.targets,true)
	late.progress.forest_complete = true
	late.progress.level = 12
	late.auto_combat.select_target(-1,late.targets)
	late.toggle_auto()
	assert(late.auto_target == late.targets.size()-1)
	var first: Node2D = late.targets[0]
	var original := first.position
	first.position = late.hero.position+Vector2(65,0)
	late.encounters.defeated[0] = true
	late.update_targets(0.0)
	assert(late.auto_target == 0)
	first.position = original
	late.update_targets(0.0)
	assert(late.auto_target == late.targets.size()-1)
	assert(not late.megumi.avoid_boss())
	late.auto_combat.select_target(0,late.targets,true)
	late.update_targets(0.0)
	assert(late.selected_target == 0)
	late.transfer(late.FOREST_BOSS)
	var boss: ForestCurse = late.targets[0]
	late.hero.position = boss.position-Vector2(180,0)
	late.toggle_auto()
	assert(late.auto_target == 0)
	late.megumi.sync_player()
	late.life = 35
	assert(late.megumi.avoid_boss() and late.destination.distance_to(boss.home) > 615)
	late.life = late.max_life
	assert(not late.megumi.avoid_boss() and not late.megumi.recovering)
	late.stop_auto(true)
	late.auto_combat.select_target(0,late.targets,true)
	var rules := HuntSave.Progress.BUILDS
	var crit: float = rules.base["crit"]
	rules.base["crit"] = 0.0
	var bites: Array[int] = []
	boss.damaged.connect(func(damage: int, _critical: bool): bites.append(damage))
	late.cast(1)
	assert(late.megumi.black.totality and late.megumi.white_motion.dog_frame == -1)
	for i in 360:
		late.megumi.advance(1.0/60,Vector2.ZERO)
	# Each bite rounds separately before the boss loses HP.
	var bite := late.combat.outgoing(6, 0.8, 1.0, boss, late.progress)
	assert(bites == [bite, bite, bite, bite] and boss.max_hp - boss.hp == 4 * bite)
	rules.base["crit"] = crit
	late.free()
	print("Megumi forest Auto OK: 6 skills, boss, EXP, reload, cooldown, Eishu and return")

func check_dev_tester() -> void:
	const TestCharacters := preload("res://world/accounts/test_characters.gd")
	var path := test_dir + "/dev_tester.cfg"
	assert(TestCharacters.prepare(path, TestCharacters.Classes.MEGUMI) == OK)
	var before := FileAccess.get_sha256(path)
	var stage: CampusGame = CAMPUS.instantiate()
	stage.save_path = path
	stage.class_id = TestCharacters.Classes.MEGUMI
	stage.is_test_character = true
	root.add_child(stage)
	stage.set_physics_process(false)
	var open_panel := InputEventKey.new()
	open_panel.keycode = KEY_F10
	open_panel.pressed = true
	if not OS.is_debug_build():
		assert(stage.dev_tester == null)
		stage.free()
		assert(DirAccess.remove_absolute(path) == OK)
		return
	stage._input(open_panel)
	var tester := stage.dev_tester
	var panel := tester._panel
	assert(panel.is_open() and stage.save.is_session_only)
	var clock_before := stage.clock
	stage.advance(1.0)
	assert(stage.clock == clock_before)
	panel.level_requested.emit(0)
	assert(stage.level == TestCharacters.LEVEL)
	panel.level_requested.emit(20)
	assert(stage.level == 20 and stage.progress.lessons.reached_level == 20)
	assert(stage.max_life == stage.progress.max_life and stage.life <= stage.max_life)
	var attribute: String = stage.Progress.ATTRIBUTES[0]
	var points: Dictionary[String, int] = {attribute: 10}
	panel.stats_requested.emit(points)
	assert(stage.progress.allocated == points)
	points[attribute] = stage.progress.earned_points + 1
	panel.stats_requested.emit(points)
	assert(stage.progress.allocated[attribute] == 10)
	panel.yen_requested.emit(1234)
	assert(stage.progress.yen == 1234)
	stage.life = 1
	stage.energy = 0
	panel.refill_requested.emit()
	assert(stage.life == stage.max_life and stage.energy == stage.progress.max_energy)
	stage.hero.cooldowns[1] = 5
	stage.megumi.domain_cooldown = 20
	panel.cooldown_reset_requested.emit()
	assert(stage.hero.cooldown(1) == 0 and stage.megumi.domain_cooldown == 0)
	panel.invulnerability_requested.emit(true)
	panel.teleport_requested.emit(-1)
	assert(stage.map_index == 0 and panel.is_open())
	stage.dungeons.active = true
	panel.teleport_requested.emit(30)
	assert(stage.map_index == 0 and panel.is_open())
	stage.dungeons.active = false
	panel.teleport_requested.emit(30)
	assert(stage.map_index == 30 and not panel.is_open() and stage.route_target == -1)
	stage._input(open_panel)
	panel.replay_requested.emit()
	assert(stage.director.replay and stage.director.event.id == "s19" and not panel.is_open())
	stage.progress.gear.equipped.clear()
	var life_before := stage.life
	assert(not stage.receive_damage(80, stage.hero.position, false) and stage.life == life_before)
	stage._input(open_panel)
	panel.invulnerability_requested.emit(false)
	var close_panel := InputEventKey.new()
	close_panel.keycode = KEY_ESCAPE
	close_panel.pressed = true
	stage._input(close_panel)
	assert(not panel.is_open())
	stage.receive_damage(80, stage.hero.position, false)
	assert(stage.life < life_before)
	stage._input(open_panel)
	panel.teleport_requested.emit(0)
	assert(stage.map_index == 0 and not panel.is_open())
	stage.checkpoint()
	stage.free()
	assert(FileAccess.get_sha256(path) == before)
	var normal := create_test_stage(path, TestCharacters.Classes.MEGUMI)
	normal._input(open_panel)
	assert(normal.dev_tester == null and not normal.save.is_session_only)
	normal.free()
	assert(DirAccess.remove_absolute(path) == OK)
	print("OK: dev tester travel, replay, combat controls and isolated save")

func run():
	check_ground_collision()
	check_megumi_motion()
	check_megumi_lock()
	check_summon_paths()
	check_summon_follow()
	check_summon_motion()
	check_megumi_practice()
	check_summon_life()
	assert(DirAccess.make_dir_absolute(test_dir) == OK)
	check_dev_tester()
	check_live_combat_with_panels()
	check_spirit_aggro()
	check_target_lock()
	check_forest_farm()
	check_legacy_save()
	check_accounts()
	check_megumi_character()
	check_megumi_story()
	check_megumi_builds()
	check_shrine()
	check_story()
	await check_jogo()
	check_stride_frames()
	check_enemy_effects()
	check_boss_shots()
	check_boss_title()
	await check_enemy_motion()
	await check_slow_frames()
	await check_dungeon_panel()
	await check_player_domain_ui()
	check_tournament_loot()
	check_splash_fx()
	await check_growth()
	check_combat_numbers()
	check_basic_progression()
	check_exp_format()
	check_exp_cap()
	check_exp_migration()
	check_punch_audio()
	check_skill_audio()
	check_sure_hits()
	check_critical_hits()
	check_detention_access()
	check_vertical_gates()
	check_world_map_walks()
	check_walking_route()
	check_station()
	check_enemy_exp()
	check_zones()
	check_forest_layout()
	check_forest_goal()
	check_crowded_walks()
	check_forest_map_clicks()
	check_map_shortcuts()
	check_remote_shop()
	check_drilling()
	check_skill_preview()
	check_bindings()
	check_binding_panel()
	check_panel_keys()
	check_boss_approach()
	check_combat_profile()
	check_animation_resources()
	check_skill_cooldowns()
	check_skill_mastery()
	check_skill_learning()
	check_mastery_in_combat()
	check_first_lessons()
	check_skill_saves()
	check_skill_damage()
	check_skill_panel()
	check_energy_cloak()
	check_aura_palette()
	check_revival()
	await check_targeting()
	var stage = create_test_stage(test_dir + "/hunt.cfg")
	check_npc_art(stage)
	check_school_services()
	check_instructors()
	check_haven_services()
	check_panel_opacity()
	check_locomotion(stage)
	check_skeletal_combo(stage)
	check_skill_poses()
	check_reactions()
	check_respawn_effect()
	await process_frame
	stage.advance(1.0/60)
	assert(stage.has_node("Interface/HUD") and not stage.has_node("Field"))
	await snap("campus")
	var hud = stage.hud
	for slot in range(1, stage.bindings.SKILL_SLOTS + 1):
		var pos: Vector2 = hud.skill_center(slot)
		var radius: float = hud.ARC_RADIUS if slot <= hud.INNER_SLOTS else hud.OUTER_RADIUS
		var step: float = hud.ARC_STEP if slot <= hud.INNER_SLOTS else hud.OUTER_STEP
		assert(is_equal_approx(pos.distance_to(hud.skill_center(0)), radius))
		assert(hud.over_skill(slot,hud.key_rect(slot).get_center()))
		assert(Rect2(Vector2.ZERO,hud.size_ui()).encloses(hud.key_rect(slot)))
		if slot not in [1, hud.INNER_SLOTS + 1]:
			assert(is_equal_approx(pos.distance_to(hud.skill_center(slot-1)), 2 * radius * sin(deg_to_rad(step / 2))))
	print("OK: radial alignment and key hit areas")
	await check_shortcuts(stage)
	for old_key in [KEY_J,KEY_ENTER]:
		key(old_key,true)
		stage.advance(1.0/60)
		key(old_key,false)
		assert(stage.hero.action==-1)
	stage.hero.position = stage.training_post_position - Vector2(130,0)
	key(KEY_SPACE,true)
	var combo_frames := {}
	for frame in 52:
		stage.advance(1.0/60)
		if stage.hero.action>=0: combo_frames[stage.hero.action] = true
		if frame==8:
			await snap("punch")
			# Window focus changes during capture can release simulated keys.
			if not Input.is_key_pressed(KEY_SPACE): key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	for frame in 35: stage.advance(1.0/60)
	assert(combo_frames.keys()==[0,1,2] and stage.hero.action==-1)
	print("OK: Space combo, release and removed bindings")
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for j in 48:
		stage.advance(1.0/60)
		assert(stage.hero.position==Vector2(1030,510))
		if j==10: await snap("static")
	stage.hero.position = stage.GOJO-Vector2(289,12)
	stage.advance(1.0/60)
	await snap("house")
	stage.hero.position = stage.SPAWN
	stage.advance(1.0/60)
	var atlas = stage.hud.atlas
	var mini: Rect2 = stage.hud.minimap()
	var frame: Rect2 = stage.hud.minimap_frame()
	assert(frame.encloses(mini) and absf(mini.size.aspect() / stage.MAP_SIZE.aspect() - 1.0) < 0.01)
	for tab in [stage.hud.area_badge(), stage.hud.place_tab(), stage.hud.minimap_toggle()]: assert(frame.encloses(tab))
	assert(not stage.hud.area_badge().intersects(stage.hud.place_tab()))
	var fraction := Vector2(0.56, 0.43)
	click_at(stage, mini.position + mini.size * fraction)
	assert(atlas.visible and not atlas.world and not stage.destination.is_finite())
	atlas.hide()
	click_at(stage, stage.hud.area_badge().get_center())
	assert(atlas.visible)
	atlas.hide()
	click_at(stage, stage.hud.minimap_toggle().get_center())
	assert(stage.hud.collapsed and not stage.hud.minimap_frame().has_point(mini.get_center()))
	for tab in [stage.hud.area_badge(), stage.hud.place_tab()]:
		assert(stage.hud.minimap_frame().encloses(tab) and not tab.intersects(stage.hud.minimap_toggle()))
	click_at(stage, stage.hud.minimap_toggle().get_center())
	assert(not stage.hud.collapsed)
	print("OK: compact minimap, badge and collapse")
	click_at(stage, stage.hud.place_tab().get_center())
	assert(atlas.visible)
	await snap("local")
	click_at(stage,atlas.position+atlas.AREA.get_center(),MOUSE_BUTTON_WHEEL_UP)
	assert(atlas.zoom>1)
	click_at(stage,atlas.position+atlas.TABS[1].get_center())
	assert(atlas.regions.active and atlas.regions.selected == stage.zone.region)
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	assert(atlas.world and atlas.zoom == atlas.CAMPUS_ZOOM)
	var initial_pan: Vector2 = atlas.pan
	var prior_goal: Vector2 = stage.destination
	var east_header: Rect2 = atlas.region_header(atlas.Zone.Region.KAWASAKI)
	assert(atlas.link(stage.DETENTION_WING).end.y <= east_header.position.y)
	assert(east_header.end.y <= atlas.link(stage.KAWASAKI).position.y)
	click_at(stage, atlas.position + atlas.EAST.get_center())
	assert(atlas.regions.active and atlas.regions.selected == atlas.Zone.Region.KAWASAKI and atlas.pan != initial_pan)
	assert(stage.map_index == 0 and stage.destination == prior_goal and atlas.visible)
	assert(atlas.AREA.encloses(atlas.link(stage.KAWASAKI)))
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	assert(atlas.pan == initial_pan)
	atlas.magnify(5.0, atlas.AREA.size / 2)
	assert(atlas.zoom == 3.75)
	assert(atlas.stop_at(atlas.stop_center(1)) == 1)
	click_at(stage, atlas.position + atlas.OVERVIEW.get_center())
	assert(atlas.pan == Vector2.ZERO and atlas.zoom == 1.0)
	assert(atlas.world_areas == range(stage.FOREST_BOSS))
	for i in atlas.world_areas.slice(1):
		var point: Vector2 = atlas.stop_center(i)
		assert(atlas.stop_at(point) == i)
		for other in range(1, i):
			assert(point.distance_to(atlas.stop_center(other)) > atlas.STOP_RADIUS * 2)
		for j in atlas.world_areas:
			assert(not atlas.landmark_rect(j).grow(atlas.STOP_RADIUS).has_point(point))
			assert(not atlas.caption_rect(j).grow(atlas.STOP_RADIUS).has_point(point))
	click_at(stage, atlas.position + atlas.AREA.position + atlas.stop_center(1))
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	assert(atlas.selected_stop == 1 and atlas.pan == initial_pan and atlas.zoom == atlas.CAMPUS_ZOOM)
	atlas.open_map(true)
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	var viewport := Rect2(Vector2.ZERO, atlas.AREA.size)
	for i in atlas.world_areas:
		var icon: Rect2 = atlas.landmark_rect(i)
		var caption: Rect2 = atlas.caption_rect(i)
		assert(viewport.encloses(icon) and viewport.encloses(caption))
		for j in i:
			for other in [atlas.landmark_rect(j), atlas.caption_rect(j)]:
				assert(not icon.intersects(other) and not caption.intersects(other), "%d %s %s overlaps %d %s" % [i, icon, caption, j, other])
		assert(atlas.zone_at(atlas.AREA.position + caption.get_center()) == i)
		assert(atlas.zone_at(atlas.link(i).get_center()) == i)
		var sprite: AtlasTexture = stage.zones[i].landmark_art
		assert(Rect2(Vector2.ZERO, sprite.atlas.get_size()).encloses(sprite.region))
		assert(not atlas.on_landmark(i, icon, icon.position))
		assert(atlas.raised_rect(i) == icon)
		var path: PackedVector2Array = atlas.trails[i].knots if i else PackedVector2Array()
		if i:
			var offsets: PackedVector2Array = stage.zones[i].trail_offsets
			assert(path[0].is_equal_approx(atlas.landmark_base(stage.zones[i].destination) + offsets[0]))
			assert(path[-1].is_equal_approx(atlas.landmark_base(i) + offsets[-1]))
			assert(icon.has_point(atlas.pan + path[-1] / atlas.Trail.SIZE * atlas.AREA.size * atlas.zoom))
			assert(atlas.trails[i].bridges.size() == (1 if i in [stage.SHRINE, stage.Story.EISHU, stage.KAWASAKI] else 0))
		hover_at(stage, atlas.position + atlas.AREA.position + icon.get_center())
		assert(atlas.hovered == i)
		atlas.advance_hover(atlas.LIFT_SECONDS * 0.5)
		var midway: Rect2 = atlas.raised_rect(i)
		assert(midway.end.y < icon.end.y)
		hover_at(stage, atlas.position + atlas.AREA.position + caption.get_center())
		atlas.advance_hover(atlas.LIFT_SECONDS)
		var lifted: Rect2 = atlas.raised_rect(i)
		assert(lifted.end.y < midway.end.y and lifted.size.x > icon.size.x)
		assert(atlas.caption_rect(i) == caption)
		if i: assert(atlas.trails[i].knots == path)
		hover_at(stage, atlas.position + atlas.link(i).get_center())
		assert(atlas.hovered == i)
		hover_at(stage, atlas.position + atlas.AREA.position + Vector2(50, 400))
		atlas.advance_hover(atlas.LIFT_SECONDS)
		assert(atlas.hovered == -1 and atlas.raised_rect(i) == icon)
		atlas.magnify(1.5, icon.get_center())
		assert(atlas.zone_at(atlas.AREA.position + icon.get_center()) == i)
		assert(atlas.caption_rect(i).size == caption.size)
		atlas.magnify(-1.5, icon.get_center())
	assert(atlas.zone_at(atlas.AREA.position + Vector2(50, 400)) == -1)
	var forest_center: Vector2 = atlas.landmark_rect(1).get_center()
	atlas.magnify(1.0, forest_center)
	var cursor: Vector2 = atlas.position + atlas.AREA.position + forest_center
	hover_at(stage, cursor)
	atlas.advance_hover(atlas.LIFT_SECONDS)
	assert(atlas.hovered == 1 and atlas.lift[1] == 1.0)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = cursor * hud.scale
	button.pressed = true
	atlas.handle(button)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(32, 8) * hud.scale
	drag.position = button.position + drag.relative
	var original_pan: Vector2 = atlas.pan
	atlas.handle(drag)
	assert(atlas.hovered == -1 and atlas.dragging and atlas.pan != original_pan)
	button.pressed = false
	button.position = drag.position
	atlas.handle(button)
	assert(atlas.visible and atlas.world and not atlas.dragging and atlas.hovered == 1)
	hover_at(stage, atlas.position + atlas.link(2).get_center())
	atlas.advance_hover(atlas.LIFT_SECONDS * 0.5)
	assert(atlas.lift[1] < 1.0 and atlas.lift[2] > 0.0)
	atlas.open_map(true)
	assert(atlas.hovered == -1 and atlas.lift[2] == 0.0)
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	print("OK: world landmarks, hover lift, stationary captions, trails, bridges and hit regions at overview and campus zoom")
	await snap("world")
	check_route_stops(stage)
	stage.destination = Vector2.INF
	atlas.open_map(true)
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	click_at(stage,atlas.position+atlas.AREA.position+atlas.landmark_rect(1).get_center())
	assert(not atlas.visible and stage.destination==stage.zones[0].gate)
	stage.hero.position = stage.GOJO-Vector2(220,0)
	wait_for_area(stage, 1, 350)
	atlas.open_map(true)
	click_at(stage, atlas.position + atlas.CAMPUS.get_center())
	click_at(stage, atlas.position + atlas.AREA.position + atlas.stop_center(1))
	assert(atlas.selected_stop == 1 and atlas.visible)
	click_at(stage, atlas.position + atlas.CONTINUE_BUTTON.get_center())
	assert(not atlas.visible and stage.destination == stage.zone.gate)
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
		for i in 12: stage.advance(1.0/60)
		for vertical in [-1,1]:
			var start: Vector2 = stage.hero.position
			stage.destination = start + Vector2(0,120*vertical)
			for i in 15: stage.advance(1.0/60)
			assert(signf(stage.hero.scale.x)==side)
			assert(stage.hero.position.x==start.x and signf(stage.hero.position.y-start.y)==vertical)
			assert(stage.hero.frame in [4,5,6,7])
			await snap("move%d_%d" % [side,vertical])
			for i in 16: stage.advance(1.0/60)
			assert(signf(stage.hero.scale.x)==side and stage.hero.frame==0)
	var initial := root.canvas_transform
	var width: float = stage.get_viewport_rect().size.x/initial.x.x
	var screen: Vector2 = stage.get_viewport_rect().size
	assert(is_equal_approx(width,minf(stage.MAP_SIZE.x,stage.VIEW_HEIGHT*screen.aspect())))
	assert(absf(stage.YARD.size.x/(stage.VIEW_HEIGHT*16.0/9.0)-1.31)<0.01)
	stage.destination = stage.constrain(Vector2(stage.hero.position.x,stage.MAP_SIZE.y))
	for i in 260: stage.advance(1.0/60)
	assert(stage.hero.position.y==stage.YARD.end.y)
	assert(root.canvas_transform.origin.y<initial.origin.y)
	await snap("pond")
	for corner in [Vector2.ZERO,stage.MAP_SIZE]:
		assert(stage.constrain(corner)==(stage.YARD.position if corner==Vector2.ZERO else Vector2(3324,1550)))
	stage.destination = stage.zones[0].gate-Vector2(345,0)
	for i in 370: stage.advance(1.0/60)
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
	for y in [stage.yard.position.y,stage.yard.end.y]:
		stage.destination = Vector2(arrival.x+250,y)
		for i in 300: stage.advance(1.0/60)
		assert(stage.hero.position.y==y)
		if y==stage.yard.position.y:
			assert(root.canvas_transform.origin.y==0)
			await snap("btop")
		else:
			assert(root.canvas_transform.origin.y==roundf(screen.y-stage.map_size.y*initial.x.x))
			await snap("bstream")
	for corner in [Vector2.ZERO,stage.map_size]:
		assert(stage.constrain(corner).is_equal_approx(stage.yard.position if corner==Vector2.ZERO else Vector2(3988.8,1860)))
	print("OK: map bounds, camera scale and vertical scrolling")
	stage.destination = stage.zones[1].gate
	wait_for_area(stage, 0, 290)
	assert(stage.map_index==0 and stage.get_node("Gojo").visible)
	assert(stage.hero.position.distance_to(stage.zones[0].gate)>200)
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	for i in 320: stage.advance(1.0/60)
	assert(stage.dialogue and stage.near_teacher())
	await snap("dialogue")
	event.position = stage.hud.close_at()*stage.hud.scale
	stage._unhandled_input(event)
	assert(not stage.dialogue)
	stage.hero.position = stage.GOJO+Vector2(145,0)
	stage.advance(1.0/60)
	await snap("scale")
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	assert(stage.dialogue)
	event.position = stage.hud.choice().get_center()*stage.hud.scale
	stage._unhandled_input(event)
	assert(stage.map_index==0 and not stage.dialogue)
	for i in 160: stage.advance(1.0/60)
	# A post in range but out of reach is approached before the swing.
	stage.cast(3)
	assert(stage.hero.action==-1 and stage.strike.pending==3 and stage.destination.is_finite())
	stage.strike.clear()
	stage.destination = Vector2.INF
	var entry: Vector2 = stage.hero.position
	var origin: Vector2 = stage.training_post_position-Vector2(130,0)
	for slot in [1,2,3]:
		event.position = stage.hud.skill_center(slot)*stage.hud.scale
		stage._unhandled_input(event)
		for i in 50:
			stage.advance(1.0/60)
			if slot==1:
				assert(stage.hero.position==(entry if i<4 else origin))
				if i==9:
					assert(stage.hero.frame == 3 and stage.get_node("Impact").visible)
					await snap("blink")
				if i==1: key(KEY_D,true)
				if i==3: await snap("flash")
				if i==26: await snap("finish")
				if i==18:
					assert(stage.hero.vanished() and stage.hero.connected)
					await snap("rush_punch")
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
	assert(stage.progress.exp == 365000 and HuntSave.new(stage.save_path).progress.exp == 365000)
	stage.cast(4)
	for i in 46:
		stage.advance(1.0/60)
		if i==30: await snap("aura")
	assert(stage.hero.buff>0)
	stage.hero.pose(stage.hero.cooldown(1), 0, false)
	stage.hero.position = stage.training_post_position+Vector2(170,260)
	stage.cast(1)
	for i in 48: stage.advance(1.0/60)
	assert(stage.hero.position==stage.training_post_position+Vector2(130,0) and stage.hero.scale.x<0)
	stage.hero.pose(stage.hero.cooldown(1), 0, false)
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for i in 48:
		stage.advance(1.0/60)
		assert(not stage.get_node("Impact").visible)
	assert(stage.hero.position==Vector2(1030,510) and stage.hero.action==-1)
	stage.hero.position = origin
	print("OK: stationary, left and right blink, range and buff")
	var choice := {0:origin+Vector2(450,0),1:origin-Vector2(315,0),2:origin+Vector2(0,280)}
	var look: Vector2 = stage.hero.blink_to_nearest(choice,stage.PROJECT,stage.constrain,1)
	assert(look==Vector2.LEFT and stage.hero.cut_primary==1 and stage.hero.cut_center==choice[1])
	assert(stage.hero.position==origin-Vector2(185,0))
	stage.hero.position = origin
	stage.hero.cut_radius = stage.combat.profile.slash_radius
	for i in 8:
		var edge: Vector2 = Vector2.from_angle(i*TAU/8)*stage.PROJECT*stage.hero.cut_radius
		assert(stage.hero.cut_contains(choice[1]+edge*0.99) and not stage.hero.cut_contains(choice[1]+edge*1.01))
	print("OK: slash centers on the nearest target and covers a projected circle")
	print("OK: travel, facing, NPC approach, close, map selection and training buttons")
	await check_punch(stage)
	await check_auto(stage)
	check_elite_loot()
	check_field_loot()
	check_gameplay_settings()
	await check_hud_upgrades()
	await check_options_panel()
	await check_forest(stage)
	check_respawn_rules(stage)
	var resumed = create_test_stage(stage.save_path)
	assert(resumed.training == 3 and resumed.progress.forest_complete)
	assert(resumed.level >= 2 and resumed.level == stage.level and resumed.progress.exp == stage.progress.exp)
	assert(resumed.max_life == roundi(1.1 * (100 + 12 * (resumed.level - 1))))
	assert(resumed.progress.free_points == 3 * (resumed.level - 1))
	assert(resumed.progress.inventory[resumed.Progress.CHARM] == 2)
	resumed.transfer()
	for actor in resumed.targets:
		actor.hp = 0
	resumed.advance(1.0/60)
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

# Letters are rasterized at their size on screen, whatever the window.
func check_hud_text(stage) -> void:
	var hud: CampusHUD = stage.hud
	assert(is_equal_approx(hud.get_viewport().oversampling_override, hud.scale.y))
	assert(hud.font == hud.shop.font and hud.font is FontFile)
	for letter in "ăâđêôơưẮẰẲẴẶẤẦẨẪẬÉÈẺẼẸẾỀỂỄỆÍÌỈĨỊÓÒỎÕỌỐỒỔỖỘỚỜỞỠỢÚÙỦŨỤỨỪỬỮỰÝỲỶỸỴ·›–×•":
		assert(hud.font.has_char(letter.unicode_at(0)), "Missing " + letter)
	for p in [Vector2(10.3, 20.7), Vector2(733.1, 95.9)]:
		var pixel: Vector2 = hud.crisp(p) * hud.scale
		assert(pixel.distance_to(pixel.round()) < 0.001 and hud.crisp(p).distance_to(p) * hud.scale.x < 0.75)
	for bar in [hud.LIFE_BAR, hud.ENERGY_BAR, hud.NAME_BAR]: assert(not bar.intersects(hud.target_frame()))
	print("OK: HUD letters match the screen resolution and cover Vietnamese")

func check_hud_art(stage) -> void:
	const Art := preload("res://world/ui/hud_art.gd")
	const Gear := preload("res://world/equipment/hunt_equipment.gd")
	var hud: CampusHUD = stage.hud
	var stats := hud.performance_rect()
	assert(Rect2(Vector2.ZERO, hud.size_ui()).encloses(stats))
	assert(stats.position.x < 20 and hud.size_ui().y - stats.end.y < 20)
	assert(not stats.intersects(hud.exp_bar()) and hud._server_ping_ms() == -1)
	assert(hud.exp_bar().size.x <= 320 and hud.exp_bar().size.y <= 20)
	assert(Rect2(Vector2.ZERO, hud.exp_bar().size).encloses(hud.EXP_TRACK))
	assert(hud.EXP_TRACK.get_center() == hud.exp_bar().size * 0.5)
	assert(hud.EXP_FILL.get_size() == hud.EXP_TRACK.size * 2)
	assert(is_equal_approx(hud.exp_bar().get_center().x, hud.size_ui().x * 0.5))
	var progress = stage.progress
	var saved := [progress.level, progress.exp, progress.exp_cents]
	progress.exp_cents = 0
	for sample in [[1, 0, "0,0%"], [1, 1, "<0,1%"], [11, 276400, "3,3%"], [80, 0, "100%"]]:
		progress.level = sample[0]
		progress.exp = sample[1]
		assert(hud.exp_percent(hud.exp_ratio()) == sample[2])
	progress.level = 79
	progress.exp = progress.exp_required - 1
	assert(hud.exp_percent(hud.exp_ratio()) == "99,9%")
	progress.level = saved[0]
	progress.exp = saved[1]
	progress.exp_cents = saved[2]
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
	var regions := {}
	var atlas := Rect2(Vector2.ZERO, Art.SHOP_GEAR.get_size())
	for row: Dictionary in Gear.ShopSets.pieces.values():
		var region := Art.shop_region(row)
		var style := [row.classes[0], row.slot, row.tier]
		assert(atlas.encloses(region) and region.has_area())
		assert(regions.get(region, style) == style)
		regions[region] = style
	assert(regions.size() == 54)
	print("OK: EXP bar and unique inventory, shop and currency artwork")

func give_supported_templates(gear) -> void:
	for id in gear.ITEMS:
		if id not in gear.owned and gear.supports(id, gear.class_id): give_gear(gear, id)

func check_professions(stage) -> void:
	const Gear := preload("res://world/equipment/hunt_equipment.gd")
	const Tip := preload("res://world/ui/inventory/campus_item_tooltip.gd")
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
	assert(colors.size() == 6 and Gear.CLASSES.size() == 4)
	for id in Gear.ITEMS:
		var item: Dictionary = Gear.ITEMS[id]
		assert(Gear.SLOTS.has(item.slot) and item.tier >= 0 and item.tier < Gear.RARITIES.size())
		for profession in item.get("classes", []):
			assert(Gear.CLASSES.has(profession))
		assert(not Gear.supports(id, &"unknown"))
	for profession in Gear.CLASSES:
		var gear := Gear.new(profession)
		give_supported_templates(gear)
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
	print("OK: three playable classes, support gear tag, six rarities and class eligibility")

func check_gear_filters(stage) -> void:
	var bag = stage.hud.bag
	var filters = bag.gear_filter
	var p: Vector2 = bag.origin()
	var used: int = stage.progress.used_slots
	var before: Dictionary = stage.progress.gear.equipped.duplicate()
	click_at(stage, filters.source_button(p, true).get_center())
	assert(bag.contents().size() == 15 and not bag.forging and bag.selected.is_empty())
	click_at(stage, filters.selector(p,filters.Menu.PROFESSION).get_center())
	await process_frame
	click_at(stage, filters.option(p, 1).get_center())
	assert(filters.profession == &"brawler" and bag.contents().size() == 12)
	click_at(stage, filters.selector(p,filters.Menu.PROFESSION).get_center())
	click_at(stage, filters.option(p, 2).get_center())
	click_at(stage, filters.selector(p,filters.Menu.RARITY).get_center())
	await process_frame
	click_at(stage, filters.option(p, 4).get_center())
	assert(bag.contents() == ["tengu", "fox_charm", "lotus_glove"])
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
	assert(full.progress.gear.restore_affixes(progress.gear.affixes, progress.gear.locks, progress.gear.bands))
	assert(full.checkpoint() == OK)
	var loaded := HuntSave.new(path)
	assert(loaded.load_error == OK and loaded.progress.used_slots == progress.used_slots)
	assert(loaded.progress.inventory == progress.inventory and loaded.progress.gear.owned == progress.gear.owned)
	for id in loaded.progress.collection.ENTRIES:
		assert(not loaded.progress.inventory.has(id))
	DirAccess.remove_absolute(path)
	print("OK: full bag survives save and reload without cosmetic entries")

# An open item menu covers nearby cells, so close it on blank space first.
func click_cell(stage, point: Vector2) -> void:
	click_at(stage, stage.hud.bag.origin() + Vector2(700, 640))
	click_at(stage, point)

func check_bag_layout(bag) -> void:
	var outer := Rect2(bag.origin(), bag.SIZE)
	var controls: Array[Rect2] = [bag.sort_button(), bag._scroll_track(), bag.close_button()]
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
	assert(bag.wallet_position().y + 40 <= bag.tab(0).position.y)
	for i in bag.visible_slots():
		var box: Rect2 = bag.cell(i)
		assert(outer.encloses(box) and bag.grid_rect().encloses(box) and box.has_area())
		# Five columns share each row, and five rows share each column.
		assert(box.position == Vector2(bag.cell(i % 5).position.x, bag.cell(i - i % 5).position.y))
		assert(i % 5 == 0 or box.position.x >= bag.cell(i - 1).end.x)
		assert(i < 5 or box.position.y >= bag.cell(i - 5).end.y)
		for control in controls:
			assert(not box.intersects(control))

func check_bag_hits(stage) -> void:
	var bag = stage.hud.bag
	var ids: Array = bag.contents()
	for i in bag.visible_slots():
		var index: int = bag.first_row * bag.COLUMNS + i
		var expected: String = ids[index] if index < ids.size() else ""
		var box: Rect2 = bag.cell(i).grow(-2)
		for point in [box.position, box.get_center(), box.end]:
			click_cell(stage, point)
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
	# Start from the same four pieces, independent of the previous boss drop.
	stage.progress.gear = stage.Progress.Gear.new(stage.class_id)
	for piece in ["jacket", "amulet", "gauntlets"]:
		give_gear(stage.progress.gear, piece)
	while stage.level < 9: stage.progress.restore_exp(stage.progress.exp_required)
	stage.max_life = stage.progress.max_life
	check_hud_text(stage)
	check_hud_art(stage)
	check_professions(stage)
	var gear = stage.progress.gear
	var bag = stage.hud.bag
	assert(gear.owned.has("wraps") and gear.owned.has("jacket") and gear.owned.has("amulet"))
	press_in_scene(stage, KEY_I)
	assert(bag.open and not stage.toggle_gear("unknown"))
	await process_frame
	assert(bag.selected.is_empty() and bag.first_row == 0 and bag.max_first_row() == 3)
	var panel = bag.character
	var hero_clock: float = stage.hero.clock
	assert(panel.rig != null and panel.rig.visible and panel.rig != stage.hero.rig)
	assert(panel.rig.is_visible_in_tree())
	var idle: Vector2 = panel.rig.neck()
	var foot: Vector2 = panel.rig.foot(0)
	stage.advance(0.4)
	assert(panel.rig.neck().distance_to(idle) > 0.1)
	assert(panel.rig.foot(0).distance_to(foot) < 0.001)
	assert(stage.hero.clock > hero_clock)
	var view := Rect2(Vector2.ZERO,stage.hud.size_ui())
	for side in bag.View.size():
		assert(view.encloses(bag.side_tab(side).grow(2)))
		assert(not bag.side_tab(side).intersects(bag.grid_rect()))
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
		assert(bag.hovered == id and not bag.pinned)
		collection.equipped[id] = bag.Collection.Item.new("Test", fixture_icons[i])
		assert(collection.icon_for(id) == fixture_icons[i] and collection.name_for(id) == "Test")
		for filter_id in bag.Filter.values():
			click_at(stage, bag.tab(filter_id).get_center())
			assert(id not in bag.contents())
			click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
			click_at(stage, slot.get_center())
			assert(bag.view == bag.View.ITEMS and bag.selected == id and bag.pinned)
			assert(bag.first_row >= 0 and bag.first_row <= bag.max_first_row())
			assert(not bag.sell_button().has_area() and not bag.action().has_area() and not bag.forge_button().has_area())
			await process_frame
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
		assert(item_count < bag.visible_slots())
		for index in range(item_count, bag.visible_slots()):
			hover_at(stage, bag.cell(index).get_center())
			assert(bag.hovered.is_empty())
			click_at(stage, bag.cell(index).get_center())
			assert(bag.selected.is_empty() and not bag.pinned)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	var extras: Array[String] = []
	var upgrades: int = stage.progress.bag_upgrades
	# The full base bag has seven rows. The cosmetic slots must not add another.
	stage.progress.bag_upgrades = 0
	fill_bag(stage.progress, extras, stage.progress.bag_capacity)
	assert(stage.progress.used_slots == 32 and bag.max_first_row() == 2 and bag.visible_slots() == 25)
	check_bag_hits(stage)
	var in_grid: Vector2 = bag.grid_rect().get_center()
	click_at(stage, in_grid, MOUSE_BUTTON_WHEEL_UP)
	assert(bag.first_row == 0)
	for i in 5: click_at(stage, in_grid, MOUSE_BUTTON_WHEEL_DOWN)
	assert(bag.first_row == 2 and bag.visible_slots() == 22)
	assert(bag.item_at(bag.cell(21).get_center()) == extras.back() and bag.item_at(bag.cell(22).get_center()).is_empty())
	check_bag_hits(stage)
	click_at(stage, bag.origin() + Vector2(200, 300), MOUSE_BUTTON_WHEEL_UP)
	assert(bag.first_row == 2)
	stage.progress.bag_upgrades = upgrades
	fill_bag(stage.progress, extras, stage.progress.bag_capacity)
	assert(stage.progress.used_slots == 40 and bag.max_first_row() == 3)
	var track: Rect2 = bag._scroll_track()
	click_at(stage, Vector2(track.get_center().x, track.end.y - 1))
	assert(bag.first_row == 3 and bag.visible_slots() == 25 and bag.item_at(bag.cell(24).get_center()) == extras.back())
	click_at(stage, Vector2(track.get_center().x, track.position.y))
	assert(bag.first_row == 0)
	for i in bag.Collection.ENTRIES.size():
		# The open menu covers the next cell.
		bag._clear_selection()
		click_at(stage, panel.collection_cell(bag.origin(), i).get_center())
		assert(bag.selected == bag.Collection.ENTRIES.keys()[i] and bag.pinned)
		assert(bag.first_row >= 0 and bag.first_row <= bag.max_first_row())
		await process_frame
	# Shard exchanges can exceed capacity, so the extra item must stay reachable.
	fill_bag(stage.progress, extras, stage.progress.bag_capacity + 1)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	for i in 6: click_at(stage, in_grid, MOUSE_BUTTON_WHEEL_DOWN)
	assert(stage.progress.used_slots == 41 and bag.first_row == 4 and bag.visible_slots() == 21)
	check_bag_hits(stage)
	click_cell(stage, bag.cell(20).get_center())
	assert(bag.selected == extras.back() and bag.pinned)
	check_full_bag_save(stage.progress)
	# Removing the only item on the last row scrolls back by one row.
	stage.progress.inventory.erase(extras.pop_back())
	bag.clear_empty_stack()
	assert(bag.first_row == 3 and bag.selected.is_empty() and not bag.pinned)
	assert(bag.item_at(bag.cell(24).get_center()) == extras.back())
	for extra in extras:
		stage.progress.inventory.erase(extra)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	assert(bag.first_row == 0 and stage.progress.used_slots == used)
	print("OK: cosmetics only in character slots, full and overfull bags remain accessible")
	var original: Array = bag.contents()
	click_at(stage, bag.cell(0).get_center())
	click_at(stage, bag.sort_button().get_center())
	assert(bag.sorted and not bag.pinned and bag.selected.is_empty())
	assert(gear.item(bag.contents()[0]).tier > gear.item("wraps").tier)
	click_at(stage, bag.sort_button().get_center())
	assert(not bag.sorted and original == bag.contents())
	print("OK: reversible bag sorting preserves inventory order")
	for filter_id in bag.Filter.values():
		click_at(stage, bag.tab(filter_id).get_center())
		assert(bag.first_row == 0 and bag.visible_slots() == 25)
		assert(bag.max_first_row() == (0 if filter_id == bag.Filter.GEAR else 3))
		check_bag_layout(bag)
		check_bag_hits(stage)
	click_at(stage, bag.tab(bag.Filter.ALL).get_center())
	hover_at(stage, bag.cell(0).get_center())
	assert(bag.hovered == "wraps" and not bag.pinned and gear.equipped.is_empty())
	hover_at(stage, bag.cell(19).get_center())
	stage.advance(0.5)
	assert(bag.hovered.is_empty())
	hover_at(stage, bag.cell(0).get_center())
	hover_at(stage, Vector2.ZERO)
	assert(bag.hovered.is_empty())
	# The menu stays inside the panel for every cell and hides the tooltip.
	for i in bag.visible_slots():
		var shown: String = bag.item_at(bag.cell(i).get_center())
		click_cell(stage, bag.cell(i).get_center())
		var buttons: Array[Rect2] = [bag.action(), bag.forge_button(), bag.sell_button()]
		for button in buttons:
			assert(not button.has_area() or Rect2(bag.origin(), bag.SIZE).encloses(button))
		assert(not buttons[0].intersects(buttons[1]) and not buttons[0].intersects(buttons[2]))
		if gear.can_toggle(shown, stage.level) if gear.is_gear(shown) else false:
			assert(buttons[0].has_area() and buttons[1].has_area() and not buttons[2].has_area())
	click_cell(stage, bag.cell(0).get_center())
	hover_at(stage, bag.cell(9).get_center())
	assert(bag.pinned and bag.selected == "wraps" and bag.hovered.is_empty() and gear.equipped.is_empty())
	click_at(stage, bag.cell(19).get_center())
	assert(not bag.pinned and bag.selected.is_empty())
	click_at(stage, in_grid, MOUSE_BUTTON_WHEEL_DOWN)
	assert(bag.first_row == 1)
	click_at(stage, bag.side_tab(bag.View.CHARACTER).get_center())
	assert(bag.view == bag.View.CHARACTER)
	click_at(stage, bag.side_tab(bag.View.ITEMS).get_center())
	assert(bag.first_row == 1 and bag.view == bag.View.ITEMS)
	await process_frame
	click_at(stage, in_grid, MOUSE_BUTTON_WHEEL_UP)
	assert(bag.first_row == 0)
	click_at(stage, bag.tab(1).get_center())
	assert(bag.contents() == gear.owned)
	print("OK: 5 by 5 icon grid, hover, item menu, deselect, scrolling and gear filter")
	var previous_hp: int = stage.life
	var base_hp: int = stage.max_life
	for id in ["wraps", "jacket", "amulet"]:
		click_cell(stage, bag.cell(gear.owned.find(id)).get_center())
		assert(bag.selected == id)
		click_at(stage, bag.action().get_center())
	assert(stage.max_life == base_hp + 18 and stage.life == previous_hp)
	assert(stage.progress.max_energy == 124 and gear.bonus("defense") == 1)
	assert(gear.bonus("attack") == 2)
	click_cell(stage, bag.cell(gear.owned.find("gauntlets")).get_center())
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
	give_supported_templates(gear)
	assert(gear.owned.size() == 12 and gear.SLOTS.size() == 6)
	for id in ["headband", "tabi", "jade_ring", "tengu", "wing_boots", "ruby_ring"]:
		click_cell(stage, bag.cell(gear.owned.find(id)).get_center())
		click_at(stage, bag.action().get_center())
		assert(gear.equipped[gear.item(id).slot] == id)
	assert(gear.equipped.size() == 6 and gear.bonus("attack") == 8)
	assert(stage.max_life == base_hp + 18 and stage.progress.max_energy == 124 and gear.bonus("defense") == 4)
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
	click_cell(stage, panel.equipped_cell(bag.origin(), 0).get_center())
	assert(bag.view == bag.View.ITEMS and bag.filter == bag.Filter.GEAR)
	assert(bag.selected == gear.equipped.head and bag.pinned)
	for slot in ["head", "feet", "ring"]:
		click_cell(stage, panel.equipped_cell(bag.origin(), gear.SLOTS.keys().find(slot)).get_center())
		click_at(stage, bag.action().get_center())
	assert(gear.equipped.size() == 3)
	print("OK: twelve drops and starting items, six simultaneous slots, replacement, bonuses and reload")
	stage.life = base_hp + 18
	stage.energy = 120
	for id in ["jacket", "amulet"]:
		click_cell(stage, panel.equipped_cell(bag.origin(), gear.SLOTS.keys().find(gear.item(id).slot)).get_center())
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
	click_cell(stage, bag.cell(bag.contents().find(Economy.HP)).get_center())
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
	# Class factor 1.1, then the gauntlets add 5 attack and a 10% line.
	var rating := lerpf(10.0, 100.0, (stage.level - 1) / 79.0)
	assert(stage.targets[0].hp == stage.targets[0].max_hp - roundi((rating * 1.1 + 5) * 1.1))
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
	# The 4 HP hit meets a level 9 guard, which is capped at 60%.
	assert(stage.life == hp_before - 2)
	assert(stage.hero.reaction.kind == Hero.ReactionPose.Kind.HIT)
	print("OK: equipment drops, bag tabs, slots, swap, stats, damage, removal, rollback and reload")

func check_batch_enhancement() -> void:
	var path := test_dir + "/forge_batch.cfg"
	var save := HuntSave.new(path)
	var p := save.progress
	var economy := Economy.new()
	var rules := Economy.Gear.RULES
	assert(is_equal_approx(rules.probability(12, 5), 0.8839709375))
	var wins := PackedInt32Array([1, 1, 1, 1, 1])
	p.gear.levels["wraps"] = 12
	p.yen = 550
	p.inventory[Economy.STONE] = 24
	economy.enhance_rolls(save, "wraps", wins)
	assert(p.yen == 550 and p.inventory[Economy.STONE] == 24 and p.gear.levels.wraps == 12)
	p.yen = 549
	p.inventory[Economy.STONE] = 25
	economy.enhance_rolls(save, "wraps", wins)
	assert(p.yen == 549 and p.inventory[Economy.STONE] == 25 and p.gear.levels.wraps == 12)
	p.yen = 550
	economy.enhance_rolls(save, "wraps", PackedInt32Array([1, 1]))
	assert(p.yen == 550 and p.inventory[Economy.STONE] == 25 and p.gear.levels.wraps == 12)
	var last := PackedInt32Array([100, 100, 100, 100, 35])
	var misses := PackedInt32Array([36, 36, 100, 100, 100])
	for rolls: PackedInt32Array in [wins, last, misses]:
		p.gear.levels["wraps"] = 12
		p.yen = 550
		p.inventory[Economy.STONE] = 25
		economy.enhance_rolls(save, "wraps", rolls)
		var expected := 12 if rolls == misses else 13
		assert(p.gear.levels.wraps == expected and p.yen == 0 and not p.inventory.has(Economy.STONE))
		var loaded := HuntSave.new(path).progress
		assert(loaded.gear.levels.wraps == expected and loaded.yen == 0 and not loaded.inventory.has(Economy.STONE))
	DirAccess.remove_absolute(path)
	var blocked := HuntSave.new(test_dir + "/missing/forge_batch.cfg")
	var progress := blocked.progress
	var id := give_gear(progress.gear, "jacket")
	progress.gear.levels[id] = 4
	progress.yen = 150
	progress.inventory[Economy.STONE] = 10
	var before: Dictionary = progress.gear.affixes[id].duplicate()
	assert(economy.enhance_rolls(blocked, id, wins) == Economy.SAVE_ERROR)
	assert(progress.gear.levels[id] == 4 and progress.gear.affixes[id] == before)
	assert(progress.yen == 150 and progress.inventory[Economy.STONE] == 10)
	print("OK: five rolls, one level at most, full price, reload and rollback")

func check_enhancement(stage) -> void:
	check_batch_enhancement()
	const Effect := preload("res://world/equipment/gear_effect.gd")
	const Gear := preload("res://world/equipment/hunt_equipment.gd")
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
	click_cell(stage, bag.cell(bag.contents().find("jacket")).get_center())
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
	assert(hud.over_target(hud.target_center()) and hud.over_target(hud.target_center() + Vector2(0, 28)))
	assert(not hud.over_target(view.end - Vector2.ONE) and not hud.over_target(hud.key_rect(0).get_center()))
	# The two round buttons stay on screen, apart from each other and from the skills.
	for center in [hud.auto_center(), hud.target_center()]:
		assert(view.encloses(Rect2(center, Vector2.ZERO).grow(hud.BUTTON_RADIUS + 5)))
		for step in 24:
			var rim: Vector2 = center + Vector2.from_angle(step * TAU / 24) * (hud.BUTTON_RADIUS + 1)
			assert(hud.over_auto(rim) != hud.over_target(rim))
			for i in stage.bindings.SKILL_SLOTS + 1: assert(not hud.over_skill(i, rim))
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
	stage.advance(1.0/60)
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
	for i in 24: stage.advance(1.0/60)
	assert(stage.movement.facing == -1 and posts[0].hp == posts[0].max_hp)
	assert(posts[1].hp == posts[1].max_hp - 11 and stage.selected_target == 1)
	press_in_scene(stage, KEY_TAB)
	stage.cast(1)
	for i in 6: stage.advance(1.0/60)
	assert(stage.hero.cut_primary == 2 and stage.hero.position == posts[2].position + Vector2(130, 0))
	for i in 42: stage.advance(1.0/60)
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
	stage.transfer(stage.FOREST_BOSS)
	assert(stage.targets.back().boss)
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

func check_live_combat_with_panels() -> void:
	var stage := create_test_stage(test_dir + "/live_panels.cfg")
	var hud := stage.hud
	var bar := hud.shortcuts
	stage.hero.position = stage.training_post_position - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.hero.cooldowns[1] = 2.0
	var target: CampusGame.Encounters.Target = stage.targets[0]
	var starting_hp := target.hp
	click_at(stage, bar.menu(hud, bar.Menu.SHOP).get_center())
	assert(stage.shop_open)
	var position_before := stage.hero.position
	key(KEY_D, true)
	key(KEY_SPACE, true)
	stage.advance(1.0 / 60)
	key(KEY_SPACE, false)
	key(KEY_D, false)
	assert(stage.hero.position == position_before and stage.hero.action < 0)
	assert(stage.hero.cooldown(1) < 2.0)
	press_in_scene(stage, KEY_ESCAPE)
	stage.toggle_auto()
	var was_expanded := hud.expanded
	click_at(stage, hud.quest_panel.ICON.get_center())
	assert(hud.expanded != was_expanded and stage.auto_enabled)
	stage.settings.values.hp = 100
	stage.life = stage.max_life - 20
	stage.progress.inventory[Economy.HP] = 1
	click_at(stage, bar.menu(hud, bar.Menu.SHOP).get_center())
	stage.advance(1.0 / 60)
	assert(not stage.progress.inventory.has(Economy.HP))
	for i in 90: stage.advance(1.0 / 60)
	assert(stage.shop_open and stage.auto_enabled and target.hp < starting_hp)
	press_in_scene(stage, KEY_ESCAPE)
	press_in_scene(stage, KEY_M)
	assert(hud.atlas.visible and stage.auto_enabled)
	stage.stop_auto(true)
	stage.transfer(1)
	stage.hero.position = stage.targets.back().home - Vector2(128, 0)
	stage.life = 1
	stage.safe_time = 0.0
	hud.atlas.open_map()
	for i in 240:
		stage.advance(1.0 / 60)
		if stage.revival.waiting: break
	assert(stage.life == 0 and stage.revival.waiting and not hud.atlas.visible)
	click_at(stage, hud.revival_panel.button(hud, false).get_center())
	assert(stage.map_index == 0 and not stage.revival.waiting)
	stage.free()
	print("OK: quest HUD, live Auto and cooldowns in shop, movement input isolation and defeat with map open")

func shop_order(stage: CampusGame, id: String) -> void:
	var shop := stage.hud.shop
	var catalog := shop.catalog
	var index := catalog.products.find(id)
	assert(index >= 0)
	click_at(stage, shop.origin() + catalog.cell(index).get_center())
	assert(catalog.selected == id)
	click_at(stage, shop.origin() + catalog.BUY.get_center())

func check_drilling() -> void:
	const Gear := preload("res://world/equipment/hunt_equipment.gd")
	var path := test_dir + "/drilling.cfg"
	var stage := create_test_stage(path)
	stage.layout()
	var progress := stage.progress
	var gear := progress.gear
	var gem := Gear.GEMS.make_id("crit", 1)
	var first := "wraps"
	var copy := give_gear(gear, "wraps")
	var bag := stage.hud.bag
	var forge := stage.hud.forge
	var gems := forge.gems
	var at := forge.preview_origin()
	var accept := gems.action(at, false).get_center()
	var hole := gems.slot_button(at, 0).get_center()
	var price := gear.drill_price(copy)
	progress.inventory[gem] = 2
	progress.yen = price - 1
	bag.toggle()
	click_at(stage, bag.cell(bag.contents().find(copy)).get_center())
	assert(bag.selected == copy)
	click_at(stage, bag._action_rect(bag.ItemAction.GEMS).get_center())
	assert(not bag.open and forge.open and forge.gem_mode and forge.selected == copy)
	click_at(stage, hole)
	assert(gems.drilling and gear.socket_count(copy) == 0)
	click_at(stage, accept)
	assert(progress.yen == price - 1 and gear.socket_count(copy) == 0)
	progress.yen = price
	click_at(stage, gems.action(at, true).get_center())
	assert(not gems.drilling and progress.yen == price)
	click_at(stage, hole)
	click_at(stage, forge.cell(forge.items.find(first)).get_center())
	assert(forge.selected == first and not gems.drilling)
	click_at(stage, forge.cell(forge.items.find(copy)).get_center())
	click_at(stage, hole)
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage, accept)
	assert(gems.drilling and gear.drilled.is_empty() and progress.yen == price)
	stage.save.load_error = OK
	click_at(stage, accept)
	assert(not gems.drilling and gear.socket_count(copy) == 1 and gear.socket_count(first) == 0)
	click_at(stage, accept)
	assert(gear.sockets.is_empty() and progress.inventory[gem] == 2)
	assert(progress.yen == 0 and gear.can_drill(copy) and copy not in gear.salvage_candidates(5))
	click_at(stage, hole)
	assert(not gems.drilling)
	click_at(stage, gems.gem_row(at, 0).get_center())
	click_at(stage, accept)
	assert(gear.sockets[copy][0] == gem and progress.inventory[gem] == 1)
	var saved := HuntSave.new(path)
	assert(saved.load_error == OK and saved.progress.gear.socket_count(copy) == 1)
	assert(saved.progress.gear.sockets[copy][0] == gem and saved.progress.yen == 0)
	progress.yen = Gear.GEMS.cost(gem)
	click_at(stage, accept)
	assert(not gear.sockets.has(copy) and progress.inventory[gem] == 2 and gear.socket_count(copy) == 1)
	var seal := give_gear(gear, Gear.with_tier("jade_ring", 5))
	assert(Gear.rarity(seal).name == "Thần thoại" and Gear.template(seal) == "jade_ring")
	forge.toggle()
	forge.show_gems(seal)
	assert(gear.socket_count(seal) == 3 and Gear.socket_limit(seal) == 6)
	assert(gems.slot_button(at, 5).end.x <= at.x + 500)
	click_at(stage, gems.slot_button(at, 5).get_center())
	assert(not gems.drilling)
	click_at(stage, gems.slot_button(at, 3).get_center())
	assert(gems.drilling and gems.selected_slot == 3)
	gear.drilled[seal] = 2
	click_at(stage, gems.slot_button(at, 5).get_center())
	assert(gems.drilling and gems.selected_slot == 5 and gear.drill_chance(seal) == 25)
	click_at(stage, forge.mode_button(false).get_center())
	assert(not gems.drilling and not forge.gem_mode)
	stage.free()
	print("OK: drill from bag, cancel, rollback, duplicate items, gem, reload, removal and sixth socket")

func check_remote_shop() -> void:
	var path := test_dir + "/remote_shop.cfg"
	var stage := create_test_stage(path)
	stage.transfer(stage.FOREST)
	stage.layout()
	var hud := stage.hud
	var bar := hud.shortcuts
	var shop := hud.shop
	var catalog := shop.catalog
	var here := stage.hero.position
	stage.progress.yen = 500
	click_at(stage, bar.menu(hud, bar.Menu.SHOP).get_center())
	assert(stage.shop_open and not stage.near_vendor() and not stage.approaching)
	var origin := shop.origin()
	var viewport := Rect2(Vector2.ZERO, hud.size_ui())
	for i in catalog.LABELS.size():
		var rect := catalog.side_tab(i)
		rect.position += origin
		assert(viewport.encloses(rect))
		click_at(stage, rect.get_center())
		assert(catalog.tab == i and not catalog.products.is_empty())
	assert(catalog.products == [Economy.REVIVE, Economy.BAG])
	click_at(stage, origin + catalog.side_tab(catalog.Tab.SUPPLIES).get_center())
	assert(catalog.products == Economy.POTIONS)
	click_at(stage, origin + catalog.MAXIMUM.get_center())
	assert(catalog.quantity == 16 and catalog.total_price() == 480)
	click_at(stage, origin + catalog.MORE.get_center())
	click_at(stage, origin + catalog.BUY.get_center())
	assert(stage.progress.yen == 500 and not stage.progress.inventory.has(Economy.HP))
	click_at(stage, origin + catalog.cell(1).get_center())
	assert(catalog.quantity == 1)
	click_at(stage, origin + catalog.MORE.get_center())
	click_at(stage, origin + catalog.BUY.get_center())
	assert(stage.progress.yen == 450 and stage.progress.inventory[Economy.CE] == 2)
	assert(stage.hero.position == here and not stage.destination.is_finite() and not stage.approaching)
	click_at(stage, origin + catalog.side_tab(catalog.Tab.GEAR).get_center())
	assert(catalog.products.size() == 6)
	var first: String = catalog.products[0]
	assert(catalog.band == 1 and Economy.Gear.item(first).slot == "hands")
	click_at(stage, origin + catalog.band_button(1).get_center())
	assert(catalog.band == 10 and catalog.selected != first)
	click_at(stage, origin + catalog.BUY.get_center())
	assert(stage.progress.yen == 450 and catalog.purchased.is_empty())
	click_at(stage, origin + catalog.band_button(0).get_center())
	shop_order(stage, first)
	var copy := catalog.purchased
	assert(copy != "wraps" and copy in stage.progress.gear.owned)
	click_at(stage, origin + catalog.BAG.get_center())
	assert(not stage.shop_open and hud.bag.open and hud.bag.selected == copy)
	assert(stage.progress.gear.equipped.hands == copy)
	assert(HuntSave.new(path).progress.gear.equipped.hands == copy)
	stage.free()
	DirAccess.remove_absolute(path)
	print("OK: remote shop tabs, quantities, wallet, no movement and equipping the exact purchase after reload")

func check_panel_keys() -> void:
	var stage := create_test_stage(test_dir + "/panel_keys.cfg")
	var hud := stage.hud
	var bag := hud.bag
	for key in [KEY_B, KEY_I]:
		press_in_scene(stage, key)
		assert(bag.open and bag.view == bag.View.ITEMS)
		press_in_scene(stage, KEY_C)
		assert(bag.open and bag.view == bag.View.CHARACTER)
		press_in_scene(stage, key)
		assert(bag.open and bag.view == bag.View.ITEMS)
		press_in_scene(stage, key)
		assert(not bag.open)
	press_in_scene(stage, KEY_C)
	assert(bag.open and bag.view == bag.View.CHARACTER)
	press_in_scene(stage, KEY_C)
	assert(not bag.open)
	press_in_scene(stage, KEY_K)
	assert(hud.lessons.open)
	press_in_scene(stage, KEY_K)
	assert(not hud.lessons.open)
	for toggle in [hud.forge.toggle, hud.shop.toggle, func(): press_in_scene(stage, KEY_M)]:
		toggle.call()
		for key in [KEY_C, KEY_B, KEY_K, KEY_I]: press_in_scene(stage, key)
		assert(not bag.open and not hud.lessons.open)
		assert(hud.forge.open or stage.shop_open or hud.atlas.visible)
		toggle.call()
	stage.free()
	print("OK: B/I, C and K switch, close and respect the active panel")

func check_shortcuts(stage) -> void:
	var hud = stage.hud
	var bar = hud.shortcuts
	var view := Rect2(Vector2.ZERO, hud.size_ui())
	assert(bar.Menu.keys() == ["SKILLS", "SHOP", "BAG", "CHARACTER", "ENHANCE", "GAMEPLAY", "SETTINGS", "ACTIVITIES", "HANDBOOK"])
	assert(bar.NAMES == ["Kỹ năng", "Cửa hàng", "Túi đồ", "Nhân vật", "Cường hóa", "Thiết lập", "Cài đặt", "Hoạt động", "Cẩm nang"])
	var menus: Array[Rect2] = []
	for index in bar.Menu.size():
		var box: Rect2 = bar.menu(hud, index)
		var hitbox: Rect2 = bar.menu_hitbox(box)
		assert(not hud.target_frame().intersects(hitbox))
		# Four icons share the strip above the minimap.
		assert(is_equal_approx(box.get_center().y, bar.menu(hud, 0 if index < bar.BAND else bar.BAND).get_center().y))
		assert(bar.band(hud).encloses(box) == (index < bar.BAND) and bar.bounds(hud).encloses(hitbox))
		assert(view.encloses(hitbox) and not hitbox.intersects(hud.minimap_frame()))
		assert(hitbox.has_point(bar.label_point(hud, index)))
		assert(hud.font.get_string_size(bar.NAMES[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= hitbox.size.x)
		for other in menus: assert(not hitbox.intersects(bar.menu_hitbox(other)))
		menus.append(box)
	var hp: Rect2 = hud.shop.quick_button(0)
	var ce: Rect2 = hud.shop.quick_button(1)
	assert(hp.end.x < ce.position.x and ce.end.x < hud.skill_center(8).x - hud.skill_radius(8) - 9)
	assert(is_equal_approx(hp.get_center().y, hud.skill_center(8).y))
	for box in [hp, ce]:
		assert(view.encloses(box.grow(10)))
		for i in stage.bindings.SKILL_SLOTS + 1: assert(not hud.over_skill(i, box.get_center()))
		click_at(stage, box.get_center())
	assert(not stage.destination.is_finite() and stage.hero.action == -1)
	click_at(stage, bar.label_point(hud, bar.Menu.BAG) - Vector2(0, 6))
	assert(hud.bag.open and hud.bag.filter == hud.bag.Filter.ALL and hud.bag.view == hud.bag.View.ITEMS)
	press_in_scene(stage, KEY_ESCAPE)
	click_at(stage, menus[bar.Menu.CHARACTER].get_center())
	assert(hud.bag.open and hud.bag.filter == hud.bag.Filter.ALL)
	assert(hud.bag.character.rig.visible and hud.bag.view == hud.bag.View.CHARACTER)
	press_in_scene(stage, KEY_C)
	assert(not stage.near_teacher())
	click_at(stage, menus[bar.Menu.SKILLS].get_center())
	assert(hud.lessons.open and not stage.shop_open and not hud.bag.open)
	await process_frame
	press_in_scene(stage, KEY_ESCAPE)
	assert(not hud.lessons.open and not stage.dialogue)
	assert(not stage.destination.is_finite() and stage.hero.action == -1)
	click_at(stage, menus[bar.Menu.SHOP].get_center())
	assert(stage.shop_open and not stage.dialogue)
	var balance: int = stage.progress.yen
	stage.progress.yen = 500
	click_at(stage, hud.shop.origin() + hud.shop.catalog.cell(1).get_center())
	assert(hud.shop.catalog.selected == Economy.CE)
	assert(stage.progress.yen == 500 and not stage.progress.inventory.has(Economy.HP))
	stage.progress.yen = balance
	for key in [KEY_I, KEY_M, KEY_SPACE, KEY_Q]: press_in_scene(stage, key)
	assert(not hud.bag.open and not hud.atlas.visible and not stage.auto_enabled and stage.hero.action == -1)
	var before: float = stage.clock
	stage.advance(1.0/60)
	assert(stage.clock > before)
	await process_frame
	press_in_scene(stage, KEY_ESCAPE)
	assert(not stage.shop_open and not stage.dialogue and not stage.destination.is_finite())
	print("OK: two-row HUD shortcuts, skills, potion spacing, bag, character, remote browsing and shop input")

func check_economy(stage) -> void:
	var shop = stage.hud.shop
	var items = stage.progress.inventory
	# Isolate shop/UI fixtures from the random forest rewards.
	stage.progress.yen = 200
	items[Economy.SHARD] = 16
	items[Economy.STONE] = 4
	var before: int = stage.progress.yen
	stage.load_ground()
	stage.economy.rng.seed = 3
	var mob = stage.targets[0]
	mob.echo_damage = mob.hp
	mob.echo_timer = 0.01
	stage.advance(1.0/60)
	assert(mob.hp == 0 and stage.progress.yen == before)
	assert(stage.loot.piles.size() == 1 and stage.loot.piles[0].items.get(Economy.YEN, 0) == 10)
	mob.take_hit(1)
	assert(stage.loot.piles.size() == 1)
	stage.hero.position = mob.position
	for i in 20: stage.advance(1.0/60)
	assert(stage.progress.yen == before + 10 and stage.loot.piles.is_empty())
	stage.transfer(stage.FOREST_BOSS)
	var boss = stage.targets[0]
	hit_for_max_hp(boss)
	assert(stage.progress.yen == before + 10)
	stage.hero.position = boss.position
	for i in 20: stage.advance(1.0/60)
	assert(HuntSave.new(stage.save_path).progress.yen == before + 60)
	stage.transfer(0)
	stage.targets[0].take_hit(999)
	assert(stage.loot.piles.is_empty() and stage.progress.yen == before + 60)
	print("OK: ground loot, echo kill, manual pickup, no duplicate or training rewards")

	stage.hero.position = stage.MAKI + Vector2(150, 0)
	press_in_scene(stage, KEY_F)
	press_in_scene(stage, KEY_B)
	assert(stage.hud.bag.open and not stage.shop_open and not stage.dialogue)
	press_in_scene(stage, KEY_B)
	click_maki_service(stage, shop.Service.BUY)
	assert(not shop.quest_open and not shop.exchanging)
	assert(stage.shop_open and not stage.dialogue and stage.near_vendor())
	await process_frame
	var viewport := Rect2(Vector2.ZERO, stage.hud.size_ui())
	assert(viewport.encloses(Rect2(shop.origin(), shop.PANEL)))
	assert(not stage.hud.lessons.entry().intersects(stage.hud.choice()))
	var catalog = shop.catalog
	assert(catalog.products.size() == 10)
	for index in catalog.products.size():
		var box: Rect2 = catalog.cell(index)
		assert(Rect2(Vector2.ZERO, shop.PANEL).encloses(box) and not box.intersects(catalog.DETAIL))
		for previous in index:
			assert(not box.intersects(catalog.cell(previous)))
	assert(catalog.DETAIL.encloses(catalog.BUY) and not catalog.BAG.intersects(catalog.BUY))
	print("OK: four-column shop, separate cards, detail and purchase controls")
	var bag = stage.hud.bag
	var shards: int = items[Economy.SHARD]
	shop_order(stage, Economy.HP)
	shop_order(stage, Economy.CE)
	assert(stage.progress.yen == before + 5 and items[Economy.HP] == 1 and items[Economy.CE] == 1)
	# Empty slots must not trigger either a sale or a purchase.
	click_at(stage, shop.origin() + catalog.cell(11).get_center())
	stage.sell_from_bag(Economy.HP)
	assert(items[Economy.HP] == 1 and stage.progress.yen == before + 5)
	press_in_scene(stage, KEY_ESCAPE)
	press_in_scene(stage, KEY_I)
	assert(bag.open and not stage.shop_open)
	click_cell(stage, bag.cell(bag.contents().find(Economy.STONE)).get_center())
	assert(not bag.sell_button().has_area())
	click_cell(stage, bag.cell(bag.contents().find(Economy.SHARD)).get_center())
	assert(Rect2(bag.origin(), bag.SIZE).encloses(bag.sell_button()))
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards and stage.progress.yen == before + 5 and bag.notice == Economy.SAVE_ERROR)
	stage.save.load_error = OK
	click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards - 1 and stage.progress.yen == before + 13)
	click_at(stage, bag.tab(bag.Filter.SUPPLIES).get_center())
	click_cell(stage, bag.cell(bag.contents().find(Economy.HP)).get_center())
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
	click_cell(stage, bag.cell(bag.contents().find(Economy.CE)).get_center())
	assert(bag.sell_button().has_area() and not bag.sell_button().intersects(bag.action()))
	click_cell(stage, bag.cell(bag.contents().find(Economy.SHARD)).get_center())
	for i in 5:
		click_at(stage, bag.sell_button().get_center())
	assert(items[Economy.SHARD] == shards - 6 and stage.progress.yen == before + 68)
	press_in_scene(stage, KEY_I)
	print("OK: bag-only sales, vendor range, rollback, repeated sales and last item")
	click_maki_service(stage, shop.Service.BUY)
	shop_order(stage, Economy.HP)
	assert(stage.progress.bag_capacity == 32)
	var balance: int = stage.progress.yen
	var used: int = stage.progress.used_slots
	shop_order(stage, Economy.BAG)
	assert(stage.progress.yen == balance - 200 and stage.progress.bag_capacity == 40)
	assert(stage.progress.used_slots == used and not items.has(Economy.BAG))
	assert(HuntSave.new(stage.save_path).progress.bag_capacity == 40)
	click_at(stage, shop.origin() + catalog.cell(3).get_center())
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
	for tick in 181: stage.advance(1.0/60)
	stage.energy = 10
	press_in_scene(stage, KEY_G)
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

# Clicks a skill in the open skill window, then its learn button.
func learn_in_panel(stage: CampusGame, slot: int) -> void:
	click_at(stage, stage.hud.lessons.row(slot).get_center())
	click_at(stage, stage.hud.lessons.learn_button().get_center())

func check_skill_mastery() -> void:
	const Lessons := preload("res://world/progression/campus_lessons.gd")
	var rules := HuntSave.Progress.GROWTH
	var powers := {"flash_cut": [4, 2], "double_hit": [3, 2], "black_flash": [8, 4], "energy_buff": [10, 5]}
	assert(rules.mastery_needed("domain", 1) == 0)
	for id: String in powers:
		assert(rules.mastery_needed(id, 0) == 0 and rules.mastery_needed(id, rules.MAX_SKILL_LEVEL) == 0)
		var lessons := Lessons.new()
		assert(not lessons.practice(id) and lessons.mastery.is_empty() and lessons.power(id) == 0)
		lessons.levels[id] = 1
		assert(lessons.power(id) == 0)
		for rank in range(1, 10):
			var goal := lessons.mastery_needed(id)
			assert(goal == rules.mastery_steps[id][rank - 1] and goal > 1)
			if goal > 2: lessons.mastery[id] = goal - 2
			# One use short keeps the level. The next one raises it and empties the bar.
			while lessons.mastery.get(id, 0) < goal - 1: assert(not lessons.practice(id))
			assert(lessons.level_for(id) == rank and lessons.practice(id))
			assert(lessons.level_for(id) == rank + 1 and lessons.mastery.is_empty())
			assert(lessons.power(id) == powers[id][0] + (rank - 1) * powers[id][1])
		assert(not lessons.practice(id) and lessons.level_for(id) == 10 and lessons.mastery.is_empty())
	for steps in [[], [5], [5, 6, 7, 8, 9, 10, 11, 12], [5, 5, 7, 8, 9, 10, 11, 12, 13], [0, 6, 7, 8, 9, 10, 11, 12, 13]]:
		var bad = rules.duplicate(true)
		bad.mastery_steps["flash_cut"] = PackedInt32Array(steps)
		assert(not bad.validation_error().is_empty())
	var missing = rules.duplicate(true)
	missing.mastery_steps.erase("flash_cut")
	assert(not missing.validation_error(["flash_cut"]).is_empty() and rules.validation_error(Lessons.LESSONS.keys()).is_empty())
	var progress := HuntSave.Progress.new()
	var total := 0
	for level in range(1, 12): total += rules.required_exp(level)
	progress._gain_exp(total)
	assert(progress.level == 12 and progress.lessons.levels.is_empty())
	assert(progress._reward(rules.required_exp(12), 0, func(): return ERR_CANT_CREATE) == ERR_CANT_CREATE)
	assert(progress.level == 12 and progress.exp == 0)
	print("OK: mastery bars of four skills to level 10, power, cap, invalid bars and reward rollback")

func check_skill_learning() -> void:
	const Lessons := preload("res://world/progression/campus_lessons.gd")
	var saves := [0]
	var good := func():
		saves[0] += 1
		return OK
	var fail := func(): return ERR_CANT_CREATE
	for id: String in Lessons.LESSONS:
		var lessons := Lessons.new()
		var step: int = Lessons.LESSONS[id].step
		var level: int = maxi(1, Lessons.LESSONS[id].min_character_level)
		var count: int = saves[0]
		assert(not lessons.is_learned(id) and lessons.level_for(id) == 0)
		assert(not lessons.can_learn(step - 1, id, level) and lessons.learn(step - 1, id, good, level) == ERR_UNAVAILABLE)
		if level > 1: assert(not lessons.can_learn(step, id, level - 1) and lessons.learn(step, id, good, level - 1) == ERR_UNAVAILABLE)
		assert(lessons.levels.is_empty() and saves[0] == count)
		assert(lessons.can_learn(step, id, level) and lessons.learn(step, id, fail, level) == ERR_CANT_CREATE)
		assert(lessons.levels.is_empty())
		assert(lessons.learn(step, id, good, level) == OK and lessons.level_for(id) == 1 and saves[0] == count + 1)
		assert(lessons.learn(step, id, good, level) == ERR_UNAVAILABLE and saves[0] == count + 1)
	assert(Lessons.new().learn(4, "domain", good) == ERR_UNAVAILABLE)
	print("OK: eight skills learned once, quest and level gates, unknown skill and failed save")

func check_mastery_in_combat() -> void:
	var stage := create_test_stage(test_dir + "/mastery.cfg")
	var lessons := stage.progress.lessons
	stage.training = 3
	lessons.levels.clear()
	# A skill that is not learned costs nothing and never starts.
	for slot in range(1, 5):
		stage.hud.shop.message = ""
		stage.cast(slot)
		assert(stage.hero.action == -1 and stage.queued_skill == 0 and stage.energy == stage.progress.max_energy)
		assert(stage.hero.cooldown(slot) == 0 and stage.skill_title(slot) in stage.hud.shop.message)
	learn_all(stage)
	# The straw dummy teaches the moves but gives no mastery.
	skill_hit(stage, 1)
	stage.hero.cooldowns.fill(0.0)
	stage.cast(4)
	assert(lessons.mastery.is_empty())
	for i in 90: stage.advance(1.0 / 60)
	stage.transfer(1)
	for target in stage.targets.slice(1): target.hp = 0
	stage.safe_time = 100.0
	var slots := {1: "flash_cut", 2: "double_hit", 3: "black_flash"}
	for slot: int in slots:
		lessons.mastery.clear()
		skill_hit(stage, slot)
		assert(lessons.mastery == {slots[slot]: 1})
	# A miss is not practice. The aura counts only during a fight.
	lessons.mastery.clear()
	stage.stop_auto(true)
	stage.hero.action = -1
	stage.combat.engaged = 0.0
	stage.hero.cooldowns.fill(0.0)
	stage.energy = stage.progress.max_energy
	stage.cast(4)
	assert(stage.hero.action == 6 and lessons.mastery.is_empty())
	stage.hero.action = -1
	stage.hero.cooldowns.fill(0.0)
	stage.energy = stage.progress.max_energy
	stage.combat.engaged = 3.0
	stage.cast(4)
	assert(lessons.mastery == {"energy_buff": 1})
	# The use that fills the bar raises the level and saves at once.
	lessons.mastery["black_flash"] = lessons.mastery_needed("black_flash") - 1
	stage.practice(3)
	assert(lessons.level_for("black_flash") == 2 and not lessons.mastery.has("black_flash"))
	assert(HuntSave.new(stage.save_path).progress.lessons.level_for("black_flash") == 2)
	assert("lên cấp 2" in stage.hud.shop.message)
	stage.practice(1)
	assert(stage.exp_save_in > 0)
	# Auto fights with what is learned.
	var auto = stage.auto_combat
	lessons.levels.erase("double_hit")
	for slot in range(0, 5):
		assert(auto._can_cast(stage.hero, slot, 1000.0, lessons) == (slot != 2 and stage.hero.cooldown(slot) <= 0))
	stage.free()
	print("OK: unlearned skills blocked, mastery only from real fights, level-up, instant save and Auto")

# A new player follows Gojo's exercise with the skill window and the quest list only.
func check_first_lessons() -> void:
	var stage := create_test_stage(test_dir + "/first-lessons.cfg")
	var hud := stage.hud
	var quest = hud.quest_panel
	var lessons := stage.progress.lessons
	lessons.levels.clear()
	hud.expanded = true
	var goal := Vector2(quest.LIST.position.x + 40, quest.LIST.position.y + 10)
	assert(not hud.lessons.has_news() and stage.training == 0)
	stage.progress.tutorial.accept_training()
	for step in [[1, 1, "flash_cut", "Đấm áp sát"], [2, 3, "black_flash", "Hắc Thiểm"]]:
		assert(stage.training == step[0] and hud.lessons.has_news())
		hud.lessons._announced.erase(step[2])
		hud.lessons.announce()
		assert(step[3] in hud.shop.message)
		# Each skill is announced once.
		hud.shop.message = ""
		hud.lessons.announce()
		assert(hud.shop.message.is_empty())
		assert(quest.objectives(stage)[0] == "Học %s · Kỹ năng" % step[3])
		assert(hud.click(goal) and hud.lessons.open and hud.lessons.selected == step[1])
		click_at(stage, hud.lessons.learn_button().get_center())
		assert(lessons.level_for(step[2]) == 1 and not hud.lessons.has_news())
		press_in_scene(stage, KEY_ESCAPE)
		assert(not hud.lessons.open and quest.objectives(stage)[0] != "Học %s · Kỹ năng" % step[3])
		skill_hit(stage, step[1])
	assert(stage.training == 3 and lessons.mastery.is_empty())
	assert(lessons.can_learn(stage.progress.lesson_step, "double_hit") and not lessons.can_learn(stage.progress.lesson_step, "energy_buff"))
	stage.progress.forest_complete = true
	assert(lessons.can_learn(stage.progress.lesson_step, "energy_buff"))
	var saved := HuntSave.new(stage.save_path).progress
	assert(saved.tutorial.progress == 3 and saved.lessons.levels == {"flash_cut": 1, "black_flash": 1})
	stage.free()
	print("OK: first lessons from the quest list, learning, straw dummy, notices and save")

func check_skill_saves() -> void:
	const Lessons := preload("res://world/progression/campus_lessons.gd")
	var path := test_dir + "/skills.cfg"
	var save := HuntSave.new(path)
	save.progress.level = 12
	save.progress.earned_points = 33
	save.progress.lessons.levels.assign({"flash_cut": 4, "energy_buff": 1, "black_flash": 10})
	save.progress.lessons.mastery.assign({"flash_cut": 300, "energy_buff": 5})
	assert(save.checkpoint() == OK)
	var loaded := HuntSave.new(path)
	assert(loaded.load_error == OK and loaded.progress.lessons.snapshot() == save.progress.lessons.snapshot())
	assert(loaded.progress.lessons.level_for("double_hit") == 0)
	# The first format listed skills at rank II. Level 12 had earned 14 more points.
	var config := ConfigFile.new()
	assert(config.load(path) == OK)
	config.set_value("campus_progress", "lessons", ["flash_cut", "black_flash"])
	assert(config.save(path) == OK)
	var old := HuntSave.new(path)
	for i in 2:
		assert(old.load_error == OK and old.progress.lessons.mastery.is_empty())
		assert(old.progress.lessons.levels == {"flash_cut": 5, "black_flash": 4})
		assert(old.checkpoint() == OK)
		old = HuntSave.new(path)
	# The second format kept a purse of points. Open skills become learned, spare points are never lost.
	var kept := Lessons.new()
	assert(kept.restore({"earned": 16, "levels": {"flash_cut": 5, "black_flash": 2, "double_hit": 2, "energy_buff": 2}}, 11, 4))
	assert(kept.levels == {"flash_cut": 5, "black_flash": 3, "double_hit": 2, "energy_buff": 2})
	assert(kept.mastery == {"double_hit": 30})
	assert(kept.restore({"earned": 0, "levels": {}}, 1, 0) and kept.levels.is_empty())
	assert(kept.restore({"earned": 0, "levels": {}}, 1, 2) and kept.levels == {"flash_cut": 1, "black_flash": 1})
	assert(kept.restore({"earned": 500, "levels": {}}, 80, 4) and kept.mastery.is_empty())
	# The old formats only knew the first four skills. The later ones are learned in the game.
	for id: String in Lessons.LESSONS: assert(kept.level_for(id) == (0 if Lessons.LESSONS[id].min_character_level > 0 else 10))
	# A bar that a later version makes shorter stays just below full.
	assert(kept.restore({"levels": {"black_flash": 1}, "mastery": {"black_flash": 999}}, 12, 4))
	assert(kept.mastery == {"black_flash": kept.mastery_needed("black_flash") - 1})
	var broken := [null, "flash_cut", 3, ["flash_cut", "flash_cut"], ["unknown"], [2], {}, {"earned": 5}, {"levels": {}},
		{"earned": -1, "levels": {}}, {"earned": 1.5, "levels": {}}, {"earned": 900000, "levels": {}},
		{"earned": 9, "levels": []}, {"earned": 9, "levels": {"unknown": 2}}, {"earned": 9, "levels": {"flash_cut": 1}},
		{"earned": 99, "levels": {"flash_cut": 11}}, {"earned": 9, "levels": {"flash_cut": 2.0}},
		{"earned": 5, "levels": {"flash_cut": 4}},
		{"mastery": {}}, {"levels": [], "mastery": {}}, {"levels": {}, "mastery": []}, {"levels": {"unknown": 1}, "mastery": {}},
		{"levels": {"flash_cut": 0}, "mastery": {}}, {"levels": {"flash_cut": 11}, "mastery": {}}, {"levels": {"flash_cut": 1.0}, "mastery": {}},
		{"levels": {}, "mastery": {"flash_cut": 1}}, {"levels": {"flash_cut": 10}, "mastery": {"flash_cut": 1}},
		{"levels": {"flash_cut": 1}, "mastery": {"flash_cut": -1}}, {"levels": {"flash_cut": 1}, "mastery": {"flash_cut": 1.5}},
		{"levels": {"flash_cut": 1}, "mastery": {2: 1}}]
	var before := kept.snapshot()
	for data in broken:
		assert(not kept.restore(data, 12, 4))
		assert(kept.snapshot() == before)
	for data in [broken[17], broken.back()]:
		config.set_value("campus_progress", "lessons", data)
		assert(config.save(path) == OK)
		assert(HuntSave.new(path).load_error == ERR_INVALID_DATA)
	DirAccess.remove_absolute(path)
	print("OK: skill level and mastery save, both old formats converted once and 30 corrupt forms rejected")

# Lands one skill on the first target from a fresh state.
func skill_hit(stage: CampusGame, slot: int, buffed := false) -> int:
	var target = stage.targets[0]
	target.reset()
	target.max_hp = 100000
	target.hp = target.max_hp
	stage.hero.action = -1
	stage.hero.buff = 5.0 if buffed else 0.0
	stage.hero.position = target.position - Vector2(125, 0)
	stage.movement.facing = 1
	stage.energy = stage.progress.max_energy
	stage.hero.cooldowns.fill(0.0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.cast(slot)
	assert(stage.hero.action == slot + 2)
	for i in 150: stage.advance(1.0 / 60)
	return target.max_hp - target.hp

func skill_damage(stage: CampusGame, slot: int, level: int, buffed: bool) -> int:
	learn_all(stage)
	stage.progress.lessons.levels[String(stage.combat.profile.skill_slots[slot])] = level
	if buffed: stage.progress.lessons.levels["energy_buff"] = level
	return skill_hit(stage, slot, buffed)

func check_skill_damage() -> void:
	var stage := create_test_stage(test_dir + "/skill-damage.cfg")
	stage.training = 3
	var action: Array[int] = stage.combat.profile.action_damage
	var echo: int = stage.combat.profile.echo_damage
	for buffed in [false, true]:
		for level in [1, 2, 3, 10]:
			var step: int = maxi(level - 2, 0)
			var learned := int(level > 1)
			# Level 1 attack is 1.1 times the base rating.
			var factor: float = 1.1 * (1.3 + learned * (0.1 + step * 0.05) if buffed else 1.0)
			var flash := learned * (4 + step * 2)
			var double := learned * (3 + step * 2)
			var black := learned * (8 + step * 4)
			assert(skill_damage(stage, 1, level, buffed) == roundi((action[3] + flash) * factor))
			assert(skill_damage(stage, 2, level, buffed) == roundi((action[4] + double) * factor) + roundi((echo + double) * factor))
			assert(skill_damage(stage, 3, level, buffed) == roundi((action[5] + black) * factor))
	stage.free()
	print("OK: skill damage at level 1, 2, 3 and 10, both beats and cursed energy")

func check_skill_panel() -> void:
	var stage := create_test_stage(test_dir + "/skill-panel.cfg")
	var hud := stage.hud
	var panel = hud.lessons
	var lessons := stage.progress.lessons
	var frame := Rect2(hud.shop.origin(), hud.shop.PANEL)
	var font: Font = hud.shop.font
	var detail: Rect2 = panel.detail()
	assert(frame.encloses(detail) and detail.encloses(panel.learn_button()))
	assert(not detail.intersects(hud.shop.close_button()) and not panel.learn_button().intersects(panel.branch_button(0)))
	assert(detail.encloses(panel.branch_button(0)) and detail.encloses(panel.branch_button(1)))
	assert(not panel.branch_button(0).intersects(panel.branch_button(1)))
	for slot in range(1, 5):
		var row: Rect2 = panel.row(slot)
		assert(frame.encloses(row) and not row.intersects(detail))
		assert(not row.intersects(hud.shop.close_button()))
		if slot > 1:
			assert(row.position.x == panel.row(slot - 1).position.x)
			assert(row.position.y >= panel.row(slot - 1).end.y)
		var id := String(stage.combat.profile.skill_slots[slot])
		var lesson: Dictionary = lessons.LESSONS[id]
		# Row text runs from 122 to the level column, detail text from 146 and branch notes from 20.
		var texts := [[lesson.title, 23, 216], [lesson.goal, 18, 290], [lesson.title, 30, 420], [lesson.note, 19, 424],
			["Mở khi: " + lesson.goal, 19, 560], [lesson.effect, 19, 208]]
		var options := stage.progress.branch_options(id)
		for key: String in options:
			texts.append([options[key].label, 19, 253])
			texts.append([options[key].note, 18, 548])
		for entry in texts:
			assert(font.get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, entry[1]).x <= entry[2], entry[0])
		for goal in stage.progress.GROWTH.mastery_steps[id]:
			var bar := "%s / %s" % [hud.grouped(goal - 1), hud.grouped(goal)]
			assert(font.get_string_size(bar, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < 280)
	assert(hud.grouped(0) == "0" and hud.grouped(999) == "999" and hud.grouped(1000) == "1.000" and hud.grouped(1234567) == "1.234.567")
	lessons.levels.clear()
	panel.toggle()
	learn_in_panel(stage, 3)
	assert(lessons.levels.is_empty() and not panel.has_news())
	panel.toggle()
	stage.training = 3
	stage.progress.forest_complete = true
	lessons.levels["flash_cut"] = 1
	# The window opens on the first skill that can be learned.
	panel.toggle()
	assert(panel.has_news() and panel.selected == 2)
	click_at(stage, panel.row(3).position + Vector2(20, 20))
	assert(panel.selected == 3 and lessons.levels.size() == 1)
	for i in 3: learn_in_panel(stage, 3)
	assert(lessons.level_for("black_flash") == 1 and lessons.levels.size() == 2)
	assert(HuntSave.new(stage.save_path).progress.lessons.level_for("black_flash") == 1)
	# Branch buttons do nothing below the branch level and choose one branch at it.
	click_at(stage, panel.branch_button(0).get_center())
	assert(stage.progress.skill_branches.is_empty())
	lessons.levels["black_flash"] = stage.progress.BUILDS.branch_level
	click_at(stage, panel.branch_button(1).get_center())
	assert(stage.progress.skill_branches.size() == 1)
	click_at(stage, panel.branch_button(0).get_center())
	assert(stage.progress.skill_branches.black_flash == stage.progress.branch_options("black_flash").keys()[1])
	stage.free()
	print("OK: skill rows, detail texts, learn button, mastery bars, branches and saved levels")

func check_npc_services() -> void:
	var stage := create_test_stage(test_dir + "/services.cfg")
	var panel = stage.hud.lessons
	var shop = stage.hud.shop
	var progress = stage.progress
	var items = progress.inventory
	stage.hero.position = stage.GOJO - Vector2(150,0)
	press_in_scene(stage, KEY_F)
	press_in_scene(stage, KEY_B)
	assert(stage.hud.bag.open and not stage.dialogue and not stage.shop_open)
	press_in_scene(stage, KEY_B)
	click_npc(stage, stage.GOJO)
	for k in [KEY_F, KEY_B, KEY_C, KEY_K]: press_in_scene(stage,k)
	assert(stage.dialogue and stage.speaker == stage.Npc.TEACHER and not panel.open and not stage.hud.bag.open)
	click_at(stage,panel.entry().get_center())
	assert(panel.open)
	progress.lessons.levels.clear()
	click_at(stage,panel.row(1).get_center())
	click_at(stage,panel.learn_button().get_center())
	assert(progress.lessons.levels.is_empty() and not panel.has_news())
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
	assert(panel.has_news())
	learn_in_panel(stage, 1)
	learn_in_panel(stage, 1)
	learn_in_panel(stage, 2)
	assert(progress.lessons.level_for("flash_cut") == 1 and progress.lessons.levels.size() == 1)
	stage.training = 3
	learn_in_panel(stage, 4)
	assert(progress.lessons.levels.size() == 1)
	progress.forest_complete = true
	stage.save.load_error = ERR_CANT_CREATE
	learn_in_panel(stage, 2)
	assert(progress.lessons.levels.size() == 1 and panel.message == "Chưa lưu được. Hãy thử lại.")
	stage.save.load_error = OK
	for i in [2,3,4]: learn_in_panel(stage, i)
	assert(not panel.has_news())
	assert(HuntSave.new(stage.save_path).progress.lessons.levels.size() == 4)
	press_in_scene(stage, KEY_ESCAPE)
	assert(not panel.open and stage.dialogue)
	press_in_scene(stage, KEY_ESCAPE)
	print("OK: Gojo lessons, quest gates, duplicate protection, rollback and reload")

	items[Economy.SHARD] = 13
	shop.toggle()
	# The shop only sells. Exchange and side quests stay with Maki.
	assert(not shop.exchanging and not shop.quest_open)
	click_at(stage,shop.action_button(0).get_center())
	assert(items[Economy.SHARD] == 13 and not items.has("cloud_imprint"))
	shop.toggle()
	stage.hero.position = stage.SPAWN
	click_npc(stage,stage.MAKI)
	for i in 240: stage.advance(1.0/60)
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
	click_cell(stage, bag.cell(bag.contents().find("cloud_imprint")).get_center())
	stage.save.load_error = ERR_CANT_CREATE
	click_at(stage,bag.action().get_center())
	assert(items["cloud_imprint"] == 1 and progress.tools.remaining() == 0)
	stage.save.load_error = OK
	click_at(stage,bag.action().get_center())
	assert(not items.has("cloud_imprint") and progress.combat_bonus("attack") == 5)
	click_cell(stage, bag.cell(bag.contents().find("glasses_imprint")).get_center())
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
	assert(not hud.buff_rect().intersects(hud.quest_panel.PANEL) and hud.click(hud.buff_rect().get_center()))
	assert(hud.buff_rect().position.y > hud.NAME_BAR.end.y)
	hud.expanded = false
	stage.hero.position = stage.training_post_position - Vector2(130,0)
	stage.movement.facing = 1
	progress.lessons.levels["double_hit"] = 2
	progress.lessons.levels["energy_buff"] = 2
	stage.hero.buff = 10
	stage.hero.cast(2)
	stage.hero.elapsed = stage.hero.impact_time()
	stage.check_hit()
	assert(stage.targets[0].hp == stage.targets[0].max_hp-roundi((13+3)*1.6*1.4))
	assert(stage.targets[0].echo_damage == roundi((18+3)*1.6*1.4))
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
	for i in 2:
		shop_order(stage, Economy.REVIVE)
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
	stage.advance(1.0/60)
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
	for i in 60: stage.advance(1.0/60)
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

func check_distant_npc_click(stage: CampusGame, id: CampusGame.Npc) -> void:
	var npc := stage.npcs[id]
	stage.hero.position = npc.feet + Vector2(-400, 60)
	assert(not stage.in_npc_range(id))
	assert(stage.npc_at(npc.feet - Vector2(0, 180)) == id)
	assert(stage.npc_at(npc.hitbox.end) == -1)
	click_npc(stage, npc.feet)
	assert(stage.approaching and stage.npc_target == id)
	for tick in 120:
		stage.advance(1.0 / 60)
		if not stage.approaching: break
	assert(not stage.approaching and stage.in_npc_range(id) and stage.speaker == id)

func check_board_arrival(stage: CampusGame, index: int) -> void:
	var target := stage.INSTRUCTORS[index]
	assert(stage.approaching and stage.npc_target == target)
	for tick in 420:
		stage.advance(1.0 / 60)
		if stage.dialogue: break
	assert(stage.dialogue and stage.speaker == target)
	for id in stage.INSTRUCTORS: assert(stage.in_npc_range(id) == (id == target))
	press_in_scene(stage, KEY_ESCAPE)

func check_instructors() -> void:
	var stage := create_test_stage(test_dir + "/instructors.cfg")
	var hud := stage.hud
	var menu := hud.activities
	var station := stage.KAWASAKI
	assert(stage.map_index == 0 and stage.INSTRUCTOR_AREA == station)
	for id in stage.INSTRUCTORS: assert(not stage.npcs.has(id))
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.progress.story.chapter = 2
	stage.progress.story.step = stage.Story.Step.REPORT
	assert(stage.zone_locked(station))
	var shortcut := hud.shortcuts.menu(hud, hud.shortcuts.Menu.ACTIVITIES).get_center()
	click_at(stage, shortcut)
	click_at(stage, menu.origin() + menu.ACTION.get_center())
	assert(menu.open and stage.route_target < 0 and not stage.destination.is_finite())
	click_at(stage, menu.close_button().get_center())
	assert(not menu.open)
	stage.approach_instructor(1)
	assert(stage.route_target < 0 and not stage.approaching and not stage.destination.is_finite())
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.approach_instructor(1)
	assert(stage.route_target == station)
	press_in_scene(stage, KEY_ESCAPE)
	assert(stage.route_target < 0 and not stage.approaching and not stage.destination.is_finite())
	click_at(stage, shortcut)
	assert(menu.open)
	click_at(stage, menu.origin() + menu.row(2).get_center())
	click_at(stage, menu.origin() + menu.ACTION.get_center())
	assert(not menu.open and stage.map_index == 0 and stage.route_target == station)
	assert(stage.destination == stage.zone.gate_to(stage.FOREST).at)
	check_walk_until_arrival(stage, station, "Activity board from Tokyo to Kawasaki")
	check_board_arrival(stage, 2)
	for i in stage.INSTRUCTORS.size():
		var id := stage.INSTRUCTORS[i]
		var resident := stage.npcs[id]
		assert(resident.area == station and hud.service_label(resident) == stage.EVENTS[i])
		assert(resident.sprite.visible and resident.shadow.visible and stage.constrain(resident.feet) == resident.feet)
		assert(resident.feet.y - stage.zone.walk_y.x < resident.hitbox.size.y * 0.5)
		for gate in stage.zone.gates:
			assert(resident.feet.distance_to(gate.at) > 320 and resident.feet.distance_to(gate.arrival) > 300)
		for other in stage.npcs.values():
			if other != resident: assert(not resident.hitbox.intersects(other.hitbox))
		check_distant_npc_click(stage, id)
		assert(stage.dialogue and not menu.open)
		press_in_scene(stage, KEY_ESCAPE)
		click_npc(stage, resident.feet)
		assert(stage.dialogue and stage.speaker == id and not stage.approaching)
		click_at(stage, hud.choice().get_center())
		assert(not stage.dialogue and menu.open and menu.selected == i)
		press_in_scene(stage, KEY_B)
		assert(menu.open and not hud.bag.open)
		var next := (i + 1) % stage.INSTRUCTORS.size()
		click_at(stage, menu.origin() + menu.row(next).get_center())
		click_at(stage, menu.origin() + menu.ACTION.get_center())
		assert(not menu.open)
		check_board_arrival(stage, next)
	stage.transfer(0)
	for id in stage.INSTRUCTORS: assert(not stage.npcs.has(id))
	stage.free()
	print("OK: three Kawasaki instructors, near and distant clicks, S04 lock, cancellation and walk from Tokyo")

func check_haven_services() -> void:
	var stage := create_test_stage(test_dir + "/haven_services.cfg")
	var hud := stage.hud
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.progress.story.chapter = stage.progress.story.chapters.size() - 1
	stage.progress.story.step = stage.Story.Step.COMPLETE
	for area in [12, 15, 19, 23, 27]:
		stage.transfer(area)
		assert(stage.map_index == area and stage.npcs.size() == 6)
		for id in [stage.Npc.MEDIC, stage.Npc.TUTOR]:
			var resident := stage.npcs[id]
			for gate in stage.zone.gates:
				assert(resident.feet.distance_to(gate.at) > 320 and resident.feet.distance_to(gate.arrival) > 300)
			for other in stage.npcs.values():
				if other != resident: assert(not resident.hitbox.intersects(other.hitbox))
			check_distant_npc_click(stage, id)
			if id == stage.Npc.MEDIC:
				stage.life = 1
				stage.energy = 0
				click_at(stage, hud.choice().get_center())
				assert(stage.life == stage.max_life and stage.energy == stage.progress.max_energy)
				click_at(stage, hud.service_button(1).get_center())
			else:
				click_at(stage, hud.choice().get_center())
				assert(hud.lessons.open and not stage.dialogue)
				press_in_scene(stage, KEY_ESCAPE)
				stage.open_npc(id)
				click_at(stage, hud.service_button(1).get_center())
				assert(hud.handbook.open and not stage.dialogue)
				press_in_scene(stage, KEY_ESCAPE)
				assert(not hud.handbook.open)
	stage.free()
	print("OK: healing, skills, handbook and clear gates in five havens")

func check_dungeon_panel() -> void:
	var stage := create_test_stage(test_dir + "/dungeons.cfg")
	var hud := stage.hud
	var panel := hud.dungeons
	# The camera can bring a resident behind the minimap or the top buttons. The name then moves below the feet.
	var zoom := hud.scale * (810.0 / stage.VIEW_HEIGHT)
	var coordinator := stage.npcs[stage.Npc.COORDINATOR]
	var head := coordinator.feet - Vector2(0, 212)
	for spot in [hud.size_ui() * 0.5, hud.shortcuts.bounds(hud).get_center(), hud.minimap_frame().get_center()]:
		root.canvas_transform = Transform2D(0, zoom, 0, spot * hud.scale - head * zoom)
		assert((hud.npc_name_position(coordinator).y > coordinator.feet.y) == (spot != hud.size_ui() * 0.5))
		assert(is_equal_approx(hud.npc_name_position(coordinator).x, coordinator.feet.x))
	# At the edge of the screen the whole name stays readable.
	var half := hud.font.get_string_size(coordinator.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * 0.5
	for edge in [20.0, hud.size_ui().x - 20.0]:
		root.canvas_transform = Transform2D(0, zoom, 0, Vector2(edge, 400) * hud.scale - head * zoom)
		var middle: Vector2 = root.canvas_transform * hud.npc_name_position(coordinator)
		assert(middle.x - half * zoom.x > 0 and middle.x + half * zoom.x < hud.get_viewport_rect().size.x)
	root.canvas_transform = Transform2D(0, zoom, 0, hud.minimap_frame().get_center() * hud.scale - head * zoom)
	hud.hide()
	assert(hud.npc_name_position(coordinator).y < coordinator.feet.y - 195)
	hud.show()
	stage.layout()
	check_distant_npc_click(stage, stage.Npc.COORDINATOR)
	assert(panel.visible and not stage.dialogue)
	var origin := (hud.size_ui() - panel.SIZE) * 0.5
	click_at(stage, origin + panel.CLOSE)
	assert(not panel.visible)
	click_npc(stage, stage.IJICHI)
	assert(panel.visible and not stage.dialogue)
	await process_frame
	var before := stage.clock
	var balance := stage.progress.yen
	for i in panel.BANDS.size():
		click_at(stage, origin + panel.row(i).get_center())
		stage.advance(1.0/60)
		assert(panel.visible and panel.selected == i and stage.map_index == 0)
	assert(stage.clock > before and stage.progress.yen == balance)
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
	print("OK: dungeon selection and close without freezing gameplay, spending or transfer")

func check_player_domain_ui() -> void:
	var original := root.size
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		var stage := create_megumi_stage("domain_ui_%d.cfg" % size.x)
		var p := stage.progress
		var hud := stage.hud
		var panel := hud.dungeons
		p.level = 40
		p.earned_points = 39 * p.GROWTH.points_per_level
		p.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
		p.story.chapter = p.story.index_of("s09")
		p.story.step = p.story.Step.REPORT
		stage.hero.position = stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60)
		stage.megumi.enter()
		stage.layout()
		click_at(stage, hud.skill_center(8))
		assert(hud.lessons.open and hud.lessons.selected == 8 and not p.domain.unlocked)
		press_in_scene(stage, KEY_ESCAPE)
		panel.open(stage.level)
		var origin := (hud.size_ui() - panel.SIZE) * .5
		var action := origin + panel.ACTION.get_center()
		click_at(stage, origin + panel.tab_rect(panel.Tab.DOMAIN).get_center())
		assert(panel.tab == panel.Tab.DOMAIN and not hud.has_domain())
		p.domain.shards = 40
		click_at(stage, action)
		assert(not p.domain.unlocked and p.domain.shards == 40)
		p.story.chapter = p.story.index_of("s10")
		p.story.step = p.story.Step.OFFER
		p.domain.shards = 39
		click_at(stage, action)
		assert(not p.domain.unlocked and p.domain.shards == 39)
		p.domain.shards = 40
		click_at(stage, action)
		assert(hud.has_domain() and p.domain.shards == 0)
		assert(not hud.over_auto(hud.skill_center(8)))
		await process_frame
		click_at(stage, origin + panel.tab_rect(panel.Tab.TOURNAMENT).get_center())
		assert(panel.tab == panel.Tab.TOURNAMENT)
		await process_frame
		click_at(stage, action)
		assert(not panel.visible and stage.dungeons.tournament and stage.dungeons.waves == 3)
		stage.energy = p.max_energy
		var farm := stage.megumi
		if size.y == 720:
			assert(stage.bindings.assign_skill(1, 8) == OK and stage.bindings.assign_key(0, KEY_Z) == OK)
			press_in_scene(stage, KEY_Z)
		else: click_at(stage, hud.skill_center(8))
		assert(farm.action == farm.DOMAIN and not stage.domain_fx.visible)
		assert(stage.energy == p.max_energy - farm.DOMAIN_COST)
		for frame in 135: stage.advance(1.0 / 60.0)
		assert(farm.domain_left > 0 and stage.domain_fx.visible)
		assert(stage.domain_fx.position == farm.domain_center and stage.domain_fx._surge < .1)
		await process_frame
		var remaining := farm.domain_cooldown
		stage.dungeons.leave(stage)
		assert(not stage.domain_fx.visible and stage.megumi.domain_cooldown == remaining)
		assert(not p.domain.tournament_open())
		stage.free()
	root.size = original
	print("OK: domain exchange, tournament, remapped key, slot 8, pulse and exit at 720p and 1080p")

func check_tournament_loot() -> void:
	var stage := create_megumi_stage("tournament_loot.cfg")
	var progress := stage.progress
	progress.level = 45
	progress.earned_points = (progress.level - 1) * progress.GROWTH.points_per_level
	progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	progress.story.chapter = progress.story.index_of("s10")
	progress.story.step = progress.story.Step.OFFER
	stage.hero.position = stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60)
	var dungeons := stage.dungeons
	assert(dungeons.enter_tournament(stage))
	var balance := progress.yen
	var roll_state := stage.economy.rng.state
	for i in dungeons.waves:
		var boss: ForestCurse = stage.targets[i]
		assert(boss.boss and boss.hp > 0)
		boss.hp = (boss.max_hp >> 1) + 1
		boss.take_hit(1)
		assert(boss.hp > 0 and boss.hp * 2 <= boss.max_hp)
		boss.take_hit(boss.max_hp * 2)
		assert(boss.hp == 0 and stage.loot.piles.is_empty() and stage.economy.rng.state == roll_state)
		dungeons.tick(stage, 1.0 / 60)
	assert(dungeons.won and progress.yen == balance + dungeons.current().yen)
	assert(progress.domain.shards == dungeons.tournament_reward())
	dungeons.leave(stage)
	assert(dungeons.enter(stage, dungeons.band_for_level(stage.level)))
	stage.encounters.call_wave(dungeons.waves - 1)
	for actor: ForestCurse in stage.targets:
		if actor.boss: actor.take_hit(actor.max_hp)
	assert(stage.loot.piles.size() == 1)
	dungeons.leave(stage)
	stage.transfer(stage.FOREST_BOSS)
	stage.targets[0].take_hit(stage.targets[0].max_hp)
	assert(stage.loot.piles.size() == 1)
	stage.free()
	print("OK: tournament pays on victory only, dungeon and forest bosses still drop loot")

func check_splash_fx() -> void:
	var stage := create_test_stage(test_dir + "/splash.cfg")
	var fx := stage.splash_fx
	stage.combat.splash.emit(Vector2.ONE, 145.0)
	fx.tick(.2)
	stage.combat.splash.emit(Vector2.ZERO, 145.0)
	assert(fx._impacts.size() == 2 and fx._impacts[0].extent == stage.PROJECT * 145.0)
	fx.tick(.2)
	assert(fx._impacts.size() == 1 and fx._impacts[0].origin == Vector2.ZERO)
	stage.load_ground()
	assert(fx._impacts.is_empty())
	stage.free()
	print("OK: overlapping splash effects expire independently and clear on transfer")

func check_enemy_effects() -> void:
	const FX := preload("res://characters/enemies/enemy_fx.gd")
	assert(FX.FRAMES == 16)
	for sheet: Texture2D in [FX.ORB, FX.WAVE, FX.BURST, FX.SPARK]:
		var bounds := Rect2(Vector2.ZERO, sheet.get_size())
		for frame in FX.FRAMES:
			var rect := FX.region(sheet, frame)
			assert(bounds.encloses(rect) and rect.has_area())
			for other in frame:
				assert(not rect.intersects(FX.region(sheet, other)))
	assert(FX.cursor(1.0, true) == 0 and FX.cursor(0.99, true) > 15)
	assert(FX.cursor(-0.1, false) == 0 and FX.cursor(1.1, false) == 15)
	var skills := StoryCurse.Skills.new()
	var palm := Vector2(-171, -191)
	for fps: int in [30, 60, 120]:
		var last := -1.0
		for tick in fps + 1:
			var t := float(tick) / fps
			var phase := FX.cursor(t, false)
			assert(phase > last and phase - last <= 1.0)
			last = phase
		for lane in range(-2, 3):
			var direction := skills.ray(lane) * Vector2(1, 0.42)
			var previous := palm
			for tick in fps + 1:
				var point := skills.bolt_position(palm, direction, float(tick) / fps)
				assert(point.x <= previous.x and point.is_finite())
				previous = point
			assert(previous.is_equal_approx(direction * skills.FAN_RANGE - Vector2(0, 88)))
	print("OK: 64 FX frames, contact, loop, fade and bolt travel at 30/60/120 Hz")

func check_boss_title() -> void:
	var original := root.size
	var stage := create_test_stage(test_dir + "/boss_title.cfg")
	var boss := stage.encounters.sukuna
	var hud := stage.hud
	# Exercise the minimap overlap at the east edge independently of the patrol route.
	var east := Vector2(3820, 824)
	stage.jump_to(stage.progress.sukuna.AREA, east - Vector2(170, 0))
	var label := boss.level_label(boss.BossFX.DOMAIN_TITLES[&"sukuna"])
	var baseline := boss.boss_meter_y - 68.0
	var half := hud.font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x * 0.5 + 7.0
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		stage.layout()
		hud.collapsed = false
		boss.position = boss.home
		assert(boss.name_offset(hud.font, label, 30, baseline, boss.field.minimap_bounds.call()) == 0.0)
		boss.position = east
		var offset := boss.name_offset(hud.font, label, 30, baseline, boss.field.minimap_bounds.call())
		assert(offset < 0.0)
		var right := root.canvas_transform * (boss.global_position + Vector2(offset + half, baseline))
		assert(right.x <= hud.minimap_frame().position.x * hud.scale.x)
		assert(boss.name_offset(hud.font, label, 30, baseline + 200, hud.minimap_world_bounds()) == 0.0)
		hud.collapsed = true
		assert(boss.name_offset(hud.font, label, 30, baseline, hud.minimap_world_bounds()) == 0.0)
	stage.free()
	root.size = original
	print("OK: Sukuna title clears the expanded minimap and stays centered when collapsed at 720p and 1080p")

func check_boss_shots() -> void:
	const FX := ForestCurse.BossFX
	var skills := StoryCurse.Skills.new()
	var projection := CampusGame.PROJECT
	for spread in [1, 2]:
		skills.empowered = spread == 2
		skills.aim = Vector2(-4, 3).normalized()
		assert(skills.lanes() == spread)
		for lane in range(-spread, spread + 1):
			var tip := skills.aim_end(lane, projection)
			var ray := skills.aim.rotated(0.39 * lane) * skills.FAN_RANGE
			assert(tip.is_equal_approx(ray * projection))
	skills.skill = skills.Skill.BOLT
	for target: Vector2 in [Vector2(-184, 30), Vector2.ZERO, Vector2(214, -62)]:
		skills.bolt_target = target
		assert(skills.aim_end(0, projection).is_equal_approx(target * projection))
	print("OK: projected three/five-ray aim and changing bolt target including coincident feet")
	for side: int in [-1, 1]:
		var source := Vector2(82 * side, -138)
		for mark: Vector2 in [Vector2(240 * side, 50), Vector2(0, -119), source + Vector2(0, 87)]:
			var chest := mark - Vector2(0, 87)
			assert(FX.shot_position(source, mark, 0.0) == source)
			assert(FX.shot_position(source, mark, 1.0).is_equal_approx(chest))
			assert(FX.shot_position(source, mark, 1.14).is_equal_approx(chest))
			for fps in [30, 60, 120]:
				var remaining := source.distance_to(chest)
				for frame in fps + 1:
					var tip := FX.shot_position(source, mark, float(frame) / fps)
					assert(tip.is_finite() and tip.distance_to(chest) <= remaining + 0.001)
					assert(absf((tip - source).cross(source.direction_to(chest))) < 0.001)
					remaining = tip.distance_to(chest)
	print("OK: aimed shots reach the locked mark on contact, including a zero-length shot at 30/60/120 Hz")

func check_stride_frames() -> void:
	const Motion := preload("res://characters/enemies/enemy_motion.gd")
	assert(Engine.max_fps == 120 and Engine.physics_ticks_per_second == 120)
	for style in Motion.Gait.values():
		var reference := PackedVector2Array()
		for fps: int in [30, 60, 120]:
			var motion := Motion.new(style)
			motion.advance(0.25, 0, 0.0, 0.0, true, 0.0, 1.0)
			var first := motion.foot_delta(0.1)
			var last := first
			var changes := 0
			for tick in range(1, fps + 1):
				var phase := float(tick) / fps
				motion.advance(1.0 / fps, 0, phase, fmod(phase, 1.0), true, 0.0, 1.0)
				var foot := motion.foot_delta(0.1)
				assert(foot.is_finite() and foot.distance_to(last) < 6.0)
				if not foot.is_equal_approx(last): changes += 1
				if fps == 30:
					reference.append(foot)
				elif tick * 30 % fps == 0:
					assert(foot.distance_to(reference[roundi(tick * 30.0 / fps) - 1]) < 0.001)
				last = foot
			assert(changes >= fps * 0.55 and last.distance_to(first) < 0.001)
			motion.advance(0.25, 0, 1.25, 0.4, false, 0.0, 1.0)
			assert(motion.foot_delta(0.1).is_zero_approx())
	print("OK: 120 Hz, four continuous gaits at 30/60/120 Hz, wrap and stop")

func check_story_casts(actor: StoryCurse, fps: int) -> void:
	var skills := actor.special
	for action in (2 if skills else 1):
		var charge: float = actor.TIMING.slam_charge_duration
		var release: float = actor.TIMING.slam_recovery_duration
		var contact := actor.CAST_START + 3
		if skills:
			skills.active = true
			skills.skill = skills.Skill.FAN if action == 0 else skills.Skill.NOVA
			charge = skills.charge()
			release = skills.duration()
			contact = actor.FINGER_START + (5 if action == 0 else 13)
			var focus_count := skills.FAN_FOCUS.size() if action == 0 else skills.NOVA_FOCUS.size()
			assert(focus_count == (actor.FAN_CHARGE.size() if action == 0 else actor.NOVA_CHARGE.size()))
			assert(skills.charge_origin(0).is_finite() and skills.charge_origin(1).is_finite())
			skills.elapsed = charge
			assert(actor.animation_frame() == contact)
		var poses: Array[int] = []
		for tick in ceili((charge + release) * fps):
			var age := float(tick) / fps
			if skills:
				skills.elapsed = age
			else:
				actor.charging = maxf(0.0, charge - age)
				actor.recovery = 0.0 if age < charge else charge + release - age
			var frame := actor.animation_frame()
			assert(frame >= actor.CAST_START and frame < actor.BOSS_START + 12)
			if age < charge: assert(frame != contact)
			elif age < charge + 1.0 / fps: assert(frame == contact)
			if poses.is_empty() or poses.back() != frame: poses.append(frame)
		assert(poses.size() == (15 if skills else 12))
		if skills: skills.active = false
		actor.recovery = 0.0
		assert(actor.animation_frame() == (actor.FINGER_IDLE_FRAME if skills else 0))

func check_curse_poses(actor: ForestCurse) -> void:
	var story := actor is StoryCurse
	var walk_count := 8
	if actor is StoryCurse:
		walk_count = 3 if actor.chapter == 1 and not actor.boss else 5
	for fps: int in [30, 60, 120]:
		var seen: Dictionary[int, bool] = {}
		actor.moving = true
		for tick in fps:
			actor.stride = float(tick) / fps
			seen[actor.animation_frame()] = true
		if actor is StoryCurse and actor.special and not actor.skin:
			assert(seen.has(0) and not seen.has(actor.FINGER_IDLE_FRAME))
		if actor.skin:
			assert(seen.keys() == [actor.SKIN_START, actor.SKIN_START + 1, actor.SKIN_START + 2])
		else:
			assert(seen.size() == walk_count)
		actor.moving = false
		seen.clear()
		var wind: float = actor.TIMING.boss_windup if actor.boss else actor.TIMING.curse_windup
		for tick in ceili((wind + actor.TIMING.attack_pose_duration) * fps):
			var age := float(tick) / fps - wind
			actor.windup = maxf(0.0, -age)
			actor.attack_time = 0.0 if age < 0 else actor.TIMING.attack_pose_duration - age
			seen[actor.animation_frame()] = true
		if actor.skin:
			assert(seen.keys() == [actor.SKIN_START + 3, actor.SKIN_START + 4, actor.SKIN_START + 5])
		else:
			assert(seen.size() == (8 if story else 6))
		actor.attack_time = 0.0
		if actor is StoryCurse and actor.boss: check_story_casts(actor, fps)
		if actor.boss and not story and not actor.shrine_boss:
			var last := actor.SLAM_START - 1
			for tick in ceili((actor.TIMING.slam_charge_duration + actor.TIMING.slam_recovery_duration) * fps):
				var age := float(tick) / fps - actor.TIMING.slam_charge_duration
				actor.charging = maxf(0.0, -age)
				actor.recovery = 0.0 if age < 0 else actor.TIMING.slam_recovery_duration - age
				var pose := actor.animation_frame()
				assert(pose == last or pose == last + 1)
				last = pose
			assert(last == actor.SLAM_START + 7)
			actor.recovery = 0.0
	actor.reset()

# Several physics ticks can share one slow frame. They must all run but draw once.
func check_slow_frames() -> void:
	var stage := create_test_stage(test_dir + "/slow_frames.cfg")
	var draws := {"overlay": 0, "hud": 0}
	stage.get_node("Overlay").draw.connect(func(): draws.overlay += 1)
	stage.hud.draw.connect(func(): draws.hud += 1)
	await process_frame
	draws.overlay = 0
	draws.hud = 0
	var started := stage.clock
	stage.set_physics_process(true)
	for i in 6:
		OS.delay_msec(50)
		await process_frame
	stage.set_physics_process(false)
	assert(stage.clock - started > 0.15)
	assert(draws.overlay > 0 and draws.overlay <= 7 and draws.hud > 0 and draws.hud <= 7)
	await process_frame
	# At full speed the HUD refreshes every fourth tick, or every tick under a panel.
	for open in [false, true]:
		stage.dialogue = open
		draws.hud = 0
		for i in 40:
			stage.hud.refresh(1.0 / 120)
			await process_frame
		assert(draws.hud == 40 if open else absi(draws.hud - 10) <= 1)
	stage.free()
	print("OK: slow frames run every tick and draw once, HUD refreshes at 30 Hz")

func check_enemy_motion() -> void:
	var stage := create_test_stage(test_dir + "/motion.cfg")
	var shortcuts := stage.hud.shortcuts
	var menu := shortcuts.Menu.BAG
	assert(shortcuts.hovered(stage.hud, shortcuts.menu(stage.hud, menu).get_center()) == menu)
	assert(shortcuts.hovered(stage.hud, shortcuts.potion(stage.hud, 0).get_center()) == shortcuts.Menu.size())
	assert(shortcuts.hovered(stage.hud, Vector2.ZERO) == -1)
	var dt := 1.0 / 60.0
	stage.hero.position = Vector2(1600,1550)
	for area in range(1, stage.Story.JOGO) + [stage.FOREST_BOSS]:
		stage.map_index = area
		stage.load_ground()
		var boss = stage.targets.back()
		assert(boss.boss == (area != stage.FOREST))
		for actor in [stage.targets[0], boss]:
			actor.reset()
			check_curse_poses(actor)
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
		if not boss.boss: continue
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
	caster.reset()
	var last_x := 0.0
	for tick in range(1, 121):
		caster.set_cast_pose("jet", tick / 120.0, 0.5, 0.5)
		caster.animate(1.0 / 120.0)
		assert(absf(caster.motion.offset.x - last_x) < 4.0)
		last_x = caster.motion.offset.x
		if tick == 60: assert(last_x > 0)
		if tick == 81: assert(last_x < 0)
	assert(absf(last_x) < 1.0)
	stage.free()
	print("OK: HUD hitboxes, patrol, pose blends, reset, slam, fan, nova and 120 Hz jet recovery")

func check_elite_loot() -> void:
	var stage = create_test_stage(test_dir + "/elite.cfg")
	var field = stage.encounters
	# The boss never turns elite, however long it is farmed.
	stage.transfer(stage.FOREST_BOSS)
	var boss: ForestCurse = stage.targets[0]
	for i in 3:
		boss.take_hit(boss.hp)
		field.tick_respawn(601,false)
		assert(boss.hp > 0 and not boss.elite and not field.elite)
	stage.transfer(1)
	var area: StringName = stage.zone.encounter.id
	var wait: float = field.elite_wait[area]
	assert(wait >= 300 and wait <= 600 and not field.elite)
	field.tick_respawn(wait-0.5,false)
	assert(not field.elite)
	var mob: ForestCurse = stage.targets[0]
	var other: ForestCurse = stage.targets[1]
	var normal_hp := mob.max_hp
	mob.take_hit(mob.hp)
	other.take_hit(other.hp)
	field.tick_respawn(5,false)
	assert(field.elite == mob and mob.elite and not other.elite)
	assert(mob.hp == normal_hp*2 and not mob.boss)
	assert(field.elite_wait[area] >= 300 and field.elite_wait[area] <= 600)
	other.take_hit(other.hp)
	field.tick_respawn(600,false)
	assert(field.elite == mob and not other.elite)
	stage.loot.clear()
	stage.economy.rng.seed = 3
	mob.take_hit(mob.hp)
	assert(stage.loot.piles[0].items[Economy.YEN] == 20)
	field.tick_respawn(5,false)
	assert(field.elite == mob and mob.max_hp == 2*normal_hp)
	mob.take_hit(mob.hp)
	field.tick_respawn(5,false)
	assert(not mob.elite and mob.hp == normal_hp and not field.elite)
	stage.progress.quests.counts[stage.progress.quests.MAIN.id] = 0
	stage.transfer(stage.SHRINE)
	assert(stage.zone.encounter.mob_level == 5)
	stage.economy.rng.seed = 3
	hit_for_max_hp(stage.targets[0])
	assert(stage.loot.piles[0].items[Economy.YEN] == 18)
	var economy = stage.economy
	var gear = stage.progress.gear
	var reserved: Array[String] = []
	for rank in ["normal","wound","elite","boss"]:
		var red := 0
		var gold := 0
		for roll in range(1,1001):
			var id: String = economy.gear_drop(gear,reserved,rank,roll)
			if id.is_empty(): continue
			if gear.item(id).tier == 5: red += 1
			if gear.item(id).tier == 4: gold += 1
		assert(red == (2 if rank in ["boss","elite"] else 0))
		assert(gold == {"boss":80,"elite":20,"normal":0,"wound":0}[rank])
	give_gear(gear, "seal")
	# Reserve every mythic slot except the charm. An owned model can still drop.
	for slot: String in gear.SLOTS:
		if slot != "charm": reserved.append(gear.piece_for(slot, 5, gear.class_id, economy.rng))
	assert(economy.gear_drop(gear,reserved,"boss",1) == "seal")
	reserved.append("seal")
	assert(economy.gear_drop(gear,reserved,"boss",1).is_empty())
	stage.free()
	print("OK: elite timer, one live elite, map yen and exact gear odds")

func check_field_loot() -> void:
	var stage := create_test_stage(test_dir + "/field.cfg")
	stage.transfer()
	stage.transfer(stage.FOREST_BOSS)
	var boss = stage.targets[0]
	stage.hero.position = Vector2(2900, 1550)
	var strayed := 0.0
	for i in 600:
		boss.pursue(1.0/60)
		strayed = maxf(strayed, boss.position.distance_to(boss.home))
	assert(strayed > 40 and strayed <= 76)
	stage.loot.drop(boss.position,{Economy.YEN: 1})
	assert(not stage.loot.nearest(stage.hero.position,stage.progress,null,stage.targets).is_finite())
	boss.hp = 0
	assert(stage.loot.nearest(stage.hero.position,stage.progress,null,stage.targets) == boss.position)
	stage.transfer(stage.FOREST)
	var mob = stage.targets[0]
	stage.hero.position = Vector2(1600, 1550)
	var left: float = mob.home.x
	var right := left
	for i in 600:
		mob.pursue(1.0/60)
		left = minf(left, mob.position.x)
		right = maxf(right, mob.position.x)
		assert(absf(mob.position.x - mob.home.x) <= 136)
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
	stage.advance(1.0/60)
	assert(stage.auto_combat.collecting and stage.auto_target == 0 and stage.destination == mob.position)
	for i in 140:
		stage.advance(1.0/60)
		assert(stage.auto_target == 0)
		if mob.hp < hp: break
	assert(mob.hp < hp and stage.progress.yen == 5 and stage.loot.piles.is_empty())
	assert(HuntSave.new(stage.save_path).progress.yen == 5)
	stage.stop_auto(true)
	stage.hero.action = -1
	stage.loot.drop(stage.hero.position + Vector2(300,0), {Economy.YEN: 1})
	stage.toggle_auto()
	stage.advance(1.0/60)
	stage.toggle_auto()
	assert(not stage.destination.is_finite() and not stage.auto_combat.collecting)
	print("OK: Auto detour for a half-health drop, resume original enemy, cancel with Q")

	stage.load_ground()
	stage.economy.rng.seed = 1
	hit_for_max_hp(mob)
	assert(stage.loot.piles.is_empty())
	for i in [1, 2]:
		stage.economy.rng.seed = 13
		hit_for_max_hp(stage.targets[i])
	var held := stage.loot.reserved
	assert(held.size() == 2 and held[0] != held[1] and stage.progress.gear.owned == ["wraps"])
	for id in held: assert(stage.progress.gear.valid_id(id))
	stage.loot.tick(stage.loot.LIFETIME)
	assert(stage.loot.piles.is_empty() and stage.loot.reserved.is_empty())
	var p = stage.progress
	p.inventory[Economy.SHARD] = 1
	while p.used_slots < p.bag_capacity:
		p.inventory["fill_%d" % p.used_slots] = 1
	stage.loot.drop(stage.hero.position, {Economy.YEN: 10, Economy.SHARD: 1, "jacket": 1})
	stage.advance(0.3)
	assert(p.yen == 15 and p.inventory[Economy.SHARD] == 2 and not p.gear.owned.has("jacket"))
	assert(not stage.loot.nearest(stage.hero.position, p).is_finite())
	p.inventory.erase("fill_2")
	stage.advance(0.1)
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
	stage.advance(0.3)
	assert(progress.yen == 10 and not stage.auto_combat.collecting and stage.hero.position == anchor)
	stage.toggle_auto()
	stage.advance(1.0/60)
	assert(progress.yen == 15 and stage.loot.piles.is_empty())
	stage.toggle_auto()
	values.yen = true
	stage.loot.drop(anchor + Vector2(600, 0), {Economy.YEN: 5})
	stage.advance(1.0/60)
	assert(not stage.auto_combat.collecting and stage.hero.position == anchor)
	stage.loot.drop(anchor + Vector2(300, 0), {Economy.YEN: 5})
	stage.advance(1.0/60)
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
	# Zero turns the potions off.
	values.hp = 0
	values.ce = 0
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
	stage.advance(1.0/60)
	assert(not items.has(Economy.HP) and items[Economy.CE] == 1 and stage.life >= 80)
	stage.toggle_auto()
	print("OK: Auto potion thresholds, HP priority, shared cooldown, rollback and game loop")

func check_hud_upgrades() -> void:
	var stage := create_test_stage(test_dir + "/upgrades.cfg")
	stage.training = 1
	stage.transfer(1)
	var hud := stage.hud
	var bar := hud.shortcuts
	var progress := stage.progress
	click_at(stage, bar.menu(hud, bar.Menu.SKILLS).get_center())
	progress.lessons.levels.clear()
	learn_in_panel(stage, 2)
	assert(progress.lessons.levels.is_empty())
	learn_in_panel(stage, 1)
	assert(progress.lessons.level_for("flash_cut") == 1 and progress.lessons.levels.size() == 1)
	click_at(stage, hud.shop.close_button().get_center())
	assert(not hud.lessons.open and not stage.dialogue)
	give_gear(progress.gear, "jacket")
	click_at(stage, bar.menu(hud, bar.Menu.ENHANCE).get_center())
	var forge := hud.forge
	assert(forge.open and not hud.bag.open and not forge.available())
	var clock_before := stage.clock
	stage.advance(0.05)
	assert(stage.clock > clock_before)
	click_at(stage, forge.cell(1).get_center())
	assert(forge.selected == "jacket" and progress.gear.levels.is_empty())
	progress.yen = 10
	progress.inventory[Economy.STONE] = 1
	var expected := forge.Gear.bonus_at("jacket", "hp", 1)
	await process_frame
	assert(forge.available())
	click_at(stage, forge.action().get_center())
	assert(progress.gear.item_bonus("jacket", "hp") == expected and progress.yen == 0)
	assert(HuntSave.new(stage.save_path).progress.gear.levels.get("jacket") == 1)
	var bundle_cost := forge.RULES.cost(1, 5)
	progress.yen = bundle_cost.x
	progress.inventory[Economy.STONE] = bundle_cost.y
	assert(forge.available(5))
	click_at(stage, forge.action(5).get_center())
	assert(progress.gear.levels.jacket == 2 and progress.yen == 0 and not progress.inventory.has(Economy.STONE))
	assert(HuntSave.new(stage.save_path).progress.gear.levels.jacket == 2)
	progress.gear.levels["jacket"] = forge.RULES.MAX_LEVEL
	assert(not forge.available() and not forge.available(5))
	await process_frame
	press_in_scene(stage, KEY_ESCAPE)
	assert(not forge.open)
	stage.free()
	print("OK: remote skill learning, forge selection, preview, costs, save and level cap")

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
	stage.advance(1.0/60)
	await process_frame
	assert(stage.clock > before)
	click_at(stage, panel.track(panel.row(at, 1)).get_center())
	assert(panel.draft.music == 50 and is_equal_approx(stage.settings.music.volume_linear, 0.5))
	press_in_scene(stage, KEY_ESCAPE)
	assert(not panel.open and stage.settings.values.music == 25)
	click_at(stage, bar.menu(hud, bar.Menu.GAMEPLAY).get_center())
	assert(panel.open and panel.gameplay)
	stage.advance(1.0/60)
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
	print("OK: settings with live gameplay, preview, cancel, apply and reload")

func check_gameplay_settings() -> void:
	var stage = create_test_stage(test_dir + "/gameplay.cfg")
	var values: Dictionary = stage.settings.values
	assert(values.has_all(["hp", "ce", "radius", "yen", "gear", "materials"]))
	assert(values.hp == 50 and values.ce == 30)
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
	assert(stage.targets.size() == 36)
	stage.transfer(stage.FOREST_BOSS)
	assert(stage.targets.size() == 1 and stage.targets[0].boss)
	var boss = stage.targets[0]
	var boss_home: Vector2 = boss.home
	assert(boss_home == Vector2(1760, 1010))
	stage.hero.position = boss_home-Vector2(360,0)
	for i in 30: stage.advance(1.0/60)
	await snap("boss")
	for i in 115: stage.advance(1.0/60)
	assert(boss.moving and boss.position.x<boss_home.x)
	await snap("walk")
	for i in 42: stage.advance(1.0/60)
	assert(boss.charging>0 and boss.mark==stage.hero.position)
	await snap("charge")
	stage.hero.position.y += 160
	for i in 35:
		stage.advance(1.0/60)
		assert(stage.hero.reaction.kind == Hero.ReactionPose.Kind.NONE)
	assert(boss.recovery>0 and stage.life==stage.max_life)
	await snap("slam")
	stage.load_ground()
	stage.hero.position = boss_home-Vector2(128,0)
	var staggered := false
	for i in 215:
		stage.advance(1.0/60)
		if stage.hero.reaction.kind == Hero.ReactionPose.Kind.HEAVY:
			staggered = true
	assert(staggered and stage.life<stage.max_life)
	stage.life = 1
	for i in 240:
		stage.advance(1.0/60)
		if stage.revival.waiting: break
	assert(stage.map_index == stage.FOREST_BOSS and stage.revival.waiting and stage.life == 0)
	var panel = stage.hud.revival_panel
	var village: Rect2 = panel.button(stage.hud, false)
	var paid: Rect2 = panel.button(stage.hud, true)
	assert(Rect2(Vector2.ZERO, stage.hud.size_ui()).encloses(panel.bounds(stage.hud)))
	assert(not village.intersects(paid))
	var position_before: Vector2 = stage.hero.position
	var boss_before: Vector2 = stage.targets.back().position
	click_at(stage, paid.get_center())
	for key in [KEY_I, KEY_Q, KEY_M, KEY_SPACE]: press_in_scene(stage, key)
	for i in 180: stage.advance(1.0/60)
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
		stage.advance(1.0/60)
		for index in stage.encounters.defeated:
			if stage.targets[index].hp > 0: saw_respawn = true
		if (stage.encounters.mobs_owed() == 0 and saw_respawn) or stage.revival.waiting: break
	assert(stage.map_index == 1 and stage.remaining_spawns() == 1 and stage.auto_enabled)
	stage.transfer(stage.FOREST_BOSS)
	stage.toggle_auto()
	for i in 3600:
		stage.advance(1.0/60)
		if stage.progress.forest_complete or stage.revival.waiting: break
	print("Forest: ",stage.map_index," remaining ",stage.remaining_spawns()," life ",stage.life," at ",stage.hero.position)
	assert(stage.map_index == stage.FOREST_BOSS and stage.remaining_spawns() == 0 and saw_respawn)
	assert(stage.progress.forest_complete and stage.auto_enabled and stage.progress.yen > 0)
	# The boss comes back after eight seconds and Auto is still waiting for it.
	for i in 540: stage.advance(1.0/60)
	assert(stage.auto_enabled and stage.auto_target == 0)
	await snap("resume")
	stage.toggle_auto()
	assert(not stage.auto_enabled and stage.auto_target == -1)
	print("OK: forest boss, defeat, Auto sweep with independent respawns")

func check_respawn_rules(stage) -> void:
	stage.transfer(0)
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
	first.position += Vector2(60, 0)
	hit_for_max_hp(first)
	stage.targets[2].take_hit(1)
	var wounded: int = stage.targets[2].hp
	assert(not stage.encounters.tick_respawn(2, true))
	hit_for_max_hp(second)
	assert(not stage.encounters.tick_respawn(1.75, true))
	assert(stage.encounters.tick_respawn(0.25, true))
	assert(first.hp == first.max_hp and first.position == first.home and second.hp == 0)
	assert(stage.targets[2].hp == wounded and stage.remaining_spawns() == 11)
	assert(stage.encounters.tick_respawn(2.0, false) and second.hp == second.max_hp)
	hit_for_max_hp(first)
	assert(stage.remaining_spawns() == 11)
	stage.load_ground()
	assert(stage.remaining_spawns() == 13 and stage.loot.piles.is_empty())
	stage.transfer(stage.FOREST_BOSS)
	var boss = stage.targets[0]
	hit_for_max_hp(boss)
	assert(not stage.encounters.tick_respawn(7.75, true) and boss.hp == 0)
	assert(stage.encounters.tick_respawn(0.25, true) and boss.hp == boss.max_hp and boss.position == boss.home)
	print("OK: training timer, staggered forest spawns, home position and unique quest credit")

func check_auto(stage):
	stage.load_ground()
	assert(stage.targets.size()==6)
	stage.energy = 100
	stage.hero.buff = 0
	# The aura of an earlier test leaves up to a minute of recovery on slot 4.
	stage.hero.cooldowns[4] = 0.0
	# Replay training with a fresh profile to exercise the automatic route.
	DirAccess.remove_absolute(stage.save_path)
	stage.save = HuntSave.new(stage.save_path)
	stage.training = 1
	learn_all(stage)
	stage.hero.position = Vector2(3100,720)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_target==5)
	stage.advance(1.0/60)
	assert(stage.destination.is_finite())
	key(KEY_D,true)
	stage.advance(1.0/60)
	key(KEY_D,false)
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.training_post_position-Vector2(130,260)
	click_at(stage,stage.hud.auto_center())
	assert(stage.auto_target==0)
	var actions := {}
	for tick in 1800:
		stage.advance(1.0/60)
		actions[stage.hero.action] = true
		if tick==105: await snap("auto")
	# The dummy never falls, so Auto keeps practising on the same one.
	assert(stage.auto_target==0 and stage.live_targets().size()==6)
	assert(stage.training==3)
	for action in 7: assert(actions.has(action))
	assert(stage.auto_enabled)
	click_at(stage,stage.hud.auto_center())
	assert(not stage.auto_enabled)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_enabled and stage.auto_target==0)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(not stage.auto_enabled)
	for tick in 450: stage.advance(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1 and stage.live_targets().size()==6)
	stage.hero.position = Vector2(3100,720)
	var button: Vector2 = stage.hud.auto_center()
	assert(not stage.hud.over_auto(button + Vector2(0,34)))
	assert(not stage.hud.over_auto(stage.hud.skill_center(1)))
	click_at(stage,button - Vector2(26,0))
	assert(stage.auto_enabled)
	stage.advance(1.0/60)
	assert(stage.destination.is_finite())
	click_at(stage,button + Vector2(26,0))
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.training_post_position-Vector2(130,0)
	stage.energy = 0
	click_at(stage,button)
	stage.advance(1.0/60)
	assert(stage.hero.action in [0,1,2])
	key(KEY_Q,true)
	key(KEY_Q,false)
	for tick in 45: stage.advance(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1)
	print("OK: button cancels travel, empty energy fallback and Q stop")
	print("OK: Auto toggle, movement override, full kit on one dummy and stop")

func check_punch(stage):
	stage.hero.buff = 0
	var sheet := Image.create(1440,630,false,Image.FORMAT_RGBA8)
	for row in 3:
		var side := -1 if row==2 else 1
		stage.hero.position = stage.training_post_position-Vector2(130*side,0)
		var spot: Vector2 = stage.targets[0].position
		stage.targets[0].hp = stage.targets[0].max_hp
		stage.direction = Vector2(side,0)
		stage.energy = 100
		stage.hero.pose(stage.hero.cooldown(3), 0, false)
		stage.cast(3)
		var frames := {}
		var ticks := [2,7,11,14,17,31]
		for tick in range(1,51):
			# In the first row the target slips out of reach during the wind-up.
			if row==0 and tick==5: stage.targets[0].position.x += 90
			stage.advance(1.0/60)
			if stage.hero.action==5:
				frames[stage.hero.frame] = true
			if tick==17:
				assert(stage.hero.connected)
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
		stage.targets[0].position = spot
	if DisplayServer.get_name()!="headless":
		sheet.save_png(OS.get_environment("TEMP")+"/huntpunchposes.png")
	print("OK: six punch poses, slipping target and contact in both directions")

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	if tag=="scale":
		img = img.get_region(Rect2i(640,110,510,413))
	else:
		img.resize(1120,630,Image.INTERPOLATE_NEAREST)
	img.save_png(OS.get_environment("TEMP")+"/hunt"+tag+".png")
