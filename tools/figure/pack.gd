extends SceneTree
# Packs the cut pieces of one character at half size.
# Usage: --script res://tools/figure/pack.gd -- res://characters/yuji/source/art res://characters/yuji/parts
const Atlas := preload("res://characters/figure/part_atlas.gd")
const ZOOM := 0.5
const WIDTH := 2048
const GAP := 8

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var pieces := []
	var atlas := Atlas.new()
	atlas.zoom = ZOOM
	for file in DirAccess.get_files_at(args[0]):
		if not file.ends_with(".png"): continue
		# Preview sheets can be packed beside the individual pieces.
		if args[0].path_join(file) == args[1] + ".png": continue
		var art := Image.load_from_file(args[0].path_join(file))
		art.convert(Image.FORMAT_RGBA8)
		var box := art.get_used_rect().grow(4).intersection(Rect2i(Vector2i.ZERO, art.get_size()))
		box = Rect2i(box.position / 2 * 2, Vector2i.ZERO).expand((box.end + Vector2i.ONE) / 2 * 2)
		var piece := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		piece.blit_rect(art, box, Vector2i.ZERO)
		piece.fix_alpha_edges()
		piece.resize(box.size.x / 2, box.size.y / 2, Image.INTERPOLATE_BILINEAR)
		pieces.append([StringName(file.get_basename()), box, piece])
	pieces.sort_custom(func(a: Array, b: Array): return a[2].get_height() > b[2].get_height())
	var pen := Vector2i(GAP, GAP)
	var row := 0
	for entry: Array in pieces:
		var size: Vector2i = entry[2].get_size()
		if pen.x + size.x + GAP > WIDTH:
			pen = Vector2i(GAP, pen.y + row + GAP)
			row = 0
		atlas.boxes[entry[0]] = entry[1]
		atlas.spots[entry[0]] = pen
		pen.x += size.x + GAP
		row = maxi(row, size.y)
	var sheet := Image.create_empty(WIDTH, ceili((pen.y + row + GAP) / 64.0) * 64, false, Image.FORMAT_RGBA8)
	for entry: Array in pieces:
		sheet.blit_rect(entry[2], Rect2i(Vector2i.ZERO, entry[2].get_size()), atlas.spots[entry[0]])
	sheet.save_png(args[1] + ".png")
	# The picture is imported after this run, so the resource names it by path.
	ResourceSaver.save(atlas, args[1] + ".tres")
	var text := FileAccess.get_file_as_string(args[1] + ".tres")
	if not "ExtResource(\"sheet\")" in text:
		text = text.replace("\n[resource]", "[ext_resource type=\"Texture2D\" path=\"%s.png\" id=\"sheet\"]\n\n[resource]" % args[1])
		text = text.replace("zoom = ", "texture = ExtResource(\"sheet\")\nzoom = ")
		if not "texture = " in text: text = text.replace("boxes = ", "texture = ExtResource(\"sheet\")\nboxes = ")
		FileAccess.open(args[1] + ".tres", FileAccess.WRITE).store_string(text)
	print(pieces.size(), " pieces, ", sheet.get_size())
	quit()
