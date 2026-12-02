extends "res://scripts/scenes/base_scene.gd"
## 시험판 끝 화면


func _ready() -> void:
	var box := VBoxContainer.new()
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -560
	box.offset_bottom = -90
	box.offset_left = 60
	box.offset_right = -60
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 34)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	box.add_child(make_label("시험판은 여기까지입니다", 40, Art.INK, Art.FONT_SERIF_BOLD))
	box.add_child(make_label("다음 장\n2장 「누룽지의 이름」", 30, Art.INK_SOFT, Art.FONT_SERIF))
	box.add_child(make_label("모은 편지 %d통" % GameState.data["letters"].size(), 40, Art.PERSIMMON_DARK, Art.FONT_PEN))

	var button := make_button("처음 화면으로")
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func(): go("title"))
	box.add_child(button)


func _draw() -> void:
	Art.sky(self, Rect2(0, 0, 720, 700), [Color("f3d6a8"), Color("f0c58c"), Color("e3b080")])
	Art.mountains(self, 720, 520, 140, Color("c99a72"), 1.5)
	Art.mountains(self, 720, 600, 110, Color("a97d5c"), 5.0)
	Art.platform(self, Rect2(60, 560, 600, 150))
	Art.jar(self, Vector2(200, 670), 54, true)
	Art.jar(self, Vector2(340, 680), 64, true)
	Art.jar(self, Vector2(480, 672), 50, true)
	Art.persimmon_tree(self, Vector2(620, 700), 1.1, 6, 0.4, sin(time * 0.8) * 0.4)
	Art.gradient_rect(self, Rect2(0, 700, 720, 580), Art.PAPER, Art.PAPER_DARK)
	draw_particles()
