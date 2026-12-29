extends RefCounted

# The skill slots as the player sees them, the same for every class. The HUD asks this for everything about a slot
# and every button or key that uses a skill ends here. The only state it holds is the domain of the class.
const Farm := preload("res://characters/megumi/forest_farm.gd")
const Profile := preload("res://world/combat/combat_profile.gd")
const ClassDomain := preload("res://world/combat/class_domain.gd")
const SLOTS := Profile.SKILL_COUNT
# Megumi keeps his ritual and his domain outside the shared rules, under these slots of the bar.
# The other classes open their domain from the same slot as their strongest skill, whenever it is ready.
const RITUAL_SLOT := 7
const DOMAIN_SLOT := 8
const DOMAIN_ID := "domain"

class State:
	var id := ""
	var title := ""
	var is_learned := false
	# What is still missing before the skill opens. Empty once it is learned.
	var lock_reason := ""
	# Why the skill cannot be used right now, for any cause. Empty when it is ready.
	var blocked_reason := ""
	var energy_cost := 0
	var cooldown_left := 0.0
	var cooldown_total := 0.0
	# A boost, a field or a bonus that is still running.
	var active_left := 0.0
	var active_total := 0.0
	# The domain behind slot 8, whichever of the two the rest of this state describes. All zero in other slots.
	var domain_left := 0.0
	var domain_total := 0.0
	var domain_cooldown := 0.0
	var domain_cooldown_total := 0.0
	var is_sealing := false
	# 0..1 while the hands form the seal.
	var seal := 0.0

var stage: CampusGame
# Idle for Megumi, who has his own.
var class_domain: ClassDomain

func _init(campus: CampusGame) -> void:
	stage = campus
	class_domain = ClassDomain.new(campus)

# What a press of the slot would use now. Slot 0 is the basic attack, 1–8 are the skills.
func state(slot: int) -> State:
	var result := skill_state(slot)
	if slot != DOMAIN_SLOT: return result
	if not stage.megumi and class_domain.takes_slot(result.is_learned):
		var skill := result
		result = State.new()
		_read_class_domain(result)
		# Neither can be used, so say when each one can.
		if not skill.is_learned and class_domain.is_spent():
			result.blocked_reason += "  ·  %s: %s" % [skill.title, skill.lock_reason.to_lower()]
	_read_domain_times(result)
	return result

# The skill of the slot itself, for learning and ranks. Only for Megumi can that be the domain.
func skill_state(slot: int) -> State:
	var result := State.new()
	if slot < 0 or slot > SLOTS: return result
	if stage.megumi and slot == DOMAIN_SLOT: _read_domain(result)
	elif stage.megumi and slot == RITUAL_SLOT: _read_ritual(result)
	else: _read_skill(slot, result)
	result.blocked_reason = _blocked(slot, result)
	return result

# Returns the reason to show when nothing happens. Empty means the skill started, waits for the current move
# or the character is walking up to the target.
func use(slot: int, automatic := false) -> String:
	if slot < 0 or slot > SLOTS: return ""
	var current := state(slot)
	if not current.blocked_reason.is_empty(): return current.blocked_reason
	if stage.megumi and slot == DOMAIN_SLOT: stage.cast_domain()
	elif current.id == DOMAIN_ID: class_domain.request()
	else: stage.cast(code(slot), automatic)
	return ""

# Closes the domain of any class. Its cooldown goes on.
func end_domain() -> void:
	if stage.megumi: stage.megumi.end_domain()
	else: class_domain.end()

# The number that the code of the class uses for a slot of the bar.
func code(slot: int) -> int:
	return Farm.BAR_CODES.get(slot, slot) if stage.megumi else slot

func _read_skill(slot: int, result: State) -> void:
	var combat := stage.combat
	var progress := stage.progress
	result.id = String(combat.profile.skill_slots[slot])
	result.energy_cost = combat.energy_cost(slot, progress)
	if slot == 0:
		result.title = "Đánh thường"
		result.is_learned = true
		return
	result.title = progress.lessons.book[result.id].title
	result.lock_reason = progress.lessons.lock_reason(progress.lesson_step, result.id)
	result.is_learned = result.lock_reason.is_empty()
	result.cooldown_left = stage.megumi.cooldowns[code(slot)] if stage.megumi else stage.hero.cooldown(slot)
	if stage.megumi and slot != Profile.BOOST_SLOT:
		result.cooldown_total = stage.megumi.cooldown_total(code(slot))
	else:
		result.cooldown_total = combat.cooldown_duration(slot, progress)
	if slot == Profile.BOOST_SLOT:
		result.active_left = stage.megumi.buff if stage.megumi else stage.hero.buff
		result.active_total = Profile.BOOST_SECONDS
	else:
		result.active_left = combat.lasting_left(slot)
		result.active_total = combat.lasting_total(slot)

func _read_ritual(result: State) -> void:
	var farm := stage.megumi
	result.id = "mahoraga"
	result.title = farm.NAMES[farm.RITUAL]
	result.is_learned = farm.ritual_unlocked
	if not result.is_learned: result.lock_reason = "Hoàn thành Rừng trúc để mở"
	result.energy_cost = farm.costs[farm.RITUAL]
	result.cooldown_left = farm.cooldowns[farm.RITUAL]
	result.cooldown_total = farm.cooldown_total(farm.RITUAL)
	result.active_left = farm.ritual_left
	result.active_total = farm.RITUAL_SECONDS

func _read_domain(result: State) -> void:
	var farm := stage.megumi
	var domain := stage.progress.domain
	result.id = DOMAIN_ID
	result.title = domain.title(stage.progress)
	result.is_learned = domain.unlocked
	if not domain.unlocked:
		result.lock_reason = domain.exchange_blocked(stage.progress)
		if result.lock_reason.is_empty(): result.lock_reason = "Đủ mảnh  ·  Đổi để học"
	result.energy_cost = farm.DOMAIN_COST
	result.cooldown_left = farm.domain_cooldown
	result.cooldown_total = farm.DOMAIN_COOLDOWN
	result.active_left = maxf(0.0, farm.domain_left)
	result.active_total = farm.DOMAIN_DURATION

func _read_class_domain(result: State) -> void:
	result.id = DOMAIN_ID
	result.title = stage.progress.domain.title(stage.progress)
	result.is_learned = true
	result.energy_cost = class_domain.COST
	result.cooldown_left = class_domain.cooldown
	result.cooldown_total = class_domain.COOLDOWN
	result.active_left = class_domain.left
	result.active_total = class_domain.DURATION
	result.blocked_reason = class_domain.blocked()

func _read_domain_times(result: State) -> void:
	var farm := stage.megumi
	result.domain_left = maxf(0.0, farm.domain_left) if farm else class_domain.left
	result.domain_total = class_domain.DURATION
	result.domain_cooldown = farm.domain_cooldown if farm else class_domain.cooldown
	result.domain_cooldown_total = class_domain.COOLDOWN
	result.is_sealing = farm.action == farm.DOMAIN if farm else class_domain.is_sealing
	result.seal = farm.domain_seal if farm else class_domain.seal

func _blocked(slot: int, result: State) -> String:
	if not result.lock_reason.is_empty(): return result.lock_reason
	if stage.revival.waiting: return "Đang gục"
	if stage.megumi and slot == DOMAIN_SLOT: return stage.megumi.domain_blocked()
	if slot == Profile.BOOST_SLOT and result.active_left > 0.0: return "Đang duy trì  ·  %d giây" % ceili(result.active_left)
	if result.cooldown_left > 0.0 and slot > 0: return "Hồi chiêu  ·  %d giây" % ceili(result.cooldown_left)
	if stage.energy < result.energy_cost: return "Chưa đủ chú lực"
	return ""
