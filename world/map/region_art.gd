extends RefCounted

const Sheet := preload("res://characters/sprite_atlas.gd")

# Bright beaches share the same sprite palette as the city at night.
static func tint(texture: Texture2D) -> Color:
	match texture.resource_path.get_file():
		"island.png": return Color(0.78, 0.80, 0.83)
		"port.png", "lagoon.png", "town.png", "river.png": return Color(0.90, 0.90, 0.91)
	return Color.WHITE

const PROPS := [preload("res://world/foes/seat.tres"), preload("res://world/foes/exit.tres")]
const TITLES := ["Ghế bị xô lệch", "Cửa thoát hiểm"]

static func draw_clues(g: CampusGame, layer: CanvasItem, rect: Rect2) -> void:
	var mission := g.progress.s05.mission
	if g.map_index != mission.area: return
	var factor := rect.size.x / g.map_size.x
	for i in PROPS.size():
		var prop: Sheet = PROPS[i]
		var feet := rect.position + mission.clue_positions[i] * factor
		layer.draw_texture_rect_region(prop.texture, prop.frame_destination(0, feet, factor), prop.frame_rects[0])

static func way_out(g: CampusGame) -> Vector2:
	if g.dungeons.active: return Vector2.INF
	if g.director.event and g.director.leaving: return g.director.event.way_out
	var inquiry := g.progress.s05
	if g.map_index == inquiry.mission.sewer_area and inquiry.step == inquiry.Step.STAIRS:
		return inquiry.mission.stairs
	return Vector2.INF

static func draw_objectives(hud: CampusHUD) -> void:
	var g := hud.g
	if g.dungeons.active: return
	var point := way_out(g)
	var inquiry := g.progress.s05
	if not point.is_finite() and g.map_index != inquiry.mission.area: return
	var screen := hud.get_global_transform_with_canvas().affine_inverse() * g.get_viewport().canvas_transform
	var lift := Vector2.UP * (8 + 4 * sin(g.clock * 4.0))
	if point.is_finite():
		var center := screen * point
		hud.draw_set_transform(center, 0, Vector2(1, 0.38))
		hud.draw_arc(Vector2.ZERO, 55, 0, TAU, 48, hud.INK, 6, true)
		hud.draw_arc(Vector2.ZERO, 55, 0, TAU, 48, hud.GOLD, 3, true)
		hud.draw_set_transform(Vector2.ZERO)
		hud.atlas.mark(hud, center + lift, 1, 11)
		hud.text("Lối thoát", center + Vector2.UP * 40, 19, hud.GOLD, 5)
	elif inquiry.step == inquiry.Step.INVESTIGATE:
		for i in TITLES.size():
			if inquiry.has_clue(i): continue
			var feet := screen * inquiry.mission.clue_positions[i]
			hud.atlas.mark(hud, feet + lift + Vector2.UP * 118, 1, 10)
			hud.text(TITLES[i], feet + Vector2.UP * 150, 18, hud.GOLD, 5)
