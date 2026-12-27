extends "res://characters/figure/pieces.gd"
# Yuji's pieces plus a skirt: one layer between the legs and the jacket. Its front follows the thigh that is ahead,
# its back the thigh that trails, so the hem never stands in the air without a leg under it.

func _init(data: Dictionary, sheet: Atlas) -> void:
	super(data, sheet)
	# Bare fur: the near hip lies over the belly.
	if data.get("near_leg_over", false): move_child(parts.torso, parts["leg0"].get_index() + 1)
	# A bare foot bends at the ankle and the toes without a crease.
	if data.has("toe_soft"):
		for side in 2: _give("shoe" + str(side), {"toe_axis": parts["shoe" + str(side)].material.get_shader_parameter("toe_axis") * data.toe_soft, "along": data.bend_axis})
	if not data.has("skirt"): return
	_part("skirt", data.art.get("skirt", "run_skirt"))
	move_child(parts.skirt, parts.torso.get_index())
	_give("skirt", {"joint": data.skirt.waist, "size": data.skirt.size * data.scale, "along": Vector2.LEFT, "blend": Vector2(-30, 200),
		"ball": data.skirt.front, "toe_axis": Vector2(0.25, 0), "sway_line": Vector4(data.skirt.waist.x, data.skirt.waist.y, data.skirt.waist.x - 200, data.skirt.waist.y + 200)})

func show_pose(pose: Body) -> void:
	super(pose)
	if not set_data.has("skirt"): return
	var ahead := INF; var behind := -INF
	for side in 2:
		var knee: Vector2 = parts["leg" + str(side)].material.get_shader_parameter("at")
		var angle := (knee - pose.hip[side]).angle()
		ahead = minf(ahead, angle); behind = maxf(behind, angle)
	var tilt := pose.lean - float(set_data.lean)
	var drop := clampf(ahead - set_data.skirt.thighs.x - tilt, 0.0, 1.0) * 0.75
	var fold := clampf(behind - set_data.skirt.thighs.y - tilt, -1.0, 0.0) * 0.5
	_give("skirt", {"at": trunk(set_data, pose, set_data.skirt.waist), "turn": Vector2(tilt, fold), "toe": -drop, "sway": Vector2(0, 9) * pose.bounce})

# Two bones as in the shared pieces. A row with "bend" -1 paints that knee pointing back, as in the wide seal stance.
func _leg(side: int, pose: Body) -> void:
	var d := set_data
	var way: float = d.get("bend", [1, 1])[side]
	# The shared leg keeps the ball at its painted height. A foot painted in the air has to be free to come down.
	if way > 0.0 and (not d.has("ground") or d.ground - d.ball[side].y < 200.0): super(side, pose); return
	var s: float = d.leg[side] * d.scale
	var thigh_line: Vector2 = d.knee[side] - d.hip[side]; var shin_line: Vector2 = d.ankle[side] - d.knee[side]
	var a := thigh_line.length() * s; var b := shin_line.length() * s
	var tilt: float = pose.pitch[side] - d.sole[side]
	var goal: Vector2 = pose.ankle[side]
	if way < 0.0:
		var ball: float = goal.y + ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(tilt).y
		goal.y -= maxf(0.0, ball - (d.ball[side].y - d.ground) * d.scale)
	var gap: Vector2 = goal - pose.hip[side]
	var span := clampf(gap.length(), absf(a - b) + 1.0, a + b - 0.5)
	short = maxf(short, gap.length() - span)
	var open := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
	var knee: Vector2 = pose.hip[side] + gap.normalized().rotated(-way * open) * a
	var foot: Vector2 = pose.hip[side] + gap.normalized() * span
	var thigh := wrapf((knee - pose.hip[side]).angle() - thigh_line.angle(), -PI, PI)
	var shin := wrapf((foot - knee).angle() - shin_line.angle(), -PI, PI)
	_give("leg" + str(side), {"at": knee, "root_at": pose.hip[side], "turn": Vector2(thigh, wrapf(shin - thigh, -PI, PI))})
	feet[side] = foot + ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(tilt)
	_give("shoe" + str(side), {"at": foot, "turn": Vector2(tilt, wrapf(shin - tilt, -PI, PI)), "toe": pose.toe[side] - d.toe[side]})
