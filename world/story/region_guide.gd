extends RefCounted

# Says what to do next in the zones from Kawasaki on, for whoever gives the work and for the quest panel.
const Story := preload("res://world/story/main_story.gd")
const Step := Story.Step
enum Goal { MAIN, FIGHT, HUNT, SHOP, DUNGEON, TACTICS, REMATCH, HAVEN, WAVE, LEAVE, SUKUNA }

func covers(g: CampusGame) -> bool:
	return g.dungeons.active or g.map_index == g.KAWASAKI or g.map_index > g.FOREST_BOSS

# Where the current chapter needs the hero now.
func chapter_area(g: CampusGame) -> int:
	var story := g.progress.story
	if story.step in [Step.OFFER, Step.REPORT, Step.COMPLETE]: return story.current.giver_area
	if story.current.id == g.progress.s05.mission.id and not g.progress.s05.sewer_open(): return story.current.area
	return story.current.fight_area()

# The best open farm for this level.
func farm_area(g: CampusGame) -> int:
	var best := g.FOREST
	for zone in g.zones:
		if not zone.encounter or not zone.encounter.individual_respawn or g.zone_locked(zone.area): continue
		if zone.encounter.mob_level > g.level + 5: continue
		if zone.encounter.mob_level > g.zones[best].encounter.mob_level: best = zone.area
	return best

# Takeda shares Nanami's notes without reopening his missions.
func _reading(g: CampusGame) -> bool:
	return g.speaker == g.Npc.NANAMI and g.nanami_gone

func lines(g: CampusGame) -> PackedStringArray:
	if _reading(g): return PackedStringArray(["Nanami để lại cách nhận ra từng đòn của chú linh.", "Cậu muốn xem trang nào trong sổ tay của anh ấy?"])
	var story := g.progress.story
	var mission := story.current
	if story.step == Step.COMPLETE:
		return PackedStringArray(["Hồ sơ Shibuya đã khép lại. Cảm ơn cậu đã đi tới cùng.", "Khu săn và phó bản vẫn mở như trước."])
	if mission.giver_area != g.map_index:
		return PackedStringArray(["Ở đây tạm yên rồi.", "Việc tiếp theo ở " + g.zones[mission.giver_area].title + "."])
	match story.step:
		Step.OFFER: return mission.briefing
		Step.REPORT: return PackedStringArray(["Cậu đã làm rất tốt. Nghỉ một lát đi.", "Thưởng  ·  " + mission.reward()])
	return PackedStringArray([mission.search if story.step == Step.SEARCH else mission.objective, "Địa điểm  ·  " + g.zones[chapter_area(g)].title])

func blocked(g: CampusGame) -> String:
	if _reading(g): return ""
	var story := g.progress.story
	if story.step == Step.OFFER and story.current.giver_area == g.map_index and g.level < story.current.min_level:
		return "Cần cấp %d" % story.current.min_level
	return ""

func action(g: CampusGame) -> String:
	var story := g.progress.story
	if _reading(g) or story.step == Step.COMPLETE: return "Đóng"
	if story.current.giver_area == g.map_index:
		if story.step == Step.OFFER: return "Nhận nhiệm vụ"
		if story.step == Step.REPORT: return "Nhận thưởng"
	return "Đến " + g.zones[chapter_area(g)].title

func choose(g: CampusGame) -> void:
	if not g.dialogue or g.speaker not in [g.Npc.ENVOY, g.Npc.NANAMI] or not g.in_npc_range(g.speaker): return
	if _reading(g):
		g.dialogue = false
		return
	var story := g.progress.story
	if story.step in [Step.OFFER, Step.REPORT] and story.current.giver_area == g.map_index:
		g.director.settle(g)
		return
	g.dialogue = false
	if story.step != Step.COMPLETE: g.walk_to_zone(chapter_area(g))

func goals(g: CampusGame) -> Array[String]:
	var rows: Array[String] = []
	for goal in _goals(g): rows.append(_text(g, goal))
	return rows

func follow(g: CampusGame, index: int) -> void:
	var rows := _goals(g)
	if index < 0 or index >= rows.size(): return
	match rows[index]:
		Goal.MAIN: _follow_chapter(g)
		Goal.FIGHT: _follow_fight(g)
		Goal.HUNT: _follow_hunt(g)
		Goal.SHOP: g.approach(g.Npc.MEI_MEI)
		Goal.DUNGEON: g.approach(g.Npc.COORDINATOR)
		Goal.TACTICS: g.approach(g.Npc.NANAMI)
		Goal.SUKUNA:
			if g.map_index != g.progress.sukuna.AREA: g.walk_to_zone(g.progress.sukuna.AREA)
			elif g.encounters.sukuna.hp > 0:
				g.walk_to(g.encounters.sukuna.position - Vector2(145, 0))
				g.auto_combat.select_target(g.targets.find(g.encounters.sukuna), g.targets, true)
			else: g.hud.shop.notify_player(g.progress.sukuna.label())
		Goal.REMATCH: g.replay_story()
		Goal.HAVEN: g.walk_to_zone(g.home_area())
		Goal.WAVE: _walk_to_nearest(g)
		Goal.LEAVE: g.dungeons.leave(g)

func _goals(g: CampusGame) -> Array[Goal]:
	if g.dungeons.active: return [Goal.WAVE, Goal.LEAVE]
	if g.director.event: return [Goal.FIGHT, Goal.HAVEN]
	if g.zone.is_haven:
		var services: Array[Goal] = [Goal.MAIN, Goal.HUNT, Goal.SHOP, Goal.DUNGEON]
		if g.npcs.has(g.Npc.NANAMI): services.append(Goal.TACTICS)
		if g.map_index == 27 and g.progress.story.finished("s17"): services.insert(1, Goal.SUKUNA)
		return services
	var rows: Array[Goal] = [Goal.MAIN]
	if g.map_index == g.progress.sukuna.AREA and g.progress.story.finished("s17"): rows.append(Goal.SUKUNA)
	if g.local_hunt(): rows.append(Goal.HUNT)
	if g.progress.story.fight_at(g.map_index, true): rows.append(Goal.REMATCH)
	return rows

func _text(g: CampusGame, goal: Goal) -> String:
	match goal:
		Goal.SUKUNA: return g.progress.sukuna.label()
		Goal.MAIN: return _chapter_text(g)
		Goal.FIGHT: return _fight_text(g)
		Goal.HUNT: return _hunt_text(g)
		Goal.SHOP: return "Mua bán · " + g.npcs[g.Npc.MEI_MEI].title
		Goal.DUNGEON: return "Phó bản · Theo cấp"
		Goal.TACTICS: return "Đọc sổ tay · Nanami" if g.nanami_gone else "Chiến thuật · Nanami"
		Goal.WAVE: return _run_text(g)
		Goal.LEAVE: return exit_label(g)
		Goal.REMATCH: return "Đấu lại · " + g.progress.story.fight_at(g.map_index, true).title
	return "Về " + g.zones[g.home_area()].title

func _chapter_text(g: CampusGame) -> String:
	var story := g.progress.story
	var mission := story.current
	if story.step == Step.COMPLETE: return "Đã khép lại hồ sơ Shibuya"
	var at := chapter_area(g)
	if story.step == Step.OFFER and g.level < mission.min_level:
		return "Đạt cấp %d · Săn ở %s" % [mission.min_level, g.zones[farm_area(g)].title]
	if at != g.map_index: return "Đi tới " + g.zones[at].title
	if story.step == Step.OFFER: return "Nhận việc · " + g.npcs[_giver(g)].title
	if story.step == Step.REPORT: return "Nhận thưởng · " + g.npcs[_giver(g)].title
	var inquiry := g.progress.s05
	return "%s · %d/2" % [mission.search, int(inquiry.has_clue(inquiry.Clue.SEAT)) + int(inquiry.has_clue(inquiry.Clue.EXIT))]

func _fight_text(g: CampusGame) -> String:
	var director := g.director
	var mission := director.event
	if mission.fight_area() != mission.area: return " · ".join(director.sewer.objectives())
	if director.leaving: return "Chạy tới lối thoát"
	var left := g.encounters.wave_left(director.wave)
	return "%s · Còn %d" % [mission.search if director.wave == 0 else mission.wave_goal(director.wave), left]

func exit_label(g: CampusGame) -> String:
	if g.dungeons.over: return "Trở về"
	if g.dungeons.hunt: return "Rời cuộc thi"
	return "Rời giải đấu" if g.dungeons.tournament else "Rời phó bản"

func _run_text(g: CampusGame) -> String:
	var run := g.dungeons
	if run.hunt: return run.activities.headline(g)
	@warning_ignore("integer_division")
	var clock := "%d:%02d" % [ceili(run.seconds_left) / 60, ceili(run.seconds_left) % 60]
	if run.won and run.tournament: return "Vô địch · Về sau " + clock
	if run.won: return "Đã vượt phó bản · Về sau " + clock
	if run.over: return "Chưa vượt qua · Về sau " + clock
	var label := "Trận" if run.tournament else "Ải"
	return "%s %d/%d · Còn %d · %s" % [label, run.wave, run.waves, g.encounters.wave_left(run.wave - 1), clock]

func _hunt_text(g: CampusGame) -> String:
	var quests := g.progress.quests
	var hunt := g.local_hunt()
	if quests.paid(hunt): return "Đã xong việc săn"
	if quests.ready(hunt): return "Nhận thưởng · Kudo"
	if quests.accepted(hunt): return "Việc săn · " + quests.tally(hunt)
	return "Nhận việc săn · Kudo"

func _giver(g: CampusGame) -> int:
	return g.Npc.NANAMI if g.map_index == g.KAWASAKI else g.Npc.ENVOY

func _follow_chapter(g: CampusGame) -> void:
	var story := g.progress.story
	if story.step == Step.COMPLETE: return
	if story.step == Step.OFFER and g.level < story.current.min_level:
		g.walk_to_zone(farm_area(g))
		return
	var at := chapter_area(g)
	if at != g.map_index:
		g.walk_to_zone(at)
	elif g.zone.is_haven:
		g.approach(_giver(g) as CampusGame.Npc)
	else:
		var inquiry := g.progress.s05
		var seat: Vector2 = inquiry.mission.clue_positions[inquiry.Clue.SEAT]
		g.walk_to(inquiry.mission.clue_positions[inquiry.Clue.EXIT] if inquiry.has_clue(inquiry.Clue.SEAT) else seat)

func _follow_fight(g: CampusGame) -> void:
	var director := g.director
	var mission := director.event
	if director.leaving:
		g.walk_to(mission.way_out)
		return
	if mission.fight_area() != mission.area and director.sewer.quest.step == director.Sewer.Quest.Step.STAIRS:
		g.walk_to(director.sewer.quest.mission.stairs)
		return
	_walk_to_nearest(g)

func _walk_to_nearest(g: CampusGame) -> void:
	var target := g.auto_combat.focus.nearest(g.targets, g.hero.position, {})
	if target >= 0: g.walk_to(g.targets[target].position - Vector2(130, 0))

func _follow_hunt(g: CampusGame) -> void:
	var quests := g.progress.quests
	var hunt := g.local_hunt()
	if quests.paid(hunt): return
	if quests.ready(hunt) or not quests.accepted(hunt):
		if g.map_index == hunt.board: g.approach(g.Npc.NITTA)
		else: g.walk_to_zone(hunt.board)
	elif g.map_index != g.local_hunt_area():
		g.walk_to_zone(g.local_hunt_area())
