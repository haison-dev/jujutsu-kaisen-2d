extends RefCounted

# Only the offer and the completed simulation are persistent. Each visit starts on the road.
enum Phase { ROAD, SEALS, BOSS, FINISHED }
const Kind = preload("res://world/encounters/encounter_spawn.gd").Kind
# Match the display scale of the preview to Yuji's in-game stride.
const ART := 240.0 * preload("res://world/movement/campus_movement.gd").HERO_SCALE / 156.0
const CASTS := {"claw":"Vuốt tro", "bug":"Hỏa trùng", "jet":"Phun trào", "flock":"Bầy hỏa trùng", "domain":"Cái Quan Thiết Vi Sơn", "rock":"Mưa đá lửa"}
const DOMAIN_AT := 0.55
const CLAW_REACH := Vector2(193, 42) * ART
const BUG_RANGE := 350.0 * ART
const BUG_REACH := Vector2(BUG_RANGE, BUG_RANGE * 0.52)
const BUG_IMPACT := Vector2(27, 14) * ART
var phase := Phase.ROAD
var time := 0.0
var next_move := 0
var cooldown := 0.0
var domain := 0.0
var shake := 0.0
var casts: Array[Dictionary] = []
var events: Array[Dictionary] = []
var origin := Vector2.ZERO

func reset() -> void:
	phase = Phase.ROAD
	time = 0
	next_move = 0
	cooldown = 0
	origin = Vector2.ZERO
	domain = 0
	shake = 0
	casts.clear()
	events.clear()

func start(g: CampusGame) -> void:
	reset()
	cooldown = 0.55
	for actor in g.targets:
		if actor.kind in [Kind.VENT, Kind.JOGO]:
			actor.hp = 0
			actor.queue_redraw()

func explode(at: Vector2, size: float) -> void:
	events.append({"p":at, "age":0.0, "life":0.89, "size":size})
	shake = maxf(shake,0.15*size)

func on_defeat(g: CampusGame) -> void:
	casts = casts.filter(func(c): return c.actor.hp > 0)
	if not g.live_targets().is_empty(): return
	casts.clear()
	cooldown = 0.65
	next_move = 0
	match phase:
		Phase.ROAD:
			phase = Phase.SEALS
			for actor in g.targets:
				if actor.kind == Kind.VENT: actor.reset()
			g.hud.shop.notify_player("Phá hai nguồn chú lực trên đường núi.")
		Phase.SEALS:
			phase = Phase.BOSS
			g.targets.back().reset()
			g.hud.shop.notify_player("Jogo xuất hiện! Hãy né dải lửa.")
		Phase.BOSS:
			phase = Phase.FINISHED
			g.stop_auto(true)
			g.destination = Vector2.INF
			g.queued_skill = 0
			if not g.director.replay:
				g.progress.story.step = g.Story.Step.REPORT
				g.checkpoint()
			g.hud.shop.notify_player("Đã hoàn thành bài tập. Về trường qua cổng trái.")

func objectives(g: CampusGame) -> Array[String]:
	match phase:
		Phase.ROAD: return ["Hạ chú linh tro và hỏa trùng", "Đã hạ  ·  %d / 2" % (2-g.live_targets().size())]
		Phase.SEALS: return ["Phá hai nguồn chú lực", "Đã phá  ·  %d / 2" % (2-g.live_targets().size())]
		Phase.BOSS: return ["Đánh bại Jogo trong mô phỏng", "Né đá lửa" if domain>0 else "Né dải lửa và hỏa trùng"]
	return ["Đã hoàn thành  ·  Về trường", "Qua cổng trái" if g.director.replay else "Gặp Gojo nhận thưởng"]

func cast(actor, name: String, source: Vector2, target: Vector2, wind: float, duration: float) -> void:
	casts.append({"actor":actor,"name":name,"a":source,"b":target,"age":0.0,"wind":wind,"life":duration,"used":false,"fired":false})

func attack_pattern(g: CampusGame) -> void:
	var hero: Vector2 = g.hero.position
	if phase == Phase.ROAD:
		var living: Array = g.targets.filter(func(e): return e.hp>0)
		if living.is_empty(): return
		var e = living[next_move%living.size()]
		next_move += 1
		if e.kind == Kind.ASH:
			cast(e,"claw",e.position,hero,0.72,0.25)
		else:
			cast(e,"bug",e.position,hero,0.88,0.36)
		return
	if phase != Phase.BOSS: return
	var boss = g.targets.back()
	var p: Vector2 = boss.position
	if domain == 0 and boss.hp <= boss.max_hp*DOMAIN_AT:
		cast(boss,"domain",p,p,0.86,0.96)
		return
	if domain > 0:
		if next_move%2 == 0:
			for delta in [Vector2.ZERO,Vector2(-156,-52),Vector2(153,51)]:
				cast(boss,"rock",p,g.constrain(hero+delta*ART),1.14+absf(delta.x)*0.001,0.32)
		else:
			cast(boss,"bug",p,hero,0.88,0.36)
	else:
		match next_move%3:
			0:
				var aim := (hero-p).normalized() if hero!=p else Vector2.LEFT
				cast(boss,"jet",p,p+aim*840.0*ART,0.98,0.68)
			1:
				for i in [-1,0,1]:
					cast(boss,"flock",p+Vector2(0,i*12)*ART,g.constrain(hero+Vector2(i*105,i*32)*ART),1.05+0.09*i,0.28)
			2:
				cast(boss,"bug",p,hero,0.88,0.36)
	next_move += 1

func strike(c: Dictionary, hero: Vector2, can_target := true) -> int:
	var kind: String = c.name
	var age: float = c.age-c.wind
	if kind == "domain":
		domain = clampf(age/c.life,0.0,1.0)
		if domain == 1: next_move = 0
		return 0
	if kind == "claw":
		if c.fired: return 0
		var gap: Vector2 = (hero - c.a) / CLAW_REACH
		c.b = c.a + gap.limit_length() * CLAW_REACH
		if age < 0: return 0
		c.fired = true
		if not can_target or gap.length_squared() > 1.0: return 0
		c.used = true
		origin = c.a
		return 14
	if kind == "bug":
		if not c.fired:
			var target: Vector2 = hero if can_target else c.b
			var gap: Vector2 = (target - c.a) / BUG_REACH
			c.b = c.a + gap.limit_length() * BUG_REACH
		if age < 0: return 0
		c.fired = true
		if c.used or c.age < c.wind + c.life: return 0
		c.used = true
		explode(c.b, 0.78)
		if not can_target: return 0
		if ((hero - c.a) / BUG_REACH).length_squared() > 1.0: return 0
		if ((hero - c.b) / BUG_IMPACT).length_squared() > 1.0: return 0
		origin = c.a
		return 14
	if age < 0: return 0
	var u := minf(1,age/c.life)
	if not c.fired:
		c.fired = true
		if kind in ["flock","rock"]:
			explode(c.b,1.20 if kind=="rock" else 0.78)
		if kind=="jet": shake = 0.13
	if c.used: return 0
	var contact := false
	match kind:
		"jet":
			var end: Vector2 = c.a.lerp(c.b,minf(1,u*3.3))
			contact = Geometry2D.get_closest_point_to_segment(hero,c.a,end).distance_to(hero) < 35*ART
		"flock","rock":
			var radius := 81.0 if kind=="rock" else 57.0
			contact = ((hero-c.b)/(Vector2(radius,radius*0.52)*ART)).length()<=1 and age<=0.14
	if not contact: return 0
	c.used = true
	origin = c.a
	return 23 if kind in ["rock","jet"] else 14

func advance(dt: float, g: CampusGame) -> int:
	time += dt
	shake = maxf(0,shake-dt)
	for i in range(events.size() - 1, -1, -1):
		var event := events[i]
		event.age += dt
		if event.age >= event.life: events.remove_at(i)
	for actor in g.targets:
		if actor.hp<=0: continue
		actor.pose = 0
		if actor.kind==Kind.ASH and casts.is_empty() and g.safe_time<=0:
			var side := 1 if actor.position.x>=g.hero.position.x else -1
			var goal: Vector2 = g.hero.position + Vector2(side*103*ART,0)
			actor.position = g.constrain(actor.position.move_toward(goal,dt*142*ART*actor.move_factor()))
	var damage := 0
	if g.safe_time <= 0 and phase not in [Phase.SEALS, Phase.FINISHED]:
		damage = advance_casts(dt, g)
	for actor in g.targets:
		actor.animate(dt)
	return damage

func advance_casts(dt: float, g: CampusGame) -> int:
	if casts.is_empty():
		cooldown -= dt
		if cooldown<=0 and not g.hero.vanished(): attack_pattern(g)
	var damage := 0
	for c in casts.duplicate():
		c.age += dt
		damage = maxi(damage, strike(c, g.hero.position, not g.hero.vanished()))
		c.actor.set_cast_pose(c.name, c.age, c.wind, c.life)
		if c.age>=c.wind+c.life:
			casts.erase(c)
			cooldown = 0.52 if domain>0 else 0.6
	return damage
