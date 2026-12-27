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

func seconds_left() -> int:
	if returns_at == 0: return 0
	return maxi(0, ceili(returns_at / 1000.0 - Time.get_unix_time_from_system()))

func health(maximum: int) -> int:
	if returns_at > 0:
		if seconds_left() > 0: return 0
		remaining_hp = -1
		returns_at = 0
	return maximum if remaining_hp < 0 else mini(remaining_hp, maximum)

# The damage signal already excludes overkill. Pay only on the first crossing of the goal.
func record(actual: int, hp: int) -> bool:
	remaining_hp = hp
	if hp == 0: returns_at = floori((Time.get_unix_time_from_system() + DELAY) * 1000.0)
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
	return {"damage": damage, "hp": remaining_hp, "returns_at": returns_at}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("damage") is int or not data.get("hp") is int: return false
	if not data.get("returns_at") is int: return false
	if data.damage < 0 or data.damage > DAMAGE_GOAL or data.hp < -1 or data.returns_at < 0: return false
	if (data.hp == 0) != (data.returns_at > 0): return false
	damage = data.damage
	remaining_hp = data.hp
	returns_at = data.returns_at
	return true
