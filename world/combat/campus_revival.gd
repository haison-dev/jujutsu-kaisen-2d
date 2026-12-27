extends RefCounted

const Economy := preload("res://world/equipment/hunt_economy.gd")
const PROTECTION := 2.0

var waiting := false
var message := ""

func begin(stage: CampusGame) -> void:
	waiting = true
	message = ""
	stage.dungeons.fail(stage)
	stage.hud.reveal_combat_prompt()
	stage.stop_auto(true)
	stage.destination = Vector2.INF
	stage.queued_skill = 0
	stage.strike.clear()
	stage.approaching = false
	stage.hurt = 0.0
	stage.hit_pause = 0.0
	stage.reset_hero_tint()
	var hero := stage.hero
	hero.action = -1
	hero.combo = 0
	hero.elapsed = 0.0
	hero.reaction.clear()
	hero.pose(0, 0, false)
	hero.begin_respawn(true)

func choose(stage: CampusGame, on_site: bool) -> void:
	if not waiting:
		return
	# A lost run ends here. No charm is used and nothing is taken.
	if stage.dungeons.active:
		waiting = false
		stage.dungeons.leave(stage)
		stage.layout()
		stage.hud.queue_redraw()
		return
	if stage.map_index == stage.Story.JOGO:
		waiting = false
		if on_site:
			stage.load_ground(stage.director.replay)
			stage.movement.arrive(stage.hero, stage.zone.gates[0])
			stage.hero.pose(0,0,false)
		else:
			stage.transfer(0)
		stage.layout()
		stage.hud.queue_redraw()
		return
	if on_site:
		if stage.progress.inventory.get(Economy.REVIVE, 0) < 1:
			return
		if not stage.economy.spend_revival_charm(stage.save):
			message = "Không thể lưu. Bạn vẫn còn bùa, hãy thử lại."
			return
	waiting = false
	message = ""
	if on_site:
		stage.life = stage.max_life
		stage.safe_time = PROTECTION
		if stage.megumi: stage.megumi.stand()
		if stage.hero.respawn:
			stage.hero.respawn.return_to_body()
	else:
		stage.transfer(stage.home_area())
	stage.layout()
	stage.hud.queue_redraw()
