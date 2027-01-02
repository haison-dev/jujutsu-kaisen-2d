extends RefCounted

signal loot_roll(at: Vector2, is_boss: bool, lethal: bool, elite: bool)
signal enemy_defeated(is_boss: bool)

const Definition := preload("res://world/encounters/encounter_definition.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")
const Target := preload("res://world/combat/combat_target.gd")
const TrainingPost := preload("res://world/zones/campus/training_post.gd")
const Curse := preload("res://characters/enemies/forest_curse.gd")
const StoryCurse := preload("res://characters/enemies/story/story_curse.gd")
const TrialTarget := preload("res://world/zones/jogo/trial_target.gd")
const Victim := preload("res://world/zones/sewer/victim.gd")
const Cluster := preload("res://world/zones/sewer/cluster.gd")
const Fly := preload("res://world/zones/sewer/fly.gd")
const DuelBoss := preload("res://characters/enemies/story/duel_boss.gd")
const Hunt := preload("res://world/story/sukuna_hunt.gd")
const Ward := preload("res://characters/enemies/ward.gd")
# Scenery stays at level zero and gives no EXP.
const UNRANKED := [Spawn.Kind.TRAINING_POST, Spawn.Kind.VENT, Spawn.Kind.VICTIM, Spawn.Kind.CURSE_CLUSTER, Spawn.Kind.WARD]

const Zone := preload("res://world/zones/zone.gd")
const Story := preload("res://world/story/main_story.gd")
const Trial := preload("res://world/zones/jogo/trial.gd")
const BUILDS := preload("res://world/progression/build_rules.tres")
const FIGHTERS := ["hopping", "crawling", "forest_boss", "", "shrine_boss"]

# What one encounter still adds to its first clear.
class Tally:
	# A respawn does not undo a kill.
	var defeated: Dictionary[int, bool] = {}
	# Spawns that no longer help the clear.
	var settled: Dictionary[int, bool] = {}
	var mobs_owed := 0
	var bosses_owed := 0

	func _init(targets: Array, goal: int) -> void:
		for actor: Target in targets:
			if actor.boss: bosses_owed += 1
			else: mobs_owed += 1
		if goal > 0: mobs_owed = goal

	func record(slot: int, targets: Array) -> void:
		if defeated.has(slot): return
		defeated[slot] = true
		settled[slot] = true
		if targets[slot].boss:
			bosses_owed -= 1
			return
		if mobs_owed == 0: return
		mobs_owed -= 1
		if mobs_owed > 0: return
		# Enough regular enemies are down, so only the boss is left to find.
		for i in targets.size():
			if not targets[i].boss: settled[i] = true

var _zones: Array[Zone]
var _groups: Array[Array] = []
# Chapter and dungeon enemies, made on the first visit and kept for the next one.
var _event_groups: Dictionary[StringName, Array] = {}
var _spawner: Callable
var _active_definition: Definition
var _active_targets: Array = []
var _respawn_elapsed := 0.0
var _dead_time: Dictionary[int, float] = {}
# Health of the enemies that return_wave() made tougher, as it was before.
var _own_health: Dictionary[Target, int] = {}
var _tally := Tally.new([], 0)
# The active tally and those of other zones in the same hunt.
var _hunt_tallies: Array[Tally] = [_tally]
# Shared hunts by zone index. They outlast a visit.
var _saved_tallies: Dictionary[int, Tally] = {}
var defeated: Dictionary[int, bool]:
	get: return _tally.defeated
# Null while the zone is peaceful.
var active: Definition:
	get: return _active_definition
# Off in the hunting contest, which pays for its score instead.
var drops_loot := true
# Set once a run is over, so nobody comes back while its result is on screen.
var _dismissed := false
var sukuna: DuelBoss
var _hunt: Hunt
var _story: Story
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
	var king := preload("res://characters/enemies/skins/sukuna.tres")
	if not king.validation_error(6).is_empty(): return "Invalid Sukuna frames."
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
	error = StoryCurse.FINGER_IDLE.validation_error(1)
	if not error.is_empty(): return "Finger Bearer idle: " + error
	error = TrialTarget.STEPS.validation_error(12)
	if not error.is_empty(): return "Trial poses: " + error
	return Curse.resource_validation_error()


func populate(parent: CampusGame, field: Curse.Field, story: Story, trial: Trial) -> void:
	_hunt = parent.progress.sukuna
	_story = story
	_spawner = _spawn_group.bind(parent, field, story, trial)
	for zone in _zones: _groups.append(_spawner.call(zone.encounter) if zone.encounter else [])

func _spawn_group(definition: Definition, parent: CampusGame, field: Curse.Field, story: Story, trial: Trial) -> Array:
	var group: Array = []
	for spawn in definition.spawns:
		var actor: Target
		if spawn.kind == Spawn.Kind.TRAINING_POST:
			actor = TrainingPost.new()
			actor.position = spawn.position
			actor.rooted = true
		elif definition.id == &"jogo":
			var opponent := TrialTarget.new()
			opponent.setup(spawn.position, spawn.kind, field, trial)
			opponent.defeated.connect(_on_roll.bind(group.size()))
			actor = opponent
		else:
			var curse := DuelBoss.new() if spawn.skin in DuelBoss.SKINS else _create_curse(spawn.kind)
			if spawn.id == &"sukuna": sukuna = curse as DuelBoss
			curse.field = field
			curse.setup(spawn.position, spawn.kind)
			if curse is StoryCurse:
				curse.configure_mission(story.chapters[curse.chapter])
			if spawn.skin != &"todo": curse.loot_roll.connect(_on_roll.bind(group.size()))
			actor = curse
		var health := spawn.hp
		if spawn.kind not in UNRANKED:
			actor.level = definition.boss_level if actor.boss else definition.mob_level
			var archetype: String = FIGHTERS[spawn.kind] if spawn.kind < FIGHTERS.size() else ("story_boss" if actor.boss else "story_mob")
			var rules: Dictionary = BUILDS.enemy_stats[archetype]
			actor.guards = Vector2(rules.physical_guard, rules.curse_guard) * BUILDS.rating(actor.level)
			if health == 0: health = definition.boss_hp if actor.boss else definition.mob_hp
			if actor.boss:
				health = roundi(BUILDS.boss_health(actor.level, health, spawn.id) * spawn.health_share)
			else:
				if health == 0: health = rules.get("hp", actor.max_hp)
				health = roundi(health * BUILDS.mob_health_scale(actor.level))
			actor.max_hp = health
			actor.hp = health
		if actor is Curse:
			actor.customize(spawn, health, definition.power * (BUILDS.boss_power(actor.level) if actor.boss else 1.0))
			if actor == sukuna:
				sukuna.boss_domain.windup_changed.connect(parent.settings.set_sukuna_windup)
		actor.damaged.connect(parent.reward_damage.bind(actor))
		actor.echo_landed.connect(parent.settings.play_echo)
		group.append(actor)
		parent.add_child(actor)
	return group

func _event_group(event: Definition) -> Array:
	if not _event_groups.has(event.id): _event_groups[event.id] = _spawner.call(event)
	return _event_groups[event.id]


func _create_curse(kind: Spawn.Kind) -> Curse:
	match kind:
		Spawn.Kind.VICTIM: return Victim.new()
		Spawn.Kind.CURSE_CLUSTER: return Cluster.new()
		Spawn.Kind.FLY_HEAD: return Fly.new()
		Spawn.Kind.WARD: return Ward.new()
	return StoryCurse.new() if kind >= Spawn.Kind.MANNEQUIN else Curse.new()

func _on_roll(at: Vector2, boss: bool, lethal: bool, slot: int) -> void:
	var is_elite: bool = elite != null and elite == _active_targets[slot]
	if lethal:
		_tally.record(slot, _active_targets)
		enemy_defeated.emit(boss)
	if drops_loot: loot_roll.emit(at, boss, lethal, is_elite)

# A shared hunt starts over unless keep_hunt is set. An event takes the place of the zone's own enemies.
func activate(index: int, peaceful := false, keep_hunt := false, event: Definition = null) -> Array:
	_dead_time.clear()
	_respawn_elapsed = 0.0
	drops_loot = true
	_dismissed = false
	for actor in _own_health: actor.max_hp = _own_health[actor]
	_own_health.clear()
	if event:
		_active_definition = event
		_active_targets = _event_group(event)
	else:
		_active_definition = null if peaceful else _zones[index].encounter
		_active_targets = [] if peaceful else _groups[index]
	_start_tally(index, keep_hunt)
	elite = null
	if _active_definition and _active_definition.individual_respawn and not elite_wait.has(_active_definition.id):
		schedule_elite()
	for group: Array in _groups + _event_groups.values():
		var present := is_same(group, _active_targets)
		for actor: Target in group:
			actor.visible = present
			if not present: continue
			actor.reset()
			if actor == sukuna:
				actor.hp = _hunt.health(actor.max_hp) if _story.finished("s17") else 0
	return _active_targets

# Everyone in this wave comes back, the others stay down.
func call_wave(wave: int) -> void:
	for i in _active_targets.size():
		var actor: Target = _active_targets[i]
		if _active_definition.spawns[i].wave == wave: actor.reset()
		else: actor.hp = 0
		actor.queue_redraw()

# This wave comes back next to the others, with a multiple of its own health.
func return_wave(wave: int, health_factor: float) -> void:
	for i in _active_targets.size():
		if _active_definition.spawns[i].wave != wave: continue
		var actor: Target = _active_targets[i]
		if not _own_health.has(actor): _own_health[actor] = actor.max_hp
		actor.max_hp = roundi(_own_health[actor] * health_factor)
		actor.reset()

# Everyone leaves without a kill, EXP or loot.
func dismiss() -> void:
	_dismissed = true
	for actor: Target in _active_targets:
		actor.hp = 0
		actor.queue_redraw()

func wave_left(wave: int) -> int:
	var count := 0
	for i in _active_targets.size():
		if _active_definition.spawns[i].wave == wave and _active_targets[i].hp > 0: count += 1
	return count

func bosses_left() -> int:
	return _active_targets.reduce(func(count: int, actor: Target) -> int: return count + int(actor.boss and actor.hp > 0), 0)

func wave_size(wave: int) -> int:
	return _active_definition.spawns.filter(func(spawn: Spawn) -> bool: return spawn.wave == wave).size()


# What the first clear still needs, counting every zone in the same hunt.
# Killing the same spawn twice counts once.
func mobs_owed() -> int:
	var total := 0
	for tally in _hunt_tallies: total += tally.mobs_owed
	return total

func boss_owed() -> int:
	var total := 0
	for tally in _hunt_tallies: total += tally.bosses_owed
	return total

func remaining() -> int:
	return mobs_owed() + boss_owed()

# Read every frame, so do not change the result.
func settled() -> Dictionary[int, bool]:
	return _tally.settled

func boss_name(index: int) -> String:
	for actor: Target in _groups[index]:
		if actor == sukuna and not _story.finished("s17"): continue
		if actor.boss: return actor.boss_name
	return ""

func _start_tally(index: int, keep_hunt: bool) -> void:
	if not keep_hunt: _saved_tallies.clear()
	_hunt_tallies.clear()
	if _active_definition == null or _active_definition.hunt.is_empty():
		_tally = Tally.new(_active_targets, _active_definition.clear_goal if _active_definition else 0)
		_hunt_tallies.append(_tally)
		return
	for i in _zones.size():
		var definition := _zones[i].encounter
		if definition == null or definition.hunt != _active_definition.hunt: continue
		if not _saved_tallies.has(i): _saved_tallies[i] = Tally.new(_groups[i], definition.clear_goal)
		_hunt_tallies.append(_saved_tallies[i])
	_tally = _saved_tallies[index]

func tick_respawn(dt: float, player_busy: bool) -> bool:
	if _dismissed or not _active_definition or _active_definition.single_wave: return false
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
			if actor == sukuna:
				if _story.finished("s17") and _hunt.health(actor.max_hp) > 0:
					actor.reset()
					changed = true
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
