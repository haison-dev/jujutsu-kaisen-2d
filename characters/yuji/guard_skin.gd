extends Node2D

# The mesh and all joint offsets use the source drawing's pixel coordinates.
const FOOT_ANCHOR := Vector2(555, 1305)
const HEIGHT := 196.0
const SOURCE_SCALE := HEIGHT / 1298.0
const CYCLE := 4.8

@onready var skin: Polygon2D = $Skin
@onready var skeleton: Skeleton2D = $Skeleton2D
@onready var hips: Bone2D = $Skeleton2D/hips
@onready var torso: Bone2D = hips.get_node("torso")
@onready var head: Bone2D = torso.get_node("head")
@onready var upper_arm: Bone2D = torso.get_node("upper_arm")
@onready var forearm: Bone2D = upper_arm.get_node("forearm")
@onready var fist: Bone2D = forearm.get_node("fist")
@onready var far_upper_arm: Bone2D = torso.get_node("far_upper_arm")
@onready var far_forearm: Bone2D = far_upper_arm.get_node("far_forearm")
@onready var far_fist: Bone2D = far_forearm.get_node("far_fist")
@onready var thigh: Bone2D = hips.get_node("thigh")
@onready var shin: Bone2D = thigh.get_node("shin")
@onready var shoe: Bone2D = shin.get_node("shoe")
@onready var far_thigh: Bone2D = hips.get_node("far_thigh")
@onready var far_shin: Bone2D = far_thigh.get_node("far_shin")
@onready var far_shoe: Bone2D = far_shin.get_node("far_shoe")

func _init() -> void:
	scale = Vector2.ONE * SOURCE_SCALE
	position = -FOOT_ANCHOR * scale

# Solve in the drawing's local space so mirroring the actor keeps both soles fixed.
func _plant(upper: Bone2D, lower: Bone2D, foot: Bone2D, shift: Vector2, side: float) -> void:
	var ankle := lower.rest.origin + foot.rest.origin - shift
	var a := upper.get_length()
	var b := lower.get_length()
	var d := ankle.length()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var angle := ankle.angle() + side * bend
	upper.rotation = angle - upper.get_bone_angle()
	lower.rotation = (ankle - Vector2.from_angle(angle) * a).angle() - lower.get_bone_angle() - upper.rotation
	foot.rotation = -upper.rotation - lower.rotation

func breathe(seconds: float) -> void:
	if not is_node_ready():
		return
	var t := fposmod(seconds, CYCLE)
	var wave := 0.5 - 0.5 * cos(t * TAU * 2.0 / CYCLE)
	var block := smoothstep(0.42, 1.18, t) - smoothstep(1.53, 2.29, t)
	var lean := smoothstep(2.50, 3.18, t) - smoothstep(3.68, 4.54, t)
	var shift := Vector2(5.0 * lean + block, 0.6 * wave + block + 4.0 * lean)
	hips.position = hips.rest.origin + shift
	_plant(thigh, shin, shoe, shift, 1.0)
	_plant(far_thigh, far_shin, far_shoe, shift, -1.0)
	torso.rotation_degrees = -1.9 * block + 3.6 * lean + 0.7 * wave
	head.rotation_degrees = 3.5 * block - 3.3 * lean + 0.9 * wave
	upper_arm.rotation_degrees = 4.8 * block - 1.2 * lean
	forearm.rotation_degrees = -12.3 * block - 4.0 * lean - 1.5 * wave
	fist.rotation_degrees = 7.8 * block - 2.7 * lean
	far_upper_arm.rotation_degrees = -4.9 * block + 4.8 * lean
	far_forearm.rotation_degrees = -13.9 * block + 13.8 * lean
	far_fist.rotation_degrees = 9.2 * block - 10.0 * lean
