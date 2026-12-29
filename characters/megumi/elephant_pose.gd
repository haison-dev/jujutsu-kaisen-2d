extends RefCounted

const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const ART: Pieces.Atlas = preload("res://characters/megumi/elephant.tres")
const ORDER := [&"hind_far", &"fore_far", &"body", &"hind", &"fore", &"head", &"ear", &"trunk", &"ivory"]
const BACK := {"origin": Vector2(246, 220), "neck": Vector2(372, 167), "lean": 0.0, "spine": 1.0, "scale": 1.0}
const OFFSET := Vector2(268, 454)
const TIP := Vector2(628, 274)
const SCALE := 0.57
const START := 0.40
const DROP := 0.20
const HEIGHT := 288.0

var body := Body.new()
var layers: Dictionary[StringName, Transform2D] = {}
var tip := Vector2.ZERO
var alpha := 0.0
var height := HEIGHT

# The front knees soften when the weight falls on them. All four soles stay down through the rebound.
func sample(age: float, impact_age: float, facing: float) -> void:
	var fall := clampf((age - START) / DROP, 0.0, 1.0) if impact_age < 0.0 else 1.0
	var settle := maxf(impact_age, 0.0)
	var recoil := sin(minf(settle / 0.16, 1.0) * PI)
	var swing := sin(minf(settle / 0.32, 1.0) * TAU)
	var in_air := 1.0 - fall * fall
	height = HEIGHT * in_air
	alpha = smoothstep(0.18, 0.32, age) * (1.0 - smoothstep(0.18, 0.42, settle))
	body.hips = BACK.origin + Vector2(10 * recoil, 32 * recoil)
	body.lean = -0.11 * in_air + 0.065 * recoil
	body.collar = Pieces.trunk(BACK, body, BACK.neck)
	body.head = body.lean - 0.08 * in_air + 0.09 * swing
	body.hood = -0.18 * in_air + 0.16 * swing
	var world := Transform2D(0.0, Vector2(facing, 1) * SCALE, 0.0, Vector2.UP * height).translated_local(-OFFSET)
	var head := world * Transform2D(body.head, body.collar).translated_local(-BACK.neck)
	layers.body = world * Transform2D(body.lean, body.hips).translated_local(-BACK.origin)
	layers.head = head
	layers.ivory = head
	layers.ear = head * _hinge(Vector2(364, 148), body.hood)
	layers.trunk = head * _hinge(Vector2(504, 209), -0.32 * in_air + 0.22 * swing - 0.12 * recoil)
	tip = layers.trunk * TIP
	for i in 2:
		var hip := Vector2(210 if i == 0 else 133, 226)
		var shoulder := Vector2(412 if i == 0 else 322, 252)
		body.hip[i] = Pieces.trunk(BACK, body, hip)
		body.shoulder[i] = Pieces.trunk(BACK, body, shoulder)
		var lift := in_air * (25.0 + 18.0 * i)
		body.ankle[i] = Vector2(hip.x - 27 - 24 * in_air, OFFSET.y - lift)
		var palm := Vector2(shoulder.x + 32 * in_air, OFFSET.y - 0.8 * lift)
		layers[&"hind_far" if i == 0 else &"hind"] = world * _leg(hip, Vector2(hip.x - 27, OFFSET.y), body.hip[i], body.ankle[i])
		layers[&"fore_far" if i == 0 else &"fore"] = world * _leg(shoulder, Vector2(shoulder.x, OFFSET.y), body.shoulder[i], palm)

static func _hinge(pivot: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, pivot).translated_local(-pivot)

# Keep both edges of the heavy foot level as the shoulder shifts above it.
static func _leg(root: Vector2, end: Vector2, at: Vector2, sole: Vector2) -> Transform2D:
	var axis := (sole - at - Vector2(end.x - root.x, 0)) / (end.y - root.y)
	return Transform2D(Vector2.RIGHT, axis, at).translated_local(-root)

func draw(canvas: CanvasItem) -> void:
	for id: StringName in ORDER:
		canvas.draw_set_transform_matrix(layers[id])
		var box := Rect2(ART.boxes[id])
		canvas.draw_texture_rect_region(ART.texture, Rect2(box.position * ART.zoom, box.size * ART.zoom), ART.region(id), Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
