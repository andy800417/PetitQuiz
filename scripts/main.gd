extends Control

enum Screen { MENU, NOTES, SELECT, QUIZ, VICTORY, DEFEAT }

const QUESTIONS_PER_BATTLE := 10
const STARTING_LIVES := 3

const INK := Color("#2a241c")
const INK_SOFT := Color("#5c5144")
const CREAM := Color("#fff8ee")
const GOLD := Color("#d4b56a")
const NAVY := Color("#1b2a4a")

var bank := preload("res://scripts/quiz_bank.gd").new()
var rng := RandomNumberGenerator.new()

var bg: TextureRect
var veil: ColorRect
var ui: Control
var fade_tween: Tween
var bold_font: Font

var screen: int = Screen.MENU
var note_tab: int = 0
var play_token: int = 0
var current_sheet: Dictionary = {}
var questions: Array = []
var question_index: int = 0
var lives: int = STARTING_LIVES
var misses: Array = []
var current_q: Dictionary = {}

var quizzing := false
var locked := true
var focus_hold := false
var time_left := 0.0
var time_limit := 3.0
var timer_fill: ColorRect
var timer_label: Label
var choice_buttons: Array = []
var life_styles: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var font: Font = load("res://assets/fonts/NotoSansTC-Subset.otf")
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 1.1
	bold_font = bold
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 22
	_setup_chrome()
	bank.load_data()
	rng.randomize()
	_go(Screen.MENU, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focus_hold = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focus_hold = false


func _process(delta: float) -> void:
	if not quizzing or locked or timer_fill == null:
		return
	if focus_hold:
		timer_label.text = "暫停"
		return
	time_left = maxf(time_left - delta, 0.0)
	_paint_timer()
	if time_left <= 0.0:
		_on_pick(play_token, -1)


func _unhandled_input(event: InputEvent) -> void:
	if not quizzing or locked:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			var key := key_event.keycode
			var choice := -1
			match key:
				KEY_1, KEY_KP_1:
					choice = 0
				KEY_2, KEY_KP_2:
					choice = 1
				KEY_3, KEY_KP_3:
					choice = 2
				KEY_4, KEY_KP_4:
					choice = 3
			if choice >= 0:
				_on_pick(play_token, choice)


func _setup_chrome() -> void:
	bg = TextureRect.new()
	_fill(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	veil = ColorRect.new()
	_fill(veil)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	ui = Control.new()
	_fill(ui)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)


func _go(next_screen: int, animate: bool = true) -> void:
	play_token += 1
	quizzing = false
	locked = true
	screen = next_screen
	if fade_tween:
		fade_tween.kill()
	if not animate:
		ui.modulate.a = 1.0
		_render()
		return
	fade_tween = create_tween()
	fade_tween.tween_property(ui, "modulate:a", 0.0, 0.16)
	fade_tween.tween_callback(_render)
	fade_tween.tween_property(ui, "modulate:a", 1.0, 0.2)


func _render() -> void:
	timer_fill = null
	timer_label = null
	choice_buttons.clear()
	life_styles.clear()
	for child in ui.get_children():
		ui.remove_child(child)
		child.free()
	match screen:
		Screen.MENU:
			_set_scene("res://assets/backgrounds/wizard_01.jpg", Color(1, 0.98, 0.94, 0.28))
			_build_menu()
		Screen.NOTES:
			_set_scene("res://assets/backgrounds/wizard_02.jpg", Color(0.97, 0.95, 0.9, 0.5))
			_build_notes()
		Screen.SELECT:
			_set_scene("res://assets/backgrounds/wizard_03.jpg", Color(0.95, 0.94, 0.9, 0.34))
			_build_select()
		Screen.QUIZ:
			_set_scene("res://assets/backgrounds/wizard_03.jpg", Color(0.94, 0.93, 0.9, 0.42))
			_show_question()
		Screen.VICTORY:
			_set_scene("res://assets/backgrounds/wizard_04.jpg", Color(1, 0.97, 0.9, 0.34))
			_build_victory()
		Screen.DEFEAT:
			_set_scene("res://assets/backgrounds/wizard_05.jpg", Color(0.93, 0.93, 0.96, 0.46))
			_build_defeat()


func _set_scene(path: String, veil_color: Color) -> void:
	bg.texture = load(path)
	veil.color = veil_color


func _build_menu() -> void:
	var box := _column()
	var title := _label("PetitQuiz", 72, NAVY, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", bold_font)
	box.add_child(title)
	box.add_child(_spacer())
	var read := _button("閱讀筆記", false)
	read.custom_minimum_size.y = 112
	read.add_theme_font_size_override("font_size", 36)
	read.pressed.connect(_go.bind(Screen.NOTES))
	box.add_child(read)
	var start := _button("開始測驗", true)
	start.custom_minimum_size.y = 112
	start.add_theme_font_size_override("font_size", 36)
	start.pressed.connect(_go.bind(Screen.SELECT))
	box.add_child(start)
	box.add_child(_spacer())
	box.add_child(_label("Made by Andy", 18, NAVY, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("ver.1.0.0.0", 18, NAVY, HORIZONTAL_ALIGNMENT_CENTER))


func _build_notes() -> void:
	var box := _column()
	var plate := _plate(0.9)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(plate)
	var inner := _vbox(12)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_child(inner)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var title := _label("閱讀筆記", 32, NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _button("返回", false)
	back.custom_minimum_size = Vector2(120, 52)
	back.add_theme_font_size_override("font_size", 20)
	back.pressed.connect(_go.bind(Screen.MENU))
	header.add_child(back)
	inner.add_child(header)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for index in bank.sheets.size():
		var sheet: Dictionary = bank.sheets[index]
		var tab := _button(str(sheet["title"]), index == note_tab)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 52
		tab.add_theme_font_size_override("font_size", 18)
		tab.pressed.connect(_select_tab.bind(index))
		tabs.add_child(tab)
	inner.add_child(tabs)

	var sheet: Dictionary = bank.sheets[note_tab]
	var columns: Array = sheet["columns"]
	inner.add_child(_label("　".join(columns), 16, INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)

	var list := _vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_fit_scroll(scroll, list)
	for row in sheet["rows"]:
		list.add_child(_note_card(row))


func _select_tab(index: int) -> void:
	note_tab = index
	_render.call_deferred()


func _note_card(row: Array) -> PanelContainer:
	var card := _plate(0.72, 14)
	var inner := _vbox(4)
	card.add_child(inner)
	var head := _label(str(row[0]), 24, NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	inner.add_child(head)
	if row.size() > 1:
		inner.add_child(_label(str(row[1]), 20, INK, HORIZONTAL_ALIGNMENT_LEFT))
	if row.size() > 2 and str(row[2]) != "":
		inner.add_child(_label(str(row[2]), 17, INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))
	return card


func _build_select() -> void:
	var box := _column()
	var intro := _plate(0.9)
	box.add_child(intro)
	var intro_box := _vbox(6)
	intro.add_child(intro_box)
	intro_box.add_child(_label("選擇挑戰", 34, NAVY, HORIZONTAL_ALIGNMENT_CENTER))
	intro_box.add_child(_label("三個主題各 10 題。每場 3 點生命，答錯或逾時扣 1 點。", 18, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))

	var list := _vbox(12)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(list)
	for index in bank.sheets.size():
		var sheet: Dictionary = bank.sheets[index]
		var card := _button("", true)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_start_battle.bind(index))
		var card_text := _vbox(4)
		card_text.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_text.offset_left = 12
		card_text.offset_top = 8
		card_text.offset_right = -12
		card_text.offset_bottom = -8
		card_text.alignment = BoxContainer.ALIGNMENT_CENTER
		card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card_title := _label(str(sheet["title"]), 44, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card_time := _label("每題 %s 秒" % str(sheet["time_limit"]), 32, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		card_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_text.add_child(card_title)
		card_text.add_child(card_time)
		card.add_child(card_text)
		list.add_child(card)

	var back := _button("返回主選單", false)
	back.pressed.connect(_go.bind(Screen.MENU))
	box.add_child(back)


func _start_battle(sheet_index: int) -> void:
	current_sheet = bank.sheets[sheet_index]
	rng.randomize()
	questions = bank.make_questions(current_sheet, rng)
	question_index = 0
	lives = STARTING_LIVES
	misses = []
	_go(Screen.QUIZ)


func _show_question() -> void:
	current_q = questions[question_index]
	time_limit = float(current_sheet["time_limit"])
	time_left = time_limit
	var my_token := play_token

	var box := _column(12)
	var plate := _plate(0.9)
	box.add_child(plate)
	var head := _vbox(8)
	plate.add_child(head)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var title := _label(str(current_sheet["title"]), 26, NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var leave := _button("離開", false)
	leave.custom_minimum_size = Vector2(96, 46)
	leave.add_theme_font_size_override("font_size", 18)
	leave.pressed.connect(_go.bind(Screen.MENU))
	top.add_child(leave)
	head.add_child(top)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 12)
	status.alignment = BoxContainer.ALIGNMENT_CENTER
	var progress := _label("第 %d / %d 題" % [question_index + 1, questions.size()], 18, INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	status.add_child(progress)
	status.add_child(_lives_row(lives))
	head.add_child(status)

	var timer_row := HBoxContainer.new()
	timer_row.add_theme_constant_override("separation", 10)
	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 12)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.color = Color(1, 1, 1, 0.45)
	track.clip_contents = true
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_fill = ColorRect.new()
	timer_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_fill.anchor_left = 0.0
	timer_fill.anchor_top = 0.0
	timer_fill.anchor_bottom = 1.0
	timer_fill.anchor_right = 1.0
	timer_fill.offset_right = 0.0
	timer_fill.color = GOLD
	track.add_child(timer_fill)
	timer_row.add_child(track)
	timer_label = _label(str(ceili(time_left)), 20, NAVY, HORIZONTAL_ALIGNMENT_RIGHT)
	timer_label.custom_minimum_size = Vector2(64, 0)
	timer_row.add_child(timer_label)
	head.add_child(timer_row)

	var prompt := _plate(0.9, 18)
	prompt.custom_minimum_size.y = 210
	prompt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var prompt_style := _style(Color(0.99, 0.96, 0.91, 0.94), Color("#c4a15a"), 18, 2)
	prompt_style.content_margin_left = 22
	prompt_style.content_margin_right = 22
	prompt_style.content_margin_top = 28
	prompt_style.content_margin_bottom = 28
	prompt.add_theme_stylebox_override("panel", prompt_style)
	box.add_child(prompt)
	var prompt_label := _label(str(current_q["prompt"]), 36, INK, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prompt.add_child(prompt_label)

	var choices := _vbox(8)
	box.add_child(choices)
	var items: Array = current_q["choices"]
	for index in items.size():
		var choice := _button(str(items[index]), false)
		choice.custom_minimum_size.y = 96
		choice.alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice.add_theme_font_size_override("font_size", 28)
		choice.pressed.connect(_on_pick.bind(my_token, index))
		choices.add_child(choice)
		choice_buttons.append(choice)

	_paint_timer()
	locked = true
	quizzing = false
	_arm_question(my_token)


func _arm_question(my_token: int) -> void:
	var tween := fade_tween
	if tween and tween.is_running():
		tween.finished.connect(_begin_question.bind(my_token), CONNECT_ONE_SHOT)
	else:
		_begin_question(my_token)


func _begin_question(my_token: int) -> void:
	if my_token != play_token:
		return
	time_left = time_limit
	_paint_timer()
	quizzing = true
	locked = false


func _on_pick(my_token: int, choice: int) -> void:
	if my_token != play_token or locked:
		return
	locked = true
	quizzing = false
	var correct_index := int(current_q["correct_index"])
	var correct: bool = choice == correct_index
	_paint_result(choice, correct_index)
	if not correct:
		lives -= 1
		_set_lives(lives)
		misses.append({
			"prompt": str(current_q["prompt"]),
			"picked": "" if choice < 0 else str(current_q["choices"][choice]),
			"correct": str(current_q["correct"]),
			"timeout": choice < 0,
		})
	var delay := 0.45 if correct else 0.95
	await get_tree().create_timer(delay).timeout
	if my_token != play_token:
		return
	if lives <= 0:
		_go(Screen.DEFEAT)
	elif question_index + 1 >= questions.size():
		_go(Screen.VICTORY)
	else:
		question_index += 1
		for child in ui.get_children():
			ui.remove_child(child)
			child.free()
		choice_buttons.clear()
		life_styles.clear()
		timer_fill = null
		_show_question()


func _paint_result(choice: int, correct_index: int) -> void:
	for index in choice_buttons.size():
		var button: Button = choice_buttons[index]
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if index == correct_index:
			_recolor(button, Color("#2f6b45"), Color("#d7eccf"), CREAM)
		elif index == choice:
			_recolor(button, Color("#8d3a34"), Color("#f0c7c2"), CREAM)


func _paint_timer() -> void:
	if timer_fill == null or timer_label == null:
		return
	var ratio := 0.0 if time_limit <= 0.0 else clampf(time_left / time_limit, 0.0, 1.0)
	timer_fill.anchor_right = ratio
	timer_fill.color = GOLD.lerp(Color("#a33b34"), 1.0 - ratio)
	timer_label.text = str(ceili(time_left)) if time_left > 0.0 else "0"


func _build_victory() -> void:
	var box := _column()
	var plate := _plate(0.92)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(plate)
	var inner := _vbox(10)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_child(inner)
	inner.add_child(_label("挑戰成功", 40, NAVY, HORIZONTAL_ALIGNMENT_CENTER))
	inner.add_child(_label(str(current_sheet["title"]), 20, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	inner.add_child(_center(_lives_row(lives)))
	inner.add_child(_label("剩餘生命　%d / %d" % [lives, STARTING_LIVES], 18, INK, HORIZONTAL_ALIGNMENT_CENTER))

	if misses.is_empty():
		inner.add_child(_spacer())
		inner.add_child(_label("這場十題全對", 28, Color("#2f6b45"), HORIZONTAL_ALIGNMENT_CENTER))
		inner.add_child(_spacer())
	else:
		inner.add_child(_label("答錯的題目", 22, NAVY, HORIZONTAL_ALIGNMENT_LEFT))
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		inner.add_child(scroll)
		var list := _vbox(8)
		scroll.add_child(list)
		_fit_scroll(scroll, list)
		for miss in misses:
			list.add_child(_miss_card(miss))

	var again := _button("挑戰其他關卡", true)
	again.pressed.connect(_go.bind(Screen.SELECT))
	inner.add_child(again)
	var menu := _button("返回主選單", false)
	menu.pressed.connect(_go.bind(Screen.MENU))
	inner.add_child(menu)


func _miss_card(miss: Dictionary) -> PanelContainer:
	var card := _plate(0.8, 14)
	var inner := _vbox(4)
	card.add_child(inner)
	inner.add_child(_label(str(miss["prompt"]), 20, INK, HORIZONTAL_ALIGNMENT_LEFT))
	var yours := "逾時未作答" if bool(miss["timeout"]) else str(miss["picked"])
	inner.add_child(_label("你的答案：%s" % yours, 18, Color("#8d3a34"), HORIZONTAL_ALIGNMENT_LEFT))
	inner.add_child(_label("正確答案：%s" % str(miss["correct"]), 18, Color("#2f6b45"), HORIZONTAL_ALIGNMENT_LEFT))
	return card


func _build_defeat() -> void:
	var box := _column()
	var plate := _plate(0.92)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(plate)
	var inner := _vbox(10)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_child(inner)
	inner.add_child(_label("挑戰失敗", 42, NAVY, HORIZONTAL_ALIGNMENT_CENTER))
	inner.add_child(_label(str(current_sheet.get("title", "")), 20, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	inner.add_child(_center(_lives_row(0)))
	inner.add_child(_label("生命點已經用完。下面是這次答錯題目的正確答案。", 18, INK, HORIZONTAL_ALIGNMENT_CENTER))
	if misses.is_empty():
		inner.add_child(_spacer())
	else:
		inner.add_child(_label("答錯的題目", 22, NAVY, HORIZONTAL_ALIGNMENT_LEFT))
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		inner.add_child(scroll)
		var list := _vbox(8)
		scroll.add_child(list)
		_fit_scroll(scroll, list)
		for miss in misses:
			list.add_child(_miss_card(miss))
	var notes := _button("閱讀筆記", true)
	notes.pressed.connect(_go.bind(Screen.NOTES))
	inner.add_child(notes)
	var menu := _button("返回主選單", false)
	menu.pressed.connect(_go.bind(Screen.MENU))
	inner.add_child(menu)


func _lives_row(count: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	life_styles.clear()
	for index in STARTING_LIVES:
		var orb := Panel.new()
		orb.custom_minimum_size = Vector2(22, 22)
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(11)
		style.set_border_width_all(2)
		orb.add_theme_stylebox_override("panel", style)
		life_styles.append(style)
		row.add_child(orb)
	_set_lives(count)
	return row


func _set_lives(count: int) -> void:
	for index in life_styles.size():
		var style: StyleBoxFlat = life_styles[index]
		if index < count:
			style.bg_color = Color("#e0b85a")
			style.border_color = Color("#fff1cc")
		else:
			style.bg_color = Color(1, 1, 1, 0.22)
			style.border_color = Color(1, 1, 1, 0.45)


func _column(separation: int = 16) -> VBoxContainer:
	var margin := MarginContainer.new()
	_fill(margin)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28 if side != "margin_top" else 36)
	ui.add_child(margin)
	var box := _vbox(separation)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(box)
	return box


func _vbox(separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


func _center(node: Control) -> CenterContainer:
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(node)
	return center


func _spacer() -> Control:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _plate(alpha: float, radius: int = 20) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color(0.99, 0.96, 0.91, alpha), Color("#c4a15a"), radius, 2))
	return panel


func _label(text: String, size: int, color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 64
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var font_color := CREAM if primary else INK
	var normal := _style(NAVY if primary else Color(0.99, 0.97, 0.93, 0.95), GOLD, 16, 2)
	var hover := _style(Color("#243864") if primary else Color("#fffdf8"), Color("#e6cb86"), 16, 2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", normal)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color)
	button.add_theme_color_override("font_pressed_color", font_color)
	button.add_theme_font_size_override("font_size", 24)
	return button


func _recolor(button: Button, fill: Color, border: Color, font_color: Color) -> void:
	var style := _style(fill, border, 16, 2)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color)
	button.add_theme_color_override("font_pressed_color", font_color)


func _style(fill: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.16)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style


func _fit_scroll(scroll: ScrollContainer, content: Control) -> void:
	var apply := func() -> void:
		if is_instance_valid(scroll) and is_instance_valid(content):
			content.custom_minimum_size.x = maxf(scroll.size.x - 16.0, 0.0)
	scroll.resized.connect(apply)
	get_tree().process_frame.connect(apply, CONNECT_ONE_SHOT)


func _fill(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0
