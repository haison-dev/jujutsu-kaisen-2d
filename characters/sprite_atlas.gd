extends Resource

@export var texture: Texture2D
@export var frame_rects: Array[Rect2i] = []
@export var foot_anchors: PackedVector2Array
# Explicit right-edge bleed retained for a legacy source rectangle.
@export var right_bleed_pixels: Dictionary[int, int] = {}
@export var scale: float = 1.0
@export var frame_scales: PackedFloat64Array
@export var part_rects: Dictionary[StringName, Rect2i] = {}
@export var pivots: Dictionary[StringName, Vector2] = {}


func validation_error(expected_frames: int) -> String:
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
		return "A sprite sheet texture is required."
	if frame_rects.size() != expected_frames or foot_anchors.size() != expected_frames:
		return "Expected %d frame rectangles and foot anchors." % expected_frames
	if not is_finite(scale) or scale <= 0.0:
		return "Sprite scale must be finite and positive."
	if not frame_scales.is_empty() and frame_scales.size() != expected_frames:
		return "Per-frame scales must cover every frame."
	var bounds := Rect2i(Vector2i.ZERO, Vector2i(texture.get_width(), texture.get_height()))
	for index in right_bleed_pixels:
		if index < 0 or index >= expected_frames or right_bleed_pixels[index] <= 0:
			return "Invalid right-edge bleed entry for frame %d." % index
	for i in expected_frames:
		var rect := frame_rects[i]
		var bleed: int = right_bleed_pixels.get(i, 0)
		var frame_bounds := bounds
		frame_bounds.size.x += bleed
		if not _rect_is_valid(rect, frame_bounds) or not rect.intersects(bounds):
			return "Frame %d is empty or outside the sprite sheet." % i
		if maxi(0, rect.end.x - bounds.end.x) != bleed:
			return "Frame %d does not match its declared right-edge bleed." % i
		var anchor := foot_anchors[i]
		if not anchor.is_finite() or not Rect2(frame_rects[i]).has_point(anchor):
			return "Foot anchor %d is outside its frame." % i
		if not is_finite(frame_scale(i)) or frame_scale(i) <= 0.0:
			return "Frame %d has an invalid scale." % i
	for id in part_rects:
		if id.is_empty() or not _rect_is_valid(part_rects[id], bounds):
			return "Invalid sprite part rectangle: %s." % id
	for id in pivots:
		if id.is_empty() or not pivots[id].is_finite() or not Rect2(bounds).has_point(pivots[id]):
			return "Invalid sprite pivot: %s." % id
	return ""


func frame_scale(index: int) -> float:
	return scale if frame_scales.is_empty() else frame_scales[index]

func frame_destination(index: int, feet: Vector2, factor := 1.0) -> Rect2:
	var src := Rect2(frame_rects[index])
	var size := frame_scale(index) * factor
	return Rect2(feet + (src.position - foot_anchors[index]) * size, src.size * size)


func _rect_is_valid(rect: Rect2i, bounds: Rect2i) -> bool:
	return rect.size.x > 0 and rect.size.y > 0 and bounds.encloses(rect)
