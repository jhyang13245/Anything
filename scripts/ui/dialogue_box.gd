extends Control
## 화면 아래 대화창. start(lines) 후 finished 신호를 기다린다.
## lines 형식: [{"who": "할머니", "text": "..."}, ...]  who가 비면 지문으로 표시.

signal finished

const CHAR_SECONDS := 0.03

var _lines: Array = []
var _index := 0
var _tween: Tween
var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _hint_label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_top = -340
	_panel.offset_bottom = -32
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.12, 0.09, 0.92)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 28)
	_name_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.45))
	box.add_child(_name_label)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.add_theme_font_size_override("font_size", 32)
	_text_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9))
	box.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.text = "▼"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 22)
	_hint_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.45, 0.8))
	box.add_child(_hint_label)


func start(lines: Array) -> void:
	_lines = lines
	_index = 0
	if _lines.is_empty():
		finished.emit()
		return
	visible = true
	_show_line()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	var who := str(line.get("who", ""))
	_name_label.text = who
	_name_label.visible = who != ""
	var text := str(line.get("text", ""))
	# 이름이 없으면 지문: 기울임 대신 색으로 구분
	var color := Color(0.97, 0.95, 0.9) if who != "" else Color(0.8, 0.85, 0.9)
	_text_label.add_theme_color_override("font_color", color)
	_text_label.text = text
	_text_label.visible_ratio = 0.0
	_hint_label.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_ratio", 1.0, max(0.2, text.length() * CHAR_SECONDS))
	_tween.tween_property(_hint_label, "modulate:a", 1.0, 0.2)


func _advance() -> void:
	if _text_label.visible_ratio < 1.0:
		if _tween:
			_tween.kill()
		_text_label.visible_ratio = 1.0
		_hint_label.modulate.a = 1.0
		return
	_index += 1
	if _index >= _lines.size():
		visible = false
		finished.emit()
	else:
		_show_line()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()
