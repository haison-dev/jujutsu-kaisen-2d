extends RefCounted

# The skill slots as the player sees them, the same for every class. The HUD asks this for everything about a slot
# and every button or key that uses a skill ends here. It holds no state of its own.
const Farm := preload("res://characters/megumi/forest_farm.gd")
const Profile := preload("res://world/combat/combat_profile.gd")
const SLOTS := Profile.SKILL_COUNT
# Megumi keeps his ritual and his domain outside the shared rules, under these slots of the bar.
const RITUAL_SLOT := 7
const DOMAIN_SLOT := 8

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

var stage: CampusGame

func _init(campus: CampusGame) -> void:
	stage = campus

# Slot 0 is the basic attack, 1–8 are the skills.
func state(slot: int) -> State:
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
	var reason := state(slot).blocked_reason
	if not reason.is_empty(): return reason
	if stage.megumi and slot == DOMAIN_SLOT: stage.cast_domain()
	else: stage.cast(code(slot), automatic)
	return ""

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
	result.id = "domain"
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

func _blocked(slot: int, result: State) -> String:
	if not result.lock_reason.is_empty(): return result.lock_reason
	if stage.revival.waiting: return "Đang gục"
	if stage.megumi and slot == DOMAIN_SLOT: return stage.megumi.domain_blocked()
	if slot == Profile.BOOST_SLOT and result.active_left > 0.0: return "Đang duy trì  ·  %d giây" % ceili(result.active_left)
	if result.cooldown_left > 0.0 and slot > 0: return "Hồi chiêu  ·  %d giây" % ceili(result.cooldown_left)
	if stage.energy < result.energy_cost: return "Chưa đủ chú lực"
	return ""
