extends Control
## 할머니의 기억 책: 상자에서 나온 기억 조각을 모아 보여준다. 누르면 닫힌다.

signal closed

const Art = preload("res://scripts/art/art.gd")
const Data = preload("res://data/merge_data.gd")

var _found: Array = []
var _highlight := -1
var _t := 0.0


func setup(found: Array, highlight := -1) -> void:
	_found = found
	_highlight = highlight
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play("page")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		closed.emit()
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.06, 0.03, 0.7))
	var book := Rect2(36, 110, 648, 1060)
	draw_rect(Rect2(book.position + Vector2(10, 14), book.size), Color(0, 0, 0, 0.3))
	Art.gradient_rect(self, book, Color("fbf5e6"), Color("efe3c8"))
	draw_rect(book, Color("8a5a3a"), false, 6.0)
	var n := 0
	for i in Data.MEMORIES.size():
		if _found.has(i) or _found.has(float(i)):
			n += 1
	draw_string(Art.FONT_SERIF_BOLD, book.position + Vector2(0, 76), "할머니의 기억  %d / %d" % [n, Data.MEMORIES.size()], HORIZONTAL_ALIGNMENT_CENTER, book.size.x, 36, Art.INK)
	var y := book.position.y + 120
	for i in Data.MEMORIES.size():
		var has := _found.has(i) or _found.has(float(i))
		var r := Rect2(book.position.x + 28, y, book.size.x - 56, 108)
		var glow := i == _highlight and fmod(_t, 0.8) < 0.5
		draw_rect(r, Color(1, 0.85, 0.5, 0.35) if glow else Color(0, 0, 0, 0.04))
		draw_string(Art.FONT_UI_BOLD, r.position + Vector2(14, 40), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Art.PERSIMMON_DARK)
		var text: String = Data.MEMORIES[i] if has else "? ? ?   (낡은 상자에서 찾을 수 있어요)"
		var font: Font = Art.FONT_PEN if has else Art.FONT_UI
		var fs := 34 if has else 22
		draw_multiline_string(font, r.position + Vector2(56, 40), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 70, fs, 2, Art.INK if has else Art.INK_SOFT)
		y += 116
	draw_string(Art.FONT_UI, Vector2(0, book.end.y - 24), "눌러서 닫기", HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Art.INK_SOFT)
