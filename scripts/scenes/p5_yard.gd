extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-5: 도착. 화면을 문질러 잡초를 베며 대문에서 툇마루까지 길을 낸다. (문지르기 튜토리얼)

const CELL := 32
const AREA := Rect2(30, 420, 660, 700)
const PATH_LEFT := 250.0
const PATH_RIGHT := 470.0
const BRUSH := 58.0
const GOAL := 0.85

var _phase := "intro"
var _weeds: Dictionary = {}     # Vector2i -> {"h": 높이, "ph": 흔들림 위상, "c": 색}
var _path_cells: Array = []
var _leaves: Array = []
var _hint: Label
var _ratio := 0.0
var _cut_cooldown := 0.0
var _cat_blink := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	var cols := int(AREA.size.x / CELL)
	var rows := int(AREA.size.y / CELL)
	for cx in cols:
		for cy in rows:
			var cell := Vector2i(cx, cy)
			_weeds[cell] = {"h": _rng.randf_range(0.55, 1.0), "ph": _rng.randf() * TAU, "c": Color("a89a5c").lerp(Color("7d7a45"), _rng.randf())}
			var center := _cell_center(cell)
			if center.x >= PATH_LEFT and center.x <= PATH_RIGHT:
				_path_cells.append(cell)
	for i in 40:
		_leaves.append({"p": Vector2(_rng.randf_range(40, 680), _rng.randf_range(440, 1110)), "r": _rng.randf() * TAU, "c": [Color("b9823f"), Color("8f6a3a"), Color("c69a5a")][i % 3]})

	_hint = make_hint(Story.P5_HINT)
	_hint.anchor_top = 0.0
	_hint.anchor_bottom = 0.0
	_hint.offset_top = 22
	_hint.offset_bottom = 104
	_hint.visible = false
	set_rain(0.0)

	await say(Story.P5_INTRO)
	_phase = "play"
	_hint.visible = true


func _cell_center(cell: Vector2i) -> Vector2:
	return AREA.position + Vector2(cell.x * CELL + CELL / 2.0, cell.y * CELL + CELL / 2.0)


func _tick(delta: float) -> void:
	_cut_cooldown = maxf(0.0, _cut_cooldown - delta)
	_cat_blink = fmod(time, 4.0)


func _gui_input(event: InputEvent) -> void:
	if _phase != "play":
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cut_at(event.position)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_cut_at(event.position)


func _cut_at(point: Vector2) -> void:
	var cut := 0
	for cell in _weeds.keys():
		var wd: Dictionary = _weeds[cell]
		if wd["h"] > 0.0 and _cell_center(cell).distance_to(point) <= BRUSH:
			wd["h"] = 0.0
			cut += 1
			if randf() < 0.35:
				emit_particles(_cell_center(cell), 2, "leaf", wd["c"], 220.0, 0.6)
	if cut > 0:
		if _cut_cooldown <= 0.0:
			sfx("cut", randf_range(0.9, 1.2), -4.0)
			_cut_cooldown = 0.09
		_update_progress()


func _path_ratio() -> float:
	var cut := 0
	for cell in _path_cells:
		if _weeds[cell]["h"] <= 0.0:
			cut += 1
	return float(cut) / max(1, _path_cells.size())


func _update_progress() -> void:
	_ratio = _path_ratio()
	if _phase == "play" and _ratio >= GOAL:
		_done()


func _done() -> void:
	_phase = "done"
	_hint.visible = false
	for cell in _path_cells:
		_weeds[cell]["h"] = 0.0
	_ratio = 1.0
	sfx("chime")
	for i in 10:
		emit_particles(Vector2(360, 1100 - i * 65), 2, "spark", Color(1, 0.9, 0.5), 80.0, 0.9)
	await get_tree().create_timer(0.8).timeout
	await say(Story.P5_DONE)
	await show_paper(Story.P5_JAR_TITLE, Story.P5_JAR)
	GameState.set_flag("saw_jiwoo_jar")
	go("ch1_labels")


func _draw() -> void:
	# 하늘과 집
	Art.sky(self, Rect2(0, 0, 720, 300), [Color("cfe2e6"), Color("eae6d6")])
	Art.roof_eave(self, -60, 780, 120, 140)
	Art.hanok_wall(self, Rect2(30, 120, 660, 200))
	Art.maru(self, Rect2(20, 318, 680, 46))
	draw_rect(Rect2(20, 364, 680, 40), Color(0.25, 0.17, 0.1, 0.55))
	# 툇마루 위 고양이(누룽지)
	_draw_cat(Vector2(560, 318))
	# 마당 흙
	Art.gradient_rect(self, Rect2(0, 400, 720, 880), Color("c4ab86"), Color("a98c66"))
	# 낸 길
	var path_rect := Rect2(PATH_LEFT, AREA.position.y, PATH_RIGHT - PATH_LEFT, AREA.size.y)
	draw_rect(path_rect, Color(0.85, 0.75, 0.58, 0.35 * _ratio))
	if _phase == "play":
		var y := AREA.position.y + 10
		while y < AREA.end.y:
			draw_line(Vector2(PATH_LEFT, y), Vector2(PATH_LEFT, y + 14), Color(1, 1, 1, 0.35), 3.0)
			draw_line(Vector2(PATH_RIGHT, y), Vector2(PATH_RIGHT, y + 14), Color(1, 1, 1, 0.35), 3.0)
			y += 30
	# 낙엽
	for lf in _leaves:
		draw_colored_polygon(Art.ellipse(lf["p"], 9, 5), lf["c"])
	# 잡초 (흔들린다)
	for cell in _weeds.keys():
		var wd: Dictionary = _weeds[cell]
		var h: float = wd["h"]
		var c := _cell_center(cell)
		if h <= 0.0:
			draw_line(c + Vector2(-6, 10), c + Vector2(-4, 4), Color(0.45, 0.4, 0.25, 0.5), 3.0)
			draw_line(c + Vector2(5, 10), c + Vector2(6, 5), Color(0.45, 0.4, 0.25, 0.5), 3.0)
			continue
		var sway := sin(time * 1.6 + wd["ph"]) * 5.0
		var col: Color = wd["c"]
		var base := c + Vector2(0, 14)
		var tall := CELL * 1.5 * h
		draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 0), base + Vector2(-3, 0), base + Vector2(-12 + sway, -tall * 0.8)]), col.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(3, 0), base + Vector2(sway * 1.3, -tall)]), col)
		draw_colored_polygon(PackedVector2Array([base + Vector2(3, 0), base + Vector2(9, 0), base + Vector2(12 + sway, -tall * 0.7)]), col.lightened(0.1))
	# 기울어진 사립문
	var gate_col := Art.WOOD_DARK
	draw_line(Vector2(225, 1215), Vector2(236, 1110), gate_col, 14.0)
	draw_line(Vector2(495, 1215), Vector2(482, 1105), gate_col, 14.0)
	draw_line(Vector2(222, 1132), Vector2(500, 1118), Art.WOOD, 10.0)
	draw_line(Vector2(226, 1180), Vector2(498, 1172), Art.WOOD, 8.0)
	draw_particles()
	# 진행 표시
	if _phase != "intro":
		var pill := Rect2(170, 446, 380, 60)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Art.PAPER, 0.92)
		sb.set_corner_radius_all(30)
		sb.shadow_color = Color(0, 0, 0, 0.15)
		sb.shadow_size = 6
		draw_style_box(sb, pill)
		draw_string(Art.FONT_UI_BOLD, pill.position + Vector2(24, 40), "길 내기", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Art.INK)
		var bar := Rect2(pill.position + Vector2(130, 22), Vector2(220, 16))
		draw_rect(bar, Color(0, 0, 0, 0.1))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(1.0, _ratio / GOAL), bar.size.y)), Art.PERSIMMON)


func _draw_cat(p: Vector2) -> void:
	var body := Color("e0a25a")
	Art.soft_shadow(self, p + Vector2(0, 2), 40, 8, 0.3)
	draw_colored_polygon(Art.ellipse(p + Vector2(0, -22), 38, 24), body)
	draw_circle(p + Vector2(-30, -48), 20, body)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-46, -58), p + Vector2(-40, -80), p + Vector2(-30, -64)]), body)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-26, -64), p + Vector2(-16, -80), p + Vector2(-12, -58)]), body)
	draw_line(p + Vector2(34, -16), p + Vector2(58, -40 + sin(time * 2.0) * 8.0), body, 9.0, true)
	for i in 3:
		draw_line(p + Vector2(-10 + i * 14, -40), p + Vector2(-4 + i * 14, -28), Color("c27f3a"), 4.0)
	var eye_h := 1.0 if _cat_blink > 0.15 else 0.2
	draw_colored_polygon(Art.ellipse(p + Vector2(-38, -50), 3.5, 4.5 * eye_h), Art.INK)
	draw_colored_polygon(Art.ellipse(p + Vector2(-24, -50), 3.5, 4.5 * eye_h), Art.INK)
