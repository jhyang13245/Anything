extends Control
## 화면 아래 대화창. start(lines) 후 finished 신호를 기다린다.
## lines 형식: [{"who": "할머니", "text": "..."}, ...]
## who가 비면 지문(화면 위쪽 띠에 명조체로), "방송"이면 확성기 띠로 보여준다.

signal finished

const Art = preload("res://scripts/art/art.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Portraits = preload("res://scripts/art/portraits.gd")
const PORTRAIT_WHO := ["할머니", "순자", "이장", "하람", "지우", "지우 (7살)", "방송"]
const CHAR_SECONDS := 0.028

var _lines: Array = []
var _index := 0
var _tween: Tween
var _time := 0.0

var _panel: PanelContainer
var _name_tag: PanelContainer
var _name_label: Label
var _text_label: Label
var _narration: PanelContainer
var _narration_label: Label
var _active_label: Label
var _arrow: Control
var _portrait: Control
var _who := ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# 대사 카드
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 28
	_panel.offset_right = -28
	_panel.offset_top = -330
	_panel.offset_bottom = -44
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := UiTheme.paper_panel(26, 22)
	card.content_margin_top = 46
	card.content_margin_left = 40
	card.content_margin_right = 40
	_panel.add_theme_stylebox_override("panel", card)
	add_child(_panel)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text_label.add_theme_font_size_override("font_size", 33)
	_text_label.add_theme_color_override("font_color", Art.INK)
	_text_label.add_theme_constant_override("line_spacing", 8)
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_text_label)

	# 이름표 (카드 왼쪽 위에 걸친 알약)
	_name_tag = PanelContainer.new()
	_name_tag.anchor_top = 1.0
	_name_tag.anchor_bottom = 1.0
	_name_tag.offset_left = 172
	_name_tag.offset_top = -362
	_name_tag.offset_bottom = -302
	_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_tag)
	_name_label = Label.new()
	_name_label.add_theme_font_override("font", Art.FONT_UI_BOLD)
	_name_label.add_theme_font_size_override("font_size", 28)
	_name_label.add_theme_color_override("font_color", Color("fff8ec"))
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_tag.add_child(_name_label)

	# 얼굴
	_portrait = Control.new()
	_portrait.anchor_top = 1.0
	_portrait.anchor_bottom = 1.0
	_portrait.offset_left = 40
	_portrait.offset_right = 160
	_portrait.offset_top = -420
	_portrait.offset_bottom = -300
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.draw.connect(_draw_portrait)
	add_child(_portrait)

	# 지문 띠 (화면 위쪽, 영화 자막처럼)
	_narration = PanelContainer.new()
	_narration.anchor_left = 0.0
	_narration.anchor_right = 1.0
	_narration.anchor_top = 1.0
	_narration.anchor_bottom = 1.0
	_narration.offset_top = -300
	_narration.offset_bottom = -90
	_narration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := StyleBoxFlat.new()
	band.bg_color = Color(0.12, 0.08, 0.05, 0.72)
	band.set_content_margin_all(44)
	_narration.add_theme_stylebox_override("panel", band)
	add_child(_narration)
	_narration_label = Label.new()
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narration_label.add_theme_font_override("font", Art.FONT_SERIF)
	_narration_label.add_theme_font_size_override("font_size", 33)
	_narration_label.add_theme_color_override("font_color", Color("f4ecdc"))
	_narration_label.add_theme_constant_override("line_spacing", 10)
	_narration.add_child(_narration_label)

	# 다음 화살표
	_arrow = Control.new()
	_arrow.anchor_left = 1.0
	_arrow.anchor_right = 1.0
	_arrow.anchor_top = 1.0
	_arrow.anchor_bottom = 1.0
	_arrow.offset_left = -96
	_arrow.offset_right = -60
	_arrow.offset_top = -100
	_arrow.offset_bottom = -70
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)


func start(lines: Array) -> void:
	_lines = lines
	_index = 0
	if _lines.is_empty():
		finished.emit()
		return
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	_show_line()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	var who := str(line.get("who", ""))
	var text := str(line.get("text", ""))
	var narration := who == ""
	_panel.visible = not narration
	_name_tag.visible = not narration
	_who = who if PORTRAIT_WHO.has(who) else ""
	_portrait.visible = not narration and _who != ""
	_portrait.queue_redraw()
	_name_tag.offset_left = 172 if _portrait.visible else 56
	_narration.visible = narration
	if narration:
		_active_label = _narration_label
	else:
		_active_label = _text_label
		_name_label.text = who
		var tag := StyleBoxFlat.new()
		tag.bg_color = Art.character_color(who)
		tag.set_corner_radius_all(30)
		tag.content_margin_left = 26
		tag.content_margin_right = 26
		tag.shadow_color = Color(0, 0, 0, 0.2)
		tag.shadow_size = 6
		tag.shadow_offset = Vector2(0, 3)
		_name_tag.add_theme_stylebox_override("panel", tag)
		_name_tag.reset_size()
		# 방송은 확성기 느낌으로 살짝 다른 색 카드
		_text_label.add_theme_color_override("font_color", Art.INK if who != "방송" else Color("7a2e25"))
	_active_label.text = text
	_active_label.visible_ratio = 0.0
	_arrow.visible = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_active_label, "visible_ratio", 1.0, max(0.25, text.length() * CHAR_SECONDS))
	_tween.tween_callback(func(): _arrow.visible = true)
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play("tap", 1.4, -14.0)


func _advance() -> void:
	if _active_label.visible_ratio < 1.0:
		if _tween:
			_tween.kill()
		_active_label.visible_ratio = 1.0
		_arrow.visible = true
		return
	_index += 1
	if _index >= _lines.size():
		visible = false
		finished.emit()
	else:
		_show_line()


func _process(delta: float) -> void:
	if visible and _arrow.visible:
		_time += delta
		_arrow.queue_redraw()


func _draw_portrait() -> void:
	if _who != "":
		Portraits.draw(_portrait, _who, Vector2(60, 60), 58)


func _draw_arrow() -> void:
	var bob := sin(_time * 5.0) * 5.0
	var c := Vector2(18, 14 + bob)
	var col := Art.PERSIMMON if not _narration.visible else Color("f4ecdc")
	_arrow.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -8), c + Vector2(13, -8), c + Vector2(0, 9)]), col)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()
