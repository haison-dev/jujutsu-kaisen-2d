extends Resource

const Band := preload("res://world/activities/hunt_band.gd")
const Definition := preload("res://world/encounters/encounter_definition.gd")
const Dungeon := preload("res://world/dungeons/dungeon.gd")
const Zone := preload("res://world/zones/zone.gd")

@export var seconds: float
@export var runs_per_day: int
# Runs of the day that also work outside the opening hours.
@export var extra_runs: int
@export var respawn_seconds: float
# Health of the enemies next to the farm. They give the same EXP, so more health means less EXP an hour.
@export var health_factor: float
# Longest wait before the next enemy comes back as an elite.
@export var elite_seconds: float

@export_group("Score")
@export var points: Dictionary[int, int] = {}
@export var elite_factor: int
# A streak lasts this long after each kill.
@export var streak_seconds: float
# Every so many kills in a row add this many percent, up to the limit.
@export var streak_step: int
@export var streak_bonus: int
@export var streak_limit: int

@export var bands: Array[Band] = []

func valid(zones: Array[Zone]) -> bool:
	for amount: float in [seconds, respawn_seconds, health_factor, elite_seconds, streak_seconds]:
		if not is_finite(amount) or amount <= 0.0: return false
	if runs_per_day < 1 or extra_runs < 1 or extra_runs > runs_per_day or elite_factor < 1: return false
	if streak_step < 1 or streak_bonus < 0 or streak_limit < 0: return false
	var from := 1
	for band in bands:
		if not band or not band.valid() or band.levels.x != from: return false
		from = band.levels.y + 1
		var farm := zones[band.area].encounter
		if not farm or not farm.individual_respawn: return false
		for spawn in farm.spawns:
			if points.get(spawn.kind, 0) <= 0: return false
	return not bands.is_empty()

func band_for_level(level: int) -> int:
	for i in bands.size():
		if level >= bands[i].levels.x and level <= bands[i].levels.y: return i
	return -1

func bonus(streak: int) -> int:
	@warning_ignore("integer_division")
	return mini(streak / streak_step * streak_bonus, streak_limit)

# What one kill is worth when it is the last of this many in a row.
func score(kind: int, elite: bool, streak: int) -> int:
	return roundi(points[kind] * (elite_factor if elite else 1) * (100 + bonus(streak)) / 100.0)

# The run as the dungeons see it. The farm itself stays as it is.
func build(index: int, title: String, farm: Definition) -> Dungeon:
	var band := bands[index]
	var fight := Definition.new()
	fight.id = StringName("hunt_contest_%d" % index)
	fight.spawns = farm.spawns
	fight.individual_respawn = true
	fight.respawn_seconds = respawn_seconds
	fight.mob_level = band.mob_level if band.mob_level > 0 else farm.mob_level
	fight.boss_level = fight.mob_level
	fight.mob_hp = roundi((band.mob_hp if band.mob_hp > 0 else farm.mob_hp) * health_factor)
	fight.power = farm.power
	var run := Dungeon.new()
	run.title = title
	run.levels = band.levels
	run.area = band.area
	run.haven = band.haven
	run.seconds = seconds
	run.fight = fight
	return run
