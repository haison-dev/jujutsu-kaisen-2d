extends "res://tools/check_regions.gd"

const Spawn := preload("res://world/encounters/encounter_spawn.gd")
const Enemy := preload("res://characters/enemies/forest_curse.gd")
const Ward := preload("res://characters/enemies/ward.gd")
const EXPECTED := {
	"s06": {&"moon_dregs": Spawn.Kind.FOREST_BOSS},
	"s09": {&"eso": Spawn.Kind.FOREST_BOSS, &"kechizu": Spawn.Kind.SHRINE_BOSS},
	"s12": {&"grasshopper": Spawn.Kind.FOREST_BOSS},
	"s14": {&"awasaka": Spawn.Kind.FOREST_BOSS, &"choso": Spawn.Kind.FINGER_BEARER},
}
const PAINTED: Array[StringName] = [&"moon_dregs", &"eso", &"kechizu", &"grasshopper", &"awasaka", &"choso"]

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var stage := create_stage("art.cfg")
	var seen: Array[StringName] = []
	var wards := 0
	for id: String in EXPECTED:
		var mission := stage.progress.story.chapters[stage.progress.story.index_of(id)]
		var actors := stage.encounters.activate(mission.fight_area(), false, false, mission.fight)
		for i in mission.fight.spawns.size():
			var spawn: Spawn = mission.fight.spawns[i]
			var enemy := actors[i] as Enemy
			if id == "s06" and spawn.wave == 1 and spawn.kind == Spawn.Kind.WARD:
				wards += 1
				check(spawn.skin == &"tentacle" and enemy is Ward and not enemy.boss, "Hai xúc tu S06 giữ loại WARD")
				check(enemy.skin and enemy.skin == load("res://characters/enemies/skins/tentacle.tres"), "Hình xúc tu giữ nguyên")
				continue
			if not EXPECTED[id].has(spawn.skin): continue
			check(enemy.boss and spawn.kind == EXPECTED[id][spawn.skin], "%s đúng loại boss" % spawn.skin)
			check(not seen.has(spawn.skin), "%s không bị lặp" % spawn.skin)
			seen.append(spawn.skin)
			if spawn.skin not in PAINTED: continue
			if not check(spawn.has_skin() and enemy.skin and enemy.skin == load(spawn.skin_path()), "Nạp hình " + spawn.skin): continue
			check(enemy.skin.validation_error(6).is_empty(), "Sáu khung " + spawn.skin)
			check(enemy.title == spawn.skin_title, "Tên " + spawn.skin)
			for hz in [30, 60, 120]: _check_pose(enemy, hz)
	for group: Dictionary in EXPECTED.values():
		for id: StringName in group: check(id in seen, "Đã gặp " + id)
	check(wards == 2, "Đủ hai xúc tu S06")
	print("Boss roles ", seen, ". Six-frame art ", PAINTED, ". Wards ", wards)
	stage.free()
	finish()

func _check_pose(enemy: Enemy, hz: int) -> void:
	enemy.reset()
	enemy.moving = false
	var frames := {}
	var dt := 1.0 / hz
	var at := enemy.position
	for i in hz * 2:
		var t := i * dt
		enemy.moving = t >= 0.20 and t < 1.20
		enemy.stride = fposmod(t, 1.0)
		enemy.charging = (1.60 - t) * 2.5 * enemy.TIMING.slam_charge_duration if t >= 1.2 and t < 1.60 else 0.0
		enemy.recovery = (2.0 - t) * 2.5 * enemy.TIMING.slam_recovery_duration if t >= 1.60 else 0.0
		enemy.animate(dt)
		frames[enemy.animation_frame() - enemy.SKIN_START] = true
	check(frames.size() == 6 and enemy.position == at, "Đủ tư thế và giữ vị trí %s ở %d Hz" % [enemy.title, hz])
	for index in 6: check(frames.has(index), "Thiếu khung %d của %s" % [index, enemy.title])
