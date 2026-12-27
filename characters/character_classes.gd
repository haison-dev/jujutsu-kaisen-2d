extends RefCounted

# Every class a player can create. Accounts, saves and gear rules store these IDs.
const YUJI := &"brawler"
const MEGUMI := &"summoner"
const NOBARA := &"caster"
const PANDA := &"guardian"
const PROFILES := {
	YUJI: "res://characters/yuji/combat.tres",
	MEGUMI: "res://characters/megumi/combat.tres",
	NOBARA: "res://characters/nobara/combat.tres",
	PANDA: "res://characters/panda/combat.tres",
}
const NAMES := {YUJI: "Yuji Itadori", MEGUMI: "Megumi Fushiguro", NOBARA: "Nobara Kugisaki", PANDA: "Panda"}

# Loaded on use. A preload here can run before the profile script is ready and lose its type.
static func profile(class_id: StringName) -> Resource:
	return load(PROFILES[class_id])
