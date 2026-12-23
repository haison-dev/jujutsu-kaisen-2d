extends Resource

@export var regions: Dictionary[StringName, Rect2i]
@export var pivots: Dictionary[StringName, Vector2]
@export var sizes: Dictionary[StringName, Vector2]
@export var corrections: Dictionary[StringName, float]

func part_validation_error(part: StringName, bounds: Rect2i) -> String:
	if not regions.has(part) or not sizes.has(part) or not pivots.has(part):
		return "Missing rig part: %s." % part
	var region := regions[part]
	if not region.has_area() or not bounds.encloses(region) or not Rect2(region).has_point(pivots[part]):
		return "Invalid rig region or pivot: %s." % part
	if part in [&"shoe", &"far_shoe"]:
		var ankle := pivots[part] - Vector2(region.position)
		if ankle.x <= 0 or ankle.y <= 0 or ankle.y != floorf(ankle.y):
			return "The ankle must split the shoe at an interior pixel row."
	var size := sizes[part]
	if not size.is_finite() or size.x <= 0 or size.y <= 0 or not is_finite(corrections.get(part, 0.0)):
		return "Invalid rig size or alignment: %s." % part
	return ""
