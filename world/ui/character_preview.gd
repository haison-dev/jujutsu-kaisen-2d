extends RefCounted

# Each screen owns its own idle pose, independent of the fighter in combat.
const Classes := preload("res://characters/character_classes.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Form := preload("res://characters/figure/form.gd")
const Fighter := preload("res://characters/figure/fighter.gd")
const Yuji := preload("res://characters/yuji/figure.gd")
const Megumi := preload("res://characters/megumi/motion.gd")
const NobaraMoves := preload("res://characters/nobara/moves.gd")
const PandaMoves := preload("res://characters/panda/moves.gd")
const NOBARA_PARTS := preload("res://characters/nobara/parts.tres")
const PANDA_PARTS := preload("res://characters/panda/parts.tres")

static func create(class_id: StringName, zoom: float) -> Node2D:
	var rig: Node2D
	match class_id:
		Classes.MEGUMI: rig = Megumi.new()
		Classes.NOBARA: rig = Fighter.new(NobaraMoves.new(), NOBARA_PARTS)
		Classes.PANDA: rig = Fighter.new(PandaMoves.new(), PANDA_PARTS)
		_: rig = Yuji.new()
	rig.scale = Vector2.ONE * zoom * (Fighter.UNIT if rig is Fighter else 1.0)
	if class_id == Classes.PANDA: rig.scale *= Fighter.Stand.PANDA_SCALE
	return rig

static func idle(rig: Node2D, seconds: float) -> void:
	if rig is Megumi: rig.breathe(seconds)
	else: rig.idle(seconds)

static func outfit(rig: Node2D, id: String) -> void:
	# The hero stores the choice for mounts. Megumi is painted in a separate
	# viewport, recreated on each zone change even if the outfit is unchanged.
	var stage := rig.owner as CampusGame
	var who: StringName = &""
	if stage and stage.hero == rig: who = stage.class_id
	elif rig is Yuji: who = Classes.YUJI
	elif rig is Megumi: who = Classes.MEGUMI
	elif rig is Fighter: who = Classes.NOBARA if rig.moves is NobaraMoves else Classes.PANDA
	if not Form.supports(id, who): id = ""
	if stage and stage.hero == rig and stage.megumi: _dress(stage.megumi.pose, id)
	_dress(rig, id)

# Keep each preview independent. New strike skins inherit the same choice on entry.
static func _dress(rig: Node2D, id: String) -> void:
	var current: Texture2D = rig.get_meta(&"outfit") if rig.has_meta(&"outfit") else null
	var path := "res://world/ui/inventory/wardrobe/%s.png" % id
	if current and current.resource_path == path: return
	if not current and id.is_empty(): return
	var garment: Texture2D
	if id.begins_with("outfit_") and ResourceLoader.exists(path): garment = load(path)
	rig.set_meta(&"outfit", garment)
	# Switching forms frees the old meshes. Only keep the owning rigs while swapping.
	var skins: Array[Pieces] = []
	for node in rig.find_children("*", "Node2D", true, false):
		# Gojo's running figure sits inside the set that wears him. That set makes and frees it.
		if node is Pieces and not node.get_parent() is Pieces: skins.append(node)
	for skin in skins: skin.wear(garment)
