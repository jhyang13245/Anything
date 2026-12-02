extends Control
## 모든 장면의 공통 부모. 대화, 편지, 카드, 탭 대기, 장면 전환을 제공한다.

signal finished(next_scene: String)
signal tapped

const DialogueBoxScript = preload("res://scripts/ui/dialogue_box.gd")
const LetterViewScript = preload("res://scripts/ui/letter_view.gd")
const DayHudScript = preload("res://scripts/ui/day_hud.gd")
const SunsetScript = preload("res://scripts/ui/sunset_overlay.gd")
const Story = preload("res://data/story_ko.gd")

var _dialogue: Control
var _leaving := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## 대화를 보여주고 끝날 때까지 기다린다.  사용: await say(Story.XXX)
func say(lines: Array) -> void:
	if _dialogue == null:
		_dialogue = DialogueBoxScript.new()
		add_child(_dialogue)
	move_child(_dialogue, -1)
	_dialogue.start(lines)
	if _dialogue.visible:
		await _dialogue.finished


func is_talking() -> bool:
	return _dialogue != null and _dialogue.visible


## 편지나 물건을 종이 화면으로 보여주고 닫힐 때까지 기다린다.
func show_paper(title: String, body: String) -> void:
	var view = LetterViewScript.new()
	view.setup(title, body)
	add_child(view)
	await view.closed


## 해가 지면 저녁 화면을 띄우고 다음 날까지 기다린다.
func show_sunset() -> void:
	var view = SunsetScript.new()
	add_child(view)
	await view.closed


func add_day_hud() -> void:
	add_child(DayHudScript.new())


## 아무 곳이나 누를 때까지 기다린다.
func wait_tap() -> void:
	await tapped


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		tapped.emit()


func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 96)
	button.add_theme_font_size_override("font_size", 32)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.48, 0.29, 0.16)
	normal.set_corner_radius_all(48)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.58, 0.36, 0.2)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(0.7, 0.65, 0.6)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", normal)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	return button


func go(next_scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	finished.emit(next_scene)


# --- 그리기 도우미 ----------------------------------------------------

static func ellipse_points(center: Vector2, rx: float, ry: float, segments := 32) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points


## 장독 하나를 그린다. center는 몸통 중심, r은 반지름.
func draw_jar(center: Vector2, r: float, closed: bool, body_color := Color(0.45, 0.27, 0.16)) -> void:
	# 그림자
	draw_colored_polygon(ellipse_points(center + Vector2(0, r * 1.05), r * 1.0, r * 0.22), Color(0, 0, 0, 0.18))
	# 몸통
	draw_colored_polygon(ellipse_points(center, r, r * 1.08), body_color)
	draw_colored_polygon(ellipse_points(center + Vector2(-r * 0.35, -r * 0.3), r * 0.18, r * 0.4), Color(1, 1, 1, 0.08))
	# 입구
	var mouth := center + Vector2(0, -r * 0.92)
	draw_colored_polygon(ellipse_points(mouth, r * 0.62, r * 0.2), body_color.darkened(0.25))
	if closed:
		draw_colored_polygon(ellipse_points(mouth + Vector2(0, -r * 0.06), r * 0.78, r * 0.26), Color(0.55, 0.36, 0.22))
		draw_colored_polygon(ellipse_points(mouth + Vector2(0, -r * 0.14), r * 0.18, r * 0.08), Color(0.4, 0.25, 0.14))
	else:
		draw_colored_polygon(ellipse_points(mouth, r * 0.5, r * 0.14), Color(0.12, 0.07, 0.04))


func draw_text_center(text: String, center: Vector2, font_size: int, color: Color, width := 400.0) -> void:
	var font := get_theme_default_font()
	var pos := Vector2(center.x - width / 2.0, center.y + font_size * 0.35)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
