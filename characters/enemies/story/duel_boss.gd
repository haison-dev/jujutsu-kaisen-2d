extends "res://characters/enemies/forest_curse.gd"

const SKINS := [&"sukuna", &"todo", &"hanami", &"toji"]
var opponent: StringName

func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	opponent = spawn.skin
	# Leave room for the minimap at the east edge of the crossing.
	if opponent == &"sukuna": boss_meter_y = -300.0
	super(spawn, health, damage_scale)

func contains_point(point: Vector2) -> bool:
	return hp > 0 and Rect2(position - Vector2(92, 293), Vector2(184, 300)).has_point(point)

func _draw() -> void:
	super()
	if hp <= 0:
		# A defeat in a dungeon pauses combat immediately after dismissing enemies.
		_redraw_cast()
		return
	if boss_domain and boss_domain.running:
		draw_name(field.font, boss_meter_y - 58.0, BossFX.DOMAIN_TITLES[opponent])
