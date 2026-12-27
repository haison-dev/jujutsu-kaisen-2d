extends Resource

const PREFIX := "gem/"

@export var maximum_level: int
@export var merge_quantity: int
@export var active_per_type: int
@export var drop_chance: float
@export var removal_price: Vector2i
@export var types: Dictionary[String, Dictionary]
# Index by the number of open sockets, including those the item came with.
const MAX_SOCKETS := 6
@export var drill_chances: PackedInt32Array
@export var drill_yen: int
# Growth of that price for each level of the map that a piece dropped on. Yen from drops grows by 0.2.
@export var drill_yen_growth: float

func valid() -> bool:
	if maximum_level < 1 or merge_quantity < 2 or active_per_type < 1 or drop_chance < 0.0 or drop_chance > 1.0 \
		or removal_price.x < 0 or removal_price.y < 0 or types.is_empty() \
		or drill_chances.size() != MAX_SOCKETS or drill_yen < 1 or drill_yen_growth < 0.0: return false
	var previous := 101
	for chance in drill_chances:
		if chance < 1 or chance >= previous: return false
		previous = chance
	for type in types:
		var row := types[type]
		if type.is_empty() or "/" in type or not row.get("name") is String or not row.get("color") is Color \
			or not row.get("max") is float or not is_finite(row.max) or row.max <= 0.0: return false
	return true

func make_id(type: String, level: int) -> String:
	return "%s%s/%d" % [PREFIX, type, level]

func type_of(id: String) -> String:
	return id.get_slice("/", 1)

func level_of(id: String) -> int:
	return int(id.get_slice("/", 2))

func is_gem(id: String) -> bool:
	if not id.begins_with(PREFIX) or id.get_slice_count("/") != 3: return false
	var type := type_of(id)
	var rank := level_of(id)
	return types.has(type) and rank >= 1 and rank <= maximum_level and make_id(type, rank) == id

func color_of(id: String) -> Color:
	return types[type_of(id)].color

func name_of(id: String) -> String:
	return "Ngọc %s · Cấp %d" % [types[type_of(id)].name, level_of(id)]

func effect(id: String) -> String:
	var row: Dictionary = types[type_of(id)]
	var amount := String.num(float(row.max) * level_of(id) / maximum_level * 100.0, 2).replace(".", ",")
	return "%s  +%s%%" % [row.get("effect", row.name), amount]

func cost(id: String) -> int:
	return removal_price.x + removal_price.y * level_of(id)

# Price of the next socket. The second one drilled into the same piece costs twice as much.
func drill_price(tier: int, band: int, drilled: int) -> int:
	return roundi(drill_yen * (tier + 1) * (drilled + 1) * (1.0 + drill_yen_growth * (band - 1)))

func drop(rng: RandomNumberGenerator) -> String:
	if rng.randf() >= drop_chance: return ""
	var keys := types.keys()
	return make_id(keys[rng.randi_range(0, keys.size() - 1)], 1)

func bonus(stat: String, equipped: Dictionary, sockets: Dictionary) -> float:
	var total := 0.0
	var category := "guard" if stat in ["physical_guard", "curse_guard"] else stat
	if sockets.is_empty() or not types.has(category): return 0.0
	var ranks: Array[int] = []
	for item: String in equipped.values():
		var gems: Dictionary = sockets.get(item, {})
		for id: String in gems.values():
			if type_of(id) == category: ranks.append(level_of(id))
	ranks.sort()
	for index in range(maxi(0, ranks.size() - active_per_type), ranks.size()):
		total += ranks[index]
	return total / maximum_level * float(types[category].max)
