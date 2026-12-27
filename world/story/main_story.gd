extends RefCounted

const Mission := preload("res://world/story/story_mission.gd")
const S05Mission := preload("res://world/story/s05/mission.gd")
const ROPPONGI := 3
const EISHU := 4
const JOGO := 5
enum Step { OFFER, SEARCH, BOSS, REPORT, COMPLETE }
# Story order. Saves store the ID of the current chapter, so append only.
const PATHS := ["res://world/zones/roppongi/mission.tres", "res://world/zones/eishu/mission.tres", "res://world/zones/jogo/mission.tres",
	"res://world/zones/theatre/s05.tres", "res://world/zones/satozakura/s06.tres", "res://world/zones/kyoto_woods/s07.tres",
	"res://world/zones/kyoto_depths/s08.tres", "res://world/zones/yasohachi/s09.tres", "res://world/zones/island/s10.tres",
	"res://world/zones/star_tomb/s11.tres", "res://world/zones/underpass/s12.tres", "res://world/zones/shibuya_platform/s13.tres",
	"res://world/zones/shibuya_tower/s14.tres", "res://world/zones/shibuya_platform/s15.tres", "res://world/zones/avenue/s16.tres",
	"res://world/zones/crossing/s17.tres", "res://world/zones/crater/s18.tres", "res://world/zones/crater/s19.tres"]
# Each of these was the final chapter once. Its reward has already been paid.
const FORMER_ENDINGS := [EISHU, JOGO]

var chapters: Array[Mission] = []
var chapter := 0
var step := Step.OFFER
var current: Mission:
	get: return chapters[chapter]

func _init() -> void:
	for path: String in PATHS: chapters.append(load(path))

func valid() -> bool:
	var seen: Array[String] = []
	for mission in chapters:
		if not mission or not mission.valid() or mission.id in seen: return false
		seen.append(mission.id)
	return [chapters[0].area, chapters[1].area, chapters[2].area] == [ROPPONGI, EISHU, JOGO]

func snapshot() -> Dictionary:
	return {"id": current.id, "step": int(step)}

func restore(data: Variant, trained: bool) -> bool:
	if not data is Dictionary or not data.get("step") is int or data.step not in Step.values():
		return false
	for i in chapters.size():
		if data.get("id") != chapters[i].id: continue
		if not trained and (i != 0 or data.step != Step.OFFER): return false
		if data.step == Step.COMPLETE and i != chapters.size() - 1:
			if chapters[i].area not in FORMER_ENDINGS: return false
			chapter = i + 1
			step = Step.OFFER
			return true
		chapter = i
		step = data.step
		return true
	return false

func index_of(id: String) -> int:
	for i in chapters.size():
		if chapters[i].id == id: return i
	return -1

func accepted(id: String) -> bool:
	var index := index_of(id)
	return index >= 0 and (index < chapter or (index == chapter and step != Step.OFFER))

func finished(id: String) -> bool:
	var index := index_of(id)
	return index >= 0 and _is_done(index)

# Its fight is over, even if the reward is still waiting.
func fought(id: String) -> bool:
	var index := index_of(id)
	return index >= 0 and (_is_done(index) or (index == chapter and step == Step.REPORT))

func _is_done(index: int) -> bool:
	return index < chapter or (index == chapter and step == Step.COMPLETE)

func has_area(area: int) -> bool:
	return chapters.any(func(mission: Mission) -> bool: return mission.area == area)

# Some zones host several chapters. All of them must be over.
func completed(area: int) -> bool:
	for i in range(chapters.size() - 1, -1, -1):
		if chapters[i].area == area: return _is_done(i)
	return false

func unlocked(area: int) -> bool:
	for i in chapters.size():
		if chapters[i].area == area: return i < chapter or (i == chapter and step != Step.OFFER)
	return false

# The chapter fought in this zone right now, or the latest finished one for a rematch.
func fight_at(area: int, rematch := false) -> Mission:
	if step in [Step.SEARCH, Step.BOSS] and current.fight and current.fight_area() == area: return current
	if not rematch: return null
	for i in range(chapters.size() - 1, -1, -1):
		if chapters[i].fight and chapters[i].fight_area() == area and _is_done(i): return chapters[i]
	return null

func report() -> void:
	if chapter + 1 < chapters.size():
		chapter += 1
		step = Step.OFFER
	else:
		step = Step.COMPLETE

func teacher_lines() -> PackedStringArray:
	if fought("s13"):
		var news := "Hồ sơ Shibuya đã khép lại." if step == Step.COMPLETE else "Tin mới nhất ghim trên bảng. Mở bản đồ để xem đường đi."
		return PackedStringArray([news, "Bài ôn với Jogo vẫn còn trong hồ sơ."])
	if current.giver_area != 0:
		var next := "Mọi hồ sơ đã khép lại. Em làm tốt lắm." if step == Step.COMPLETE else "Việc tiếp theo ở xa trường. Mở bản đồ để xem đường đi."
		return PackedStringArray([next, "Trước khi đi, em có thể ôn lại bài học với Jogo."])
	if step == Step.REPORT:
		var line := "Đứa bé đã về nhà. Hai em làm tốt lắm!" if chapter == 0 else "Em đã trở về. Ta sẽ bí mật luyện chú lực."
		return PackedStringArray([line, "Thưởng  ·  " + current.reward()])
	return current.briefing

func action() -> String:
	if current.giver_area != 0: return "Đấu lại Jogo"
	if step == Step.REPORT: return "Nhận thưởng"
	if current.area == JOGO: return "Đến đường núi"
	return "Đến Roppongi" if chapter == 0 else "Đến Eishu"
