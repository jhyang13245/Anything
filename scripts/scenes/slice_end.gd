extends "res://scripts/scenes/base_scene.gd"
## 시험판 끝 화면


func _ready() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 48)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	box.add_child(make_label(Story.SLICE_END, 34, Color(0.36, 0.22, 0.12)))
	box.add_child(make_label("모은 편지: %d통" % GameState.data["letters"].size(), 26, Color(0.55, 0.42, 0.3)))

	var button := make_button("처음 화면으로")
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func(): go("title"))
	box.add_child(button)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.93, 0.86))
