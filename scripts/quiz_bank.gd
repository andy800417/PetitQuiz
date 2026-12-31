extends RefCounted

const DATA_PATH := "res://data/quiz.json"
const QUESTIONS_PER_BATTLE := 10

var sheets: Array = []


func load_data() -> void:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("無法讀取題庫：%s" % DATA_PATH)
		sheets = []
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("題庫格式不正確")
		sheets = []
		return
	sheets = parsed["sheets"]


func make_questions(sheet: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rows: Array = sheet["rows"]
	var order: Array = []
	for index in rows.size():
		order.append(index)
	_shuffle(order, rng)
	var count: int = mini(QUESTIONS_PER_BATTLE, order.size())
	var questions: Array = []
	for n in count:
		questions.append(_make_one(sheet, int(order[n]), rng))
	_shuffle(questions, rng)
	return questions


func _make_one(sheet: Dictionary, row_index: int, rng: RandomNumberGenerator) -> Dictionary:
	var rows: Array = sheet["rows"]
	var row: Array = rows[row_index]
	var directions: Array = sheet["directions"]
	var direction: Dictionary = directions[rng.randi_range(0, directions.size() - 1)]
	var prompt_field := int(direction["prompt"])
	var answer_field := int(direction["answer"])
	var correct := str(row[answer_field])
	var prompt_value := str(row[prompt_field])
	var pool: Array = []
	for other in rows:
		var candidate := str(other[answer_field])
		if candidate == correct or candidate == "" or candidate in pool:
			continue
		pool.append(candidate)
	_shuffle(pool, rng)
	var choices: Array = [correct]
	for candidate in pool:
		if choices.size() >= 4:
			break
		choices.append(candidate)
	while choices.size() < 4:
		choices.append("—")
	_shuffle(choices, rng)
	return {
		"prompt": str(direction["template"]).replace("%s", prompt_value),
		"choices": choices,
		"correct_index": choices.find(correct),
		"correct": correct,
		"row_index": row_index,
	}


func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for index in range(items.size() - 1, 0, -1):
		var swap := rng.randi_range(0, index)
		var saved = items[index]
		items[index] = items[swap]
		items[swap] = saved
