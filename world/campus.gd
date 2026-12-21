extends Node2D

const GOJO := Vector2(1560,527)
const GOJO_SIZE := Vector2(192,205)
const SPAWN := Vector2(1080,720)
const PROJECT := Vector2(1,0.7071)
# Shared world coordinates for every zone, including the HUD and atlas.
# New backgrounds use the 3520:2136 aspect ratio. Keep the walkable band clear.
const MAP_SIZE := Vector2(3520,2136)
const VIEW_HEIGHT := 1344.0
const YARD := Rect2(196,465,3128,1221)
const HOUSE_SCALE := 0.62
const MAPS := [preload("res://world/campus_pond.png"),preload("res://world/bamboo_stream.png")]
const GATES := [Vector2(2810,880),Vector2(370,1002)]
const DESTINATIONS := ["Rừng trúc", "Cao chuyên Tokyo"]
const POST := Vector2(1530,1002)
const Curse := preload("res://world/forest_curse.gd")
const Target := preload("res://world/combat_target.gd")
const FOREST := [
	Vector2(665,625),Vector2(1320,566),Vector2(2010,655),Vector2(2690,548),
	Vector2(1080,1002),Vector2(1590,1040),Vector2(2090,953),Vector2(2460,1130),
	Vector2(554,1450),Vector2(1240,1520),Vector2(1900,1455),Vector2(2660,1490)]
const BOSS_HOME := Vector2(3010,963)
var max_life := 100
var hurt := 0.0
var safe_time := 0.0
var groups: Array[Array] = [[],[]]
var hit_pause := 0.0
const TrainingPost := preload("res://world/training_post.gd")
const COST := [0,8,12,20,25]
const AUTO_ORDER := [1,4,0,0,0,2,3]
var targets: Array = []
var auto_target := -1
var auto_step := 0
var reset_timer := 0.0
var auto_enabled := false
var map_index := 0
var flash := 0.0
var direction := Vector2.RIGHT
var queued_skill := 0
var dialogue := false
var approaching := false
var energy := 100.0
var level := 1
var life := 100
var training := 0
var save_path := "user://hunt.cfg"
var destination := Vector2.INF
var facing := 1.0
@onready var hero := $Pixels/Yuji
@onready var hud := $Interface/HUD

func talk() -> void:
	stop_auto()
	approaching = false
	destination = Vector2.INF
	queued_skill = 0
	dialogue = true
	facing = 1 if hero.position.x<GOJO.x else -1
	direction = Vector2(facing,0)
	hero.scale.x = facing*0.98
	hero.arts.action = -1
	hero.pose(0,0,false)
	$Overlay.queue_redraw()

func choose_training() -> void:
	dialogue = false
	if training==3:
		transfer()
		return
	training = 1
	destination = POST-Vector2(370,0)
	hud.expanded = true
var clock := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(layout)
	$Sprite.texture = $Pixels.get_texture()
	get_window().title = "Jujutsu Kaisen • Yuji Itadori"
	$Portal.draw.connect(draw_portal)
	for point in [POST,Vector2(550,1002),Vector2(2410,1002),Vector2(550,1450),Vector2(1530,1450),Vector2(2410,1450)]:
		var post := TrainingPost.new()
		post.position = point
		groups[0].append(post)
		add_child(post)
	for i in range(FOREST.size()+1):
		var mob := Curse.new()
		if i==FOREST.size(): mob.setup(BOSS_HOME,2)
		else: mob.setup(FOREST[i],(i+i/4)%2)
		groups[1].append(mob)
		add_child(mob)
	$Ground.draw.connect(func(): draw_ground($Ground,Rect2(Vector2.ZERO,MAP_SIZE)))
	$TeacherShadow.position = GOJO
	$TeacherShadow.draw.connect(func():
		$TeacherShadow.draw_circle(Vector2.ZERO,73,Color("100c2e75"))
	)
	load_ground()
	$Gojo.scale = GOJO_SIZE / $Gojo.texture.get_size()
	$Gojo.position = GOJO - Vector2(GOJO_SIZE.x/2,GOJO_SIZE.y-2)
	$Overlay.draw.connect(draw_teacher)
	var cfg := ConfigFile.new()
	if cfg.load(save_path)==OK:
		level = cfg.get_value("hunt","level",1)
		life = 88+12*level+22*int(cfg.get_value("hunt","armor",0))
	max_life = life
	hero.position = SPAWN
	move_player(0)
	layout()

func update_impact() -> void:
	var fx := $Impact as ColorRect
	fx.hide()
	var arts = hero.arts
	var age: float
	var at: Vector2
	var extent: Vector2
	var power: float
	match arts.action:
		3:
			age = (arts.elapsed-arts.VANISH-0.17)/0.34
			at = hero.position-Vector2(0,88)
			if not arts.cut_ids.is_empty(): at += arts.cut_offsets[0]
			extent = Vector2(790,455)
			power = 9
		4:
			age = (arts.elapsed-arts.impact_time()-arts.ECHO_DELAY)/0.176
			at = hero.position+Vector2(142*facing,-113)
			extent = Vector2(490,370)
			power = 10
		5:
			if not arts.connected: return
			age = (arts.elapsed-arts.impact_time()+arts.freeze_fx)/0.38
			at = hero.position+arts.CONTACT*hero.scale
			extent = Vector2(770,645)
			power = 19
		_: return
	if age<0 or age>=1: return
	fx.size = extent
	fx.position = at-extent*0.5
	fx.material.set_shader_parameter("phase",age)
	fx.material.set_shader_parameter("power",power)
	fx.show()

func layout() -> void:
	var center: Vector2 = hero.position-Vector2(0,96)
	$Pixels.canvas_transform = Transform2D(0,Vector2($Pixels.size)*0.5-center)
	$Sprite.position = center
	update_impact()
	var screen := get_viewport_rect().size
	hud.scale = Vector2.ONE*minf(screen.x/1440.0,screen.y/810.0)
	var ratio := maxf(screen.y/VIEW_HEIGHT,screen.x/MAP_SIZE.x)
	var camera: Vector2 = (hero.arts.camera_focus()*ratio-screen*Vector2(0.5,0.57)).clamp(Vector2.ZERO,MAP_SIZE*ratio-screen)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*ratio,0,-camera.round()+Vector2(7*sin(hit_pause*165),4*sin(hit_pause*246))*smoothstep(0,0.062,hit_pause))

func constrain(p: Vector2) -> Vector2:
	var point := p.clamp(YARD.position,YARD.end)
	# Reserve the lower corners for waterside rocks, shrubs and lanterns.
	var edge := minf(point.x-YARD.position.x,YARD.end.x-point.x)
	point.y = minf(point.y,YARD.end.y-136*(1-smoothstep(90,580,edge)))
	return point

# Use the same layout for the scene, minimap and area map.
func draw_ground(layer: CanvasItem, rect: Rect2) -> void:
	var tex: Texture2D = MAPS[map_index]
	if map_index!=0:
		layer.draw_texture_rect(tex,rect,false)
		return
	var size := tex.get_size()
	var deck := 326.0
	var top := rect.size.y*deck/size.y*HOUSE_SCALE
	var width := rect.size.x*HOUSE_SCALE
	var margin := (rect.size.x-width)*0.5
	var column := 55.0
	var inset := column*width/size.x
	var wing := margin/width*size.x
	var origin := rect.position
	# Continue the side bays to the edges at the same scale as the central hall.
	layer.draw_texture_rect_region(tex,Rect2(origin,Vector2(-margin-inset,top)),Rect2(column,0,wing,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+inset,0),Vector2(width-inset,top)),Rect2(column,0,size.x-column,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+width,0),Vector2(-margin,top)),Rect2(size.x-wing,0,wing,deck))
	var bank := 700.0
	var shore := rect.size.y*bank/size.y
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,top),Vector2(rect.size.x,shore-top)),Rect2(0,deck,size.x,bank-deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,shore),Vector2(rect.size.x,rect.size.y-shore)),Rect2(0,bank,size.x,size.y-bank))

func load_ground() -> void:
	$Ground.queue_redraw()
	$Ground.material.set_shader_parameter("school",map_index==0)
	$Portal.position = GATES[map_index]
	$Gojo.visible = map_index==0
	stop_auto()
	reset_timer = 0
	targets = groups[map_index]
	for i in groups.size():
		for actor in groups[i]:
			actor.visible = i==map_index
			if actor.visible: actor.reset()
	hurt = 0
	safe_time = 2.0
	life = max_life
	$Sprite.modulate = Color.WHITE
	hit_pause = 0
	$TeacherShadow.visible = $Gojo.visible

func transfer() -> void:
	approaching = false
	map_index = 1-map_index
	load_ground()
	direction = Vector2.RIGHT if map_index==1 else Vector2.LEFT
	facing = direction.x
	hero.position = $Portal.position + direction*260
	destination = Vector2.INF
	queued_skill = 0
	dialogue = false
	hero.arts.action = -1
	hero.arts.combo = 0
	hero.heading = Vector2.RIGHT
	hero.scale = Vector2(facing,1)*0.98
	hero.pose(0,0,false)
	flash = 0.28

func near_teacher() -> bool:
	return map_index==0 and ((hero.position-GOJO)/PROJECT).length()<235


func input_axis() -> Vector2:
	var x := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x,y).normalized()


func _unhandled_input(e: InputEvent) -> void:
	if hud.atlas.handle(e): return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if hud.click(e.position/hud.scale): return
	if dialogue:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_ESCAPE,KEY_F]: dialogue = false
			elif e.keycode==KEY_ENTER: choose_training()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: Key = e.keycode
		if k==KEY_Q: toggle_auto()
		elif k==KEY_ESCAPE and auto_enabled: stop_auto()
		elif k==KEY_F and near_teacher():
			talk()
		elif k==KEY_ESCAPE and approaching:
			approaching = false
			destination = Vector2.INF
		elif k==KEY_ESCAPE: get_tree().quit()
		elif k==KEY_F11:
			var fullscreen := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif k==KEY_SPACE: cast(0)
		elif k in [KEY_1,KEY_2,KEY_3,KEY_4]: cast(k-KEY_1+1)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		stop_auto()
		approaching = false
		var target: Vector2 = get_viewport().canvas_transform.affine_inverse()*e.position
		if Rect2($Portal.position-Vector2(144,202),Vector2(288,266)).has_point(target):
			destination = $Portal.position
			dialogue = false
		elif map_index==0 and (Rect2(GOJO-Vector2(GOJO_SIZE.x/2,GOJO_SIZE.y+49),GOJO_SIZE+Vector2(0,65)).has_point(target) or hud.show_bubble() and Rect2(hud.bubble_position()-Vector2(178,69),Vector2(340,132)).has_point(target)):
			if near_teacher(): talk()
			else:
				approaching = true
				destination = GOJO+Vector2(-155 if hero.position.x<GOJO.x else 155,48)
		else:
			dialogue = false
			destination = constrain(target)

func cast(slot: int, automatic:=false) -> void:
	if not automatic: stop_auto()
	approaching = false
	if hero.arts.action>=0:
		if slot>0: queued_skill = slot
		return
	dialogue = false
	destination = Vector2.INF
	var axis := input_axis()
	if axis!=Vector2.ZERO: direction = axis
	var cost: int = COST[slot]
	if energy<cost:
		return
	energy -= cost
	hero.arts.cast(slot)

func live_targets() -> Dictionary:
	var result := {}
	for i in targets.size():
		if targets[i].hp>0: result[i] = targets[i].position
	return result

func nearest_target() -> int:
	var closest := -1
	var distance := INF
	var alive := live_targets()
	for i in alive:
		var gap: Vector2 = (alive[i]-hero.position)/PROJECT
		if gap.length_squared()<distance:
			distance = gap.length_squared()
			closest = i
	return closest

func select_target(index: int) -> void:
	if index==auto_target: return
	for i in targets.size():
		targets[i].selected = i==index
		targets[i].queue_redraw()
	auto_target = index
	auto_step = 0

func stop_auto() -> void:
	auto_enabled = false
	if auto_target>=0:
		select_target(-1)
		destination = Vector2.INF

func toggle_auto() -> void:
	if auto_enabled:
		stop_auto()
		return
	auto_enabled = true
	queued_skill = 0
	approaching = false
	destination = Vector2.INF
	select_target(nearest_target())

func auto_attack() -> void:
	var gap: Vector2 = targets[auto_target].position-hero.position
	var side := 1 if gap.x>=0 else -1
	var aligned := absf(gap.y)<51 and absf(absf(gap.x)-hero.arts.STRIKE_GAP)<60
	if not aligned and ((gap/PROJECT).length()>hero.arts.BLINK_RANGE or energy<COST[1]):
		destination = targets[auto_target].position-Vector2(side*hero.arts.STRIKE_GAP,0)
		return
	direction = Vector2(side,0)
	if not aligned:
		cast(1,true)
		auto_step = 1
		return
	# Skip an active buff and weave in free attacks while energy recovers.
	for i in AUTO_ORDER.size():
		var slot: int = AUTO_ORDER[auto_step]
		auto_step = (auto_step+1)%AUTO_ORDER.size()
		if slot==4 and hero.buff>0: continue
		if energy>=COST[slot]:
			cast(slot,true)
			return

func check_hit() -> void:
	var arts = hero.arts
	if arts.action not in [0,1,2,3,4,5]: return
	var index := -1
	if arts.action==3:
		if arts.elapsed<arts.VANISH: return
		for j in arts.cut_ids.size():
			arts.cut_offsets[j] = targets[arts.cut_ids[j]].position-hero.position
		index = arts.next_cut()
	else:
		if arts.connected: return
		var age: float = arts.elapsed-arts.impact_time()
		if age<0 or age>0.065: return
		for i in targets.size():
			var gap: Vector2 = targets[i].position-hero.position
			if targets[i].hp>0 and absf(gap.y)<=55 and absf(gap.x*facing-125)<=63:
				index = i
				break
	if index<0 or targets[index].hp<=0: return
	var post: Target = targets[index]
	arts.connected = true
	var multiplier := 1.3 if arts.buff>0 else 1.0
	post.take_hit(roundi([10,12,15,22,13,39][arts.action]*multiplier))
	if map_index==0 and arts.action==3 and training==1: training = 2
	if arts.action==4:
		post.echo_timer = arts.ECHO_DELAY
		post.echo_damage = roundi(18*multiplier)
	if arts.action==5:
		hit_pause = 0.09
		if map_index==0 and training==2: training = 3

func update_targets(dt: float) -> void:
	hurt = maxf(0,hurt-dt)
	safe_time = maxf(0,safe_time-dt)
	for actor in targets:
		actor.tick(dt,hero.position.y)
		if map_index!=1 or safe_time>0: continue
		var damage: int = actor.pursue(dt,self)
		if damage>0 and hurt<=0 and not hero.vanished():
			life = maxi(0,life-damage)
			hurt = 0.55
			if life==0:
				transfer()
				return
	$Sprite.modulate = Color(1.5,0.55,0.55) if hurt>0.40 else Color.WHITE
	if map_index==1 and hurt<=0 and hero.action<0 and int(clock*2)!=int((clock+dt)*2):
		life = mini(max_life,life+1)
	if auto_target>=0 and targets[auto_target].hp<=0:
		destination = Vector2.INF
		select_target(nearest_target())
	if map_index==1 and not live_targets().is_empty():
		reset_timer = 0
		return
	if auto_target>=0 or hero.action>=0:
		reset_timer = 0
	elif targets.any(func(post): return post.hp<=0):
		reset_timer += dt
		if reset_timer>=(15 if map_index==1 else 6):
			for post in targets: post.reset()
			if auto_enabled: select_target(nearest_target())
			reset_timer = 0

func _physics_process(dt: float) -> void:
	hud.queue_redraw()
	if hud.atlas.visible:
		layout()
		return
	if dialogue: return
	if hit_pause>0:
		hero.arts.freeze_fx += minf(dt,hit_pause)
		hero.queue_redraw()
		hit_pause = maxf(0,hit_pause-dt)
		layout()
		return
	update_targets(dt)
	energy = minf(100,energy+dt*10)
	clock += dt
	flash = maxf(0,flash-dt)
	move_player(dt)
	check_hit()
	if approaching and not destination.is_finite() and near_teacher(): talk()
	if ((hero.position-$Portal.position)/PROJECT).length()<91:
		transfer()
	$Portal.queue_redraw()
	layout()
	if not near_teacher(): dialogue = false
	$Gojo.flip_h = hero.position.x<GOJO.x
	$Gojo.z_index = 1 if hero.position.y<GOJO.y else -1
	$Overlay.queue_redraw()

func move_player(dt: float) -> void:
	var arts = hero.arts
	var old: Vector2 = hero.position
	var axis := input_axis()
	if axis!=Vector2.ZERO or Input.is_key_pressed(KEY_SPACE): stop_auto()
	if arts.action<0:
		if axis!=Vector2.ZERO:
			approaching = false
			direction = axis
			destination = Vector2.INF
		if queued_skill>0:
			cast(queued_skill)
			queued_skill = 0
		elif Input.is_key_pressed(KEY_SPACE): cast(0)
		elif auto_target>=0: auto_attack()
	if arts.action==3 and arts.elapsed<arts.VANISH and arts.elapsed+dt>=arts.VANISH:
		direction = arts.blink_to_nearest(live_targets(),PROJECT,constrain,facing)
	elif arts.action<0:
		if axis!=Vector2.ZERO: hero.position += axis*PROJECT*410*dt
		elif destination.is_finite():
			var target := destination
			if map_index==0 and destination==GATES[0] and old.x<GOJO.x:
				var closest := Geometry2D.get_closest_point_to_segment(GOJO/PROJECT,old/PROJECT,destination/PROJECT)
				if closest.distance_to(GOJO/PROJECT)<100:
					target = Vector2(old.x,GOJO.y+115)
			var gap := (target-old)/PROJECT
			if not gap.is_zero_approx(): direction = gap.normalized()
			hero.position += gap.limit_length(410*dt)*PROJECT
			if target==destination and gap.length()<=410*dt: destination = Vector2.INF
	hero.position = constrain(hero.position)
	var separation: Vector2 = (hero.position-GOJO)/PROJECT
	if map_index==0 and separation.length()<97:
		hero.position = constrain(GOJO+(separation.normalized() if separation!=Vector2.ZERO else Vector2.DOWN)*97*PROJECT)
		destination = Vector2.INF
	if hero.position==old and destination.is_finite(): destination = Vector2.INF
	if absf(direction.x)>0.01: facing = signf(direction.x)
	hero.scale = Vector2(facing,1)*0.98
	hero.heading = Vector2(direction.x*facing,direction.y)
	var travel: float = ((hero.position-old)/PROJECT).length()
	hero.pose(dt,travel,travel>0 and arts.action<0)

func draw_portal() -> void:
	var portal := $Portal as Node2D
	var pulse := 0.5+0.5*sin(clock*3.5)
	var gold := Color("ffd76c")
	var cream := Color("fff9ce")
	# A low stepped brass disc, viewed at the same tilt as the yard.
	portal.draw_set_transform(Vector2(0,9),0,Vector2(1,0.31))
	portal.draw_circle(Vector2.ZERO,115,Color("502d1750"))
	for i in 12:
		portal.draw_circle(Vector2.ZERO,155-6*i,Color(gold,0.045))
	portal.draw_arc(Vector2.ZERO,122,0,TAU,72,Color(cream,0.75),3,true)
	for i in 13:
		portal.draw_set_transform(Vector2(0,8-i*1.45),0,Vector2(1,0.31))
		var rim := Color("85501c").lerp(gold,i/12.0)
		portal.draw_circle(Vector2.ZERO,98-i*0.56,rim)
		portal.draw_arc(Vector2.ZERO,98-i*0.56,0.65,1.85,36,Color("ffe89f"),3,true)
	portal.draw_circle(Vector2.ZERO,85,Color("d39121"))
	for r in [44,66,78,90]:
		portal.draw_arc(Vector2.ZERO,r,0,TAU,72,cream,3,true)
	for j in 8:
		var a := j*TAU/8+clock*0.5
		var v := Vector2.from_angle(a)
		portal.draw_circle(v*54,5,cream)
		portal.draw_arc(v*20,18,0,TAU,24,cream,3,true)
	portal.draw_set_transform(Vector2.ZERO)
	# Layer translucent columns and tiny sparks over the metal.
	for i in 18:
		portal.draw_set_transform(Vector2(0,-58),0,Vector2(0.55,1.35))
		portal.draw_circle(Vector2.ZERO,144-i*6,Color(cream,0.032+pulse*0.018))
	portal.draw_set_transform(Vector2.ZERO)
	for j in 58:
		var t := fmod(clock*(0.37+0.06*(j%5))+j*0.618,1.0)
		var p := Vector2((79-55*t)*sin(j*13.2+clock),-7-207*t+13*cos(j*9.1))
		var light := Color(cream,(1-t)*0.95)
		portal.draw_circle(p,1+j%3,light)
		if j%5==0:
			portal.draw_line(p-Vector2(6,0),p+Vector2(6,0),light,2)
			portal.draw_line(p-Vector2(0,9),p+Vector2(0,9),light,2)
	var title: String = DESTINATIONS[map_index]
	var anchor := Vector2(-175,-145)
	var label_pos: Vector2 = (get_viewport().canvas_transform*(portal.position+Vector2(0,anchor.y)))/hud.scale
	if label_pos.y<154 and label_pos.x<425:
		anchor.y = 95
	portal.draw_string_outline(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,9,Color("512925"))
	portal.draw_string(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,Color("fff8ed"))

func draw_teacher() -> void:
	if flash>0: $Overlay.draw_rect(Rect2(Vector2.ZERO,MAP_SIZE),Color(0.76,0.98,1,flash*2))
	hud.draw_names($Overlay)
