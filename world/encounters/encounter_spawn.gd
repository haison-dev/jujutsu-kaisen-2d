extends Resource

# The forest kinds retain the species indices used by forest_curse.gd.
enum Kind {
	HOPPING_CURSE = 0, CRAWLING_CURSE = 1, FOREST_BOSS = 2, TRAINING_POST = 3, SHRINE_BOSS = 4,
	MANNEQUIN = 5, HOSTAGE_CURSE = 6, DETENTION_CURSE = 7, FINGER_BEARER = 8,
	ASH = 9, EMBER_INSECT = 10, VENT = 11, JOGO = 12,
	VICTIM = 13, CURSE_CLUSTER = 14, FLY_HEAD = 15,
	WARD = 16
}

@export var id: StringName
@export var kind: Kind = Kind.TRAINING_POST
@export var position: Vector2
# The fields below are for zones from Kawasaki on. Empty values keep the defaults of the kind.
@export var title: String
@export var hp: int
# Part of the usual boss health, for bosses that share a fight.
@export_range(0.1, 1.0) var health_share := 1.0
# Chapter enemies arrive wave by wave.
@export var wave: int
# Named opponents use res://characters/enemies/skins/<skin>.tres and skin_title once that art exists.
@export var skin: StringName
@export var skin_title: String
# Share of damage blocked until the enemy has struck and is off balance.
@export_range(0.0, 0.95) var armor := 0.0
# Blows that must land while this enemy is off balance before it can fall. Each opening counts once.
@export var counters := 0
# The last blow must land in an opening too.
@export var finish_exposed := false

func skin_path() -> String:
	return "res://characters/enemies/skins/%s.tres" % skin

func has_skin() -> bool:
	return not skin.is_empty() and ResourceLoader.exists(skin_path())
