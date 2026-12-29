extends Resource

const Spawn := preload("res://world/encounters/encounter_spawn.gd")

@export var id: StringName
@export var mob_level := 1
@export var boss_level := 1
# Array order is the order used for combat targeting and draw order ties.
@export var spawns: Array[Spawn] = []
@export var respawn_seconds: float
@export var individual_respawn := false
@export var single_wave := false
# Regular enemies needed for the first clear. Zero requires all of them. Bosses always count.
@export var clear_goal := 0
# Encounters with the same hunt are cleared together, even in different zones.
@export var hunt: StringName
@export var boss_respawn_seconds := 8.0
# Zero keeps the health of each kind.
@export var mob_hp: int
@export var boss_hp: int
# Scales enemy damage. Player health grows with level but the base blows do not.
@export var power := 1.0

var last_wave: int:
	get: return spawns.reduce(func(top: int, spawn: Spawn) -> int: return maxi(top, spawn.wave), 0)


func validation_error() -> String:
	if mob_level < 1 or boss_level < mob_level:
		return "Invalid enemy levels."
	if id.is_empty() or spawns.is_empty():
		return "Encounter needs an ID and at least one spawn."
	if not is_finite(respawn_seconds) or respawn_seconds <= 0:
		return "Respawn delay must be finite and positive."
	if individual_respawn and (not is_finite(boss_respawn_seconds) or boss_respawn_seconds <= 0):
		return "Boss respawn delay must be finite and positive."
	if mob_hp < 0 or boss_hp < 0 or not is_finite(power) or power <= 0.0: return "Invalid enemy health or damage."
	var seen: Array[StringName] = []
	var waves := {}
	for spawn in spawns:
		if spawn == null or spawn.id.is_empty() or spawn.id in seen:
			return "Spawn IDs must be present and unique within an encounter."
		if not spawn.position.is_finite() or spawn.kind not in Spawn.Kind.values():
			return "Invalid position or actor kind for spawn %s." % spawn.id
		if spawn.hp < 0 or spawn.wave < 0 or (spawn.wave > 0 and not single_wave): return "Invalid health or wave for spawn %s." % spawn.id
		if spawn.counters < 0 or ((spawn.counters > 0 or spawn.finish_exposed) and spawn.armor <= 0.0): return "Openings need armor: %s." % spawn.id
		if spawn.skin.is_empty() != spawn.skin_title.is_empty(): return "A skin needs a title: %s." % spawn.id
		waves[spawn.wave] = true
		seen.append(spawn.id)
	for wave in last_wave:
		if not waves.has(wave): return "Wave %d has no enemies." % wave
	var regular := spawns.filter(func(spawn: Spawn) -> bool: return spawn.kind not in [Spawn.Kind.FOREST_BOSS, Spawn.Kind.SHRINE_BOSS]).size()
	if clear_goal < 0 or clear_goal > regular or (clear_goal > 0 and single_wave):
		return "Invalid first clear goal."
	if not hunt.is_empty() and single_wave: return "A shared hunt needs respawning enemies."
	if id == &"jogo":
		var order := [Spawn.Kind.ASH, Spawn.Kind.EMBER_INSECT, Spawn.Kind.VENT, Spawn.Kind.VENT, Spawn.Kind.JOGO]
		if not single_wave or individual_respawn or spawns.size() != order.size():
			return "Invalid Jogo training encounter."
		for i in order.size():
			if spawns[i].kind != order[i]: return "Invalid Jogo training wave order."
	elif id == &"s05_sewer":
		if not single_wave or individual_respawn: return "The S05 sewer requires one wave."
		var counts := {Spawn.Kind.VICTIM: 0, Spawn.Kind.CURSE_CLUSTER: 0, Spawn.Kind.FLY_HEAD: 0}
		for spawn in spawns:
			if not counts.has(spawn.kind): return "Invalid actor in the S05 sewer: %s." % spawn.id
			counts[spawn.kind] += 1
		if counts[Spawn.Kind.VICTIM] != 1 or counts[Spawn.Kind.CURSE_CLUSTER] != 2:
			return "The S05 sewer requires one victim and two clusters."
	elif id in [&"roppongi", &"eishu"]:
		if not single_wave or individual_respawn or spawns.size() < 2:
			return "Story encounters require one wave and at least one mob."
		var mob := Spawn.Kind.MANNEQUIN if id == &"roppongi" else Spawn.Kind.DETENTION_CURSE
		var boss := Spawn.Kind.HOSTAGE_CURSE if id == &"roppongi" else Spawn.Kind.FINGER_BEARER
		for i in spawns.size():
			if spawns[i].kind != (boss if i == spawns.size()-1 else mob):
				return "Story encounters require regular enemies followed by one boss."
	return ""


func find_spawn(spawn_id: StringName) -> Spawn:
	for spawn in spawns:
		if spawn.id == spawn_id:
			return spawn
	return null
