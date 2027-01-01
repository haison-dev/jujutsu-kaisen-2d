extends "res://characters/figure/runner_pieces.gd"

# The standing shoes face the camera. For stirrups and bicycle pedals,
# use the side-on legs from the class's run, including the matching form.
const Stand := preload("res://characters/figure/stand.gd")
const Carriage := preload("res://characters/mounts/carriage.gd")
const LIMBS := ["shoe0", "leg0", "shoe1", "leg1"]
# From the run's toe pivot to the underside of the forefoot in the painting.
const PEDAL_CONTACT := Vector2(28, 26)
var who: String
var stirrup := Sprite2D.new()

func _init(character: String) -> void:
	who = character
	var joints := Stand.Master.of("run").duplicate(true) if who == "yuji" else Stand.Runs.of(who)
	joints.heading = Vector2(0.82, 0.91)
	super(joints, load("res://characters/%s/parts.tres" % who))
	for key: String in parts.keys():
		if key in LIMBS: continue
		parts[key].free()
		parts.erase(key)
	stirrup.texture = Carriage.TACK
	stirrup.region_enabled = true
	stirrup.region_rect = Carriage.Hound.STIRRUP
	stirrup.centered = false
	stirrup.offset = Vector2(-45, -61)
	stirrup.scale = Vector2.ONE / Carriage.Hound.RATIO
	add_child(stirrup)

func attach(vehicle: Carriage) -> void:
	vehicle.reparent(self, false)
	move_child(vehicle, mini(parts.shoe1.get_index(), parts.leg1.get_index()))

func dress(suit: Form) -> void:
	var fabric := atlas.texture
	if suit: fabric = load(Form.FOLDER + "%s_%s.png" % [suit.art.name, who])
	for key: String in LIMBS: parts[key].texture = fabric

func set_legs(vehicle: Carriage, standing: Dictionary) -> void:
	var riding := vehicle.has_footrests()
	for key: String in LIMBS:
		parts[key].visible = riding
		standing[key].visible = not riding
	stirrup.visible = vehicle.hound != null or vehicle.dragon != null

func place_foot(side: int, pose: Body, vehicle: Carriage) -> Vector2:
	var target: Vector2
	var d := set_data
	var contact := Vector2.ZERO
	if vehicle.hound:
		var index := vehicle.hound.frame
		target = (Carriage.Hound.stirrup(index, side) - Carriage.Hound.SEAT) / Carriage.Hound.RATIO
		pose.pitch[side] = 0.084 - 0.026 * Carriage.Hound.SPRING[index]
	elif vehicle.dragon:
		target = vehicle.transform * Carriage.Dragon.STIRRUPS[side]
		pose.pitch[side] = 0.065
	else:
		var pedal := vehicle.pedal_pose(side)
		target = vehicle.transform * pedal.origin
		pose.pitch[side] = pedal.get_rotation()
		contact = PEDAL_CONTACT.rotated(pose.pitch[side]) * d.shoe_size[side] * d.scale
	var shoe: Vector2 = (d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale
	pose.ankle[side] = target - shoe.rotated(pose.pitch[side] - d.sole[side]) - contact
	_leg(side, pose)
	feet[side] += contact
	if stirrup.visible and side == 1: stirrup.position = feet[1]
	return target
