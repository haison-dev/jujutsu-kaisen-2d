extends SceneTree

# Nobara throws while she runs: pace, path, aim, combo and every way a run can be cut short.
# godot --headless --script res://tools/check_kiting.gd
# Add -- --hz=30 (or 60, 120) to run one rate.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Classes := HuntSave.Progress.Classes
const Tutorial := HuntSave.Progress.Tutorial
const Target := preload("res://world/combat/combat_target.gd")
const Movement := preload("res://world/movement/campus_movement.gd")
const FARM := 28
const HUGE := 1 << 30
const KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]

var test_dir := "user://kiting_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false
var tick := 1.0 / 60.0
var hz := 60
var _serial := 0
var thrown: Array[int] = []
var landed: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

# A script error aborts run() without quitting. Report it instead of hanging.
func _process(_delta: float) -> bool:
	if started and not finished:
		check(false, "Kiểm thử dừng giữa chừng do lỗi script")
		finish()
	return false

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_kiting %d Hz: %s" % [hz, note])

func finish() -> void:
	finished = true
	for file in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file)
	DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: kiting")
	quit(int(failures > 0))

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var rates: Array[int] = [30, 60, 120]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--hz="): rates = [int(argument.trim_prefix("--hz="))]
	for rate in rates:
		hz = rate
		tick = 1.0 / rate
		check_pace()
		check_timing()
		check_leaving()
		check_taps()
		check_mouse()
		check_turns()
		check_far()
		check_choice()
		check_loss()
		check_panel()
		check_fall()
		check_gate()
		check_skills()
		check_auto()
		check_panda()
		print("OK: %d Hz" % rate if failures == 0 else "Có lỗi ở %d Hz" % rate)
	finish()

# Curses that stand still, given as offsets from the fighter, who starts mid-yard.
func arena(offsets: Array, class_id := Classes.NOBARA) -> CampusGame:
	_serial += 1
	for key: Key in KEYS: hold(key, false)
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = test_dir + "/save_%d.cfg" % _serial
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.level = 60
	progress.tutorial.progress = Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	for id: String in progress.lessons.book: progress.lessons.levels[id] = 5
	stage.sync_equipment_stats()
	stage.life = stage.max_life
	stage.energy = progress.max_energy
	stage.map_index = FARM
	stage.load_ground()
	stage.safe_time = INF
	stage.hero.position = stage.yard.get_center()
	var chosen: Array = stage.targets.filter(func(target: Target) -> bool: return target.hp > 0 and not target.boss).slice(0, offsets.size())
	for i in chosen.size():
		chosen[i].max_hp = HUGE
		chosen[i].hp = HUGE
		chosen[i].home = stage.hero.position + offsets[i]
		chosen[i].position = chosen[i].home
	stage.targets = chosen
	stage.movement.ground.bodies = []
	thrown.clear()
	landed.clear()
	stage.arts.started.connect(func(action: int) -> void: thrown.append(action))
	stage.arts.landed.connect(func(action: int) -> void: landed.append(action))
	return stage

func hold(key: Key, down := true) -> void:
	if Input.is_key_pressed(key) == down: return
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

# A key press as the game receives it: the event first, then the held state.
func tap(stage: CampusGame, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	stage._unhandled_input(event)

func step(stage: CampusGame, frozen := true) -> void:
	stage.advance(tick)
	if not frozen: return
	for target: Target in stage.targets: target.position = target.home

func run_for(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / tick): step(stage)

func ground(stage: CampusGame, from: Vector2, to: Vector2) -> float:
	return ((to - from) / stage.PROJECT).length()

# Holding Space on the run: full speed, full rate, an unbroken combo and a body that keeps its aim.
func check_pace() -> void:
	var stage := arena([Vector2(0, -260)])
	var pace: float = Movement.SPEED + stage.move_bonus()
	hold(KEY_SPACE)
	var from := stage.hero.position
	var total := 0.0
	var still := 0
	var stray := 0
	for leg in 6:
		hold(KEY_D, leg % 2 == 0)
		hold(KEY_A, leg % 2 == 1)
		for i in roundi(0.5 / tick):
			var before: Vector2 = stage.hero.position
			step(stage)
			var moved := ground(stage, before, stage.hero.position)
			total += moved
			if moved < pace * tick * 0.99: still += 1
			var side: float = stage.targets[0].position.x - stage.hero.position.x
			if absf(side) > pace * tick * 2.0 and stage.arts.facing != signf(side): stray += 1
	check(still == 0 and absf(total - pace * 3.0) < 2.0, "Tốc độ chạy giữ nguyên khi ném: %s, %d khung chậm" % [total, still])
	check(ground(stage, from, stage.hero.position) < 2.0, "Chạy qua lại về đúng chỗ")
	check(stray == 0, "Thân luôn quay về mục tiêu: lệch %d khung" % stray)
	var speed: float = stage.progress.stat("attack_speed")
	var expected := 0.0
	var time := 0.0
	while time < 3.0:
		time += ceilf(stage.arts.moves[int(expected) % 3].time / speed / tick - 0.001) * tick
		expected += 1.0
	check(absf(thrown.size() - expected) <= 1.0, "Nhịp ném theo tốc đánh: %d, cần %d" % [thrown.size(), expected])
	for i in thrown.size(): check(thrown[i] == i % 3, "Giữ nhịp combo: %s" % [thrown])
	check(landed.size() >= thrown.size() - 1 and stage.targets[0].hp < HUGE, "Mỗi phát đều trúng")
	hold(KEY_SPACE, false)
	run_for(stage, 0.6)
	var count := thrown.size()
	run_for(stage, 1.0)
	check(thrown.size() == count, "Nhả Space thì ngừng ném")
	stage.free()

# The nail leaves and lands at the same moments as when standing.
func check_timing() -> void:
	var marks: Array = []
	for running: bool in [false, true]:
		var stage := arena([Vector2(-250, -150)])
		stage.auto_combat.select_target(0, stage.targets, true)
		var times: Array[float] = []
		var clock := [0.0]
		stage.arts.released.connect(func(_action: int) -> void: times.append(clock[0]))
		stage.arts.landed.connect(func(_action: int) -> void: times.append(clock[0]))
		hold(KEY_A, running)
		hold(KEY_SPACE)
		for i in roundi(1.4 / tick):
			step(stage)
			clock[0] += tick
		marks.append(times)
		stage.free()
	check(marks[0] == marks[1] and marks[0].size() >= 6, "Thời điểm phóng và trúng như khi đứng: %s / %s" % marks)

# Running out of reach ends the throws, not the run. The last nail still lands.
func check_leaving() -> void:
	var stage := arena([Vector2(300, -200)])
	stage.auto_combat.select_target(0, stage.targets, true)
	hold(KEY_A)
	hold(KEY_SPACE)
	var from := stage.hero.position
	var late := 0
	for i in roundi(1.4 / tick):
		var reachable := ground(stage, stage.hero.position, stage.targets[0].position) <= stage.arts.reach[0]
		var count := thrown.size()
		step(stage)
		if thrown.size() > count and not reachable: late += 1
	check(late == 0 and thrown.size() >= 1 and landed == thrown, "Ra ngoài tầm thì ngừng ném: %s / %s" % [thrown, landed])
	check(absf(ground(stage, from, stage.hero.position) - (Movement.SPEED + stage.move_bonus()) * 1.4) < Movement.SPEED * tick and stage.strike.pending < 0, "Ra ngoài tầm vẫn chạy đều")
	stage.free()

# Tapping quickly keeps the rate of holding. One tap throws once. Slow taps never flip the body.
func check_taps() -> void:
	var stage := arena([Vector2(0, -250)])
	hold(KEY_D)
	var gaps := 0
	for i in roundi(1.0 / tick):
		if i % maxi(1, roundi(0.12 / tick)) == 0: tap(stage, KEY_SPACE)
		step(stage)
		if not stage.arts.action >= 0: gaps += 1
	check(gaps <= thrown.size(), "Bấm nhanh không hở nhịp: %d khung trống, %d phát" % [gaps, thrown.size()])
	stage.free()
	stage = arena([Vector2(-150, -200)])
	hold(KEY_D)
	tap(stage, KEY_SPACE)
	run_for(stage, 0.8)
	check(thrown == [0], "Bấm một lần ném một phát: %s" % [thrown])
	check(stage.arts.facing == 1.0, "Ném xong thì quay theo hướng chạy")
	stage.free()
	stage = arena([Vector2(-150, -200)])
	hold(KEY_D)
	var beat: float = stage.arts.moves[0].time / stage.progress.stat("attack_speed") + 0.06
	var flips := 0
	for i in roundi(beat * 2.0 / tick):
		if i % roundi(beat / tick) == 0: tap(stage, KEY_SPACE)
		step(stage)
		if stage.arts.facing > 0.0: flips += 1
	check(thrown.size() == 2 and flips == 0, "Bấm chậm không làm thân lật: %d khung" % flips)
	stage.free()

# The clicked path survives and takes no longer.
func check_mouse() -> void:
	var arrivals: Array[int] = []
	for shooting: bool in [false, true]:
		var stage := arena([Vector2(200, -250)])
		var goal := stage.constrain(stage.hero.position + Vector2(620, 60))
		stage.destination = goal
		hold(KEY_SPACE, shooting)
		var ticks := 0
		while stage.destination.is_finite() and ticks < 600:
			step(stage)
			ticks += 1
			if stage.destination.is_finite() and stage.destination != goal: check(false, "Đường đi bị đổi")
		arrivals.append(ticks)
		check(stage.hero.position.is_equal_approx(goal), "Tới đúng chỗ đã bấm")
		check(shooting == (thrown.size() >= 2), "Ném trên đường đi: %s" % [thrown])
		stage.free()
	check(arrivals[0] == arrivals[1], "Ném không làm chậm đường đi: %s" % [arrivals])
	# A key press during a throw replaces the clicked path for good.
	var stage := arena([Vector2(0, -250)])
	stage.destination = stage.hero.position + Vector2(600, 0)
	tap(stage, KEY_SPACE)
	run_for(stage, 0.1)
	hold(KEY_A)
	run_for(stage, 0.1)
	hold(KEY_A, false)
	var at := stage.hero.position
	run_for(stage, 0.5)
	check(not stage.destination.is_finite() and stage.hero.position == at, "Phím di chuyển thay đường đã bấm")
	stage.free()

# A new direction works at once, even in the middle of a throw, and an empty moment starts no chase.
func check_turns() -> void:
	var stage := arena([Vector2(-900, 0)])
	stage.auto_combat.select_target(0, stage.targets, true)
	hold(KEY_SPACE)
	for i in 12:
		var key: Key = [KEY_D, KEY_S, KEY_A, KEY_W][i % 4]
		var way: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][i % 4]
		hold(key)
		var before: Vector2 = stage.hero.position
		step(stage)
		check(before.direction_to(stage.hero.position).dot(way) > 0.99, "Đổi hướng có tác dụng ngay")
		run_for(stage, 0.1)
		hold(key, false)
		before = stage.hero.position
		if i % 2: tap(stage, KEY_SPACE)
		run_for(stage, 0.1)
		check(stage.hero.position == before and stage.strike.pending < 0, "Hở phím thì đứng yên, không lao vào mục tiêu")
	stage.free()

# Nobody in reach: keep running. Stopping with Space still held waits for a new press.
func check_far() -> void:
	var stage := arena([Vector2(-800, 0)])
	stage.auto_combat.select_target(0, stage.targets, true)
	hold(KEY_D)
	hold(KEY_SPACE)
	tap(stage, KEY_SPACE)
	run_for(stage, 0.4)
	check(thrown.is_empty() and stage.strike.pending < 0 and stage.selected_target == 0, "Ngoài tầm thì chạy tiếp")
	hold(KEY_D, false)
	var at := stage.hero.position
	run_for(stage, 1.0)
	check(stage.hero.position == at, "Dừng chạy mà còn giữ Space thì không tự lao vào")
	hold(KEY_SPACE, false)
	run_for(stage, 0.1)
	hold(KEY_SPACE)
	tap(stage, KEY_SPACE)
	step(stage)
	check(stage.strike.pending == 0, "Đứng yên bấm lại thì đi tới mục tiêu như cũ")
	hold(KEY_SPACE, false)
	hold(KEY_A)
	step(stage)
	check(stage.strike.pending < 0 and not stage.destination.is_finite(), "Bấm phím di chuyển thì thôi đi tới")
	stage.free()

# The selected target comes first. Out of reach, the nearest one is hit and the choice stays.
func check_choice() -> void:
	var stage := arena([Vector2(120, -60), Vector2(400, -60), Vector2(2000, 0)])
	hold(KEY_S)
	stage.auto_combat.select_target(1, stage.targets, true)
	tap(stage, KEY_SPACE)
	step(stage)
	check(stage.arts.aim == stage.targets[1].position, "Ưu tiên mục tiêu đã chọn")
	run_for(stage, 0.5)
	stage.auto_combat.select_target(2, stage.targets, true)
	tap(stage, KEY_SPACE)
	step(stage)
	check(stage.arts.action >= 0 and stage.arts.aim != stage.targets[2].position and stage.selected_target == 2, "Mục tiêu chọn ở xa thì ném con trong tầm")
	stage.free()
	stage = arena([Vector2(200, -100), Vector2(-200, -100)])
	hold(KEY_SPACE)
	var switches := 0
	var last := Vector2.INF
	for i in 20:
		hold(KEY_D, i % 2 == 0)
		hold(KEY_A, i % 2 == 1)
		for j in roundi(0.1 / tick):
			step(stage)
			if stage.arts.action < 0: continue
			if last != stage.arts.aim: switches += 1
			last = stage.arts.aim
	check(switches == 1, "Hai con gần bằng nhau thì không đổi qua lại: %d lần" % switches)
	check(is_equal_approx(stage.arts.shot_direction.length(), 1.0) and stage.arts.shot_direction.dot(stage.hero.position.direction_to(last)) > 0.99, "Hướng bắn")
	stage.free()

func check_loss() -> void:
	var stage := arena([Vector2(100, -150), Vector2(300, -150)])
	hold(KEY_A)
	hold(KEY_SPACE)
	step(stage)
	stage.targets[0].hp = 0
	run_for(stage, 0.4)
	check(stage.targets[1].hp < HUGE, "Mục tiêu mất giữa phát thì chuyển sang con còn sống")
	stage.targets[1].hp = 0
	var before: Vector2 = stage.hero.position
	run_for(stage, 0.5)
	var count := thrown.size()
	run_for(stage, 0.5)
	check(thrown.size() == count and not stage.acting and stage.hero.position.x < before.x - 300.0, "Hết mục tiêu thì chạy tiếp, không ném")
	stage.free()
	# A victim lost during the wind-up is only replaced by someone in reach.
	for running: bool in [false, true]:
		for distance: float in [510.0, 540.0]:
			stage = arena([Vector2(0, -150), Vector2(distance, 0)])
			stage.auto_combat.select_target(0, stage.targets, true)
			hold(KEY_W, running)
			tap(stage, KEY_SPACE)
			step(stage)
			check(stage.arts.action == 0, "Ném vào con đã chọn")
			stage.targets[0].hp = 0
			# Keep the gap exact while her feet move.
			for i in roundi(0.4 / tick):
				stage.targets[1].position = stage.hero.position + Vector2(distance, 0)
				stage.advance(tick)
			check((stage.targets[1].hp < HUGE) == (distance < 520.0), "Đổi mục tiêu giữa phát ở cự ly %d, %s" % [distance, "chạy" if running else "đứng"])
			stage.free()

func check_panel() -> void:
	var stage := arena([Vector2(0, -250)])
	hold(KEY_D)
	hold(KEY_SPACE)
	run_for(stage, 0.1)
	tap(stage, KEY_SPACE)
	stage.hud.bag.toggle()
	check(stage.hud.has_browsing_panel(), "Mở túi")
	step(stage)
	var at := stage.hero.position
	var count := thrown.size()
	run_for(stage, 1.0)
	check(stage.hero.position == at and thrown.size() == count and not stage.acting, "Mở bảng thì ngừng chạy và ngừng ném")
	stage.hud.bag.toggle()
	run_for(stage, 0.2)
	check(stage.hero.position != at and thrown.size() > count, "Đóng bảng thì chạy và ném tiếp")
	stage.free()

func check_fall() -> void:
	var stage := arena([Vector2(0, -250)])
	hold(KEY_D)
	hold(KEY_SPACE)
	run_for(stage, 0.1)
	tap(stage, KEY_SPACE)
	for i in 200:
		if stage.revival.waiting: break
		stage.hurt = 0.0
		stage.life = 1
		stage.combat.shield = 0
		stage.receive_damage(5000, stage.targets[0].position, false, stage.level, 0.0, stage.targets[0])
	var at := stage.hero.position
	var count := thrown.size()
	run_for(stage, 0.5)
	check(stage.revival.waiting and not stage.acting and not stage.arts.is_pressed(), "Gục thì ngắt phát ném")
	check(stage.hero.position == at and thrown.size() == count, "Đang gục thì không chạy, không ném")
	stage.free()

# Running through a gate while throwing, with the route given by the map.
func check_gate() -> void:
	var stage := arena([Vector2(0, -250)])
	var exit = stage.zone.gates[0]
	for gate in stage.zone.gates:
		if not stage.zone_locked(gate.destination): exit = gate
	stage.hero.position = exit.at.lerp(stage.yard.get_center(), 0.3)
	stage.targets[0].home = stage.hero.position + Vector2(60, -100)
	stage.targets[0].position = stage.targets[0].home
	stage.walk_to_zone(exit.destination)
	check(stage.route_target == exit.destination, "Có đường tới cổng")
	hold(KEY_SPACE)
	tap(stage, KEY_SPACE)
	run_for(stage, 0.2)
	check(stage.route_target == exit.destination and thrown.size() >= 1, "Ném không hủy đường tới cổng")
	var time := 0.0
	while stage.map_index == FARM and time < 12.0:
		stage.advance(tick)
		time += tick
	check(stage.map_index == exit.destination, "Qua được cổng")
	check(not stage.acting and not stage.arts.is_pressed(), "Qua cổng thì phát ném kết thúc")
	hold(KEY_SPACE, false)
	for i in roundi(1.0 / tick): stage.advance(tick)
	check(not stage.revival.waiting, "Sang khu mới vẫn chạy")
	stage.free()

# The skills still plant her feet and still drop the path.
func check_skills() -> void:
	for slot in [1, 2, 3, 4]:
		var stage := arena([Vector2(200, -150)])
		stage.destination = stage.hero.position + Vector2(-600, 0)
		hold(KEY_SPACE)
		run_for(stage, 0.1)
		stage.cast(slot)
		check(stage.queued_skill == slot, "Chiêu %d chờ hết phát ném" % slot)
		for i in roundi(1.0 / tick):
			if stage.arts.action == slot + 2: break
			step(stage)
		check(stage.arts.action == slot + 2 and not stage.destination.is_finite(), "Chiêu %d được dùng và dừng đường đi" % slot)
		hold(KEY_A)
		var at := stage.hero.position
		run_for(stage, 0.2)
		check(stage.hero.position == at, "Chiêu %d vẫn đứng ném" % slot)
		stage.free()

func check_auto() -> void:
	var stage := arena([Vector2(300, -100)])
	stage.toggle_auto()
	var slid := 0
	var returns := 0
	var astray := 0
	for i in roundi(3.0 / tick):
		var before: Vector2 = stage.hero.position
		var throwing: bool = stage.arts.action >= 0
		var hammering: bool = stage.arts.action == stage.arts.FLASH
		step(stage)
		# The hammer is the one skill that runs up to its target and back.
		var dashing: bool = stage.arts.action == stage.arts.FLASH and stage.arts.elapsed > stage.arts.FLASH_FROM
		if throwing and stage.arts.action >= 0 and stage.hero.position != before and not dashing: slid += 1
		if hammering and stage.arts.action != stage.arts.FLASH:
			returns += 1
			if not stage.hero.position.is_equal_approx(stage.arts.leap_from): astray += 1
	check(stage.auto_enabled and thrown.size() > 3 and slid == 0, "Auto vẫn đứng ném")
	check(returns > 0 and astray == 0, "Hắc Thiểm · Búa xong thì Nobara về đúng chỗ cũ: %d lần, %d lần lệch" % [returns, astray])
	hold(KEY_SPACE)
	step(stage)
	check(not stage.auto_enabled, "Space tắt Auto như cũ")
	stage.free()

# The other classes keep their feet planted.
func check_panda() -> void:
	var stage := arena([Vector2(120, 0)], Classes.PANDA)
	stage.destination = stage.hero.position + Vector2(-500, 0)
	hold(KEY_SPACE)
	step(stage)
	check(stage.arts.action == 0 and not stage.destination.is_finite() and not stage.arts.kites, "Panda vẫn dừng lại để đánh")
	hold(KEY_A)
	var at := stage.hero.position
	run_for(stage, 0.1)
	check(stage.hero.position == at, "Panda không chạy khi đang đánh")
	stage.free()
