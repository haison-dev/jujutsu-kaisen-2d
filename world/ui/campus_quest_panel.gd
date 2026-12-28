extends RefCounted

const ICONS := preload("res://world/ui/art/quest_icons.png")
const PANEL := Rect2(22, 178, 238, 108)
const ICON := Rect2(4, 163, 40, 40)
const MINIMIZE := Rect2(260, 174, 30, 32)
const ROWS := 2
const ROW_HEIGHT := 38
const LIST := Rect2(27, 203, 225, ROWS * ROW_HEIGHT)
const LABELS := [["Nv. Chính", "Nv. Ngày"], ["Tổ đội", "Bang hội"]]

var first := 0
var zone := -1
var daily := false
var social_open := true
var guild := false

func social_offset(hud: CampusHUD) -> Vector2:
	return Vector2(0, 124 if hud.expanded else 48)

func expand_button() -> Rect2:
	return Rect2(47, 174, 30, 32)

func scroll(hud: CampusHUD, point: Vector2, direction: int) -> void:
	if not hud.expanded or daily or not PANEL.has_point(point): return
	var count := objectives(hud.g).size()
	first = clampi(first + direction, 0, maxi(0, count - ROWS))
	hud.queue_redraw()

# Leave the tab and collapse buttons active. An NPC behind a faded row can still be selected.
func _npc_under_row(hud: CampusHUD, point: Vector2, offset: Vector2) -> bool:
	if hud.g.map_index != 0 or not LIST.has_point(point - offset): return false
	var world := hud.get_viewport().canvas_transform.affine_inverse() * (point * hud.scale)
	return hud.g.npc_at(world) >= 0

func click(hud: CampusHUD, point: Vector2) -> bool:
	var local := point - social_offset(hud)
	if ICON.has_point(local) or (MINIMIZE if social_open else expand_button()).has_point(local):
		social_open = not social_open
		return true
	if social_open and PANEL.has_point(local):
		if _npc_under_row(hud, point, social_offset(hud)): return false
		if local.y < LIST.position.y: guild = local.x >= PANEL.get_center().x
		return true
	if ICON.has_point(point) or (MINIMIZE if hud.expanded else expand_button()).has_point(point):
		hud.expanded = not hud.expanded
		return true
	if not hud.expanded or not PANEL.has_point(point): return false
	if point.y < LIST.position.y:
		daily = point.x >= PANEL.get_center().x
		return true
	if _npc_under_row(hud, point, Vector2.ZERO): return false
	if daily or not LIST.has_point(point): return true
	var stage := hud.g
	var count := objectives(stage).size()
	if count > ROWS and point.x >= LIST.end.x - 16:
		scroll(hud, point, -1 if point.y < LIST.get_center().y else 1)
		return true
	var index := first + floori((point.y - LIST.position.y) / ROW_HEIGHT)
	if index >= count: return true
	if stage.dungeons.active and index == 1:
		hud.dungeons.request_exit(stage)
		return true
	if stage.guide.covers(stage):
		stage.guide.follow(stage, index)
		return true
	var q = stage.progress.quests
	if stage.director.passing:
		if index == 0: stage.walk_to_zone(stage.onward_area())
		else: stage.replay_story()
	elif stage.map_index == stage.DETENTION_WING:
		if index == 0 and not q.ready(q.HUNT): walk_to_target(hud, false)
		elif index == 0: stage.walk_to_zone(stage.KAWASAKI)
		elif index == 1 and stage.zone_locked(stage.Story.JOGO): stage.walk_to_zone(0)
		else: stage.walk_to_zone(stage.Story.JOGO if index == 1 else stage.Story.EISHU)
	elif stage.map_index == stage.SHRINE:
		var quest = q.ALL[index]
		if q.paid(quest) or q.ready(quest) or not q.accepted(quest):
			stage.walk_to_zone(0)
		else:
			walk_to_target(hud,quest.boss)
	elif stage.map_index == 0:
		if index == 0:
			if stage.progress.story.current.giver_area != 0:
				if stage.progress.story.step != stage.Story.Step.COMPLETE:
					stage.walk_to_zone(stage.progress.story.current.giver_area)
			elif stage.training in [1, 2] and hud.lessons.has_news():
				hud.lessons.toggle()
			elif stage.training in [1, 2]:
				hud.request_walk(stage.training_post_position - Vector2(stage.hero.STRIKE_GAP, 0))
			else:
				stage.approach_npc(false)
		elif not stage.progress.forest_complete:
			hud.request_walk(stage.zone.gate)
		elif stage.training == 3:
			var quest = q.ALL[index - 1]
			if q.accepted(quest) and not q.ready(quest) and not q.paid(quest):
				stage.request_shrine()
			else:
				stage.approach_npc(quest == q.SIDE)
	elif stage.map_index == stage.Story.JOGO:
		if stage.trial.phase == stage.Trial.Phase.FINISHED:
			stage.walk_to_zone(0)
		else:
			walk_to_target(hud,stage.trial.phase == stage.Trial.Phase.BOSS)
	elif stage.in_forest_hunt:
		_follow_forest_goal(hud, index)
	elif stage.director.replay or stage.progress.story.step == stage.Story.Step.REPORT:
		stage.walk_to_zone(0)
	else:
		walk_to_target(hud,stage.progress.story.step == stage.Story.Step.BOSS)
	return true

func _forest_goal(stage: CampusGame, index: int) -> int:
	if stage.training < 3: return 0
	if stage.progress.forest_complete:
		if index == 1: return 0
		return stage.FOREST_BOSS if stage.map_index == stage.FOREST else stage.FOREST
	var boss_first := stage.encounters.mobs_owed() == 0 or (stage.map_index == stage.FOREST_BOSS and stage.encounters.boss_owed() > 0)
	if index == 0: return stage.FOREST_BOSS if boss_first else stage.FOREST
	return stage.FOREST if boss_first else stage.FOREST_BOSS

func _follow_forest_goal(hud: CampusHUD, index: int) -> void:
	var stage := hud.g
	var goal := _forest_goal(stage, index)
	if not stage.progress.forest_complete and stage.training >= 3:
		if goal == stage.FOREST and stage.encounters.mobs_owed() == 0: return
		if goal == stage.FOREST_BOSS and stage.encounters.boss_owed() == 0: return
	if goal != stage.map_index:
		stage.walk_to_zone(goal)
		return
	var target := stage.auto_combat.focus.nearest(stage.targets, stage.hero.position, stage.auto_skip())
	if target >= 0: hud.request_walk(stage.targets[target].position - Vector2(130, 0))

func walk_to_target(hud: CampusHUD, boss: bool) -> void:
	var stage := hud.g
	var closest := Vector2.INF
	for actor in stage.targets:
		if actor.hp > 0 and actor.boss == boss and actor.position.distance_to(stage.hero.position) < closest.distance_to(stage.hero.position):
			closest = actor.position
	if closest.is_finite(): hud.request_walk(closest - Vector2(130,0))

# Hover restores the panel for reading even where clicks pass through to an NPC.
func opacity(hud: CampusHUD, offset: Vector2, opened: bool, mouse: Vector2) -> float:
	if hud.g.map_index != 0: return 1.0
	var button := MINIMIZE if opened else expand_button()
	var local_mouse := mouse - offset
	if ICON.has_point(local_mouse) or button.has_point(local_mouse) or (opened and PANEL.has_point(local_mouse)):
		return 1.0
	var camera := hud.get_viewport().canvas_transform
	var screen_scale := hud.scale
	if _covers(camera, screen_scale, offset, hud.g.hero.position, opened, button): return 0.18
	for npc in hud.g.npcs.values():
		if _covers(camera, screen_scale, offset, npc.feet, opened, button): return 0.5
	return 1.0

func _covers(camera: Transform2D, scale: Vector2, offset: Vector2, feet: Vector2, opened: bool, button: Rect2) -> bool:
	var body := camera * Rect2(feet - Vector2(122, 305), Vector2(244, 320))
	var local := Rect2(body.position / scale - offset, body.size / scale)
	return ICON.intersects(local) or button.intersects(local) or (opened and PANEL.intersects(local))

func draw(hud: CampusHUD) -> void:
	draw_panel(hud, Vector2.ZERO, false, hud.expanded, daily)
	draw_panel(hud, social_offset(hud), true, social_open, guild)

func draw_panel(hud: CampusHUD, offset: Vector2, social: bool, opened: bool, second: bool) -> void:
	var tint := Color(Color.WHITE, opacity(hud, offset, opened, hud.get_local_mouse_position()))
	var box := Rect2(PANEL.position + offset, PANEL.size)
	var center := box.get_center()
	if opened:
		var head := Rect2(box.position, Vector2(box.size.x, LIST.position.y - PANEL.position.y))
		hud.draw_polygon(PackedVector2Array([Vector2(box.position.x, head.end.y), Vector2(box.end.x, head.end.y), box.end, Vector2(box.position.x, box.end.y)]),
			PackedColorArray([Color("2b1711d8") * tint, Color("2b1711d8") * tint, Color("4a2d1c98") * tint, Color("4a2d1c98") * tint]))
		hud.draw_rect(head, Color("5a3519f0") * tint)
		var half := Rect2(head.position + Vector2(head.size.x * 0.5 * int(second), 0), Vector2(head.size.x * 0.5, head.size.y))
		hud.Look.strip(hud, half, Color("b9752ae0") * tint, 30, 30)
		hud.draw_rect(box, Color("e6c27ab0") * tint, false, 1.5)
		for i in 2:
			var at := Vector2(center.x + (-46 if i == 0 else 54), box.position.y + 19)
			hud.text(LABELS[int(social)][i], at, 17, tint if i == int(second) else Color("e3c9a2") * tint, 5)
		if social or second:
			hud.text("Chưa mở", center + Vector2(0, 17), 17, hud.IVORY * tint, 5)
		else:
			draw_objectives(hud, tint)
	var cell := ICONS.get_size().y
	hud.draw_texture_rect_region(ICONS, Rect2(ICON.position + offset, ICON.size), Rect2(cell * int(social), 0, cell, cell), tint)
	var button := MINIMIZE if opened else expand_button()
	hud.Look.chevron(hud, button.get_center() + offset, 24, opened, button.has_point(hud.get_local_mouse_position() - offset), tint)

func draw_objectives(hud: CampusHUD, tint: Color) -> void:
	var rows := objectives(hud.g)
	if zone != hud.g.map_index:
		first = 0
		zone = hud.g.map_index
	first = clampi(first, 0, maxi(0, rows.size() - ROWS))
	for i in mini(ROWS, rows.size()):
		var index := first + i
		var row := Rect2(LIST.position + Vector2(0, i * ROW_HEIGHT), Vector2(211, ROW_HEIGHT))
		if tint.a == 1.0 and row.has_point(hud.get_local_mouse_position()): hud.draw_rect(row, Color("ffde9226"))
		var color := Color("ffda61") if index == 0 else Color.WHITE
		if rows[index].begins_with("Đã "): color = Color("b7ffc6")
		var label := ("– " if index == 0 else "• ") + rows[index]
		var fits := not label.contains("\n") and hud.font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= row.size.x
		var size := 17 if fits else 15
		var at := hud.crisp(row.position + Vector2(4, 25 if fits else 16))
		hud.draw_multiline_string_outline(hud.font, at, label, HORIZONTAL_ALIGNMENT_LEFT, row.size.x, size, 2, 5, hud.Look.INK * tint)
		hud.draw_multiline_string(hud.font, at, label, HORIZONTAL_ALIGNMENT_LEFT, row.size.x, size, 2, color * tint)
	if rows.size() > ROWS:
		var track := Rect2(LIST.end.x - 4, LIST.position.y + 3, 3, LIST.size.y - 10)
		hud.draw_rect(track, hud.Look.INK * tint)
		var unit := track.size.y / rows.size()
		hud.draw_rect(Rect2(track.position + Vector2(0, first * unit), Vector2(3, unit * ROWS)), hud.GOLD * tint)

func objectives(g: CampusGame) -> Array[String]:
	if g.guide.covers(g):
		var rows := g.guide.goals(g)
		if g.dungeons.active and not g.dungeons.over and Time.get_ticks_msec() < g.hud.dungeons.confirm_until:
			rows[1] = "Xác nhận rời phó bản"
		return rows
	var school := "Về bảng liên lạc" if g.gojo_gone else "Về trường gặp Gojo"
	var quests := g.progress.quests
	var hunt := "Nhận việc săn · Nitta"
	if quests.paid(quests.HUNT): hunt = "Đã xong việc săn"
	elif quests.ready(quests.HUNT): hunt = "Nhận thưởng · Nitta"
	elif quests.accepted(quests.HUNT): hunt = "Việc săn · " + quests.tally(quests.HUNT)
	if g.director.passing:
		var next := g.onward_area()
		var action := school if next == 0 else "Đi tới " + g.zones[next].title
		return [action, "Đấu lại " + g.zone.title]
	if g.map_index == g.DETENTION_WING:
		var goal := "Tìm quái cấp %d" % g.zone.encounter.mob_level
		if quests.accepted(quests.HUNT) and not quests.paid(quests.HUNT): goal = hunt
		var onward := "Về trường gặp Gojo" if g.zone_locked(g.Story.JOGO) else "Đường núi · Cổng phải"
		return [goal, onward, "Trại Eishu · Cổng trái"]
	if g.training < 3:
		var task := "Gặp Gojo ở Cao chuyên Tokyo"
		if g.map_index != 0: task = "Về sân tập để tiếp tục bài tập"
		elif g.training > 0:
			var id := g.progress.tutorial.skill()
			var slot := g.combat.profile.skill_slots.find(id)
			task = "Học %s · Kỹ năng" % g.skill_title(slot)
			if g.progress.lessons.is_learned(id):
				task = "%s [%s] vào người rơm" % [g.skill_title(slot), g.bindings.skill_label(slot)]
		return [task, "Mảnh bùa trúc  × %d" % g.progress.inventory.get(g.Progress.CHARM, 0)]
	var q = g.progress.quests
	var s = g.progress.story
	if g.in_forest_hunt:
		if g.progress.forest_complete:
			var next := _forest_goal(g, 0)
			return ["Tới " + g.zones[next].title, school]
		var remaining := g.encounters.mobs_owed()
		var mobs := "Đã dọn đủ quái" if remaining == 0 else "Rừng trúc · Còn %d điểm quái" % remaining
		var boss := ("Đã hạ " if g.encounters.boss_owed() == 0 else "Hạ ") + g.forest_boss_name()
		if g.map_index == g.FOREST and g.encounters.boss_owed() > 0:
			boss = "Tới %s\n   %s" % [g.zones[g.FOREST_BOSS].title, boss]
		if _forest_goal(g, 0) == g.FOREST_BOSS: return [boss, mobs]
		return [mobs, boss]
	if g.map_index == g.Story.JOGO: return g.trial.objectives(g)
	if g.progress.story.has_area(g.map_index):
		if g.director.replay: return ["Ôn lại trận chiến", school]
		if s.step == s.Step.SEARCH: return [s.current.search, "Tìm trong tòa nhà" if s.chapter == 0 else "Khám xét khu giam giữ"]
		if s.step == s.Step.REPORT: return ["Đã hoàn thành  ·  Về trường", "Gặp Gojo nhận thưởng"]
		if g.map_index == g.Story.EISHU:
			var skills = g.targets.back().special
			return [s.current.objective, "Đánh trúng và ở gần  ·  %d giây" % ceili(skills.HOLD-skills.held)]
		return [s.current.objective, "Giải cứu đứa trẻ"]
	if g.map_index == 0:
		var objective := "Gặp Gojo nhận nhiệm vụ"
		if s.step == s.Step.REPORT: objective = "Gặp Gojo nhận thưởng"
		elif s.step == s.Step.COMPLETE: objective = "Đã hoàn thành tuyến chính"
		elif s.step != s.Step.OFFER: objective = "Gặp Gojo để tiếp tục"
		if s.current.giver_area != 0 and s.step != s.Step.COMPLETE:
			objective = "Đến " + g.zones[s.current.giver_area].title
		if not g.progress.forest_complete: return [objective, "Dọn Rừng trúc"]
		var rows: Array[String] = [objective]
		for quest in q.ALL:
			var npc := "Gojo" if quest.boss else "Maki"
			if quest.boss and g.gojo_gone: npc = "Bảng liên lạc"
			if not quest.boss and g.maki_gone: npc = "Tủ tiếp tế"
			if q.paid(quest): rows.append("Đã hoàn thành · " + quest.title)
			elif q.ready(quest): rows.append("Trả nhiệm vụ · " + npc)
			elif q.accepted(quest): rows.append(quest.title + " · " + q.tally(quest))
			else: rows.append(npc + " · " + quest.title)
		return rows
	var main := "Bảng liên lạc · Nhận việc ở đền" if g.gojo_gone else "Gặp Gojo nhận việc ở đền"
	if q.paid(q.MAIN): main = "Đã hoàn thành  ·  " + q.MAIN.title
	elif q.ready(q.MAIN): main = "Trả việc tại bảng liên lạc" if g.gojo_gone else "Trả nhiệm vụ cho Gojo"
	elif q.accepted(q.MAIN):
		main = "Hạ %s  %s" % [q.MAIN.title, q.tally(q.MAIN)]
	var side := "Việc phụ · Tủ tiếp tế" if g.maki_gone else "Nhiệm vụ phụ  ·  Gặp Maki"
	if q.paid(q.SIDE): side = "Đã hoàn thành  ·  " + q.SIDE.title
	elif q.ready(q.SIDE): side = "Nhận thưởng tại tủ tiếp tế" if g.maki_gone else "Nhận thưởng tại Maki"
	elif q.accepted(q.SIDE): side = "Phụ  ·  Quái thường ở đền  " + q.tally(q.SIDE)
	return [main, side]
