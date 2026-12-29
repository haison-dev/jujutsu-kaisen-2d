extends "res://tools/check_stand.gd"

# Exercise both cached pieces and skins built after dressing. No account is needed.
const DIR := "res://world/ui/inventory/wardrobe/"
const COATS := ["training", "goodwill", "casual", "summer", "shibuya", "formal"]
const TITLES := ["student", "rescuer", "survivor", "grade_two", "best_friend", "grade_one", "domain",
	"hunter", "star", "special", "king", "shibuya", "peak"]

func _run() -> void:
	var images: Array[Texture2D] = []
	for label: String in TITLES: _icon("title_" + label, images)
	for coat: String in COATS: _icon("outfit_" + coat, images)
	_check(images.size() == 19, "Incomplete wardrobe")
	for i in CLASSES.size():
		var actor := Preview.create(CLASSES[i], 1.0)
		root.add_child(actor)
		var fighter: Node2D = actor.fighter if actor is Preview.Megumi else actor
		Preview.idle(actor, 0.0)
		Preview.outfit(actor, "outfit_training")
		_transitions(fighter, i, 30, 1)
		_verify(fighter, "outfit_training")
		# Changing the look must never change the stance, foot locations or sockets.
		var before := _points(fighter)
		for coat: String in COATS:
			Preview.outfit(actor, "outfit_" + coat)
			_verify(fighter, "outfit_" + coat)
			_same(fighter, before, coat)
		Preview.outfit(actor, "")
		_verify(fighter, "")
		_same(fighter, before, "removed")
		actor.free()
	if failures == 0: print("OK: 19 wardrobe icons, 24 outfits, new strike skins, cached pieces and removal")
	quit(int(failures != 0))

func _icon(id: String, images: Array[Texture2D]) -> void:
	var icon: Texture2D = load(DIR + id + ".png")
	if not icon:
		_check(false, "Missing " + id)
		return
	var image := icon.get_image()
	var bounds := image.get_used_rect()
	_check(icon not in images and image.has_mipmaps() and image.detect_alpha() != Image.ALPHA_NONE, id + " invalid icon")
	_check(bounds.size.x > 200 and bounds.size.y > 200 and Rect2i(Vector2i.ZERO, image.get_size()).grow(-3).encloses(bounds), id + " margins")
	images.append(icon)

func _verify(fighter: Node2D, id: String) -> void:
	var garment: Texture2D = load(DIR + id + ".png") if id else null
	for skin: Pieces in fighter._sets.values():
		for key: String in skin.parts:
			var layer: ShaderMaterial = skin.parts[key].material
			var dressed := id != "" and key in ["torso", "arm0", "arm1", "forearm"]
			_check(layer.get_shader_parameter("garment") == (garment if dressed else null), skin.name + "/" + key)
			if dressed:
				var seam: Vector2 = layer.get_shader_parameter("seam")
				_check(seam.is_finite() and seam.x > 0 and seam.y > 0, id + " bad seam " + key)
