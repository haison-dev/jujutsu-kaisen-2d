extends Node2D

var destination := Vector2.INF
var facing := -1.0
var zoom := 1.0
var closeup := false
var bones := false
var area: Rect2
@export var actor_path: NodePath = ^"Swordsman"
@onready var hero := get_node(actor_path)

func _ready() -> void:
	get_viewport().size_changed.connect(layout)
	$Overlay.draw.connect(draw_bones)
	layout()

func layout() -> void:
	var size := get_viewport_rect().size
	$Snow.position = size/2
	$Snow.scale = Vector2.ONE*maxf(size.x/$Snow.texture.get_width(),size.y/$Snow.texture.get_height())
	area = Rect2(size*Vector2(0.08,0.43),size*Vector2(0.84,0.49))
	hero.position = size*Vector2(0.5,0.59)
	destination = Vector2.INF

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_SPACE: closeup = not closeup
			KEY_B: bones = not bones
			KEY_J, KEY_ENTER: hero.arts.cast(0)
			KEY_1, KEY_K: hero.arts.cast(1)
			KEY_2, KEY_L: hero.arts.cast(2)
			KEY_3, KEY_U: hero.arts.cast(3)
			KEY_4, KEY_I: hero.arts.cast(4)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: destination = (get_viewport().canvas_transform.affine_inverse()*event.position).clamp(area.position,area.end)
		if event.button_index==MOUSE_BUTTON_RIGHT: closeup = not closeup
	if event is InputEventScreenTouch and event.pressed:
		destination = (get_viewport().canvas_transform.affine_inverse()*event.position).clamp(area.position,area.end)

func _physics_process(dt: float) -> void:
	var axis := Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
	var before: Vector2 = hero.position
	if hero.arts.action>=0:
		destination = Vector2.INF
		if hero.arts.action==3:
			hero.position.x += hero.arts.dash_step(dt)*facing
	elif axis!=Vector2.ZERO:
		destination = Vector2.INF
		hero.position += axis*310*dt
	elif destination.is_finite():
		hero.position = before.move_toward(destination,310*dt)
		if hero.position==destination: destination = Vector2.INF
	hero.position = hero.position.clamp(area.position,area.end)
	var step: Vector2 = hero.position-before
	if absf(step.x)>0.01: facing = signf(step.x)
	hero.scale.x = facing
	hero.pose(dt,step.length(),step.length()>0 and hero.arts.action<0)
	zoom = lerpf(zoom,3.55 if closeup else 1.0,1.0-exp(-dt*12))
	var pivot: Vector2 = hero.position-Vector2(0,91)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*zoom,0,(get_viewport_rect().size/2-pivot)*(zoom-1.0)/2.55+pivot*(1-zoom))
	$Overlay.queue_redraw()

func draw_bones() -> void:
	if not bones: return
	for index in hero.get_bone_count():
		var joint: Bone2D = hero.get_bone(index)
		if joint.get_parent() is Bone2D:
			$Overlay.draw_line(joint.get_parent().global_position,joint.global_position,Color("0c2939"),2.4,true)
			$Overlay.draw_line(joint.get_parent().global_position,joint.global_position,Color("6dfaff"),1.2,true)
		$Overlay.draw_circle(joint.global_position,2,Color("ffca47"),true,-1,true)
		if joint.has_method("tip") and not joint.points.is_empty():
			var path := PackedVector2Array([joint.global_position])
			for i in range(20,2*int(joint.length)+20,4):
				path.append(joint.to_global((joint.points[i]+joint.points[i+1])*0.5))
			path.append(joint.to_global(joint.tip()))
			$Overlay.draw_polyline(path,Color("0c2939"),2.4,true)
			$Overlay.draw_polyline(path,Color("6dfaff"),1.2,true)
