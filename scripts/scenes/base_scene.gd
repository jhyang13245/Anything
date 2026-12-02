extends Control
## 모든 장면의 공통 부모. 대화, 편지, 탭 대기, 장면 전환, 파티클, 효과음을 제공한다.

signal finished(next_scene: String)
signal tapped

const DialogueBoxScript = preload("res://scripts/ui/dialogue_box.gd")
const LetterViewScript = preload("res://scripts/ui/letter_view.gd")
const DayHudScript = preload("res://scripts/ui/day_hud.gd")
const SunsetScript = preload("res://scripts/ui/sunset_overlay.gd")
const Story = preload("res://data/story_ko.gd")
const Art = preload("res://scripts/art/art.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

static var _shared_theme: Theme

var _dialogue: Control
var _leaving := false
var _particles: Array = []
var time := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _shared_theme == null:
		_shared_theme = UiTheme.build()
	theme = _shared_theme


func _process(delta: float) -> void:
	time += delta
	_update_particles(delta)
	_tick(delta)
	queue_redraw()


## 장면별 매 프레임 처리 (자식이 덮어쓴다)
func _tick(_delta: float) -> void:
	pass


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
func show_paper(title: String, body: String, handwritten := true) -> void:
	var view = LetterViewScript.new()
	view.setup(title, body, handwritten)
	add_child(view)
	await view.closed


## 해가 지면 밤 화면을 띄우고 다음 날까지 기다린다.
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


func make_label(text: String, font_size: int, color: Color, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font != null:
		label.add_theme_font_override("font", font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## 화면 아래 안내 문구(작은 종이 띠)
func make_hint(text: String) -> Label:
	var hint := make_label(text, 25, Art.INK)
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 60
	hint.offset_right = -60
	hint.offset_top = -150
	hint.offset_bottom = -70
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.9)
	sb.set_corner_radius_all(40)
	sb.set_content_margin_all(16)
	sb.shadow_color = Color(0.15, 0.08, 0.03, 0.2)
	sb.shadow_size = 8
	hint.add_theme_stylebox_override("normal", sb)
	add_child(hint)
	return hint


func make_button(text: String, secondary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(400, 104)
	if secondary:
		button.theme_type_variation = "SecondaryButton"
	button.pivot_offset = button.custom_minimum_size / 2.0
	button.button_down.connect(_on_button_down.bind(button))
	button.button_up.connect(_on_button_up.bind(button))
	return button


func _on_button_down(button: Button) -> void:
	sfx("tap")
	create_tween().tween_property(button, "scale", Vector2(0.96, 0.96), 0.06)


func _on_button_up(button: Button) -> void:
	create_tween().tween_property(button, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)


func go(next_scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	finished.emit(next_scene)


func sfx(sound_name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play(sound_name, pitch, volume_db)


func set_rain(level: float) -> void:
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").set_rain(level)


# --- 파티클 -------------------------------------------------------------
# kind: "dot"(원), "leaf"(풀 조각), "spark"(반짝임), "splash"(물 튀김), "ring"(퍼지는 원)

func emit_particles(pos: Vector2, count: int, kind: String, color: Color, speed := 160.0, life := 0.7) -> void:
	for i in count:
		var a := randf_range(-PI, 0.0) if kind != "ring" else 0.0
		var v := Vector2(cos(a), sin(a)) * randf_range(speed * 0.4, speed)
		_particles.append({"p": pos, "v": v, "life": life * randf_range(0.7, 1.0), "max": life, "kind": kind, "c": color, "rot": randf() * TAU, "s": randf_range(0.7, 1.3)})


func _update_particles(delta: float) -> void:
	var alive: Array = []
	for pt in _particles:
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			continue
		if pt["kind"] != "ring":
			pt["v"] += Vector2(0, 520 if pt["kind"] != "spark" else 60) * delta
			pt["p"] += pt["v"] * delta
		pt["rot"] += delta * 6.0
		alive.append(pt)
	_particles = alive


## 장면의 _draw 마지막에 호출한다.
func draw_particles() -> void:
	for pt in _particles:
		var k: float = pt["life"] / pt["max"]
		var c: Color = pt["c"]
		c.a *= k
		var p: Vector2 = pt["p"]
		var s: float = pt["s"]
		match pt["kind"]:
			"leaf":
				var d := Vector2(cos(pt["rot"]), sin(pt["rot"])) * 9.0 * s
				draw_line(p - d, p + d, c, 4.0 * s, true)
			"spark":
				var r := 10.0 * s * (0.5 + k)
				draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), c, 3.0, true)
				draw_line(p + Vector2(0, -r), p + Vector2(0, r), c, 3.0, true)
				draw_circle(p, 3.0 * s, Color(1, 1, 1, c.a))
			"splash":
				draw_circle(p, 3.0 * s, c)
			"ring":
				draw_arc(p, (1.0 - k) * 70.0 * s + 10.0, 0, TAU, 40, c, 4.0 * k + 1.0, true)
			_:
				draw_circle(p, 4.0 * s, c)
