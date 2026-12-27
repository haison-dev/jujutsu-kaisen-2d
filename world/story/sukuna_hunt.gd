extends RefCounted

# The clock belongs to this character. Leaving Shibuya does not reset a fight.
const AREA := 29
const DAMAGE_GOAL := 10000
const YEN := 10000
const DELAY := 20 * 60
var damage := 0
var remaining_hp := -1
# Unix milliseconds preserve the deadline even if the app is closed.
var returns_at := 0
# While the game is open, a backwards system clock change cannot extend the wait.
var _tick_deadline := 0

static func _now_ms() -> int:
	return floori(Time.get_unix_time_from_system() * 1000.0)

func _set_deadline(deadline: int) -> void:
	var now := _now_ms()
	returns_at = mini(deadline, now + DELAY * 1000)
	_tick_deadline = Time.get_ticks_msec() + maxi(0, returns_at - now)

func seconds_left() -> int:
	if returns_at == 0: return 0
	var ms := mini(returns_at - _now_ms(), _tick_deadline - Time.get_ticks_msec())
	return ceili(maxi(0, ms) / 1000.0)

func health(maximum: int) -> int:
	if returns_at > 0:
		if seconds_left() > 0: return 0
		remaining_hp = -1
		returns_at = 0
	return maximum if remaining_hp < 0 else mini(remaining_hp, maximum)

# The damage signal already excludes overkill. Pay only on the first crossing of the goal.
func record(actual: int, hp: int) -> bool:
	remaining_hp = hp
	if hp == 0: _set_deadline(_now_ms() + DELAY * 1000)
	if damage >= DAMAGE_GOAL: return false
	damage = mini(DAMAGE_GOAL, damage + actual)
	return damage == DAMAGE_GOAL

func label() -> String:
	var remaining := seconds_left()
	if remaining > 0:
		return "Sukuna · Hồi sinh %02d:%02d" % [remaining / 60, remaining % 60]
	if damage == DAMAGE_GOAL: return "Sukuna · Đấu lại"
	return "Sukuna · Gây %d/%d ST" % [damage, DAMAGE_GOAL]

func snapshot() -> Dictionary:
	var deadline := returns_at
	if deadline > 0:
		var limit := _now_ms() + maxi(0, _tick_deadline - Time.get_ticks_msec())
		# Preserve the original timestamp across normal sub-second rounding differences.
		if deadline > limit + 1000: deadline = limit
	return {"damage": damage, "hp": remaining_hp, "returns_at": deadline}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("damage") is int or not data.get("hp") is int: return false
	if not data.get("returns_at") is int: return false
	if data.damage < 0 or data.damage > DAMAGE_GOAL or data.hp < -1 or data.returns_at < 0: return false
	if (data.hp == 0) != (data.returns_at > 0): return false
	damage = data.damage
	remaining_hp = data.hp
	_set_deadline(data.returns_at)
	return true
