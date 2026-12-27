extends "res://tools/check_classes.gd"
# Temporary test character only. No connection to the user's account.
var game: CampusGame
var seen: Array[int] = []
var hit_count := 0
var held := {}
var recording := false
var output := ""
var speed_min := INF
var shots_in_motion := 0
var last: Vector2
var captures := 0
const FONT := preload("res://world/hud_art/FiraSansCondensed-Bold.ttf")
var strip: Node2D
var at_frame := 0
var click_point := Vector2.INF


func _strip() -> void:
	var white:=Color("fff8e9")
	var warm:=Color("f7c575")
	strip.draw_rect(Rect2(0,0,1024,84),Color("151723f5"))
	var title:="Giữ Space" if at_frame<240 else ("Bấm liên tục" if at_frame<480 else "Bấm chuột để chạy")
	strip.draw_string(FONT,Vector2(26,53),title,HORIZONTAL_ALIGNMENT_LEFT,264,30,white)
	var x:=285
	for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]:
		var active:=bool(held.get(key,false))
		var w:=172 if key==KEY_SPACE else 60
		strip.draw_rect(Rect2(x,13,w,58),warm if active else Color("35394b"))
		strip.draw_string(FONT,Vector2(x,52),"SPACE" if key==KEY_SPACE else OS.get_keycode_string(key),HORIZONTAL_ALIGNMENT_CENTER,w,26,Color("191a26") if active else white)
		x+=w+10
	strip.draw_string(FONT,Vector2(760,52),"%d đòn trúng"%hit_count,HORIZONTAL_ALIGNMENT_RIGHT,235,27,warm)
	if click_point.is_finite():
		var spot:=game.get_viewport().canvas_transform*click_point-strip.position
		strip.draw_arc(spot,22,0,TAU,32,Color("fff6ce"),3,true)
		strip.draw_circle(spot,5,warm)


func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	var args := OS.get_cmdline_user_args()
	recording = not args.is_empty()
	if recording: output=args[0]
	seed(423)
	game = arena(Classes.NOBARA, [Vector2.ZERO])
	game.player_name="Nobara"
	game.arts.started.connect(func(id:int): seen.append(id))
	game.arts.landed.connect(func(_id:int): hit_count += int(game.arts.connected))
	game.hero.position=game.yard.get_center()+Vector2(-225,-145)
	game.targets[0].max_hp=90000
	game.targets[0].hp=90000
	for node in game.get_children():
		if node is Target and node not in game.targets: node.hide()
	game.layout()
	last=game.hero.position
	if not recording:
		game.set_physics_process(true)
		game.targets[0].hp=game.targets[0].max_hp
		root.title="Jujutsu Kaisen • Nobara • WASD + Space • Bản thử"
		return
	strip = Node2D.new()
	var layer := CanvasLayer.new()
	layer.layer=100
	root.add_child(layer)
	strip.position=Vector2(448,874)
	layer.add_child(strip)
	strip.draw.connect(_strip)
	for i in 4: await RenderingServer.frame_post_draw
	for i in (24 if "quick" in args else 640):
		at_frame=i
		var dir:=KEY_S
		var step := i%240
		if step >= 180: dir=KEY_A
		elif step >= 120: dir=KEY_W
		elif step >= 60: dir=KEY_D
		for key in [KEY_W,KEY_A,KEY_S,KEY_D]:
			_key(key,dir==key and i<480)
		if i==480 or i==560:
			click_point=game.yard.get_center()+Vector2(337 if i==480 else -225,-145)
			var click:=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			click.position=game.get_viewport().canvas_transform*click_point
			game._unhandled_input(click)
			check(game.destination.distance_to(click_point)<0.5, "Nhận đúng điểm bấm")
		_key(KEY_SPACE,i<240 or i>=480 or i%7<3)
		game.advance(TICK)
		var speed:=((game.hero.position-last)/game.PROJECT).length()/TICK
		if game.arts.action>=0 and i<480:
			speed_min=minf(speed_min,speed)
			if speed>0.01: shots_in_motion+=1
		last=game.hero.position
		strip.queue_redraw()
		if i%2==0:
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img=img.get_region(Rect2i(448,190,1024,768))
			img.save_jpg(output+"/step%04d.jpg"%captures,0.96)
			captures+=1
		if i%30==0: print("frame=",i," move=",game.hero.position-game.yard.get_center()," attack=",game.arts.action," spd=",speed)
	if "quick" not in args:
		check(speed_min>449.9, "Bước chạy bị khựng")
		check(game.hero.position.distance_to(click_point)<0.5, "Vừa ném vừa đi đến điểm bấm")
		check(hit_count>=24,"Mất nhịp ném")
	for key in held.keys(): _key(key,false)
	print("frames=",captures," attacks=",seen," landed=",hit_count," active walking ticks=",shots_in_motion," min speed=",speed_min)
	layer.free()
	game.free()
	finish()

func _key(code: int, on: bool) -> void:
	if held.get(code,false)==on: return
	held[code]=on
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=on
	Input.parse_input_event(event)
	Input.flush_buffered_events()
