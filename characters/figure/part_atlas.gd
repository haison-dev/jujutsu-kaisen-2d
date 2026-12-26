extends Resource
# Pieces of a character, packed by tools/figure/pack.gd. Boxes are pixels of the source pictures.

@export var texture: Texture2D
@export var zoom := 0.5 # Atlas pixels per picture pixel.
@export var boxes: Dictionary[StringName, Rect2i] = {}
@export var spots: Dictionary[StringName, Vector2i] = {}

func region(part: StringName) -> Rect2:
	return Rect2(Vector2(spots[part]), Vector2(boxes[part].size) * zoom)

func uv(part: StringName, at: Vector2) -> Vector2:
	return (Vector2(spots[part]) + (at - Vector2(boxes[part].position)) * zoom) / texture.get_size()

func validation_error(parts: Array) -> String:
	if not texture or zoom <= 0.0: return "A part atlas needs a texture and a positive zoom."
	var bounds := Rect2(Vector2.ZERO, texture.get_size())
	for part: StringName in parts:
		if not boxes.has(part) or not spots.has(part): return "Missing part: %s." % part
		if not boxes[part].has_area() or not bounds.encloses(region(part)): return "Part outside the atlas: %s." % part
	return ""
