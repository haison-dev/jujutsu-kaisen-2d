extends SceneTree

# Run after cutting the body sheets, before tools/figure/pack.gd.
const Skins := preload("res://characters/enemies/story/layers/skins.gd")
const SOURCE := "res://characters/enemies/story/layers/source/"

func _init() -> void:
	var sheet := Image.load_from_file(SOURCE + "melee/inner_arms.png")
	if not sheet or sheet.is_empty() or Skins.INNER_ARM.size() != 4:
		quit(1)
		return
	for id: StringName in Skins.INNER_ARM:
		var spec: Array = Skins.INNER_ARM[id]
		var crop := sheet.get_region(spec[4])
		crop.convert(Image.FORMAT_RGBA8)
		var pixels := crop.get_data()
		for i in range(3, pixels.size(), 4):
			if pixels[i] < 16: pixels[i] = 0
		crop.set_data(crop.get_width(), crop.get_height(), false, Image.FORMAT_RGBA8, pixels)
		var scale: float = spec[3]
		var bounds := crop.get_used_rect()
		if not bounds.has_area() or not Rect2i(Vector2i.ZERO, crop.get_size()).encloses(bounds.grow(1)):
			push_error("Clipped arm: " + String(id))
			quit(1)
			return
		crop.fix_alpha_edges()
		crop.resize(roundi(crop.get_width() * scale), roundi(crop.get_height() * scale), Image.INTERPOLATE_LANCZOS)
		if crop.save_png(SOURCE + "art/%s_run_far.png" % id) != OK:
			quit(1)
			return
	quit()
