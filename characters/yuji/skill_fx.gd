extends RefCounted

# All motion is sampled from the skill clock, including hit-stop. No simulation or RNG.
const ICE := Color("86faff")
const BLUE := Color("1160c6")
const WHITE := Color("fff4df")
const INK := Color("14071f")

# Thin, foreshortened streaks converge toward the point of the first slash.
static func tunnel(h, at: Vector2, phase: float) -> void:
	var fade := sin(PI*phase) * (1.0-smoothstep(.38,.84,phase))
	if fade < .01: return
	for i in 28:
		var u := fposmod(i*.618+phase*1.65,1.0)
		var axis := Vector2.from_angle(i*2.4)*Vector2(1.45,.73)
		var tip := at+axis*(62+295*(1-u)*(1-u))
		var tail := tip+axis*(24+118*(1-u))
		var alpha := fade*sin(PI*u)
		h.queue_streak(tail,tip,5*alpha,Color(INK,alpha))
		h.queue_streak(tail.lerp(tip,.19),tip,2*alpha,Color("ff99ad",alpha))
	h.draw_streaks()

# The delayed pulse winds around the forearm, then releases as a blue pressure wave.
static func echo(h, p: Vector2, u: float) -> void:
	var center := p-Vector2(135*(1-u),0)
	h.glow(center,Vector2(68,44),Color(BLUE,.8*u))
	for j in 3:
		var path := PackedVector2Array()
		for k in 19:
			var f := k/18.0
			var angle := j*TAU/3+f*4.6+u*6
			var r := (1-f*.9)*(32+13*u)
			path.append(center+Vector2(-95*(1-f)+cos(angle)*r*.36,sin(angle)*r))
		h.draw_polyline(path,Color(INK,.8*u),7,true)
		h.draw_polyline(path,Color(ICE,u),2,true)
	h.draw_circle(center,9*u,Color(WHITE,u))

# Brief inward spiral and bright core before the black lightning branches out.
static func compression(h, p: Vector2, u: float) -> void:
	if u <= .12: return
	var power := smoothstep(.12,.88,u)
	var radius := 17+47*(1-power)
	for j in 3:
		var path := PackedVector2Array()
		for k in 15:
			var f := k/14.0
			var angle := j*TAU/3+u*5+f*2.7
			path.append(p+Vector2.from_angle(angle)*radius*(1.8-f))
		h.draw_polyline(path,Color(INK,power),6,true)
		h.draw_polyline(path,Color("ff3152",power),3,true)
	h.glow(p,Vector2(93,72)*power,Color("ff0032",power))
	h.draw_circle(p,16*power,Color("a60026",power))
	h.draw_circle(p,9*power,Color(WHITE,power))
	h.streak(p-Vector2(91,0)*power,p+Vector2(91,0)*power,3*power,Color(WHITE,power))

static func shock(h, p: Vector2, u: float) -> void:
	if u >= .68: return
	var k := u/.68
	var fade := 1-k
	var extent := 38+206*(1-pow(1-k,3))
	for i in 17:
		var axis := Vector2.from_angle(i*2.4+.3)
		axis.x += .39
		var head := p + axis*extent*(.75+.24*sin(i*9.1))
		var tail := head-axis*(21+81*fade)
		h.streak(tail,head,9*fade,Color(INK,fade))
		h.streak(tail.lerp(head,.4),head,3*fade,Color(WHITE,fade))
	h.glow(p,Vector2(236,38)*fade,Color("ff2641",fade))

# Short-lived plume at activation. Leave the moving silhouette to the rim shader.
static func ignition(h, age: float) -> void:
	if age < 0 or age >= .8: return
	var u := age/.8
	var fade := 1-smoothstep(.25,1,u)
	var radius := Vector2(173,39)*(.22+.78*(1-pow(1-u,4)))
	h.wave(Vector2.ZERO,radius,0,9*fade,Color(BLUE,fade))
	h.wave(Vector2.ZERO,radius*.92,0,3*fade,Color(ICE,fade))
	for i in 16:
		var f := clampf((u-.12*sin(i*7.2))*1.45,0,1)
		if f <= 0 or f >= 1: continue
		var side := 1 if i%2 else -1
		var base := Vector2(side*(39+47*absf(sin(i*3.5))),-8)
		var height := 155+127*absf(cos(i*7.6))
		var top := base+Vector2(side*18*sin(i+f*5),-height*f)
		var tail := top+Vector2(-side*15,115*sin(PI*f))
		var width := sin(PI*f)*(7+i%6)
		h.streak(tail,top,width,Color(BLUE,fade))
		h.streak(tail,top,width*.42,Color(ICE,fade))
