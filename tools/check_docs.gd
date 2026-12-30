extends SceneTree

# Keeps the guides short and true: links, paths, commands, size, and every test called by verify.ps1.
# godot --headless --script res://tools/check_docs.gd
const GUIDES := ["AGENTS.md", "CLAUDE.md", "README.md", "QUY-CHUAN-CODING.md"]
const FOLDERS := ["docs", ".agents", ".claude"]
# Every session reads these. Move old or specialised parts to another file instead of raising a limit.
const BYTE_LIMITS := {"AGENTS.md": 8000, "QUY-CHUAN-CODING.md": 18000, "docs/BAN-GIAO.md": 16000}
# Named in a guide as an example of a misplaced file.
const EXAMPLES := ["world/background.png"]
# Needs a real window.
const BY_HAND := ["check_window.gd"]
var failures := 0
var link := RegEx.create_from_string("\\]\\(([^)\\s]+)\\)")
var quoted := RegEx.create_from_string("`((?:world|characters|tools|docs)/[^`*{<\\s]+)`")
var anchor := RegEx.create_from_string("<a id=\"([^\"]+)\"")
var heading := RegEx.create_from_string("(?m)^#+ (.+)$")
var symbol := RegEx.create_from_string("[^\\p{L}\\p{N}\\s_-]")

func _initialize() -> void:
	_check_rules()
	var files: Array[String] = []
	files.assign(GUIDES)
	for folder: String in FOLDERS: _collect(folder, files)
	for path in files:
		for problem in find_problems(path, FileAccess.get_file_as_string("res://" + path)): _fail(problem)
	var runner := FileAccess.get_file_as_string("res://tools/verify.ps1")
	for file in DirAccess.get_files_at("res://tools"):
		if file.get_extension() == "gd" and (file.begins_with("check_") or file.begins_with("verify_")) and file not in BY_HAND and not runner.contains("/" + file + "'"):
			_fail("tools/verify.ps1: thiếu dòng gọi tools/%s" % file)
	if failures == 0: print("OK: %d guides, links, paths, commands, sizes and test list" % files.size())
	quit(int(failures > 0))

func _fail(problem: String) -> void:
	failures += 1
	push_error(problem)

func _collect(folder: String, files: Array[String]) -> void:
	# A fresh clone has no .agents.
	var open := DirAccess.open("res://" + folder)
	if not open: return
	for file in open.get_files():
		if file.get_extension() == "md": files.append(folder.path_join(file))
	open.include_hidden = true
	for child in open.get_directories(): _collect(folder.path_join(child), files)

func find_problems(path: String, text: String) -> Array[String]:
	var found: Array[String] = []
	if text.to_utf8_buffer().size() > BYTE_LIMITS.get(path, 1 << 30):
		found.append("%s: dài %d byte, giới hạn %d. Chuyển phần cũ hoặc chuyên sâu sang tệp khác." % [path, text.to_utf8_buffer().size(), BYTE_LIMITS[path]])
	var lines := text.split("\n")
	for i in lines.size():
		var at := "%s:%d" % [path, i + 1]
		if lines[i].contains("pwsh -"): found.append(at + ": máy này không có pwsh, dùng powershell -NoProfile -ExecutionPolicy Bypass -File")
		for hit in link.search_all(lines[i]):
			var problem := _broken(path, text, hit.get_string(1).uri_decode())
			if problem: found.append("%s: %s" % [at, problem])
		for hit in quoted.search_all(lines[i]):
			var target := hit.get_string(1)
			if target not in EXAMPLES and not _exists(target): found.append("%s: không có %s" % [at, target])
	return found

func _broken(path: String, text: String, target: String) -> String:
	# Drawings kept outside git differ between machines.
	if target.contains("://") or target.contains(".codex-attachments"): return ""
	var name := target.get_slice("#", 0)
	var file := path.get_base_dir().path_join(name).simplify_path() if name else path
	if file != path and not _exists(file): return "liên kết hỏng " + target
	if not target.contains("#") or file.get_extension() != "md": return ""
	var there := text if file == path else FileAccess.get_file_as_string("res://" + file)
	return "" if target.get_slice("#", 1) in _anchors(there) else "không có mục " + target

func _exists(path: String) -> bool:
	return FileAccess.file_exists("res://" + path) or DirAccess.dir_exists_absolute("res://" + path)

func _anchors(text: String) -> Array[String]:
	var found: Array[String] = []
	for hit in anchor.search_all(text): found.append(hit.get_string(1))
	for hit in heading.search_all(text): found.append(symbol.sub(hit.get_string(1).strip_edges().to_lower(), "", true).replace(" ", "-"))
	return found

# One wrong and one right sample of each rule.
func _check_rules() -> void:
	var wrong := {
		"[a](docs/khong-co.md)": "link", "[a](#khong-co)": "anchor", "`world/khong_co.gd`": "path", "chạy pwsh -File a": "command"}
	for text: String in wrong:
		if find_problems("mau.md", text).size() != 1: _fail("Quy tắc %s không chặn mẫu sai" % wrong[text])
	if find_problems("AGENTS.md", "a".repeat(BYTE_LIMITS["AGENTS.md"] + 1)).size() != 1: _fail("Quy tắc size không chặn mẫu sai")
	var right := "# Mục · Một\n<a id=\"hai\"></a>\n[a](docs/architecture.md) [b](#mục--một) [c](#hai) `world/campus.gd` powershell -File a"
	for problem in find_problems("mau.md", right): _fail("Chặn nhầm mẫu đúng: " + problem)
