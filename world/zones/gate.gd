extends Resource

# Both coordinates belong to this zone. Enter from the far end at arrival.
@export var destination: int
@export var at: Vector2
@export var arrival: Vector2

var bottom_edge: bool:
	get: return arrival.y < at.y
