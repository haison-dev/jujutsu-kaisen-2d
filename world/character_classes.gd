extends RefCounted

# Every class a player can create. Accounts, saves and gear rules store these IDs.
const YUJI := &"brawler"
const MEGUMI := &"summoner"
const PROFILES := {
	YUJI: "res://world/campus_combat.tres",
	MEGUMI: "res://world/summoner_combat.tres",
}
const NAMES := {YUJI: "Yuji Itadori", MEGUMI: "Megumi Fushiguro"}

# Loaded on use. A preload here can run before the profile script is ready and lose its type.
static func profile(class_id: StringName) -> Resource:
	return load(PROFILES[class_id])
