extends "res://tools/figure/cutter.gd"

# Select one source pixel per region, keeping original coordinates on every
# layer. The extra one-pixel bleed below an opaque neighbour is only for
# texture filtering. Semi-transparent source pixels are never composited twice.
const Atlas := preload("res://characters/figure/part_atlas.gd")
var layers := {}
var region: Rect2i
var priority: Array

func cut(keys: Array, box: Rect2i, owner: Callable) -> void:
	region = box
	priority = keys
	for key: String in keys: empty(key)
	var labels := PackedInt32Array()
	labels.resize(box.size.x * box.size.y)
	labels.fill(-1)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var pixel := src.get_pixel(x, y)
			if pixel.a <= 0: continue
			var key: String = owner.call(Vector2(x + 0.5, y + 0.5))
			var local := Vector2i(x, y) - box.position
			labels[local.y * box.size.x + local.x] = keys.find(key)
			layers[key].set_pixel(x, y, pixel)
	for i in labels.size():
		var rank := labels[i]
		if rank <= 0: continue
		var point := box.position + Vector2i(i % box.size.x, i / box.size.x)
		var color := src.get_pixelv(point)
		if color.a < 1.0: continue
		for step in [-1, 1, -box.size.x, box.size.x]:
			if i + step < 0 or i + step >= labels.size(): continue
			var below := labels[i + step]
			if below >= 0 and below < rank: layers[keys[below]].set_pixelv(point, color)

func empty(key: String) -> Image:
	var img := Image.create_empty(region.end.x, region.end.y, false, Image.FORMAT_RGBA8)
	layers[key] = img
	return img

func check_original(path: String) -> void:
	var combined := Image.create_empty(region.end.x, region.end.y, false, Image.FORMAT_RGBA8)
	# Mask copies keep the exact RGB of a partially transparent pixel, without
	# rounding through premultiplied alpha on the way to a transparent target.
	for key: String in priority: combined.blit_rect_mask(layers[key], layers[key], region, region.position)
	var errors := {}
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var a := src.get_pixel(x, y)
			var b := combined.get_pixel(x, y)
			if a.a == 0 and b.a == 0: continue
			if a.to_rgba32() != b.to_rgba32():
				var band := str(y / 100 * 100)
				errors[band] = errors.get(band, 0) + 1
	print("Original cut: ", priority.size(), " layers, different pixels per 100px band ", errors)
	assert(errors.is_empty(), "Altered source pixels")
	if path: combined.get_region(region).save_png(path.path_join("joined.png"))

func pack_atlas(path: String, target: String) -> void:
	var atlas := Atlas.new()
	atlas.zoom = 1.0
	var at := Vector2i(8, 8)
	var floor_y := 0
	var text := '[gd_resource type="Resource" load_steps=3 format=3]\n\n'
	text += '[ext_resource type="Script" path="res://characters/figure/part_atlas.gd" id="atlas"]\n'
	text += '[ext_resource type="Texture2D" path="%s.png" id="sheet"]\n\n' % target
	text += '[resource]\nscript = ExtResource("atlas")\ntexture = ExtResource("sheet")\nzoom = 1.0\n'
	var boxes := PackedStringArray()
	var spots := PackedStringArray()
	for key: String in layers:
		var box: Rect2i = layers[key].get_used_rect().grow(2)
		if at.x + box.size.x > 1016:
			at = Vector2i(8, floor_y + 16)
		atlas.boxes[key] = box
		atlas.spots[key] = at
		boxes.append('&"%s": Rect2i(%d, %d, %d, %d)' % [key, box.position.x, box.position.y, box.size.x, box.size.y])
		spots.append('&"%s": Vector2i(%d, %d)' % [key, at.x, at.y])
		at.x += box.size.x + 16
		floor_y = maxi(floor_y, at.y + box.size.y)
	var packed := Image.create_empty(1024, floor_y + 8, false, Image.FORMAT_RGBA8)
	for key: String in layers: packed.blit_rect(layers[key], atlas.boxes[key], atlas.spots[key])
	packed.fix_alpha_edges()
	for key: String in layers:
		packed.blit_rect_mask(layers[key], layers[key], atlas.boxes[key], atlas.spots[key])
	text += "boxes = Dictionary[StringName, Rect2i]({\n" + ",\n".join(boxes) + "\n})\n"
	text += "spots = Dictionary[StringName, Vector2i]({\n" + ",\n".join(spots) + "\n})\n"
	var out := FileAccess.open(path + ".tres", FileAccess.WRITE)
	out.store_string(text)
	out.close()
	quit(packed.save_png(path + ".png"))
