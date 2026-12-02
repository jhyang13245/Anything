extends RefCounted
## 머지 아이템과 생산 건물 아이콘. c는 중심, s는 배율(1.0이면 약 70px 안에 들어간다).

const Art = preload("res://scripts/art/art.gd")

const BEAN := Color("e9d7a8")
const BEAN_DARK := Color("c8ad72")
const POD := Color("8fb35a")
const WATER := Color("6fb3dc")
const WATER_DARK := Color("3f84b5")
const IRON := Color("8d949c")
const RUST := Color("a8613a")


static func draw_item(ci: CanvasItem, chain: String, tier: int, c: Vector2, s: float) -> void:
	match chain:
		"wood":
			_wood(ci, tier, c, s)
		"nail":
			_nail(ci, tier, c, s)
		"water":
			_water(ci, tier, c, s)
		"bean":
			_bean(ci, tier, c, s)


static func _oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var p := Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)
		pts.append(c + p)
	ci.draw_colored_polygon(pts, col)


static func _shine(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color(1, 1, 1, 0.45))


# --- 나무 ---------------------------------------------------------------

static func _wood(ci: CanvasItem, tier: int, c: Vector2, s: float) -> void:
	var w := Art.WOOD
	var wd := Art.WOOD_DARK
	match tier:
		0: # 나뭇가지
			ci.draw_line(c + Vector2(-26, 18) * s, c + Vector2(24, -18) * s, wd, 7 * s, true)
			ci.draw_line(c + Vector2(4, -3) * s, c + Vector2(12, 14) * s, wd, 5 * s, true)
			_oval(ci, c + Vector2(26, -22) * s, 9 * s, 5 * s, Art.LEAF, -0.6)
			_oval(ci, c + Vector2(14, 18) * s, 8 * s, 4 * s, Art.LEAF_DARK, 0.9)
		1: # 장작
			for i in 2:
				var o := Vector2(0, -10 + i * 20) * s
				ci.draw_rect(Rect2(c + o + Vector2(-26, -8) * s, Vector2(46, 16) * s), w)
				ci.draw_rect(Rect2(c + o + Vector2(-26, -8) * s, Vector2(46, 4) * s), w.lightened(0.15))
				_oval(ci, c + o + Vector2(22, 0) * s, 6 * s, 8 * s, Color("d8b07a"))
				_oval(ci, c + o + Vector2(22, 0) * s, 3 * s, 4 * s, Color("b98a52"))
		2: # 판자
			var r := Rect2(c + Vector2(-30, -12) * s, Vector2(60, 24) * s)
			ci.draw_rect(r, Color("d2a46e"))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 5 * s)), Color("e4bf8c"))
			for i in 3:
				ci.draw_line(r.position + Vector2(6, 9 + i * 5) * s, r.position + Vector2(54, 8 + i * 5) * s, Color(0, 0, 0, 0.12), 1.5 * s)
			ci.draw_rect(r, wd, false, 2.0 * s)
		3: # 마루판 묶음
			for i in 3:
				var r := Rect2(c + Vector2(-30, -20 + i * 13) * s, Vector2(60, 12) * s)
				ci.draw_rect(r, Color("c9975e").lightened(i * 0.06))
				ci.draw_rect(r, wd, false, 1.5 * s)
			ci.draw_line(c + Vector2(-12, -24) * s, c + Vector2(-12, 22) * s, Color("c9b58a"), 4 * s)
			ci.draw_line(c + Vector2(12, -24) * s, c + Vector2(12, 22) * s, Color("c9b58a"), 4 * s)
		4: # 서까래
			ci.draw_line(c + Vector2(-30, 22) * s, c + Vector2(30, -22) * s, wd, 13 * s, true)
			ci.draw_line(c + Vector2(-30, -10) * s, c + Vector2(30, 14) * s, w, 13 * s, true)
			_oval(ci, c + Vector2(30, -22) * s, 6 * s, 6 * s, Color("d8b07a"))
			_oval(ci, c + Vector2(30, 14) * s, 6 * s, 6 * s, Color("d8b07a"))


# --- 못과 도구 ----------------------------------------------------------

static func _nail(ci: CanvasItem, tier: int, c: Vector2, s: float) -> void:
	match tier:
		0: # 녹슨 못
			ci.draw_line(c + Vector2(-4, -22) * s, c + Vector2(6, 24) * s, RUST, 6 * s, true)
			_oval(ci, c + Vector2(-4, -24) * s, 11 * s, 4 * s, RUST.darkened(0.2))
			ci.draw_circle(c + Vector2(2, 4) * s, 3 * s, Color("7a3e22"))
		1: # 못
			for i in 2:
				var o := Vector2(-10 + i * 20, 0) * s
				ci.draw_line(c + o + Vector2(0, -22) * s, c + o + Vector2(0, 22) * s, IRON, 5 * s, true)
				_oval(ci, c + o + Vector2(0, -23) * s, 9 * s, 3.5 * s, IRON.darkened(0.2))
				ci.draw_line(c + o + Vector2(-1.5, -18) * s, c + o + Vector2(-1.5, 10) * s, Color(1, 1, 1, 0.5), 1.5 * s)
		2: # 망치
			ci.draw_line(c + Vector2(-14, 24) * s, c + Vector2(10, -10) * s, Art.WOOD, 8 * s, true)
			var head := PackedVector2Array([c + Vector2(-4, -26) * s, c + Vector2(26, -6) * s, c + Vector2(18, 6) * s, c + Vector2(-12, -14) * s])
			ci.draw_colored_polygon(head, IRON.darkened(0.15))
			ci.draw_line(c + Vector2(-2, -22) * s, c + Vector2(22, -6) * s, Color(1, 1, 1, 0.4), 2 * s)
		3: # 연장통
			var box := Rect2(c + Vector2(-30, -6) * s, Vector2(60, 30) * s)
			ci.draw_rect(box, Color("b9473a"))
			ci.draw_rect(Rect2(box.position, Vector2(box.size.x, 7 * s)), Color("d65c4c"))
			ci.draw_arc(c + Vector2(0, -6) * s, 14 * s, PI, TAU, 16, IRON.darkened(0.3), 5 * s, true)
			ci.draw_line(c + Vector2(-20, -16) * s, c + Vector2(-8, -24) * s, Art.WOOD, 5 * s)
			ci.draw_line(c + Vector2(12, -12) * s, c + Vector2(24, -22) * s, IRON, 4 * s)


# --- 물 -----------------------------------------------------------------

static func _drop(ci: CanvasItem, c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	# 오른쪽 위(-60°)에서 시계 방향으로 아래를 돌아 왼쪽 위(240°)까지, 꼭짓점은 위
	for i in 20:
		var a := -PI / 3.0 + (PI * 5.0 / 3.0) * i / 19.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(c + Vector2(0, -r * 2.0))
	ci.draw_colored_polygon(pts, WATER)
	_shine(ci, c + Vector2(-r * 0.35, -r * 0.3), r * 0.25)


static func _water(ci: CanvasItem, tier: int, c: Vector2, s: float) -> void:
	match tier:
		0: # 물방울
			_drop(ci, c + Vector2(0, 8) * s, 16 * s)
		1: # 바가지 물
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 4) * s, 30 * s, 22 * s), Color("d9b56a"))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -2) * s, 26 * s, 10 * s), WATER)
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(-6, -4) * s, 10 * s, 3 * s), Color(1, 1, 1, 0.4))
			ci.draw_line(c + Vector2(-38, -10) * s, c + Vector2(-26, -2) * s, Color("c49a4e"), 6 * s, true)
		2: # 물동이
			Art.soft_shadow(ci, c + Vector2(0, 26) * s, 24 * s, 5 * s, 0.25)
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 6) * s, 28 * s, 22 * s), Color("8a5a3a"))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(-8, 2) * s, 6 * s, 14 * s), Color(1, 1, 1, 0.15))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -15) * s, 18 * s, 6 * s), WATER_DARK)
			ci.draw_arc(c + Vector2(-28, 4) * s, 7 * s, PI * 0.5, PI * 1.5, 10, Color("6e452c"), 4 * s)
			ci.draw_arc(c + Vector2(28, 4) * s, 7 * s, -PI * 0.5, PI * 0.5, 10, Color("6e452c"), 4 * s)
		3: # 가마솥 물
			Art.soft_shadow(ci, c + Vector2(0, 26) * s, 30 * s, 6 * s, 0.3)
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 8) * s, 32 * s, 20 * s), Color("2f2f33"))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -6) * s, 36 * s, 9 * s), Color("45454b"))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, -8) * s, 28 * s, 6 * s), WATER)
			ci.draw_line(c + Vector2(-14, -10) * s, c + Vector2(-4, -9) * s, Color(1, 1, 1, 0.5), 2 * s)
			for i in 3:
				ci.draw_arc(c + Vector2(-10 + i * 10, -22 - i * 3) * s, 5 * s, PI, TAU, 8, Color(1, 1, 1, 0.5), 2 * s)


# --- 콩 -----------------------------------------------------------------

static func _bean(ci: CanvasItem, tier: int, c: Vector2, s: float) -> void:
	match tier:
		0: # 콩알
			_oval(ci, c + Vector2(-6, 4) * s, 13 * s, 10 * s, BEAN, 0.3)
			_oval(ci, c + Vector2(10, -6) * s, 11 * s, 9 * s, BEAN.darkened(0.05), -0.4)
			ci.draw_line(c + Vector2(-10, 4) * s, c + Vector2(-2, 2) * s, BEAN_DARK, 2 * s)
			_shine(ci, c + Vector2(-10, 0) * s, 3 * s)
		1: # 콩깍지
			_oval(ci, c, 32 * s, 12 * s, POD, -0.35)
			for i in 3:
				var p := c + Vector2(-16 + i * 16, 5 - i * 5) * s
				_oval(ci, p, 8 * s, 7 * s, POD.lightened(0.2))
			ci.draw_line(c + Vector2(26, -16) * s, c + Vector2(34, -24) * s, Art.LEAF_DARK, 3 * s)
		2: # 콩 소쿠리
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 8) * s, 32 * s, 18 * s), Color("c9a46a"))
			for i in 7:
				var p := c + Vector2(-20 + i * 7, -2 - (i % 2) * 5) * s
				_oval(ci, p, 7 * s, 6 * s, BEAN)
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 16) * s, 30 * s, 8 * s), Color("a98450"))
			for i in 5:
				ci.draw_line(c + Vector2(-24 + i * 12, 8) * s, c + Vector2(-20 + i * 12, 22) * s, Color(0, 0, 0, 0.12), 2 * s)
		3: # 메주
			var r := Rect2(c + Vector2(-26, -20) * s, Vector2(52, 42) * s)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("b98a4e")
			sb.set_corner_radius_all(int(12 * s))
			ci.draw_style_box(sb, r)
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 8 * s)), Color(1, 1, 1, 0.12))
			ci.draw_line(c + Vector2(-26, 0) * s, c + Vector2(26, 0) * s, Color("e8d9a8"), 4 * s)
			ci.draw_line(c + Vector2(0, -20) * s, c + Vector2(0, 22) * s, Color("e8d9a8"), 4 * s)
			ci.draw_line(c + Vector2(0, -20) * s, c + Vector2(0, -30) * s, Color("e8d9a8"), 3 * s)
			for i in 4:
				ci.draw_circle(c + Vector2(-16 + i * 11, 12 - (i % 2) * 22) * s, 2 * s, Color("7e5a2e"))
		4: # 된장독
			Art.jar(ci, c + Vector2(0, 28) * s, 22 * s, true)
			ci.draw_rect(Rect2(c + Vector2(-14, -4) * s, Vector2(28, 14) * s), Art.HANJI)
			ci.draw_string(Art.FONT_PEN, c + Vector2(-14, 8) * s, "된장", HORIZONTAL_ALIGNMENT_CENTER, 28 * s, int(14 * s), Art.INK)


# --- 생산 건물 ----------------------------------------------------------

static func draw_generator(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	match kind:
		"shed": # 헛간
			ci.draw_rect(Rect2(c + Vector2(-28, -8) * s, Vector2(56, 34) * s), Art.WOOD)
			for i in 4:
				ci.draw_line(c + Vector2(-28 + i * 14, -8) * s, c + Vector2(-28 + i * 14, 26) * s, Art.WOOD_DARK, 2 * s)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-36, -6) * s, c + Vector2(0, -32) * s, c + Vector2(36, -6) * s]), Color("b09a6a"))
			ci.draw_rect(Rect2(c + Vector2(-9, 4) * s, Vector2(18, 22) * s), Art.WOOD_DARK)
		"well": # 우물
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 14) * s, 28 * s, 12 * s), Art.STONE_DARK)
			ci.draw_rect(Rect2(c + Vector2(-28, 0) * s, Vector2(56, 14) * s), Art.STONE)
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 0) * s, 28 * s, 10 * s), Art.STONE.lightened(0.1))
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 0) * s, 20 * s, 6 * s), WATER_DARK)
			ci.draw_line(c + Vector2(-24, 0) * s, c + Vector2(-24, -28) * s, Art.WOOD_DARK, 4 * s)
			ci.draw_line(c + Vector2(24, 0) * s, c + Vector2(24, -28) * s, Art.WOOD_DARK, 4 * s)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-32, -24) * s, c + Vector2(0, -38) * s, c + Vector2(32, -24) * s]), Art.ROOF)
		"garden": # 텃밭
			ci.draw_colored_polygon(Art.ellipse(c + Vector2(0, 10) * s, 32 * s, 16 * s), Color("8a6440"))
			for i in 3:
				ci.draw_line(c + Vector2(-22, 4 + i * 6) * s, c + Vector2(22, 4 + i * 6) * s, Color(0, 0, 0, 0.15), 2 * s)
			for i in 4:
				var p := c + Vector2(-18 + i * 12, 0) * s
				ci.draw_line(p, p + Vector2(0, -16) * s, Art.LEAF_DARK, 3 * s)
				_oval(ci, p + Vector2(-5, -16) * s, 6 * s, 3 * s, Art.LEAF, 0.5)
				_oval(ci, p + Vector2(5, -18) * s, 6 * s, 3 * s, Art.LEAF, -0.5)
