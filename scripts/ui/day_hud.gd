extends Control
## 화면 위쪽의 하루 표시: 해 아이콘, n일째, 남은 작업을 점 12개로 보여준다.

const Art = preload("res://scripts/art/art.gd")


func _init() -> void:
	anchor_left = 0.0
	anchor_right = 1.0
	offset_left = 28
	offset_right = -28
	offset_top = 26
	offset_bottom = 104
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	GameState.actions_changed.connect(func(_left): queue_redraw())
	GameState.day_ended.connect(func(_day): queue_redraw())


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.92)
	sb.set_corner_radius_all(40)
	sb.shadow_color = Color(0.15, 0.08, 0.03, 0.25)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.border_color = Color(0.55, 0.42, 0.28, 0.3)
	sb.set_border_width_all(2)
	draw_style_box(sb, r)
	var left := GameState.actions_left()
	var total := GameState.ACTIONS_PER_DAY
	var sun_col := Art.PERSIMMON if left > 0 else Color("6a6f8a")
	Art.sun_icon(self, Vector2(48, r.size.y / 2.0), 13, sun_col)
	draw_string(Art.FONT_UI_BOLD, Vector2(84, r.size.y / 2.0 + 11), "%d일째" % GameState.day(), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Art.INK)
	# 작업 점
	var start_x := 220.0
	var gap := (r.size.x - start_x - 40) / total
	for i in total:
		var c := Vector2(start_x + gap * (i + 0.5), r.size.y / 2.0)
		if i < left:
			draw_circle(c, 11, Art.PERSIMMON)
			draw_circle(c + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.5))
		else:
			draw_arc(c, 10, 0, TAU, 20, Color(Art.INK_SOFT, 0.45), 2.5, true)
