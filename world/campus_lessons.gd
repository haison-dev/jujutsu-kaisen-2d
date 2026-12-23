extends RefCounted

# Base techniques stay available to the tutorial and to old profiles.
const LESSONS := {
	"flash_cut": {"step": 1, "goal": "Nhận bài tập của Gojo", "power": 4},
	"double_hit": {"step": 2, "goal": "Ảnh Trảm người rơm", "power": 3},
	"black_flash": {"step": 3, "goal": "Hoàn thành bài tập", "power": 8},
	"energy_buff": {"step": 4, "goal": "Dọn sạch Rừng trúc", "power": 10},
}
var learned: Array[String] = []

func restore(ids: Variant) -> bool:
	if not ids is Array:
		return false
	for id in ids:
		if not id is String or not LESSONS.has(id) or id in learned:
			return false
		learned.append(id)
	return true

func eligible(step: int, id: String) -> bool:
	return LESSONS.has(id) and id not in learned and step >= LESSONS[id].step

func study(step: int, id: String, persist: Callable) -> String:
	if not eligible(step, id):
		return "Chưa thể học kỹ năng này."
	learned.append(id)
	if persist.call() != OK:
		learned.pop_back()
		return "Chưa lưu được. Hãy thử lại."
	return "Đã học bậc II. Kỹ năng tự áp dụng khi chiến đấu."

func power(id: String) -> int:
	return LESSONS[id].power if id in learned else 0

func description(id: String) -> String:
	var value: int = LESSONS[id].power
	match id:
		"double_hit": return "+%d sát thương mỗi nhịp" % value
		"energy_buff": return "Tăng thêm %d%% sát thương khi bật" % value
	return "+%d sát thương mỗi đòn" % value
