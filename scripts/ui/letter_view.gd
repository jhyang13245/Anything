extends Control
## 편지나 발견한 물건을 한지 위 손글씨로 보여주는 화면. 누르면 closed 신호.

signal closed

const Art = preload("res://scripts/art/art.gd")

var _paper: Control
var _title := ""
var _body := ""
var _handwritten := true


func setup(title: String, body: String, handwritten := true) -> void:
	_title = title
	_body = body
	_handwritten = handwritten
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var caption := Label.new()
	caption.text = title
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.anchor_left = 0.0
	caption.anchor_right = 1.0
	caption.offset_top = 120
	caption.offset_bottom = 170
	caption.add_theme_font_override("font", Art.FONT_SERIF_BOLD)
	caption.add_theme_font_size_override("font_size", 28)
	caption.add_theme_color_override("font_color", Color("f4ecdc"))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)

	_paper = Control.new()
	_paper.position = Vector2(70, 210)
	_paper.size = Vector2(580, 820)
	_paper.pivot_offset = _paper.size / 2.0
	_paper.rotation = deg_to_rad(-1.6)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_paper)
	add_child(_paper)

	var body_label := Label.new()
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.position = Vector2(56, 70)
	body_label.size = Vector2(470, 680)
	if handwritten:
		body_label.add_theme_font_override("font", Art.FONT_PEN)
		body_label.add_theme_font_size_override("font_size", 46)
		body_label.add_theme_constant_override("line_spacing", 6)
	else:
		body_label.add_theme_font_override("font", Art.FONT_SERIF)
		body_label.add_theme_font_size_override("font_size", 32)
		body_label.add_theme_constant_override("line_spacing", 12)
	body_label.add_theme_color_override("font_color", Color("2e2219"))
	body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(body_label)

	var hint := Label.new()
	hint.text = "눌러서 접기"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -150
	hint.offset_bottom = -110
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(0.96, 0.92, 0.86, 0.7))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _ready() -> void:
	modulate.a = 0.0
	_paper.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.35)
	tw.tween_property(_paper, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play("page")


func _draw_paper() -> void:
	var r := Rect2(Vector2.ZERO, _paper.size)
	# 그림자
	_paper.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.3))
	Art.gradient_rect(_paper, r, Color("fbf5e6"), Color("efe3c8"))
	# 접힌 자국
	_paper.draw_line(Vector2(0, r.size.y / 3.0), Vector2(r.size.x, r.size.y / 3.0), Color(0.6, 0.5, 0.35, 0.18), 2.0)
	_paper.draw_line(Vector2(0, r.size.y * 2.0 / 3.0), Vector2(r.size.x, r.size.y * 2.0 / 3.0), Color(0.6, 0.5, 0.35, 0.18), 2.0)
	_paper.draw_rect(Rect2(0, r.size.y / 3.0, r.size.x, 6), Color(1, 1, 1, 0.25))
	# 편지지 줄
	if _handwritten:
		var y := 128.0
		while y < r.size.y - 40:
			_paper.draw_line(Vector2(40, y), Vector2(r.size.x - 40, y), Color(0.55, 0.62, 0.75, 0.22), 1.5)
			y += 60.0
	# 가장자리 얼룩
	for i in 5:
		var c := Vector2(fmod(i * 173.0, r.size.x), fmod(i * 311.0, r.size.y))
		_paper.draw_colored_polygon(Art.ellipse(c, 60 + i * 9, 40 + i * 5), Color(0.7, 0.55, 0.3, 0.05))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
