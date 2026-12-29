extends RefCounted

# The domains of Yuji, Nobara and Panda. The skill bar keeps one of these for the whole session, so the cooldown
# outlives the zone. Megumi's domain stays in his own script, and its timing, cost and size are used here too.
# Every start gets one end, also when something interrupts it. `at` is on the ground where the seal was formed,
# points are the feet of everyone the beat reached and `radius` is measured on the ground.
signal domain_started(at: Vector2, radius: float)
signal domain_opened(at: Vector2, radius: float)
signal domain_struck(beat: int, at: Vector2, radius: float, points: Array[Vector2])
signal domain_ended

const Farm := preload("res://characters/megumi/forest_farm.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Classes := preload("res://characters/character_classes.gd")
const COST := Farm.DOMAIN_COST
const COOLDOWN := Farm.DOMAIN_COOLDOWN
const SEAL := Farm.DOMAIN_SEAL
const DURATION := Farm.DOMAIN_DURATION
const RADIUS := Farm.DOMAIN_RADIUS
const BEATS := Farm.DOMAIN_BEATS
const CROWD := Farm.DOMAIN_CROWD
# Damage of a beat of power 1 before the attack of the class. Megumi deals the same every beat, the others vary the power.
const DAMAGE: Dictionary[StringName, float] = {Classes.YUJI: 190.0, Classes.NOBARA: 110.0, Classes.PANDA: 260.0}

# Yuji: the few closest to him, hardest within reach of his fists, and a Black Flash at the end.
const YUJI_TARGETS := 3
const YUJI_REACH := 230.0
const YUJI_CLOSE := 1.3
const YUJI_FINISH := 2.0
# Nobara: every beat nails everyone, and each nail makes the beats and her other skills stronger.
const NAIL_FIRST := 0.5
const NAIL_POWER := 0.25
const NAIL_PIERCE := 0.15
# Panda: his three cores take turns. The panda shields, the gorilla strikes hard and the triceratops holds the crowd.
enum Core { PANDA, GORILLA, TRICERATOPS }
const PANDA_SHIELD := 0.20
const PANDA_SLOW := 0.30
const PANDA_SLOW_SECONDS := 2.2
const PANDA_POWER := 0.6
const GORILLA_POWER := 1.2
const HORN_STUN := 1.0
const HORN_GAP := 130.0
const HORN_SECONDS := 0.22

var stage: CampusGame
var center := Vector2.ZERO
# Zero until the seal is done.
var left := 0.0
var cooldown := 0.0
# Seconds since the last beat, for the effects.
var pulse_age := INF
var is_sealing: bool:
	get: return _seal_age >= 0.0
# 0..1 while the hands form the seal.
var seal: float:
	get: return clampf(_seal_age / SEAL, 0.0, 1.0)
var _seal_age := -1.0
var _beat := 0
var _points: Array[Vector2] = []
var _is_running := false
# Waits for the move under way, like any other skill.
var _is_queued := false
# The stage has to call advance() before any of this can work. Until then the slot keeps the skill it had.
var _is_wired := false

func _init(campus: CampusGame) -> void:
	stage = campus

# Whether the shared slot opens the domain. Otherwise it holds the strongest skill of the class.
func takes_slot(knows_skill: bool) -> bool:
	if not _is_wired or not stage.progress.domain.unlocked: return false
	return is_sealing or _is_queued or not knows_skill or (cooldown <= 0.0 and _place_blocked().is_empty())

# Open or on cooldown, which is the only thing in the way.
func is_spent() -> bool:
	return cooldown > 0.0 and not is_sealing and not stage.revival.waiting

# Empty when the domain can open.
func blocked() -> String:
	var domain := stage.progress.domain
	if not domain.unlocked: return "Chưa học " + domain.title(stage.progress)
	if stage.revival.waiting: return "Đang gục"
	if is_sealing: return "Đang kết ấn"
	if left > 0.0: return "Lãnh địa đang mở"
	if cooldown > 0.0: return "Lãnh địa hồi %d giây" % ceili(cooldown)
	var place := _place_blocked()
	if not place.is_empty(): return place
	return "Chưa đủ chú lực" if stage.energy < COST else ""

func _place_blocked() -> String:
	if not _is_wired or stage.map_index in [0, stage.Story.JOGO]: return "Không mở được ở đây"
	if stage.encounters.active == null: return "Khu an toàn  ·  Không có mục tiêu"
	return "Trận đã kết thúc" if stage.dungeons.active and stage.dungeons.over else ""

func request() -> void:
	if not blocked().is_empty(): return
	if stage.acting: _is_queued = true
	else: _begin_seal()

# One step of the fight. True while the hands are busy, when the fighter must not move or attack.
func advance(dt: float) -> bool:
	_is_wired = true
	cooldown = maxf(0.0, cooldown - dt)
	if not stage.acting:
		# The energy may be gone if this waited for another skill.
		if (_is_queued and blocked().is_empty()) or (stage.auto_enabled and _is_wanted()): _begin_seal()
		_is_queued = false
	if not is_sealing:
		_run(dt)
		return false
	_seal_age += dt
	if _seal_age < SEAL:
		stage.hero.pose(dt, 0.0, false)
		return true
	var late := _seal_age - SEAL
	_seal_age = -1.0
	left = DURATION
	_beat = 0
	domain_opened.emit(center, RADIUS)
	_run(late)
	return false

# Closes it at once, whatever it was doing. The cooldown goes on.
func end() -> void:
	_is_queued = false
	if not _is_running: return
	_is_running = false
	_seal_age = -1.0
	left = 0.0
	pulse_age = INF
	domain_ended.emit()

func _begin_seal() -> void:
	stage.energy -= COST
	cooldown = COOLDOWN
	center = stage.hero.position
	_seal_age = 0.0
	_is_running = true
	stage.destination = Vector2.INF
	stage.approaching = false
	stage.strike.clear()
	stage.hero.stop_respawn()
	domain_started.emit(center, RADIUS)

func _run(dt: float) -> void:
	if left <= 0.0: return
	left -= dt
	pulse_age += dt
	var age := DURATION - left
	# A kill can end the encounter and close the domain between two beats.
	while _is_running and _beat < BEATS.size() and age >= BEATS[_beat]:
		pulse_age = age - BEATS[_beat]
		_beat += 1
		_strike(_beat - 1)
	if left <= 0.0: end()

# A boss in range or a crowd. The world boss that Auto must leave alone does not count.
func _is_wanted() -> bool:
	if not blocked().is_empty(): return false
	var inside := _inside(stage.hero.position)
	return inside.size() >= CROWD or inside.any(func(mob: Target) -> bool: return mob.boss)

func _inside(at: Vector2) -> Array[Target]:
	return stage.combat.around(at, RADIUS, stage.targets, 0, stage.auto_combat.focus.spared()).filter(func(mob: Target) -> bool: return mob.level > 0)

func _strike(beat: int) -> void:
	_points.clear()
	# Pick everyone first, because a kill can bring new enemies onto the field.
	var inside := _inside(center)
	match stage.class_id:
		Classes.YUJI: _strike_soul(beat, inside)
		Classes.NOBARA: _drive_nails(inside)
		Classes.PANDA: _wake_core(beat % Core.size(), inside)
	if _is_running: domain_struck.emit(beat, center, RADIUS, _points.duplicate())

func _strike_soul(beat: int, inside: Array[Target]) -> void:
	var from := stage.hero.position
	inside.sort_custom(func(a: Target, b: Target) -> bool: return _gap(a, from) < _gap(b, from))
	for mob: Target in inside.slice(0, YUJI_TARGETS):
		if not is_instance_valid(mob): continue
		_hurt(mob, (YUJI_CLOSE if _gap(mob, from) <= YUJI_REACH else 1.0) * (YUJI_FINISH if beat == BEATS.size() - 1 else 1.0))

func _drive_nails(inside: Array[Target]) -> void:
	for mob in inside:
		if not is_instance_valid(mob): continue
		mob.pin()
		_hurt(mob, NAIL_FIRST + NAIL_POWER * mob.nails, NAIL_PIERCE)

func _wake_core(core: Core, inside: Array[Target]) -> void:
	var control := stage.progress.stat("control")
	if core == Core.PANDA and _gap(stage.hero, center) <= RADIUS:
		stage.combat.shield = maxi(stage.combat.shield, roundi(PANDA_SHIELD * stage.max_life))
	for mob in inside:
		_hurt(mob, GORILLA_POWER if core == Core.GORILLA else PANDA_POWER)
		if not is_instance_valid(mob): continue
		mob.apply_control(mob.ControlKind.SLOW, PANDA_SLOW_SECONDS, control, PANDA_SLOW)
		if core != Core.TRICERATOPS: continue
		mob.apply_control(mob.ControlKind.STUN, HORN_STUN, control)
		var gap := (mob.position - center) / stage.PROJECT
		if gap.length() > HORN_GAP: mob.shove(stage.constrain(center + gap.normalized() * HORN_GAP * stage.PROJECT), HORN_SECONDS)

func _gap(body: Node2D, at: Vector2) -> float:
	return ((body.position - at) / stage.PROJECT).length()

# No beat can miss, crit, chain or heal. A stronger beat may also take a larger part of the full health.
func _hurt(mob: Target, power: float, pierce := 0.0) -> void:
	if not is_instance_valid(mob) or mob.hp <= 0: return
	var progress := stage.progress
	_points.append(mob.position)
	stage.combat.engaged = progress.class_stat("chain_window", 2.0)
	var share := (Farm.DOMAIN_BOSS_SHARE if mob.boss else Farm.DOMAIN_MOB_SHARE) * power
	var amount := stage.combat.outgoing(DAMAGE[stage.class_id], progress.class_stat("skill_curse", 0.0), power, mob, progress, pierce)
	# Like reflected damage, a beat is not a blow and must not heal.
	stage.reflecting = true
	mob.take_hit(mini(amount, maxi(1, floori(mob.max_hp * share))))
	stage.reflecting = false
