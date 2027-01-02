extends SceneTree

# Exercises the actual input path from M through the region map, without touching player saves.
const CAMPUS := preload("res://world/campus.tscn")
const Zone := preload("res://world/zones/zone.gd")
var folder := "user://region_ui_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func click(stage: CampusGame, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point * stage.hud.scale
	assert(stage.get_viewport_rect().has_point(event.position))
	for state in [true, false]:
		event.pressed = state
		stage._unhandled_input(event)

func show_world(stage: CampusGame) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.pressed = true
	stage._unhandled_input(key)
	assert(stage.hud.atlas.visible and stage.hud.atlas.world)

func check_map_drag(stage: CampusGame, area: int) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var anchor := regions.point(atlas, area)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_WHEEL_UP
	button.position = (atlas.position + atlas.AREA.position + anchor) * stage.hud.scale
	button.pressed = true
	stage._unhandled_input(button)
	assert(atlas.zoom > 1 and regions.point(atlas, area).is_equal_approx(anchor))
	var prior := atlas.selected_stop
	button.button_index = MOUSE_BUTTON_LEFT
	stage._unhandled_input(button)
	var drag := InputEventMouseMotion.new()
	var offset := Vector2(-32, -12)
	drag.relative = offset * stage.hud.scale
	drag.position = button.position + drag.relative
	stage._unhandled_input(drag)
	assert(atlas.dragging and regions.point(atlas, area).is_equal_approx(anchor + offset))
	button.position = drag.position
	button.pressed = false
	stage._unhandled_input(button)
	assert(atlas.visible and not atlas.dragging and atlas.selected_stop == prior)
	assert(atlas.hovered == area and regions.preview_area(atlas) == area)
	assert(not stage.destination.is_finite())
	check_map_hover(stage, area, regions.point(atlas, area))
	click(stage, atlas.position + atlas.link(area).get_center())
	assert(atlas.selected_stop == area and not stage.destination.is_finite())

func check_region_paths(stage: CampusGame, index: int) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var expected: Array[Vector2i] = []
	var exits: Array[Vector2i] = []
	for zone in stage.zones:
		if zone.region != index: continue
		assert(zone.area in regions.places)
		for gate in zone.gates:
			var edge := Vector2i(zone.area, gate.destination)
			assert(stage.zones[edge.y].gate_to(edge.x) != null)
			if stage.zones[edge.y].region == index: expected.append(edge)
			else: exits.append(edge)
	# A single line on the map must correspond to two opposing gates.
	var drawn: Array[Vector2i] = []
	for edge in regions.paths:
		drawn.append(edge)
		drawn.append(Vector2i(edge.y, edge.x))
	drawn.sort()
	expected.sort()
	assert(drawn == expected)
	if index == Zone.Region.TOKYO:
		assert(Vector2i(stage.FOREST, stage.FOREST_BOSS) in drawn)
		assert(Vector2i(4, 6) in drawn and Vector2i(6, 5) in drawn and Vector2i(4, 5) not in drawn)
		assert(atlas.world_areas == range(stage.FOREST_BOSS))
	var shown := regions.exits.duplicate()
	shown.sort()
	exits.sort()
	assert(shown == exits)
	for edge in exits:
		var rect := regions.exit_rect(atlas, edge)
		assert(Rect2(Vector2.ZERO, atlas.AREA.size).encloses(rect))
		for area in regions.places: assert(not regions.caption(atlas, area).intersects(rect))
		click(stage, atlas.position + atlas.AREA.position + rect.get_center())
		assert(atlas.visible and regions.selected == stage.zones[edge.y].region and atlas.selected_stop == edge.y)
		assert(stage.route_target == -1 and not stage.destination.is_finite())
		click(stage, atlas.position + regions.TAB.get_center())
		click(stage, atlas.position + atlas.AREA.position + regions.ISLANDS[index])
		assert(regions.selected == index)

func check_job_marks(stage: CampusGame) -> void:
	var map := stage.hud.atlas.regions
	var story := stage.progress.story
	var q := stage.progress.quests
	var chapter := story.chapter
	var step := story.step
	var counts := q.counts.duplicate()
	story.chapter = 0
	story.step = story.Step.OFFER
	assert(map.side_jobs(stage, q.HUNT.board).is_empty())
	story.chapter = story.chapters.size() - 1
	story.step = story.Step.COMPLETE
	for job in q.HUNTS:
		q.counts.erase(job.id)
		assert(map.side_jobs(stage, job.board).size() == 1)
		q.counts[job.id] = 0
		assert(map.side_jobs(stage, job.board).is_empty())
		for area in job.areas: assert(not map.side_jobs(stage, area).is_empty())
		q.counts[job.id] = job.goal
		assert(map.side_jobs(stage, job.board)[0].begins_with("Trả"))
		q.counts[job.id] = q.PAID
		assert(map.side_jobs(stage, job.board).is_empty())
		assert(map.side_jobs(stage, job.areas[0]).is_empty())
	q.counts = counts
	story.chapter = chapter
	story.step = step
	print("OK: hunt markers for locked, available, active, return and paid states")

func check_controls(stage: CampusGame) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var origin := atlas.position
	assert(regions.selected == stage.zone.region and regions.residents[0].size() == 5)
	assert(regions.bosses[stage.FOREST_BOSS] == stage.forest_boss_name())
	assert(stage.FOREST not in regions.bosses and stage.DETENTION_WING not in regions.bosses)
	check_job_marks(stage)
	for i in Zone.REGION_TITLES.size():
		click(stage, origin + regions.tab_rect(i).get_center())
		assert(regions.selected == i and not regions.overview and atlas.zoom == 1)
		assert(not stage.destination.is_finite() and atlas.selected_stop == -1)
	click(stage, origin + regions.PLUS)
	assert(atlas.zoom == 1 + atlas.ZOOM_STEP)
	click(stage, origin + regions.MINUS)
	assert(atlas.zoom == 1)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = (origin + regions.TRACK.get_center()) * stage.hud.scale
	button.pressed = true
	stage._unhandled_input(button)
	assert(regions.sliding and is_equal_approx(atlas.zoom, (1 + atlas.WORLD_MAX_ZOOM) / 2))
	var motion := InputEventMouseMotion.new()
	motion.position = (origin + regions.PLUS) * stage.hud.scale
	stage._unhandled_input(motion)
	assert(atlas.zoom == atlas.WORLD_MAX_ZOOM)
	# Drop on a caption after dragging all the way down. It must not start a walk.
	button.position = (origin + atlas.AREA.position + regions.POINTS[29] + Vector2(0, 35)) * stage.hud.scale
	button.pressed = false
	stage._unhandled_input(button)
	assert(not regions.sliding and atlas.zoom == 1 and atlas.pan == Vector2.ZERO)
	assert(atlas.visible and atlas.selected_stop == -1 and not stage.destination.is_finite())
	assert(regions.area_at(atlas, button.position / stage.hud.scale - origin - atlas.AREA.position) == 29)
	click(stage, origin + regions.LOCATE.get_center())
	assert(regions.selected == stage.zone.region and atlas.selected_stop == stage.map_index)
	click(stage, origin + regions.LOCAL.get_center())
	assert(atlas.visible and not atlas.world)
	show_world(stage)
	click(stage, origin + regions.CLOSE)
	assert(not atlas.visible)
	show_world(stage)
	print("OK: seven side tabs, zoom slider bounds, locate, markers and area map")

func check_map_hover(stage: CampusGame, id: int, anchor: Vector2) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var rest := regions.raised_rect(atlas, id)
	var motion := InputEventMouseMotion.new()
	motion.position = (atlas.position + atlas.AREA.position + anchor) * stage.hud.scale
	stage._unhandled_input(motion)
	assert(atlas.hovered == id)
	atlas.advance_hover(0.04)
	assert(atlas.lift[id] > 0.0 and atlas.lift[id] < 1.0)
	atlas.advance_hover(0.4)
	var crest := regions.raised_rect(atlas, id).position.y
	assert(crest < rest.position.y)
	atlas.advance_hover(0.32)
	assert(atlas.lift[id] == 1.0 and absf(regions.raised_rect(atlas, id).position.y - crest) > 0.1)
	if regions.overview:
		assert(regions.island_at(anchor) == id)
	else:
		assert(regions.point(atlas, id) == anchor and regions.area_at(atlas, anchor) == id)
	motion.position = (atlas.position + regions.LOCATE.get_center()) * stage.hud.scale
	stage._unhandled_input(motion)
	atlas.advance_hover(0.4)
	assert(atlas.lift[id] == 0.0 and regions.raised_rect(atlas, id) == rest)

func check_overview_paths(stage: CampusGame) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var region_links: Dictionary[Vector2i, bool] = {}
	for zone in stage.zones:
		for gate in zone.gates:
			var source_region: int = zone.region
			var target_region: int = stage.zones[gate.destination].region
			if source_region != target_region:
				region_links[Vector2i(mini(source_region, target_region), maxi(source_region, target_region))] = true
	assert(regions.island_paths.size() == region_links.size())
	var bounds := Rect2(Vector2.ZERO, atlas.AREA.size)
	assert(regions.overview_markers.size() == Zone.REGION_TITLES.size())
	for region in Zone.REGION_TITLES.size():
		assert(regions.overview_markers.has(region))
		assert(bounds.has_point(regions.overview_markers[region]))
	for pair: Vector2i in region_links:
		assert(regions.island_paths.has(pair))
		var path: PackedVector2Array = regions.island_paths[pair]
		assert(path.size() >= 2 and path.size() % 2 == 0)
		assert(path[0].is_equal_approx(regions.overview_markers[pair.x]))
		assert(path[-1].is_equal_approx(regions.overview_markers[pair.y]))
		for waypoint in path: assert(bounds.has_point(waypoint))

func check_world_boss_marker(stage: CampusGame) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var story := stage.progress.story
	var hunt := stage.progress.sukuna
	var old_chapter := story.chapter
	var old_step := story.step
	var old_hunt := hunt.snapshot()
	var crossing := hunt.AREA
	story.chapter = story.index_of("s17")
	story.step = story.Step.REPORT
	regions.select(atlas, stage.zones[crossing].region)
	assert(regions.world_boss_area == -1)
	assert(regions.farm_levels[crossing] == stage.zones[crossing].encounter.mob_level)
	story.chapter += 1
	story.step = story.Step.OFFER
	var deadline := int(Time.get_unix_time_from_system() * 1000) + 120000
	assert(hunt.restore({"damage": 0, "hp": 0, "returns_at": deadline}) and hunt.seconds_left() > 0)
	regions.refresh_sites(stage)
	assert(regions.world_boss_area == crossing and crossing in regions.farm_levels)
	regions.select(atlas, Zone.Region.TOKYO)
	assert(regions.world_boss_area == -1)
	assert(hunt.restore(old_hunt))
	story.chapter = old_chapter
	story.step = old_step
	regions.refresh_sites(stage)

func check_local_controls(stage: CampusGame) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var old_size := root.size
	var old_content := root.content_scale_size
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		root.content_scale_size = size
		stage.layout()
		var screen := Rect2(Vector2.ZERO, stage.hud.size_ui())
		show_world(stage)
		var origin := atlas.position
		var map_frame := Rect2(atlas.art.position, atlas.art.size)
		click(stage, origin + regions.LOCAL.get_center())
		await process_frame
		assert(not atlas.world and atlas.visible and atlas.position == origin)
		assert(map_frame == atlas.AREA and Rect2(atlas.art.position, atlas.art.size) == map_frame)
		for tab in regions.ISLANDS.size():
			var tab_box := regions.tab_rect(tab)
			tab_box.position += origin
			assert(screen.encloses(tab_box) and not tab_box.intersects(Rect2(origin + atlas.AREA.position, atlas.AREA.size)))
		for index in atlas.link_indices():
			var box := atlas.link(index)
			assert(not box.intersects(atlas.AREA))
			assert(not box.intersects(regions.TRACK) and not box.intersects(regions.LOCAL))
			for other in index: assert(not box.intersects(atlas.link(other)))
			var pixels := regions.AtlasPanel.fitted_size(atlas, atlas.action_label(index), box.size.x - 20, 18)
			assert(stage.hud.font.get_string_size(atlas.action_label(index), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x < box.size.x - 16)
		click(stage, origin + regions.PLUS)
		assert(atlas.zoom == 1.0 + atlas.ZOOM_STEP and atlas.pan != Vector2.ZERO)
		click(stage, origin + regions.MINUS)
		assert(atlas.zoom == 1.0 and atlas.pan == Vector2.ZERO)
		click(stage, origin + regions.TRACK.get_center())
		assert(is_equal_approx(atlas.zoom, (1.0 + atlas.LOCAL_MAX_ZOOM) * 0.5))
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.position = (origin + regions.TRACK.position) * stage.hud.scale
		button.pressed = true
		stage._unhandled_input(button)
		assert(regions.sliding and atlas.zoom == atlas.LOCAL_MAX_ZOOM)
		button.pressed = false
		button.position = (origin + atlas.AREA.get_center()) * stage.hud.scale
		stage._unhandled_input(button)
		assert(not regions.sliding and not stage.destination.is_finite() and atlas.visible)
		var pan := atlas.pan
		button.pressed = true
		stage._unhandled_input(button)
		var drag := InputEventMouseMotion.new()
		drag.relative = Vector2(-17, 12) * stage.hud.scale
		drag.position = button.position + drag.relative
		stage._unhandled_input(drag)
		assert(atlas.dragging and atlas.pan.is_equal_approx(pan + Vector2(-17, 12)))
		button.position = drag.position
		button.pressed = false
		stage._unhandled_input(button)
		assert(not atlas.dragging and not stage.destination.is_finite())
		click(stage, origin + atlas.TABS[1].get_center())
		assert(atlas.world and regions.active and regions.selected == stage.zone.region and atlas.zoom == 1.0)
		click(stage, origin + regions.LOCAL.get_center())
		click(stage, origin + regions.tab_rect(2).get_center())
		assert(atlas.world and regions.active and regions.selected == 2 and atlas.position == origin)
		click(stage, origin + regions.LOCAL.get_center())
		click(stage, origin + atlas.CAMPUS.get_center())
		assert(atlas.is_route and atlas.position == origin)
		await process_frame
		click(stage, origin + atlas.ROUTE_LOCAL.get_center())
		assert(not atlas.world and atlas.visible and atlas.position == origin)
		click(stage, origin + regions.CLOSE)
		assert(not atlas.visible)
		atlas.open_map(false)
		show_world(stage)
		assert(atlas.world and atlas.position == origin)
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		stage._unhandled_input(escape)
		assert(not atlas.visible)
		print("OK: shared area and world controls, bounds, drag, zoom, tabs and close at %dp" % size.y)
	root.size = old_size
	root.content_scale_size = old_content
	stage.layout()

func check_regions(stage: CampusGame) -> void:
	var atlas := stage.hud.atlas
	var regions := atlas.regions
	var origin := atlas.AREA.position
	show_world(stage)
	check_controls(stage)
	check_world_boss_marker(stage)
	assert(Zone.REGION_TITLES.size() == 7 and Zone.REGION_LEVELS.back().y == 80)
	var seen: Array[int] = []
	var pictures: Array[Texture2D] = []
	var roads := 0
	var crossings := 0
	for i in regions.ISLANDS.size():
		click(stage, atlas.position + regions.TAB.get_center())
		assert(regions.overview and regions.places.is_empty())
		assert(regions.world_boss_area == -1 and regions.farm_levels.is_empty())
		if i == 0: check_overview_paths(stage)
		check_map_hover(stage, i, regions.ISLANDS[i])
		click(stage, atlas.position + origin + regions.ISLANDS[i])
		assert(not regions.overview and regions.selected == i and atlas.visible)
		assert(regions.active and not regions.places.is_empty())
		var landmark: int = regions.places.front()
		check_map_hover(stage, landmark, regions.point(atlas, landmark))
		check_region_paths(stage, i)
		roads += regions.paths.size()
		crossings += regions.exits.size()
		assert(regions.terrain and regions.terrain not in pictures)
		pictures.append(regions.terrain)
		var labels: Array[Rect2] = []
		for area in regions.places:
			var zone := stage.zones[area]
			var farm := zone.encounter != null and zone.encounter.individual_respawn and not zone.is_side_area
			assert(regions.farm_levels.get(area, -1) == (zone.encounter.mob_level if farm else -1))
			var rect := atlas.link(area)
			assert(atlas.AREA.encloses(rect))
			for other in labels: assert(not rect.intersects(other))
			labels.append(rect)
			assert(not area in seen and stage.zones[area].region == i)
			seen.append(area)
			var point := regions.point(atlas, area)
			assert(regions.area_at(atlas, point) == area)
			assert(regions.area_at(atlas, rect.get_center() - origin) == area)
			if not stage.zone_locked(area): continue
			click(stage, atlas.position + origin + point)
			assert(atlas.visible and atlas.selected_stop == area and not stage.destination.is_finite())
			assert(not atlas.route_requirement(area).is_empty())
		check_map_drag(stage, stage.SHRINE if i == Zone.Region.TOKYO else regions.places.front())
		click(stage, atlas.position + regions.TAB.get_center())
		assert(regions.overview and atlas.zoom == 1 and atlas.pan == Vector2.ZERO)
	assert(seen.size() == stage.zones.size() and pictures.size() == 7)
	assert(roads == 24 and crossings == 12)
	click(stage, atlas.position + origin + regions.ISLANDS[0])
	click(stage, atlas.position + atlas.link(stage.FOREST_BOSS).get_center())
	assert(not atlas.visible and stage.route_target == stage.FOREST_BOSS)
	stage.cancel_route()
	show_world(stage)
	click(stage, atlas.position + atlas.CAMPUS.get_center())
	click(stage, atlas.position + origin + atlas.caption_rect(stage.FOREST).get_center())
	assert(not atlas.visible and stage.route_target == stage.FOREST)
	print("OK: seven island maps, distinct terrain, marker and caption hits, locks, zoom, back and walking")

func check_dungeons(stage: CampusGame) -> void:
	var hud := stage.hud
	var panel := hud.dungeons
	var origin := (hud.size_ui() - panel.SIZE) * 0.5
	assert(panel.BANDS.size() == 6)
	for i in panel.BANDS.size():
		var band: Vector2i = panel.BANDS[i]
		assert(band == Zone.REGION_LEVELS[i + 1])
		for level in [band.x, band.y]:
			panel.open(level)
			assert(panel.selected == i)
		click(stage, origin + panel.row(i).get_center())
		assert(panel.selected == i and not stage.dungeons.title(i).is_empty())
		click(stage, origin + panel.ACTION.get_center())
		assert(panel.visible and stage.map_index == 0)
	click(stage, origin + panel.CLOSE)
	assert(not panel.visible)
	print("OK: six dungeon bands, destination buttons disabled for level one")

func check_run_controls(stage: CampusGame) -> void:
	var hud := stage.hud
	var panel := hud.dungeons
	stage.cancel_route()
	var progress := stage.progress
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = progress.story.Step.COMPLETE
	for i in panel.BANDS.size():
		progress.level = panel.BANDS[i].x
		progress.earned_points = (progress.level - 1) * progress.GROWTH.points_per_level
		var haven := -1
		for place in stage.zones:
			if place.is_haven and place.region == i + 1: haven = place.area
		assert(haven >= 0)
		stage.transfer(haven)
		assert(stage.map_index == haven)
		var npc := stage.Npc.COORDINATOR
		stage.hero.position = stage.constrain(stage.npcs[npc].feet + Vector2(-120, 60))
		stage.layout()
		stage.open_npc(npc)
		assert(panel.visible and panel.selected == i)
		assert(stage.dungeons.blocked(stage, i).is_empty())
		var before := progress.dungeon_runs_left(i)
		click(stage, (hud.size_ui() - panel.SIZE) * 0.5 + panel.ACTION.get_center())
		assert(stage.dungeons.active and not panel.visible and stage.dungeons.band == i)
		click(stage, panel.exit_button(hud).get_center())
		assert(stage.dungeons.active)
		click(stage, panel.exit_button(hud).get_center())
		assert(not stage.dungeons.active and stage.map_index == haven)
		assert(progress.dungeon_runs_left(i) == before - 1)
	print("OK: six dungeon entries, exit confirmation, remaining runs and return to the right haven")

# Use the real farm levels and the combat reward for the last hit of every level.
# The intervening EXP is batched to avoid weeks of waiting for Auto.
func check_growth(stage: CampusGame) -> void:
	const Target := preload("res://world/combat/combat_target.gd")
	const Save := preload("res://world/accounts/hunt_save.gd")
	var id := stage.class_id
	var path := folder.path_join("levels_" + str(id) + ".cfg")
	var progress := Save.new(path, id).progress
	var enemy := Target.new()
	enemy.hp = 0
	for level in range(1, progress.GROWTH.MAX_LEVEL):
		var region := 0
		while level > Zone.REGION_LEVELS[region].y: region += 1
		var farm := -1
		for place in stage.zones:
			if place.region != region or not place.encounter or not place.encounter.individual_respawn: continue
			var mob := place.encounter.mob_level
			if absi(mob - level) > progress.GROWTH.LEVEL_RANGE: continue
			if farm < 0 or absi(mob - level) < absi(stage.zones[farm].encounter.mob_level - level):
				farm = place.area
		assert(farm >= 0)
		enemy.level = stage.zones[farm].encounter.mob_level
		var gain := progress.GROWTH.damage_exp_cents(level, enemy.level, false, enemy.max_hp, 0, enemy.max_hp)
		assert(gain > 0)
		assert(progress.level == level and progress.exp_required > 0)
		var missing := (progress.exp_required - progress.exp) * 100 - progress.exp_cents
		@warning_ignore("integer_division")
		var batch := (missing - 1) / gain
		if batch > 0: progress._gain_exp(0, batch * gain)
		assert(progress.level == level)
		assert(progress.record_damage(enemy, enemy.max_hp))
		assert(progress.level == level + 1)
	assert(progress.level == 80 and progress.at_level_cap and progress.current_exp == 0.0)
	assert(not progress.record_damage(enemy, enemy.max_hp))
	assert(progress.earned_points == 79 * progress.GROWTH.points_per_level)
	var save := Save.new(path, id)
	save.progress = progress
	assert(save.checkpoint() == OK)
	var reload := Save.new(path, id)
	assert(reload.load_error == OK and reload.progress.level == 80)
	assert(reload.progress.profile.class_id == id)
	const Tooltip := preload("res://world/ui/inventory/campus_item_tooltip.gd")
	for item in stage.Economy.POTIONS:
		var restored := stage.Economy.potion_amount(reload.progress, item)
		assert(Tooltip.effect(item, reload.progress).begins_with("Hồi %d " % restored))
	enemy.free()
	print("OK: ", id, " 79 level thresholds, cap, points and reloading level 80")

func check_hint(stage: CampusGame) -> void:
	var hud := stage.hud
	stage.progress.level = 12
	stage.transfer(stage.FOREST)
	assert(hud.atlas.regions.needs_hint(stage))
	click(stage, hud.farm_hint().get_center())
	assert(hud.atlas.visible and hud.atlas.world and not hud.atlas.regions.overview)
	# Only the forest is open. No marker should promise EXP beyond the level limit.
	assert(stage.guide.farm_area(stage) == stage.FOREST)
	assert(hud.atlas.selected_stop == -1 and hud.atlas.regions.selected == Zone.Region.TOKYO)
	hud.atlas.hide()
	stage.progress.forest_complete = true
	stage.progress.quests.counts[stage.progress.quests.MAIN.id] = 0
	click(stage, hud.farm_hint().get_center())
	assert(hud.atlas.visible and hud.atlas.selected_stop == stage.SHRINE)
	hud.atlas.hide()
	stage.progress.level = 11
	assert(not hud.atlas.regions.needs_hint(stage))
	stage.progress.level = 80
	assert(not hud.atlas.regions.needs_hint(stage))
	print("OK: farm hint at level gap 11, hidden at gap 10 and cap")

func check_art(stage: CampusGame) -> void:
	var atlas: Resource = stage.FIELD_STAFF
	assert(atlas.validation_error(6).is_empty())
	var images := {}
	for area in range(stage.FOREST_BOSS + 1, stage.zones.size()):
		var bg := stage.zones[area].background
		assert(bg != null and bg.get_width() >= 1610 and not images.has(bg.resource_path))
		images[bg.resource_path] = true
	var checked := 0
	for chapter in stage.progress.story.chapters:
		if not chapter.fight: continue
		for spawn in chapter.fight.spawns:
			if spawn.skin.is_empty(): continue
			var path := spawn.skin_path()
			assert(ResourceLoader.exists(path), "Thiếu tài nguyên cho " + path)
			atlas = load(path)
			assert(atlas.validation_error(1 if spawn.kind == spawn.Kind.WARD else 6).is_empty())
			checked += 1
	assert(checked >= 26)
	print("OK: ", images.size(), " distinct new maps and ", checked, " chapter sprite bindings")

func check_route_hints(stage: CampusGame) -> void:
	var p := stage.progress
	var story := p.story
	var prior := [story.chapter, story.step, p.tutorial.progress, p.level]
	var atlas := stage.hud.atlas
	p.tutorial.progress = p.Tutorial.Progress.COMPLETE
	for i in story.chapters.size():
		story.chapter = i
		var mission := story.current
		p.level = mission.min_level
		story.step = story.Step.OFFER
		var home := stage.zones[mission.giver_area]
		var take := atlas.regions.chapter_action(stage, home.area)
		assert(take.begins_with("Nhận nhiệm vụ · "), "Thiếu người giao " + mission.id)
		if mission.min_level > 1:
			p.level -= 1
			assert(atlas.regions.chapter_action(stage, home.area).is_empty() and atlas.regions.needs_level(stage))
			p.level += 1
		story.step = story.Step.REPORT
		assert(atlas.regions.chapter_action(stage, home.area) == take.replace("Nhận nhiệm vụ", "Nhận thưởng"))
		for zone in stage.zones:
			if zone.opens_after != mission.id: continue
			var reason := atlas.route_requirement(zone.area)
			assert(reason.contains("Nhận thưởng " + mission.id.to_upper()) and reason.contains(home.title))
			assert(stage.hud.shop.width(reason, 17) <= 540, "Dòng mở khu tràn " + reason)
			story.step = story.Step.COMPLETE
			assert(atlas.route_requirement(zone.area).is_empty() and atlas.regions.chapter_action(stage, home.area).is_empty())
			story.step = story.Step.REPORT
	story.chapter = prior[0]
	story.step = prior[1]
	p.tutorial.progress = prior[2]
	p.level = prior[3]
	print("OK: givers, level gates and reward destinations for all chapters")

func check_havens(stage: CampusGame) -> void:
	var p := stage.progress
	var story := p.story
	stage.cancel_route()
	p.tutorial.progress = p.Tutorial.Progress.COMPLETE
	for id in ["s05", "s07", "s09", "s10", "s12", "s16"]:
		if id != "s05": assert(p.s05.restore({"step": 5, "clues": 3, "identified": true}, true))
		story.chapter = story.index_of(id)
		story.step = story.Step.OFFER
		var mission := story.current
		p.level = mission.min_level - 1
		p.earned_points = (p.level - 1) * p.GROWTH.points_per_level
		stage.transfer(mission.giver_area)
		assert(stage.map_index == mission.giver_area)
		stage.layout()
		var giver := stage.Npc.NANAMI if id == "s05" else stage.Npc.ENVOY
		stage.hero.position = stage.constrain(stage.npcs[giver].feet + Vector2(-120, 60))
		stage.open_npc(giver)
		assert(stage.dialogue and not stage.guide.blocked(stage).is_empty())
		var action := stage.hud.choice().get_center()
		click(stage, action)
		assert(stage.dialogue and story.step == story.Step.OFFER)
		p.level += 1
		p.earned_points += p.GROWTH.points_per_level
		click(stage, action)
		assert(not stage.dialogue and story.step == story.Step.SEARCH)
		assert(stage.route_target == mission.area and not stage.zone_locked(mission.area))
		stage.cancel_route()
		stage.transfer(mission.area)
		assert(stage.map_index == mission.area)
		stage.hud.atlas.open_map(true)
		assert(stage.hud.atlas.regions.active and stage.hud.atlas.regions.selected == stage.zone.region)
		var atlas := stage.hud.atlas
		click(stage, atlas.position + atlas.regions.TAB.get_center())
		assert(atlas.regions.overview)
		click(stage, atlas.position + atlas.regions.CHAPTER.get_center())
		assert(atlas.regions.selected == stage.zone.region and atlas.selected_stop == mission.area)
		click(stage, atlas.position + atlas.link(mission.area).get_center())
		assert(atlas.visible and not atlas.world)
		show_world(stage)
		click(stage, atlas.position + atlas.AREA.position + atlas.regions.point(atlas, mission.giver_area))
		assert(not atlas.visible and stage.route_target == mission.giver_area)
		stage.cancel_route()
	print("OK: six regions, speaker buttons, level requirements and new chapter routes")

# Endgame, an investigation in progress and a new recruit can share one local login.
func check_roster() -> void:
	const Accounts := preload("res://world/accounts/local_accounts.gd")
	const Save := preload("res://world/accounts/hunt_save.gd")
	const NAMES := ["Trúc", "Phong", "Tuyết"]
	const LEVELS := [80, 21, 1]
	const CLASSES := [&"summoner", &"brawler", &"summoner"]
	var account := Accounts.new(folder.path_join("roster"))
	assert(account.authenticate("tester80", "TrialSeat31", true).is_empty())
	for slot in 3:
		assert(account.create_character(NAMES[slot], CLASSES[slot]).is_empty())
		var save := Save.new(account.save_path, account.class_id)
		var p := save.progress
		assert(p.level == 1 and p.story.chapter == 0)
		p.level = LEVELS[slot]
		p.earned_points = (p.level - 1) * p.GROWTH.points_per_level
		if slot < 2:
			p.tutorial.progress = p.Tutorial.Progress.COMPLETE
			p.story.chapter = p.story.index_of("s19" if slot == 0 else "s05")
			p.story.step = p.story.Step.COMPLETE if slot == 0 else p.story.Step.SEARCH
			if slot == 0:
				assert(p.s05.restore({"step": 5, "clues": 3, "identified": true}, true))
			else:
				p.s05.step = p.s05.Step.INVESTIGATE
				assert(p.s05.inspect(p.s05.Clue.SEAT))
		assert(save.checkpoint() == OK)
	assert(account.create_character("An").is_empty())
	assert(not account.create_character("Bình").is_empty())
	assert(account.authenticate("tester80", "TrialSeat31", false).is_empty())
	for slot in [1, 0, 2]:
		assert(account.select_character(slot).is_empty())
		assert(account.nickname == NAMES[slot] and account.class_id == CLASSES[slot])
		assert(account.characters[slot].level == LEVELS[slot])
		var save := Save.new(account.save_path, account.class_id)
		var p := save.progress
		assert(save.load_error == OK and p.level == LEVELS[slot])
		assert(p.s05.clues == [3, 1, 0][slot])
		assert(p.story.step == [p.story.Step.COMPLETE, p.story.Step.SEARCH, p.story.Step.OFFER][slot])
	var roster := folder.path_join("roster")
	for file in DirAccess.get_files_at(roster):
		DirAccess.remove_absolute(roster.path_join(file))
	DirAccess.remove_absolute(roster)
	print("OK: three independent slots at the end, mid-investigation and before training")

func check_school(stage: CampusGame) -> void:
	var hud := stage.hud
	var shop := hud.shop
	var p := stage.progress
	var q := p.quests
	p.forest_complete = true
	p.inventory[stage.Economy.SHARD] = 8
	stage.transfer(0)
	assert(stage.gojo_gone and stage.maki_gone and shop.vendor_name() == "Arai Chiyo")
	var atlas := hud.atlas
	show_world(stage)
	assert(atlas.regions.residents[0] == PackedStringArray(["Takeda Ryo", "Arai Chiyo", "Ijichi Kiyotaka", "Ieiri Shoko", "Kudo Aya"]))
	click(stage, atlas.position + atlas.regions.tab_rect(1).get_center())
	assert(atlas.regions.residents[stage.KAWASAKI] == PackedStringArray(["Kudo Aya", "Ijichi Kiyotaka", "Arai Chiyo", "Takeda Ryo", "Mori Ren", "Fujii Kaede", "Ono Gaku"]))
	click(stage, atlas.position + atlas.regions.tab_rect(6).get_center())
	assert(30 not in atlas.regions.bosses)
	var ending := p.story.chapter
	p.story.chapter = p.story.index_of("s18")
	p.story.step = p.story.Step.BOSS
	click(stage, atlas.position + atlas.regions.CHAPTER.get_center())
	assert(atlas.selected_stop == 30 and atlas.regions.bosses[30] == "Mahito")
	p.story.step = p.story.Step.REPORT
	click(stage, atlas.position + atlas.regions.CHAPTER.get_center())
	assert(atlas.selected_stop == p.story.current.giver_area and not stage.destination.is_finite())
	p.story.chapter = ending
	p.story.step = p.story.Step.COMPLETE
	atlas.hide()
	assert("Gojo" not in " ".join(hud.quest_panel.objectives(stage)))
	for npc in [stage.Npc.TEACHER, stage.Npc.VENDOR]:
		stage.hero.position = stage.constrain(stage.npcs[npc].feet + Vector2(-120, 60))
		stage.open_npc(npc)
		stage.layout()
		assert(stage.dialogue and stage.npcs[npc].turns)
		if npc == stage.Npc.TEACHER:
			click(stage, hud.lessons.entry().get_center())
			assert(hud.lessons.open)
			hud.lessons.open = false
			stage.dialogue = false
	click(stage, hud.service_button(shop.Service.EXCHANGE).get_center())
	assert(shop.exchanging and stage.shop_open)
	click(stage, shop.action_button(0).get_center())
	assert(p.inventory.get("cloud_imprint", 0) == 1)
	click(stage, shop.close_button().get_center())
	for claimed in [false, true]:
		if claimed: q.counts[q.SIDE.id] = q.SIDE.goal
		stage.open_npc(stage.Npc.VENDOR)
		click(stage, hud.service_button(shop.Service.QUEST).get_center())
		assert(shop.quest_open and stage.shop_open)
		var yen := p.yen
		click(stage, shop.quest_action().get_center())
		assert(q.accepted(q.SIDE) and q.paid(q.SIDE) == claimed)
		assert(p.yen == yen + (q.SIDE.yen if claimed else 0))
	print("OK: late school lessons, exchange and side quest payment")

func run() -> void:
	assert(DirAccess.make_dir_absolute(folder) == OK)
	check_roster()
	for id in CampusGame.Classes.PROFILES:
		var stage: CampusGame = CAMPUS.instantiate()
		stage.class_id = id
		stage.save_path = folder.path_join(str(id) + ".cfg")
		root.add_child(stage)
		stage.set_physics_process(false)
		stage.layout()
		check_dungeons(stage)
		check_art(stage)
		check_route_hints(stage)
		check_growth(stage)
		if id == CampusGame.Classes.YUJI: await check_local_controls(stage)
		check_regions(stage)
		check_hint(stage)
		check_havens(stage)
		check_run_controls(stage)
		check_school(stage)
		stage.free()
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	quit()
