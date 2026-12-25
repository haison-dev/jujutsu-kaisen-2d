extends Node2D

# Every state shows one whole drawing from the same sheet, so the face, uniform
# and proportions never change between standing, running and fighting.
const ATLAS := preload("res://characters/megumi/poses.tres")
# Portrait on the HUD. The body never uses it.
const HEAD := preload("res://characters/megumi/head.png")
const FOOT := Vector2(192,290)
const SCALE := preload("res://world/campus_movement.gd").HERO_SCALE
enum { RELAXED, READY, GUARD, HURT, RUN, WINDUP = 8, PUNCH, KNEE, KICK, GATHER, CROSSED, RAISED, CROUCH }
const STRIDE := 240.0
const STRIDE_STEPS := 8
# Two beats per drawing. The lifted beats push off and glide into the next stride.
const LIFT := [3, 0, 0, 2, 3, 0, 0, 2]
const STRIKES := [PUNCH, KNEE, KICK]
const LUNGE := [22.0, 26.0, 0.0]
# Hounds, toad, Nue, cursed energy and Mahoraga, in slot order.
const SEALS := [CROSSED, CROUCH, RAISED, GATHER, CROSSED]
const HOLD := 0.13
# Rows of the ready drawing between the jacket hem and the knees.
const BELT := 198
const BREATH := 2.0

# Never changes movement, combat clocks or hit immunity.
class Reaction:
	const DURATIONS := [0.30, 0.46]
	var age := INF
	var duration := 0.0
	var from_front := true
	var _source_x := 0.0

	func hit(source_x: float, heavy: bool) -> void:
		_source_x = source_x
		duration = DURATIONS[int(heavy)]
		age = 0.0

	func active() -> bool:
		return age < duration

	func clear() -> void:
		age = INF

	func advance(dt: float, facing: float) -> void:
		if active():
			age += dt
			from_front = _source_x * facing >= 0

var reaction := Reaction.new()
var body := Sprite2D.new()
var legs := Sprite2D.new()
var frame := READY
var phase := 0.0
var combo := -1
var last_hit := -INF

func _init() -> void:
	position = FOOT
	scale = Vector2.ONE*SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for sprite in [legs,body]:
		sprite.texture = ATLAS.texture
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.centered = false
		add_child(sprite)
	show_pose(READY)

func reset() -> void:
	reaction.clear()
	combo = -1
	last_hit = -INF
	phase = 0.0
	show_pose(READY)

func strike(clock: float) -> void:
	combo = (combo+1)%3 if clock-last_hit <= 0.85 else 0
	last_hit = clock

func sample(dt: float, clock: float, delta: Vector2, facing: float, slot: int, age: float, impact: float) -> void:
	if slot >= 0:
		reaction.clear()
	reaction.advance(dt,facing)
	if slot == 0:
		attack(age,impact)
	elif slot > 0:
		seal(slot,age,impact)
	elif not delta.is_zero_approx():
		var distance := (delta/Vector2(1,0.7071)).length()
		phase = fposmod(phase+distance/SCALE/STRIDE,1.0)
		var step := floori(phase*STRIDE_STEPS)%STRIDE_STEPS
		@warning_ignore("integer_division")
		show_pose(RUN+step/2,Vector2(0,-LIFT[step]))
	elif reaction.active():
		phase = 0.0
		var recoil := 1.0-smoothstep(0.2,1.0,reaction.age/reaction.duration)
		if recoil < 0.15:
			show_pose(READY)
		elif reaction.from_front:
			show_pose(HURT,Vector2(-8*recoil,0))
		else:
			show_pose(GUARD,Vector2(8*recoil,0))
	else:
		phase = 0.0
		breathe(clock)

func attack(age: float, impact: float) -> void:
	var step := maxi(combo,0)
	if age < impact-0.06:
		show_pose(KNEE if step == 2 else WINDUP)
	elif age < impact+HOLD:
		var drive := smoothstep(impact-0.06,impact,age)
		show_pose(STRIKES[step],Vector2(lerpf(LUNGE[step]*0.6,LUNGE[step],drive),0))
	else:
		show_pose(GUARD)

func seal(slot: int, age: float, impact: float) -> void:
	if age < minf(0.10,impact*0.5):
		show_pose(GATHER)
	elif age < impact+HOLD:
		show_pose(SEALS[slot-1])
	else:
		show_pose(GUARD)

func show_pose(id: int, shift := Vector2.ZERO) -> void:
	frame = id
	legs.hide()
	_place(body,ATLAS.frame_rects[id],shift)

# Lower the jacket over the still legs. It overlaps the trousers, never a gap.
func breathe(clock: float) -> void:
	frame = READY
	var whole := ATLAS.frame_rects[READY]
	legs.show()
	_place(legs,Rect2i(whole.position.x,BELT,whole.size.x,whole.end.y-BELT),Vector2.ZERO)
	_place(body,Rect2i(whole.position.x,whole.position.y,whole.size.x,BELT+2-whole.position.y),
		Vector2(0,BREATH*(0.5+0.5*sin(clock*4.0))))

func _place(sprite: Sprite2D, region: Rect2i, shift: Vector2) -> void:
	var factor := ATLAS.frame_scale(frame)
	sprite.region_rect = Rect2(region)
	sprite.scale = Vector2.ONE*factor
	sprite.position = (Vector2(region.position)-ATLAS.foot_anchors[frame])*factor+shift
