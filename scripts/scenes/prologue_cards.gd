extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-2~P-4: 해고, 부고, 장례, 유언을 영화 자막 같은 카드로 넘긴다.
## 차갑고 푸른 서울의 밤. 첫 3분 안에 마당으로 들어가기 위해 짧게 끝낸다.

var _card: Label
var _hint: Label
var _windows: Array = []
var _rain: Array = []
var _warm := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var x := 0.0
	while x < 720:
		var w := rng.randf_range(60, 120)
		var h := rng.randf_range(220, 520)
		_windows.append({"b": Rect2(x, 1280 - h, w - 6, h)})
		for wy in range(int(1280 - h) + 30, 1240, 34):
			for wx in range(int(x) + 12, int(x + w) - 14, 26):
				if rng.randf() < 0.28:
					_windows.append({"r": Rect2(wx, wy, 12, 16), "on": rng.randf() < 0.5})
		x += w
	for i in 120:
		_rain.append(Vector2(rng.randf_range(0, 760), rng.randf_range(0, 1280)))

	_card = make_label("", 38, Color("eef1f6"), Art.FONT_SERIF)
	_card.anchor_left = 0.0
	_card.anchor_right = 1.0
	_card.offset_left = 60
	_card.offset_right = -60
	_card.offset_top = 430
	_card.offset_bottom = 760
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_theme_constant_override("line_spacing", 14)
	add_child(_card)

	_hint = make_label("눌러서 넘기기", 22, Color(0.75, 0.8, 0.9, 0.7))
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -64
	_hint.offset_bottom = -24
	add_child(_hint)
	set_rain(0.25)

	for text in Story.P2_CARDS:
		await _show_card(text)
	_card.text = ""
	await show_paper(Story.LETTER_1_TITLE, Story.LETTER_1)
	GameState.add_letter("1")
	set_rain(0.0)
	create_tween().tween_property(self, "_warm", 1.0, 1.2)
	await _show_card(Story.P2_LAST_CARD)
	go("merge_home")


func _show_card(text: String) -> void:
	_card.text = text
	_card.modulate.a = 0.0
	_card.position.y = 446
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.6)
	tw.tween_property(_card, "position:y", 430.0, 0.8).set_trans(Tween.TRANS_SINE)
	sfx("soft", 0.8, -10.0)
	await wait_tap()


func _tick(delta: float) -> void:
	for i in _rain.size():
		var p: Vector2 = _rain[i] + Vector2(-60, 900) * delta
		if p.y > 1280:
			p = Vector2(randf_range(0, 760), -20)
		_rain[i] = p


func _draw() -> void:
	# 서울의 밤 → 마지막 카드에서 시골의 봄빛으로
	var cold := [Color("0f1624"), Color("1b2638"), Color("2a3a52")]
	var warm := [Color("f1dcb4"), Color("e8c79a"), Color("c9a97c")]
	var stops := []
	for i in 3:
		stops.append(cold[i].lerp(warm[i], _warm))
	Art.sky(self, Rect2(Vector2.ZERO, size), stops)
	if _warm < 0.99:
		var a := 1.0 - _warm
		for wnd in _windows:
			if wnd.has("b"):
				draw_rect(wnd["b"], Color(0.06, 0.09, 0.14, a))
			elif wnd["on"]:
				draw_rect(wnd["r"], Color(1.0, 0.86, 0.55, 0.55 * a))
			else:
				draw_rect(wnd["r"], Color(0.3, 0.4, 0.55, 0.25 * a))
		for p in _rain:
			draw_line(p, p + Vector2(-4, 26), Color(0.7, 0.8, 1.0, 0.18 * a), 1.5)
	else:
		Art.mountains(self, 720, 980, 180, Color("a88f6c"), 3.0)
		Art.mountains(self, 720, 1080, 140, Color("8a7357"), 6.0)
	# 시네마 띠
	draw_rect(Rect2(0, 0, 720, 90), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(0, 1190, 720, 90), Color(0, 0, 0, 0.85))
	# 카드 뒤 은은한 띠
	if _card.text != "":
		draw_rect(Rect2(0, 410, 720, 370), Color(0, 0, 0, 0.35 * (1.0 - _warm)))
	draw_particles()
