extends SceneTree

func _initialize():
	run.call_deferred()

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_diagonals(stage):
	for horizontal in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		var x := -1 if horizontal in [KEY_A,KEY_LEFT] else 1
		for vertical in ([KEY_W,KEY_S] if horizontal in [KEY_A,KEY_D] else [KEY_UP,KEY_DOWN]):
			var y := -1 if vertical in [KEY_W,KEY_UP] else 1
			stage.hero.position = stage.SPAWN
			key(vertical,true)
			key(horizontal,true)
			for i in 12: stage._physics_process(1.0/60)
			var delta: Vector2 = (stage.hero.position-stage.SPAWN)/stage.PROJECT
			assert(delta.distance_to(Vector2(x,y).normalized()*82.0)<0.01)
			assert(signf(stage.hero.scale.x)==x)
			key(horizontal,false)
			assert(stage.input_axis()==Vector2(0,y))
			key(vertical,false)
			assert(stage.input_axis()==Vector2.ZERO)
	stage.hero.position = stage.SPAWN
	print("OK: WASD and arrows, diagonal movement, speed, facing and key release")

func click_at(stage, point: Vector2, button:=MOUSE_BUTTON_LEFT):
	var event := InputEventMouseButton.new()
	event.position = point*stage.hud.scale
	event.button_index = button
	for state in [true,false]:
		event.pressed = state
		stage._unhandled_input(event)

func run():
	var stage = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(stage)
	stage.set_physics_process(false)
	await process_frame
	stage._physics_process(1.0/60)
	assert(stage.has_node("Interface/HUD") and not stage.has_node("Field"))
	await snap("campus")
	var hud = stage.hud
	for slot in range(1,5):
		var pos: Vector2 = hud.skill_center(slot)
		assert(is_equal_approx(pos.distance_to(hud.skill_center(0)),hud.ARC_RADIUS))
		assert(hud.over_skill(slot,hud.key_rect(slot).get_center()))
		assert(Rect2(Vector2.ZERO,hud.size_ui()).encloses(hud.key_rect(slot)))
		if slot>1:
			assert(is_equal_approx(pos.distance_to(hud.skill_center(slot-1)),2*hud.ARC_RADIUS*sin(deg_to_rad(hud.ARC_STEP/2))))
	print("OK: radial alignment and key hit areas")
	for old_key in [KEY_J,KEY_ENTER]:
		key(old_key,true)
		stage._physics_process(1.0/60)
		key(old_key,false)
		assert(stage.hero.action==-1)
	key(KEY_SPACE,true)
	var combo_frames := {}
	for frame in 52:
		stage._physics_process(1.0/60)
		if stage.hero.action>=0: combo_frames[stage.hero.action] = true
		if frame==8:
			await snap("punch")
			# Window focus changes during capture can release simulated keys.
			if not Input.is_key_pressed(KEY_SPACE): key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	for frame in 35: stage._physics_process(1.0/60)
	assert(combo_frames.keys()==[0,1,2] and stage.hero.action==-1)
	print("OK: Space combo, release and removed bindings")
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for j in 48:
		stage._physics_process(1.0/60)
		assert(stage.hero.position==Vector2(1030,510))
		if j==10: await snap("static")
	stage.hero.position = stage.GOJO-Vector2(289,12)
	stage._physics_process(1.0/60)
	await snap("house")
	stage.hero.position = stage.SPAWN
	stage._physics_process(1.0/60)
	var atlas = stage.hud.atlas
	var arrow: Vector2 = stage.hud.minimap().position+Vector2(15,-17)
	click_at(stage,arrow)
	assert(stage.hud.collapsed)
	click_at(stage,arrow)
	assert(not stage.hud.collapsed)
	click_at(stage,arrow+Vector2(90,0))
	assert(atlas.visible)
	await snap("local")
	click_at(stage,atlas.position+atlas.AREA.get_center(),MOUSE_BUTTON_WHEEL_UP)
	assert(atlas.zoom>1)
	click_at(stage,atlas.position+atlas.TABS[1].get_center())
	assert(atlas.world)
	await snap("world")
	click_at(stage,atlas.position+atlas.AREA.position+atlas.AREA.size*atlas.LANDMARKS[1])
	assert(not atlas.visible and stage.destination==stage.GATES[0])
	stage.hero.position = stage.GOJO-Vector2(220,0)
	for i in 300: stage._physics_process(1.0/60)
	assert(stage.map_index==1)
	atlas.open_map(true)
	atlas.go_to(0)
	for i in 100: stage._physics_process(1.0/60)
	assert(stage.map_index==0)
	stage.hero.position = stage.SPAWN
	stage.destination = Vector2.INF
	atlas.open_map()
	click_at(stage,atlas.position+atlas.LINKS[0].get_center())
	assert(stage.approaching)
	stage.approaching = false
	stage.destination = Vector2.INF
	check_diagonals(stage)
	for side in [-1,1]:
		stage.destination = stage.hero.position + Vector2(60*side,0)
		for i in 12: stage._physics_process(1.0/60)
		for vertical in [-1,1]:
			var start: Vector2 = stage.hero.position
			stage.destination = start + Vector2(0,120*vertical)
			for i in 15: stage._physics_process(1.0/60)
			assert(signf(stage.hero.scale.x)==side)
			assert(stage.hero.position.x==start.x and signf(stage.hero.position.y-start.y)==vertical)
			assert(stage.hero.frame in [4,5,6,7])
			await snap("move%d_%d" % [side,vertical])
			for i in 16: stage._physics_process(1.0/60)
			assert(signf(stage.hero.scale.x)==side and stage.hero.frame==0)
	var initial := root.canvas_transform
	var width: float = stage.get_viewport_rect().size.x/initial.x.x
	var screen: Vector2 = stage.get_viewport_rect().size
	assert(is_equal_approx(width,minf(stage.MAP_SIZE.x,stage.VIEW_HEIGHT*screen.aspect())))
	assert(absf(stage.YARD.size.x/(stage.VIEW_HEIGHT*16.0/9.0)-1.31)<0.01)
	stage.destination = stage.constrain(Vector2(stage.hero.position.x,stage.MAP_SIZE.y))
	for i in 260: stage._physics_process(1.0/60)
	assert(stage.hero.position.y==stage.YARD.end.y)
	assert(root.canvas_transform.origin.y<initial.origin.y)
	await snap("pond")
	for corner in [Vector2.ZERO,stage.MAP_SIZE]:
		assert(stage.constrain(corner)==(stage.YARD.position if corner==Vector2.ZERO else Vector2(3324,1550)))
	stage.destination = stage.GATES[0]-Vector2(345,0)
	for i in 370: stage._physics_process(1.0/60)
	assert(stage.map_index==0 and root.canvas_transform.origin.x<initial.origin.x)
	await snap("exit")
	var event := InputEventMouseButton.new()
	event.position = root.canvas_transform*(stage.GATES[0]-Vector2(0,55))
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	stage._unhandled_input(event)
	for i in 120: stage._physics_process(1.0/60)
	assert(stage.map_index==1 and not stage.get_node("Gojo").visible)
	await snap("bamboo")
	atlas.open_map()
	await snap("bmap")
	click_at(stage,atlas.position+atlas.CLOSE)
	assert(not atlas.visible)
	assert(root.canvas_transform.x==initial.x)
	var arrival: Vector2 = stage.hero.position
	for y in [stage.YARD.position.y,stage.YARD.end.y]:
		stage.destination = Vector2(arrival.x+250,y)
		for i in 300: stage._physics_process(1.0/60)
		assert(stage.hero.position.y==y)
		if y==stage.YARD.position.y:
			assert(root.canvas_transform.origin.y==0)
			await snap("btop")
		else:
			assert(root.canvas_transform.origin.y==roundf(screen.y-stage.MAP_SIZE.y*initial.x.x))
			await snap("bstream")
	for corner in [Vector2.ZERO,stage.MAP_SIZE]:
		assert(stage.constrain(corner)==(stage.YARD.position if corner==Vector2.ZERO else Vector2(3324,1550)))
	print("OK: shared map bounds, camera scale and vertical scrolling")
	stage.destination = stage.GATES[1]
	for i in 240: stage._physics_process(1.0/60)
	assert(stage.map_index==0 and stage.get_node("Gojo").visible)
	assert(stage.hero.position.distance_to(stage.GATES[0])>200)
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	for i in 320: stage._physics_process(1.0/60)
	assert(stage.dialogue and stage.near_teacher())
	await snap("dialogue")
	event.position = stage.hud.close_at()*stage.hud.scale
	stage._unhandled_input(event)
	assert(not stage.dialogue)
	stage.hero.position = stage.GOJO+Vector2(145,0)
	stage._physics_process(1.0/60)
	await snap("scale")
	event.position = root.canvas_transform*(stage.GOJO-Vector2(0,100))
	stage._unhandled_input(event)
	assert(stage.dialogue)
	event.position = stage.hud.choice().get_center()*stage.hud.scale
	stage._unhandled_input(event)
	assert(stage.map_index==0 and not stage.dialogue)
	for i in 160: stage._physics_process(1.0/60)
	stage.cast(3)
	for i in 45:
		stage._physics_process(1.0/60)
		assert(not stage.hero.connected and stage.hit_pause==0)
	var entry: Vector2 = stage.hero.position
	var origin: Vector2 = stage.POST-Vector2(130,0)
	for slot in [1,2,3]:
		event.position = stage.hud.skill_center(slot)*stage.hud.scale
		stage._unhandled_input(event)
		for i in 50:
			stage._physics_process(1.0/60)
			if slot==1:
				assert(stage.hero.position==(entry if i<4 else origin))
				if i==9: await snap("blink")
				if i==1: key(KEY_D,true)
				if i==3: await snap("flash")
				if i==26: await snap("finish")
				if i==18:
					assert(stage.hero.vanished() and stage.hero.connected)
					await snap("slash")
				if i==37:
					assert(not stage.hero.vanished())
					key(KEY_D,false)
				if i==46: await snap("return")
			if slot==2 and i==16: await snap("physical")
			if slot==2 and i==27: await snap("pulse")
			if slot==3 and i==24: await snap("storm")
			if slot==2 and i==14: assert(stage.targets[0].echo_timer>0 and stage.targets[0].flash>0)
			if slot==2 and i==25:
				assert(stage.targets[0].echo_timer<=0 and stage.targets[0].flash>0)
				await snap("echo")
			if slot==3 and i==17:
				assert(stage.hit_pause>0 and stage.hero.connected)
				await snap("black")
	assert(stage.training==3)
	stage.cast(4)
	for i in 46:
		stage._physics_process(1.0/60)
		if i==30: await snap("aura")
	assert(stage.hero.buff>0)
	stage.hero.position = stage.POST+Vector2(410,40)
	stage.cast(1)
	for i in 48: stage._physics_process(1.0/60)
	assert(stage.hero.position==stage.POST+Vector2(130,0) and stage.hero.scale.x<0)
	stage.hero.position = Vector2(1030,510)
	stage.cast(1)
	for i in 48: stage._physics_process(1.0/60)
	assert(stage.hero.position==Vector2(1030,510) and not stage.hero.connected)
	stage.hero.position = origin
	print("OK: stationary, left and right blink, range and buff")
	var choice := {0:origin+Vector2(450,0),1:origin-Vector2(315,0),2:origin+Vector2(0,280)}
	var look: Vector2 = stage.hero.blink_to_nearest(choice,stage.PROJECT,stage.constrain,1)
	assert(look==Vector2.LEFT and stage.hero.cut_ids[0]==1)
	assert(stage.hero.position==origin-Vector2(185,0))
	stage.hero.position = origin
	var targets := {}
	for i in 6:
		targets[i] = origin+Vector2.from_angle(i)*stage.PROJECT*(300-i*45)
	stage.hero.cast(1)
	stage.hero.aim_cuts(targets,stage.PROJECT)
	assert(stage.hero.cut_ids==[5,4,3,2])
	var hits := []
	for i in 45:
		stage.hero.pose(1.0/60,0,false)
		var id: int = stage.hero.next_cut()
		if id>=0: hits.append(id)
	assert(hits==[5,4,3,2] and not stage.hero.vanished())
	stage.hero.aim_cuts({1:origin+Vector2(0,500)},stage.PROJECT)
	assert(stage.hero.cut_ids.is_empty() and stage.hero.cut_offsets.size()==4)
	print("OK: four nearest targets, one hit each, range cutoff")
	print("OK: travel, facing, NPC approach, close, map selection and training buttons")
	await check_punch(stage)
	await check_auto(stage)
	await check_forest(stage)
	quit()

func check_forest(stage):
	stage.transfer()
	assert(stage.targets.size()==13 and stage.targets.back().boss)
	stage.hero.position = stage.BOSS_HOME-Vector2(360,0)
	for i in 30: stage._physics_process(1.0/60)
	await snap("boss")
	var boss = stage.targets.back()
	for i in 115: stage._physics_process(1.0/60)
	assert(boss.moving and boss.position.x<stage.BOSS_HOME.x)
	await snap("walk")
	for i in 42: stage._physics_process(1.0/60)
	assert(boss.charging>0 and boss.mark==stage.hero.position)
	await snap("charge")
	stage.hero.position.y += 160
	for i in 35: stage._physics_process(1.0/60)
	assert(boss.recovery>0 and stage.life==stage.max_life)
	await snap("slam")
	stage.load_ground()
	stage.hero.position = stage.BOSS_HOME-Vector2(128,0)
	for i in 215: stage._physics_process(1.0/60)
	assert(stage.life<stage.max_life)
	stage.life = 1
	for i in 240:
		stage._physics_process(1.0/60)
		if stage.map_index==0: break
	assert(stage.map_index==0 and stage.life==stage.max_life)
	stage.transfer()
	stage.toggle_auto()
	for i in 7800:
		stage._physics_process(1.0/60)
		if stage.auto_target<0: break
	print("Forest: ",stage.map_index," left ",stage.live_targets().size()," life ",stage.life," at ",stage.hero.position)
	assert(stage.map_index==1 and stage.live_targets().is_empty())
	assert(stage.auto_enabled and stage.auto_target==-1)
	for i in 600: stage._physics_process(1.0/60)
	assert(stage.auto_enabled and stage.live_targets().is_empty())
	await snap("waiting")
	for i in 400:
		stage._physics_process(1.0/60)
		if stage.auto_target>=0: break
	assert(stage.auto_enabled and stage.auto_target>=0 and stage.live_targets().size()==13)
	for i in 180: stage._physics_process(1.0/60)
	assert(stage.targets.any(func(enemy): return enemy.hp<enemy.max_hp))
	await snap("resume")
	stage.toggle_auto()
	assert(not stage.auto_enabled and stage.auto_target==-1)
	print("OK: forest boss, defeat, clear and respawn")

func check_auto(stage):
	stage.load_ground()
	assert(stage.targets.size()==6)
	stage.energy = 100
	stage.hero.buff = 0
	stage.training = 1
	stage.hero.position = Vector2(3100,1390)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_target==5)
	stage._physics_process(1.0/60)
	assert(stage.destination.is_finite())
	key(KEY_D,true)
	stage._physics_process(1.0/60)
	key(KEY_D,false)
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.POST-Vector2(390,0)
	click_at(stage,stage.hud.auto_center())
	assert(stage.auto_target==0)
	var actions := {}
	var second := false
	for tick in 5400:
		stage._physics_process(1.0/60)
		actions[stage.hero.action] = true
		if tick==105: await snap("auto")
		if stage.auto_target>0: second = true
		if stage.auto_target<0: break
	assert(second and stage.auto_target==-1 and stage.live_targets().is_empty())
	assert(stage.training==3)
	for action in 7: assert(actions.has(action))
	assert(stage.auto_enabled)
	click_at(stage,stage.hud.auto_center())
	assert(not stage.auto_enabled)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(stage.auto_enabled and stage.auto_target==-1)
	key(KEY_Q,true)
	key(KEY_Q,false)
	assert(not stage.auto_enabled)
	for tick in 450: stage._physics_process(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1 and stage.live_targets().size()==6)
	stage.hero.position = Vector2(3100,1390)
	var button: Vector2 = stage.hud.auto_center()
	click_at(stage,button)
	stage._physics_process(1.0/60)
	assert(stage.destination.is_finite())
	click_at(stage,button)
	assert(stage.auto_target==-1 and not stage.destination.is_finite())
	stage.hero.position = stage.POST-Vector2(130,0)
	stage.energy = 0
	click_at(stage,button)
	stage._physics_process(1.0/60)
	assert(stage.hero.action in [0,1,2])
	key(KEY_Q,true)
	key(KEY_Q,false)
	for tick in 45: stage._physics_process(1.0/60)
	assert(stage.auto_target==-1 and stage.hero.action==-1)
	print("OK: button cancels travel, empty energy fallback and Q stop")
	print("OK: Auto toggle, movement override, full kit, retarget, stop and reset")

func check_punch(stage):
	stage.hero.buff = 0
	var sheet := Image.create(1440,630,false,Image.FORMAT_RGBA8)
	for row in 3:
		var side := -1 if row==2 else 1
		stage.hero.position = stage.POST-Vector2(130*side if row>0 else 400,0)
		stage.direction = Vector2(side,0)
		stage.energy = 100
		stage.cast(3)
		var frames := {}
		var ticks := [2,7,11,14,17,25] if row==0 else [2,7,11,14,17,31]
		for tick in range(1,51):
			stage._physics_process(1.0/60)
			if stage.hero.action==5:
				frames[stage.hero.frame] = true
			if tick==17:
				assert(stage.hero.connected==(row>0))
				assert(stage.hero.frame==4 and stage.hero.scale.x*side>0)
			if tick not in ticks or DisplayServer.get_name()=="headless": continue
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var at: Vector2 = root.canvas_transform*stage.hero.position
			var extent := Vector2(240,210)*root.canvas_transform.x.x
			var rect := Rect2(at-extent*Vector2(0.41 if side>0 else 0.59,0.90),extent)
			var cell := img.get_region(Rect2i(rect))
			cell.resize(240,210,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cell,Rect2i(0,0,240,210),Vector2i(ticks.find(tick)*240,row*210))
		assert(frames.size()==6 and stage.hero.action==-1)
	if DisplayServer.get_name()!="headless":
		sheet.save_png(OS.get_environment("TEMP")+"/huntpunchposes.png")
	print("OK: six punch poses, miss and contact in both directions")

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	if tag=="scale":
		img = img.get_region(Rect2i(640,110,510,413))
	else:
		img.resize(1120,630,Image.INTERPOLATE_NEAREST)
	img.save_png(OS.get_environment("TEMP")+"/hunt"+tag+".png")
