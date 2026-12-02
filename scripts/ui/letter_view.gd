extends Control
## 편지나 발견한 물건을 종이 위에 보여주는 화면. 누르면 closed 신호.

signal closed


func setup(title: String, body: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var paper := PanelContainer.new()
	paper.anchor_left = 0.0
	paper.anchor_right = 1.0
	paper.anchor_top = 0.5
	paper.anchor_bottom = 0.5
	paper.offset_left = 56
	paper.offset_right = -56
	paper.offset_top = -420
	paper.offset_bottom = 420
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.95, 0.86)
	style.border_color = Color(0.75, 0.66, 0.5)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(44)
	paper.add_theme_stylebox_override("panel", style)
	add_child(paper)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(box)

	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Color(0.45, 0.3, 0.18))
	box.add_child(title_label)

	var body_label := Label.new()
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.add_theme_font_size_override("font_size", 31)
	body_label.add_theme_color_override("font_color", Color(0.2, 0.15, 0.1))
	body_label.add_theme_constant_override("line_spacing", 10)
	box.add_child(body_label)

	var hint := Label.new()
	hint.text = "눌러서 접기"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(0.55, 0.45, 0.35))
	box.add_child(hint)

	modulate.a = 0.0


func _ready() -> void:
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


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
