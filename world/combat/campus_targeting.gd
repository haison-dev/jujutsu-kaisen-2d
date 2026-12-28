extends RefCounted

# The HUD, melee and Auto share one marker. A manual lock can survive a
# movement override without enabling pursuit or blocking encounter respawns.
var index := -1
var manual := false
# Auto may retry settled enemies, but never walk up to an optional world boss.
var manual_only: Node2D
var _projection: Vector2

func _init(projection: Vector2) -> void:
	_projection = projection

func nearest(targets: Array, origin: Vector2, skip := {}, anchor := Vector2.ZERO, radius := 0) -> int:
	var closest := -1
	var distance := INF
	for i in targets.size():
		if i in skip or targets[i].hp <= 0 or targets[i] == manual_only: continue
		if radius > 0 and not in_range(targets[i].position, anchor, radius): continue
		var gap: Vector2 = (targets[i].position - origin) / _projection
		if gap.length_squared() < distance:
			distance = gap.length_squared()
			closest = i
	return closest

# The optional world boss while Auto is on, until the player picks it.
func spared() -> Node2D:
	return null if manual_only == null or (manual and manual_only.selected) else manual_only

func in_range(point: Vector2, anchor: Vector2, radius: int) -> bool:
	return ((point - anchor) / _projection).length_squared() <= radius * radius

func next_visible(targets: Array, origin: Vector2, view: Rect2) -> int:
	var candidates: Array[int] = []
	var distances := {}
	for i in targets.size():
		var actor = targets[i]
		if actor.hp <= 0 or not actor.visible or not view.has_point(actor.position):
			continue
		var gap: Vector2 = (actor.position - origin) / _projection
		distances[i] = gap.length_squared()
		candidates.append(i)
	if candidates.is_empty(): return -1
	candidates.sort_custom(func(a, b):
		return a < b if distances[a] == distances[b] else distances[a] < distances[b])
	return candidates[(candidates.find(index) + 1) % candidates.size()]

func select(id: int, targets: Array, by_player := false) -> void:
	if index >= 0 and index != id:
		targets[index].selected = false
		targets[index].queue_redraw()
	index = id
	manual = by_player and id >= 0
	if index >= 0:
		targets[index].selected = true
		targets[index].queue_redraw()
