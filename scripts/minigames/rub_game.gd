extends "res://scripts/minigames/minigame_base.gd"
## 문지르기 미니게임. kind: "weeds"(잡초 베기), "jar"(장독 먼지 닦기), "pot"(가마솥 녹 닦기)

const CELL := 34.0
const BRUSH := 62.0
const GOAL := 0.9

var kind := "weeds"
var _cells: Array = []      # {"p": 중심, "on": 남아 있음, "ph": 위상, "c": 색}
var _left := 0
var _cooldown := 0.0
var _rng := RandomNumberGenerator.new()


func setup(game_kind: String) -> void:
	kind = game_kind
	_rng.seed = hash(kind)
	match kind:
		"weeds":
			title = "잡초를 문질러 베세요"
			_fill_rect(Rect2(60, 300, 600, 760), 1.0)
		"jar":
			title = "장독 먼지를 닦으세요"
			_fill_shape(Vector2(360, 1000), 200.0)
		"pot":
			title = "가마솥 녹을 닦으세요"
			_fill_ellipse(Vector2(360, 760), 250.0, 150.0)
	_left = _cells.size()


func _fill_rect(r: Rect2, density: float) -> void:
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x
		while x < r.end.x:
			if _rng.randf() < density:
				_cells.append({"p": Vector2(x, y) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), "on": true, "ph": _rng.randf() * TAU, "c": Color("a89a5c").lerp(Color("7d7a45"), _rng.randf()), "s": _rng.randf_range(0.7, 1.2)})
			x += CELL
		y += CELL


## 장독 몸통 모양 안쪽만 채운다
func _fill_shape(bottom: Vector2, r: float) -> void:
	var h := r * 2.05
	var y := bottom.y - h + 20
	while y < bottom.y - 10:
		var t := (y - (bottom.y - h)) / h
		var w := Art._jar_profile(t) * r - 16
		var x := bottom.x - w
		while x < bottom.x + w:
			_cells.append({"p": Vector2(x, y), "on": true, "ph": _rng.randf() * TAU, "c": Color("b5a78c").lerp(Color("948669"), _rng.randf()), "s": _rng.randf_range(0.8, 1.3)})
			x += CELL
		y += CELL


func _fill_ellipse(c: Vector2, rx: float, ry: float) -> void:
	var y := c.y - ry
	while y < c.y + ry:
		var x := c.x - rx
		while x < c.x + rx:
			var d := Vector2((x - c.x) / rx, (y - c.y) / ry)
			if d.length() < 0.92:
				_cells.append({"p": Vector2(x, y), "on": true, "ph": _rng.randf() * TAU, "c": Color("a4583a").lerp(Color("7a4630"), _rng.randf()), "s": _rng.randf_range(0.8, 1.4)})
			x += CELL
		y += CELL


func tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func _gui_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_rub(event.position)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_rub(event.position)


func _rub(point: Vector2) -> void:
	var cut := 0
	for cell in _cells:
		if cell["on"] and cell["p"].distance_to(point) <= BRUSH:
			cell["on"] = false
			cut += 1
			_left -= 1
			if _rng.randf() < 0.3:
				burst(cell["p"], 1, "leaf" if kind == "weeds" else "dot", cell["c"], 240.0, 0.6)
	if cut > 0:
		if _cooldown <= 0.0:
			sfx("cut" if kind == "weeds" else "rub", _rng.randf_range(0.85, 1.2), -3.0)
			_cooldown = 0.08
		progress = 1.0 - float(_left) / max(1, _cells.size())
		if progress >= GOAL:
			for cell in _cells:
				cell["on"] = false
			complete()


func _draw() -> void:
	var o := offset()
	match kind:
		"weeds":
			Art.sky(self, Rect2(Vector2.ZERO, size), [Color("cfe2e6"), Color("d8c9a5"), Color("b89c74")])
			Art.gradient_rect(self, Rect2(0, 260, 720, 1020), Color("c4ab86"), Color("a98c66"))
		"jar":
			Art.sky(self, Rect2(Vector2.ZERO, size), [Color("e9e0cc"), Color("d6c8aa")])
			Art.platform(self, Rect2(40, 900, 640, 260))
			Art.jar(self, Vector2(360, 1000) + o, 200, true)
			if finished:
				Art.label_tag(self, Rect2(250, 740, 220, 70) , "된장 — 2025", 1.0, 0.0)
		"pot":
			Art.sky(self, Rect2(Vector2.ZERO, size), [Color("e3d6bd"), Color("c9b48f")])
			_draw_pot(Vector2(360, 760) + o)
	for cell in _cells:
		var p: Vector2 = cell["p"] + o
		var col: Color = cell["c"]
		if kind == "weeds":
			if not cell["on"]:
				draw_line(p + Vector2(-6, 10), p + Vector2(-4, 4), Color(0.45, 0.4, 0.25, 0.45), 3.0)
				continue
			var sway := sin(time * 1.8 + cell["ph"]) * 6.0
			var tall: float = 50.0 * cell["s"]
			var base := p + Vector2(0, 14)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-10, 0), base + Vector2(-3, 0), base + Vector2(-13 + sway, -tall * 0.8)]), col.darkened(0.15))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(4, 0), base + Vector2(sway * 1.3, -tall)]), col)
			draw_colored_polygon(PackedVector2Array([base + Vector2(4, 0), base + Vector2(10, 0), base + Vector2(13 + sway, -tall * 0.7)]), col.lightened(0.1))
		elif cell["on"]:
			var r: float = 24.0 * cell["s"]
			draw_circle(p, r, Color(col, 0.85))
			draw_circle(p + Vector2(6, -4), r * 0.5, Color(col.lightened(0.15), 0.6))
	if kind != "weeds" and finished:
		for i in 3:
			var sp := Vector2(260 + i * 100, 640 + (i % 2) * 120)
			var k := fmod(time * 1.5 + i * 0.3, 1.0)
			draw_line(sp + Vector2(-14 * k, 0), sp + Vector2(14 * k, 0), Color(1, 1, 1, 1.0 - k), 3.0)
			draw_line(sp + Vector2(0, -14 * k), sp + Vector2(0, 14 * k), Color(1, 1, 1, 1.0 - k), 3.0)
	draw_overlay_ui()


func _draw_pot(c: Vector2) -> void:
	Art.soft_shadow(self, c + Vector2(0, 170), 260, 30, 0.4)
	# 아궁이 돌
	draw_rect(Rect2(c.x - 300, c.y + 60, 600, 160), Art.STONE_DARK)
	draw_rect(Rect2(c.x - 90, c.y + 110, 180, 110), Color("2a1a12"))
	# 솥 몸통
	draw_colored_polygon(Art.ellipse(c + Vector2(0, 20), 240, 150), Color("2c2c30"))
	draw_colored_polygon(Art.ellipse(c + Vector2(-80, -10), 60, 90), Color(1, 1, 1, 0.05))
	# 솥 테두리
	draw_colored_polygon(Art.ellipse(c + Vector2(0, -80), 290, 40), Color("3e3e44"))
	draw_colored_polygon(Art.ellipse(c + Vector2(0, -86), 250, 30), Color("1c1c20"))
	# 뚜껑 손잡이
	draw_colored_polygon(Art.ellipse(c + Vector2(0, -100), 200, 26), Color("34343a"))
	draw_colored_polygon(Art.ellipse(c + Vector2(0, -118), 40, 14), Color("4a4a52"))
	if finished:
		draw_colored_polygon(Art.ellipse(c + Vector2(-90, -100), 60, 8), Color(1, 1, 1, 0.25))
