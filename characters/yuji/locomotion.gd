extends Skeleton2D

const PROFILE := preload("res://characters/yuji/locomotion.tres")
const HEIGHT := 196.0
const CYCLE := 4.8
const GUARD_FRONT := 42.0
const GUARD_REAR := -55.0
const GUARD_HIPS := Vector2(-3, -83)
const GUARD_LEAN := 0.22
const RUN_LEAN := deg_to_rad(19.0)
# Absolute arm angles from vertical, then the local wrist angle.
const GUARD_ARMS := [Vector3(-0.16, -2.07, 0.79), Vector3(1.45, 0.35, 0.80)]

class Limb:
	var upper: Bone2D
	var lower: Bone2D
	var end: Bone2D
	var follow_shin := 0.0
	var ankle := Vector2.ZERO
	var planted := false

var hips: Bone2D
var spine: Bone2D
var head: Bone2D
var painting := preload("res://characters/yuji/painted_pose.gd").new()
var near_foot_leads := false
var _start_near := false
var _breath := 0.0
var _block := 0.0
var _lean := 0.0
var legs: Array[Limb] = []
var arms: Array[Limb] = []
var phase := 0.0
var run_weight := 0.0
var last_axis := Vector2.RIGHT

func _init() -> void:
	name = "Locomotion"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(painting)
	hips = _bone(self, &"hips")
	spine = _bone(hips, &"torso")
	head = _bone(spine, &"head")
	for side in [1, -1]:
		var far: bool = side == 1
		var leg := Limb.new()
		leg.upper = _bone(hips, &"thigh", far)
		leg.lower = _bone(leg.upper, &"shin", far)
		leg.end = _bone(leg.lower, &"shoe", far)
		leg.upper.position.x = side * PROFILE.hip_width * 0.5
		leg.upper.set_length(PROFILE.thigh_length)
		leg.lower.set_length(PROFILE.shin_length)
		leg.lower.position.y = PROFILE.thigh_length
		leg.end.position.y = PROFILE.shin_length
		legs.append(leg)
		var arm := Limb.new()
		arm.upper = _bone(spine, &"upper_arm", far)
		arm.lower = _bone(arm.upper, &"forearm", far)
		arm.end = _bone(arm.lower, &"fist", far)
		arm.upper.position = Vector2(side * PROFILE.shoulder_width * 0.5, -PROFILE.spine_length + 11)
		arm.upper.set_length(PROFILE.upper_arm_length)
		arm.lower.set_length(PROFILE.forearm_length)
		arm.lower.position.y = PROFILE.upper_arm_length
		arm.end.position.y = PROFILE.forearm_length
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

func _bone(parent: Node, part: StringName, far := false) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = ("far_" if far else "") + String(part)
	if far and PROFILE.regions.has(bone.name):
		part = bone.name
	bone.set_autocalculate_length_and_angle(false)
	bone.set_bone_angle(PI * 0.5)
	bone.set_length(PROFILE.sizes[part].y * 0.72)
	parent.add_child(bone)
	return bone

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
	leg.end.rotation = lerp_angle(tilt - leg.upper.rotation - bend, 0.0, leg.follow_shin)

func pose_arm(arm: Limb, upper: float, lower: float) -> void:
	arm.upper.rotation = upper - spine.rotation
	arm.lower.rotation = lower - upper
	arm.end.rotation = PI * 0.5

func blend_arm(arm: Limb, upper: float, lower: float, weight: float) -> void:
	var wrist := arm.end.rotation
	var start := arm.upper.rotation + spine.rotation
	pose_arm(arm, lerpf(start, upper, weight), lerpf(start + arm.lower.rotation, lower, weight))
	arm.end.rotation = lerpf(wrist, arm.end.rotation, weight)

# Sample the original 4.8 s guard directly on the same bones as every action.
func _guard_arm(i: int) -> Vector3:
	if i == 0:
		return GUARD_ARMS[0] + Vector3(-0.10, -0.25, 0.06) * _block + Vector3(0.13, 0.39, -0.17) * _lean
	return GUARD_ARMS[1] + Vector3(0.01, -0.11, 0.07) * _block + Vector3(0.12, -0.12, 0.03) * _lean

func _guard_body(weight: float, beat: float) -> void:
	var shift := Vector2(0.9 * _lean, 0.65 * _breath + 0.6 * _lean)
	hips.position = GUARD_HIPS + shift
	spine.rotation = GUARD_LEAN + deg_to_rad(-1.9 * _block + 3.6 * _lean + 0.7 * _breath)
	head.position = Vector2(-1.38, -55.91 - 2.85 * _breath).lerp(Vector2(5, -PROFILE.spine_length), weight)
	head.rotation = -GUARD_LEAN + deg_to_rad(3.5 * _block - 3.3 * _lean + 0.9 * _breath)
	if weight <= 0.0:
		return
	var drop := 3.85 * cos(beat) + 0.58 * cos(2.0 * beat - 0.54)
	hips.position = hips.position.lerp(Vector2(-1.7 * sin(beat), -87.6 + drop), weight)
	spine.rotation = lerpf(spine.rotation, RUN_LEAN + 0.021 * cos(beat - 0.48), weight)
	var nod := 0.056 + 0.052 * cos(beat - 1.32) + 0.016 * sin(TAU * phase)
	head.rotation = lerpf(head.rotation, nod - spine.rotation, weight)

func idle(seconds: float, dt := 0.0) -> void:
	var t := fposmod(seconds, CYCLE)
	_breath = 0.5 - 0.5 * cos(t * TAU * 2.0 / CYCLE)
	_block = smoothstep(0.42, 1.18, t) - smoothstep(1.53, 2.29, t)
	_lean = smoothstep(2.50, 3.18, t) - smoothstep(3.68, 4.54, t)
	run_weight = maxf(0.0, run_weight - 8.0 * dt) if dt > 0 else 0.0
	paint(painting.STANCE)
	if run_weight > 0:
		_stride_pose(0.0, last_axis, true)
		return
	phase = 0.0
	_guard_body(0.0, 0.0)
	for i in 2:
		var front := (i == 0) != near_foot_leads
		var leg := legs[i]
		leg.planted = false
		leg.follow_shin = 0.0
		leg.upper.position.x = _guard_hip(front)
		pose_leg(leg, Vector2(GUARD_FRONT if front else GUARD_REAR, -PROFILE.sole_depth()), 0.0)
		arms[i].upper.position = Vector2((0.5 - i) * PROFILE.shoulder_width, 11.0 - PROFILE.spine_length)
		var angles := _guard_arm(i)
		pose_arm(arms[i], angles.x, angles.y)
		arms[i].end.rotation = angles.z

func paint(id: int) -> void:
	painting.display(id)

func rear_leg() -> Limb:
	return legs[0] if near_foot_leads else legs[1]

func stance_toe() -> Vector2:
	return PROFILE.toe_tip()

# Keep the rear leg almost extended through the breathing cycle.
func _guard_hip(front: bool) -> float:
	if front:
		return PROFILE.hip_width * 0.5
	var reach := PROFILE.thigh_length + PROFILE.shin_length - 0.2
	var rise := -hips.position.y - PROFILE.sole_depth()
	return GUARD_REAR - hips.position.x + sqrt(maxf(0.0, reach * reach - rise * rise))

func contact_duration(axis: Vector2) -> float:
	return lerpf(PROFILE.contact, 0.16, absf(axis.y) / 0.707)

# Distance is measured on the ground plane. Axis is the corresponding projected
# displacement per unit of travel in the rig's local (already mirrored) space.
func run(distance: float, axis: Vector2) -> void:
	if run_weight == 0.0:
		_start_near = near_foot_leads
		phase = 0.5 if _start_near else 0.0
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
	var guard := _guard_arm(i)
	pose_arm(arm, lerpf(guard.x, swing.z, weight), lerpf(guard.y, swing.w, weight))
	arm.end.rotation = lerpf(guard.z, PI * 0.5 + 0.16 * sin(TAU * (t - 0.11)), weight)

func _stride_pose(distance: float, axis: Vector2, stopping: bool) -> void:
	var weight := smoothstep(0.0, 1.0, run_weight)
	var contact := contact_duration(axis)
	var contact_reach := PROFILE.stride * contact * 0.5
	# Compress just after landing and rebound into flight. The head follows
	# the shoulder pitch a little later while the eyes remain on the target.
	var beat := 2.0 * TAU * (phase - contact * 0.39)
	_guard_body(weight, beat)
	var tilts := Vector2.ZERO
	for i in 2:
		var t := fposmod(phase + 0.5 * i, 1.0)
		var leg := legs[i]
		var side := 1.0 if i == 0 else -1.0
		var front := (i == 0) != (near_foot_leads if stopping else _start_near)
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
		if stopping or (weight < 1.0 and (swing > 0.0 or not is_zero_approx(axis.y))):
			var rest_foot := Vector2(GUARD_FRONT if front else GUARD_REAR, -PROFILE.sole_depth())
			foot = rest_foot.lerp(foot, weight)
			tilt *= weight
		elif leg.planted and t < contact and distance < PROFILE.stride * 0.5:
			foot = leg.ankle - axis * distance
		foot.y -= PROFILE.sole_lift(tilt)
		leg.planted = not stopping and t < contact and (weight == 1.0 or is_zero_approx(axis.y))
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
