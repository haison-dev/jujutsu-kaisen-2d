extends Resource

# The forest kinds retain the species indices used by forest_curse.gd.
enum Kind {
	HOPPING_CURSE = 0, CRAWLING_CURSE = 1, FOREST_BOSS = 2, TRAINING_POST = 3, SHRINE_BOSS = 4,
	MANNEQUIN = 5, HOSTAGE_CURSE = 6, DETENTION_CURSE = 7, FINGER_BEARER = 8,
	ASH = 9, EMBER_INSECT = 10, VENT = 11, JOGO = 12,
	VICTIM = 13, CURSE_CLUSTER = 14, FLY_HEAD = 15
}

@export var id: StringName
@export var kind: Kind = Kind.TRAINING_POST
@export var position: Vector2
