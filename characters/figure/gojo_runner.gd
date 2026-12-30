extends "res://characters/figure/pieces.gd"
# Gojo running. Each leg has two paintings with their boots: one with the knee up, one stretched out behind. A foot that trails
# takes the second, so neither has to be bent far from how it was painted. A seat behind the thighs keeps the hips full.
const BENT := 1.45 # Radians of knee bend from which only the bent painting fits.
const BEHIND := -60.0 # From the hip to an ankle that trails.
const WAIST := Vector2(-45, 70) # Down the thigh from the hip: above it the trousers hang from the hem as painted.

func _init(data: Dictionary, sheet: Atlas) -> void:
	super(data, sheet)
	_part("seat", data.art.seat, data.far_leg)
	move_child(parts.seat, parts.arm0.get_index() + 1)
	var axis: Vector2 = (data.neck - data.origin).normalized()
	_give("seat", {"joint": data.origin, "axis_a": axis, "axis_b": axis, "size": data.scale, "girth": data.torso_girth})
	for side in 2:
		var id := "long" + str(side)
		for key: String in ["heel", "long"]:
			_part(key + str(side), data.art[key], parts["leg" + str(side)].self_modulate)
			move_child(parts[key + str(side)], parts["leg" + str(side)].get_index() + 1 if key == "long" else parts["shoe" + str(side)].get_index() + 1)
		var sole := Vector2.from_angle(data.heel.sole)
		_give("heel" + str(side), {"joint": data.long[2], "along": (data.long[1] - data.long[2]).normalized(), "blend": data.sock,
			"size": data.shoe_size[side] * data.scale, "ball": data.heel.ball, "toe_axis": sole - Vector2(sole.y, -sole.x) * 0.7})
		_bone(id, data.long[0], data.long[1], data.long[2], 1.0, data.leg_soft, data.leg_girth[side])
		_give(id, {"size": data.scale, "root": data.long[0], "root_blend": WAIST})

func show_pose(pose: Body) -> void:
	super(pose)
	_give("seat", {"at": pose.hips, "turn": Vector2(pose.lean - set_data.lean, 0)})

func _leg(side: int, pose: Body) -> void:
	super(side, pose)
	var d := set_data
	var bent: ShaderMaterial = parts["leg" + str(side)].material
	var turn: Vector2 = bent.get_shader_parameter("turn")
	var thigh: Vector2 = d.knee[side] - d.hip[side]; var shin: Vector2 = d.ankle[side] - d.knee[side]
	var upper: Vector2 = d.long[1] - d.long[0]; var lower: Vector2 = d.long[2] - d.long[1]
	var a := wrapf(turn.x + thigh.angle() - upper.angle(), -PI, PI)
	var b := wrapf(turn.x + turn.y + shin.angle() - lower.angle(), -PI, PI)
	_give("long" + str(side), {"root_at": pose.hip[side], "at": bent.get_shader_parameter("at"), "turn": Vector2(a, wrapf(b - a, -PI, PI)),
		"stretch": Vector2(thigh.length() / upper.length(), shin.length() / lower.length()) * d.leg[side]})
	var bent_now := absf(wrapf(turn.y + thigh.angle_to(shin), -PI, PI)) > BENT or pose.ankle[side].x - pose.hip[side].x > BEHIND
	parts["long" + str(side)].visible = not bent_now
	parts["leg" + str(side)].visible = bent_now
	parts["heel" + str(side)].visible = not bent_now
	parts["shoe" + str(side)].visible = bent_now
	var shoe: ShaderMaterial = parts["shoe" + str(side)].material
	var tilt: float = pose.pitch[side] - d.heel.sole
	_give("heel" + str(side), {"at": shoe.get_shader_parameter("at"), "toe": pose.toe[side], "turn": Vector2(tilt, wrapf(b - tilt, -PI, PI))})
