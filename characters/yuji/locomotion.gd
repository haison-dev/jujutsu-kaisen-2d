extends Skeleton2D

const PROFILE := preload("res://characters/yuji/locomotion.tres")
const ClothJoint := preload("res://characters/yuji/cloth_joint.gd")
const GuardSkin := preload("res://characters/yuji/guard_skin.gd")
const IDLE_SCENE := preload("res://characters/yuji/idle.tscn")
const GUARD_FRONT := 42.0
const GUARD_REAR := -55.0
const GUARD_HIPS := Vector2(-3, -83)
const GUARD_LEAN := 0.22
const GUARD_HEAD := -0.21
const RUN_LEAN := deg_to_rad(19.0)
# Absolute upper arm and forearm angles, shared by idle and stride transitions.
const GUARD_ARMS := [Vector2(-0.25, -2.15), Vector2(1.37, 0.03)]

class Limb:
	var upper: Bone2D
	var lower: Bone2D
	var end: Bone2D
	var cloth: ClothJoint
	var collar: Sprite2D
	var follow_shin := 0.0
	var ankle := Vector2.ZERO
	var planted := false

var hips: Bone2D
var guard: GuardSkin = IDLE_SCENE.instantiate()
var spine: Bone2D
var head: Bone2D
var base_head: Sprite2D
var painting := preload("res://characters/yuji/painted_pose.gd").new()
var near_foot_leads := false
var legs: Array[Limb] = []
var arms: Array[Limb] = []
var phase := 0.0
var run_weight := 0.0
var last_axis := Vector2.RIGHT

func _init() -> void:
	name = "Locomotion"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(guard)
	add_child(painting)
	# Keep stride and combat bones independent of the visible idle skeleton.
	hips = _bone(self, &"hips", 3)
	hips.hide()
	spine = _bone(hips, &"torso", 5)
	head = _bone(spine, &"head", 6)
	head.position = Vector2(5, -PROFILE.spine_length)
	base_head = head.get_node("Skin")
	for side in [1, -1]:
		var far: bool = side == 1
		var leg := Limb.new()
		leg.upper = _bone(hips, &"thigh", 2 if far else 4, far)
		leg.lower = _bone(leg.upper, &"shin", 2 if far else 4, far)
		leg.end = _bone(leg.lower, &"shoe", 2 if far else 4, far)
		leg.collar = _split_shoe(leg.end)
		leg.upper.position.x = side * PROFILE.hip_width * 0.5
		leg.upper.set_length(PROFILE.thigh_length)
		leg.lower.set_length(PROFILE.shin_length)
		leg.lower.position.y = PROFILE.thigh_length
		leg.end.position.y = PROFILE.shin_length
		leg.cloth = ClothJoint.new(leg.upper, leg.lower, PROFILE.sizes[&"shin"].x, false)
		legs.append(leg)
		var arm := Limb.new()
		arm.upper = _bone(spine, &"upper_arm", 1 if far else 7, far)
		arm.lower = _bone(arm.upper, &"forearm", 1 if far else 8, far)
		arm.end = _bone(arm.lower, &"fist", 1 if far else 9, far)
		arm.upper.position = Vector2(side * PROFILE.shoulder_width * 0.5, -PROFILE.spine_length + 11)
		arm.upper.set_length(PROFILE.upper_arm_length)
		arm.lower.set_length(PROFILE.forearm_length)
		arm.lower.position.y = PROFILE.upper_arm_length
		arm.end.position.y = PROFILE.forearm_length
		arm.cloth = ClothJoint.new(arm.upper, arm.lower, PROFILE.sizes[&"forearm"].x, true)
		arms.append(arm)
	idle(0)
	hips.rest = hips.transform
	for node in hips.find_children("*", "Bone2D", true, false):
		node.rest = node.transform

func _ready() -> void:
	painting.bind(self, [
		hips, spine, head,
		arms[1].upper, arms[1].lower, arms[1].end,
		arms[0].upper, arms[0].lower, arms[0].end,
		legs[1].upper, legs[1].lower, legs[1].end,
		legs[0].upper, legs[0].lower, legs[0].end])

func _bone(parent: Node, part: StringName, layer: int, far := false) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = ("far_" if far else "") + String(part)
	if far and PROFILE.regions.has(bone.name):
		part = bone.name
	bone.set_autocalculate_length_and_angle(false)
	bone.set_bone_angle(PI * 0.5)
	bone.set_length(PROFILE.sizes[part].y * 0.72)
	parent.add_child(bone)
	var skin := Sprite2D.new()
	skin.name = "Skin"
	skin.texture = PROFILE.texture_for(part)
	skin.region_enabled = true
	skin.region_rect = Rect2(PROFILE.regions[part])
	skin.region_filter_clip_enabled = true
	skin.centered = false
	skin.offset = skin.region_rect.position - PROFILE.pivots[part]
	skin.scale = PROFILE.sizes[part] / skin.region_rect.size
	skin.rotation = PROFILE.corrections.get(part, 0.0)
	skin.z_index = layer
	if far:
		skin.self_modulate = Color("dbd7e0")
	bone.add_child(skin)
	return bone

# Both parts share the ankle row. Only the collar bends with the trouser cuff.
func _split_shoe(foot: Bone2D) -> Sprite2D:
	var shoe := foot.get_node("Skin") as Sprite2D
	var collar := shoe.duplicate() as Sprite2D
	collar.name = "Collar"
	var rect := shoe.region_rect
	var split := PROFILE.pivots[&"shoe"].y - rect.position.y
	collar.region_rect = Rect2(rect.position, Vector2(rect.size.x, split))
	shoe.region_rect = rect.grow_side(SIDE_TOP, -split)
	shoe.offset.y = 0.0
	foot.add_child(collar)
	return collar

# Two fixed length links. The forward knee and the ankle rotate independently.
func pose_leg(leg: Limb, target: Vector2, tilt: float) -> void:
	leg.ankle = target
	var a := PROFILE.thigh_length
	var b := PROFILE.shin_length
	var v := target - hips.position - leg.upper.position
	var d := clampf(v.length(), absf(a - b) + 0.001, a + b - 0.001)
	var bend := acos(clampf((d*d - a*a - b*b) / (2.0*a*b), -1.0, 1.0))
	leg.upper.rotation = v.angle() - PI * 0.5 - atan2(b * sin(bend), a + b * cos(bend))
	leg.lower.rotation = bend
	leg.cloth.bend(bend)
	leg.end.rotation = lerp_angle(tilt - leg.upper.rotation - bend, 0.0, leg.follow_shin)
	leg.collar.skew = clampf(-leg.end.rotation, -0.70, 0.70)

func pose_arm(arm: Limb, upper: float, lower: float) -> void:
	arm.upper.rotation = upper - spine.rotation
	arm.lower.rotation = lower - upper
	arm.cloth.bend(arm.lower.rotation)
	arm.end.rotation = PI * 0.5

func blend_arm(arm: Limb, upper: float, lower: float, weight: float) -> void:
	var start := arm.upper.rotation + spine.rotation
	pose_arm(arm, lerpf(start, upper, weight), lerpf(start + arm.lower.rotation, lower, weight))

# Match the same texture landmarks on the two meshes. Solve in rig space so
# mirroring, viewport scale and actor translation never change the elbow side.
func match_guard(weight: float) -> void:
	if weight <= 0.0 or not guard.is_node_ready():
		return
	var neck := spine.to_local(guard.head.to_global(Vector2(21, -1)))
	head.position = head.position.lerp(neck, weight)
	var pitch := guard.torso.rotation + guard.head.rotation
	head.rotation = lerp_angle(head.rotation, pitch - spine.rotation, weight)
	_match_hand(arms[0], guard.far_fist, Vector2(6, 12), -1.28, weight)
	_match_hand(arms[1], guard.fist, Vector2.ZERO, 1.15, weight)

func _match_hand(arm: Limb, source: Bone2D, offset: Vector2, wrist_angle: float, weight: float) -> void:
	var target := to_local(source.to_global(offset)) - to_local(arm.upper.global_position)
	var a := PROFILE.upper_arm_length
	var b := PROFILE.forearm_length
	var d := target.length()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var upper := target.angle() + bend
	var lower := (target - Vector2.from_angle(upper) * a).angle()
	var twist := arm.end.rotation
	blend_arm(arm, upper - PI * 0.5, lower - PI * 0.5, weight)
	var angle := to_local(source.to_global(Vector2.RIGHT)) - to_local(source.global_position)
	arm.end.rotation = lerp_angle(twist, wrist_angle + angle.angle() - lower + PI * 0.5, weight)

func idle(seconds: float, dt := 0.0) -> void:
	head.position = Vector2(5, -PROFILE.spine_length)
	guard.breathe(seconds)
	run_weight = maxf(0.0, run_weight - 8.0 * dt) if dt > 0 else 0.0
	if run_weight > 0:
		paint(painting.STANCE)
		_stride_pose(0.0, last_axis, true)
		return
	painting.hide()
	guard.show()
	phase = 0.0
	var breath := sin(seconds * 4.0)
	hips.position = GUARD_HIPS + Vector2.DOWN * breath * 1.35
	spine.rotation = GUARD_LEAN + 0.018 * breath
	head.rotation = GUARD_HEAD + 0.025 * sin(seconds * 4.0 - 0.6)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		legs[i].planted = false
		legs[i].follow_shin = 0.0
		legs[i].upper.position.x = side * PROFILE.hip_width * 0.5
		arms[i].upper.position = Vector2(side * PROFILE.shoulder_width * 0.5, 11.0 - PROFILE.spine_length)
	pose_leg(legs[0], Vector2(GUARD_FRONT, -PROFILE.sole_depth()), 0.0)
	pose_leg(legs[1], Vector2(GUARD_REAR, -PROFILE.sole_depth()), 0.0)
	pose_arm(arms[0], GUARD_ARMS[0].x, GUARD_ARMS[0].y - 0.06 * breath)
	pose_arm(arms[1], GUARD_ARMS[1].x, GUARD_ARMS[1].y + 0.05 * breath)

# The action mesh follows these bones continuously, including between key poses.
func paint(id: int) -> void:
	guard.hide()
	painting.display(id, run_weight > 0.0)

# At rest the rear shoe points towards the camera. Its outer toe is at
# x=246 on the drawing, closer to the ankle than the side-on running toe.
func stance_toe() -> Vector2:
	return Vector2((246.0 - GuardSkin.FOOT_ANCHOR.x) * GuardSkin.SOURCE_SCALE - GUARD_REAR, PROFILE.sole_depth())

# Keep the rear leg almost extended through the breathing cycle.
func _guard_hip(front: bool) -> float:
	if front:
		return PROFILE.hip_width * 0.5
	var reach := PROFILE.thigh_length + PROFILE.shin_length - 0.2
	var rise := -hips.position.y - PROFILE.sole_depth()
	return GUARD_REAR - GUARD_HIPS.x + sqrt(maxf(0.0, reach * reach - rise * rise))

func contact_duration(axis: Vector2) -> float:
	return lerpf(PROFILE.contact, 0.16, absf(axis.y) / 0.707)

# Distance is measured on the ground plane. Axis is the corresponding projected
# displacement per unit of travel in the rig's local (already mirrored) space.
func run(distance: float, axis: Vector2) -> void:
	run_weight = minf(1.0, run_weight + distance / 40.0)
	last_axis = axis
	phase = fposmod(phase + distance / PROFILE.stride, 1.0)
	_stride_pose(distance, axis, false)
	# Keep the eight existing phase IDs for effects and pose checks.
	var step := (floori(phase * painting.RUN_FRAMES) + 1) % painting.RUN_FRAMES
	paint(painting.RUN + step)
	# Keep the leading foot in front if the player stops halfway through a cycle.
	near_foot_leads = legs[1].ankle.x > legs[0].ankle.x

# One arm across eight running poses, from landing to the next flight.
# Shoulder offsets in pixels, then upper arm and forearm angles from vertical.
# The elbow leads the change of direction. The fist follows through on the next beat.
const ARM_KEYS: Array[Vector4] = [
	Vector4(-14, 1, 1.20, 0.16), Vector4(-6, 3, 0.48, -0.62),
	Vector4(6, 1, -0.39, -1.51), Vector4(14, -2, -0.81, -2.12),
	Vector4(12, -3, -0.52, -2.47), Vector4(2, 0, 0.35, -2.05),
	Vector4(-11, 2, 1.29, -0.96), Vector4(-19, -2, 1.63, 0.05),
]

func _swing_arm(i: int, t: float, weight: float) -> void:
	var frame := t * ARM_KEYS.size()
	var key := floori(frame)
	var swing := ARM_KEYS[key].cubic_interpolate(ARM_KEYS[(key + 1) % ARM_KEYS.size()],
		ARM_KEYS[key - 1], ARM_KEYS[(key + 2) % ARM_KEYS.size()], frame - key)
	var arm := arms[i]
	var rest := arm.upper.rest.origin
	var shoulder := Vector2(rest.x * 0.66 + swing.x, rest.y + swing.y)
	arm.upper.position = rest.lerp(shoulder, weight)
	pose_arm(arm, lerpf(GUARD_ARMS[i].x, swing.z, weight), lerpf(GUARD_ARMS[i].y, swing.w, weight))
	arm.end.rotation += weight * 0.16 * sin(TAU * (t - 0.11))

func _stride_pose(distance: float, axis: Vector2, stopping: bool) -> void:
	head.position = head.rest.origin
	var weight := smoothstep(0.0, 1.0, run_weight)
	var contact := contact_duration(axis)
	var contact_reach := PROFILE.stride * contact * 0.5
	# Compress just after landing and rebound into flight. The head follows
	# the shoulder pitch a little later while the eyes remain on the target.
	var beat := 2.0 * TAU * (phase - contact * 0.39)
	var drop := 3.85 * cos(beat) + 0.58 * cos(2.0 * beat - 0.54)
	hips.position = GUARD_HIPS.lerp(Vector2(-1.7 * sin(beat), -87.6 + drop), weight)
	spine.rotation = lerpf(GUARD_LEAN, RUN_LEAN + 0.021 * cos(beat - 0.48), weight)
	var nod := 0.056 + 0.052 * cos(beat - 1.32) + 0.016 * sin(TAU * phase)
	head.rotation = lerpf(GUARD_HEAD, nod - spine.rotation, weight)
	var tilts := Vector2.ZERO
	for i in 2:
		var t := fposmod(phase + 0.5 * i, 1.0)
		var leg := legs[i]
		var side := 1.0 if i == 0 else -1.0
		var front := (i == 0) != (stopping and near_foot_leads)
		var running_hip := side * PROFILE.hip_width * (0.53 - 0.24 * axis.x)
		leg.upper.position.x = lerpf(_guard_hip(front), running_hip, weight)
		# During contact this is exactly the negative displacement of the root.
		var along := PROFILE.stride * (contact * 0.5 - t)
		var swing := clampf((t - contact) / (1.0 - contact), 0.0, 1.0)
		# Hold extension just past toe-off and sweep the heel through quickly.
		# The quintic has zero velocity and acceleration at both contact seams.
		var through := swing * swing * swing * (10.0 + swing * (-15.0 + 6.0 * swing))
		along += PROFILE.stride * through
		var lift := pow(sin(PI * swing), 2)
		var drag := cos(PI * swing)
		var depth := 1.0 - axis.x
		var midair := smoothstep(0.0,0.15,swing) * (1.0-smoothstep(0.85,1.0,swing))
		# Project only the ground span onto depth so a downhill swing cannot
		# pull the hips down just before the shoe lands.
		var ground_step := clampf(along, -contact_reach, contact_reach)
		var foot := Vector2(leg.upper.position.x + axis.x * along,
			-PROFILE.sole_depth() + (1.0 - midair) * axis.y * ground_step)
		foot.x -= lift * (12.0 + 3.0 * drag) + depth * midair * (1.0 + 42.0 * drag)
		foot.x -= axis.x * 4.0 * smoothstep(0.64, 0.82, swing) * (1.0 - smoothstep(0.90, 1.0, swing))
		# Clear the ground on both sides of flight without pushing the hips down.
		var clearance := 12.0 * pow(sin(TAU * swing), 2)
		foot.y -= clearance + lift * (29.0 + 11.0 * drag - 6.0 * depth)
		var tilt := sin(PI * swing) * (0.62 + 1.21 * drag)
		# Follow the shin on the backswing, then level the sole before landing.
		leg.follow_shin = 0.84 * weight * smoothstep(0.08, 0.32, swing) * (1.0 - smoothstep(0.38, 0.68, swing))
		# Preserve the contact point through changes of direction. Release the
		# lock before the next stride when a large displacement skips the swing.
		if stopping or (swing > 0.0 and weight < 1.0):
			var rest_foot := Vector2(GUARD_FRONT if front else GUARD_REAR, -PROFILE.sole_depth())
			foot = rest_foot.lerp(foot, weight)
			tilt *= weight
		elif leg.planted and t < contact and distance < PROFILE.stride * 0.5:
			foot = leg.ankle - axis * distance
		foot.y -= PROFILE.sole_lift(tilt)
		leg.planted = not stopping and t < contact
		leg.ankle = foot
		tilts[i] = tilt
		# In the oblique view a downhill foot needs more reach. Lower the hips
		# before solving either leg, never stretch the skin to meet the ground.
		var reach := PROFILE.thigh_length + PROFILE.shin_length - 0.5
		var dx := foot.x - leg.upper.position.x - hips.position.x
		hips.position.y = maxf(hips.position.y, foot.y - sqrt(maxf(0, reach * reach - dx * dx)))
		_swing_arm(i, t, weight)
	for i in 2:
		pose_leg(legs[i], legs[i].ankle, tilts[i])
	match_guard(1.0 - weight)
