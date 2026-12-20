extends "res://characters/swordsman.gd"

@onready var tail: Bone2D = $Hips/Body/Neck/Head/Ponytail

func _ready() -> void:
	super()

	pose(0, 0, false)

func pose(dt: float, distance: float, moving: bool) -> void:
	super(dt, distance, moving)
	# Keep the sheath outside the thigh but tucked beneath the skirt.

	$Hips/Blade.position = Vector2(-1, 1).lerp(Vector2(1, -10), gait)
	$Hips/Blade.rotation += lerpf(0.025, 0.14, gait)

	$Hips/Blade/Hilt.visible = not arts.sword.visible
	var behind := gait > 0.5
	$Hips/Blade/Art.z_index = 2 if behind else 6
	$Hips/Blade/Hilt.z_index = 2 if behind else 9
	$Hips/FarLeg.position.x = 10.0
	var relaxed := arts.action < 0 and gait < 0.35 and not arts.sword.visible
	$Hips/Body/FarArm/Elbow/Wrist/Fist.visible = not relaxed
	$Hips/Body/FarArm/Elbow/Wrist/RelaxedHand.visible = relaxed
	if arts.action < 0:
		var idle := 1.0 - gait
		$Hips/Body/Neck/Head.rotation -= 0.02 * idle
		$Hips/NearLeg.rotation += 0.04 * idle
		$Hips/NearLeg.position.y += 0.5 * idle
		$Hips/FarLeg.position.x = 10.0 - 3.0 * idle
		# Lift the free hand above the hilt on the forward swing.
		var free_arm = $Hips/Body/FarArm
		free_arm.rotation -= 0.12 * idle + 0.38 * gait
		free_arm.bend -= 0.16 * gait + 0.085 * idle
		free_arm.deform()
		if relaxed:
			free_arm.get_node("Elbow/Guard").z_index = 8
		$Hips/Body/NearArm.rotation -= 0.04 * idle
	tail.rotation = -0.065 + 0.055 * sin(clock * 2.8 - 0.7)
	tail.rotation += gait * (0.965 + 0.14 * sin(TAU * phase * 2))
	tail.rotation += 0.025 * advance
