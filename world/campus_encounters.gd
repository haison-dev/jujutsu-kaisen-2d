extends RefCounted

signal loot_roll(at: Vector2, is_boss: bool, lethal: bool, elite: bool)
signal enemy_defeated(is_boss: bool)

const Definition := preload("res://world/encounter_definition.gd")
const Spawn := preload("res://world/encounter_spawn.gd")
const Target := preload("res://world/combat_target.gd")
const TrainingPost := preload("res://world/training_post.gd")
const Curse := preload("res://world/forest_curse.gd")
const StoryCurse := preload("res://world/story_curse.gd")
const TrialTarget := preload("res://world/jogo/trial_target.gd")
const Victim := preload("res://world/s05/victim.gd")
const Cluster := preload("res://world/s05/cluster.gd")
const Fly := preload("res://world/s05/fly.gd")
# Scenery stays at level zero and gives no EXP.
const UNRANKED := [Spawn.Kind.TRAINING_POST, Spawn.Kind.VENT, Spawn.Kind.VICTIM, Spawn.Kind.CURSE_CLUSTER]

const Zone := preload("res://world/zones/zone.gd")
const Story := preload("res://world/main_story.gd")
const Trial := preload("res://world/jogo/trial.gd")
const BUILDS := preload("res://world/build_rules.tres")
const FIGHTERS := ["hopping", "crawling", "forest_boss", "", "shrine_boss"]

var _zones: Array[Zone]
var _groups: Array[Array] = []
var _active_definition: Definition
var _active_targets: Array = []
var _respawn_elapsed := 0.0
var _dead_time: Dictionary[int, float] = {}
# A respawn does not undo a kill for the current forest visit.
var defeated: Dictionary[int, bool] = {}
var _settled: Dictionary[int, bool] = {}
var _mobs_owed := 0
var _bosses_owed := 0
var elite: Curse
var elite_wait: Dictionary[StringName,float] = {}
var elite_rng := RandomNumberGenerator.new()

func schedule_elite() -> void:
	elite_wait[_active_definition.id] = elite_rng.randf_range(300.0,600.0)


func _init(zones: Array[Zone]) -> void:
	_zones = zones

func validation_error() -> String:
	var seen: Array[StringName] = []
	for zone in _zones:
		var definition := zone.encounter
		if definition == null: continue
		if definition.id in seen:
			return "Encounter definitions must have unique IDs."
		var error := definition.validation_error()
		if not error.is_empty():
			return "%s: %s" % [definition.id, error]
		seen.append(definition.id)
	if not StoryCurse.Skills.RULES.valid(): return "Invalid special grade attack data."
	for atlas in StoryCurse.ATLASES:
		var error: String = atlas.validation_error(6)
		if not error.is_empty(): return "Story atlas: " + error
	var error := StoryCurse.STORY_STEPS.validation_error(16)
	if not error.is_empty(): return "Story steps: " + error
	error = StoryCurse.STORY_STRIDE.validation_error(6)
	if not error.is_empty(): return "Story stride: " + error
	error = StoryCurse.STORY_CAST.validation_error(16)
	if not error.is_empty(): return "Story attacks: " + error
	error = StoryCurse.FINGER_CAST.validation_error(16)
	if not error.is_empty(): return "Finger Bearer skills: " + error
	error = StoryCurse.BOSS_CAST.validation_error(12)
	if not error.is_empty(): return "Boss attacks: " + error
	error = TrialTarget.STEPS.validation_error(12)
	if not error.is_empty(): return "Trial poses: " + error
	return Curse.resource_validation_error()


func populate(parent: CampusGame, field: Curse.Field, story: Story, trial: Trial) -> void:
	for zone in _zones:
		var definition := zone.encounter
		var group: Array = []
		if definition == null:
			_groups.append(group)
			continue
		for spawn in definition.spawns:
			var actor: Target
			if spawn.kind == Spawn.Kind.TRAINING_POST:
				actor = TrainingPost.new()
				actor.position = spawn.position
			elif definition.id == &"jogo":
				var opponent := TrialTarget.new()
				opponent.setup(spawn.position, spawn.kind, field, trial)
				opponent.defeated.connect(_on_roll.bind(group.size()))
				actor = opponent
			else:
				var curse := _create_curse(spawn.kind)
				curse.field = field
				curse.setup(spawn.position, spawn.kind)
				if curse is StoryCurse:
					curse.configure_mission(story.chapters[curse.chapter])
				curse.loot_roll.connect(_on_roll.bind(group.size()))
				actor = curse
			if spawn.kind not in UNRANKED:
				actor.level = definition.boss_level if actor.boss else definition.mob_level
				var archetype: String = FIGHTERS[spawn.kind] if spawn.kind < FIGHTERS.size() else ("story_boss" if actor.boss else "story_mob")
				var rules: Dictionary = BUILDS.enemy_stats[archetype]
				actor.guards = Vector2(rules.physical_guard, rules.curse_guard) * BUILDS.rating(actor.level)
				actor.max_hp = rules.get("hp", roundi(actor.max_hp * float(rules.get("hp_scale", 1.0))))
				actor.hp = actor.max_hp
			actor.damaged.connect(parent.reward_damage.bind(actor))
			actor.echo_landed.connect(parent.settings.play_echo)
			group.append(actor)
			parent.add_child(actor)
		_groups.append(group)


func _create_curse(kind: Spawn.Kind) -> Curse:
	match kind:
		Spawn.Kind.VICTIM: return Victim.new()
		Spawn.Kind.CURSE_CLUSTER: return Cluster.new()
		Spawn.Kind.FLY_HEAD: return Fly.new()
	return StoryCurse.new() if kind >= Spawn.Kind.MANNEQUIN else Curse.new()

func _on_roll(at: Vector2, boss: bool, lethal: bool, slot: int) -> void:
	var is_elite: bool = elite != null and elite == _active_targets[slot]
	if lethal:
		_tally(slot)
		enemy_defeated.emit(boss)
	loot_roll.emit(at, boss, lethal, is_elite)

func activate(index: int, peaceful := false) -> Array:
	_dead_time.clear()
	_respawn_elapsed = 0.0
	_active_definition = null if peaceful else _zones[index].encounter
	_active_targets = [] if peaceful else _groups[index]
	_start_tally()
	elite = null
	if _active_definition and _active_definition.individual_respawn and not elite_wait.has(_active_definition.id):
		schedule_elite()
	for group_index in _groups.size():
		for actor: Target in _groups[group_index]:
			actor.visible = not peaceful and group_index == index
			if actor.visible:
				actor.reset()
	return _active_targets


# What the first clear still needs. Killing the same spawn twice counts once.
func mobs_owed() -> int:
	return _mobs_owed

func boss_owed() -> int:
	return _bosses_owed

func remaining() -> int:
	return _mobs_owed + _bosses_owed

# Spawns that no longer help the first clear. Shared and read every frame, so do not change it.
func settled() -> Dictionary[int, bool]:
	return _settled

func _start_tally() -> void:
	defeated.clear()
	_settled.clear()
	_mobs_owed = 0
	_bosses_owed = 0
	for actor: Target in _active_targets:
		if actor.boss: _bosses_owed += 1
		else: _mobs_owed += 1
	if _active_definition and _active_definition.clear_goal > 0: _mobs_owed = _active_definition.clear_goal

func _tally(slot: int) -> void:
	if defeated.has(slot): return
	defeated[slot] = true
	_settled[slot] = true
	if _active_targets[slot].boss:
		_bosses_owed -= 1
		return
	if _mobs_owed == 0: return
	_mobs_owed -= 1
	if _mobs_owed > 0: return
	# Enough regular enemies are down, so only the boss is left to find.
	for i in _active_targets.size():
		if not _active_targets[i].boss: _settled[i] = true

func tick_respawn(dt: float, player_busy: bool) -> bool:
	if not _active_definition or _active_definition.single_wave: return false
	if _active_definition.individual_respawn:
		var area := _active_definition.id
		elite_wait[area] = maxf(0.0,elite_wait[area]-dt)
		if elite and elite.hp <= 0:
			elite = null
		var changed := false
		for i in _active_targets.size():
			var actor: Target = _active_targets[i]
			if actor.hp > 0:
				continue
			var delay := _active_definition.boss_respawn_seconds if actor.boss else _active_definition.respawn_seconds
			_dead_time[i] = _dead_time.get(i, 0.0) + dt
			if _dead_time[i] >= delay:
				_dead_time.erase(i)
				actor.reset()
				if elite_wait[area] <= 0 and not elite and not actor.boss and actor is Curse:
					elite = actor
					elite.promote()
					schedule_elite()
				changed = true
		return changed
	if player_busy:
		_respawn_elapsed = 0.0
		return false
	var has_defeated := false
	for actor: Target in _active_targets:
		if actor.hp <= 0:
			has_defeated = true
	if not has_defeated:
		return false
	_respawn_elapsed += dt
	if _respawn_elapsed < _active_definition.respawn_seconds:
		return false
	for actor: Target in _active_targets:
		actor.reset()
	_respawn_elapsed = 0.0
	return true
