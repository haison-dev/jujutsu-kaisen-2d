extends "res://characters/enemies/forest_curse.gd"

const SKINS := [&"sukuna", &"todo", &"hanami", &"toji"]
const BossFX := preload("res://characters/enemies/story/boss_fx.gd")
var opponent: StringName

func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	opponent = spawn.skin
	# Leave room for the minimap at the east edge of the crossing.
	if opponent == &"sukuna": boss_meter_y = -300.0
	super(spawn, health, damage_scale)

func contains_point(point: Vector2) -> bool:
	return hp > 0 and Rect2(position - Vector2(92, 293), Vector2(184, 300)).has_point(point)

func draw_slam() -> void:
	if hp <= 0: return
	if boss_domain and boss_domain.running:
		BossFX.domain(ground_fx, opponent, boss_domain.center - position, field.projection, -facing, boss_domain)
	elif charging > 0 or recovery > 0:
		BossFX.skill(ground_fx, opponent, mark - position, field.projection, SLAM_RADIUS, -facing, attack_phase())

func _draw() -> void:
	super()
	if hp <= 0:
		# A defeat in a dungeon pauses combat immediately after dismissing enemies.
		ground_fx.queue_redraw()
		return
	if not layers: return
	if opponent == &"sukuna" and layers.cast_phase >= 0.0:
		var fist := layers.transform * layers.active.fist(layers.pose, 0)
		BossFX.sukuna_hand(self, fist, -facing, layers.cast_phase)
	if boss_domain and boss_domain.running:
		draw_name(field.font, boss_meter_y - 58.0, BossFX.DOMAIN_TITLES[opponent])
