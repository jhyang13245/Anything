extends "res://scripts/scenes/base_scene.gd"
## 타이틀 화면: 해 질 녘 장독대와 감나무, 붓글씨 제목, 떨어지는 감잎.

var _leaves: Array = []


func _ready() -> void:
	for i in 14:
		_leaves.append(_new_leaf(true))

	var box := VBoxContainer.new()
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -330
	box.offset_bottom = -40
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var new_button := make_button("처음부터")
	new_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_button.pressed.connect(_on_new_game)
	box.add_child(new_button)

	var continue_button := make_button("이어하기", true)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.disabled = not GameState.has_save()
	continue_button.pressed.connect(_on_continue)
	box.add_child(continue_button)

	box.add_child(make_label("시험판 · 프롤로그와 1장", 22, Art.INK_SOFT))
	set_rain(0.0)


func _new_leaf(anywhere: bool) -> Dictionary:
	return {
		"p": Vector2(randf_range(380, 720), randf_range(-200, 700) if anywhere else randf_range(-80, -20)),
		"v": Vector2(randf_range(-40, -10), randf_range(40, 80)),
		"ph": randf() * TAU,
		"c": [Art.PERSIMMON, Color("d9a23a"), Color("c45a2c"), Art.LEAF][randi() % 4],
	}


func _tick(delta: float) -> void:
	for i in _leaves.size():
		var lf: Dictionary = _leaves[i]
		lf["p"] += (lf["v"] + Vector2(sin(time * 1.5 + lf["ph"]) * 40.0, 0)) * delta
		if lf["p"].y > 760:
			_leaves[i] = _new_leaf(false)


func _draw() -> void:
	# 해 질 녘 하늘과 산
	Art.sky(self, Rect2(0, 0, 720, 760), [Color("f3c98f"), Color("f1a873"), Color("e88d6a"), Color("c97c74")])
	draw_circle(Vector2(170, 380), 70, Color(1, 0.92, 0.7, 0.35))
	draw_circle(Vector2(170, 380), 48, Color("fde5b5"))
	Art.mountains(self, 720, 470, 170, Color("b97f7a"), 1.0)
	Art.mountains(self, 720, 540, 140, Color("9b6a66"), 4.0)
	Art.mountains(self, 720, 610, 110, Color("7a5552"), 7.5)
	# 장독대
	Art.platform(self, Rect2(30, 600, 560, 170))
	Art.jar(self, Vector2(120, 712), 50, true)
	Art.jar(self, Vector2(250, 726), 66, true)
	Art.jar(self, Vector2(390, 716), 56, true)
	Art.jar(self, Vector2(500, 722), 44, false)
	# 감나무
	Art.persimmon_tree(self, Vector2(610, 770), 1.25, 10, 0.55, sin(time * 0.8) * 0.5)
	# 아래 종이
	Art.gradient_rect(self, Rect2(0, 760, 720, 520), Art.PAPER, Art.PAPER_DARK)
	draw_line(Vector2(0, 760), Vector2(720, 760), Color(0.3, 0.18, 0.1, 0.25), 3.0)
	# 떨어지는 감잎
	for lf in _leaves:
		var d := Vector2(cos(time * 2.0 + lf["ph"]), sin(time * 2.0 + lf["ph"])) * 10.0
		draw_colored_polygon(Art.ellipse(lf["p"], 10, 5).duplicate(), lf["c"])
		draw_line(lf["p"] - d * 0.3, lf["p"] + d * 0.3, Color(0, 0, 0, 0.15), 1.5)
	# 붓글씨 제목과 낙관
	var title_pos := Vector2(0, 858)
	draw_string(Art.FONT_BRUSH, title_pos + Vector2(4, 5), "할머니의 장독대", HORIZONTAL_ALIGNMENT_CENTER, 720, 108, Color(0.3, 0.15, 0.05, 0.25))
	draw_string(Art.FONT_BRUSH, title_pos, "할머니의 장독대", HORIZONTAL_ALIGNMENT_CENTER, 720, 108, Art.INK)
	draw_string(Art.FONT_PEN, Vector2(0, 918), "니 몫은 남겨놨다", HORIZONTAL_ALIGNMENT_CENTER, 720, 44, Art.PERSIMMON_DARK)
	draw_rect(Rect2(496, 884, 44, 44), Color("b3362b"))
	draw_string(Art.FONT_SERIF_BOLD, Vector2(496, 914), "봄순", HORIZONTAL_ALIGNMENT_CENTER, 44, 17, Color("f7e9dc"))
	draw_particles()


func _on_new_game() -> void:
	GameState.new_game()
	go("p1_rain")


func _on_continue() -> void:
	go(GameState.current_scene())
