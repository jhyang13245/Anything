extends Control
## 하루 작업을 다 쓰면 나오는 밤 화면. 툇마루에 누워 별을 열둘까지 세다 잠든다.
## (편지 #5 "해 지면 쉬어라"와 연결. 광고나 결제로 하루를 늘리지 않는다.)

signal closed

const Art = preload("res://scripts/art/art.gd")

var _stars: Array = []
var _counted := 0
var _time := 0.0
var _label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		_stars.append({"p": Vector2(rng.randf_range(20, 700), rng.randf_range(170, 820)), "s": rng.randf_range(1.2, 3.2), "ph": rng.randf_range(0, TAU)})

	_label = Label.new()
	_label.anchor_left = 0.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_top = -420
	_label.offset_bottom = -170
	_label.offset_left = 48
	_label.offset_right = -48
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("font", Art.FONT_SERIF)
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_color", Color("e9e6ff"))
	_label.add_theme_constant_override("line_spacing", 10)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_update_text()


func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


func _update_text() -> void:
	if _counted < 12:
		_label.text = "해가 졌다. 오늘 일은 여기까지.\n툇마루에 누워 별을 센다.\n\n%s" % ("하나, 둘…" if _counted == 0 else str(_counted))
	else:
		_label.text = "…열둘.\n할머니는 백 개도 못 세고 잤다던데.\n\n(눌러서 아침으로)"


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	Art.sky(self, Rect2(Vector2.ZERO, size), [Color("0d1330"), Color("1c2550"), Color("3a3a6a")])
	draw_circle(Vector2(560, 300), 46, Color(1, 0.97, 0.85, 0.12))
	draw_circle(Vector2(560, 300), 34, Color("f6efd6"))
	draw_circle(Vector2(574, 290), 30, Color("1c2550"))
	for i in _stars.size():
		var st: Dictionary = _stars[i]
		var tw := 0.6 + 0.4 * sin(_time * 2.0 + st["ph"])
		if i < _counted:
			draw_circle(st["p"], st["s"] * 2.6, Color(1, 0.9, 0.6, 0.25))
			draw_circle(st["p"], st["s"] * 1.6, Color(1, 0.95, 0.75))
		else:
			draw_circle(st["p"], st["s"], Color(0.85, 0.86, 1.0, 0.45 + 0.4 * tw))
	# 처마 끝과 툇마루 기둥(누워서 올려다본 구도)
	Art.roof_eave(self, -60, 780, 150, 160)
	draw_rect(Rect2(0, 1180, 720, 100), Art.WOOD_DARK.darkened(0.5))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _counted < 12:
			_counted += 1
			_update_text()
			if has_node("/root/Sfx"):
				get_node("/root/Sfx").play("chime", 1.0 + _counted * 0.05, -12.0)
		else:
			GameState.end_day()
			closed.emit()
			queue_free()
