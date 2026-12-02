extends "res://scripts/scenes/base_scene.gd"
## 1장 「풀 베고, 독 닦고」: 장독 라벨을 문질러 닦는다. '미영이 몫'은 아무리 닦아도 읽히지 않는다.
## 라벨 하나를 다 닦거나 독 하나를 닦을 때마다 하루 작업을 1회 쓴다.

const RUB_FACTOR := 0.0035
const MIYOUNG_CAP := 0.3
const MIYOUNG_TRIGGER := 2.5

var _phase := "intro"
var _jars: Array = []
var _active := -1
var _miyoung_effort := 0.0
var _hint: Label


func _ready() -> void:
	_jars = [
		_jar("씨간장", Vector2(180, 520), 92.0, true),
		_jar("된장 — 2025", Vector2(390, 540), 76.0, true),
		_jar("고추장 — 2025", Vector2(570, 550), 66.0, true),
		_jar("하람이 몫", Vector2(160, 850), 64.0, true),
		_jar("미영이 몫", Vector2(360, 850), 70.0, false),
		_jar("지우 몫 — 2002", Vector2(560, 850), 60.0, true),
	]
	# 프롤로그에서 본 '지우 몫'은 이미 깨끗하다
	_jars[5]["progress"] = 1.0
	_jars[5]["done"] = true

	add_day_hud()

	_hint = make_label(Story.CH1_HINT, 24, Color(0.3, 0.25, 0.2))
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.offset_left = 40
	_hint.offset_right = -40
	_hint.offset_top = 1080
	_hint.offset_bottom = 1170
	_hint.visible = false
	add_child(_hint)

	await say(Story.CH1_INTRO)
	_phase = "play"
	_hint.visible = true


func _jar(label: String, pos: Vector2, r: float, readable: bool) -> Dictionary:
	return {
		"label": label, "pos": pos, "r": r, "readable": readable,
		"progress": 0.0, "done": false, "polished": false,
	}


func _label_rect(jar: Dictionary) -> Rect2:
	var w := 170.0
	var h := 56.0
	return Rect2(jar["pos"] + Vector2(-w / 2.0, -h / 2.0 + 6), Vector2(w, h))


func _jar_at(point: Vector2) -> int:
	for i in _jars.size():
		var jar: Dictionary = _jars[i]
		if point.distance_to(jar["pos"]) <= jar["r"]:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if _phase == "open_jiwoo":
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _jar_at(event.position) == 5:
				_open_jiwoo_jar()
		return
	if _phase != "play":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_active = _jar_at(event.position)
			if _active >= 0 and not _label_rect(_jars[_active]).has_point(event.position):
				_polish(_active)
				_active = -1
		else:
			_active = -1
	elif event is InputEventMouseMotion and _active >= 0:
		var jar: Dictionary = _jars[_active]
		if _label_rect(jar).grow(20).has_point(event.position):
			_rub(_active, event.relative.length())


func _rub(index: int, amount: float) -> void:
	var jar: Dictionary = _jars[index]
	if jar["done"]:
		return
	if not jar["readable"]:
		jar["progress"] = minf(MIYOUNG_CAP, jar["progress"] + amount * RUB_FACTOR)
		_miyoung_effort += amount * RUB_FACTOR
		queue_redraw()
		if _miyoung_effort >= MIYOUNG_TRIGGER and not GameState.get_flag("ch1_miyoung_seen"):
			GameState.set_flag("ch1_miyoung_seen")
			_active = -1
			_talk(Story.CH1_MIYOUNG)
		return
	jar["progress"] = minf(1.0, jar["progress"] + amount * RUB_FACTOR)
	queue_redraw()
	if jar["progress"] >= 1.0:
		_active = -1
		_complete_label(index)


func _complete_label(index: int) -> void:
	var ok: bool = await _spend_action()
	if not ok:
		_jars[index]["progress"] = 0.95
		queue_redraw()
		return
	_jars[index]["done"] = true
	queue_redraw()
	_check_all_done()


func _polish(index: int) -> void:
	var jar: Dictionary = _jars[index]
	if jar["polished"]:
		return
	var ok: bool = await _spend_action()
	if not ok:
		return
	jar["polished"] = true
	queue_redraw()


## 작업 1회를 쓴다. 남은 작업이 없으면 저녁 화면을 보여주고 다음 날로 넘긴 뒤 false.
func _spend_action() -> bool:
	if GameState.use_action():
		return true
	_phase = "night"
	_hint.visible = false
	await show_sunset()
	_phase = "play"
	_hint.visible = true
	return false


func _talk(lines: Array) -> void:
	var previous := _phase
	_phase = "talk"
	await say(lines)
	if _phase == "talk":
		_phase = previous
	_check_all_done()


func _check_all_done() -> void:
	if _phase != "play":
		return
	for jar in _jars:
		if jar["readable"] and not jar["done"]:
			return
	if not GameState.get_flag("ch1_miyoung_seen"):
		return
	_phase = "talk"
	await say(Story.CH1_ALL_DONE)
	_phase = "open_jiwoo"
	_hint.text = "'지우 몫' 독을 눌러 뚜껑을 열어보세요"
	queue_redraw()


func _open_jiwoo_jar() -> void:
	_phase = "done"
	_hint.visible = false
	await show_paper(Story.LETTER_2_TITLE, Story.LETTER_2)
	GameState.add_letter("2")
	await say(Story.CH1_END)
	go("slice_end")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.9, 0.82))
	# 장독대 단
	draw_rect(Rect2(30, 400, 660, 600), Color(0.76, 0.7, 0.6))
	draw_rect(Rect2(30, 990, 660, 20), Color(0.6, 0.55, 0.48))
	for i in _jars.size():
		var jar: Dictionary = _jars[i]
		var body := Color(0.45, 0.27, 0.16) if jar["polished"] or i == 5 else Color(0.5, 0.42, 0.34)
		draw_jar(jar["pos"], jar["r"], true, body)
		_draw_label(jar, i == 5 and _phase == "open_jiwoo")


func _draw_label(jar: Dictionary, highlight: bool) -> void:
	var rect := _label_rect(jar)
	var p: float = jar["progress"]
	draw_rect(rect, Color(0.97, 0.94, 0.85))
	draw_string(get_theme_default_font(), rect.position + Vector2(0, rect.size.y * 0.66), jar["label"],
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, Color(0.2, 0.12, 0.08, p))
	# 먼지
	draw_rect(rect, Color(0.55, 0.5, 0.42, (1.0 - p) * 0.9))
	if highlight:
		draw_rect(rect.grow(8), Color(1, 0.8, 0.3), false, 4.0)
