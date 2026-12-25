extends RefCounted

const Story := preload("res://world/main_story.gd")
enum Scene { NONE, ENCOUNTER, RESCUE, AFTERMATH }
var scene := Scene.NONE
var replay := false
var passing := false

func depart(g: CampusGame) -> void:
	if not g.dialogue or not g.near_teacher(): return
	var s = g.progress.story
	var reporting: bool = s.step == Story.Step.REPORT
	var mission = s.current
	if reporting or s.step == Story.Step.OFFER:
		if g.progress.interact_story(g.save.checkpoint) != OK:
			g.hud.shop.notify_player("Chưa lưu được. Hãy thử lại.")
			return
	g.hud.expanded = true
	if reporting:
		g.dialogue = false
		g.life += g.progress.max_life - g.max_life
		g.max_life = g.progress.max_life
		g.hud.shop.notify_player("Đã nhận  ·  " + mission.reward())
		g.refresh_overlay()
	else:
		g.walk_to_zone(mission.area, s.step == Story.Step.COMPLETE)

func enter(g: CampusGame, peaceful := false) -> void:
	scene = Scene.NONE
	replay = false
	passing = peaceful
	if passing: return
	if not g.progress.story.has_area(g.map_index): return
	var s = g.progress.story
	replay = g.map_index != s.current.area or s.step == Story.Step.COMPLETE
	if g.map_index == Story.JOGO:
		g.trial.start(g)
		return
	var searching: bool = replay or s.step == Story.Step.SEARCH
	for actor in g.targets:
		if actor.boss == searching or (not replay and s.step == Story.Step.REPORT):
			actor.hp = 0
			actor.queue_redraw()

func on_defeat(g: CampusGame, boss: bool) -> void:
	if passing or not g.progress.story.has_area(g.map_index): return
	if replay:
		if not boss and g.targets.back().hp == 0 and not g.encounters.defeated.has(g.targets.size()-1): g.targets.back().reset()
		return
	var s = g.progress.story
	if s.step == Story.Step.SEARCH and not boss:
		s.step = Story.Step.BOSS
		scene = Scene.ENCOUNTER
		g.targets.back().reset()
	elif s.step == Story.Step.BOSS and boss:
		s.step = Story.Step.REPORT
		scene = Scene.RESCUE
		g.stop_auto(true)
		g.destination = Vector2.INF
		for actor in g.targets:
			actor.hp = 0
			actor.queue_redraw()
	else:
		return
	g.hud.reveal_combat_prompt()

func proceed() -> void:
	if scene == Scene.RESCUE:
		scene = Scene.AFTERMATH
	else:
		scene = Scene.NONE

func button(hud: CampusHUD) -> Rect2:
	return Rect2(hud.size_ui()*Vector2(0.5,0.82) - Vector2(155,0),Vector2(310,52))

func draw(hud: CampusHUD) -> void:
	var m = hud.g.progress.story.current
	var lines: PackedStringArray = m.encounter
	var caption := "Tiếp tục"
	if scene == Scene.RESCUE:
		lines = m.turning_point
		caption = m.finish
	elif scene == Scene.AFTERMATH:
		lines = m.aftermath
		caption = "Kết thúc nhiệm vụ"
	var rect := button(hud)
	var p := rect.position + Vector2(155,0)
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size_ui()),Color("0e071659"))
	hud.paper(Rect2(p-Vector2(430,142),Vector2(860,213)),Color("281823fa"),10)
	hud.text(m.title,p-Vector2(0,101),24,hud.GOLD,0)
	hud.draw_line(p+Vector2(-327,-87),p+Vector2(327,-87),Color("a76e41"),1)
	for i in 2:
		hud.text(lines[i],p+Vector2(0,-58+i*31),20,hud.IVORY,0)
	hud.shop.button(rect,caption + "   ›",true)
