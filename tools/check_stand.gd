extends SceneTree
# Exercise the live standing rigs without opening a scene, a save or the combat controller.
# Load the hero first, as in the game, so class atlases are typed before preview construction.
const Hero := preload("res://characters/yuji/yuji.gd")
const Preview := preload("res://world/ui/character_preview.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Stand := preload("res://characters/figure/stand.gd")
const Runner := preload("res://characters/figure/runner_pieces.gd")
const HEROES := ["yuji", "megumi", "nobara", "panda"]
const CLASSES := [Preview.Classes.YUJI, Preview.Classes.MEGUMI, Preview.Classes.NOBARA, Preview.Classes.PANDA]
const HIP_TRAVEL := [5.4, 5.1, 4.5, 5.2]
var failures := 0

func _initialize() -> void:
	# Wait for the rig hierarchy to propagate both facing transforms to its children.
	_run.call_deferred()

func _run() -> void:
	var atlas := Stand.parts
	var error := atlas.validation_error(atlas.boxes.keys())
	_check(error.is_empty() and atlas.boxes.size() == 33, "stand atlas: " + error)
	for i in HEROES.size():
		var actor := Preview.create(CLASSES[i], 1.0)
		root.add_child(actor)
		var fighter: Node2D = actor.fighter if actor is Preview.Megumi else actor
		if not fighter.parts is Stand.Atlas:
			_check(false, HEROES[i] + " missing class atlas")
			actor.free()
			continue
		Preview.idle(actor, 0.0)
		_check(fighter.look == "stand", HEROES[i] + " starts in the wrong set")
		var skin: Runner = fighter._sets.stand
		var count := 9 if CLASSES[i] == Preview.Classes.NOBARA else 8
		_check(skin.parts.size() == count and skin.atlas == atlas, HEROES[i] + " wrong layers")
		var initial := actor.transform
		for face: int in [-1, 1]:
			actor.transform = Transform2D(initial.x * face, initial.y, initial.origin)
			for hz: int in [30, 60, 120]:
				fighter.rest(0.0)
				_cycle(actor, fighter, skin, i, hz)
				_transitions(fighter, i, hz, face)
		_check_widths(fighter, HEROES[i])
		actor.free()
	_cast_kick()
	_check_idle_art()
	if failures == 0: print("OK: stand, foot lock, knee paths, run, attacks and return at 30/60/120 Hz in both directions")
	quit(int(failures != 0))

func _check(valid: bool, reason: String) -> void:
	if valid: return
	failures += 1
	push_error(reason)

func _check_idle_art() -> void:
	var fighter := Preview.Yuji.new()
	root.add_child(fighter)
	var skin: Preview.Yuji.Standing = fighter._sets.stand
	var art := skin.painting
	_check(art.texture == preload("res://characters/yuji/idle.png") and art.flip_h, "Yuji idle picture or facing")
	for face: int in [-1, 1]:
		fighter.transform = Transform2D(Vector2.RIGHT * face, Vector2.DOWN, Vector2.ZERO)
		for hz: int in [30, 60, 120]:
			fighter.rest(0.0)
			for tick in ceili(Stand.CYCLE * hz):
				fighter.idle(float(tick) / hz)
				var ground := art.to_global(art.offset + Vector2(529, 1500))
				var height := absf(art.global_transform.y.y) * 1407.0
				_check(art.is_visible_in_tree() and ground.length() < 0.01 and absf(height - 223.0) < 1.0, "Yuji idle anchor or height")
			fighter.run(1.0, Vector2.RIGHT)
			_check(not art.is_visible_in_tree(), "Yuji idle covers first stride")
			fighter.rest(0.0)
			fighter.attack(Hero.KICK, Hero.TIMES[Hero.KICK], Hero.BEATS[Hero.KICK][0])
			fighter.strike(0.0)
			_check(art.is_visible_in_tree(), "Yuji kick lost entry frame")
			fighter.strike(1.0 / hz)
			_check(not art.is_visible_in_tree() and skin.parts.torso.is_visible_in_tree(), "Yuji idle covers kick")
	fighter.rest(0.0)
	preload("res://characters/yuji/hand_seal.gd").apply(fighter, 0.5, 0.0)
	_check(not art.visible, "Yuji idle covers seal")
	fighter.rest(0.0)
	for outfit: String in ["outfit_training", "outfit_gojo", "outfit_sukuna", ""]:
		Preview.outfit(fighter, outfit)
		_check(art.visible == outfit.is_empty(), "Yuji idle outfit " + outfit)
		for piece: MeshInstance2D in skin.parts.values():
			_check(piece.visible != art.visible, "Yuji idle layer overlap")
	fighter.free()

# Every runner borrows Yuji's joints. Only the selected costumes should widen.
func _check_widths(fighter: Node2D, who: String) -> void:
	for id: String in fighter._sets:
		var skin: Pieces = fighter._sets[id]
		var torso: float = skin.parts.torso.material.get_shader_parameter("girth")
		if who in ["yuji", "megumi"]:
			_check(torso > 1.0 and torso < 1.1, who + " missing or repeated width adjustment in " + id)
		else:
			_check(is_equal_approx(torso, 1.0), who + " inherited a wider torso in " + id)
	if who == "yuji":
		var sleeve: ShaderMaterial = fighter._sets.stand.parts.arm0.material
		_check(sleeve.get_shader_parameter("girth") > 1.25, "Yuji thin lead sleeve at rest")
		var guard: ShaderMaterial = fighter._sets.kick.parts.arm0.material
		_check(guard.get_shader_parameter("girth") >= 1.05, "Yuji thin sleeve guarding the chin")

func _cycle(actor: Node2D, fighter: Node2D, skin: Runner, i: int, hz: int) -> void:
	Preview.idle(actor, 0.0)
	var start: Vector2 = fighter.pose.hips
	var feet := skin.feet.duplicate()
	var hands := [skin.fist(fighter.pose, 0), skin.fist(fighter.pose, 1)]
	var min_x := Vector2(INF, INF)
	var max_x := Vector2(-INF, -INF)
	var peak := 0.0
	var last := 0.0
	var rises := 0
	var drift := 0.0
	var unit := Preview.Fighter.UNIT * (Stand.PANDA_SCALE if CLASSES[i] == Preview.Classes.PANDA else 1.0)
	var direction := signf(actor.transform.x.x)
	var gap := skin.to_global(skin.feet[0]) - skin.to_global(skin.feet[1])
	_check(signf(gap.x) == direction, HEROES[i] + " facing did not flip")
	var cycle := Stand.CYCLE
	# End on the loop boundary even when it falls between two frames.
	for tick in range(1, ceili(hz * cycle) + 1):
		Preview.idle(actor, minf(float(tick) / hz, cycle))
		var lift: float = start.y - fighter.pose.hips.y
		peak = maxf(lift, peak)
		var mid: float = HIP_TRAVEL[i] * 0.5
		if last < mid and lift >= mid: rises += 1
		last = lift
		for leg in 2:
			drift = maxf(drift, feet[leg].distance_to(skin.feet[leg]))
			var joint: Vector2 = skin.parts["leg" + str(leg)].material.get_shader_parameter("at")
			var x: float = (joint.x - fighter.pose.ankle[leg].x) * direction * unit
			min_x[leg] = minf(min_x[leg], x)
			max_x[leg] = maxf(max_x[leg], x)
	var label := "%s %d Hz facing %d" % [HEROES[i], hz, int(direction)]
	_check(rises == 2 and absf(peak - HIP_TRAVEL[i]) < 0.04, label + " wrong bob amplitude or beat")
	_check(fighter.pose.hips.distance_to(start) < 0.001, label + " hip loop")
	_check(drift < 0.001 and skin.short < 0.001, label + " feet moved")
	var reach := max_x - min_x
	_check(reach.x > 0.8 and reach.x < 1.11 and reach.y < 0.14, label + " knee swing " + str(reach))
	for arm in 2:
		_check(hands[arm].distance_to(skin.fist(fighter.pose, arm)) < 0.001, label + " hand loop")

func _points(fighter: Node2D) -> PackedVector2Array:
	var skin: Pieces = fighter._sets[fighter.look]
	var points := PackedVector2Array([skin.to_global(Pieces.head_at(skin.set_data, fighter.pose)), skin.to_global(fighter.pose.hips)])
	for side in 2:
		points.append(skin.to_global(skin.fist(fighter.pose, side)))
		points.append(skin.to_global(skin.feet[side]))
	return points

func _same(fighter: Node2D, start: PackedVector2Array, label: String) -> void:
	var end := _points(fighter)
	for j in start.size():
		_check(start[j].distance_to(end[j]) < 0.001, label + " joint " + str(j))

func _frame(fighter: Node2D, label: String) -> void:
	for id: String in fighter._sets:
		_check(fighter._sets[id].visible == (fighter.look == id), label + " wrong set " + id)
	for point in _points(fighter): _check(point.is_finite(), label + " invalid pose")

func _transitions(fighter: Node2D, i: int, hz: int, face: int) -> void:
	var label := "%s %d Hz facing %d" % [HEROES[i], hz, face]
	var dt := 1.0 / hz
	fighter.idle(0.1875)
	for tick in ceili(0.4 * hz):
		fighter.run(500.0 * dt, Vector2.RIGHT)
		_frame(fighter, label)
	_check(fighter.look == "run" and fighter.run_weight == 1.0, label + " run")
	for tick in ceili(0.16 * hz):
		fighter.idle(0.1875 + (tick + 1) * dt, dt)
		_frame(fighter, label)
	_check(fighter.look == "stand" and fighter.run_weight == 0.0, label + " settle")
	var count: int = Hero.TIMES.size() if fighter is Preview.Yuji else fighter.moves.actions.size()
	for action in count:
		# Test the same entry key when the attack starts at rest or mid-stride.
		for running in [false, true]:
			fighter.rest(0.0)
			fighter.idle(0.093 * (action + 1))
			if running: fighter.run(83.0, Vector2.RIGHT)
			_attack(fighter, action, hz, label + " action %d from %s" % [action, fighter.look])

func _attack(fighter: Node2D, action: int, hz: int, label: String) -> void:
	var start := _points(fighter)
	var look: String = fighter.look
	var duration: float
	if fighter is Preview.Yuji:
		duration = Hero.TIMES[action]
		var hit := Hero.CUT_IMPACT if action == 3 else duration * 0.4
		if action == Hero.KICK: hit = Hero.BEATS[action][0]
		fighter.attack(action, duration, hit)
	else:
		duration = fighter.moves.actions[action].time
		fighter.attack(action)
	fighter.strike(0.0)
	_check(fighter.look == look and is_equal_approx(fighter._keys.back()[0], duration), label + " entry or duration")
	_same(fighter, start, label + " entry")
	var changed := false
	var standing_kick := fighter is Preview.Yuji and action == Hero.KICK
	if standing_kick:
		fighter.strike(Hero.BEATS[action][0])
		changed = _standing_kick(fighter)
	for tick in range(1, ceili(duration * hz) + 1):
		fighter.strike(minf(duration, float(tick) / hz))
		_frame(fighter, label)
		if not standing_kick and fighter.look not in ["stand", "run", "guard"]: changed = true
	_check(changed and fighter.look == "stand", label + " action or return")
	var finish := _points(fighter)
	fighter.rest(duration)
	_same(fighter, finish, label + " return")

# Casting a slot can select a different move than attacking with the rig directly.
func _cast_kick() -> void:
	var hero := Hero.new()
	root.add_child(hero)
	for face: int in [-1, 1]:
		hero.transform = Transform2D(Vector2.RIGHT * face, Vector2.DOWN, Vector2.ZERO)
		var label := "Yuji slot 5 facing %d" % face
		var start := _points(hero.rig)
		hero.cast(5)
		_check(hero.action == Hero.KICK and hero.rig.action == Hero.KICK, label + " wrong move")
		_check(is_equal_approx(hero.impact_time(), 0.24) and is_equal_approx(hero.rig._keys.back()[0], 0.60), label + " timing")
		_kick_path(hero, face, label)
		_check(hero.action == -1 and hero.rig.action == -1 and hero.rig.look == "stand", label + " recovery")
		_same(hero.rig, start, label + " return")
	hero.free()

# Sample every 10 ms so both ends of the 0.24–0.28 s extension are included.
# Use the projected joints sent to the shader, including the mirrored facing.
func _kick_path(hero: Hero, face: int, label: String) -> void:
	var support := hero.rig.foot(0)
	var chamber := 0.0
	var recoil := 0.0
	for tick in range(1, 61):
		var time := tick / 100.0
		hero.pose(time - hero.elapsed, 0.0, false)
		var frame := "%s at %.2fs" % [label, time]
		var skin: Pieces = hero.rig._sets[hero.rig.look]
		var leg: ShaderMaterial = skin.parts.leg1.material
		var shoe: ShaderMaterial = skin.parts.shoe1.material
		_check(hero.rig.look == ("kick" if tick >= 9 and tick <= 47 else "stand"), frame + " wrong painting")
		_check(hero.rig.foot(0).distance_to(support) < 0.001, frame + " support foot slipped")
		var hip := skin.to_global(leg.get_shader_parameter("root_at"))
		var knee := skin.to_global(leg.get_shader_parameter("at"))
		var ankle := skin.to_global(shoe.get_shader_parameter("at"))
		var shin := ankle - knee
		var bend := rad_to_deg((knee - hip).angle_to(shin)) * face
		# In the front view this knee projects onto the hip-ankle line.
		if hero.rig.look == "stand":
			_check(absf(bend) < 0.001, frame + " knee off axis %.5f degrees" % bend)
		else:
			_check(bend >= 0.0, frame + " reversed knee %.2f degrees" % bend)
		if tick == 16:
			_check(knee.y < hip.y and ankle.y > knee.y and bend > 100.0, frame + " low chamber")
		if time < 0.24:
			chamber = maxf(chamber, bend)
		elif time > 0.28:
			recoil = maxf(recoil, bend)
		else:
			_check(_standing_kick(hero.rig) and (hero.rig.foot(1).x - support.x) * face > 80.0, frame + " impact")
			var rise := rad_to_deg(atan2(hip.y - ankle.y, absf(ankle.x - hip.x)))
			_check(absf(rise - 18.4) < 2.0, frame + " kick angle %.2f degrees" % rise)
			_check(absf(bend - 11.2) < 2.0, frame + " knee flexion %.2f degrees" % bend)
			var turn: Vector2 = shoe.get_shader_parameter("turn")
			var sole := skin.global_transform.basis_xform(Vector2.from_angle(turn.x + skin.set_data.sole[1]))
			var pitch := rad_to_deg(shin.angle_to(sole)) * face
			_check(pitch >= -100.0 and pitch <= -60.0, frame + " sole relative to shin %.2f degrees" % pitch)
	_check(chamber > 45.0 and recoil > 45.0, label + " missing knee lift or recoil")

# The near leg extends in profile. The far hand guards the chin and the near fist stays at the hip.
func _standing_kick(fighter: Node2D) -> bool:
	if fighter.look != "kick": return false
	var pose: Stand.Body = fighter.pose
	var skin: Pieces = fighter._sets.kick
	var forward := pose.ankle[1] - pose.hip[1]
	if forward.x < 430.0 or forward.y >= 0.0 or absf(pose.lean + 0.49) > 0.05: return false
	if absf(skin.feet[0].y) > 0.01: return false
	var guard := skin.fist(pose, 0)
	var rear := skin.fist(pose, 1)
	if guard.distance_to(Pieces.head_at(skin.set_data, pose) + Vector2(147, -10)) > 30.0: return false
	if rear.distance_to(pose.hips + Vector2(-215, 30)) > 35.0: return false
	return skin.elbow(pose, 0).y > guard.y and skin.elbow(pose, 1).x < rear.x
