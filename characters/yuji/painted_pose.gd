extends Sprite2D

# One whole drawing per combat pose. The bones keep the timing underneath,
# so sleeves and trousers never separate at the joints.
const ATLAS := preload("res://characters/yuji/animation_atlas.tres")
enum { STANCE, GUARD, JAB, CROSS, RUN, POWER = 12, DIP, HOOK, FINISH }
const RUN_FRAMES := 8
# Striking hand, the other hand, and the joint behind the strike.
# Coordinates are pixels in fighter.png.
const MARKS := {
	STANCE: [Vector2(264, 211), Vector2(144, 220), Vector2(240, 225)],
	GUARD: [Vector2(603, 202), Vector2(558, 192), Vector2(588, 236)],
	JAB: [Vector2(992, 173), Vector2(853, 203), Vector2(945, 173)],
	CROSS: [Vector2(1368, 174), Vector2(1368, 174), Vector2(1290, 172)],
	POWER: [Vector2(255, 1309), Vector2(95, 1307), Vector2(231, 1281)],
	DIP: [Vector2(594, 1279), Vector2(496, 1317), Vector2(573, 1312)],
	HOOK: [Vector2(983, 1207), Vector2(876, 1301), Vector2(955, 1253)],
	FINISH: [Vector2(1347, 1131), Vector2(1238, 1287), Vector2(1306, 1196)],
}

var pose := STANCE

func _init() -> void:
	name = "PaintedPose"
	texture = ATLAS.texture
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	region_enabled = true
	region_filter_clip_enabled = true
	centered = false
	hide()

func display(id: int, shift := Vector2.ZERO) -> void:
	pose = id
	region_rect = Rect2(ATLAS.frame_rects[id])
	scale = Vector2.ONE * ATLAS.frame_scale(id)
	position = ((region_rect.position - ATLAS.foot_anchors[id]) * scale).round() + shift.round()
	show()

# Global position of a mark: 0 strike, 1 other hand, 2 joint.
func mark(index: int) -> Vector2:
	return to_global(MARKS[pose][index] - region_rect.position)
