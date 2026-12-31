extends RefCounted

# The running and standing paintings use different scales. In both, put the
# same point on the spine just under the saddle and measure down to the paws.
const RUN := preload("res://characters/megumi/hound_run_atlas.tres")
const STAND := preload("res://characters/megumi/dog_toad.tres")
const SEAT := Vector2(343, 185)
const GRIP := Vector2(451, 109)
const RATIO := 0.378
const REST := 8
const STRIDE := 760.0
const CELL := Vector2(384, 312)
const ORIGIN := Vector2(232, 64)
const STIRRUP := Rect2(1536, 312, 64, 80)
# Spine and collar ring in the source atlas, followed by the lowest paw,
# clearance above the ground, sideways shift and compression of the rider.
const BACK := [
	Vector2(226, 126), Vector2(765, 125), Vector2(1308, 138), Vector2(1853, 144),
	Vector2(235, 490), Vector2(771, 484), Vector2(1318, 489), Vector2(1859, 466), Vector2(169, 106)]
const RING := [
	Vector2(355, 191), Vector2(897, 172), Vector2(1438, 188), Vector2(1997, 198),
	Vector2(370, 561), Vector2(902, 552), Vector2(1453, 559), Vector2(1992, 540), Vector2(257, 148)]
const PAW := [305, 314, 306, 269, 671, 671, 671, 650, 236]
const AIR := [0, 0, 35, 101, 0, 0, 0, 24, 0]
const SHIFT := [1, 3, 2, -2, -4, -2, 1, 2, 0]
const SPRING := [0.91, -0.36, -0.91, -0.66, 0.24, 0.85, 0.19, -0.47, 0.0]
var frame := REST
var distance := 0.0

static func magnification(index: int) -> float:
	return 2.2 if index == REST else 1.57

static func lag(index: int) -> float:
	return 0.0 if index == REST else SPRING[posmod(index - 1, REST)]

static func grip(index: int) -> Vector2:
	return GRIP + Vector2(5.0 * lag(index), 6.0 * SPRING[index])

static func stirrup(index: int, side: int) -> Vector2:
	var direction := 1.0 if side == 0 else -1.0
	var spring: float = SPRING[index]
	return SEAT + Vector2(44.0 + direction + 2.0 * lag(index) + 1.5 * spring,
		158.0 - 7.0 * direction + 1.4 * spring)

static func on_back(index: int, point: Vector2) -> Vector2:
	return SEAT + Vector2(0, 17) + (point - BACK[index]) * magnification(index)

static func tack_region(index: int) -> Rect2:
	return Rect2(Vector2(index % 5, floori(index / 5.0)) * CELL, CELL)

func step(travel: float, effort: float) -> void:
	if effort <= 0.0:
		frame = REST
		distance = 0.0
	elif travel > 0.0:
		distance = fposmod(distance + travel, STRIDE)
		frame = int(distance * REST / STRIDE)

func offset() -> Vector2:
	var height: float = (PAW[frame] - BACK[frame].y) * magnification(frame) + AIR[frame] + 17
	return Vector2(SHIFT[frame] - 35, -height)

func draw(canvas: Node2D, tack: Texture2D) -> void:
	var atlas := STAND if frame == REST else RUN
	var src := Rect2(atlas.frame_rects[0 if frame == REST else frame])
	var dst := Rect2(on_back(frame, src.position), src.size * magnification(frame))
	canvas.draw_texture_rect_region(atlas.texture, dst, src)
	canvas.draw_texture_rect_region(tack, Rect2(ORIGIN, CELL), tack_region(frame))
