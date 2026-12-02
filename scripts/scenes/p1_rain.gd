extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-1: 2001년 소나기. 할머니는 큰 뚜껑을, 플레이어(일곱 살 지우)는 작은 뚜껑을 닫는다.
## 실패는 없다. 시간이 다 되면 할머니가 나머지를 닫아준다.

const TIME_LIMIT := 30.0
const GRANDMA_INTERVAL := 6.0
const SNAP_DISTANCE := 80.0
const LID_RADIUS := 46.0

var _phase := "intro"   # intro, play, done
var _elapsed := 0.0
var _grandma_timer := 0.0
var _rain: Array = []
var _rng := RandomNumberGenerator.new()

# 큰 독(할머니 담당)과 작은 독(플레이어 담당)
var _big_jars: Array = []
var _small_jars: Array = []
# 플레이어가 끌어 옮기는 작은 뚜껑
var _lids: Array = []
var _drag_index := -1
var _hint: Label


func _ready() -> void:
	_rng.randomize()
	for x in [180.0, 360.0, 540.0]:
		_big_jars.append({"pos": Vector2(x, 560), "r": 78.0, "closed": false})
	for x in [120.0, 280.0, 440.0, 600.0]:
		_small_jars.append({"pos": Vector2(x, 790), "r": 50.0, "closed": false})
	for i in 4:
		var home := Vector2(150 + i * 140, 1010)
		_lids.append({"pos": home, "home": home, "used": false})

	_hint = make_label(Story.P1_HINT, 26, Color(0.3, 0.25, 0.2))
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.offset_left = 40
	_hint.offset_right = -40
	_hint.offset_top = 1100
	_hint.offset_bottom = 1180
	_hint.visible = false
	add_child(_hint)

	await say(Story.P1_INTRO)
	_phase = "play"
	_hint.visible = true


func _process(delta: float) -> void:
	_update_rain(delta)
	if _phase == "play":
		_elapsed += delta
		_grandma_timer += delta
		if _grandma_timer >= GRANDMA_INTERVAL:
			_grandma_timer = 0.0
			_grandma_close_one()
		if _all_closed(_small_jars):
			_finish(true)
		elif _elapsed >= TIME_LIMIT:
			_finish(false)
	queue_redraw()


func _intensity() -> float:
	if _phase == "intro":
		return 0.05
	if _phase == "done":
		return 1.0
	return clampf(_elapsed / TIME_LIMIT, 0.1, 1.0)


func _update_rain(delta: float) -> void:
	var target := int(_intensity() * 220)
	while _rain.size() < target:
		_rain.append(Vector2(_rng.randf_range(0, 760), _rng.randf_range(-1280, 0)))
	for i in _rain.size():
		var drop: Vector2 = _rain[i]
		drop += Vector2(-90, 1100) * delta
		if drop.y > 1300:
			drop = Vector2(_rng.randf_range(0, 760), _rng.randf_range(-200, 0))
		_rain[i] = drop


func _grandma_close_one() -> void:
	for jar in _big_jars:
		if not jar["closed"]:
			jar["closed"] = true
			return


func _all_closed(jars: Array) -> bool:
	for jar in jars:
		if not jar["closed"]:
			return false
	return true


func _finish(success: bool) -> void:
	if _phase != "play":
		return
	_phase = "done"
	_hint.visible = false
	_drag_index = -1
	for jar in _big_jars + _small_jars:
		jar["closed"] = true
	await get_tree().create_timer(0.8).timeout
	await say(Story.P1_SUCCESS if success else Story.P1_TIMEOUT)
	await say(Story.P1_OUTRO)
	go("p2_cards")


func _gui_input(event: InputEvent) -> void:
	if _phase != "play":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_index = _lid_at(event.position)
		elif _drag_index >= 0:
			_drop_lid(_drag_index)
			_drag_index = -1
	elif event is InputEventMouseMotion and _drag_index >= 0:
		_lids[_drag_index]["pos"] = event.position


func _lid_at(point: Vector2) -> int:
	for i in _lids.size():
		var lid: Dictionary = _lids[i]
		if not lid["used"] and point.distance_to(lid["pos"]) <= LID_RADIUS * 1.4:
			return i
	return -1


func _drop_lid(index: int) -> void:
	var lid: Dictionary = _lids[index]
	for jar in _small_jars:
		if jar["closed"]:
			continue
		var mouth: Vector2 = jar["pos"] + Vector2(0, -jar["r"] * 0.92)
		if lid["pos"].distance_to(mouth) <= SNAP_DISTANCE:
			jar["closed"] = true
			lid["used"] = true
			return
	lid["pos"] = lid["home"]


func _draw() -> void:
	var t := _intensity()
	var sky := Color(0.98, 0.9, 0.7).lerp(Color(0.55, 0.58, 0.62), t)
	draw_rect(Rect2(Vector2.ZERO, size), sky)
	# 감나무와 처마 실루엣
	draw_rect(Rect2(0, 0, 720, 70), Color(0.3, 0.22, 0.16))
	draw_rect(Rect2(620, 70, 26, 330), Color(0.35, 0.25, 0.18))
	draw_colored_polygon(ellipse_points(Vector2(633, 120), 110, 80), Color(0.3, 0.5, 0.28).darkened(t * 0.3))
	# 장독대 바닥
	draw_rect(Rect2(40, 450, 640, 440), Color(0.78, 0.72, 0.62).darkened(t * 0.25))
	draw_rect(Rect2(40, 880, 640, 18), Color(0.6, 0.55, 0.48))

	for jar in _big_jars:
		draw_jar(jar["pos"], jar["r"], jar["closed"])
	for jar in _small_jars:
		draw_jar(jar["pos"], jar["r"], jar["closed"], Color(0.5, 0.31, 0.18))

	# 할머니 (자리 표시용 실루엣)
	draw_circle(Vector2(90, 400), 26, Color(0.9, 0.8, 0.7))
	draw_rect(Rect2(64, 426, 52, 80), Color(0.55, 0.6, 0.75))
	draw_text_center("할머니", Vector2(90, 530), 22, Color(0.2, 0.15, 0.1), 160)

	# 뚜껑 쟁반
	draw_rect(Rect2(60, 960, 600, 100), Color(0.65, 0.5, 0.35, 0.5))
	for i in _lids.size():
		var lid: Dictionary = _lids[i]
		if lid["used"]:
			continue
		var center: Vector2 = lid["pos"]
		draw_colored_polygon(ellipse_points(center, LID_RADIUS, LID_RADIUS * 0.38), Color(0.55, 0.36, 0.22))
		draw_colored_polygon(ellipse_points(center + Vector2(0, -6), 10, 5), Color(0.4, 0.25, 0.14))

	# 비
	var rain_color := Color(0.85, 0.9, 1.0, 0.35 + t * 0.4)
	for drop in _rain:
		draw_line(drop, drop + Vector2(-6, 30), rain_color, 2.0)
