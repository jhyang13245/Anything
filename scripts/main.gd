extends Node
## 장면 전환을 맡는 루트 노드. 각 장면은 finished(next_scene) 신호로 다음 장면을 알린다.

const SCENES := {
	"title": preload("res://scripts/scenes/title.gd"),
	"p1_rain": preload("res://scripts/scenes/p1_rain.gd"),
	"p2_cards": preload("res://scripts/scenes/prologue_cards.gd"),
	"p5_yard": preload("res://scripts/scenes/p5_yard.gd"),
	"ch1_labels": preload("res://scripts/scenes/ch1_labels.gd"),
	"slice_end": preload("res://scripts/scenes/slice_end.gd"),
}

var _current: Node


func _ready() -> void:
	goto("title")


func goto(scene_name: String) -> void:
	if not SCENES.has(scene_name):
		push_warning("알 수 없는 장면: %s" % scene_name)
		scene_name = "title"
	if _current != null:
		_current.queue_free()
	_current = SCENES[scene_name].new()
	_current.finished.connect(func(next_scene: String): goto.call_deferred(next_scene))
	add_child(_current)
	if scene_name != "title":
		GameState.set_scene(scene_name)
