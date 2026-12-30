extends "res://characters/yuji/yuji.gd"

# Campus presentation only. The actor owns movement, hit windows and damage.
@export var foreground: Node2D
var active_slot := 0
var blow := -1
var targets: Array[Vector2] = []
var ground_contact := Vector2.ZERO
var center := Vector2.ZERO
var extent := Vector2.ZERO
var charge := preload("res://characters/yuji/charged_fx.gd").new()
const Station := preload("res://characters/yuji/domain_fx.gd")
var station: Station

func _ready() -> void:
	super._ready()
	if foreground:
		foreground.hide()
		foreground.draw.connect(_draw_contact)
		visibility_changed.connect(foreground.hide)
	if owner is CampusGame and owner.class_id == owner.Classes.YUJI:
		owner.ready.connect(_attach_station, CONNECT_ONE_SHOT)
		owner.combat.skill_started.connect(_begin_skill)
		owner.combat.skill_struck.connect(_strike_skill)
		owner.combat.skill_ended.connect(_end_skill)

func _attach_station() -> void:
	station = Station.new()
	station.attach(owner)

func pose(dt: float, distance: float, moving: bool, projected_axis := Vector2.RIGHT, casting_boost := false) -> void:
	super.pose(dt, distance, moving, projected_axis, casting_boost)
	if station and station.sealing and not is_respawning():
		Station.Sign.apply(rig, station.source.seal * station.source.SEAL, clock)

func _begin_skill(slot: int, _at: Vector2, _radius: float) -> void:
	if slot not in [5, 6, 7, 8]: return
	active_slot = slot
	blow = -1
	targets.clear()

func _strike_skill(slot: int, index: int, at: Vector2, radius: float, points: Array[Vector2]) -> void:
	if slot != active_slot: return
	blow = index
	targets.assign(points)
	if slot == 7:
		ground_contact = at
		center = at
		extent = CampusGame.PROJECT * radius
	elif slot in [6, 8] and not targets.is_empty():
		center = at + Vector2(0.0, rig.mark(0).y - position.y)

func _end_skill(slot: int) -> void:
	if slot != active_slot: return
	active_slot = 0
	blow = -1
	targets.clear()
	ground_contact = Vector2.ZERO
	center = Vector2.ZERO
	extent = Vector2.ZERO
	if foreground: foreground.hide()

func _draw() -> void:
	if rig and not is_respawning() and (action in [3, 4, 5] or active_slot in [5, 6, 7]):
		var mark := to_local(rig.foot(1)) if action == KICK else fist_position()
		var index := Figure.Moves.strike_index(action, elapsed) if action == FISTS else 0
		if action != 3 or elapsed >= VANISH:
			charge.wake(self, action - 2, elapsed, mark, index, flames.visible)
	super._draw()
	if active_slot == 6 and blow >= 0 and not targets.is_empty() and not is_respawning():
		# The impact plume passes behind the hand. Only the two thin trails cross the glove.
		var age: float = elapsed - BEATS[FISTS][blow]
		var span := 0.15 if blow == 4 else 0.09
		if age < span: SkillFX.contact(self, to_local(center), age / span)
	elif active_slot == 7 and blow >= 0 and extent.x > 0 and not is_respawning():
		var ground := to_local(ground_contact)
		var age := elapsed - impact_time()
		charge.impact_line(self, fist_position(), ground, age)
		SkillFX.fracture(self, ground, extent / scale.abs(), age)
	elif active_slot == 8 and action == FLASHES and not is_respawning():
		charge.black_chain(self, elapsed, Figure.Moves.strike_index(action, elapsed), fist_position())
		if blow >= 0 and not targets.is_empty():
			charge.black_impact(self, to_local(center), elapsed - BEATS[FLASHES][blow], blow)
	if not foreground: return
	foreground.visible = (action in [3, 4, 5] or active_slot > 0) and not is_respawning()
	if foreground.visible:
		# Both viewports use the same world coordinates. Mirror around the actor only once.
		foreground.transform = transform
		foreground.queue_redraw()

func _draw_contact() -> void:
	if action == 3:
		var age := elapsed - CUT_IMPACT
		if age < 0.0:
			SkillFX.wrap_fist(foreground, fist_position(), elapsed / CUT_IMPACT)
		elif connected and age < RUSH_BURST:
			SkillFX.contact(foreground, RUSH_CONTACT, age / RUSH_BURST)
	elif action == 4 and connected:
		var age := elapsed - impact_time()
		if age < ECHO_DELAY:
			SkillFX.wrap_fist(foreground, Vector2(125, -113), age / ECHO_DELAY)
		else:
			var duration: float = TIMES[action] - impact_time() - ECHO_DELAY
			SkillFX.contact(foreground, Vector2(125, -113), (age - ECHO_DELAY) / duration)
	elif action == 5 and connected:
		SkillFX.flash_core(foreground, CONTACT, _flash_phase(elapsed - impact_time()))
	elif action == KICK and active_slot == 5:
		var age := elapsed - impact_time()
		var fade := smoothstep(-0.10, 0.0, age) * (1.0 - smoothstep(0.0, 0.14, age))
		SkillFX._paint(foreground, 4, to_local(rig.foot(1)), Vector2(67, 93), fade, elapsed * 5)
		if blow >= 0 and age < 0.1:
			for target in targets:
				SkillFX._paint(foreground, 1, to_local(target) + Vector2.UP * 93, Vector2(86, 76), 1.0 - age * 10.0)
	elif action == FLASHES and active_slot == 8:
		charge.flash_hand(foreground, fist_position(), to_local(rig.mark(2)), elapsed, Figure.Moves.strike_index(action, elapsed))
		if blow >= 0 and not targets.is_empty():
			var age: float = elapsed - BEATS[FLASHES][blow]
			if age < 0.13: SkillFX.flash_core(foreground, to_local(center), age / 0.13)
	elif action == QUAKE and active_slot == 7:
		if blow < 0:
			SkillFX.downstroke(foreground, fist_position(), to_local(rig.mark(2)), elapsed)
		else:
			var age := elapsed - impact_time()
			SkillFX.debris(foreground, to_local(ground_contact), age)
			if age < 0.11:
				for target in targets:
					SkillFX.ground_spark(foreground, to_local(target), age / 0.11)
	elif action == FISTS and active_slot == 6:
		var index := Figure.Moves.strike_index(action, elapsed)
		var timing: Vector2 = Figure.Moves.FLURRY_BEATS[index]
		var elbow := to_local(rig.mark(2))
		SkillFX.rapid_fist(foreground, fist_position(), elbow, elapsed, timing, index)
