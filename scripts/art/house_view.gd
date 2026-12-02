extends RefCounted
## 할머니 집 전경. 머지 홈 위쪽과 완료 연출(확대)에서 같이 쓴다.
## 좌표는 설계 화면 기준(가로 0~720, 세로 96~456). 확대는 호출하는 쪽에서 draw_set_transform으로 한다.

const Art = preload("res://scripts/art/art.gd")
const Icons = preload("res://scripts/art/icons.gd")

const TOP := 96.0
const BOTTOM := 456.0


static func draw(ci: CanvasItem, flags: Dictionary, decor: Dictionary, t: float) -> void:
	Art.sky(ci, Rect2(-400, -200, 1520, BOTTOM + 200), [Color("bcdbe6"), Color("e3ecdf"), Color("f1ead6")])
	Art.mountains(ci, 720, 230, 70, Color("a9c1a3"), 2.5)
	# 지붕과 벽
	Art.roof_eave(ci, 60, 660, 170, 90)
	Art.hanok_wall(ci, Rect2(110, 170, 500, 130))
	# 처마 풍경
	if int(decor.get("chime", 0)) == 1:
		var top := Vector2(600, 168)
		var swing := sin(t * 2.2) * 0.25
		var bell := top + Vector2(sin(swing) * 26, cos(swing) * 26)
		ci.draw_line(top, bell, Color("6b6b6b"), 2.0)
		ci.draw_colored_polygon(PackedVector2Array([bell + Vector2(-8, 0), bell + Vector2(8, 0), bell + Vector2(6, 14), bell + Vector2(-6, 14)]), Color("7a8a5a"))
		ci.draw_line(bell + Vector2(0, 14), bell + Vector2(sin(swing * 2.0) * 6, 28), Color("c8632a"), 2.0)
	# 툇마루
	var maru := Rect2(90, 298, 540, 30)
	if flags.get("maru", false):
		Art.maru(ci, maru)
	else:
		Art.gradient_rect(ci, maru, Color("8a6a4e"), Color("6e5440"))
		for i in 5:
			ci.draw_rect(Rect2(maru.position.x + 40 + i * 105, maru.position.y + 6, 36, 18), Color(0.15, 0.1, 0.06))
		ci.draw_line(maru.position + Vector2(300, 4), maru.position + Vector2(360, 22), Color("5a4232"), 6.0)
	if flags.get("maru_clean", false) or flags.get("maru", false):
		ci.draw_rect(Rect2(maru.position, Vector2(maru.size.x, 6)), Color(1, 1, 1, 0.18))
	else:
		for i in 14:
			var p := Vector2(110 + fmod(i * 97.0, 500.0), 304 + fmod(i * 13.0, 18.0))
			ci.draw_colored_polygon(Art.ellipse(p, 7, 3), Color("b9823f") if i % 2 == 0 else Color("8f6a3a"))
	# 방석
	var cushion := int(decor.get("cushion", 0))
	if cushion > 0:
		var col := Color("3f5f8a") if cushion == 1 else Art.PERSIMMON
		var c := Vector2(430, 300)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-34, 0), c + Vector2(34, 0), c + Vector2(28, -12), c + Vector2(-28, -12)]), col)
		ci.draw_line(c + Vector2(-26, -6), c + Vector2(26, -6), Color(1, 1, 1, 0.3), 2.0)
	# 메주
	if flags.get("meju", false):
		for i in 4:
			var p := Vector2(200 + i * 90, 210)
			ci.draw_line(p + Vector2(0, -36), p, Color("d8c79a"), 3.0)
			Icons.draw_item(ci, "bean", 3, p + Vector2(0, 18), 0.6)
	# 마당
	Art.gradient_rect(ci, Rect2(-400, 328, 1520, BOTTOM - 328 + 300), Color("c9b08a"), Color("b39874"))
	# 장독대와 꽃
	Art.platform(ci, Rect2(450, 360, 250, 90))
	var dusty := 0.0 if flags.get("jars", false) else 0.6
	Art.jar(ci, Vector2(500, 420), 30, true, Color(1, 1, 1), dusty)
	Art.jar(ci, Vector2(575, 425), 38, true, Color(1, 1, 1), dusty)
	Art.jar(ci, Vector2(650, 420), 28, true, Color(1, 1, 1), dusty)
	var flowers := int(decor.get("flowers", 0))
	if flowers > 0:
		var petal := Color("e0457b") if flowers == 1 else Color("f2c230")
		for i in 3:
			var base := Vector2(462 + i * 104, 446)
			ci.draw_rect(Rect2(base + Vector2(-12, -14), Vector2(24, 16)), Color("8a5a3a"))
			for j in 3:
				var fp := base + Vector2(-8 + j * 8, -24 - (j % 2) * 6)
				ci.draw_line(base + Vector2(0, -14), fp, Art.LEAF_DARK, 2.0)
				for k in 5:
					var a := TAU * k / 5.0 + t * 0.3
					ci.draw_circle(fp + Vector2(cos(a), sin(a)) * 4.0, 3.2, petal)
				ci.draw_circle(fp, 2.2, Color("fff1b0"))
	# 가마솥
	var pot := Vector2(250, 410)
	ci.draw_rect(Rect2(pot.x - 50, pot.y, 100, 34), Art.STONE_DARK)
	ci.draw_colored_polygon(Art.ellipse(pot + Vector2(0, -6), 44, 26), Color("2c2c30"))
	ci.draw_colored_polygon(Art.ellipse(pot + Vector2(0, -24), 50, 10), Color("3e3e44"))
	if not flags.get("pot", false):
		for i in 5:
			ci.draw_circle(pot + Vector2(-30 + i * 15, -6 + (i % 2) * 8), 8, Color("a4583a", 0.8))
	else:
		ci.draw_colored_polygon(Art.ellipse(pot + Vector2(-18, -14), 12, 4), Color(1, 1, 1, 0.3))
		if flags.get("meju", false):
			for i in 3:
				var s := pot + Vector2(-14 + i * 14, -40 - fmod(t * 20.0 + i * 9.0, 30.0))
				ci.draw_circle(s, 5, Color(1, 1, 1, 0.25))
	# 대문
	var gate_color := Art.WOOD
	var gate_dark := Art.WOOD_DARK
	match int(decor.get("gate_color", 0)):
		1:
			gate_color = Color("c8632a")
			gate_dark = Color("8e3f18")
		2:
			gate_color = Color("4f6f9a")
			gate_dark = Color("2f4566")
	var tilt := 0.0 if flags.get("gate", false) else 0.22
	var g := Vector2(60, 450)
	ci.draw_line(g, g + Vector2(sin(tilt) * 120, -120), gate_dark, 10.0)
	ci.draw_line(g + Vector2(90, 0), g + Vector2(90 + sin(tilt) * 120, -120), gate_dark, 10.0)
	ci.draw_line(g + Vector2(sin(tilt) * 90, -90), g + Vector2(90 + sin(tilt) * 90, -90), gate_color, 8.0)
	ci.draw_line(g + Vector2(sin(tilt) * 40, -40), g + Vector2(90 + sin(tilt) * 40, -40), gate_color, 8.0)
	# 잡초
	if not flags.get("weeds", false):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 90:
			var p := Vector2(rng.randf_range(0, 720), rng.randf_range(340, BOTTOM + 4))
			if p.x > 450 and p.y < 450:
				continue
			var sway := sin(t * 1.5 + i) * 3.0
			ci.draw_line(p, p + Vector2(-4 + sway, -26), Color("9c8e55"), 3.0)
			ci.draw_line(p, p + Vector2(5 + sway, -20), Color("857c48"), 3.0)
	# 고양이
	_cat(ci, Vector2(560, 298), 0.55, t)


static func _cat(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var body := Color("e0a25a")
	ci.draw_colored_polygon(Art.ellipse(p + Vector2(0, -22) * s, 38 * s, 24 * s), body)
	ci.draw_circle(p + Vector2(-30, -48) * s, 20 * s, body)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-46, -58) * s, p + Vector2(-40, -80) * s, p + Vector2(-30, -64) * s]), body)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-26, -64) * s, p + Vector2(-16, -80) * s, p + Vector2(-12, -58) * s]), body)
	ci.draw_line(p + Vector2(34, -16) * s, p + Vector2(58, -40 + sin(t * 2.0) * 8.0) * s, body, 9.0 * s, true)
	var blink := 1.0 if fmod(t, 4.0) > 0.15 else 0.2
	ci.draw_colored_polygon(Art.ellipse(p + Vector2(-38, -50) * s, 3.5 * s, 4.5 * s * blink), Art.INK)
	ci.draw_colored_polygon(Art.ellipse(p + Vector2(-24, -50) * s, 3.5 * s, 4.5 * s * blink), Art.INK)
