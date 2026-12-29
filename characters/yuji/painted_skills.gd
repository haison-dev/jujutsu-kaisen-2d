extends "res://characters/yuji/yuji.gd"

# Campus presentation only. The actor owns movement, hit windows and damage.
@export var foreground: Node2D
var active_slot := 0
var blow := -1
var targets: Array[Vector2] = []

func _ready() -> void:
	super._ready()
	if foreground:
		foreground.hide()
		foreground.draw.connect(_draw_contact)
		visibility_changed.connect(foreground.hide)
	if owner is CampusGame and owner.class_id == owner.Classes.YUJI:
		owner.combat.skill_started.connect(_begin_skill)
		owner.combat.skill_struck.connect(_strike_skill)
		owner.combat.skill_ended.connect(_end_skill)

func _begin_skill(slot: int, _at: Vector2, _radius: float) -> void:
	if slot != 6: return
	active_slot = slot
	blow = -1
	targets.clear()

func _strike_skill(slot: int, index: int, _at: Vector2, _radius: float, points: Array[Vector2]) -> void:
	if slot != active_slot: return
	blow = index
	targets.assign(points)

func _end_skill(slot: int) -> void:
	if slot != active_slot: return
	active_slot = 0
	blow = -1
	targets.clear()
	if foreground: foreground.hide()

func _draw() -> void:
	super._draw()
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
	elif action == FISTS and active_slot == 6:
		var index := Figure.Moves.flurry_beat(elapsed)
		var timing: Vector2 = Figure.Moves.FLURRY_BEATS[index]
		var elbow := to_local(rig.mark(2))
		SkillFX.rapid_fist(foreground, fist_position(), elbow, elapsed, timing, index)
		if blow >= 0 and not targets.is_empty():
			var age: float = elapsed - BEATS[FISTS][blow]
			var span := 0.15 if blow == 4 else 0.09
			if age < span:
				var target := to_local(targets[0] + Vector2.UP * (116 if blow in [2, 3] else 133))
				SkillFX.contact(foreground, target, age / span)
