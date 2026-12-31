extends SceneTree

func _initialize() -> void:
	await _run()


func _run() -> void:
	var bank = load("res://scripts/quiz_bank.gd").new()
	bank.load_data()
	if bank.sheets.size() != 3:
		push_error("expected 3 sheets")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var limits := {"dept": 6.0, "years": 15.0, "apparel": 6.0}
	for sheet in bank.sheets:
		var made: Array = bank.make_questions(sheet, rng)
		if made.size() != 10 or float(sheet["time_limit"]) != float(limits[str(sheet["id"])]):
			push_error("bad sheet %s" % sheet["id"])
			quit(1)
			return
		var seen := {}
		for question in made:
			var choices: Array = question["choices"]
			if choices.size() != 4 or choices[int(question["correct_index"])] != question["correct"]:
				push_error("bad question %s" % question["prompt"])
				quit(1)
				return
			var unique := {}
			for choice in choices:
				if unique.has(choice):
					push_error("duplicate choice")
					quit(1)
					return
				unique[choice] = true
			if seen.has(question["row_index"]):
				push_error("duplicate row")
				quit(1)
				return
			seen[question["row_index"]] = true

	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if main.theme == null or main.theme.default_font == null:
		push_error("font missing")
		quit(1)
		return
	main._go(main.Screen.NOTES, false)
	await process_frame
	if main.screen != main.Screen.NOTES or main.ui.get_child_count() == 0:
		push_error("notes did not build")
		quit(1)
		return

	main._start_battle(1)
	await create_timer(0.7).timeout
	if not main.quizzing or main.questions.size() != 10 or absf(main.time_limit - 15.0) > 0.01:
		push_error("years battle did not start quizzing=%s limit=%s" % [main.quizzing, main.time_limit])
		quit(1)
		return
	for _n in 10:
		var token: int = main.play_token
		var correct: int = int(main.current_q["correct_index"])
		main._on_pick(token, correct)
		await create_timer(0.6).timeout
	if main.screen != main.Screen.VICTORY or main.misses.size() != 0 or main.lives != 3:
		push_error("expected perfect victory, screen=%s misses=%s lives=%s" % [main.screen, main.misses.size(), main.lives])
		quit(1)
		return

	main._start_battle(0)
	await create_timer(0.7).timeout
	if absf(main.time_limit - 6.0) > 0.01:
		push_error("dept timer")
		quit(1)
		return
	for _n in 3:
		var token: int = main.play_token
		var correct: int = int(main.current_q["correct_index"])
		var wrong: int = 0 if correct != 0 else 1
		main._on_pick(token, wrong)
		await create_timer(1.15).timeout
	if main.screen != main.Screen.DEFEAT or main.lives != 0 or main.misses.size() != 3:
		push_error("expected defeat, screen=%s lives=%s index=%s misses=%s" % [main.screen, main.lives, main.question_index, main.misses.size()])
		quit(1)
		return
	for miss in main.misses:
		if str(miss["correct"]).is_empty():
			push_error("defeat review missing correct answer")
			quit(1)
			return

	print("SELF_TEST_OK")
	quit(0)
