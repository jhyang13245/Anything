extends RefCounted
## 인물 얼굴(동그란 초상). 대화창, 부탁 카드, 기억 책에서 쓴다.

const Art = preload("res://scripts/art/art.gd")

const SKIN := Color("f2c9a0")
const SKIN_OLD := Color("e8b993")


static func draw(ci: CanvasItem, who: String, c: Vector2, r: float) -> void:
	var bg := Art.character_color(who).lightened(0.55)
	ci.draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.18))
	ci.draw_circle(c, r, bg)
	match who:
		"할머니":
			_grandma(ci, c, r)
		"순자":
			_sunja(ci, c, r)
		"이장":
			_ijang(ci, c, r)
		"하람":
			_haram(ci, c, r)
		"지우", "지우 (7살)":
			_jiwoo(ci, c, r, who != "지우")
		"방송":
			_speaker(ci, c, r)
		_:
			_generic(ci, c, r)
	ci.draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.9), maxf(2.0, r * 0.06), true)


static func _eyes(ci: CanvasItem, c: Vector2, r: float, happy := true, gap := 0.32) -> void:
	for sx in [-1.0, 1.0]:
		var e := c + Vector2(sx * r * gap, -r * 0.02)
		if happy:
			ci.draw_arc(e + Vector2(0, r * 0.05), r * 0.09, PI * 1.1, PI * 1.9, 8, Art.INK, maxf(2.0, r * 0.05), true)
		else:
			ci.draw_circle(e, r * 0.055, Art.INK)


static func _mouth(ci: CanvasItem, c: Vector2, r: float, smile := 0.6) -> void:
	ci.draw_arc(c + Vector2(0, r * 0.2), r * 0.16, PI * (0.5 - smile * 0.3), PI * (0.5 + smile * 0.3), 10, Color("9a4a3a"), maxf(2.0, r * 0.045), true)


static func _blush(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c + Vector2(-r * 0.42, r * 0.16), r * 0.1, Color(1, 0.5, 0.45, 0.35))
	ci.draw_circle(c + Vector2(r * 0.42, r * 0.16), r * 0.1, Color(1, 0.5, 0.45, 0.35))


static func _shoulders(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * r * 0.78, r * 0.95 + sin(a) * r * 0.35))
	ci.draw_colored_polygon(pts, col)


static func _grandma(ci: CanvasItem, c: Vector2, r: float) -> void:
	_shoulders(ci, c, r, Color("ede3cf"))
	ci.draw_circle(c + Vector2(0, r * 0.05), r * 0.52, SKIN_OLD)
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -r * 0.3), r * 0.56, r * 0.32), Color("e6e1d8"))
	ci.draw_circle(c + Vector2(0, -r * 0.62), r * 0.2, Color("dcd6cc"))
	ci.draw_line(c + Vector2(-r * 0.3, -r * 0.62), c + Vector2(r * 0.3, -r * 0.62), Color("b08a3a"), maxf(2.0, r * 0.05))
	_eyes(ci, c, r, true)
	_mouth(ci, c, r, 0.7)
	_blush(ci, c, r)


static func _sunja(ci: CanvasItem, c: Vector2, r: float) -> void:
	_shoulders(ci, c, r, Color("6f8f4e"))
	ci.draw_circle(c + Vector2(0, r * 0.05), r * 0.52, SKIN_OLD)
	for i in 9:
		var a := PI + PI * i / 8.0
		ci.draw_circle(c + Vector2(cos(a) * r * 0.5, -r * 0.18 + sin(a) * r * 0.42), r * 0.16, Color("9a958d"))
	# 안경
	for sx in [-1.0, 1.0]:
		ci.draw_arc(c + Vector2(sx * r * 0.22, 0), r * 0.15, 0, TAU, 16, Color("5a4a3a"), maxf(1.5, r * 0.04), true)
	ci.draw_line(c + Vector2(-r * 0.07, 0), c + Vector2(r * 0.07, 0), Color("5a4a3a"), maxf(1.5, r * 0.04))
	_eyes(ci, c, r, false, 0.22)
	ci.draw_line(c + Vector2(-r * 0.12, r * 0.24), c + Vector2(r * 0.12, r * 0.22), Color("9a4a3a"), maxf(2.0, r * 0.045))
	ci.draw_line(c + Vector2(-r * 0.36, -r * 0.2), c + Vector2(-r * 0.12, -r * 0.15), Art.INK, maxf(2.0, r * 0.04))
	ci.draw_line(c + Vector2(r * 0.36, -r * 0.2), c + Vector2(r * 0.12, -r * 0.15), Art.INK, maxf(2.0, r * 0.04))


static func _ijang(ci: CanvasItem, c: Vector2, r: float) -> void:
	_shoulders(ci, c, r, Color("707a85"))
	ci.draw_circle(c + Vector2(0, r * 0.05), r * 0.54, SKIN_OLD)
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(-r * 0.5, -r * 0.05), r * 0.1, r * 0.2), Color("8f8a82"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(r * 0.5, -r * 0.05), r * 0.1, r * 0.2), Color("8f8a82"))
	# 모자
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -r * 0.38), r * 0.5, r * 0.22), Color("b9473a"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(r * 0.2, -r * 0.24), r * 0.42, r * 0.08), Color("9a3a2e"))
	_eyes(ci, c, r, true, 0.28)
	_mouth(ci, c, r, 0.9)
	ci.draw_line(c + Vector2(-r * 0.2, r * 0.1), c + Vector2(r * 0.2, r * 0.1), Color("8f8a82"), maxf(2.0, r * 0.06))


static func _haram(ci: CanvasItem, c: Vector2, r: float) -> void:
	_shoulders(ci, c, r, Color("3f7fb0"))
	ci.draw_circle(c + Vector2(0, r * 0.08), r * 0.5, SKIN)
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -r * 0.24), r * 0.54, r * 0.34), Color("2a2420"))
	for i in 4:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4 + i * r * 0.24, -r * 0.2), c + Vector2(-r * 0.28 + i * r * 0.24, -r * 0.2), c + Vector2(-r * 0.34 + i * r * 0.24, -r * 0.02)]), Color("2a2420"))
	_eyes(ci, c, r, false, 0.24)
	ci.draw_line(c + Vector2(-r * 0.1, r * 0.26), c + Vector2(r * 0.1, r * 0.26), Color("9a4a3a"), maxf(2.0, r * 0.045))
	# 반창고
	ci.draw_rect(Rect2(c + Vector2(r * 0.22, r * 0.08), Vector2(r * 0.22, r * 0.1)), Color("f0d9b0"))
	_blush(ci, c, r)


static func _jiwoo(ci: CanvasItem, c: Vector2, r: float, child: bool) -> void:
	_shoulders(ci, c, r, Color("4f6d8a") if not child else Color("e8c25a"))
	ci.draw_circle(c + Vector2(0, r * 0.06), r * 0.5, SKIN)
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -r * 0.24), r * 0.56, r * 0.34), Color("3a2c24"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(-r * 0.46, r * 0.04), r * 0.13, r * 0.3), Color("3a2c24"))
	ci.draw_colored_polygon(Art.ellipse(c + Vector2(r * 0.46, r * 0.04), r * 0.13, r * 0.3), Color("3a2c24"))
	_eyes(ci, c, r, child, 0.24)
	_mouth(ci, c, r, 0.5 if not child else 0.9)
	if child:
		_blush(ci, c, r)


static func _speaker(ci: CanvasItem, c: Vector2, r: float) -> void:
	var col := Color("a8423a")
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, -r * 0.18), c + Vector2(-r * 0.12, -r * 0.18), c + Vector2(r * 0.3, -r * 0.45), c + Vector2(r * 0.3, r * 0.45), c + Vector2(-r * 0.12, r * 0.18), c + Vector2(-r * 0.4, r * 0.18)]), col)
	for i in 2:
		ci.draw_arc(c + Vector2(r * 0.3, 0), r * (0.25 + i * 0.18), -PI * 0.3, PI * 0.3, 10, col, maxf(2.0, r * 0.06), true)


static func _generic(ci: CanvasItem, c: Vector2, r: float) -> void:
	_shoulders(ci, c, r, Color("8a8a8a"))
	ci.draw_circle(c + Vector2(0, r * 0.06), r * 0.5, SKIN)
	_eyes(ci, c, r, false)
