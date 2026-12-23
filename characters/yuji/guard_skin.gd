extends Node2D

# Share the technique's original guard drawing. Only the trouser band between
# the belt and cuffs absorbs the small vertical travel of the breathing pose.
const ATLAS := preload("res://characters/yuji/animation_atlas.tres")
const FRAME := 0

var upper: Sprite2D
var legs: Sprite2D
var shoes: Sprite2D

static func validation_error() -> String:
	var frame := ATLAS.frame_rects[FRAME]
	var band: Rect2i = ATLAS.part_rects.get(&"guard_legs", Rect2i())
	if not frame.encloses(band) or band.size.x != frame.size.x or band.position.y <= frame.position.y \
			or band.end.y >= ATLAS.foot_anchors[FRAME].y or band.size.y * ATLAS.frame_scale(FRAME) <= 2.0:
		return "Guard leg band must span the frame between the belt and the foot anchor."
	return ""

func _init() -> void:
	name = "GuardSkin"
	var frame := ATLAS.frame_rects[FRAME]
	var band := ATLAS.part_rects[&"guard_legs"]
	var factor := ATLAS.frame_scale(FRAME)
	position = ((Vector2(frame.position) - ATLAS.foot_anchors[FRAME]) * factor).round()
	scale = Vector2.ONE * factor
	upper = _part(frame.position.y, band.position.y)
	legs = _part(band.position.y, band.end.y)
	shoes = _part(band.end.y, frame.end.y)

func _part(start: int, stop: int) -> Sprite2D:
	var frame := ATLAS.frame_rects[FRAME]
	var piece := Sprite2D.new()
	piece.texture = ATLAS.texture
	piece.region_enabled = true
	piece.region_rect = Rect2(frame.position.x, start, frame.size.x, stop - start)
	piece.region_filter_clip_enabled = true
	piece.centered = false
	piece.position.y = start - frame.position.y
	add_child(piece)
	return piece

func breathe(hip_offset: float) -> void:
	upper.position.y = hip_offset / scale.y
	legs.position.y = upper.position.y + upper.region_rect.size.y
	legs.scale.y = (shoes.position.y - legs.position.y) / legs.region_rect.size.y
