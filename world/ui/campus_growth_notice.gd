extends RefCounted

signal hits_cleared

class Hit:
	var at: Vector2
	var label: String
	var critical: bool
	var boss: bool
	var font_size: int
	var half_width: float
	var time := 0.85

# Hits move in world coordinates. At 16:9 the HUD covers 810 units vertically.
const WORLD_PER_UI := CampusGame.VIEW_HEIGHT / 810.0
const LINE_STEP := 38.0 * WORLD_PER_UI
const BOSS_GAP := 92.0
const DURATION := 2.4
var exp_time := 0.0
var exp_gain := 0.0
var level_time := 0.0
var levels := 0
var hits: Array[Hit] = []

func on_hit(feet: Vector2, boss: bool, damage: int, critical: bool) -> void:
	var hit := Hit.new()
	hit.at = feet - Vector2(0, 130 if boss else 95)
	hit.label = CampusHUD.grouped(damage)
	hit.critical = critical
	hit.boss = boss
	hit.font_size = 32 if critical else 25
	var width := CampusHUD.FONT.get_string_size(hit.label, HORIZONTAL_ALIGNMENT_LEFT, -1, hit.font_size).x
	hit.half_width = (width * 0.5 + 6.0) * WORLD_PER_UI
	var next_y := hit.at.y - LINE_STEP
	for i in range(hits.size() - 1, -1, -1):
		var older := hits[i]
		if absf(older.at.x - hit.at.x) >= older.half_width + hit.half_width: continue
		if older.at.y > next_y and older.at.y < hit.at.y + LINE_STEP:
			older.at.y = next_y
			next_y -= LINE_STEP
	hits.append(hit)
	if hits.size() > 16: hits.pop_front()

func clear_hits() -> void:
	hits.clear()
	hits_cleared.emit()
	exp_gain = 0
	exp_time = 0

func on_gain(amount: float, gained: int) -> void:
	exp_gain = amount + (exp_gain if exp_time > 0.8 else 0)
	exp_time = 1.4
	if gained > 0:
		levels = gained + (levels if level_time > 0 else 0)
		level_time = DURATION

func gain_label() -> String:
	return "+%d" % roundi(exp_gain)

func tick(dt: float) -> void:
	for hit in hits:
		hit.time -= dt
		hit.at.y -= 68 * dt
	while not hits.is_empty() and hits[0].time <= 0:
		hits.pop_front()
	exp_time = maxf(0.0, exp_time - dt)
	level_time = maxf(0.0, level_time - dt)

func draw(hud: CampusHUD, layer: CanvasItem) -> void:
	if hits.is_empty() and exp_time <= 0 and level_time <= 0: return
	var stage := hud.g
	var view := hud.get_global_transform_with_canvas().affine_inverse() * stage.get_viewport().canvas_transform
	var center: Vector2 = view * stage.hero.position
	for hit in hits:
		var tint := Color("ffdf38") if hit.critical else Color("ff5145")
		var at: Vector2 = view * hit.at
		if hit.boss:
			# Keep the boss pose and its overhead HP readable during a combo.
			var side := 1.0 if at.x >= center.x else -1.0
			var half := hit.half_width / WORLD_PER_UI
			var margin := BOSS_GAP + 2.0 * half
			if at.x < margin: side = 1.0
			elif at.x > hud.size_ui().x - margin: side = -1.0
			at.x += side * (BOSS_GAP + half)
		hud.text(hit.label, at, hit.font_size, Color(tint, smoothstep(0, 0.25, hit.time)), 6, layer)
	if exp_time > 0:
		var above: Vector2 = view * (stage.hero.position - Vector2(0, 255))
		above.y = maxf(28, above.y - (1.4 - exp_time) * 24)
		hud.text(gain_label(), above, 21, Color("65ff88", smoothstep(0, 0.35, exp_time)), 5, layer)
	if level_time <= 0: return
	var t := 1.0 - level_time / DURATION
	var gold := Color("ffd268", smoothstep(0,0.2,level_time))
	if t < 0.58:
		var u := t / 0.58
		for i in 18:
			var a := TAU*i/18.0
			var at := center + Vector2(cos(a)*(40+26*u),sin(a)*10-u*(96+38*cos(5*a)))
			var color := Color(gold, sin(PI*u))
			layer.draw_line(at, at + Vector2(0,9), color, 2)
			layer.draw_line(at + Vector2(-3,4), at + Vector2(3,4), color, 2)
	var bonus: int = levels * stage.progress.GROWTH.points_per_level
	var pos := Vector2(hud.size_ui().x * 0.5, 185 - 14 * smoothstep(0,0.16,t))
	hud.text("Lên cấp %d" % stage.level, pos, 28, gold, 6, layer)
	hud.text("+%d điểm tiềm năng" % bonus, pos + Vector2(0,28), 19, Color(hud.IVORY, gold.a), 4, layer)
