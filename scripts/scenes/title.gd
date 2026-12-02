extends "res://scripts/scenes/base_scene.gd"
## 타이틀 화면


func _ready() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 360)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	box.add_child(make_label("할머니의 장독대", 64, Color(0.36, 0.22, 0.12)))
	box.add_child(make_label("니 몫은 남겨놨다", 30, Color(0.55, 0.42, 0.3)))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 80)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var new_button := make_button("처음부터")
	new_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_button.pressed.connect(_on_new_game)
	box.add_child(new_button)

	var continue_button := make_button("이어하기")
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.disabled = not GameState.has_save()
	continue_button.pressed.connect(_on_continue)
	box.add_child(continue_button)

	box.add_child(make_label("시험판 · 프롤로그와 1장", 22, Color(0.55, 0.48, 0.4)))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.93, 0.86))
	draw_rect(Rect2(0, 300, size.x, 6), Color(0.8, 0.72, 0.6))
	draw_jar(Vector2(220, 220), 60, true)
	draw_jar(Vector2(360, 200), 80, true)
	draw_jar(Vector2(500, 225), 55, false)


func _on_new_game() -> void:
	GameState.new_game()
	go("p1_rain")


func _on_continue() -> void:
	go(GameState.current_scene())
