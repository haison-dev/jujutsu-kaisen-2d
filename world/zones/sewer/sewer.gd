extends RefCounted

# Runs S05B. The saved step lives in progress.gd, clusters and flies restart on every visit.
signal milestone_reached

const Quest := preload("res://world/story/s05/progress.gd")
const Victim := preload("res://world/zones/sewer/victim.gd")
const Cluster := preload("res://world/zones/sewer/cluster.gd")
const Fly := preload("res://world/zones/sewer/fly.gd")
const Target := preload("res://world/combat/combat_target.gd")
const AutoCombat := preload("res://world/combat/campus_auto_combat.gd")
const IDENTIFY_RANGE := 330.0
const STAIRS_RANGE := 120.0
const CLUSTER_COUNT := 2
var quest: Quest
var targets: Array
var victim: Victim
var clusters: Array[Cluster] = []
var flies: Array[Fly] = []
var _projection: Vector2
var _should_move_lock := false

func _init(saved: Quest, projection: Vector2) -> void:
	quest = saved
	_projection = projection

# Call once with the actors of the sewer encounter.
func bind(actors: Array) -> void:
	targets = actors
	for actor: Target in actors:
		if actor is Victim:
			victim = actor
			victim.struck.connect(_identify)
		elif actor is Cluster:
			actor.broken.connect(_on_cluster_broken)
			clusters.append(actor)
		elif actor is Fly:
			flies.append(actor)
	assert(victim != null and clusters.size() == CLUSTER_COUNT)

# Call on every visit and retry, after the encounter has reset its actors.
func start() -> void:
	_should_move_lock = false
	victim.identified = quest.identified
	victim.reset()
	victim.visible = quest.step in [Quest.Step.SEWER, Quest.Step.STAIRS]
	var fighting := quest.step == Quest.Step.SEWER and quest.identified
	for actor: Target in clusters + flies:
		if fighting: actor.reset()
		else: _dismiss(actor)

# Call every tick before the scene drops locks on defeated targets.
func advance(hero_position: Vector2, auto: AutoCombat) -> void:
	if quest.step == Quest.Step.SEWER and not quest.identified and _is_near(hero_position, victim.position, IDENTIFY_RANGE):
		_identify()
	if _should_move_lock:
		_should_move_lock = false
		_lock_cluster(hero_position, auto)
	if quest.step == Quest.Step.STAIRS and _is_near(hero_position, quest.mission.stairs, STAIRS_RANGE) and quest.reach_stairs():
		milestone_reached.emit()

func broken_count() -> int:
	if quest.step > Quest.Step.SEWER: return CLUSTER_COUNT
	if not quest.identified: return 0
	return clusters.filter(func(cluster: Cluster) -> bool: return cluster.hp <= 0).size()

func objectives() -> Array[String]:
	match quest.step:
		Quest.Step.SEWER:
			if not quest.identified: return ["Lần theo tàn dư", "Đến gần bóng người chắn lối"]
			return [quest.mission.objective, "Đã phá  ·  %d / %d" % [broken_count(), CLUSTER_COUNT]]
		Quest.Step.STAIRS: return ["Lần theo dấu vết", "Đến bậc thang"]
	return ["Đã hoàn thành", ""]

func _identify() -> void:
	if not quest.identify(): return
	_should_move_lock = victim.selected
	victim.identified = true
	for actor: Target in clusters + flies: actor.reset()
	milestone_reached.emit()

func _lock_cluster(hero_position: Vector2, auto: AutoCombat) -> void:
	var others := {}
	for i in targets.size():
		if not targets[i] is Cluster: others[i] = true
	auto.select_target(auto.focus.nearest(targets, hero_position, others), targets, not auto.enabled)

func _on_cluster_broken() -> void:
	if broken_count() < CLUSTER_COUNT or not quest.clear_clusters(): return
	for fly in flies: _dismiss(fly)
	milestone_reached.emit()

# Remove an actor without counting a kill, EXP or loot.
func _dismiss(actor: Target) -> void:
	actor.hp = 0
	actor.queue_redraw()

func _is_near(point: Vector2, goal: Vector2, distance: float) -> bool:
	return ((point - goal) / _projection).length() <= distance
