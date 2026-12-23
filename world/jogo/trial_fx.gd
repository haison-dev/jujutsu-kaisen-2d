extends Node2D

const Target = preload("res://world/jogo/trial_target.gd")
const Trial = preload("res://world/jogo/trial.gd")
const DOMAIN = preload("res://world/jogo/domain.png")
const EFFECTS = preload("res://world/jogo/effects.png")
const K = Trial.ART
const GOLD = "ffcf7c"
const HOT = "ff7522"
const WHITE = "fff6d9"
const RED = "e33014"
const FLAME_COLORS := [Color("da2c06"), Color("ff7708"), Color("ffce32"), Color("fffee1")]
var t := 0.0
var glow_tex: Texture2D
var opacity := 1.0

func _init(depth: int):
	z_index = depth
	texture_filter = TEXTURE_FILTER_LINEAR
	hide()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.25,0.5,0.75,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.56),Color(1,1,1,0.25),Color(1,1,1,0.06),Color(1,1,1,0)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1,0.5)
	glow_tex = tex

# Used by the world, minimap and the map panel, in their own coordinate spaces.
static func background(layer: CanvasItem, road: Texture2D, area: Rect2, d: float) -> void:
	var split := area.size.y * 450.0/2136.0
	var w := area.size.x
	var h := area.size.y
	if d<1:
		layer.draw_texture_rect_region(road,Rect2(area.position,Vector2(w,split)),Rect2(0,0,1610,249))
		layer.draw_texture_rect_region(road,Rect2(area.position+Vector2(0,split),Vector2(w,h-split)),Rect2(0,249,1610,728))
	if d>0 and d<1:
		var k := clampf(d*2.4,0,1)
		for j in 32:
			var width := minf(w,(0.5+absf(sin(j*73.27))*0.13)*k*w)
			var y := h*j/32
			for x in [0.0,w-width]:
				layer.draw_rect(Rect2(area.position+Vector2(x,y),Vector2(width,h/32)),Color("100d19"))
			if k<1:
				for x in [width,w-width]:
					layer.draw_rect(Rect2(area.position+Vector2(x,y),Vector2(w*0.002,h/32)),Color(HOT))
	if d>0.47:
		layer.draw_texture_rect(DOMAIN,area,false,Color(1,1,1,clampf((d-0.47)/0.53,0,1)))

var sim: Trial
var hero: Node2D
var targets: Array

func bind(simulation: Trial, player: Node2D, actors: Array) -> void:
	sim = simulation
	hero = player
	targets = actors

func _draw() -> void:
	t = sim.time
	if z_index<0:
		if sim.domain>0.6:
			for i in 14: glow(i*270,414,346,178,"ff9322",0.30+0.16*sin(t*6+i))
			for i in 7: glow(208+i*520,1900,317,176,HOT,0.42+0.2*sin(t*6+i))
		else:
			for x in [380,3220]: glow(x,112,205,204,GOLD,0.21+0.07*sin(t*4))
		if sim.domain>0.47 and sim.domain<1:
			glow(hero.position.x,hero.position.y,2850,1890,"ff8230",sin(PI*(sim.domain-0.47)/0.53))
		ashes(sim.domain>0.5)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*K)
	if z_index<0:
		for ev in sim.events:
			pic(632,776,616,354,ev.p.x/K,ev.p.y/K+46*ev.size,215*ev.size,87*ev.size,false,"ffffff",minf(0.95,(1-ev.age/ev.life)*2))
		for e in targets:
			if e.hp>0 and e.kind==Target.Kind.VENT: vent(e.position.x/K,e.position.y/K,1.2,true)
		for c in sim.casts: draw_floor(c)
	else:
		for e in targets:
			if e.hp<=0: continue
			var x: float = e.position.x/K
			var y: float = e.position.y/K
			if e.boss:
				glow(x-5,y-133,33,36,HOT,0.56)
				for i in 5:
					var v=fposmod(t*0.88+0.2*i,1)
					oval(x-3+sin(v*4)*6,y-145-v*36,6+7*v,6+7*v,"bcc6df",0.4*(1-v))
			elif e.kind==Target.Kind.EMBER_INSECT and not e.pose:
				glow(x,y-111,75,65,HOT,0.40)
		for c in sim.casts: draw_cast(c)
		for ev in sim.events:
			var gap: Vector2 = (ev.p-hero.position)/K
			opacity = 0.43 if absf(gap.x)<102 and gap.y>26 else 1.0
			impact(ev.p/K,ev.age/ev.life,ev.size)
			opacity = 1.0

func rect(x,y,w,h,c,a=1.0):
	if a>0: draw_rect(Rect2(x,y,w,h),Color(c,minf(1,a)))

func glow(x,y,w,h,c,a=1.0):
	if a>0: draw_texture_rect(glow_tex,Rect2(x-w,y-h,w*2,h*2),false,Color(c,minf(1,a)*opacity))

func line(x,y,X,Y,c,w=2,a=1.0):
	if a>0: draw_line(Vector2(x,y),Vector2(X,Y),Color(c,minf(1,a)),w)

func poly(xy,c,a=1.0):
	if a<=0: return
	var pts=PackedVector2Array()
	for i in range(0,xy.size(),2): pts.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(pts,Color(c,minf(1,a)))

func pic(sx,sy,sw,sh,x,y,w,h,flip=false,c="ffffff",a=1.0):
	if a<=0: return
	draw_texture_rect_region(EFFECTS,Rect2(x-w*0.5,y-h,-w if flip else w,h),Rect2(sx,sy,sw,sh),Color(c,minf(1,a)*opacity))

func noise(k):
	return fposmod(sin(k*73.271+0.19)*6342.738,1)

func oval(x,y,rx,ry,col,opacity=1.0):
	var pts=[]
	for i in 24:
		var a=i*TAU/24
		pts.append_array([x+cos(a)*rx,y+sin(a)*ry])
	poly(pts,col,opacity)

func rim(x,y,rx,ry,col,opacity=1.0,width=2,part=1.0):
	if part <= 0 or opacity <= 0: return
	var points := PackedVector2Array()
	var segments := maxi(2, ceili(40 * part))
	points.resize(segments + 1)
	for i in segments + 1:
		var angle: float = TAU * part * i / segments - PI/2
		points[i] = Vector2(x + cos(angle) * rx, y + sin(angle) * ry)
	draw_polyline(points, Color(col, opacity), width, true)

func warn(p,r,u,aspect=0.52):
	var x=p.x
	var y=p.y
	oval(x,y,r,r*aspect,RED,0.28+u*0.27)
	rim(x,y,r,r*aspect,"ff5228",1,3)
	rim(x,y,r,r*aspect,"ffea94",1,3,u)
	rim(x,y,r*(1.0-u*0.86),r*aspect*(1.0-u*0.86),GOLD,0.8)
	for dir in [-1,1]:
		var a=x+(r+6)*dir
		poly([a,y,a+9*dir,y-5,a+9*dir,y+5],WHITE)

func ashes(hot):
	for i in (83 if hot else 32):
		var u=fposmod(t*(0.11+noise(i)*0.26)+noise(i+54),1.0)
		var x=fposmod(noise(i+102)*3560+u*140+sin(7*u+i)*35,3520)
		var y=(2010 if hot else 1800)-u*(2000 if hot else 1530)
		if i%5==0: glow(x,y,35,35,HOT,0.66)
		rect(x,y,4+i%4,4,HOT if i%3==0 else GOLD,sin(u*PI)*0.95)

func embers(x,y,u,k,n):
	for i in n:
		var a=noise(i+123)*PI
		var v=(0.4+noise(i+45))*k
		var dx=cos(a)*v
		var dy=-sin(a)*v
		var px=x+dx*u
		var py=y+dy*u+0.48*k*u*u
		if py>y+8: continue
		line(px,py,px+dx*0.065,py+(dy+k*u)*0.065,WHITE if i%4==0 else HOT,2+i%3,1-u*u)

func flame(x,y,w,h,seed):
	# Keep each tip between the sides of its own layer, even at full sway.
	var sway=sin(seed+t*19)*0.12
	var tip=cos(seed+t*27)*0.26
	for j in 3:
		var W=w*(1.0-j*0.29)
		var H=h*(1.0-j*0.245)
		poly([x-W,y,x-W*0.8,y-H*0.35,x-W*1.06,y-H*0.66,x-W*0.38,y-H*0.48,
			x+W*(sway-0.22),y-H*0.78,x+W*tip,y-H,x+W*0.61,y-H*0.47,
			x+W*0.77,y-H*0.55,x+W,y-H*0.22,x+W*0.68,y],["de2e09","ff8410","fff5a1"][j])

func impact(p,u,s):
	var x=p.x
	var y=p.y
	var k=s*minf(1,u*7)*(1-pow(u,3))
	if k<=0.003: return
	glow(x,y-24,220*s,180*s,HOT,1-u)
	rim(x,y,138*s*sqrt(u),47*s*sqrt(u),GOLD,1-u,3)
	oval(x,y,67*k,17*k,"ff440b",0.95)
	var fade=clampf(1.4-u*1.7,0,1)
	var size=195*s*(0.37+0.63*(1-pow(1-minf(1,u*4),3))+0.18*u)
	pic(628,22,624,590,x,y+25*s-u*57*s,size,size*0.946,false,"ffffff",fade)
	glow(x,y-40*s,145*s,120*s,"ffbd3e",0.6*fade)
	for i in 10:
		var a=noise(i)*PI
		var r=(57+noise(i+23)*68)*k
		var xx=x+cos(a)*r
		var yy=y-41*k-sin(a)*r-u*37*s
		var v=noise(i+30)*20*k
		line(xx,yy,xx+cos(a)*v,yy-sin(a)*v,WHITE,3,fade)
	embers(x,y-24,u,238*s,44)
	if u<0.16: glow(x,y-40,275,255,"fff9b0",1-u/0.16)

func vent(x,y,s,active):
	var v=sin(t*18)*0.12+0.83 if active else 0.44
	glow(x,y,123*s,62*s,HOT,v)
	pic(632,776,616,354,x,y+29*s,171*s,64*s,false,"ffffff",0.74)
	pic(22,777,577,337,x,y+7*s,138*s,81*s)
	if active:
		flame(x,y-53*s,15*s,(49+sin(t*14)*14)*s,4)
		glow(x,y-48*s,76*s,80*s,HOT,0.8)

func draw_floor(c):
	var u=clampf(c.age/c.wind,0,1)
	var a=c.a/K
	var b=c.b/K
	if c.name=="jet":
		var v=(b-a).normalized().orthogonal()*35
		if u<1:
			poly([a.x+v.x,a.y+v.y,b.x+v.x,b.y+v.y,b.x-v.x,b.y-v.y,a.x-v.x,a.y-v.y],RED,0.22+u*0.23)
			for j in [-1,1]:
				var f=a+v*j
				var l=b+v*j
				line(f.x,f.y,l.x,l.y,"ff6027",3)
				line(f.x,f.y,lerpf(f.x,l.x,u),lerpf(f.y,l.y,u),GOLD,3)
			for i in 8:
				var p=a.lerp(b,fposmod(t*0.6+i/8.0,1))
				for j in [-1,1]:
					var q=p+(a-b).normalized()*14+v*j*0.42
					line(p.x,p.y,q.x,q.y,GOLD,3,0.85)
		else:
			line(a.x,a.y,b.x,b.y,"de3209",35,0.37)
	elif u<1:
		match c.name:
			"claw": warn(b,93,u,42.0/93)
			"bug","flock": warn(b,57,u)
			"rock": warn(b,81,u)
			"domain":
				for i in 3: rim(a.x,a.y,252*u+i*13,101*u+i*5,HOT,0.84,3)

func jet(c,u):
	var end=c.a.lerp(c.b,minf(1,u*3.3))/K
	var start=c.a/K+Vector2(-49 if c.b.x<c.a.x else 49,-54)
	var v=end-Vector2(0,19)-start
	if v.length()<8 or u>=0.999: return
	var n=v.normalized().orthogonal()
	var width=minf(1.0,(1-u)*6)
	for i in 15:
		var p=start+v*i/14.0
		glow(p.x,p.y,170,135,HOT,0.48*width)
	var points := PackedVector2Array()
	points.resize(78)
	for i in 78:
		var side := -1 if i < 39 else 1
		var k := i if i < 39 else 77 - i
		var wave := 1.045 + 0.183 * sin(k * 1.7 - t * 21 + side) + 0.122 * sin(k * 0.8 - t * 13)
		points[i] = n * (17 + k * 44.0 / 38) * width * wave * side
	var strip := PackedVector2Array()
	strip.resize(78)
	for j in 4:
		for i in 78:
			strip[i] = start + v * (mini(i, 77 - i) / 38.0) + points[i] * (1.0 - j * 0.25)
		draw_colored_polygon(strip, FLAME_COLORS[j])
	for i in 58:
		var r=fposmod(t*2.9+noise(i),1)
		var p=start+v*r+n*(noise(i+75)-0.5)*(53+149*r)*width
		line(p.x,p.y,p.x-v.x*0.065,p.y-v.y*0.065,GOLD if i%3 else WHITE,i%4+1,0.95)
	for i in 7:
		var p=start+v*fposmod(i/7.0+t*1.4,1)
		pic(628,22,624,590,p.x,p.y+31,118,68,i%2==1,"ffffff",0.26)
	if end.x>0: glow(end.x,end.y-30,140,125,WHITE,0.8)

func draw_cast(c):
	var u=clampf(c.age/c.wind,0,1)
	var r=clampf((c.age-c.wind)/c.life,0,1)
	var a=c.a/K
	var b=c.b/K
	match c.name:
		"jet":
			vent(a.x+(-49 if b.x<a.x else 49),a.y+3,minf(u*2.7,1.0)*(1-r*r*0.45),true)
			if r>0: jet(c,r)
		"claw":
			if r<=0: return
			var side = 1 if b.x<a.x else -1
			for j in 3:
				var last=a-Vector2(side*15,123-j*17)
				for i in 16:
					var f=(i+1)*0.0625*minf(1,r*2.9)
					var p=a-Vector2(side*(15+180*f),123-j*17-104*f*f)
					line(last.x,last.y,p.x,p.y,RED,13,1-r)
					line(last.x,last.y,p.x,p.y,WHITE,4,1-r*r)
					last=p
			impact(b,r,0.62)
		"bug","flock":
			if u>=1: return
			var origin=a-Vector2(0,113)
			var finish=b-Vector2(0,22)
			var q=pow(u,2.3)
			var last=origin
			for i in 13:
				var s=q*float(i)/12
				var p=origin.lerp(finish,s)-Vector2(0,sin(PI*s)*(69+0.21*(a.x-b.x)))
				line(last.x,last.y,p.x,p.y,"a7d9ff",2+0.35*i,0.035*i)
				last=p
			glow(last.x,last.y,89,59,HOT,0.64)
			Target.insect(self,t,Vector2(last.x,last.y+25),0.86 if c.name=="flock" else 1.2,finish.x>origin.x)
		"rock":
			if u<0.53 or u>=1: return
			var p=b+Vector2(465,-489)*((1-u)/0.47)
			glow(p.x,p.y,126,138,HOT,0.76)
			pic(1,10,620,605,p.x+39,p.y+9,171,166)
			embers(p.x+23,p.y-57,0.55,94,10)
