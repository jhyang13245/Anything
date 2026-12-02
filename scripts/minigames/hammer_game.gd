extends "res://scripts/minigames/minigame_base.gd"
## 못 박기 미니게임. 못 머리 둘레의 원이 줄어들 때 맞춰 두드리면 한 번에 깊게 들어간다.
## kind: "gate"(대문 판자), "maru"(마루판)

const NAIL_HEIGHT := 70.0
const RING_PERIOD := 1.1

var kind := "gate"
var _nails: Array = []        # {"p": 박히는 위치, "depth": 0~1, "hit": 맞은 직후 효과}
var _hammer_t := 0.0
var _hammer_at := Vector2.ZERO


func setup(game_kind: String) -> void:
	kind = game_kind
	title = "원에 맞춰 못을 두드리세요"
	var ys := [620.0, 780.0, 940.0] if kind == "gate" else [760.0, 760.0, 760.0]
	var xs := [360.0, 360.0, 360.0] if kind == "gate" else [180.0, 360.0, 540.0]
	for i in 3:
		_nails.append({"p": Vector2(xs[i], ys[i]), "depth": 0.0, "hit": 0.0, "ph": i * 0.37})


func tick(delta: float) -> void:
	_hammer_t = maxf(0.0, _hammer_t - delta * 5.0)
	for n in _nails:
		n["hit"] = maxf(0.0, n["hit"] - delta * 3.0)


func _ring(n: Dictionary) -> float:
	## 0이면 원이 못 머리에 딱 닿은 순간
	return fmod(time / RING_PERIOD + n["ph"], 1.0)


func _gui_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var best := -1
		var best_d := 140.0
		for i in _nails.size():
			var n: Dictionary = _nails[i]
			if n["depth"] >= 1.0:
				continue
			var head: Vector2 = n["p"] + Vector2(0, -NAIL_HEIGHT * (1.0 - n["depth"]))
			var d := head.distance_to(event.position)
			if d < best_d:
				best_d = d
				best = i
		if best < 0:
			return
		_hit(best)


func _hit(index: int) -> void:
	var n: Dictionary = _nails[index]
	var ring := _ring(n)
	var perfect := ring > 0.82 or ring < 0.1
	n["depth"] = minf(1.0, n["depth"] + (0.55 if perfect else 0.28))
	n["hit"] = 1.0
	_hammer_t = 1.0
	_hammer_at = n["p"] + Vector2(0, -NAIL_HEIGHT * (1.0 - n["depth"]))
	shake = 10.0 if perfect else 5.0
	sfx("lid", 1.6 if perfect else 1.9, 0.0 if perfect else -4.0)
	burst(_hammer_at, 6 if perfect else 3, "spark", Color(1, 0.85, 0.5), 260.0, 0.5)
	if perfect:
		praise("탕!")
	var total := 0.0
	for m in _nails:
		total += m["depth"]
	progress = total / _nails.size()
	if progress >= 0.999:
		complete()


func _draw() -> void:
	var o := offset()
	Art.sky(self, Rect2(Vector2.ZERO, size), [Color("e7dcc4"), Color("cdb894")])
	if kind == "gate":
		# 대문 판자
		for i in 4:
			var r := Rect2(200 + i * 82, 420, 76, 640)
			Art.gradient_rect(self, Rect2(r.position + o, r.size), Color("c8955e"), Color("a87848"))
			draw_rect(Rect2(r.position + o, r.size), Art.WOOD_DARK, false, 3.0)
		Art.gradient_rect(self, Rect2(Vector2(170, 560) + o, Vector2(380, 40)), Color("b88552"), Color("8e6238"))
		Art.gradient_rect(self, Rect2(Vector2(170, 880) + o, Vector2(380, 40)), Color("b88552"), Color("8e6238"))
	else:
		for i in 6:
			var r := Rect2(60, 600 + i * 50, 600, 46)
			Art.gradient_rect(self, Rect2(r.position + o, r.size), Color("d2a46e").darkened(i * 0.03), Color("b98a55"))
			draw_rect(Rect2(r.position + o, r.size), Art.WOOD_DARK, false, 2.0)
	for n in _nails:
		var base: Vector2 = n["p"] + o
		var depth: float = n["depth"]
		var head := base + Vector2(0, -NAIL_HEIGHT * (1.0 - depth))
		draw_line(base, head, Color("8d949c"), 8.0)
		draw_line(base + Vector2(-2, 0), head + Vector2(-2, 0), Color(1, 1, 1, 0.4), 2.0)
		draw_colored_polygon(Art.ellipse(head, 18, 6), Color("6d737a"))
		draw_colored_polygon(Art.ellipse(base + Vector2(0, 3), 10, 3), Color(0, 0, 0, 0.3))
		if depth < 1.0:
			var ring := _ring(n)
			var rr := lerpf(110.0, 22.0, ring)
			var good := ring > 0.82 or ring < 0.1
			draw_arc(head, rr, 0, TAU, 48, Color(Art.PERSIMMON, 0.85) if good else Color(1, 1, 1, 0.75), 5.0, true)
			draw_arc(head, 22, 0, TAU, 32, Color(Art.PERSIMMON_DARK, 0.6), 3.0, true)
		else:
			draw_circle(head, 10, Color(1, 0.9, 0.6, 0.25))
	# 망치
	if _hammer_t > 0.0:
		var pivot := _hammer_at + Vector2(110, -20)
		var ang := lerpf(-1.25, -0.2, _hammer_t)
		var tip := pivot + Vector2.LEFT.rotated(ang) * 120
		draw_line(pivot + Vector2(60, 30), tip, Art.WOOD, 14.0, true)
		var hd := tip + Vector2.UP.rotated(ang) * 4
		draw_colored_polygon(PackedVector2Array([hd + Vector2(-22, -26).rotated(ang), hd + Vector2(22, -26).rotated(ang), hd + Vector2(22, 26).rotated(ang), hd + Vector2(-22, 26).rotated(ang)]), Color("5f656c"))
	draw_overlay_ui()
