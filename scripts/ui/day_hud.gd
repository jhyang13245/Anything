extends Control
## 화면 위쪽의 하루 작업 표시. "n일째 · 오늘 남은 작업 x/12"

var _label: Label


func _init() -> void:
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_top = 24
	offset_bottom = 84
	offset_left = 24
	offset_right = -24
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.65)
	style.set_corner_radius_all(30)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color(0.3, 0.22, 0.15))
	panel.add_child(_label)


func _ready() -> void:
	GameState.actions_changed.connect(_refresh.unbind(1))
	GameState.day_ended.connect(_refresh.unbind(1))
	_refresh()


func _refresh() -> void:
	_label.text = "%d일째 · 오늘 남은 작업 %d/%d" % [GameState.day(), GameState.actions_left(), GameState.ACTIONS_PER_DAY]
