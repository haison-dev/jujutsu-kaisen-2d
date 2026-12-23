extends RefCounted

const Hero := preload("res://characters/yuji/yuji.gd")

const Lessons := preload("res://world/campus_lessons.gd")
const Profile := preload("res://world/combat_profile.gd")
const Target := preload("res://world/combat_target.gd")

var profile: Profile
var rng := RandomNumberGenerator.new()


func _init(combat_profile: Profile) -> void:
	profile = combat_profile


# Returns the action that dealt damage, or -1. The scene handles tutorial progress and hit pause.
func resolve_hit(arts: Hero, targets: Array, hero_position: Vector2, facing: float, attack_bonus := 0, lessons: Lessons = null) -> int:
	var action: int = arts.action
	if action < 0 or action >= profile.action_damage.size():
		return -1
	var index := -1
	if action == 3:
		if arts.elapsed < arts.VANISH:
			return -1
		for cut in arts.cut_ids.size():
			arts.cut_offsets[cut] = targets[arts.cut_ids[cut]].position - hero_position
		index = arts.next_cut()
	else:
		if arts.connected:
			return -1
		var age: float = arts.elapsed - arts.impact_time()
		if age < 0 or age > profile.melee_hit_window:
			return -1
		for i in targets.size():
			if targets[i].hp <= 0:
				continue
			var gap: Vector2 = targets[i].position - hero_position
			var local_gap := Vector2(gap.x * facing, gap.y) - profile.melee_center
			if absf(local_gap.x) <= profile.melee_half_extent.x and absf(local_gap.y) <= profile.melee_half_extent.y:
				if index < 0: index = i
				if targets[i].selected:
					index = i
					break
	if index < 0 or targets[index].hp <= 0:
		return -1
	var target: Target = targets[index]
	arts.connected = true
	var multiplier := profile.buff_multiplier if arts.buff > 0 else 1.0
	if lessons != null:
		if action >= 3:
			attack_bonus += lessons.power(profile.skill_slots[action - 2])
		if arts.buff > 0:
			multiplier += lessons.power("energy_buff") / 100.0
	var damage := roundi((profile.action_damage[action] + attack_bonus) * multiplier)
	var critical := rng.randf() < profile.critical_chance
	target.strike(damage, critical)
	if action == 4 and target.hp > 0:
		target.echo_critical = rng.randf() < profile.critical_chance
		target.echo_timer = arts.ECHO_DELAY
		target.echo_damage = roundi((profile.echo_damage + attack_bonus) * multiplier)
	return action
