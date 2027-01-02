extends RefCounted

const Target := preload("res://world/combat/combat_target.gd")
const Enemy := preload("res://characters/enemies/forest_curse.gd")
const Story := preload("res://characters/enemies/story/story_curse.gd")
const Trial := preload("res://world/zones/jogo/trial_target.gd")
const Motion := preload("res://characters/enemies/enemy_motion.gd")
const Post := preload("res://world/zones/campus/training_post.gd")

# Shoulder or back, in percentages of the source frame. A coiled creature occupies
# a different part of its cell when it lunges, even with its feet in the same place.
const HOP := [Vector2(55, 32), Vector2(56, 34), Vector2(59, 34)]
const HOP_STEPS := [
	Vector2(49, 49), Vector2(54, 33), Vector2(55, 36), Vector2(52, 26),
	Vector2(51, 26), Vector2(52, 26), Vector2(54, 47), Vector2(54, 43)
]
const CRAWL_STEPS := [
	Vector2(43, 30), Vector2(43, 31), Vector2(43, 43), Vector2(43, 49),
	Vector2(44, 64), Vector2(44, 60), Vector2(43, 42), Vector2(43, 38)
]
const SKINS := {
	"moon_dregs": Vector2(57, 34), "kechizu": Vector2(63, 57), "eso": Vector2(53, 67),
	"grasshopper": Vector2(55, 55), "awasaka": Vector2(58, 56), "choso": Vector2(47, 54)
}

static func _story_uv(mob: Story, frame: int) -> Vector2:
	if mob.boss:
		if mob.chapter == 0: return Vector2(64, 50)
		if frame == mob.FINGER_START + 13 or frame == mob.FINGER_START + 14 or frame == mob.BOSS_START + 7:
			return Vector2(55, 46)
		return Vector2(57, 39)
	if mob.chapter == 0:
		if frame in [4, 5, 12, 13]: return Vector2(56, 38)
		if frame == 11 or frame == 25: return Vector2(55, 35)
		return Vector2(49, 35) if frame < 32 else Vector2(49, 44)
	if frame == 4 or frame == 20: return Vector2(53, 34)
	if frame == 5 or frame == 21: return Vector2(59, 36)
	return Vector2(53, 45) if frame >= 40 else Vector2(52, 25)

static func _forest_uv(mob: Enemy, frame: int) -> Vector2:
	if mob.skin:
		return SKINS.get(mob.skin.resource_path.get_file().get_basename(), Vector2(52, 48))
	if mob is Story: return _story_uv(mob, frame)
	if mob.kind == 2: return Vector2(62, 46)
	if frame >= mob.MOTION_START and frame < mob.SLAM_START:
		var step := (frame - mob.MOTION_START) % mob.STRIDE_FRAMES
		return HOP_STEPS[step] if mob.kind == 0 else CRAWL_STEPS[step]
	if mob.kind == 1: return Vector2(46, 34)
	return HOP[frame] if frame < 3 else Vector2(54, 35)

# Follow the same triangle as the painted surface, including stride correction,
# recoil, lift and horizontal reflection. No texture reads on the render path.
static func _surface(motion: Motion, uv: Vector2) -> Vector2:
	var grid := uv * (motion.CELLS / 100.0)
	var cell := grid.floor()
	var i := int(cell.y) * motion.ROW + int(cell.x)
	var part := grid - cell
	var mesh := motion._points
	var a := mesh[i]
	var b := mesh[i + 1]
	var c := mesh[i + motion.ROW]
	var point := a + (b - a) * part.x + (c - a) * part.y
	if part.x + part.y > 1.0:
		var d := mesh[i + motion.ROW + 1]
		point = d + (c - d) * (1.0 - part.x) + (b - d) * (1.0 - part.y)
	return point + motion.offset + Vector2.UP * motion._jump

static func _enemy(mob: Enemy) -> Vector2:
	if mob.layers:
		var pose := mob.layers.pose
		return mob.layers.transform * pose.hips.lerp(pose.collar, 0.55)
	if not mob.motion._region.has_area(): return Vector2(0, -65)
	var frame := mob.motion.frame if mob.motion.frame >= 0 else mob.animation_frame()
	return _surface(mob.motion, _forest_uv(mob, frame)) * Vector2(mob.facing, 1)

static func _trial(mob: Trial, facing: int) -> Vector2:
	if mob.kind == Trial.Kind.EMBER_INSECT:
		return Vector2(3 * facing, -105 + sin(mob.trial.time * 6) * 6) * mob.trial.ART
	if not mob.motion._region.has_area(): return Vector2(0, -57)
	var frame := mob.motion.frame if mob.motion.frame >= 0 else mob.pose
	var uv := Vector2(64 if frame == 0 else 72, 40) if mob.boss else Vector2(58, 36)
	return _surface(mob.motion, uv) * Vector2(facing, 1)

static func mount(actor: Target) -> Transform2D:
	var at := Vector2(0, -64)
	var facing := 1
	if actor is Enemy:
		facing = actor.facing
		at = _enemy(actor)
	elif actor is Trial:
		facing = -1 if actor.field.hero.position.x > actor.position.x else 1
		at = _trial(actor, facing)
	elif actor is Post:
		at = Vector2(3 * signf(actor.flash), -116)
	return Transform2D(Vector2(facing, 0), Vector2.DOWN, actor.position + at)

static func pin(base: Transform2D, index: int, count: int) -> Transform2D:
	var lane := index - (count - 1) * 0.5
	var foot := Vector2(12.0 * lane, absf(lane) * 4.0 + lane)
	return base * Transform2D(0.27 + 0.43 * lane, foot)
