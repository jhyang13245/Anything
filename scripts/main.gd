extends Node
## 장면 전환을 맡는 루트 노드. 각 장면은 finished(next_scene) 신호로 다음 장면을 알린다.
## 전환할 때 종이색으로 부드럽게 덮었다가 걷어낸다. 화면 맨 위에는 종이 질감과 비네트를 얹는다.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const PAPER_SHADER = preload("res://shaders/paper_overlay.gdshader")

const SCENES := {
	"title": preload("res://scripts/scenes/title.gd"),
	"p1_rain": preload("res://scripts/scenes/p1_rain.gd"),
	"p2_cards": preload("res://scripts/scenes/prologue_cards.gd"),
	"p5_yard": preload("res://scripts/scenes/p5_yard.gd"),
	"ch1_labels": preload("res://scripts/scenes/ch1_labels.gd"),
	"slice_end": preload("res://scripts/scenes/slice_end.gd"),
}

var _current: Node
var _fade: ColorRect
var _busy := false


func _ready() -> void:

	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 90
	add_child(overlay_layer)
	var paper := ColorRect.new()
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = PAPER_SHADER
	paper.material = mat
	overlay_layer.add_child(paper)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color("2a1d14")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)

	_swap("title")
	_fade_to(0.0, 0.8)


func goto(scene_name: String) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, 0.45)
	_swap(scene_name)
	await get_tree().process_frame
	await _fade_to(0.0, 0.6)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _fade_to(alpha: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, seconds).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _swap(scene_name: String) -> void:
	if not SCENES.has(scene_name):
		push_warning("알 수 없는 장면: %s" % scene_name)
		scene_name = "title"
	if _current != null:
		_current.queue_free()
	_current = SCENES[scene_name].new()
	_current.finished.connect(func(next_scene: String): goto(next_scene))
	add_child(_current)
	move_child(_current, 0)
	if scene_name != "title":
		GameState.set_scene(scene_name)
