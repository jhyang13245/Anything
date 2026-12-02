extends Node
## 저장 데이터와 하루 작업제를 관리하는 전역 상태 (Autoload: GameState)

signal actions_changed(left: int)
signal day_ended(day: int)

const SAVE_PATH := "user://save.json"
const ACTIONS_PER_DAY := 12

var data: Dictionary = {}


func _ready() -> void:
	reset_data()
	load_game()


func reset_data() -> void:
	data = {
		"scene": "title",
		"day": 1,
		"actions_left": ACTIONS_PER_DAY,
		"flags": {},
		"letters": [],
	}


func new_game() -> void:
	reset_data()
	save_game()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) and str(data.get("scene", "title")) != "title"


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("저장 실패: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for key in parsed.keys():
		data[key] = parsed[key]
	# JSON 숫자는 float로 들어오므로 정수로 되돌린다
	data["day"] = int(data.get("day", 1))
	data["actions_left"] = int(data.get("actions_left", ACTIONS_PER_DAY))


# --- 진행 위치 ---------------------------------------------------------

func set_scene(scene_name: String) -> void:
	data["scene"] = scene_name
	save_game()


func current_scene() -> String:
	return str(data.get("scene", "title"))


# --- 하루 작업제 -------------------------------------------------------

func actions_left() -> int:
	return int(data.get("actions_left", ACTIONS_PER_DAY))


func day() -> int:
	return int(data.get("day", 1))


## 작업 1회를 쓴다. 해가 졌으면 false.
func use_action() -> bool:
	var left := actions_left()
	if left <= 0:
		return false
	data["actions_left"] = left - 1
	save_game()
	actions_changed.emit(left - 1)
	return true


func end_day() -> void:
	data["day"] = day() + 1
	data["actions_left"] = ACTIONS_PER_DAY
	save_game()
	day_ended.emit(day())
	actions_changed.emit(ACTIONS_PER_DAY)


# --- 플래그와 편지 -----------------------------------------------------

func set_flag(key: String, value = true) -> void:
	data["flags"][key] = value
	save_game()


func get_flag(key: String, default_value = false):
	return data["flags"].get(key, default_value)


func add_letter(letter_id: String) -> void:
	var letters: Array = data["letters"]
	if not letters.has(letter_id):
		letters.append(letter_id)
		save_game()
