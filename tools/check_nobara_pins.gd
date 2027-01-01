extends "res://tools/check_nobara_fx.gd"

const Pin := preload("res://characters/nobara/pin_anchor.gd")
const Enemy := Pin.Enemy
const Story := Pin.Story
const Trial := Pin.Trial
const Motion := Pin.Motion

var _sheets := {}
var _samples := 0

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	_avenue()
	_forest_frames()
	_story_frames()
	_named_frames()
	_rigged_bosses()
	_sheets.clear()
	if failures == 0: print("OK: %d embedded nails on painted pixels, both directions, one to three pins" % _samples)
	finish()

func _avenue() -> void:
	var stage := _prepare(1, 350, [Vector2.ZERO, Vector2(157, -118), Vector2(94, 135)])
	var fx := _effects(stage)
	_trial(stage.targets[0].field)
	stage.cast(1)
	for i in 18: _step(stage, fx, TICK)
	for enemy: Enemy in stage.targets:
		check(enemy.nails == (2 if enemy == stage.targets[0] else 1), "Số đinh Loạt đinh")
		var count := enemy.nails
		var hp := enemy.hp
		var left := enemy._nail_left
		for hz in [30, 60, 120]:
			enemy.moving = true
			for i in hz:
				enemy.stride = float(i) / hz
				enemy.position += Vector2(1.5, 0.5)
				enemy.facing = 1 if i * 2 < hz else -1
				enemy.flash = maxf(0, 0.1 - absf(enemy.stride - 0.5))
				enemy.animate(1.0 / hz)
				enemy.draw_frame(enemy.motion.frame, Color.WHITE)
				_check_pins(enemy, enemy.facing, _atlas(enemy).texture)
		check(enemy.nails == count and enemy.hp == hp and enemy._nail_left == left, "Vẽ đinh đổi dữ liệu đánh")
		enemy.tick(left, stage.hero.position.y)
		check(enemy.nails == 0, "Đinh tồn tại quá mười giây")
	stage.free()

func _forest_frames() -> void:
	for kind in [0, 1, 2, 4]:
		var mob := Enemy.new()
		mob.setup(Vector2(1880, 940), kind)
		var idle := mob.kind * 3
		var step := mob.MOTION_START + mob.kind * mob.STRIDE_FRAMES
		var strike := mob.STRIKE_START + mob.kind * 4
		_frames(mob, range(idle, idle + 3) + range(step, step + mob.STRIDE_FRAMES) + range(strike, strike + 4))
		if kind == 2: _frames(mob, range(mob.SLAM_START, mob.STRIKE_START))
		mob.free()

func _story_frames() -> void:
	for row in 4:
		var mob := Story.new()
		mob.setup(Vector2(2230, 640), [6, 5, 8, 7][row])
		var idle := 0 if mob.boss else 3
		var step := mob.STEP_START + 4 * row
		var cast := mob.CAST_START + 4 * row
		_frames(mob, range(idle, idle + 3) + range(step, step + 4) + range(cast, cast + 4))
		if row < 3: _frames(mob, range(mob.PASS_START + row * 2, mob.PASS_START + row * 2 + 2))
		if row == 2: _frames(mob, range(mob.FINGER_START, mob.BOSS_START + 8) + [mob.FINGER_IDLE_FRAME])
		if row == 0: _frames(mob, range(mob.BOSS_START + 8, mob.BOSS_START + 12))
		mob.free()

func _named_frames() -> void:
	for skin in Pin.SKINS:
		var mob := Enemy.new()
		mob.setup(Vector2(800, 1000), 2)
		mob.skin = load("res://characters/enemies/skins/%s.tres" % skin)
		_frames(mob, range(mob.SKIN_START, mob.SKIN_START + mob.SKIN_FRAMES))
		mob.free()

func _trial(field: Enemy.Field) -> void:
	for species in [Trial.Kind.ASH, Trial.Kind.JOGO]:
		var mob := Trial.new()
		mob.setup(Vector2(1160, 220), species, field, Trial.Trial.new())
		var feet := Vector2(0, 3.0 * mob.trial.ART if mob.boss else 0.0)
		for face in [-1, 1]:
			mob.position.x = field.hero.position.x + face * 160.0
			for frame in range(3) + (range(3, 7) if mob.boss else range(7, 11)):
				mob.motion.frame = frame
				mob._draw_frame(frame, feet, Color.WHITE)
				_check_pins(mob, face, mob.SHEET if frame < 3 else mob.STEPS.texture)
		mob.free()

func _rigged_bosses() -> void:
	for id in Enemy.Layers.Skins.SHAPES:
		var mob := Enemy.new()
		mob.setup(Vector2(500, 485), 2)
		mob.skin = load("res://characters/enemies/skins/%s.tres" % id)
		mob.layers = Enemy.Layers.new(id, mob.skin.scale)
		mob.add_child(mob.layers)
		for face in [-1, 1]:
			mob.facing = face
			mob.layers.reset(mob.position, face)
			for phase in [-1.0, 0.7, 1.1, 1.8]:
				mob.layers.sample(-face, phase, true, 240.0)
				var base := Pin.mount(mob)
				var pose := mob.layers.pose
				var body := mob.layers.transform.affine_inverse() * (base.origin - mob.position)
				var near_spine := Geometry2D.get_closest_point_to_segment(body, pose.hips, pose.collar)
				check(near_spine.distance_to(body) < 1 and body.distance_to(pose.collar) > 20, "Đinh che mặt %s" % id)
		mob.free()

func _frames(mob: Enemy, frames: Array) -> void:
	for id: int in frames:
		mob.motion.frame = id
		for face in [-1, 1]:
			mob.flash = 0.065 if face < 0 else 0.0
			mob.facing = face
			mob.draw_frame(id, Color.WHITE)
			_check_pins(mob, face, _atlas(mob).texture)

func _atlas(mob: Enemy) -> Enemy.Atlas:
	var frame := mob.motion.frame
	if mob.skin: return mob.skin
	if mob is Story:
		if frame == Story.FINGER_IDLE_FRAME: return Story.FINGER_IDLE
		if frame >= Story.BOSS_START: return Story.BOSS_CAST
		if frame >= Story.FINGER_START: return Story.FINGER_CAST
		if frame >= Story.CAST_START: return Story.STORY_CAST
		if frame >= Story.PASS_START: return Story.STORY_STRIDE
		if frame >= Story.STEP_START: return Story.STORY_STEPS
		return Story.ATLASES[mob.chapter]
	if frame < mob.MOTION_START: return mob.POSE_ATLAS
	if frame >= mob.STRIKE_START: return mob.STRIKE_ATLAS
	var source: int
	if frame >= mob.SLAM_START: source = mob.SLAM_ORDER[frame - mob.SLAM_START]
	else: source = mob.STEP_ORDER[mob.kind][(frame - mob.MOTION_START) % mob.STRIDE_FRAMES]
	return mob.MOTION_ATLAS if source % 2 == 0 else mob.STEP_ATLAS

func _check_pins(mob, face: int, sheet: Texture2D) -> void:
	if not _sheets.has(sheet):
		var image := sheet.get_image()
		if image.is_compressed(): image.decompress()
		_sheets[sheet] = image
	var base := Pin.mount(mob)
	var motion: Motion = mob.motion
	for count in range(1, Target.MAX_NAILS + 1):
		var last := Vector2.INF
		for i in count:
			var pin := Pin.pin(base, i, count)
			var cap := pin * Vector2(0, -30)
			check(cap.distance_to(last) > 20.0, "Hai mũ đinh che nhau")
			last = cap
			var local: Vector2 = (pin.origin - mob.position) * Vector2(face, 1) - motion.offset + Vector2.DOWN * motion._jump
			check(_painted(motion, local, _sheets[sheet]), "%s khung %d, hướng %d, đinh %d/%d" %
				[sheet.resource_path, motion.frame, face, i + 1, count])
			_samples += 1

# Invert the actual rendered triangle. Sampling the hand-picked UV alone would miss
# errors in the projection, scale, jump, facing, or lateral spread of several nails.
func _painted(motion: Motion, point: Vector2, image: Image) -> bool:
	var mesh := motion._points
	var uvs := motion._uvs
	var indices := motion._triangles
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		var tri := Transform2D(mesh[b] - mesh[a], mesh[c] - mesh[a], mesh[a])
		if is_zero_approx(tri.determinant()): continue
		var weights := tri.affine_inverse() * point
		if weights.x < 0 or weights.y < 0 or weights.x + weights.y > 1: continue
		var uv := uvs[a] + (uvs[b] - uvs[a]) * weights.x + (uvs[c] - uvs[a]) * weights.y
		return image.get_pixelv(Vector2i(uv * Vector2(image.get_size()))).a >= 0.65
	return false
