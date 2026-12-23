extends "res://characters/yuji/part_profile.gd"

const PARTS := [&"head", &"torso", &"hips", &"upper_arm", &"forearm", &"far_forearm", &"fist", &"far_fist", &"thigh", &"shin", &"far_thigh", &"far_shin", &"shoe", &"far_shoe"]
const Atlas := preload("res://characters/sprite_atlas.gd")

@export var atlas: Atlas
@export var outlines: Dictionary[StringName, PackedVector2Array]
@export var rear_cuff_width: int
const RIG := preload("res://characters/yuji/locomotion.tres")

func validation_error() -> String:
	if not atlas or not atlas.texture or atlas.frame_rects.is_empty():
		return "Missing guard artwork."
	var bounds := atlas.frame_rects[0]
	if not Rect2i(Vector2i.ZERO, atlas.texture.get_size()).encloses(bounds):
		return "Guard frame lies outside the atlas."
	for part in PARTS:
		var error := part_validation_error(part, bounds)
		if not error.is_empty():
			return error
		if outlines.has(part):
			if part in [&"head", &"shoe", &"far_shoe"]:
				return "Head and boot attachments require a rectangular crop."
			var region := regions[part]
			var points := outlines[part]
			for p in points:
				if not p.is_finite() or p != p.clamp(region.position, region.end):
					return "Invalid cut line for %s." % part
			if points.size() < 3 or Geometry2D.triangulate_polygon(points).is_empty():
				return "Invalid guard silhouette for %s." % part
	# The soles share one contact model through stance, stride and heel lift.
	if rear_cuff_width > regions[&"shoe"].size.x or rear_cuff_width <= pivots[&"shoe"].x - regions[&"shoe"].position.x:
		return "Rear boot cuff must cover the ankle and stay inside the boot."
	for id in [&"shoe", &"far_shoe"]:
		var tip := (Vector2(regions[id].end) - pivots[id]) * sizes[id] / Vector2(regions[id].size)
		if not tip.is_equal_approx(RIG.toe_tip()) or not is_equal_approx(sizes[id].x, RIG.sizes[&"shoe"].x):
			return "Running shoes must match the rig's heel and toe contacts."
	return ""
