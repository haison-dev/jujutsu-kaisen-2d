extends Node2D
# The same origin and pivots as source/paint.gd, in the 320 px drawing.
const ART := preload("res://characters/mounts/parts.tres")
const Hound := preload("res://characters/mounts/hound.gd")
const Dragon := preload("res://characters/mounts/dragon.gd")
const TACK := preload("res://characters/mounts/hound_tack.png")
const UNIT := preload("res://characters/figure/fighter.gd").UNIT
const AXLE := Vector2(67, 199)
const CRANK := Vector2(142, 201)
const ARM := Vector2(11, 27)
# Centre of the upper edge of the gold tread in the original pedal painting.
const TREAD := Vector2(155, 225)
# Seat, handhold, height of floor, width in world units per source pixel.
const FRAME := {
	"bicycle": [Vector2(120, 105), Vector2(184, 75), 259.0, 0.56],
	"motorbike": [Vector2(123, 114), Vector2(188, 87), 248.0, 0.68],
	"hound": [Hound.SEAT, Hound.GRIP, 488.0, UNIT / Hound.RATIO],
	"broom": [Vector2(154, 146), Vector2(234, 100), 320.0, 0.64],
	"ray": [Vector2(168, 123), Vector2(219, 90), 295.0, 0.76],
	"dragon": [Vector2(150, 122), Vector2(200, 90), Dragon.FLOOR, 0.82],
}
var id := ""
var seat: Vector2
var grip: Vector2
var crank := 0.0
var wheel := 0.0
var phase := 0.0
var effort := 0.0
var hound: Hound
var dragon: Dragon

func change(next: String) -> void:
	id = next
	seat = FRAME[id][0]
	grip = FRAME[id][1]
	hound = Hound.new() if id == "hound" else null
	dragon = Dragon.new() if id == "dragon" else null
	wheel = 0.0
	crank = 0.0
	phase = 0.0

func airborne() -> bool:
	return id == "broom" or id == "ray"

func has_footrests() -> bool:
	return hound != null or dragon != null or id == "bicycle"

func rider_offset() -> Vector2:
	if hound: return hound.offset()
	if dragon: return Vector2(0, seat.y - Dragon.FLOOR - dragon.rise)
	return Vector2(0, seat.y - float(FRAME[id][2]))

func step(travel: float, dt: float, speed: float) -> void:
	effort = speed
	phase = fposmod(phase + dt * TAU * (1.0 + 0.75 * speed) / 1.35, TAU)
	if hound:
		hound.step(travel, effort)
		grip = Hound.grip(hound.frame)
	elif dragon:
		dragon.step(travel, effort)
	elif not airborne():
		wheel = fposmod(wheel + travel / (59.0 if id == "bicycle" else 48.0), TAU)
		crank = fposmod(crank + travel / 108.0, TAU)
	queue_redraw()

func pedal(side: int) -> Vector2:
	return CRANK + ARM.rotated(crank + (PI if side == 0 else 0.0))

func pedal_pose(side: int) -> Transform2D:
	var pitch := sin(crank) * (0.12 if side == 0 else -0.12)
	return Transform2D(pitch, pedal(side) - Vector2(0, 3).rotated(pitch))

func _draw_pedal(side: int) -> void:
	# Split the atlas at the tread so the crank turns under a nearly level shoe.
	var region := ART.region(&"pedal")
	var start := Vector2(ART.boxes[&"pedal"].position) * ART.zoom
	var shaft := region
	shaft.size.y = TREAD.y - start.y
	draw_set_transform(CRANK, crank + (PI if side == 0 else 0.0), Vector2.ONE * ARM.y / (TREAD.y - CRANK.y))
	draw_texture_rect_region(ART.texture, Rect2(start - CRANK, shaft.size), shaft)
	region.position.y += shaft.size.y
	region.size.y -= shaft.size.y
	var pose := pedal_pose(side)
	draw_set_transform(pose.origin, pose.get_rotation())
	draw_texture_rect_region(ART.texture, Rect2(Vector2(start.x - TREAD.x, 0), region.size), region)

func _part(key: StringName, pivot := Vector2.ZERO, angle := 0.0, offset := Vector2.ZERO, size := Vector2.ONE) -> void:
	var region := ART.region(key)
	var start := Vector2(ART.boxes[key].position) * ART.zoom
	draw_set_transform(pivot + offset, angle, size)
	draw_texture_rect_region(ART.texture, Rect2(start - pivot, region.size), region)

func _draw() -> void:
	match id:
		"hound":
			hound.draw(self, TACK)
		"bicycle", "motorbike":
			var rim := &"spokes" if id == "bicycle" else &"tire"
			if id == "bicycle": _draw_pedal(0)
			_part(rim, AXLE, wheel)
			_part(rim, AXLE, wheel, Vector2(179, 0))
			_part(id)
			if id == "bicycle": _draw_pedal(1)
		"broom":
			var tie := Vector2(97, 149)
			_part(&"broom")
			_part(&"ribbon", tie, 0.17 * sin(phase * 2.0 + 0.6) + effort * 0.22)
			_part(&"straw", tie, 0.08 * sin(phase * 2.0) + effort * 0.12)
		"ray":
			var wave := sin(phase)
			_part(&"tail", Vector2(99, 161), 0.26 * sin(phase - 0.7))
			_part(&"far_fin", Vector2(176, 137), -wave * 0.18, Vector2.ZERO, Vector2(1, 0.75 + wave * 0.36))
			_part(&"ray")
			_part(&"fin", Vector2(172, 177), wave * 0.2, Vector2.ZERO, Vector2(1, 0.76 - wave * 0.4))
			_reins(Vector2(250, 151))
		"dragon":
			var stride := TAU * dragon.distance / Dragon.STRIDE
			_part(&"dragon_tail", Vector2(74, 152), 0.035 * sin(phase) + 0.055 * effort * sin(stride - 0.65))
			dragon.draw_leg(self, &"dragon_far_hind")
			dragon.draw_leg(self, &"dragon_far_fore")
			_part(&"dragon")
			dragon.draw_leg(self, &"dragon_hind")
			dragon.draw_leg(self, &"dragon_fore")
			_part(&"head", Vector2(235, 137), 0.018 * sin(phase + 0.8) + 0.024 * effort * sin(2.0 * stride))
			_reins(Vector2(237, 117))

func _reins(anchor: Vector2) -> void:
	draw_set_transform(Vector2.ZERO)
	var rope := PackedVector2Array([seat + Vector2(16, 13), grip - Vector2(10, -4),
		grip + Vector2(10, -4), (grip + anchor) * 0.5 + Vector2(-2, 4.0 * sin(phase)), anchor])
	draw_polyline(rope, Color("20132b"), 6.0, true)
	draw_polyline(rope, Color("ffce72"), 2.5, true)
	draw_circle(anchor, 4.0, Color("ffce72"))
