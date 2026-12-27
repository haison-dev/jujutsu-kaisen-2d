extends SceneTree
const Parts := preload("res://characters/figure/part_atlas.gd")
const RigSpec := preload("res://characters/figure/runner_skins.gd")
const Moves := preload("res://characters/yuji/moves.gd")
const Stride := preload("res://characters/yuji/run_pose.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
var output := "res://.codex-attachments/class-preview/"
var stride := Stride.new()
var people: Array[Node2D] = []
func _initialize():
	if OS.get_cmdline_user_args(): output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	run.call_deferred()

func sheet(id: String) -> Resource:
	if id == "nobara": return load("res://characters/nobara/parts.tres")
	var path := "res://characters/%s/source/art/parts" % id
	var image := Image.load_from_file(path + ".png")
	image.generate_mipmaps()
	# The preview art stays outside the import tree. Resolve its texture from memory.
	var texture := ImageTexture.create_from_image(image)
	texture.take_over_path(path + ".png")
	var result: Parts = load(path + ".tres")
	var error := result.validation_error(["run_head","run_hood","run_torso","run_arm","run_far_arm","run_leg","run_shoe"])
	assert(error.is_empty(), error)
	return result

func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1080,400)
	var background := TextureRect.new()
	background.texture = load("res://world/zones/campus/background.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.size = Vector2(1240,770)
	background.position = Vector2(-90,-190)
	background.modulate = Color(0.75,0.7,0.76)
	root.add_child(background)
	for i in 3:
		var id: String = ["megumi","nobara","panda"][i]
		var layer := Node2D.new()
		layer.position = Vector2(170 + i*360,335)
		layer.scale = Vector2.ONE * (0.207 if i < 2 else 0.223)
		root.add_child(layer)
		var actor := Pieces.new(RigSpec.data(id), sheet(id))
		layer.add_child(actor)
		people.append(actor)
		var label := Label.new()
		label.text = id.capitalize()
		label.add_theme_font_size_override("font_size",23)
		label.add_theme_constant_override("outline_size",6)
		label.position = Vector2(i*360+12,348)
		label.size = Vector2(334,40)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(label)
	for frame in 32:
		for actor in people:
			var pose := Moves.run(frame / 32.0, stride)
			var d: Dictionary = actor.set_data
			pose.collar = Pieces.trunk(d,pose,d.collar)
			for side in 2:
				pose.shoulder[side] = Pieces.trunk(d,pose,d.shoulder[side])
				# Match the point on the ground even when the shoe shape changes.
				var pitch: float = pose.pitch[side]
				var toe := ((Stride.BALL - Stride.ANKLE) * Stride.SHOE).rotated(pitch - Stride.SOLE)
				var offset: Vector2 = (d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale
				pose.ankle[side] += toe - offset.rotated(pitch - d.sole[side])
			actor.show_pose(pose)
		if frame == 0:
			for x in 4: await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var error := picture.save_jpg(output.path_join("run%02d.jpg" % frame),0.88)
		assert(error == OK)
	for actor in people:
		print(actor.set_data.id, " max ankle error ", actor.short)
		assert(actor.short < 0.1, "Step exceeds reach for " + actor.set_data.id)
	quit()
