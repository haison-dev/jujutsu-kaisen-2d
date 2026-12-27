extends RefCounted

signal hits_cleared

class Hit:
	var at: Vector2
	var label: String
	var critical: bool
	var time := 0.85

const DURATION := 2.4
var exp_time := 0.0
var exp_gain := 0.0
var level_time := 0.0
var levels := 0
var hits: Array[Hit] = []

func on_hit(feet: Vector2, boss: bool, damage: int, critical: bool) -> void:
	var hit := Hit.new()
	hit.at = feet - Vector2(0, 185 if boss else 95)
	hit.label = str(damage)
	hit.critical = critical
	var next_y := hit.at.y - 36
	for i in range(hits.size() - 1, -1, -1):
		var older := hits[i]
		if absf(older.at.x - hit.at.x) < 64 and older.at.y > next_y and older.at.y <= hit.at.y + 36:
			older.at.y = next_y
			next_y -= 36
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
		hud.text(hit.label, view * hit.at, 32 if hit.critical else 25, Color(tint, smoothstep(0, 0.25, hit.time)), 6, layer)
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
