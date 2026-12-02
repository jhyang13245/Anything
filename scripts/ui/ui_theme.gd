extends RefCounted
## 게임 전체 UI 테마. main에서 한 번 만들어 루트 창에 적용한다.

const Art = preload("res://scripts/art/art.gd")


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = Art.FONT_UI
	theme.default_font_size = 28

	theme.set_color("font_color", "Label", Art.INK)

	# 버튼: 감빛 알약 모양, 아래쪽 두께로 눌리는 느낌
	var normal := _pill(Art.PERSIMMON, Art.PERSIMMON_DARK, 8)
	var hover := _pill(Art.PERSIMMON.lightened(0.08), Art.PERSIMMON_DARK, 8)
	var pressed := _pill(Art.PERSIMMON.darkened(0.06), Art.PERSIMMON_DARK, 2)
	pressed.content_margin_top += 6
	var disabled := _pill(Color("cfc3b0"), Color("b3a690"), 6)
	for state in ["normal", "focus"]:
		theme.set_stylebox(state, "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_font("font", "Button", Art.FONT_UI_BOLD)
	theme.set_font_size("font_size", "Button", 32)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(c, "Button", Color("fff8ec"))
	theme.set_color("font_disabled_color", "Button", Color("8f8372"))

	# 보조 버튼(종이색)
	theme.set_type_variation("SecondaryButton", "Button")
	theme.set_stylebox("normal", "SecondaryButton", _pill(Art.PAPER, Art.PAPER_DARK.darkened(0.15), 6))
	theme.set_stylebox("hover", "SecondaryButton", _pill(Art.PAPER.lightened(0.3), Art.PAPER_DARK.darkened(0.15), 6))
	theme.set_stylebox("pressed", "SecondaryButton", _pill(Art.PAPER_DARK, Art.PAPER_DARK.darkened(0.15), 2))
	theme.set_stylebox("focus", "SecondaryButton", _pill(Art.PAPER, Art.PAPER_DARK.darkened(0.15), 6))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(c, "SecondaryButton", Art.INK)
	return theme


static func _pill(bg: Color, edge: Color, depth: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(48)
	sb.border_color = edge
	sb.border_width_bottom = depth
	sb.shadow_color = Color(0.2, 0.1, 0.03, 0.25)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18 + depth
	sb.anti_aliasing = true
	return sb


## 종이 카드 패널
static func paper_panel(radius := 22, shadow := 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Art.PAPER
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(0.55, 0.42, 0.28, 0.35)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0.15, 0.08, 0.03, 0.35)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 8)
	sb.set_content_margin_all(30)
	sb.anti_aliasing = true
	return sb
