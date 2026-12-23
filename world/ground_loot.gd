extends Node2D

const Art := preload("res://world/hud_art.gd")
const Gear := preload("res://world/hunt_equipment.gd")
const Economy := preload("res://world/hunt_economy.gd")
const Progress := preload("res://world/hunt_progress.gd")
const Auto := preload("res://world/campus_auto_combat.gd")
const RADIUS := 68.0
const LAND_TIME := 0.28
const LIFETIME := 45.0

class Pile:
	var point: Vector2
	var items: Dictionary
	var age := 0.0
	var warned := false

var piles: Array[Pile] = []
var reserved: Array[String] = []
var projection: Vector2

func _init(project: Vector2) -> void:
	projection = project
	name = "GroundLoot"
	z_index = 2

func clear() -> void:
	piles.clear()
	reserved.clear()
	queue_redraw()

func drop(point: Vector2, items: Dictionary) -> void:
	if items.is_empty():
		return
	var pile := Pile.new()
	pile.point = point
	pile.items = items
	for id in items:
		if Gear.ITEMS.has(id):
			reserved.append(id)
	piles.append(pile)
	queue_redraw()

func tick(dt: float) -> void:
	if piles.is_empty():
		return
	for i in range(piles.size() - 1, -1, -1):
		var pile := piles[i]
		pile.age += dt
		if pile.age >= LIFETIME:
			for id in pile.items:
				if Gear.ITEMS.has(id):
					reserved.erase(id)
			piles.remove_at(i)
	queue_redraw()

func _can_take(id: String, progress: Progress) -> bool:
	if id == Economy.YEN:
		return true
	if Gear.ITEMS.has(id):
		return id not in progress.gear.owned and progress.used_slots < progress.bag_capacity
	return progress.can_add_stack(id)

func allowed(id: String, controller: Auto) -> bool:
	if not controller or not controller.enabled: return true
	if id == Economy.YEN: return controller.options.yen
	return controller.options.gear if Gear.ITEMS.has(id) else controller.options.materials

func nearest(origin: Vector2, progress: Progress, controller: Auto = null) -> Vector2:
	var best := Vector2.INF
	var distance := INF
	for pile in piles:
		if controller and not controller.contains(pile.point): continue
		var d := ((pile.point - origin) / projection).length_squared()
		if d >= distance:
			continue
		for id in pile.items:
			if allowed(id, controller) and _can_take(id, progress):
				distance = d
				best = pile.point
				break
	return best

# Only items actually received leave the ground. The stage checkpoints the batch.
func collect(origin: Vector2, progress: Progress, notify: Callable, controller: Auto = null) -> bool:
	var notes := PackedStringArray()
	var full := false
	for i in range(piles.size() - 1, -1, -1):
		var pile := piles[i]
		if pile.age < LAND_TIME or ((pile.point - origin) / projection).length_squared() > RADIUS * RADIUS:
			continue
		for id in pile.items.keys():
			if not allowed(id, controller) or (controller and not controller.contains(pile.point)): continue
			if not _can_take(id, progress):
				if not pile.warned:
					full = true
					pile.warned = true
				continue
			var quantity: int = pile.items[id]
			if id == Economy.YEN:
				progress.yen += quantity
				notes.append("+%d Yên" % quantity)
			elif Gear.ITEMS.has(id):
				progress.gear.owned.append(id)
				reserved.erase(id)
				notes.insert(0, Gear.ITEMS[id].name)
			else:
				progress.inventory[id] = progress.inventory.get(id, 0) + quantity
				notes.append("+%d %s" % [quantity, "đá" if id == Economy.STONE else "mảnh"])
			pile.items.erase(id)
		if pile.items.is_empty():
			piles.remove_at(i)
	var changed := not notes.is_empty()
	if notes.size() > 3 or (full and notes.size() > 2):
		notes = PackedStringArray([notes[0], "+%d phần thưởng khác" % (notes.size() - 1)])
	if full:
		notes.append("Túi đầy")
	if not notes.is_empty():
		notify.call("  ·  ".join(notes))
		queue_redraw()
	return changed

func _draw() -> void:
	for pile in piles:
		var t := minf(1.0, pile.age / LAND_TIME)
		var lift := 24.0 + 38.0 * sin(PI * t) + 3.0 * sin(pile.age * 4.0)
		var x := -22.0 * (pile.items.size() - 1)
		for id in pile.items:
			var ground := pile.point + Vector2(x * t, 0)
			var center := ground - Vector2(0, lift)
			var color := Color("ffcf65")
			if Gear.ITEMS.has(id):
				color = Gear.rarity(id).color
			elif id == Economy.STONE:
				color = Color("4ce4d4")
			elif id == Economy.SHARD:
				color = Color("caa1ff")
			draw_set_transform(ground, 0, Vector2(1, 0.28))
			draw_circle(Vector2.ZERO, 23, Color("21162b90"), true, -1, true)
			draw_arc(Vector2.ZERO, 20, 0, TAU, 32, color, 2.5, true)
			draw_set_transform(Vector2.ZERO)
			draw_circle(center, 22, Color(color, 0.20), true, -1, true)
			draw_circle(center, 19, Color("281c29df"), true, -1, true)
			draw_arc(center, 19, 0, TAU, 36, color, 1.5, true)
			Art.item(self, id, center, 36)
			x += 44
