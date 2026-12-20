extends "res://characters/swordsman.gd"

@onready var tail: Bone2D = $Hips/Body/Neck/Head/Ponytail

func _ready() -> void:
	super()

	pose(0, 0, false)

func pose(dt: float, distance: float, moving: bool) -> void:
	super(dt, distance, moving)
	# Keep the sheath outside the thigh but tucked beneath the skirt.

	$Hips/Blade.position = Vector2(-1, 1).lerp(Vector2(1, -10), gait)
	$Hips/Blade.rotation += 0.025 * (1.0 - gait)

	$Hips/Blade/Hilt.visible = not arts.sword.visible
	var behind := gait > 0.5
	$Hips/Blade/Art.z_index = 2 if behind else 6
	$Hips/Blade/Hilt.z_index = 2 if behind else 8
	$Hips/FarLeg.position.x = 10.0
	if arts.action < 0:
		var idle := 1.0 - gait
		$Hips/NearLeg.rotation += 0.115 * idle
		$Hips/NearLeg.position.y += 1.2 * idle
		$Hips/FarLeg.position.x = 10.0 - 3.0 * idle
		$Hips/Body/FarArm.rotation -= 0.26 * idle
		$Hips/Body/NearArm.rotation -= 0.08 * idle
	tail.rotation = -0.065 + 0.055 * sin(clock * 2.8 - 0.7)
	tail.rotation += gait * (0.965 + 0.14 * sin(TAU * phase * 2))
	tail.rotation += 0.025 * advance
