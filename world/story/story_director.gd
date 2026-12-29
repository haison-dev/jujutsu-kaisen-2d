extends RefCounted

const Story := preload("res://world/story/main_story.gd")
const Sewer := preload("res://world/zones/sewer/sewer.gd")
const EXIT_RANGE := 150.0
enum Scene { NONE, ENCOUNTER, RESCUE, AFTERMATH, INTERLUDE }
var scene := Scene.NONE
var replay := false
var passing := false
# The chapter fought in this zone right now. Null for the older missions, which run on their own rules.
var event: Story.Mission
var wave := 0
var _before_practice := 0

# All waves are down and only the way out is left.
var leaving := false
var sewer: Sewer
var _sewer_moved := false
# The last page is closed, so the zone goes back to its everyday state.
var event_over := false

func sparring() -> bool:
	return _before_practice > 0

func _end_practice(g: CampusGame) -> void:
	if not sparring(): return
	g.life = mini(_before_practice, g.max_life)
	_before_practice = 0

func restart_practice(g: CampusGame) -> void:
	g.stop_auto(true)
	g.destination = Vector2.INF
	g.encounters.call_wave(wave)
	g.settle_targets()
	g.hero.position = g.constrain(g.targets.back().position - Vector2(355, 0))
	g.life = g.max_life
	g.hurt = 0.0
	g.safe_time = 1.0
	g.hero.reaction.clear()
	g.hero.action = -1
	g.queued_skill = 0
	if g.megumi:
		g.megumi.fall()
		g.megumi.stand()
	if g.arts: g.arts.clear()
	scene = Scene.ENCOUNTER
	g.hud.reveal_combat_prompt()

func depart(g: CampusGame) -> void:
	if not g.dialogue or not g.near_teacher(): return
	if g.progress.story.current.giver_area == 0: settle(g)
	else: g.walk_to_zone(Story.JOGO, true)

# Accept, collect or head out for the current chapter with whoever gave it.
func settle(g: CampusGame) -> void:
	var s := g.progress.story
	var reporting := s.step == Story.Step.REPORT
	var mission := s.current
	if reporting or s.step == Story.Step.OFFER:
		if s.step == Story.Step.OFFER and g.level < mission.min_level:
			g.hud.shop.notify_player("Cần cấp %d." % mission.min_level)
			return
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
		g.walk_to_zone(g.guide.chapter_area(g))

func enter(g: CampusGame, peaceful := false) -> void:
	scene = Scene.NONE
	_end_practice(g)
	replay = false
	event_over = false
	passing = peaceful
	leaving = false
	if passing: return
	if event:
		_begin_event(g)
		return
	if g.map_index > Story.JOGO: return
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

func _begin_event(g: CampusGame) -> void:
	var s := g.progress.story
	replay = event != s.current or s.step == Story.Step.COMPLETE
	if event.fight_area() != event.area:
		_begin_sewer(g)
		return
	# A retry starts at the first wave after the search once that search is done.
	wave = 1 if not replay and s.step == Story.Step.BOSS else 0
	g.encounters.call_wave(wave)
	if event.id == "s07" and wave == 1: _before_practice = g.max_life

func _begin_sewer(g: CampusGame) -> void:
	if not sewer:
		sewer = Sewer.new(g.progress.s05, g.PROJECT)
		sewer.bind(g.targets)
		sewer.milestone_reached.connect(_on_sewer_moved)
	sewer.quest = g.progress.s05
	if replay:
		# A rematch must not touch the saved steps.
		sewer.quest = Sewer.Quest.new()
		sewer.quest.restore({"step": int(Sewer.Quest.Step.SEWER), "clues": Sewer.Quest.ALL_CLUES, "identified": false}, true)
	_sewer_moved = false
	sewer.start()

# Both clues in the theatre open the way down.
func _search_theatre(g: CampusGame) -> void:
	var inquiry := g.progress.s05
	var clue := inquiry.clue_near(g.hero.position, g.PROJECT)
	if clue < 0 or not inquiry.inspect(clue): return
	g.hud.shop.notify_player(inquiry.mission.clue_notes[clue])
	if inquiry.sewer_open(): g.progress.story.step = Story.Step.BOSS
	g.checkpoint()

# Runs once per step after the enemies have moved.
func tick(g: CampusGame) -> void:
	if g.progress.s05.step == Sewer.Quest.Step.INVESTIGATE and g.map_index == g.progress.s05.mission.area: _search_theatre(g)
	if not event or scene != Scene.NONE: return
	if event.fight_area() != event.area:
		_tick_sewer(g)
		return
	if leaving:
		if ((g.hero.position - event.way_out) / g.PROJECT).length() < EXIT_RANGE: _finish(g)
		return
	if g.encounters.wave_left(wave) > 0: return
	if wave < event.fight.last_wave:
		wave += 1
		g.encounters.call_wave(wave)
		g.settle_targets()
		if wave == 1:
			if event.id == "s07":
				_before_practice = g.life
				g.life = g.max_life
			_reach(g, Story.Step.BOSS)
			scene = Scene.ENCOUNTER
		elif wave == event.fight.last_wave and not event.interlude.is_empty():
			scene = Scene.INTERLUDE
		g.hud.reveal_combat_prompt()
	elif event.way_out != Vector2.ZERO:
		leaving = true
		g.stop_auto(true)
		g.hud.shop.notify_player("Chạy tới lối thoát.")
	else:
		_finish(g)

# A lambda here would keep this object alive for good.
func _on_sewer_moved() -> void:
	_sewer_moved = true

func _tick_sewer(g: CampusGame) -> void:
	sewer.advance(g.hero.position, g.auto_combat)
	if not _sewer_moved: return
	_sewer_moved = false
	match sewer.quest.step:
		Sewer.Quest.Step.SEWER: scene = Scene.ENCOUNTER
		Sewer.Quest.Step.REPORT:
			_finish(g)
			return
	g.hud.reveal_combat_prompt()
	g.checkpoint()

func _reach(g: CampusGame, step: Story.Step) -> void:
	if replay: return
	g.progress.story.step = step
	g.checkpoint()

func _finish(g: CampusGame) -> void:
	_end_practice(g)
	_reach(g, Story.Step.REPORT)
	scene = Scene.RESCUE
	leaving = false
	g.stop_auto(true)
	g.destination = Vector2.INF
	g.hud.reveal_combat_prompt()

func on_defeat(g: CampusGame, boss: bool) -> void:
	# Kills on a farm or in a dungeon never move a chapter that is fought elsewhere.
	if event or g.map_index > Story.JOGO: return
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
		if scene == Scene.AFTERMATH and event: event_over = true
		scene = Scene.NONE

func button(hud: CampusHUD) -> Rect2:
	return Rect2(hud.size_ui()*Vector2(0.5,0.82) - Vector2(155,0),Vector2(310,52))

func draw(hud: CampusHUD) -> void:
	var m: Story.Mission = event if event else hud.g.progress.story.current
	var lines := m.encounter
	var caption := "Tiếp tục"
	if scene == Scene.INTERLUDE: lines = m.interlude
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
