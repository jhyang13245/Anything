extends RefCounted
## 게임 전체의 색, 글꼴, 그림 함수.
## 모든 그림은 코드로 그린다(수채화풍 평면 일러스트). 나중에 원화가 생기면 이 함수들을 텍스처로 바꾸면 된다.

const FONT_UI = preload("res://fonts/NanumGothic-Regular.ttf")
const FONT_UI_BOLD = preload("res://fonts/NanumGothic-Bold.ttf")
const FONT_SERIF = preload("res://fonts/NanumMyeongjo-Regular.ttf")
const FONT_SERIF_BOLD = preload("res://fonts/NanumMyeongjo-Bold.ttf")
const FONT_PEN = preload("res://fonts/NanumPenScript-Regular.ttf")
const FONT_BRUSH = preload("res://fonts/NanumBrushScript-Regular.ttf")

# --- 팔레트 -------------------------------------------------------------
const PAPER := Color("f4ecdc")
const PAPER_DARK := Color("e6d9bf")
const INK := Color("3b2a1e")
const INK_SOFT := Color("6f5a48")
const ONGGI := Color("6b3f24")        # 옹기 갈색
const ONGGI_DARK := Color("3f2314")
const LID := Color("7a4a2b")
const PERSIMMON := Color("e8792b")
const PERSIMMON_DARK := Color("b9531a")
const LEAF := Color("6f8f4e")
const LEAF_DARK := Color("4b6b37")
const STONE := Color("bdb3a2")
const STONE_DARK := Color("948a79")
const WOOD := Color("9a6a43")
const WOOD_DARK := Color("6e4a2e")
const ROOF := Color("4a4f57")
const ROOF_DARK := Color("2f333a")
const HANJI := Color("f7f1e1")

const CHARACTER_COLORS := {
	"할머니": Color("c8632a"),
	"지우": Color("4f6d8a"),
	"지우 (7살)": Color("4f6d8a"),
	"순자": Color("5f7f45"),
	"하람": Color("3f7fb0"),
	"이장": Color("a8423a"),
	"방송": Color("a8423a"),
	"인사팀": Color("707a85"),
	"변호사": Color("707a85"),
	"엄마": Color("8a5a8a"),
}


static func character_color(who: String) -> Color:
	return CHARACTER_COLORS.get(who, Color("7a6a5a"))


# --- 기본 도형 ----------------------------------------------------------

static func ellipse(center: Vector2, rx: float, ry: float, segments := 40) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points


## 위에서 아래로 두 색이 섞이는 사각형
static func gradient_rect(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var p := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
	ci.draw_polygon(p, PackedColorArray([top, top, bottom, bottom]))


## 여러 색이 위에서 아래로 이어지는 하늘
static func sky(ci: CanvasItem, rect: Rect2, stops: Array) -> void:
	var n := stops.size()
	for i in n - 1:
		var y0 := rect.position.y + rect.size.y * float(i) / (n - 1)
		var y1 := rect.position.y + rect.size.y * float(i + 1) / (n - 1)
		gradient_rect(ci, Rect2(rect.position.x, y0, rect.size.x, y1 - y0 + 1), stops[i], stops[i + 1])


## 부드러운 그림자(여러 겹의 반투명 타원)
static func soft_shadow(ci: CanvasItem, center: Vector2, rx: float, ry: float, strength := 0.25) -> void:
	for i in 5:
		var k := 1.0 + i * 0.12
		ci.draw_colored_polygon(ellipse(center, rx * k, ry * k), Color(0.15, 0.08, 0.03, strength / 5.0))


static func _wave(x: float, seed_value: float) -> float:
	return sin(x * 0.011 + seed_value) * 0.55 + sin(x * 0.027 + seed_value * 2.1) * 0.3 + sin(x * 0.063 + seed_value * 3.7) * 0.15


## 겹겹의 산 능선
static func mountains(ci: CanvasItem, width: float, base_y: float, height: float, color: Color, seed_value: float) -> void:
	var points := PackedVector2Array()
	points.append(Vector2(0, base_y + 400))
	var x := 0.0
	while x <= width + 20:
		points.append(Vector2(x, base_y - (0.5 + 0.5 * _wave(x, seed_value)) * height))
		x += 12.0
	points.append(Vector2(width, base_y + 400))
	ci.draw_colored_polygon(points, color)


static func cloud(ci: CanvasItem, center: Vector2, scale_value: float, color: Color) -> void:
	var puffs := [Vector2(-60, 10), Vector2(-20, -18), Vector2(25, -10), Vector2(60, 8), Vector2(0, 12)]
	var radii := [34.0, 44.0, 40.0, 30.0, 42.0]
	for i in puffs.size():
		ci.draw_colored_polygon(ellipse(center + puffs[i] * scale_value, radii[i] * scale_value, radii[i] * scale_value * 0.8), color)


# --- 옹기 ---------------------------------------------------------------

## 옹기 몸통의 너비 비율(위 0 → 아래 1)
static func _jar_profile(t: float) -> float:
	if t < 0.06:
		return lerpf(0.58, 0.52, t / 0.06)
	if t < 0.32:
		return lerpf(0.52, 0.95, smoothstep(0.06, 0.32, t))
	if t < 0.5:
		return lerpf(0.95, 1.0, (t - 0.32) / 0.18)
	return lerpf(1.0, 0.64, smoothstep(0.5, 1.0, t))


## 장독 하나. bottom_center는 바닥 가운데, r은 몸통 반폭, closed면 뚜껑을 덮는다.
static func jar(ci: CanvasItem, bottom_center: Vector2, r: float, closed: bool, tint := Color(1, 1, 1), dusty := 0.0) -> void:
	var h := r * 2.05
	soft_shadow(ci, bottom_center + Vector2(r * 0.15, 0), r * 0.95, r * 0.2, 0.45)
	var top_y := bottom_center.y - h
	var rows := 16
	var cols := 14
	var light := Vector2(-0.6, -0.35).normalized()
	var base := ONGGI * tint
	base.a = 1.0
	for row in rows:
		var t0 := float(row) / rows
		var t1 := float(row + 1) / rows
		var w0 := _jar_profile(t0) * r
		var w1 := _jar_profile(t1) * r
		var y0 := top_y + t0 * h
		var y1 := top_y + t1 * h
		for col in cols:
			var u0 := -1.0 + 2.0 * col / cols
			var u1 := -1.0 + 2.0 * (col + 1) / cols
			var pts := PackedVector2Array([
				Vector2(bottom_center.x + u0 * w0, y0), Vector2(bottom_center.x + u1 * w0, y0),
				Vector2(bottom_center.x + u1 * w1, y1), Vector2(bottom_center.x + u0 * w1, y1)])
			var cols_arr := PackedColorArray()
			for uv in [Vector2(u0, t0), Vector2(u1, t0), Vector2(u1, t1), Vector2(u0, t1)]:
				var n := Vector2(uv.x, (uv.y - 0.45) * 0.9).normalized()
				var lit := clampf(0.42 + 0.75 * maxf(0.0, n.dot(light)) + 0.12 * (1.0 - uv.y), 0.3, 1.35)
				# 오른쪽 가장자리 되비침
				lit += 0.12 * smoothstep(0.75, 1.0, uv.x) * (1.0 - absf(uv.y - 0.5))
				cols_arr.append(Color(base.r * lit, base.g * lit, base.b * lit, 1.0))
			ci.draw_polygon(pts, cols_arr)
	# 유약 광택
	var gloss_c := Vector2(bottom_center.x - r * 0.45, top_y + h * 0.4)
	ci.draw_colored_polygon(ellipse(gloss_c, r * 0.1, r * 0.42), Color(1, 0.95, 0.85, 0.16))
	ci.draw_colored_polygon(ellipse(gloss_c + Vector2(0, -r * 0.12), r * 0.05, r * 0.22), Color(1, 1, 1, 0.18))
	# 어깨 띠(옹기 무늬)
	var band_y := top_y + h * 0.27
	var band_w := _jar_profile(0.27) * r
	ci.draw_polyline(PackedVector2Array([Vector2(bottom_center.x - band_w * 0.98, band_y), Vector2(bottom_center.x, band_y + r * 0.08), Vector2(bottom_center.x + band_w * 0.98, band_y)]), Color(0, 0, 0, 0.18), 3.0, true)
	# 먼지
	if dusty > 0.0:
		ci.draw_colored_polygon(ellipse(Vector2(bottom_center.x, top_y + h * 0.45), r * 0.95, h * 0.5), Color(0.75, 0.7, 0.6, dusty * 0.45))
	# 입구와 뚜껑
	var rim := Vector2(bottom_center.x, top_y)
	var rim_w := _jar_profile(0.0) * r
	ci.draw_colored_polygon(ellipse(rim, rim_w, rim_w * 0.28), ONGGI_DARK)
	if closed:
		lid(ci, rim + Vector2(0, -r * 0.04), rim_w * 1.18)
	else:
		ci.draw_colored_polygon(ellipse(rim + Vector2(0, r * 0.02), rim_w * 0.82, rim_w * 0.2), Color(0.08, 0.04, 0.02))
		ci.draw_colored_polygon(ellipse(rim + Vector2(0, r * 0.05), rim_w * 0.55, rim_w * 0.1), Color(0.18, 0.09, 0.04, 0.8))


## 장독 뚜껑(약간 볼록한 원반). center는 뚜껑 아래 가장자리 중심.
static func lid(ci: CanvasItem, center: Vector2, w: float, lift := 0.0) -> void:
	var c := center + Vector2(0, -lift)
	if lift > 2.0:
		soft_shadow(ci, center + Vector2(0, 4), w * 0.9, w * 0.22, 0.3)
	var steps := 6
	for i in steps:
		var k := 1.0 - float(i) / steps
		var col := LID.lerp(Color("a36a43"), float(i) / steps)
		ci.draw_colored_polygon(ellipse(c + Vector2(0, -w * 0.05 * i), w * k, w * 0.26 * k), col)
	ci.draw_colored_polygon(ellipse(c + Vector2(-w * 0.25, -w * 0.18), w * 0.22, w * 0.05), Color(1, 0.95, 0.85, 0.22))
	ci.draw_colored_polygon(ellipse(c + Vector2(0, -w * 0.32), w * 0.13, w * 0.07), ONGGI_DARK)


## 라벨 종이 꼬리표
static func label_tag(ci: CanvasItem, rect: Rect2, text: String, reveal: float, dust: float, highlight := false) -> void:
	var shadow := Rect2(rect.position + Vector2(3, 4), rect.size)
	ci.draw_rect(shadow, Color(0, 0, 0, 0.18))
	ci.draw_rect(rect, HANJI)
	ci.draw_rect(rect, Color(0.6, 0.5, 0.35, 0.35), false, 2.0)
	if reveal > 0.0:
		var font_size := int(rect.size.y * 0.62)
		while font_size > 14 and FONT_PEN.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x - 14:
			font_size -= 2
		ci.draw_string(FONT_PEN, rect.position + Vector2(0, rect.size.y * 0.72), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color(INK.r, INK.g, INK.b, reveal))
	if dust > 0.0:
		ci.draw_rect(rect, Color(0.58, 0.52, 0.42, dust * 0.92))
		for i in 6:
			var p := rect.position + Vector2(fmod(i * 37.0, rect.size.x), fmod(i * 19.0, rect.size.y))
			ci.draw_circle(p, 6.0, Color(0.5, 0.45, 0.36, dust * 0.5))
	if highlight:
		ci.draw_rect(rect.grow(6), Color(1, 0.78, 0.3, 0.9), false, 4.0)


# --- 배경 요소 ----------------------------------------------------------

## 장독대 돌 단
static func platform(ci: CanvasItem, rect: Rect2, wet := 0.0) -> void:
	ci.draw_rect(Rect2(rect.position + Vector2(0, 10), rect.size), Color(0.2, 0.15, 0.1, 0.25))
	var top := STONE.lerp(STONE_DARK, wet * 0.6)
	gradient_rect(ci, Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 36)), top.lightened(0.06), top.darkened(0.08))
	# 앞쪽 돌담
	var front := Rect2(rect.position.x, rect.end.y - 36, rect.size.x, 36)
	ci.draw_rect(front, STONE_DARK.darkened(0.1 + wet * 0.2))
	var x := front.position.x
	var i := 0
	while x < front.end.x:
		var w := 46.0 + fmod(i * 17.0, 30.0)
		ci.draw_rect(Rect2(x + 2, front.position.y + 4 + (i % 2) * 3, w - 4, front.size.y - 10), STONE.darkened(0.15 + 0.05 * (i % 3) + wet * 0.2))
		x += w
		i += 1
	# 판석 무늬
	var y := rect.position.y + 30
	while y < rect.end.y - 50:
		ci.draw_line(Vector2(rect.position.x + 10, y), Vector2(rect.end.x - 10, y + 6), Color(0, 0, 0, 0.06), 2.0)
		y += 70


## 기와지붕 처마 (화면 위쪽에 걸친다)
static func roof_eave(ci: CanvasItem, left: float, right: float, y: float, depth: float) -> void:
	var pts := PackedVector2Array()
	var steps := 30
	for i in steps + 1:
		var t := float(i) / steps
		var x := lerpf(left, right, t)
		var lift := pow(absf(t - 0.5) * 2.0, 3.0) * 34.0
		pts.append(Vector2(x, y - lift))
	pts.append(Vector2(right, y - depth))
	pts.append(Vector2(left, y - depth))
	ci.draw_colored_polygon(pts, ROOF)
	# 기와 골
	var x2 := left + 12
	while x2 < right:
		var t := (x2 - left) / (right - left)
		var lift := pow(absf(t - 0.5) * 2.0, 3.0) * 34.0
		ci.draw_line(Vector2(x2, y - depth), Vector2(x2, y - lift - 6), ROOF_DARK, 3.0)
		ci.draw_circle(Vector2(x2, y - lift - 4), 9.0, ROOF_DARK)
		ci.draw_circle(Vector2(x2 - 2, y - lift - 6), 4.0, Color(1, 1, 1, 0.08))
		x2 += 24.0
	# 서까래 그늘
	ci.draw_polyline(pts.slice(0, steps + 1), Color(0, 0, 0, 0.35), 6.0, true)


## 한옥 정면 벽(기둥과 창호)
static func hanok_wall(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, Color("efe6d2"))
	var pillar_w := 22.0
	var n := 4
	for i in n + 1:
		var x := rect.position.x + (rect.size.x - pillar_w) * float(i) / n
		gradient_rect(ci, Rect2(x, rect.position.y, pillar_w, rect.size.y), WOOD.lightened(0.1), WOOD_DARK)
	for i in n:
		var x0 := rect.position.x + (rect.size.x - pillar_w) * float(i) / n + pillar_w + 10
		var x1 := rect.position.x + (rect.size.x - pillar_w) * float(i + 1) / n - 10
		var door := Rect2(x0, rect.position.y + 18, x1 - x0, rect.size.y - 30)
		ci.draw_rect(door, HANJI)
		ci.draw_rect(door, WOOD_DARK, false, 4.0)
		var gx := door.position.x + 18
		while gx < door.end.x - 4:
			ci.draw_line(Vector2(gx, door.position.y), Vector2(gx, door.end.y), Color(WOOD_DARK, 0.55), 2.0)
			gx += 18
		var gy := door.position.y + 22
		while gy < door.end.y - 4:
			ci.draw_line(Vector2(door.position.x, gy), Vector2(door.end.x, gy), Color(WOOD_DARK, 0.55), 2.0)
			gy += 22


## 툇마루(나무 마루판)
static func maru(ci: CanvasItem, rect: Rect2) -> void:
	gradient_rect(ci, rect, WOOD.lightened(0.12), WOOD.darkened(0.05))
	var x := rect.position.x
	while x < rect.end.x:
		ci.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0, 0, 0, 0.12), 2.0)
		x += 58
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 10, rect.size.x, 10), WOOD_DARK)


## 감나무. base는 줄기 밑동, s는 크기 배율, fruit는 감 개수
static func persimmon_tree(ci: CanvasItem, base: Vector2, s: float, fruit: int, leaves := 1.0, sway := 0.0) -> void:
	var trunk := WOOD_DARK.darkened(0.2)
	var branches := [
		[Vector2(0, 0), Vector2(-8, -180), 22.0],
		[Vector2(-8, -180), Vector2(-90, -290), 12.0],
		[Vector2(-8, -180), Vector2(70, -300), 13.0],
		[Vector2(-8, -180), Vector2(-10, -340), 11.0],
		[Vector2(70, -300), Vector2(130, -350), 7.0],
		[Vector2(-90, -290), Vector2(-150, -320), 7.0],
	]
	for b in branches:
		ci.draw_line(base + b[0] * s, base + (b[1] + Vector2(sway * -b[1].y * 0.02, 0)) * s, trunk, b[2] * s, true)
	if leaves > 0.0:
		var clusters := [Vector2(-100, -300), Vector2(-20, -360), Vector2(70, -320), Vector2(130, -360), Vector2(-150, -330), Vector2(20, -280), Vector2(-60, -250)]
		for i in clusters.size():
			var c: Vector2 = base + (clusters[i] + Vector2(sway * 6.0, 0)) * s
			var col := LEAF if i % 2 == 0 else LEAF_DARK
			ci.draw_colored_polygon(ellipse(c, 70 * s, 52 * s), Color(col, 0.92 * leaves))
			ci.draw_colored_polygon(ellipse(c + Vector2(-18, -14) * s, 38 * s, 26 * s), Color(col.lightened(0.15), 0.8 * leaves))
	var spots := [Vector2(-120, -290), Vector2(-40, -330), Vector2(60, -300), Vector2(110, -340), Vector2(-160, -320), Vector2(10, -260), Vector2(80, -260), Vector2(-75, -235), Vector2(-15, -375), Vector2(140, -300)]
	for i in mini(fruit, spots.size()):
		var p: Vector2 = base + (spots[i] + Vector2(sway * 6.0, 0)) * s
		ci.draw_circle(p, 13 * s, PERSIMMON_DARK)
		ci.draw_circle(p + Vector2(-1, -2) * s, 11 * s, PERSIMMON)
		ci.draw_circle(p + Vector2(-4, -5) * s, 3.5 * s, Color(1, 0.9, 0.7, 0.7))
		ci.draw_line(p + Vector2(0, -12) * s, p + Vector2(0, -17) * s, LEAF_DARK, 3.0 * s)


## 한복 입은 할머니(뒷모습에 가까운 실루엣)
static func grandma(ci: CanvasItem, feet: Vector2, s: float, arm_up := 0.0) -> void:
	soft_shadow(ci, feet, 46 * s, 10 * s, 0.35)
	# 치마
	var skirt := PackedVector2Array([feet + Vector2(-44, 0) * s, feet + Vector2(-26, -92) * s, feet + Vector2(26, -92) * s, feet + Vector2(44, 0) * s])
	ci.draw_colored_polygon(skirt, Color("5b6f8f"))
	ci.draw_colored_polygon(PackedVector2Array([feet + Vector2(-44, 0) * s, feet + Vector2(-26, -92) * s, feet + Vector2(-8, -92) * s, feet + Vector2(-20, 0) * s]), Color(1, 1, 1, 0.08))
	# 저고리
	var top := feet + Vector2(0, -92) * s
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-30, 0) * s, top + Vector2(-24, -48) * s, top + Vector2(24, -48) * s, top + Vector2(30, 0) * s]), Color("ede3cf"))
	# 팔
	var shoulder := top + Vector2(22, -40) * s
	var hand := shoulder + Vector2(26, 20 - arm_up * 50) * s
	ci.draw_line(shoulder, hand, Color("ede3cf"), 13 * s, true)
	ci.draw_circle(hand, 7 * s, Color("e2b892"))
	# 고름
	ci.draw_line(top + Vector2(-4, -36) * s, top + Vector2(6, -12) * s, PERSIMMON_DARK, 4 * s)
	# 머리와 쪽머리
	var head := top + Vector2(0, -64) * s
	ci.draw_circle(head, 18 * s, Color("e2b892"))
	ci.draw_colored_polygon(ellipse(head + Vector2(0, -6) * s, 19 * s, 14 * s), Color("d9d4cc"))
	ci.draw_circle(head + Vector2(-16, 4) * s, 9 * s, Color("cfc9bf"))
	ci.draw_line(head + Vector2(-28, 4) * s, head + Vector2(-6, 4) * s, Color("b08a3a"), 3 * s)


## 빗줄기 하나와 튀는 물방울
static func rain_drop(ci: CanvasItem, p: Vector2, length: float, color: Color) -> void:
	ci.draw_line(p, p + Vector2(-length * 0.18, length), color, 2.0, true)


static func sun_icon(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	ci.draw_circle(center, r, color)
	for i in 8:
		var a := TAU * i / 8.0
		ci.draw_line(center + Vector2(cos(a), sin(a)) * r * 1.4, center + Vector2(cos(a), sin(a)) * r * 1.9, color, 3.0, true)
