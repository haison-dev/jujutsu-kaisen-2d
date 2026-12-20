extends SceneTree

const STEP := 1.0 / 120.0

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(stage)
	stage.bones = true
	await physics_frame
	await process_frame
	stage.set_physics_process(false)
	var hero = stage.hero
	if hero.get_bone_count() != 14:
		return fail("Unexpected skeleton")

	for direction in [-1, 1]:
		hero.scale.x = direction
		for frame in 180:
			hero.pose(STEP, 310 * STEP, true)
			for side in ["Near", "Far"]:
				var leg = hero.get_node("Hips/" + side + "Leg")
				var ankle: Vector2 = (leg.points[140] + leg.points[141]) * 0.5
				if not ankle.is_finite() or ankle.distance_to(leg.tip()) > 0.01:
					return fail("Boot detached from ankle")

		for slot in [0, 0, 0, 1, 2, 3, 4]:
			hero.arts.cast(slot)
			for frame in 120:
				hero.pose(STEP, 0, false)
				var arm = hero.get_node("Hips/Body/NearArm")
				var grip: Vector2 = arm.to_global(arm.tip())
				if grip.distance_to(hero.arts.handle.global_position) > 0.01:
					return fail("Grip detached from palm")
				if not hero.get_node("Hips/Blade/Art").is_visible_in_tree():
					return fail("Sheath disappeared")
				if hero.get_node("Hips/Blade/Hilt").visible == hero.arts.sword.visible:
					return fail("Wrong hilt visibility")
				if hero.arts.action < 0:
					break
			if hero.arts.action >= 0:
				return fail("Action did not finish")
		if hero.arts.buff <= 0:
			return fail("Aura did not activate")

	print("OK: skeleton, movement, grip, sheath and skills in both directions")
	quit()


func fail(message: String) -> void:
	push_error(message)
	quit(1)
