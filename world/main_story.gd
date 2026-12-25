extends RefCounted

const Mission := preload("res://world/story_mission.gd")
const ROPPONGI := 3
const EISHU := 4
const JOGO := 5
enum Step { OFFER, SEARCH, BOSS, REPORT, COMPLETE }

var chapters: Array[Mission] = [load("res://world/roppongi_mission.tres"), load("res://world/eishu_mission.tres"), load("res://world/jogo/mission.tres")]
var chapter := 0
var step := Step.OFFER
var current: Mission:
	get: return chapters[chapter]

func valid() -> bool:
	for i in chapters.size():
		if not chapters[i] or not chapters[i].valid() or chapters[i].area != [ROPPONGI, EISHU, JOGO][i]:
			return false
		for j in i:
			if chapters[i].id == chapters[j].id: return false
	return true

func snapshot() -> Dictionary:
	return {"id": current.id, "step": int(step)}

func restore(data: Variant, trained: bool) -> bool:
	if not data is Dictionary or not data.get("step") is int or data.step not in Step.values():
		return false
	for i in chapters.size():
		if data.get("id") != chapters[i].id: continue
		if not trained and (i != 0 or data.step != Step.OFFER): return false
		# Eishu was the final chapter. Its reward has already been paid.
		if chapters[i].area == EISHU and data.step == Step.COMPLETE:
			chapter = i + 1
			step = Step.OFFER
			return true
		if data.step == Step.COMPLETE and i != chapters.size() - 1: return false
		chapter = i
		step = data.step
		return true
	return false

func has_area(area: int) -> bool:
	for mission in chapters:
		if mission.area == area: return true
	return false

func completed(area: int) -> bool:
	for i in chapters.size():
		if chapters[i].area == area:
			return i < chapter or (i == chapter and step == Step.COMPLETE)
	return false

func unlocked(area: int) -> bool:
	for i in chapters.size():
		if chapters[i].area == area: return i < chapter or (i == chapter and step != Step.OFFER)
	return false

func report() -> void:
	if chapter + 1 < chapters.size():
		chapter += 1
		step = Step.OFFER
	else:
		step = Step.COMPLETE

func teacher_lines() -> PackedStringArray:
	if step == Step.REPORT:
		var line := "Đứa bé đã về nhà. Hai em làm tốt lắm!" if chapter == 0 else "Em đã trở về. Ta sẽ bí mật luyện chú lực."
		return PackedStringArray([line, "Thưởng  ·  " + current.reward()])
	if step == Step.COMPLETE:
		return PackedStringArray(["Có tin báo về một rạp phim.", "Trước khi đi, em có thể ôn lại bài học với Jogo."])
	return current.briefing

func action() -> String:
	if step == Step.REPORT: return "Nhận thưởng"
	if step == Step.COMPLETE: return "Đấu lại Jogo"
	if current.area == JOGO: return "Đến đường núi"
	return "Đến Roppongi" if chapter == 0 else "Đến Eishu"
