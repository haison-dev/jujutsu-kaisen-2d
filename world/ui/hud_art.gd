extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Wardrobe := preload("res://world/progression/wardrobe.gd")
static var _collection: Dictionary[String, Texture2D] = {}
const Effect := preload("res://world/equipment/gear_effect.gd")
const SOCKET_GEM := preload("res://world/ui/art/socket_gem.png")
const CHESTS := {
	"chest_1": preload("res://world/ui/inventory/chests/chest_1.png"),
	"chest_2": preload("res://world/ui/inventory/chests/chest_2.png"),
	"chest_3": preload("res://world/ui/inventory/chests/chest_3.png"),
	"chest_4": preload("res://world/ui/inventory/chests/chest_4.png"),
	"chest_5": preload("res://world/ui/inventory/chests/chest_5.png"),
	"chest_6": preload("res://world/ui/inventory/chests/chest_6.png"),
	"chest_7": preload("res://world/ui/inventory/chests/chest_7.png"),
	"chest_8": preload("res://world/ui/inventory/chests/chest_8.png"),
}

const SHOP_GEAR := preload("res://world/ui/art/shop_gear.png")
const SHOP_ROWS := [&"brawler", &"summoner", &"caster", &"guardian"]

# Atlas positions are independent of bag order, rarity and prices.
const SHEETS := [
	{"texture": preload("res://world/ui/art/character_slots.svg"), "grid": Vector2(3,1),
		"cells": {"collection_outfit": Vector2.ZERO, "collection_mount": Vector2.RIGHT, "collection_title": Vector2(2,0)}},
	{"texture": preload("res://world/ui/art/yen.png"), "grid": Vector2.ONE, "cells": {"yen": Vector2.ZERO}},
	{"texture": preload("res://world/ui/art/equipment.png"), "grid": Vector2(4,4), "cells": {
		"wraps": Vector2(0,0), "jacket": Vector2(1,0), "amulet": Vector2(2,0), "gauntlets": Vector2(3,0),
		"mantle": Vector2(0,1), "seal": Vector2(1,1), "headband": Vector2(2,1), "tabi": Vector2(3,1),
		"jade_ring": Vector2(0,2), "tengu": Vector2(1,2), "wing_boots": Vector2(2,2), "ruby_ring": Vector2(3,2),
		"fox_charm": Vector2(0,3), "moon_ring": Vector2(1,3), "guardian_armor": Vector2(2,3), "lotus_glove": Vector2(3,3),
	}},
	{"texture": preload("res://world/ui/art/supplies.png"), "grid": Vector2(3,3), "cells": {
		"hp_potion": Vector2(0,0), "ce_potion": Vector2(1,0), "curse_shard": Vector2(2,0),
		"bamboo_charm_fragment": Vector2(0,1), "bag_upgrade": Vector2(1,1), "revival_charm": Vector2(2,1),
		"enhancement_stone": Vector2(0,2), "cloud_imprint": Vector2(1,2), "glasses_imprint": Vector2(2,2),
	}},
]

# Each rarity occupies four rows. All level bands of that rarity share the drawing.
static func shop_region(row: Dictionary) -> Rect2:
	var column := Gear.ShopSets.SLOTS.find(row.slot)
	var line: int = row.tier * SHOP_ROWS.size() + SHOP_ROWS.find(row.classes[0])
	var side := SHOP_GEAR.get_width() / float(Gear.ShopSets.SLOTS.size())
	return Rect2(Vector2(column, line) * side, Vector2.ONE * side)

static func item(hud: CanvasItem, id: String, center: Vector2, side: float, tint := Color.WHITE) -> void:
	var size := Vector2.ONE * side
	var box := Rect2(center - size * 0.5, size)
	if CHESTS.has(id):
		hud.draw_texture_rect(CHESTS[id], box, false, tint)
		return
	if id.begins_with("mount_") or id.begins_with("outfit_") or id.begins_with("title_"):
		if not _collection.has(id):
			var path := Wardrobe.art_path(id)
			if not ResourceLoader.exists(path): return
			_collection[id] = load(path)
		hud.draw_texture_rect(_collection[id], box, false, tint)
		return
	if Gear.is_gear(id):
		id = Gear.template(id)
		if Gear.ShopSets.pieces.has(id):
			hud.draw_texture_rect_region(SHOP_GEAR, box, shop_region(Gear.item(id)), tint)
			return
	if Gear.GEMS.is_gem(id):
		hud.draw_texture_rect(SOCKET_GEM, box, false, Gear.GEMS.color_of(id) * tint)
		return
	for sheet in SHEETS:
		if sheet.cells.has(id):
			var cell: Vector2 = sheet.texture.get_size() / sheet.grid
			var source := Rect2(sheet.cells[id] * cell, cell).grow(-2)
			hud.draw_texture_rect_region(sheet.texture, box, source, tint)
			return

static func tile(hud: CampusHUD, id: String, center: Vector2, tint: Color, side: float, seconds := 0.0) -> void:
	var box := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var gear := Gear.is_gear(id)
	if gear:
		tint = Gear.rarity(id).color
	hud.Look.slot(hud, box, tint if gear else hud.Look.CREAM, not id.is_empty())
	if not id.is_empty(): item(hud, id, center, side - 11)
	var level: int = hud.g.progress.gear.levels.get(id, 0)
	if level > 0:
		Effect.draw(hud, box, level, seconds)
