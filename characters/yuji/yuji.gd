extends Node2D

var heading := Vector2.RIGHT
const SHEET := preload("res://characters/yuji/fighter.png")
const SPRITE_SCALE := 0.635
# Same jab and knuckles as the first Space attack, with the flash just beyond them.
const JAB_SHIFT := Vector2(14,0)
const CONTACT := Vector2(116,-114)
const TIMES := [0.31,0.36,0.44,0.72,0.58,0.65,0.72]
# Foot anchors, measured in the original sheet. The run cycle has a shorter row.
const FEET := [
	Vector2(199,351),Vector2(520,351),Vector2(863,351),Vector2(1210,351),
	Vector2(190,691),Vector2(539,690),Vector2(895,689),Vector2(1244,690),
	Vector2(173,1043),Vector2(479,1043),Vector2(857,1043),Vector2(1251,1043)]
const SCARLET := Color("ff222e")
const HOT := Color("ff9886")
var arts: Node2D = self
var action := -1
var combo := 0
var elapsed := 0.0
var buff := 0.0
var clock := 0.0
var step := 0.0
var frame := 0
const ECHO_DELAY := 0.17
var connected := false

func impact_time() -> float:
	return TIMES[action]*0.4

func cast(slot: int) -> void:
	connected = false
	freeze_fx = 0
	if elapsed>0.48: combo = 0
	action = combo if slot==0 else slot+2
	combo = (combo+1)%3 if slot==0 else 0
	elapsed = 0

const VANISH := 0.08
const RETURN_AT := 0.60
const SLASH_RADIUS := 255.0
const CUT_LIMIT := 4
const CUT_STEP := 0.056
const CUT_LIFE := RETURN_AT-VANISH-(CUT_LIMIT-1)*CUT_STEP
var cut_ids: Array[int] = []
var cut_offsets: Array[Vector2] = []
var cuts_hit := 0

const BLINK_RANGE := 560.0
const STRIKE_GAP := 130.0
var blink_from := Vector2.ZERO

func blink_to_nearest(targets: Dictionary, projection: Vector2, bounds: Callable, look: float) -> Vector2:
	blink_from = position
	var nearest := -1
	var best := BLINK_RANGE
	for id in targets:
		var delta: Vector2 = (targets[id]-position)/projection
		if delta.length()<=best:
			best = delta.length()
			nearest = id
	var facing := Vector2(look,0)
	if nearest>=0:
		var target: Vector2 = targets[nearest]
		if not is_equal_approx(target.x,position.x):
			facing.x = signf(target.x-position.x)
		var landing: Vector2 = bounds.call(target-facing*STRIKE_GAP)
		if absf(landing.x-target.x)<85:
			facing.x *= -1
			landing = bounds.call(target-facing*STRIKE_GAP)
		position = landing
	aim_cuts(targets,projection,nearest)
	return facing

func camera_focus() -> Vector2:
	if vanished():
		return blink_from.lerp(position,smoothstep(VANISH,VANISH+0.145,elapsed))
	return position

func aim_cuts(candidates: Dictionary, projection: Vector2, primary := -1) -> void:
	cut_ids.clear()
	cut_offsets.clear()
	cuts_hit = 0
	var distances := {}
	for id in candidates:
		var gap: Vector2 = candidates[id]-position
		var distance := (gap/projection).length()
		if distance<=SLASH_RADIUS:
			distances[id] = -1.0 if id==primary else distance
			cut_ids.append(id)
	cut_ids.sort_custom(func(a,b): return distances[a]<distances[b])
	if cut_ids.size()>CUT_LIMIT: cut_ids.resize(CUT_LIMIT)
	for id in cut_ids: cut_offsets.append(candidates[id]-position)
	# Empty spaces get light only. Spread them away from the actual targets.
	var spots := [Vector2(144,-60),Vector2(-144,60),Vector2(-144,-60),Vector2(144,60),Vector2(-42,-130),Vector2(44,130)]
	while cut_offsets.size()<CUT_LIMIT:
		var best := 0
		var score := -1.0
		for j in spots.size():
			var nearest := INF
			for gap in cut_offsets: nearest = minf(nearest,gap.distance_to(spots[j]))
			if nearest>score:
				score = nearest
				best = j
		cut_offsets.append(spots.pop_at(best))

func next_cut() -> int:
	if cuts_hit>=cut_ids.size() or elapsed<VANISH+cuts_hit*CUT_STEP+0.055: return -1
	cuts_hit += 1
	return cut_ids[cuts_hit-1]

func vanished() -> bool:
	return action==3 and elapsed>=VANISH and elapsed<RETURN_AT

func pose(dt: float, distance: float, moving: bool) -> void:
	clock += dt
	elapsed += dt
	buff = maxf(0,buff-dt)
	if action>=0 and elapsed>=TIMES[action]:
		action = -1
		elapsed = 0
	if action<0:
		step = fmod(step+distance/40,4) if moving else 0.0
		frame = 4+int(step) if moving else 0
	else:
		var t: float = elapsed/TIMES[action]
		if action==6 and t>=0.4 and elapsed-dt<TIMES[action]*0.4: buff = 60.0
		frame = [2,3,9,8,3,10,11][action]
		if t<0.3 or t>0.82: frame = 1
		if action==3: frame = 1 if elapsed<VANISH else 0
		if action==4: frame = 3 if t>=0.37 and t<0.68 else 1
		if action==5: frame = punch_frame(t)
	queue_redraw()

func punch_frame(t: float) -> int:
	if t<0.10: return 0
	if t<0.24: return 1
	if t<0.32: return 2
	if t<0.40: return 3
	if t<0.56: return 4
	if t<0.71: return 5
	if t<0.86: return 1
	return 0

func draw_punch(t: float) -> void:
	# Use the original guard, idle and jab artwork for both facing directions.
	var drive := smoothstep(0.24,0.40,t)
	var recover := smoothstep(0.55,0.73,t)
	var shift := Vector2(roundf(lerpf(-5,JAB_SHIFT.x,drive)*(1-recover)),0)
	if connected and elapsed>=impact_time():
		draw_black_flash(elapsed-impact_time())
	match frame:
		0:
			if t<0.4: wind_up(t/0.4,true,Vector2(41,-91))
			sprite(0,Vector2.ZERO,Color.WHITE)
		1,2:
			shift.x *= smoothstep(0.10,0.24,t) if frame==1 else 1.0
			if t<0.4: wind_up(t/0.4,true,Vector2(54,-95)+shift)
			sprite(1,shift.round(),Color.WHITE)
		3,5:
			# Draw the forearm behind the chin, pivoting from the sleeve into extension.
			var bend := lerpf(0.66,0.0,drive) if frame==3 else lerpf(0.15,0.78,recover)
			var elbow := (Vector2(950,171)-FEET[2])*SPRITE_SCALE+shift
			if t<0.4: wind_up(t/0.4,true,elbow+Vector2(28,0).rotated(bend))
			draw_set_transform(elbow.round(),bend)
			var arm := Rect2(944,145,80,55)
			draw_texture_rect_region(SHEET,Rect2(Vector2(-6,-26)*SPRITE_SCALE,arm.size*SPRITE_SCALE),arm)
			draw_set_transform(Vector2.ZERO)
			# Only exclude the extended sleeve. Keep the full width below the belt.
			var upper := Rect2(724,0,226,208)
			var lower := Rect2(724,208,362,154)
			var origin: Vector2 = ((upper.position-FEET[2])*SPRITE_SCALE).round()+shift
			draw_texture_rect_region(SHEET,Rect2(origin,upper.size*SPRITE_SCALE),upper)
			origin.y += upper.size.y*SPRITE_SCALE
			draw_texture_rect_region(SHEET,Rect2(origin,lower.size*SPRITE_SCALE),lower)
		4:
			sprite(2,JAB_SHIFT,Color.WHITE)

func sprite(id: int, offset: Vector2, tint: Color) -> void:
	var row := floori(id/4.0)
	var src := Rect2(362*(id%4),[0,366,707][row],362,[362,337,370][row])
	var origin: Vector2 = (src.position-FEET[id])*SPRITE_SCALE
	draw_texture_rect_region(SHEET,Rect2(origin.round()+offset,src.size*SPRITE_SCALE),src,tint)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.18))
	draw_circle(Vector2.ZERO,76,Color("100c2e75"))
	draw_set_transform(Vector2.ZERO)
	var t: float = elapsed/TIMES[action] if action>=0 else 0.0
	if action==3:
		draw_flash_cut()
		return
	if buff>0:
		aura(clock)
	if action==5:
		draw_punch(t)
		return
	var offset := Vector2.ZERO
	if frame==0: offset.y = round(1.5*sin(clock*4))
	if frame in [2,3,10]: offset.x = 14
	if action==4:
		var wind := smoothstep(0,0.34,t)
		var drive := smoothstep(0.34,0.41,t)
		offset.x = roundf((-13*wind+30*drive)*(1-smoothstep(0.48,0.80,t)))
		if t<0.39: wind_up(t/0.39,false)
		if t>0.39 and t<0.54:
			var tint := SCARLET
			for j in range(1,4):
				sprite(frame,offset-Vector2(j*15,0),Color(tint,(0.54-t)*(1.55-j*0.31)))
	sprite(frame,offset,Color.WHITE)
	if action==4:
		var age := elapsed-impact_time()
		if age>=0: draw_double_hit(age)
		return
	if action==6 and t>0.32:
		var u := (t-0.32)/0.68
		var power := sin(PI*u)
		var size := Vector2(184,49)*(0.45+u)
		wave(Vector2.ZERO,size,PI,9,Color(NIGHT,power))
		wave(Vector2.ZERO,size,PI,5,Color(SCARLET,power))
		for side in [-1,1]:
			var fist := Vector2(55*side,-80)
			glow(fist,Vector2(60,82),Color(SCARLET,power*0.8))
			sparks(fist,u,105,SCARLET,12)
			wave(fist,Vector2(22,36),u*TAU*side,5,Color(CRIMSON,power))

func aura(time: float) -> void:
	var strength := minf(1,buff*2)
	glow(Vector2(0,-72),Vector2(122,126),Color(CRIMSON,0.38*strength))
	for i in 18:
		var u := fposmod(time*(0.72+0.12*sin(i*4.7))+i*0.618,1.0)
		var side := 1 if i%2==0 else -1
		var x := side*(59+16*sin(i*7.2+u*5))
		var p := Vector2(x,-u*(155+56*cos(i*9.2)))
		var tip := p+Vector2(side*11*sin(i+u*6),-25-20*sin(i))
		var fade := strength*sin(PI*u)
		streak(p,tip,6*fade,Color(NIGHT,fade))
		streak(p+Vector2(3*side,0),tip,3*fade,Color(SCARLET,fade))
		draw_rect(Rect2(tip+Vector2(0,-9),Vector2(4,4)),Color(HOT,fade))

const NIGHT := Color("10040a")
const CRIMSON := Color("e00025")
var freeze_fx := 0.0
var halo := GradientTexture2D.new()

func _ready() -> void:
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,0.28,0.62,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color("ffffffaa"),Color("ffffff39"),Color("ffffff00")])

func glow(p: Vector2,size: Vector2,c: Color) -> void:
	draw_texture_rect(halo,Rect2(p-size,size*2),false,c)

func streak(a: Vector2,b: Vector2,width: float,c: Color) -> void:
	if width<0.25 or a.distance_squared_to(b)<1: return
	var side := (b-a).normalized().orthogonal()*width
	var mid := a.lerp(b,0.36)
	draw_colored_polygon([a,mid+side,b,mid-side],c)

# A broken pressure front, with the brightest point on its leading edge.
func wave(at: Vector2,radii: Vector2,angle: float,width: float,c: Color) -> void:
	if c.a<0.02: return
	for j in 40:
		var a := -2.64+j*0.132
		var b := a+0.14
		var v := (Vector2.from_angle(a)*radii).rotated(angle)
		var w := (Vector2.from_angle(b)*radii).rotated(angle)
		var taper := pow(sin(PI*(j+0.5)/40.0),0.72)
		draw_line(at+v,at+w,c,maxf(1,width*taper),true)
		if c.r>0.6 and j%9<=5:
			draw_line(at+v*1.1,at+w*1.1,Color(HOT,c.a*0.85),2,true)

func sparks(at: Vector2,t: float,reach: float,c: Color,count: int,bias:=0.0) -> void:
	if t<0 or t>=1: return
	for i in count:
		var u := minf(1,t*(1.0+0.45*sin(i*17.4)))
		var v := Vector2.from_angle(i*2.4+0.6)
		v.x += bias
		var span := reach*(0.69+0.31*cos(i*4.3))
		var pos := at+v*span*(1-pow(1-u,3))+Vector2(0,50*u*u)
		var tail := pos-v*(12+span*0.24)*(1-u)
		streak(tail,pos,4*(1-u),Color(c,1-u))
		if i%3==0: draw_rect(Rect2(pos.round(),Vector2(4,4)),Color(HOT,1-u))

func wind_up(t: float,black: bool,fist:=Vector2(41,-111)) -> void:
	var color := CRIMSON if black else SCARLET
	glow(fist,Vector2(70,64)*t,Color(color,0.65*t))
	for i in 11:
		var v := Vector2.from_angle(i*2.4+t*1.7)
		var p := fist+v*(15+100*(1-t))
		streak(p+v*42,p,4*t,Color(color,t))
	if t>0.45:
		wave(fist,Vector2(42,29)*(1.5-t),t*6,4,Color(color,t))

func draw_double_hit(age: float) -> void:
	var p := Vector2(125,-113)
	var first := age/ECHO_DELAY
	if first<1:
		var force := 1-first
		glow(p,Vector2(109,87),Color("bb0022",force))
		for j in 12:
			var v := Vector2.from_angle(j*TAU/12+0.18)
			streak(p+v*first*58,p+v*(92+24*sin(j*4.1)),13*force,Color("ff524a",force))
		sparks(p,first,104,Color("ff1838"),16,0.4)
		glint(p,68*force)
		# The second pulse catches up with the physical punch.
		for i in 3:
			var x := p+Vector2(-138*(1-first),0)
			wave(x,Vector2(16,54)*(1.2-first*0.7),i*2+first*3,4,Color(SCARLET,first))
		return
	var t := (age-ECHO_DELAY)/(TIMES[4]-impact_time()-ECHO_DELAY)
	if t>=1: return
	var fade := 1-smoothstep(0.22,1,t)
	var burst := 1-pow(1-t,3)
	glow(p,Vector2(216,151),Color("6b0014",0.72*fade))
	for i in 11:
		var v := Vector2.from_angle(sin(i*2.4)*0.81)
		v.x *= 1.1+0.5*sin(i*7.8)
		var tip := p+v*(74+burst*87+25*cos(i*5.7))
		var base := p+v*burst*45
		streak(base,tip,16*fade,Color(NIGHT,fade))
		streak(base,tip,8*fade,Color(SCARLET,fade))
		streak(base,tip,3*fade,Color(HOT,fade))
	for j in 2:
		var at := p+Vector2(burst*(69+j*87),0)
		var radius := Vector2(48,136)*(0.36+burst)*(1-j*0.28)
		wave(at,radius,-0.2,15,Color(NIGHT,fade))
		wave(at,radius,-0.2,9,Color(SCARLET,fade))
		wave(at,radius,-0.2,3,Color(HOT,fade))
	sparks(p,t,182,SCARLET,28,0.6)
	glow(p,Vector2(110,90),Color(SCARLET,fade))
	glint(p,78*fade)

func draw_black_flash(age: float) -> void:
	var t := (age+freeze_fx)/(TIMES[5]-impact_time()+freeze_fx)
	if t>=1: return
	var p := CONTACT
	var fade := 1-smoothstep(0.24,0.95,t)
	var burst := 1-pow(1-t,4)
	var ink := Color("0c0314",fade)
	var red := Color(CRIMSON,fade)
	glow(p,Vector2(192,202),Color("380019",0.88*fade))
	glow(p,Vector2(168,146),Color(CRIMSON,0.64*fade))
	for j in 3:
		var radius := Vector2(150,134)*(0.46+burst*0.90+j*0.09)
		var front := p+Vector2(radius.x*0.87,0)
		for k in 12:
			var a := j*TAU/3+t*1.8+k*0.115
			var b := a+0.13
			var width := 11*sin(PI*(k+0.5)/12)
			draw_line(front+Vector2.from_angle(a)*radius,front+Vector2.from_angle(b)*radius,ink,width,true)
	for i in 8:
		var v := Vector2.from_angle(i*TAU/8-0.26+0.11*sin(i*4.3))
		v.x += 0.24
		var side := v.orthogonal()
		var span := (185+61*sin(i*3.7))*(0.86+burst*0.56)
		if v.x<0: span *= 0.32
		var bolt := PackedVector2Array([p])
		for j in range(1,9):
			var kink := (0.44 if v.x<0 else 1.0)*(18+9*cos(i*11.4))*sin(j*2.48+i*7+t*11)
			bolt.append(p+v*span*j/8.0+side*kink)
		var fork := PackedVector2Array([bolt[4],bolt[4]+side*32,bolt[4]+side*43+v*44,bolt[4]+side*71+v*48])
		for edge in [true,false]:
			var color := red if edge else ink
			for j in 8:
				var weight := (1.0-j/9.0)*(24 if edge else 12)
				draw_line(bolt[j],bolt[j+1],color,weight,true)
				draw_circle(bolt[j],weight*0.48,color)
			if v.x>=0: draw_polyline(fork,color,7 if edge else 4,true)
			streak(p,bolt[3],(19 if edge else 13)*fade,color)
			streak(bolt[7],bolt[8]+v*44,(8 if edge else 5)*fade,color)
	sparks(p,t,215,CRIMSON,34,0.4)
	sparks(p,t,174,NIGHT,24,0.24)
	streak(p-Vector2(74,0),p+Vector2(298,0),12*fade,red)
	draw_circle(p,30*fade,red)
	draw_circle(p,24*fade,ink)
	if t<0.56:
		var focus := 1-t/0.56
		glow(p,Vector2(140,100),Color(CRIMSON,focus))
		streak(p-Vector2(105,0),p+Vector2(232,0),5*focus,Color("ffe8db",focus))
		glint(p,110*focus)
		draw_circle(p,15*focus,Color("fff5ed"))

func glint(at: Vector2, radius: float) -> void:
	for i in 2:
		var axis := Vector2.from_angle(i*PI/2)*radius*(1.0 if i else 0.55)
		var edge := axis.orthogonal()*0.11
		draw_colored_polygon([at-axis,at-edge,at+axis,at+edge],HOT)

# Sweep a tapered crescent along a curved path, then peel the tail away.
func blade_sweep(at: Vector2, angle: float, reach: float, bend: float, u: float) -> void:
	if u<=0.01 or u>=0.99: return
	var head := smoothstep(0,0.36,u)
	var tail := smoothstep(0.43,1,u)
	var fade := 1-smoothstep(0.45,0.83,u)
	if fade<=0.01: return
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	var path := PackedVector2Array()
	for i in 41:
		var t := lerpf(tail,head,i/40.0)*2-1
		path.append(at+dir*t*reach+side*bend*t*t)
	for j in range(2,39,3):
		var size := sin(PI*j/40.0)
		var lift := side*size*(27+14*sin(j*7+u*4))
		var tip := path[j]+lift*1.4
		streak(path[j-2]+lift*0.48,tip+dir*(53+42*sin(j*2.8)),8*size*fade,Color(NIGHT,fade))
		streak(tip,tip-dir*89,3*fade,Color(SCARLET,fade))
	glow(path[20],Vector2(236,110),Color(CRIMSON,0.39*fade))
	for layer in 4:
		var edge := PackedVector2Array()
		var width: float = [31,23,12,3][layer]*fade
		var offset: float = [0,-2,-10,-16][layer]*fade
		for sign_y in [1,-1]:
			for j in 41:
				var k: int = j if sign_y==1 else 40-j
				var taper := sin(PI*k/40.0)*(1+0.11*sin(k*2.5+layer+u*6))
				edge.append(path[k]+side*(offset+width*sign_y)*taper)
		var c: Color = [NIGHT,CRIMSON,SCARLET,Color("ffe4cc")][layer]
		draw_colored_polygon(edge,Color(c,fade))
	for i in [-1,1]:
		var echo := PackedVector2Array()
		for j in range(4,38):
			echo.append(path[j]+side*i*(40+u*52)*fade*sin(j*PI/40.0))
		draw_polyline(echo,Color(SCARLET,fade*0.72),2,true)
	if head<1:
		glow(path[40],Vector2(75,58),Color(SCARLET,0.76))
		glint(path[40],44)

func draw_speed_wake(center: Vector2, phase: float) -> void:
	var start := (blink_from-position)/scale
	var fade := 1-smoothstep(0.08,0.46,phase)
	if fade<=0: return
	if start.length()>20:
		for i in range(1,5):
			sprite(8,start*i/5.0,Color(1,0.07,0.08,fade*(0.64-i*0.10)))
	else:
		start = Vector2(-247,0)
	for i in 7:
		var offset := Vector2(0,(i-3)*29)
		var a := center+start*(0.8+0.33*sin(i*3.6))+offset
		var b := center+Vector2(175,0)+offset*0.23
		var line := PackedVector2Array()
		for j in 17:
			var v := j/16.0
			line.append(a.lerp(b,v)+Vector2(0,sin(PI*v)*(16*sin(i*4.5+j*2.4+phase*22)+offset.y*0.4)))
		draw_polyline(line,Color(NIGHT,fade),9,true)
		draw_polyline(line,Color(SCARLET,fade),5,true)
		streak(a,line[11],6*fade,Color(HOT,fade))

func draw_flash_cut() -> void:
	var center := Vector2(0,-88)
	if not vanished():
		var strength := elapsed/VANISH if elapsed<VANISH else 1.0-(elapsed-RETURN_AT)/(TIMES[3]-RETURN_AT)
		sprite(frame,Vector2.ZERO,Color.WHITE)
		glow(center,Vector2(95,156),Color(SCARLET,strength*0.76))
		wave(Vector2.ZERO,Vector2(145,35)*(1.25-strength*0.7),0,5,Color(SCARLET,strength))
		for j in range(4,0,-1):
			draw_circle(center,(22+j*14)*strength,Color(SCARLET,0.13*strength))
		if strength>0.01:
			glint(center,134*strength)
			streak(center-Vector2(225,0),center+Vector2(225,0),12*strength,Color(SCARLET,strength))
		return
	var phase := (elapsed-VANISH)/(RETURN_AT-VANISH)
	var focus := center
	if not cut_ids.is_empty(): focus += cut_offsets[0]/scale
	glow(focus,Vector2(345,236),Color("41000f",0.68*sin(PI*phase)))
	draw_speed_wake(center,phase)
	for i in cut_ids.size():
		var age := elapsed-VANISH-i*CUT_STEP
		if age<=0 or age>=CUT_LIFE: continue
		var target := center+cut_offsets[i]/scale
		sparks(target,age/CUT_LIFE,186,SCARLET,19)
		if i>0: blade_sweep(target,0.65 if i%2 else -0.65,148,48,age/CUT_LIFE)
	blade_sweep(focus,-0.56,352,86,phase/0.71)
	blade_sweep(focus,PI+0.48,338,-84,(phase-0.17)/0.69)
	blade_sweep(focus,-0.11,395,-69,(phase-0.47)/0.53)
	if phase>0.35:
		var burst := (phase-0.35)/0.65
		glow(focus,Vector2(234,164),Color(CRIMSON,0.8*(1-burst)))
		sparks(focus,burst,316,SCARLET,41)
		sparks(focus,burst,245,NIGHT,22)
		if burst<0.6:
			var light := sin(PI*burst/0.6)
			glint(focus,119*light)
			streak(focus-Vector2(145,0),focus+Vector2(216,0),6*light,Color("fff0dc",light))
