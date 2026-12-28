extends RefCounted

# Each screen owns its own idle pose, independent of the fighter in combat.
const Classes := preload("res://characters/character_classes.gd")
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
