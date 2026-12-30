extends Node2D

const ATLAS := preload("res://characters/megumi/dog_toad.tres")
const RUN := preload("res://characters/megumi/hound_run_atlas.tres")
const RUN_START := 16
const STRIDE_LENGTH := 168.0
const Post := preload("res://world/combat/combat_target.gd")
const TONGUE := Color("ed7694")
const EDGE := Color("501c39")
const TOAD_RADIUS := 520.0
const WINDUP := 0.18
const GATHER := 0.30
const BIND := 2.0
const BITE_PERIOD := 1.45
const PURSUIT := 0.32
var fx := preload("res://characters/megumi/shadow_fx.gd").new()
var evolved := false
var dog_age := 0.0
var dog_running := false
var run_phase := 0.0
var bite_age := 1.0
var bite_at := Vector2.ZERO
var bite_side := 1.0
var bite_scale := 1.0
var dog_frame := -1
var dog_at := Vector2.ZERO
var dog_side := 1.0
var dog_lift := 0.0
var dog_alpha := 0.0
const GATE_TIME := 0.38
var gate := preload("res://characters/megumi/shadow_gate.gd").new()
var entrance := Vector2.ZERO
var arrival := 1.0
var limit: Callable
const TOAD_GATE_TIME := 0.24
var toad_gate := preload("res://characters/megumi/shadow_gate.gd").new()
var toad_age := -1.0
var toad_radius := TOAD_RADIUS
var bind_seconds := BIND
var bound_count := 0
var toad_side := 1.0
var center := Vector2.ZERO
var starts: Dictionary[Post, Vector2] = {}
var anchors: Dictionary[Post, Vector2] = {}
var strand := PackedVector2Array()

func _ready() -> void:
	z_index = 2
	strand.resize(25)

func bite(at: Vector2, side: float, pursuit: bool) -> void:
	bite_at = at - Vector2(0,85)
	bite_side = side
	bite_age = 0
	bite_scale = 1.32 if pursuit else 1.0

func clear() -> void:
	bite_age = 1.0
	dog_frame = -1
	release_toad()

func release_toad() -> void:
	bound_count = 0
	toad_age = -1.0
	starts.clear()
	anchors.clear()
	queue_redraw()

func animate_dog(at: Vector2, side: float, age: float, travel: Vector2, approaching: bool, contact_in: float, chasing: bool) -> void:
	if dog_frame < 0 or age < dog_age:
		arrival = signf(travel.x) if absf(travel.x) > 0.01 else side
		# Their initial stride phases are a half-cycle apart. The lower gate
		# opens farther back, so it never hides the white hound's exit.
		var back := 184.0 if evolved else 228.0 - run_phase * 234.0
		entrance = at - travel - Vector2(arrival * back, 0)
	dog_age = age
	dog_running = false
	dog_at = at
	dog_side = side
	dog_alpha = smoothstep(0,0.12,age)
	dog_lift = 0
	if approaching:
		dog_running = true
		dog_frame = 4 + int(age*20.0)%4
	elif contact_in <= 0.27 and contact_in > -0.33:
		var launch := 1.0-smoothstep(0.0,0.22,contact_in)
		var land := 1.0-smoothstep(-0.31,-0.035,contact_in)
		var flight := clampf((0.22-contact_in)/0.50,0,1)
		dog_at.x += side * (62*(launch-land) - 12*sin(PI*launch))
		dog_lift = (70 if chasing else 38)*4*flight*(1-flight)
		if contact_in > 0.18:
			dog_frame = 8
		elif contact_in > 0.10:
			dog_frame = 3
		elif contact_in > 0.0:
			dog_frame = 9
		elif contact_in > -0.11:
			dog_frame = 10
		else:
			dog_frame = 11
	elif not travel.is_zero_approx():
		dog_running = true
		run_phase = fmod(run_phase + travel.length() / STRIDE_LENGTH, 1.0)
		dog_frame = RUN_START + int(run_phase * RUN.frame_rects.size())
		dog_lift = 9.0 * pow(maxf(0.0, sin(TAU * (run_phase - 0.15))), 2)
	else:
		dog_frame = 2 if age < 0.12 else int(age*2.5)%2
	if dog_running and absf(travel.x) > 0.01:
		dog_side = signf(travel.x)
	if dog_age < GATE_TIME or gate.opening > 0.0:
		gate.sample(entrance, arrival, Vector2(52, 106) * (1.26 if evolved else 1.0), dog_age / GATE_TIME)
	queue_redraw()

func start_toad(aim: Vector2, side: float, posts: Array[Post], primary: Post = null) -> void:
	bound_count = 0
	center = aim
	toad_side = side
	toad_age = 0
	_open_toad()
	starts.clear()
	anchors.clear()
	if primary and primary.hp > 0:
		starts[primary] = primary.position
	for post in posts:
		if starts.size() >= 4:
			break
		# A boss is struck when aimed at, but never pulled.
		if post.hp > 0 and not post.boss and post.position.distance_to(aim) <= toad_radius:
			starts[post] = post.position

func catch_post(post: Post, destination: Vector2) -> void:
	if post.boss or post.rooted: return
	anchors[post] = destination

func is_bound(post: Post) -> bool:
	return post.hp > 0 and anchors.has(post) and bind_left() > 0

func bind_left() -> float:
	if toad_age < WINDUP + GATHER:
		return 0.0
	return maxf(0,WINDUP+GATHER+bind_seconds-toad_age)

func update_toad(dt: float, player: Vector2, projection: Vector2) -> void:
	const Ground := preload("res://world/movement/ground_collision.gd")
	if toad_age < 0:
		return
	toad_age += dt
	if toad_age < TOAD_GATE_TIME or toad_gate.opening > 0.0: _open_toad()
	bound_count = 0
	var progress := smoothstep(WINDUP,WINDUP+GATHER,toad_age)
	for post in anchors:
		if post.hp <= 0:
			continue
		var next := starts[post].lerp(anchors[post],progress)
		if limit.is_valid():
			next = limit.call(next)
		post.position = Ground.stop_before(post.position,next,player,projection,Ground.MOB)
		if is_bound(post):
			bound_count += 1
	if toad_age >= WINDUP + GATHER + bind_seconds:
		toad_age = -1
		starts.clear()
		anchors.clear()
	queue_redraw()

func draw_frame(frame: int, at: Vector2, side: float, alpha: float) -> void:
	var sheet := RUN if frame >= RUN_START else ATLAS
	var index := frame - RUN_START if frame >= RUN_START else frame
	var factor := 1.26 if evolved and (frame < 12 or frame >= RUN_START) else 1.0
	draw_set_transform(at,0,Vector2(side,1)*factor)
	draw_texture_rect_region(sheet.texture,sheet.frame_destination(index,Vector2.ZERO),sheet.frame_rects[index],Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func draw_strand(alpha: float) -> void:
	draw_polyline(strand,Color(EDGE,alpha),10,true)
	draw_polyline(strand,Color(TONGUE,alpha),6,true)
	draw_polyline(strand,Color("ffd1c6",alpha),1.5,true)

func tongue_point(mouth: Vector2, chest: Vector2, fraction: float) -> Vector2:
	var extension := smoothstep(0.10, WINDUP, toad_age)
	var retract := smoothstep(WINDUP+GATHER,0.66,toad_age)
	var t := fraction*extension*(1.0-retract)
	var slack := 1.0-smoothstep(WINDUP,WINDUP+GATHER,toad_age)
	var bend := Vector2(toad_side*46,57)*slack
	return mouth.lerp(chest,t)+bend*(4*t*(1-t))

func _open_toad() -> void:
	var foot := center - Vector2(toad_side * 396, 0)
	toad_gate.sample(foot, toad_side, Vector2(79, 202), toad_age / TOAD_GATE_TIME)

func visible_toad() -> Vector2:
	var flight := smoothstep(0, WINDUP, toad_age)
	var at := center - Vector2(toad_side * (222 - 38 * flight), 80 + 155 * flight + 6 * sin(toad_age * 15))
	return toad_gate.passage(at, 103.0, 42.0) if toad_age < TOAD_GATE_TIME else at

func draw_toad() -> void:
	var at := visible_toad()
	var fade := 1.0 - smoothstep(0.60, 0.82, toad_age)
	var frame := 12 if toad_age < 0.04 else 13
	if toad_age >= 0.085:
		frame = 14 if toad_age < 0.55 else 15
	if toad_age < TOAD_GATE_TIME: toad_gate.behind(self)
	if toad_age < TOAD_GATE_TIME and toad_gate.crossing < 1.0:
		toad_gate.through(self, ATLAS.texture, ATLAS.frame_destination(frame, Vector2.ZERO), ATLAS.frame_rects[frame], at, 1.0)
	elif fade > 0:
		for wing in 2:
			var side := wing*2.0-1
			for j in 3:
				var root := at + Vector2(side*(32+8*j),-102+j*13)
				var tip := root + Vector2(side*(58+25*sin(toad_age*23+j*0.6)),66)
				fx.sweep(self,root,tip,side*22,7,Color(fx.ICE,fade*0.85))
		draw_frame(frame,at,toad_side,fade)
	if toad_age < TOAD_GATE_TIME: toad_gate.in_front(self)
	var mouth := at + Vector2(32*toad_side,-74)
	var release := 1.0 - smoothstep(WINDUP+GATHER+bind_seconds-0.18,WINDUP+GATHER+bind_seconds,toad_age)
	for post in starts:
		if post.hp <= 0:
			continue
		var chest := post.position - Vector2(0,81)
		if toad_age > 0.10 and toad_age < 0.66:
			for i in strand.size():
				strand[i] = tongue_point(mouth,chest,i/24.0)
			draw_strand(1.0-smoothstep(0.52,0.66,toad_age))
		var pulse := (toad_age - WINDUP) / GATHER
		fx.bind_splash(self, post.position, (toad_age - WINDUP) / 0.55, 185 if post.boss else 162)
		if pulse >= 0 and pulse < 1:
			fx.burst(self, chest, pulse, 86, TONGUE, 9)
		var turns := smoothstep(0.20,WINDUP+GATHER,toad_age)
		if turns <= 0 or post.boss:
			continue
		var tension := smoothstep(WINDUP,WINDUP+GATHER,toad_age)
		var radius := 52-11*tension+2*sin(toad_age*11)+16*(1-release)
		for coil in 3:
			var wrap := clampf(turns*3-coil,0,1)
			if wrap <= 0:
				break
			for i in strand.size():
				var t := i/24.0*wrap
				var angle := lerpf(-0.44,PI+0.44,t)
				var depth := sin(angle)
				strand[i] = chest + Vector2(radius*cos(angle),24*(coil-1)+13*depth+15*(t-0.5))
			draw_strand(release)
			var glint := strand[9] + Vector2(0,-1)
			fx.sweep(self,glint-Vector2(11,1),glint+Vector2(8,1),-0.9,3,Color(Color.WHITE,release))

func visible_dog() -> Vector2:
	var body := dog_at - Vector2(0, dog_lift)
	if dog_age >= GATE_TIME: return body
	return gate.passage(body, 162.0 if evolved else 128.0, 24.0)

func draw_dog() -> void:
	var entering := dog_age < GATE_TIME
	var passing := entering and gate.crossing < 1.0
	var body := visible_dog()
	var ground := dog_at
	if entering:
		gate.behind(self)
		if passing: ground = gate.passage(dog_at, 162.0 if evolved else 128.0)
	draw_set_transform(ground, 0, Vector2(1, 0.16))
	var shadow := gate.crossing if passing else dog_alpha
	draw_circle(Vector2.ZERO, 76, Color(0.05, 0.04, 0.14, 0.32 * shadow))
	draw_set_transform(Vector2.ZERO)
	if not passing and dog_frame < RUN_START and (dog_running or dog_lift > 3):
		for i in 6:
			var wave := sin(dog_age*21+i*2.4)
			var end := body + Vector2(-dog_side*30,-22-i*10)
			var tail := end + Vector2(-dog_side*(84+32*wave),dog_lift*0.6+wave*14)
			fx.sweep(self,tail,end,wave*14,16,Color(fx.INK,dog_alpha*0.86))
			fx.sweep(self,tail,end,wave*14+4,4,Color(fx.BLUE,dog_alpha*0.84))
	if passing:
		var run := 4 + int(dog_age * 20) % 4
		gate.through(self, ATLAS.texture, ATLAS.frame_destination(run, Vector2.ZERO), ATLAS.frame_rects[run], body, 1.26 if evolved else 1.0)
	else:
		draw_frame(dog_frame, body, dog_side, dog_alpha)
	if entering: gate.in_front(self)
	if bite_age < 0.26:
		var t := bite_age/0.26
		fx.claws(self, bite_at, t, bite_side, bite_scale)
		fx.burst(self, bite_at, t, 132 * bite_scale, fx.BLUE, 11)

func _draw() -> void:
	if dog_frame >= 0:
		draw_dog()
	if toad_age >= 0:
		draw_toad()
