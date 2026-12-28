extends RefCounted

# What an ordinary character wears in the timed Auto fights: the farm build and the six shop pieces of
# its level, enhanced once for every ten levels. Every class gets the same rarity and enhancement.
# Add -- --bare to fight without gear or points and compare.
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const SEED := 7

static func is_bare() -> bool:
	return "--bare" in OS.get_cmdline_user_args()

static func dress(stage: CampusGame) -> void:
	if is_bare(): return
	var progress := stage.progress
	var gear := progress.gear
	progress.allocated.assign(progress.BUILDS.suggested_points(String(gear.class_id), "farm", progress.earned_points, {}))
	var band: int = Gear.ShopSets.bands[0]
	for start in Gear.ShopSets.bands:
		if start <= progress.level: band = start
	@warning_ignore("integer_division")
	var upgrade := progress.level / 10
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for id in Gear.ShopSets.stock(gear.class_id, band):
		var row := Gear.item(id)
		var piece := gear.grant(id, band, row.lines)
		for step in range(1, upgrade + 1): Gear.AFFIXES.boost(gear.affixes[piece], step, rng)
		if upgrade > 0: gear.levels[piece] = upgrade
		gear.equipped[row.slot] = piece
	stage.sync_equipment_stats()
	stage.max_life = progress.max_life
	stage.life = stage.max_life
	stage.energy = progress.max_energy
