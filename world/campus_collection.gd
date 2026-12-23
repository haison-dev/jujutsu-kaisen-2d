extends RefCounted

# Slot IDs are stable even when the displayed item changes.
const ENTRIES := {
	"collection_outfit": {"name": "Ngoại trang", "current": "Đồng phục Cao chuyên", "empty": "Chưa có ngoại trang khác."},
	"collection_mount": {"name": "Thú cưỡi", "current": "Đi bộ", "empty": "Chưa sở hữu thú cưỡi."},
	"collection_title": {"name": "Danh hiệu", "current": "Chưa gắn danh hiệu", "empty": "Chưa sở hữu danh hiệu."},
}

class Item:
	var name: String
	var icon: String

	func _init(item_name: String, icon_id: String) -> void:
		name = item_name
		icon = icon_id

var equipped: Dictionary[String, Item] = {}
var hidden: Array[String] = []

func is_hidden(slot: String) -> bool:
	return slot in hidden

func visible_item(slot: String) -> Item:
	return null if is_hidden(slot) else equipped.get(slot)

func toggle_visibility(slot: String, persist: Callable) -> bool:
	if not ENTRIES.has(slot): return false
	var previous := hidden.duplicate()
	if is_hidden(slot): hidden.erase(slot)
	else: hidden.append(slot)
	if persist.call() == OK: return true
	hidden = previous
	return false

func icon_for(slot: String) -> String:
	return equipped[slot].icon if equipped.has(slot) else slot

func name_for(slot: String) -> String:
	return equipped[slot].name if equipped.has(slot) else ENTRIES[slot].current
