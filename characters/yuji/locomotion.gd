extends Skeleton2D

# PAINTED shows a whole drawing in every state. SHEET swaps to the cut-out parts
# for attacks, where Megumi needs separate hands for the seals.
enum Appearance { PAINTED, SHEET, STRIDE }

const PROFILE := preload("res://characters/yuji/locomotion.tres")
const ClothJoint := preload("res://characters/yuji/cloth_joint.gd")
const GuardSkin := preload("res://characters/yuji/guard_skin.gd")
const StrideSkin := preload("res://characters/yuji/stride_skin.gd")
const GUARD_FRONT := 42.0
const GUARD_REAR := -55.0
const STRIDE_ARMS := [Vector2(0.48, -1.52), Vector2(1.21, -0.04)]
const GUARD_HIPS := Vector2(-3, -83)
const GUARD_LEAN := 0.22
const GUARD_HEAD := -0.21
const RUN_LEAN := deg_to_rad(19.0)
# Absolute upper arm and forearm angles, shared by idle and stride transitions.
const GUARD_ARMS := [Vector2(-0.40, -1.74), Vector2(1.08, -0.53)]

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
var guard := GuardSkin.new()
var spine: Bone2D
var head: Bone2D
var base_head: Sprite2D
var painting := preload("res://characters/yuji/painted_pose.gd").new()
var stride_skin := StrideSkin.new()
var run_cycle := preload("res://characters/yuji/run_cycle.gd").new()
var skin_mode: Appearance
var near_foot_leads := false
var legs: Array[Limb] = []
var arms: Array[Limb] = []
var phase := 0.0
var run_weight := 0.0
var last_axis := Vector2.RIGHT

func _init(mode: Appearance = Appearance.PAINTED) -> void:
	skin_mode = mode
	name = "Locomotion"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(guard)
	add_child(run_cycle)
	add_child(painting)
	hips = _bone(self, &"hips", 3)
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
	if skin_mode != Appearance.PAINTED:
		stride_skin.bind(self)
	idle(0)
	for node in find_children("*", "Bone2D", true, false):
		node.rest = node.transform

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
	StrideSkin.set_boot(shoe, collar, false, foot.name == &"far_shoe")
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

func idle(seconds: float, dt := 0.0, resting := true) -> void:
	run_cycle.hide()
	painting.hide()
	run_weight = maxf(0.0, run_weight - 8.0 * dt) if dt > 0 else 0.0
	stride_skin.set_active(skin_mode != Appearance.PAINTED and resting and run_weight > 0.0, self)
	if run_weight > 0:
		_stride_pose(0.0, last_axis, true)
		if skin_mode == Appearance.PAINTED or skin_mode == Appearance.SHEET and resting:
			hips.hide()
			guard.breathe(0.0)
			guard.show()
		return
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
		arms[i].upper.position.x = side * PROFILE.shoulder_width * 0.5
	pose_leg(legs[0], Vector2(GUARD_FRONT, -PROFILE.sole_depth()), 0.0)
	pose_leg(legs[1], Vector2(GUARD_REAR, -PROFILE.sole_depth()), 0.0)
	pose_arm(arms[0], GUARD_ARMS[0].x, GUARD_ARMS[0].y - 0.06 * breath)
	pose_arm(arms[1], GUARD_ARMS[1].x, GUARD_ARMS[1].y + 0.05 * breath)
	guard.visible = resting or skin_mode == Appearance.PAINTED
	hips.visible = not guard.visible
	if guard.visible:
		guard.breathe(hips.position.y - GUARD_HIPS.y)

# Replace the guard with a combat drawing until the next idle or run update.
func paint(id: int, shift := Vector2.ZERO) -> void:
	guard.hide()
	run_cycle.hide()
	hips.hide()
	painting.display(id, shift)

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
	painting.hide()
	stride_skin.set_active(skin_mode != Appearance.PAINTED, self)
	run_weight = minf(1.0, run_weight + distance / 40.0)
	last_axis = axis
	phase = fposmod(phase + distance / PROFILE.stride, 1.0)
	_stride_pose(distance, axis, false)
	# Retain the bone targets for attacks and hit reactions during a stride.
	if skin_mode == Appearance.PAINTED:
		# The first drawing is airborne. Phase zero is the next drawing, heel strike.
		var step := (floori(phase * painting.RUN_FRAMES) + 1) % painting.RUN_FRAMES
		paint(painting.RUN + step)
	elif skin_mode == Appearance.SHEET:
		hips.hide()
		run_cycle.sample(phase)
	# Keep the leading foot in front if the player stops halfway through a cycle.
	near_foot_leads = legs[1].ankle.x > legs[0].ankle.x

func _stride_pose(distance: float, axis: Vector2, stopping: bool) -> void:
	guard.hide()
	hips.show()
	var arms_at_rest := STRIDE_ARMS if stride_skin.active else GUARD_ARMS
	var weight := smoothstep(0.0, 1.0, run_weight)
	var contact := contact_duration(axis)
	var contact_reach := PROFILE.stride * contact * 0.5
	var bounce := cos(TAU * 2.0 * (phase - contact * 0.5))
	# Lead with the shoulders. The chin follows only part of the torso pitch.
	hips.position = GUARD_HIPS.lerp(Vector2(0, -87.5 + bounce * 2.5), weight)
	spine.rotation = lerpf(GUARD_LEAN, RUN_LEAN + bounce * 0.013, weight)
	head.rotation = lerpf(GUARD_HEAD, 0.065 - spine.rotation, weight)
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
		var clearance := 10.0 * pow(sin(TAU * swing), 2)
		foot.y -= clearance + lift * (22.0 + 9.0 * drag - 4.0 * depth)
		var tilt := sin(PI * swing) * (0.56 + 1.08 * drag)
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
		# Drive the opposite fist forward during flight, before the foot lands.
		var swing_arm := cos(TAU * (t + 0.075))
		arms[i].upper.position.x = lerpf(side * PROFILE.shoulder_width * 0.5,
			side * PROFILE.shoulder_width * 0.35 - 9.0 * swing_arm, weight)
		# Fold the elbow through the middle so the fist clears the rising knee.
		var forearm := -1.36 + 0.99 * cos(TAU * (t + 0.045)) + 0.09 * swing_arm * swing_arm
		pose_arm(arms[i], lerpf(arms_at_rest[i].x, 0.39 + 0.95 * swing_arm, weight),
			lerpf(arms_at_rest[i].y, forearm, weight))
	for i in 2:
		pose_leg(legs[i], legs[i].ankle, tilts[i])
