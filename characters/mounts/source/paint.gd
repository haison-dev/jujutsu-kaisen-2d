extends SceneTree

# Use -- --dragon to refresh just the dragon slots and their inventory portrait.
const Vehicles := preload("res://characters/mounts/source/vehicles.gd")
const Spirits := preload("res://characters/mounts/source/spirits.gd")
const ART := "res://characters/mounts/source/art/"
const ICON := "res://world/ui/inventory/wardrobe/mount_"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ART))
	var v := Vehicles.new()
	var s := Spirits.new()
	s.paint_dragon(preload("res://characters/mounts/parts.tres"), ICON + "dragon.png")
	if "--dragon" in OS.get_cmdline_user_args():
		quit()
		return
	var parts := {"bicycle": v.bicycle(), "spokes": v.place(v.wheel(false),67,199), "pedal": v.pedal(),
		"motorbike": v.motorbike(), "tire": v.place(v.wheel(true),67,199),
		"broom": s.broom(), "straw": s.straw(), "ribbon": s.ribbon(),
		"tail": s.tail(), "ray": s.manta(), "fin": s.fin(false), "far_fin": s.fin(true)}
	var pictures := {"bicycle": ["spokes", "spokes2", "bicycle", "pedal"],
		"motorbike": ["tire", "tire2", "motorbike"], "broom": ["broom", "ribbon", "straw"],
		"ray": ["tail", "far_fin", "ray", "fin"], "dragon": []}
	for key: String in parts: _save(ART + key + ".png", parts[key], 640)
	parts.spokes2 = v.place(v.wheel(false),246,199)
	parts.tire2 = v.place(v.wheel(true),246,199)
	var sheet := Image.create_empty(768, 512, false, Image.FORMAT_RGBA8)
	var n := 0
	for name: String in pictures:
		var full := ""
		for part: String in pictures[name]: full += parts[part]
		if name == "broom": full = v.place(v.place(full,-160,-150),170,160,-30,0.93,0.93)
		if name == "ray": full = v.place(v.place(full,-160,-150),160,160,-6,0.94,0.94)
		if name in ["motorbike", "bicycle"]: full = v.place(v.place(full,-160,-163),160,160,-11)
		var path := ICON + name + ".png"
		if name != "dragon": _save(path, full, 256)
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		sheet.blit_rect(image,Rect2i(0,0,256,256),Vector2i(n%3,int(n/3.0))*256)
		n += 1
	sheet.save_png("res://.codex-attachments/mau-thu-cuoi/mounts.png")
	print("Painted five mounts, nineteen parts")
	quit()

func _save(file: String, art: String, size: int) -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320"><g stroke-linecap="round" stroke-linejoin="round">' + art + '</g></svg>'
	var image := Image.new()
	assert(image.load_svg_from_string(svg, 3.0) == OK)
	image.resize(size,size,Image.INTERPOLATE_LANCZOS)
	if not Rect2i(1, 1, size - 2, size - 2).encloses(image.get_used_rect()): push_error("Clipped: %s, %s" % [file, image.get_used_rect()])
	assert(image.save_png(file) == OK)
