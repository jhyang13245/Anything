extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-5: 도착. 화면을 문질러 잡초를 베며 대문에서 툇마루까지 길을 낸다. (문지르기 튜토리얼)

const CELL := 40
const AREA := Rect2(40, 360, 640, 760)
const PATH_LEFT := 260.0
const PATH_RIGHT := 460.0
const BRUSH := 56.0
const GOAL := 0.85

var _phase := "intro"
var _weeds: Dictionary = {}     # Vector2i -> 높이(0이면 벤 칸)
var _path_cells: Array = []
var _hint: Label
var _progress_label: Label
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	var cols := int(AREA.size.x / CELL)
	var rows := int(AREA.size.y / CELL)
	for cx in cols:
		for cy in rows:
			var cell := Vector2i(cx, cy)
			_weeds[cell] = _rng.randf_range(0.6, 1.0)
			var center := _cell_center(cell)
			if center.x >= PATH_LEFT and center.x <= PATH_RIGHT:
				_path_cells.append(cell)

	_hint = make_label(Story.P5_HINT, 26, Color(0.25, 0.2, 0.15))
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.offset_left = 40
	_hint.offset_right = -40
	_hint.offset_top = 1185
	_hint.offset_bottom = 1270
	_hint.visible = false
	add_child(_hint)

	_progress_label = make_label("", 28, Color(0.3, 0.22, 0.15))
	_progress_label.anchor_left = 0.0
	_progress_label.anchor_right = 1.0
	_progress_label.offset_top = 300
	_progress_label.offset_bottom = 350
	_progress_label.visible = false
	add_child(_progress_label)

	await say(Story.P5_INTRO)
	_phase = "play"
	_hint.visible = true
	_progress_label.visible = true
	_update_progress()


func _cell_center(cell: Vector2i) -> Vector2:
	return AREA.position + Vector2(cell.x * CELL + CELL / 2.0, cell.y * CELL + CELL / 2.0)


func _gui_input(event: InputEvent) -> void:
	if _phase != "play":
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cut_at(event.position)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_cut_at(event.position)


func _cut_at(point: Vector2) -> void:
	var changed := false
	for cell in _weeds.keys():
		if _weeds[cell] > 0.0 and _cell_center(cell).distance_to(point) <= BRUSH:
			_weeds[cell] = 0.0
			changed = true
	if changed:
		_update_progress()
		queue_redraw()


func _path_ratio() -> float:
	var cut := 0
	for cell in _path_cells:
		if _weeds[cell] <= 0.0:
			cut += 1
	return float(cut) / max(1, _path_cells.size())


func _update_progress() -> void:
	var ratio := _path_ratio()
	_progress_label.text = "길 내기 %d%%" % int(ratio * 100)
	if _phase == "play" and ratio >= GOAL:
		_done()


func _done() -> void:
	_phase = "done"
	_hint.visible = false
	for cell in _path_cells:
		_weeds[cell] = 0.0
	queue_redraw()
	await get_tree().create_timer(0.5).timeout
	await say(Story.P5_DONE)
	await show_paper(Story.P5_JAR_TITLE, Story.P5_JAR)
	GameState.set_flag("saw_jiwoo_jar")
	go("ch1_labels")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.9, 0.82))
	# 집과 툇마루
	draw_rect(Rect2(40, 60, 640, 200), Color(0.62, 0.5, 0.38))
	draw_rect(Rect2(20, 40, 680, 40), Color(0.32, 0.24, 0.2))
	draw_rect(Rect2(40, 260, 640, 40), Color(0.55, 0.4, 0.27))
	draw_text_center("툇마루", Vector2(360, 280), 22, Color(0.95, 0.9, 0.8), 200)
	# 마당 흙
	draw_rect(AREA, Color(0.72, 0.62, 0.48))
	# 길 안내선
	if _phase == "play":
		draw_rect(Rect2(PATH_LEFT, AREA.position.y, PATH_RIGHT - PATH_LEFT, AREA.size.y), Color(1, 1, 1, 0.12))
	# 잡초
	for cell in _weeds.keys():
		var h: float = _weeds[cell]
		if h <= 0.0:
			continue
		var c := _cell_center(cell)
		var color := Color(0.58, 0.55, 0.32).lerp(Color(0.45, 0.42, 0.22), h)
		var tip := c + Vector2(0, -CELL * 0.6 * h)
		draw_line(c + Vector2(-10, 14), tip + Vector2(-6, 0), color, 4.0)
		draw_line(c + Vector2(0, 14), tip, color, 4.0)
		draw_line(c + Vector2(10, 14), tip + Vector2(8, 4), color, 4.0)
	# 기울어진 대문
	draw_rect(Rect2(250, 1130, 220, 24), Color(0.35, 0.25, 0.18))
	draw_line(Vector2(260, 1130), Vector2(266, 1175), Color(0.35, 0.25, 0.18), 10.0)
	draw_line(Vector2(460, 1130), Vector2(448, 1175), Color(0.35, 0.25, 0.18), 10.0)
