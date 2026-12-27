extends "res://world/zones/sewer/stationary.gd"

signal struck
const TITLES := ["Người biến đổi", "Nạn nhân"]
var identified := false:
	set(value):
		identified = value
		# Zero HP is how Tab, Auto, area attacks and summons skip an actor.
		if identified: hp = 0
		selected = selected and not identified
		title = TITLES[int(identified)]
		queue_redraw()

func setup(point: Vector2, species: int) -> void:
	max_hp = 1
	super(point, species)
	title = TITLES[0]

func reset() -> void:
	super()
	if identified: hp = 0

# The first blow reveals the victim instead of hurting them.
func take_hit(_damage: int, _critical := false) -> void:
	if hp > 0: struck.emit()

func _draw() -> void:
	draw_contact(68.0)
	draw_name(field.font, -190.0, title)
	if selected: draw_target_arrow(-228.0)
