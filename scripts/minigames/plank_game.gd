extends "res://scripts/minigames/minigame_base.gd"
## 마루판 끼우기: 빠진 자리에 새 마루판을 끌어다 끼운다. 가까이 가져가면 '탁' 하고 맞춰진다.

const SLOTS_Y := [420.0, 560.0, 700.0, 840.0]
const PLANK_SIZE := Vector2(560, 62)
const SNAP := 90.0

var _planks: Array = []   # {"p": 중심, "home": 처음 자리, "slot": 끼운 자리 번호 또는 -1}
var _drag := -1
var _grab_offset := Vector2.ZERO


func setup(_kind := "") -> void:
	title = "새 마루판을 빈자리에 끼우세요"
	for i in 4:
		var home := Vector2(360 + (i % 2) * 30 - 15, 960 + i * 58)
		_planks.append({"p": home, "home": home, "slot": -1, "tint": 0.03 * i})


func _gui_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i in range(_planks.size() - 1, -1, -1):
				var pl: Dictionary = _planks[i]
				if pl["slot"] >= 0:
					continue
				if Rect2(pl["p"] - PLANK_SIZE / 2.0, PLANK_SIZE).grow(10).has_point(event.position):
					_drag = i
					_grab_offset = pl["p"] - event.position
					sfx("tap", 0.8, -6.0)
					break
		elif _drag >= 0:
			_drop(_drag)
			_drag = -1
	elif event is InputEventMouseMotion and _drag >= 0:
		_planks[_drag]["p"] = event.position + _grab_offset


func _drop(index: int) -> void:
	var pl: Dictionary = _planks[index]
	for s in SLOTS_Y.size():
		if _slot_taken(s):
			continue
		var target := Vector2(360, SLOTS_Y[s])
		if pl["p"].distance_to(target) < SNAP:
			pl["p"] = target
			pl["slot"] = s
			shake = 8.0
			sfx("lid", 1.4)
			burst(target + Vector2(-260, 0), 4, "dot", Color(0.8, 0.7, 0.5), 160.0, 0.5)
			burst(target + Vector2(260, 0), 4, "dot", Color(0.8, 0.7, 0.5), 160.0, 0.5)
			praise("탁!")
			var placed := 0
			for q in _planks:
				if q["slot"] >= 0:
					placed += 1
			progress = float(placed) / _planks.size()
			if placed == _planks.size():
				complete()
			return
	var tw := create_tween()
	tw.tween_method(func(v: Vector2): pl["p"] = v, pl["p"], pl["home"], 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _slot_taken(s: int) -> bool:
	for q in _planks:
		if q["slot"] == s:
			return true
	return false


func _draw() -> void:
	var o := offset()
	Art.sky(self, Rect2(Vector2.ZERO, size), [Color("e7dcc4"), Color("cdb894")])
	# 마루 틀: 남아 있는 헌 판자와 빈자리
	var frame := Rect2(60, 340, 600, 580)
	draw_rect(Rect2(frame.position + o, frame.size), Color(0.18, 0.12, 0.08))
	for i in 8:
		var y := 350.0 + i * 70.0
		var empty := false
		for sy in SLOTS_Y:
			if absf(y + 31 - sy) < 36:
				empty = true
		if not empty:
			Art.gradient_rect(self, Rect2(Vector2(80, y) + o, Vector2(560, 62)), Color("8a6a4e"), Color("6e5440"))
	for s in SLOTS_Y.size():
		if not _slot_taken(s):
			var pulse := 0.4 + 0.3 * sin(time * 4.0 + s)
			draw_rect(Rect2(Vector2(80, SLOTS_Y[s] - 31) + o, PLANK_SIZE), Color(1, 0.85, 0.5, pulse * 0.4))
			draw_rect(Rect2(Vector2(80, SLOTS_Y[s] - 31) + o, PLANK_SIZE), Color(1, 0.85, 0.5, pulse), false, 3.0)
	draw_rect(Rect2(frame.position + o, frame.size), Art.WOOD_DARK, false, 8.0)
	# 새 판자 바구니
	draw_rect(Rect2(110, 920, 500, 260), Color(0.55, 0.42, 0.28, 0.25))
	var order: Array = range(_planks.size())
	if _drag >= 0:
		order.erase(_drag)
		order.append(_drag)
	for i in order:
		var pl: Dictionary = _planks[i]
		var r := Rect2(pl["p"] - PLANK_SIZE / 2.0, PLANK_SIZE)
		if pl["slot"] >= 0:
			r.position += o
		if i == _drag:
			draw_rect(Rect2(r.position + Vector2(8, 14), r.size), Color(0, 0, 0, 0.2))
		Art.gradient_rect(self, r, Color("e2b77e").darkened(pl["tint"]), Color("c9975e").darkened(pl["tint"]))
		for k in 3:
			draw_line(r.position + Vector2(20, 16 + k * 14), r.position + Vector2(r.size.x - 20, 14 + k * 14), Color(0, 0, 0, 0.08), 2.0)
		draw_rect(r, Art.WOOD_DARK, false, 2.0)
	draw_overlay_ui()
