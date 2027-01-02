extends Control

const CAMPUS := "res://world/campus.tscn"
const BACKDROP := preload("res://world/ui/art/entrance.png")
const AUTH_BACKDROP := preload("res://world/ui/entrance/auth_backdrop.gdshader")
const Accounts := preload("res://world/accounts/local_accounts.gd")
const Preview := preload("res://world/ui/entrance/class_preview.gd")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const BAD_SAVE := "Tệp lưu bị lỗi, vẫn được giữ nguyên. Hãy chọn nhân vật khác."
const GOLD := Color("ffcf80")
const IVORY := Color("fff3df")
const RED := Color("a62a32")
const INK := Color("170f21")
const WIDTH := 520
const AUTH_PANEL := Rect2(-44, 0, 608, 636)
const AUTH_SURFACE := Color("342237")
const AUTH_FIELD := Color("211523")
const AUTH_EDGE := Color("856074")
const AUTH_ACTION := Color("a14b57")
const AUTH_ACCENT := Color("e6b583")
const AUTH_TEXT := Color("fff4ed")
const AUTH_MUTED := Color("d9bdc8")
const AUTH_ERROR := Color("ffb4a9")
enum Page { LOADING, LOGIN, REGISTER, CHARACTER, CREATE }

var account := Accounts.new()
# Debug starts as a guest tester; the login form remains available for account tests.
var skip_login := Accounts.TestCharacters.available() and "--login" not in OS.get_cmdline_user_args()
var page := Page.LOADING
var campus: PackedScene
var elapsed := 0.0
var progress := 0.0
var worker := Thread.new()
var form := Control.new()
var auth_backdrop := TextureRect.new()
var message: Label
var submit: Button
var username: LineEdit
var password: LineEdit
var confirmation: LineEdit
var nickname: LineEdit
var preview: Preview
var selected := -1
var choices: Array[Button] = []
var testers: Array[Button] = []
var heading := SystemFont.new()
var regular := SystemFont.new()

func _ready() -> void:
	if get_tree().has_meta("show_login"):
		skip_login = false
		get_tree().remove_meta("show_login")
	get_window().title = "Jujutsu Kaisen • Cao chuyên Tokyo"
	regular.font_names = PackedStringArray(["Segoe UI", "Tahoma", "DejaVu Sans"])
	regular.font_weight = 600
	heading.font_names = PackedStringArray(["Impact", "Bahnschrift", "DejaVu Sans"])
	auth_backdrop.texture = BACKDROP
	auth_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	auth_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	auth_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_material := ShaderMaterial.new()
	backdrop_material.shader = AUTH_BACKDROP
	auth_backdrop.material = backdrop_material
	add_child(auth_backdrop)
	auth_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(form)
	resized.connect(layout)
	layout()
	show_page(Page.LOADING)
	if ResourceLoader.load_threaded_request(CAMPUS, "PackedScene") != OK:
		load_failed()

func layout() -> void:
	var factor := minf(size.x / 1920.0, size.y / 1080.0)
	form.scale = Vector2.ONE * factor
	if page in [Page.CHARACTER, Page.CREATE]:
		form.position = ((size - Vector2(1920, 1080) * factor) / 2).round()
	elif page in [Page.LOGIN, Page.REGISTER]:
		form.position = (size / 2 - AUTH_PANEL.get_center() * factor).round()
	else:
		form.position = Vector2(size.x * 0.766 - WIDTH * factor / 2, size.y / 2 - 398 * factor).round()
	queue_redraw()

func _process(dt: float) -> void:
	if page == Page.LOADING:
		elapsed += dt
		if campus:
			if skip_login:
				skip_login = false
				var error := account.select_guest_test_character()
				if error.is_empty():
					start_game(true)
					return
				show_page(Page.LOGIN)
				message.text = error
				return
			if elapsed >= 1.6: show_page(Page.LOGIN)
			return
		var status := []
		match ResourceLoader.load_threaded_get_status(CAMPUS, status):
			ResourceLoader.THREAD_LOAD_LOADED:
				campus = ResourceLoader.load_threaded_get(CAMPUS)
				progress = 1.0
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if not status.is_empty(): progress = status[0]
			_: load_failed()
		queue_redraw()
	elif worker.is_started() and not worker.is_alive():
		var error: String = worker.wait_to_finish()
		if error.is_empty() and page == Page.REGISTER:
			var login := username.text.strip_edges()
			show_page(Page.LOGIN)
			username.text = login
			password.grab_focus()
			message.text = "Đăng ký thành công. Hãy nhập mật khẩu để đăng nhập."
			message.add_theme_color_override("font_color", Color("b7ceb9"))
		elif error.is_empty():
			selected = -1
			for i in account.characters.size():
				if account.characters[i].slot == account.slot: selected = i
			show_page(Page.CHARACTER)
		else:
			message.add_theme_color_override("font_color", AUTH_ERROR)
			username.editable = true
			message.text = error
			submit.disabled = false
			submit.text = "Đăng ký" if page == Page.REGISTER else "Đăng nhập"
			password.grab_focus()

func load_failed() -> void:
	set_process(false)
	message.text = "Không tải được bản đồ. Hãy mở lại game."

func _exit_tree() -> void:
	if worker.is_started(): worker.wait_to_finish()

func _draw() -> void:
	if page in [Page.CHARACTER, Page.CREATE]:
		draw_rect(Rect2(Vector2.ZERO, size), INK)
		return
	if page != Page.LOADING: return
	var art_size := BACKDROP.get_size()
	art_size *= maxf(size.x / art_size.x, size.y / art_size.y)
	draw_texture_rect(BACKDROP, Rect2((size - art_size) / 2, art_size), false)
	draw_set_transform(form.position, 0, form.scale)
	draw_rect(Rect2(0, 485, WIDTH, 7), Color("160e21"))
	draw_rect(Rect2(0, 485, WIDTH * progress, 7), GOLD)

func style(fill: Color, edge: Color, radius := 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box

func place(node: Control, box: Rect2, font_size: int, color: Color) -> void:
	form.add_child(node)
	node.position = box.position
	node.size = box.size
	node.add_theme_font_override("font", regular)
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)

func label(value: String, y: int, font_size: int, color := IVORY, centered := false) -> Label:
	var line := Label.new()
	line.text = value
	if centered: line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(line, Rect2(0,y,WIDTH,font_size+16), font_size, color)
	return line

func button(value: String, y: int, action: Callable, primary := false) -> Button:
	var control := Button.new()
	control.text = value
	place(control, Rect2(0, y, WIDTH, 66 if primary else 50), 26 if primary else 22, IVORY if primary else GOLD)
	if page in [Page.LOGIN, Page.REGISTER]:
		var action_edge := Color("cd7d78")
		control.add_theme_stylebox_override("normal", style(AUTH_ACTION, action_edge) if primary else StyleBoxEmpty.new())
		control.add_theme_stylebox_override("hover", style(Color("ab535f"), action_edge) if primary else style(Color("472c46"), Color.TRANSPARENT))
		control.add_theme_stylebox_override("pressed", style(Color("823a49"), action_edge))
		control.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, AUTH_ACCENT))
		control.add_theme_stylebox_override("disabled", style(Color("4b3048"), AUTH_EDGE))
		control.add_theme_color_override("font_color", AUTH_TEXT if primary else AUTH_ACCENT)
		control.add_theme_color_override("font_hover_color", AUTH_TEXT)
		control.add_theme_color_override("font_pressed_color", AUTH_TEXT)
		control.add_theme_color_override("font_focus_color", AUTH_TEXT)
		control.add_theme_color_override("font_disabled_color", AUTH_MUTED)
		control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		control.add_theme_stylebox_override("normal", style(RED, GOLD) if primary else StyleBoxEmpty.new())
		control.add_theme_stylebox_override("hover", style(RED.lightened(0.15), GOLD) if primary else style(Color("462333"), Color.TRANSPARENT))
		control.add_theme_stylebox_override("pressed", style(Color("681b29"), GOLD))
		control.add_theme_color_override("font_hover_color", IVORY)
	control.pressed.connect(action)
	return control

func field(title: String, hint: String, y: int, secret := false) -> LineEdit:
	var auth := page in [Page.LOGIN, Page.REGISTER]
	if not title.is_empty(): label(title, y, 21, AUTH_TEXT if auth else GOLD)
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.secret = secret
	edit.max_length = 128 if secret else 24
	place(edit, Rect2(0, y + 40, WIDTH, 59), 23, AUTH_TEXT if auth else IVORY)
	edit.add_theme_stylebox_override("normal", style(AUTH_FIELD, AUTH_EDGE) if auth else style(Color("0c0c19"), Color("76504c")))
	edit.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, AUTH_ACCENT if auth else GOLD))
	edit.add_theme_color_override("font_placeholder_color", AUTH_MUTED if auth else Color("a095a7"))
	return edit

func show_page(next: Page) -> void:
	if worker.is_started(): return
	page = next
	auth_backdrop.visible = page in [Page.LOGIN, Page.REGISTER]
	choices.clear()
	testers.clear()
	nickname = null
	for child in form.get_children():
		form.remove_child(child)
		child.queue_free()
	layout()
	if page in [Page.CHARACTER, Page.CREATE]:
		show_character()
		return
	if page != Page.LOADING:
		show_auth()
		return
	var top := 274
	var brand := label("JUJUTSU KAISEN", top, 78, IVORY, true)
	brand.add_theme_font_override("font", heading)
	brand.add_theme_color_override("font_outline_color", INK)
	brand.add_theme_constant_override("outline_size", 10)
	var subtitle := label("C H Ú   T H U Ậ T   H Ồ I   C H I Ế N", top + 94, 21, GOLD, true)
	subtitle.add_theme_color_override("font_outline_color", INK)
	subtitle.add_theme_constant_override("outline_size", 6)
	message = label("", 575, 19, Color("ffb398"), true)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size.y = 58
	var loading := label("Đang tải Cao chuyên Tokyo…", 425, 25, IVORY, true)
	loading.add_theme_color_override("font_outline_color", INK)
	loading.add_theme_constant_override("outline_size", 5)

func show_auth() -> void:
	var modal := Panel.new()
	modal.name = "AuthModal"
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.position = AUTH_PANEL.position
	modal.size = AUTH_PANEL.size
	var panel_style := style(AUTH_SURFACE, Color("bd8b73"), 16)
	panel_style.shadow_color = Color("100815b8")
	panel_style.shadow_size = 22
	panel_style.shadow_offset = Vector2(0, 8)
	modal.add_theme_stylebox_override("panel", panel_style)
	form.add_child(modal)

	var register := page == Page.REGISTER
	var title := "Đăng ký" if register else "Đăng nhập"
	label("JUJUTSU KAISEN", 30, 20, AUTH_ACCENT, true)
	label(title, 62, 42, AUTH_TEXT, true)
	var start := 132 if register else 154
	username = field("Tài khoản", "Tên tài khoản", start)
	password = field("Mật khẩu", "Tối thiểu 8 ký tự", start + 101, true)
	username.text_submitted.connect(func(_text): password.grab_focus())
	if register:
		confirmation = field("Xác nhận mật khẩu", "Nhập lại mật khẩu", start + 202, true)
		password.text_submitted.connect(func(_text): confirmation.grab_focus())
		confirmation.text_submitted.connect(func(_text): authenticate())
	else:
		label("Tài khoản được lưu trên máy này", 367, 20, AUTH_MUTED, true)
		password.text_submitted.connect(func(_text): authenticate())
	message = label("", 438 if register else 411, 19, AUTH_ERROR, true)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.size.y = 50
	submit = button(title, 496, authenticate, true)
	button("Đã có tài khoản?  Đăng nhập" if register else "Chưa có tài khoản?  Đăng ký", 570, show_page.bind(Page.LOGIN if register else Page.REGISTER))
	username.grab_focus()

func authenticate() -> void:
	if worker.is_started(): return
	if page == Page.REGISTER and password.text != confirmation.text:
		message.text = "Mật khẩu xác nhận chưa khớp."
		return
	message.text = ""
	message.add_theme_color_override("font_color", AUTH_ERROR)
	var request := account.authenticate.bind(username.text, password.text, page == Page.REGISTER)
	if worker.start(request) != OK:
		message.text = "Không thể xác thực. Hãy thử lại."
		return
	submit.disabled = true
	username.editable = false
	submit.text = "Đang xác thực…"
	password.clear()
	if page == Page.REGISTER: confirmation.clear()

func add_choice(index: int, caption: String, detail: String, action: Callable) -> void:
	var card := Button.new()
	var y := 274 + choices.size() * (111 if page == Page.CREATE else 122)
	place(card, Rect2(86, y, 460, 103 if page == Page.CREATE else 112), 25, IVORY)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = caption
	card.draw.connect(Preview.draw_choice.bind(card, index, caption, detail))
	card.pressed.connect(action)
	choices.append(card)

func show_character() -> void:
	var creating := page == Page.CREATE
	preview = Preview.new()
	preview.creating = creating
	preview.count = account.characters.size()
	preview.capacity = Accounts.MAX_CHARACTERS
	form.add_child(preview)
	var back := button("‹   Quay lại" if creating else "‹   Đăng xuất", 56, go_back)
	back.position.x = 64
	back.size.x = 200
	back.add_theme_stylebox_override("normal", style(INK, GOLD))
	message = label("", 999, 22, Color("ffb398"), true)
	message.position.x = 390
	message.size.x = 1140
	submit = button("Tạo và vào game" if creating else "Vào game", 915, enter_game, true)
	submit.position.x = 1040
	submit.size.x = 308
	if creating:
		for i in Preview.CLASSES.size():
			add_choice(i, Preview.Gear.CLASSES[Preview.CLASSES[i]], Preview.Classes.NAMES[Preview.CLASSES[i]], pick_class.bind(i))
		nickname = field("", "Tên nhân vật mới (2–16 ký tự)", 875)
		nickname.position.x = 572
		nickname.size = Vector2(442, 66)
		nickname.max_length = 16
		nickname.text_submitted.connect(func(_text: String): enter_game())
		pick_class(0)
		nickname.grab_focus()
		return
	for i in Accounts.MAX_CHARACTERS:
		if i < preview.count:
			var row: Dictionary = account.characters[i]
			var index := Preview.CLASSES.find(row.class_id)
			var description := "%s   ·   Cấp %d" % [Preview.Gear.CLASSES.get(row.class_id, "Chưa hỗ trợ"), row.level]
			if row.class_id == Accounts.RETIRED_CLASS: description = "Lớp đã ngừng hỗ trợ"
			add_choice(index, row.name, description, pick_character.bind(i))
			choices[i].disabled = index < 0
			if row.class_id == Accounts.RETIRED_CLASS: choices[i].tooltip_text = Accounts.RETIRED_SLOT
		else:
			add_choice(-1, "Tạo nhân vật", "Ô trống", show_page.bind(Page.CREATE))
	if Accounts.TestCharacters.available(): show_testers()
	var selected_name := label("", 924, 32, GOLD, true)
	selected_name.name = "SelectedName"
	selected_name.position.x = 530
	selected_name.size.x = 480
	if selected >= 0 and selected < preview.count and not choices[selected].disabled:
		pick_character(selected)
	else:
		selected = -1
		selected_name.text = "Chưa có nhân vật" if preview.count == 0 else "Chưa có nhân vật có thể chơi"
		submit.text = "Tạo nhân vật"
		submit.disabled = preview.count >= Accounts.MAX_CHARACTERS
	if not submit.disabled: submit.grab_focus()

# One press enters the game with every skill open.
func show_testers() -> void:
	var caption := label("NHÂN VẬT TEST  ·  Cấp %d, mở hết kỹ năng" % Accounts.TestCharacters.LEVEL, 884, 22, GOLD, true)
	caption.position.x = 1385
	caption.size.x = 474
	for i in Accounts.TestCharacters.CLASSES.size():
		var which := Accounts.TestCharacters.CLASSES[i]
		var tester := Button.new()
		tester.text = Accounts.TestCharacters.title(which)
		tester.tooltip_text = "Vào game rồi nhấn F10 để mở bảng Dev / Tester."
		@warning_ignore("integer_division")
		place(tester, Rect2(1385 + i % 2 * 242, 924 + i / 2 * 70, 232, 62), 25, IVORY)
		tester.add_theme_stylebox_override("normal", style(Color("462333"), GOLD))
		tester.add_theme_stylebox_override("hover", style(RED, GOLD))
		tester.add_theme_stylebox_override("pressed", style(Color("681b29"), GOLD))
		tester.pressed.connect(enter_test.bind(which))
		testers.append(tester)

func enter_test(which: StringName) -> void:
	message.text = account.select_test_character(which)
	if not message.text.is_empty(): return
	submit.disabled = true
	for tester in testers: tester.disabled = true
	start_game(true)

func pick_character(index: int) -> void:
	selected = index
	var row: Dictionary = account.characters[index]
	form.get_node("SelectedName").text = row.name
	var profession := Preview.CLASSES.find(row.class_id)
	submit.disabled = profession < 0
	highlight(index, maxi(0, profession))
	if submit.disabled: message.text = Accounts.RETIRED_SLOT if row.class_id == Accounts.RETIRED_CLASS else Accounts.BAD_CLASS

func pick_class(index: int) -> void:
	highlight(index, index)
	nickname.grab_focus()

func highlight(index: int, profession: int) -> void:
	message.text = ""
	for i in choices.size():
		choices[i].toggle_mode = true
		choices[i].set_pressed_no_signal(i == index)
		choices[i].queue_redraw()
	preview.select(profession)

func go_back() -> void:
	if page == Page.CREATE:
		show_page(Page.CHARACTER)
	else:
		selected = -1
		show_page(Page.LOGIN)

func _unhandled_input(event: InputEvent) -> void:
	if page in [Page.CHARACTER, Page.CREATE] and event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()

func enter_game() -> void:
	if submit.disabled: return
	if page == Page.CREATE:
		message.text = account.create_character(nickname.text, Preview.CLASSES[preview.profession])
	elif selected < 0:
		show_page(Page.CREATE)
		return
	else:
		message.text = account.select_character(account.characters[selected].slot)
		# A stage with an unreadable save starts from nothing and can never write its progress.
		if message.text.is_empty() and HuntSave.new(account.save_path, account.class_id).load_error != OK:
			message.text = BAD_SAVE
	if not message.text.is_empty(): return
	submit.disabled = true
	start_game()

func start_game(is_test_character := false) -> void:
	set_process(false)
	var stage = campus.instantiate()
	stage.player_name = account.nickname
	stage.save_path = account.save_path
	stage.class_id = account.class_id
	stage.is_test_character = is_test_character
	var tree := get_tree()
	tree.root.add_child(stage)
	tree.current_scene = stage
	queue_free()
