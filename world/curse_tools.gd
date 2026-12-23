extends RefCounted

# Temporary imprints, separate from permanent gear and Yuji's own CE skill.
const DURATION := 300
const CATALOG := {
	"cloud_imprint": {"name": "Ấn Du Vân", "cost": 8, "stat": "attack", "value": 5, "label": "Công"},
	"glasses_imprint": {"name": "Ấn Kính chú lực", "cost": 5, "stat": "defense", "value": 3, "label": "Phòng thủ"},
}
var active := ""
var expires := 0

func restore(id: Variant, until: Variant) -> bool:
	if not id is String or not until is int or until < 0:
		return false
	if id.is_empty():
		return until == 0
	if not CATALOG.has(id) or until == 0:
		return false
	active = id
	expires = until
	return true

func remaining() -> int:
	if active.is_empty(): return 0
	return clampi(expires - int(Time.get_unix_time_from_system()), 0, DURATION)

func bonus(stat: String) -> int:
	if remaining() > 0 and CATALOG[active].stat == stat:
		return CATALOG[active].value
	return 0

static func effect(id: String) -> String:
	var item: Dictionary = CATALOG[id]
	return "+%d %s" % [item.value, item.label]

func countdown() -> String:
	var left := remaining()
	if left == 0: return ""
	return "%02d:%02d" % [floori(left / 60.0), left % 60]

func status() -> String:
	var timer := countdown()
	return "" if timer.is_empty() else "%s   %s" % [effect(active), timer]
