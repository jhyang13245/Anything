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
var _rub_cooldown := 0.0
var _lid_lift := 0.0
var _hint: Label


func _ready() -> void:
	_jars = [
		_jar("씨간장", Vector2(175, 735), 82.0, true),
		_jar("된장 — 2025", Vector2(390, 730), 68.0, true),
		_jar("고추장 — 2025", Vector2(575, 735), 58.0, true),
		_jar("하람이 몫", Vector2(160, 1015), 56.0, true),
		_jar("미영이 몫", Vector2(365, 1020), 62.0, false),
		_jar("지우 몫 — 2002", Vector2(568, 1015), 54.0, true),
	]
	# 프롤로그에서 본 '지우 몫'은 이미 깨끗하다
	_jars[5]["progress"] = 1.0
	_jars[5]["done"] = true
	_jars[5]["polished"] = true

	add_day_hud()
	_hint = make_hint(Story.CH1_HINT)
	_hint.visible = false
	set_rain(0.0)

	await say(Story.CH1_INTRO)
	_phase = "play"
	_hint.visible = true


func _jar(label: String, pos: Vector2, r: float, readable: bool) -> Dictionary:
	return {
		"label": label, "pos": pos, "r": r, "readable": readable,
		"progress": 0.0, "done": false, "polished": false,
	}


func _label_rect(jar: Dictionary) -> Rect2:
	var w := clampf(jar["r"] * 2.2, 130.0, 176.0)
	var h := 54.0
	var center: Vector2 = jar["pos"] + Vector2(0, -jar["r"] * 0.95)
	return Rect2(center - Vector2(w, h) / 2.0, Vector2(w, h))


func _jar_at(point: Vector2) -> int:
	for i in _jars.size():
		if _label_rect(_jars[i]).grow(24).has_point(point):
			return i
	for i in _jars.size():
		var jar: Dictionary = _jars[i]
		var p: Vector2 = jar["pos"]
		var r: float = jar["r"]
		if absf(point.x - p.x) <= r and point.y <= p.y and point.y >= p.y - r * 2.15:
			return i
	return -1


func _tick(delta: float) -> void:
	_rub_cooldown = maxf(0.0, _rub_cooldown - delta)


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
			if _active >= 0 and not _label_rect(_jars[_active]).grow(20).has_point(event.position):
				_polish(_active)
				_active = -1
		else:
			_active = -1
	elif event is InputEventMouseMotion and _active >= 0:
		var jar: Dictionary = _jars[_active]
		if _label_rect(jar).grow(24).has_point(event.position):
			_rub(_active, event.relative.length(), event.position)


func _rub(index: int, amount: float, at: Vector2) -> void:
	var jar: Dictionary = _jars[index]
	if jar["done"]:
		return
	if _rub_cooldown <= 0.0:
		sfx("rub", randf_range(0.8, 1.2), -6.0)
		_rub_cooldown = 0.07
		emit_particles(at, 2, "dot", Color(0.62, 0.56, 0.46, 0.8), 120.0, 0.5)
	if not jar["readable"]:
		jar["progress"] = minf(MIYOUNG_CAP, jar["progress"] + amount * RUB_FACTOR)
		_miyoung_effort += amount * RUB_FACTOR
		if _miyoung_effort >= MIYOUNG_TRIGGER and not GameState.get_flag("ch1_miyoung_seen"):
			GameState.set_flag("ch1_miyoung_seen")
			_active = -1
			_talk(Story.CH1_MIYOUNG)
		return
	jar["progress"] = minf(1.0, jar["progress"] + amount * RUB_FACTOR)
	if jar["progress"] >= 1.0:
		_active = -1
		_complete_label(index)


func _complete_label(index: int) -> void:
	var ok: bool = await _spend_action()
	if not ok:
		_jars[index]["progress"] = 0.95
		return
	_jars[index]["done"] = true
	var rect := _label_rect(_jars[index])
	emit_particles(rect.get_center(), 8, "spark", Color(1, 0.88, 0.5), 200.0, 0.8)
	sfx("chime", 1.0 + index * 0.06, -6.0)
	_check_all_done()


func _polish(index: int) -> void:
	var jar: Dictionary = _jars[index]
	if jar["polished"]:
		return
	var ok: bool = await _spend_action()
	if not ok:
		return
	jar["polished"] = true
	sfx("rub", 0.7)
	emit_particles(jar["pos"] + Vector2(0, -jar["r"]), 6, "spark", Color(1, 0.95, 0.8), 150.0, 0.6)


## 작업 1회를 쓴다. 남은 작업이 없으면 밤 화면을 보여주고 다음 날로 넘긴 뒤 false.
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
		_hint.text = "아직 닦지 않은 라벨이 하나 남았어요"
		return
	_phase = "talk"
	await say(Story.CH1_ALL_DONE)
	_phase = "open_jiwoo"
	_hint.text = "'지우 몫' 독을 눌러 뚜껑을 열어보세요"


func _open_jiwoo_jar() -> void:
	_phase = "done"
	_hint.visible = false
	sfx("lid", 1.2)
	var tw := create_tween()
	tw.tween_property(self, "_lid_lift", 60.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	await show_paper(Story.LETTER_2_TITLE, Story.LETTER_2)
	GameState.add_letter("2")
	await say(Story.CH1_END)
	go("slice_end")


func _draw() -> void:
	# 봄 하늘, 먼 산, 돌담, 새잎 난 감나무
	Art.sky(self, Rect2(0, 0, 720, 480), [Color("bcdbe6"), Color("e3ecdf"), Color("f1ead6")])
	Art.mountains(self, 720, 330, 110, Color("a9c1a3"), 2.5)
	Art.persimmon_tree(self, Vector2(640, 470), 1.2, 0, 0.55, sin(time * 0.7) * 0.4)
	_draw_stone_wall(Rect2(0, 330, 720, 140))
	Art.platform(self, Rect2(20, 470, 680, 610))
	for i in _jars.size():
		var jar: Dictionary = _jars[i]
		var opening := i == 5 and _lid_lift > 0.0
		Art.jar(self, jar["pos"], jar["r"], not opening, Color(1, 1, 1), 0.0 if jar["polished"] else 0.55)
		if opening:
			var rim: Vector2 = jar["pos"] + Vector2(0, -jar["r"] * 2.05 - jar["r"] * 0.04)
			Art.lid(self, rim, jar["r"] * 0.58 * 1.18, _lid_lift)
		_draw_label(i, jar)
	draw_particles()


func _draw_label(index: int, jar: Dictionary) -> void:
	var rect := _label_rect(jar)
	# 꼬리표 끈
	var neck: Vector2 = jar["pos"] + Vector2(0, -jar["r"] * 1.85)
	draw_line(neck + Vector2(-jar["r"] * 0.5, 0), rect.position + Vector2(14, 0), Color(0.75, 0.6, 0.4), 2.0, true)
	draw_line(neck + Vector2(jar["r"] * 0.5, 0), rect.position + Vector2(rect.size.x - 14, 0), Color(0.75, 0.6, 0.4), 2.0, true)
	var p: float = jar["progress"]
	var highlight := index == 5 and _phase == "open_jiwoo" and fmod(time, 1.0) < 0.6
	Art.label_tag(self, rect, jar["label"], p, 1.0 - p, highlight)


func _draw_stone_wall(rect: Rect2) -> void:
	draw_rect(rect, Color("b9ad98"))
	var y := rect.position.y + 16
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x - (row % 2) * 30
		while x < rect.end.x:
			var w := 56.0 + fmod((x + y) * 0.37, 26.0)
			draw_colored_polygon(Art.ellipse(Vector2(x + w / 2.0, y + 14), w / 2.0 - 3, 14), Color("cfc4b0").darkened(fmod(x * 0.013 + row * 0.1, 0.18)))
			x += w
		y += 30
		row += 1
	# 담장 기와
	draw_rect(Rect2(rect.position.x, rect.position.y - 18, rect.size.x, 22), Art.ROOF)
	var tx := rect.position.x
	while tx < rect.end.x:
		draw_circle(Vector2(tx + 10, rect.position.y + 2), 9, Art.ROOF_DARK)
		tx += 22
