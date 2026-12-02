extends "res://scripts/minigames/minigame_base.gd"
## 빗자루 쓸기: 툇마루 위 낙엽을 쓸어서 마루 밖으로 밀어낸다. 쓸어낸 방향으로 낙엽이 미끄러진다.

const FLOOR := Rect2(60, 330, 600, 720)
const BROOM := 90.0
const GOAL := 0.9

var _leaves: Array = []
var _broom := Vector2(-999, -999)
var _cooldown := 0.0


func setup(_kind := "") -> void:
	title = "빗자루로 낙엽을 마루 밖으로 쓸어내세요"
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 46:
		_leaves.append({"p": Vector2(rng.randf_range(110, 610), rng.randf_range(380, 1000)), "v": Vector2.ZERO, "r": rng.randf() * TAU, "out": false, "c": [Color("b9823f"), Color("8f6a3a"), Color("c69a5a"), Color("a0522d")][i % 4]})


func tick(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var out := 0
	for lf in _leaves:
		lf["p"] += lf["v"] * delta
		lf["v"] *= pow(0.03, delta)
		lf["r"] += lf["v"].length() * delta * 0.02
		if not lf["out"] and not FLOOR.grow(10).has_point(lf["p"]):
			lf["out"] = true
		if lf["out"]:
			out += 1
	if not finished:
		progress = float(out) / _leaves.size()
		if progress >= GOAL:
			complete()


func _gui_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_broom = Vector2(-999, -999)
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_broom = event.position
		var push: Vector2 = event.relative
		if push.length() < 1.0:
			return
		var moved := false
		for lf in _leaves:
			if lf["out"]:
				continue
			var d: float = lf["p"].distance_to(event.position)
			if d < BROOM:
				lf["v"] += push * 26.0 * (1.0 - d / BROOM)
				moved = true
		if moved and _cooldown <= 0.0:
			sfx("whoosh", randf_range(0.9, 1.3), -4.0)
			_cooldown = 0.12


func _draw() -> void:
	Art.sky(self, Rect2(Vector2.ZERO, size), [Color("e7dcc4"), Color("cdb894")])
	# 툇마루 바닥
	for i in 12:
		var r := Rect2(FLOOR.position.x, FLOOR.position.y + i * 60, FLOOR.size.x, 58)
		Art.gradient_rect(self, r, Color("c9975e").lightened(0.04 * (i % 3)), Color("b0814c"))
		draw_line(r.position + Vector2(0, 58), r.position + Vector2(r.size.x, 58), Color(0, 0, 0, 0.15), 2.0)
	draw_rect(FLOOR, Art.WOOD_DARK, false, 6.0)
	for lf in _leaves:
		var a := 0.3 if lf["out"] else 1.0
		var p: Vector2 = lf["p"]
		var pts := PackedVector2Array()
		for k in 12:
			var ang := TAU * k / 12.0
			pts.append(p + Vector2(cos(ang) * 16, sin(ang) * 8).rotated(lf["r"]))
		draw_colored_polygon(pts, Color(lf["c"], a))
		draw_line(p + Vector2(-14, 0).rotated(lf["r"]), p + Vector2(14, 0).rotated(lf["r"]), Color(0, 0, 0, 0.2 * a), 1.5)
	if _broom.x > -900:
		var b := _broom
		draw_line(b + Vector2(30, -120), b + Vector2(0, -10), Art.WOOD_DARK, 10.0, true)
		for k in 9:
			draw_line(b + Vector2(-6, -12), b + Vector2(-36 + k * 9, 30), Color("d8b46a"), 4.0)
	draw_overlay_ui()
