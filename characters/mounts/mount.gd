extends Node2D
# A presentation layer. The stage alone decides when to ride, when to get off and how fast to travel.
const Rider := preload("res://characters/mounts/rider.gd")
const Carriage := Rider.Carriage
const ARRIVE := 0.21
const LEAVE := 0.16
var stage: CampusGame
var rider: Rider
var original: CanvasItem
var active := ""
var elapsed := 0.0
var effort := 0.0
var last_time := 0.0
var last_zone := -1
var garment: Texture2D

func attach(game: CampusGame) -> void:
	stage = game
	name = "Mount"
	hide()
	stage.add_child(self)
	stage.move_child(self, stage.get_node("Sprite").get_index() + 1)
	last_time = game.clock

func _process(_delta: float) -> void:
	var dt := clampf(stage.clock - last_time, 0.0, 0.1)
	last_time = stage.clock
	sync(dt)

func sync(dt: float) -> void:
	if not stage.riding():
		if active:
			active = ""
			elapsed = 0.0
			rider.hide()
			if is_instance_valid(original): original.show()
			original = null
		if visible:
			elapsed += dt
			if elapsed >= LEAVE or stage.map_index != last_zone: hide()
			else: queue_redraw()
		return
	var wardrobe := stage.progress.wardrobe
	var next: String = wardrobe.worn[wardrobe.MOUNT].trim_prefix("mount_")
	var at := stage.hero.position
	var travel := ((at - position) / stage.PROJECT).length()
	if active != next or stage.map_index != last_zone or not is_instance_valid(original):
		if not rider:
			rider = Rider.new(stage.class_id)
			add_child(rider)
		original = stage.megumi.actor if stage.megumi else stage.get_node("Sprite")
		original.hide()
		active = next
		last_zone = stage.map_index
		rider.mount(active)
		rider.show()
		elapsed = 0.0
		effort = 0.0
		travel = 0.0
		show()
	var cloth: Texture2D = stage.hero.get_meta(&"outfit") if stage.hero.has_meta(&"outfit") else null
	if cloth != garment:
		garment = cloth
		rider.wear(garment)
	position = at
	scale.x = stage.movement.facing
	elapsed += dt
	if travel > 120.0: travel = 0.0
	effort = move_toward(effort, 1.0 if travel > 0.01 else 0.0, dt * 7.0)
	var v := rider.vehicle
	var unit := rider.scale.y * v.scale.y
	v.step(travel / unit, dt, effort)
	var lift := 1.0 - smoothstep(0.0, ARRIVE, elapsed)
	var floor_y: float = Carriage.FRAME[active][2]
	rider.position = Vector2(0, (v.seat.y - floor_y) * unit)
	if v.airborne():
		rider.position.y += 4.0 * sin(v.phase * 2.0) + lift * 28.0
		rider.rotation = 0.023 * sin(v.phase) - effort * 0.048
	else:
		rider.rotation = 0.0
	rider.sample(stage.clock, lift)
	queue_redraw()

func _draw() -> void:
	if active:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.115))
		draw_circle(Vector2.ZERO, 82.0, Color(0.055, 0.04, 0.09, 0.18))
		draw_set_transform(Vector2.ZERO)
		if effort > 0.0:
			var flying := rider.vehicle.airborne()
			for i in 5:
				var t := fposmod(elapsed * 2.8 + i * 0.24, 1.0)
				var p := Vector2(-50.0 - t * 88.0, -6.0 - i * 3.0 - sin(PI * t) * 6.0)
				if flying: p.y -= 62.0 + i * 7.0
				var tint := Color(0.49, 0.92, 1.0) if flying else Color(1.0, 0.88, 0.62)
				draw_line(p, p + Vector2(4.0 + t * 20.0, 0), Color(tint, sin(t * PI) * effort * 0.65), 2.0, true)
	var age := elapsed / (ARRIVE if active else LEAVE)
	if age >= 1.0: return
	for i in 10:
		var axis := Vector2.from_angle(i * TAU / 10)
		var sparkle := axis * Vector2(52, 26) * (age + 0.4) - Vector2(0, 26)
		draw_line(sparkle, sparkle + axis * 12.0, Color(1.0, 0.84, 0.49, 1.0 - age), 2.5, true)
