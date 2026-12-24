extends Control

const CAMPUS := "res://world/campus.tscn"
const BACKDROP := preload("res://world/hud_art/entrance.png")
const Accounts := preload("res://world/local_accounts.gd")
const GOLD := Color("ffcf80")
const IVORY := Color("fff3df")
const MUTED := Color("d4bcc2")
const RED := Color("a62a32")
const INK := Color("170f21")
const WIDTH := 520
enum Page { LOADING, LOGIN, REGISTER, CHARACTER }

var account := Accounts.new()
# Exported release builds always ask for a password.
var skip_login := OS.is_debug_build() and "--skip-login" in OS.get_cmdline_user_args()
var page := Page.LOADING
var campus: PackedScene
var elapsed := 0.0
var progress := 0.0
var worker := Thread.new()
var form := Control.new()
var message: Label
var submit: Button
var username: LineEdit
var password: LineEdit
var confirmation: LineEdit
var nickname: LineEdit
var heading := SystemFont.new()
var regular := SystemFont.new()

func _ready() -> void:
	get_window().title = "Jujutsu Kaisen • Cao chuyên Tokyo"
	regular.font_names = PackedStringArray(["Segoe UI", "Tahoma", "DejaVu Sans"])
	regular.font_weight = 600
	heading.font_names = PackedStringArray(["Impact", "Bahnschrift", "DejaVu Sans"])
	add_child(form)
	resized.connect(layout)
	layout()
	show_page(Page.LOADING)
	if ResourceLoader.load_threaded_request(CAMPUS, "PackedScene") != OK:
		load_failed()

func layout() -> void:
	var factor := minf(size.x / 1920.0, size.y / 1080.0)
	form.scale = Vector2.ONE * factor
	if page == Page.CHARACTER:
		form.position = ((size - Vector2(1920, 1080) * factor) / 2).round()
	else:
		form.position = Vector2(size.x * 0.766 - WIDTH * factor / 2, size.y / 2 - 398 * factor).round()
	queue_redraw()

func _process(dt: float) -> void:
	if page == Page.LOADING:
		elapsed += dt
		if campus:
			if skip_login:
				skip_login = false
				if account.open_recent():
					start_game()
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
			message.add_theme_color_override("font_color", GOLD)
		elif error.is_empty():
			show_page(Page.CHARACTER)
		else:
			message.add_theme_color_override("font_color", Color("ffb398"))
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
	if page == Page.CHARACTER:
		draw_rect(Rect2(Vector2.ZERO, size), INK)
		return
	var art_size := BACKDROP.get_size()
	art_size *= maxf(size.x / art_size.x, size.y / art_size.y)
	draw_texture_rect(BACKDROP, Rect2((size - art_size) / 2, art_size), false)
	draw_set_transform(form.position, 0, form.scale)
	if page == Page.LOADING:
		draw_rect(Rect2(0, 485, WIDTH, 7), Color("160e21"))
		draw_rect(Rect2(0, 485, WIDTH * progress, 7), GOLD)
		return
	var panel := Rect2(-52, 150, WIDTH + 104, 649)
	draw_style_box(style(Color("180f21f5"), Color("da994d"), 16), panel)
	draw_style_box(style(Color.TRANSPARENT, Color("804637"), 12), panel.grow(-7))
	for y in [158, 791]:
		var point := Vector2(WIDTH / 2, y)
		draw_line(point - Vector2(86,0), point + Vector2(86,0), GOLD, 2)
		draw_colored_polygon([point + Vector2(-13,0), point + Vector2(0,-8), point + Vector2(13,0), point + Vector2(0,8)], GOLD)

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
	control.add_theme_stylebox_override("normal", style(RED, GOLD) if primary else StyleBoxEmpty.new())
	control.add_theme_stylebox_override("hover", style(RED.lightened(0.15), GOLD) if primary else style(Color("462333"),Color.TRANSPARENT))
	control.add_theme_stylebox_override("pressed", style(Color("681b29"), GOLD))
	control.add_theme_color_override("font_hover_color", IVORY)
	control.pressed.connect(action)
	return control

func field(title: String, hint: String, y: int, secret := false) -> LineEdit:
	if not title.is_empty(): label(title, y, 21, GOLD)
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.secret = secret
	edit.max_length = 128 if secret else 24
	place(edit, Rect2(0,y+40,WIDTH,59), 23, IVORY)
	edit.add_theme_stylebox_override("normal", style(Color("0c0c19"),Color("76504c")))
	edit.add_theme_stylebox_override("focus", style(Color.TRANSPARENT,GOLD))
	edit.add_theme_color_override("font_placeholder_color",Color("a095a7"))
	return edit

func show_page(next: Page) -> void:
	if worker.is_started(): return
	page = next
	for child in form.get_children():
		form.remove_child(child)
		child.queue_free()
	layout()
	if page == Page.CHARACTER:
		show_character()
		return
	var top := 274 if page == Page.LOADING else -8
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
	if page == Page.LOADING:
		var loading := label("Đang tải Cao chuyên Tokyo…", 425, 25, IVORY, true)
		loading.add_theme_color_override("font_outline_color", INK)
		loading.add_theme_constant_override("outline_size", 5)
	else:
		show_auth()

func show_auth() -> void:
	var register := page == Page.REGISTER
	var title := "Đăng ký" if register else "Đăng nhập"
	label(title, 183, 38, IVORY, true)
	var start := 250 if register else 276
	username = field("Tài khoản", "Tên tài khoản", start)
	password = field("Mật khẩu", "Tối thiểu 8 ký tự", start + 109, true)
	username.text_submitted.connect(func(_text): password.grab_focus())
	if register:
		confirmation = field("Xác nhận mật khẩu", "Nhập lại mật khẩu", 468, true)
		password.text_submitted.connect(func(_text): confirmation.grab_focus())
		confirmation.text_submitted.connect(func(_text): authenticate())
	else:
		label("Tài khoản được lưu trên máy này", 520, 20, MUTED, true)
		password.text_submitted.connect(func(_text): authenticate())
	submit = button(title, 643, authenticate, true)
	button("Đã có tài khoản?  Đăng nhập" if register else "Chưa có tài khoản?  Đăng ký", 722, show_page.bind(Page.LOGIN if register else Page.REGISTER))
	username.grab_focus()

func authenticate() -> void:
	if worker.is_started(): return
	if page == Page.REGISTER and password.text != confirmation.text:
		message.text = "Mật khẩu xác nhận chưa khớp."
		return
	message.text = ""
	var request := account.authenticate.bind(username.text, password.text, page == Page.REGISTER)
	if worker.start(request) != OK:
		message.text = "Không thể xác thực. Hãy thử lại."
		return
	submit.disabled = true
	username.editable = false
	submit.text = "Đang xác thực…"
	password.clear()
	if page == Page.REGISTER: confirmation.clear()

func show_character() -> void:
	var preview := preload("res://world/class_preview.gd").new()
	preview.font = regular
	form.add_child(preview)
	var back := button("‹   Quay lại", 50, show_page.bind(Page.LOGIN))
	back.position.x = 64
	back.size.x = 180
	back.add_theme_stylebox_override("normal", style(INK, GOLD))
	var existing := not account.nickname.is_empty()
	if existing:
		var name_label := label(account.nickname, 921, 32, GOLD, true)
		name_label.position.x = 568
		name_label.size.x = 430
	else:
		nickname = field("", "Nhập tên nhân vật (2–16 ký tự)", 877)
		nickname.position.x = 568
		nickname.size.x = 430
		nickname.size.y = 66
		nickname.max_length = 16
		nickname.text_submitted.connect(func(_text): enter_game())
	message = label("", 997, 22, Color("ffb398"), true)
	message.position.x = 460
	message.size.x = 1000
	submit = button("Tiếp tục" if existing else "Tạo nhân vật", 917, enter_game, true)
	submit.position.x = 1018
	submit.size.x = 244
	if existing: submit.grab_focus()
	else: nickname.grab_focus()

func enter_game() -> void:
	if submit.disabled: return
	if account.nickname.is_empty():
		message.text = account.create_character(nickname.text)
		if not message.text.is_empty(): return
	submit.disabled = true
	start_game()

func start_game() -> void:
	set_process(false)
	var stage = campus.instantiate()
	stage.player_name = account.nickname
	stage.save_path = account.save_path
	var tree := get_tree()
	tree.root.add_child(stage)
	tree.current_scene = stage
	queue_free()
