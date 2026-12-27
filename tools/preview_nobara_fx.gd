extends "res://tools/check_classes.gd"
# Capture the same three-target sequence from both sides, one simulation tick per image.
const ClassFX := preload("res://world/combat/class_effects.gd")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const LABELS := ["Loạt đinh", "Trâm", "Cộng Hưởng", "Hình nhân rơm"]
const ACCENTS := [Color("6feeff"), Color("ff9963"), Color("ff72af"), Color("ffd179")]
const FRAMES := 96
const FRAME_SIZE := Vector2i(832, 624)
var bar: Node2D
var slot := 1
var impacts: Array[int] = []
var contacts: Array[int] = []
var output: String
var replay := false

func title() -> void:
	var accent: Color = ACCENTS[slot - 1]
	bar.draw_rect(Rect2(0, 0, 832, 72), Color("151723"))
	bar.draw_rect(Rect2(0, 0, 7, 72), accent)
	bar.draw_string(FONT, Vector2(30, 47), "NOBARA   /   0%d" % slot, HORIZONTAL_ALIGNMENT_LEFT, 190, 26, accent)
	bar.draw_string(FONT, Vector2(215, 48), LABELS[slot - 1], HORIZONTAL_ALIGNMENT_LEFT, 350, 32, Color.WHITE)
	var speed := "Chậm ½ tốc độ" if replay else "Tốc độ thật"
	bar.draw_string(FONT, Vector2(600, 47), speed, HORIZONTAL_ALIGNMENT_RIGHT, 205, 25, Color("dadce6"))

func run() -> void:
	if OS.get_cmdline_user_args().is_empty():
		push_error("Cần thư mục xuất ảnh sau --")
		quit(1)
		return
	DirAccess.make_dir_absolute(test_dir)
	output = OS.get_cmdline_user_args()[0]
	check_splash()
	check_trails()
	if output == "--checks-only":
		finish()
		return
	DirAccess.make_dir_recursive_absolute(output)
	await capture(1)
	replay = true
	await capture(-1)
	finish()

func effects(stage: CampusGame) -> ClassFX:
	for node in stage.arts.get_children():
		if node is ClassFX: return node
	return null

func check_trails() -> void:
	var offsets := [Vector2.ZERO]
	for i in 8:
		offsets.append(Vector2.from_angle(TAU * i / 8) * (100 + i * 10) * CampusGame.PROJECT)
	var stage := arena(Classes.NOBARA, offsets)
	var fx := effects(stage)
	for wide in [false, true]:
		var limit := 8 if wide else 5
		if wide: stage.progress.skill_branches.assign({"nail_volley": "a"})
		stage.cast(1)
		for i in 14:
			hold(stage)
			stage.advance(TICK)
		check(fx.spells.volley_points().size() == limit, "Số vệt đinh khi có chín quái")
		for i in 6:
			hold(stage)
			stage.advance(TICK)
		check(stage.arts.points.size() == limit, "Số điểm trúng khi có chín quái")
		if check(not fx.spells.echoes.is_empty(), "Có vệt sau khi trúng"):
			check(fx.spells.echoes.back().points == stage.arts.points, "Vệt sáng kết thúc tại đúng điểm trúng")
		stage.arts.clear()
		stage.hero.cooldowns.fill(0.0)
		check(fx.spells.echoes.is_empty(), "Ngắt chiêu xóa vệt đinh")
	stage.free()
	var reference := sequence(60, false)
	for hz in [30, 60, 120]:
		check(sequence(hz, true) == reference, "Hiệu ứng không đổi sát thương và đinh ở %d Hz" % hz)

func sequence(hz: int, enabled: bool) -> Array:
	seed(423)
	var game := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(115, 119), Vector2(140, -104)])
	var fx := effects(game)
	if not enabled: fx.free()
	var result := []
	for skill in range(1, 5):
		game.cast(skill)
		for frame in hz:
			hold(game)
			game.advance(1.0 / hz)
			if enabled: fx.spells.tick()
		for mob in game.targets: result.append([mob.hp, mob.nails])
	game.free()
	return result

func check_splash() -> void:
	var game := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(104, 0)])
	var fx := effects(game)
	game.targets[0].pin(2)
	var damage := perform(game, 2)
	check(damage[1] > 0, "Có sát thương lan")
	if check(fx.spells.echoes.size() == 1, "Trâm còn tia sáng khi kết thúc động tác"):
		var hit := fx.spells.echoes[0]
		check(hit.points.size() == 2 and hit.pins.size() == 1, "Chỉ nổ lớn ở quái có đinh")
		check(hit.pins.get(hit.points[0], 0) == 3, "Hai đinh cũ và một đinh mới")
	game.load_ground()
	check(fx.spells.echoes.is_empty(), "Tải lại cùng khu xóa vụ nổ cũ")
	game.free()

func landed(id: int, stage: CampusGame) -> void:
	impacts.append(id)
	contacts.append(stage.arts.points.size())

func capture(face: int) -> void:
	seed(423)
	impacts.clear()
	contacts.clear()
	var game := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(115 * face, 119), Vector2(140 * face, -104)])
	game.player_name = "Nobara"
	game.hero.position = game.yard.get_center() + Vector2(-385 * face, 0)
	for target: Target in game.targets:
		target.max_hp = 90000
		target.hp = target.max_hp
	for node in game.get_children():
		if node is Target and node not in game.targets: node.hide()
	game.layout()
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	bar = Node2D.new()
	var crop := Rect2i(Vector2i(544 + face * 152, 186), FRAME_SIZE)
	bar.position = crop.position
	layer.add_child(bar)
	bar.draw.connect(title)
	game.arts.landed.connect(landed.bind(game))
	for i in 5: await RenderingServer.frame_post_draw
	var count := FRAMES * LABELS.size()
	for i in count:
		if i % FRAMES == 0:
			slot = 1 + floori(float(i) / FRAMES)
			bar.queue_redraw()
		if i % FRAMES == 14: game.cast(slot)
		hold(game)
		game.advance(TICK)
		await RenderingServer.frame_post_draw
		if i % FRAMES == 68:
			print("Skill ", slot, " hp=", game.targets[0].hp, " nails=", game.targets[0].nails, " buff=", game.hero.buff)
		var img := root.get_texture().get_image().get_region(crop)
		var path := output.path_join("fx%03d.jpg" % (i + (count if replay else 0)))
		if not check(img.save_jpg(path, 0.97) == OK, "Ghi khung hình"): break
	check(impacts == [3, 4, 5, 6], "Đủ bốn chiêu")
	check(contacts == [3, 3, 1, 0], "Số mục tiêu trúng đòn theo từng chiêu")
	check(game.hero.buff > 0, "Còn hiệu lực sau khi vòng sáng tan")
	layer.free()
	game.free()
