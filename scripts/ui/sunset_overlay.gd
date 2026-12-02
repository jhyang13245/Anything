extends Control
## 하루 작업을 다 쓰면 나오는 저녁 화면. 툇마루에 누워 별을 세다 잠든다.
## (편지 #5 "해 지면 쉬어라"와 연결. 광고나 결제로 하루를 늘리지 않는다.)

signal closed

var _stars: Array = []
var _counted := 0
var _label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		_stars.append(Vector2(rng.randf_range(30, 690), rng.randf_range(80, 760)))

	_label = Label.new()
	_label.anchor_left = 0.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_top = -470
	_label.offset_bottom = -150
	_label.offset_left = 48
	_label.offset_right = -48
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_color", Color(0.92, 0.92, 1.0))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_update_text()


func _update_text() -> void:
	if _counted < 12:
		_label.text = "해가 졌다. 오늘 일은 여기까지.\n툇마루에 누워 별을 센다. (별을 눌러보세요)\n\n%d" % _counted
	else:
		_label.text = "…열둘. 할머니는 백 개도 못 세고 잤다던데.\n\n(눌러서 다음 날로)"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.22))
	for i in _stars.size():
		var lit := i < _counted
		draw_circle(_stars[i], 6.0 if lit else 3.0, Color(1, 0.95, 0.7) if lit else Color(0.8, 0.8, 0.95, 0.7))
	# 툇마루
	draw_rect(Rect2(0, 1160, 720, 120), Color(0.35, 0.25, 0.18))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _counted < 12:
			_counted += 1
			_update_text()
			queue_redraw()
		else:
			GameState.end_day()
			closed.emit()
			queue_free()
