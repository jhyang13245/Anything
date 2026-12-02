extends Control
## 할 일을 끝냈을 때 고친 곳을 크게 확대해 '전 → 후'로 바뀌는 장면을 보여준다.

signal done

const Art = preload("res://scripts/art/art.gd")
const HouseView = preload("res://scripts/art/house_view.gd")

var _before: Dictionary = {}
var _after: Dictionary = {}
var _decor: Dictionary = {}
var _focus := Vector2(360, 300)
var _zoom := 2.0
var _caption := ""
var _t := 0.0
var _switched := false
var _closing := false
var _sparks: Array = []


func setup(before: Dictionary, after: Dictionary, decor: Dictionary, focus: Array, caption: String) -> void:
	_before = before
	_after = after
	_decor = decor
	if focus.size() >= 3:
		_focus = Vector2(focus[0], focus[1])
		_zoom = float(focus[2])
	_caption = caption
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_t += delta
	if not _switched and _t >= 1.0:
		_switched = true
		if has_node("/root/Sfx"):
			get_node("/root/Sfx").play("chime", 1.1)
		for i in 26:
			var a := randf() * TAU
			_sparks.append({"p": Vector2(360, 640), "v": Vector2(cos(a), sin(a)) * randf_range(120, 520), "life": randf_range(0.6, 1.2)})
	var alive: Array = []
	for s in _sparks:
		s["life"] -= delta
		s["p"] += s["v"] * delta
		s["v"] *= 0.96
		if s["life"] > 0.0:
			alive.append(s)
	_sparks = alive
	if _t >= 3.4:
		_close()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _t > 1.3:
			_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	await tw.finished
	done.emit()
	queue_free()


func _draw() -> void:
	var appear := clampf(_t / 0.3, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.06, 0.03, 0.85 * appear))
	# 액자처럼 둥근 카드 안에 확대한 집
	var frame := Rect2(30, 220, 660, 760)
	var zoom := _zoom * lerpf(0.92, 1.0, smoothstep(0.0, 1.0, minf(1.0, _t / 2.5)))
	var center := frame.get_center()
	draw_rect(frame.grow(12), Color(Art.PAPER, appear))
	draw_set_transform(center - _focus * zoom, 0.0, Vector2(zoom, zoom))
	HouseView.draw(self, _after if _switched else _before, _decor, _t)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# 액자 밖은 다시 덮는다
	var dim := Color(0.1, 0.06, 0.03, 0.92 * appear)
	draw_rect(Rect2(0, 0, 720, frame.position.y - 12), dim)
	draw_rect(Rect2(0, frame.end.y + 12, 720, 1280 - frame.end.y), dim)
	draw_rect(Rect2(0, frame.position.y - 12, frame.position.x - 12, frame.size.y + 24), dim)
	draw_rect(Rect2(frame.end.x + 12, frame.position.y - 12, 720 - frame.end.x, frame.size.y + 24), dim)
	draw_rect(frame.grow(12), Art.PAPER, false, 12.0)
	# 바뀌는 순간 번쩍
	if _switched and _t < 1.35:
		draw_rect(frame, Color(1, 0.97, 0.88, 1.0 - (_t - 1.0) / 0.35))
	for s in _sparks:
		var k: float = s["life"]
		var p: Vector2 = s["p"]
		var r := 10.0 * k
		draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), Color(1, 0.9, 0.55, k), 3.0)
		draw_line(p + Vector2(0, -r), p + Vector2(0, r), Color(1, 0.9, 0.55, k), 3.0)
	# 글씨
	var label := "전" if not _switched else "후"
	draw_string(Art.FONT_SERIF_BOLD, Vector2(0, 180), label, HORIZONTAL_ALIGNMENT_CENTER, 720, 40, Color(1, 0.95, 0.85, appear))
	if _switched:
		var a := clampf((_t - 1.0) / 0.4, 0.0, 1.0)
		var y := 1100.0 - (1.0 - a) * 30.0
		draw_string(Art.FONT_BRUSH, Vector2(3, y + 4), _caption, HORIZONTAL_ALIGNMENT_CENTER, 720, 88, Color(0, 0, 0, 0.35 * a))
		draw_string(Art.FONT_BRUSH, Vector2(0, y), _caption, HORIZONTAL_ALIGNMENT_CENTER, 720, 88, Color(1, 0.86, 0.55, a))
