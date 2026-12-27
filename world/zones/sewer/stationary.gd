extends "res://characters/enemies/forest_curse.gd"

# Scenery that can be targeted. It never walks, attacks or gives loot.
func setup(point: Vector2, _species: int) -> void:
	home = point
	set_notify_local_transform(true)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reset()

func reset() -> void:
	super()
	cooldown = INF

# Summons pull ordinary targets, but these stay in place.
func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and position != home: position = home

func pursue(_dt: float) -> int:
	return 0

func patrol(_dt: float) -> void:
	pass

func animate(_dt: float, on_screen := true) -> void:
	if on_screen: queue_redraw()
