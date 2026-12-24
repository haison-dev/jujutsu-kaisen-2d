extends RefCounted

const FRAME := preload("res://world/hud_art/frame.png")
const Gear := preload("res://world/hunt_equipment.gd")
const Effect := preload("res://world/gear_effect.gd")
const CONTROLS := preload("res://world/hud_art/controls.png")
const SOCKET_GEM := preload("res://world/hud_art/socket_gem.png")

const PAPER := Rect2(20, 58, 1216, 278)
const GOLD := Rect2(14, 350, 1226, 268)
const RED := Rect2(14, 635, 1226, 276)
const PLUM := Rect2(14, 926, 1226, 287)

# Atlas positions are independent of bag order, rarity and prices.
const SHEETS := [
	{"texture": preload("res://world/hud_art/character_slots.svg"), "grid": Vector2(3,1),
		"cells": {"collection_outfit": Vector2.ZERO, "collection_mount": Vector2.RIGHT, "collection_title": Vector2(2,0)}},
	{"texture": preload("res://world/hud_art/yen.png"), "grid": Vector2.ONE, "cells": {"yen": Vector2.ZERO}},
	{"texture": preload("res://world/hud_art/equipment.png"), "grid": Vector2(4,4), "cells": {
		"wraps": Vector2(0,0), "jacket": Vector2(1,0), "amulet": Vector2(2,0), "gauntlets": Vector2(3,0),
		"mantle": Vector2(0,1), "seal": Vector2(1,1), "headband": Vector2(2,1), "tabi": Vector2(3,1),
		"jade_ring": Vector2(0,2), "tengu": Vector2(1,2), "wing_boots": Vector2(2,2), "ruby_ring": Vector2(3,2),
		"fox_charm": Vector2(0,3), "moon_ring": Vector2(1,3), "guardian_armor": Vector2(2,3), "lotus_glove": Vector2(3,3),
	}},
	{"texture": preload("res://world/hud_art/supplies.png"), "grid": Vector2(3,3), "cells": {
		"hp_potion": Vector2(0,0), "ce_potion": Vector2(1,0), "curse_shard": Vector2(2,0),
		"bamboo_charm_fragment": Vector2(0,1), "bag_upgrade": Vector2(1,1), "revival_charm": Vector2(2,1),
		"enhancement_stone": Vector2(0,2), "cloud_imprint": Vector2(1,2), "glasses_imprint": Vector2(2,2),
	}},
]

static func control(hud: CanvasItem, box: Rect2, region: Rect2) -> void:
	hud.draw_texture_rect_region(CONTROLS, box, region)

# Stretch only the quiet center so the clouds stay clear of text on wide rows.
static func card(hud: CanvasItem, box: Rect2) -> void:
	const EDGE := 56
	const SOURCE_EDGE := 344
	var edge_size := Vector2(EDGE, box.size.y)
	var source_size := Vector2(SOURCE_EDGE, PAPER.size.y)
	control(hud, Rect2(box.position, edge_size), Rect2(PAPER.position, source_size))
	control(hud, box.grow_individual(1 - EDGE, 0, 1 - EDGE, 0),
		PAPER.grow_individual(-SOURCE_EDGE, 0, -SOURCE_EDGE, 0))
	control(hud, Rect2(box.end - edge_size, edge_size), Rect2(PAPER.end - source_size, source_size))

static func item(hud: CanvasItem, id: String, center: Vector2, side: float, tint := Color.WHITE) -> void:
	if Gear.is_gear(id): id = Gear.template(id)
	var size := Vector2.ONE * side
	if Gear.GEMS.is_gem(id):
		hud.draw_texture_rect(SOCKET_GEM, Rect2(center - size * 0.5, size), false, Gear.GEMS.color_of(id) * tint)
		return
	for sheet in SHEETS:
		if sheet.cells.has(id):
			var cell: Vector2 = sheet.texture.get_size() / sheet.grid
			var source := Rect2(sheet.cells[id] * cell, cell).grow(-2)
			hud.draw_texture_rect_region(sheet.texture, Rect2(center - size * 0.5, size), source, tint)
			return

static func tile(hud: CampusHUD, id: String, center: Vector2, tint: Color, side: float, seconds := 0.0) -> void:
	var box := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var gear := Gear.is_gear(id)
	if gear:
		tint = Gear.rarity(id).color
	hud.paper(box, Color("24191c"), 7, Color("956031"))
	hud.paper(box.grow(-4), Color("281b21").lerp(tint,0.32 if gear else 0.14), 4, tint)
	if not id.is_empty():
		item(hud, id, center, side - 11)
	var level: int = hud.g.progress.gear.levels.get(id, 0)
	if level > 0:
		Effect.draw(hud, box, level, seconds)
