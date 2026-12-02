extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-2~P-4: 해고, 부고, 장례, 유언을 짧은 카드로 넘긴다. (첫 3분 안에 마당으로 들어가기 위해)

var _card: Label
var _hint: Label


func _ready() -> void:
	_card = make_label("", 36, Color(0.92, 0.94, 1.0))
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.offset_left = 60
	_card.offset_right = -60
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_card)

	_hint = make_label("눌러서 넘기기", 22, Color(0.7, 0.75, 0.85, 0.8))
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -120
	_hint.offset_bottom = -60
	add_child(_hint)

	for text in Story.P2_CARDS:
		await _show_card(text)
	await show_paper(Story.LETTER_1_TITLE, Story.LETTER_1)
	GameState.add_letter("1")
	await _show_card(Story.P2_LAST_CARD)
	go("p5_yard")


func _show_card(text: String) -> void:
	_card.text = text
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.4)
	await wait_tap()


func _draw() -> void:
	# 차갑고 푸른 서울의 색
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.15, 0.22))
