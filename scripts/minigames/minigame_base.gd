extends Control
## 직접 고치기 미니게임의 공통 부모. 전체 화면을 덮고, 끝나면 done 신호를 보낸다.

signal done

const Art = preload("res://scripts/art/art.gd")

var title := ""
var progress := 0.0
var finished := false
var time := 0.0
var shake := 0.0
var _particles: Array = []
var _praise := ""
var _praise_t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _process(delta: float) -> void:
	time += delta
	shake = maxf(0.0, shake - delta * 30.0)
	_praise_t = maxf(0.0, _praise_t - delta)
	var alive: Array = []
	for pt in _particles:
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			continue
		pt["v"] += Vector2(0, 600 if pt["kind"] != "spark" else 50) * delta
		pt["p"] += pt["v"] * delta
		pt["rot"] += delta * 8.0
		alive.append(pt)
	_particles = alive
	tick(delta)
	queue_redraw()


func tick(_delta: float) -> void:
	pass


func sfx(sound_name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if has_node("/root/Sfx"):
		get_node("/root/Sfx").play(sound_name, pitch, volume_db)


func burst(pos: Vector2, count: int, kind: String, color: Color, speed := 220.0, life := 0.7) -> void:
	for i in count:
		var a := randf_range(-PI, 0.0)
		_particles.append({"p": pos, "v": Vector2(cos(a), sin(a)) * randf_range(speed * 0.4, speed), "life": life, "max": life, "kind": kind, "c": color, "rot": randf() * TAU})


func praise(text: String) -> void:
	_praise = text
	_praise_t = 0.8


func offset() -> Vector2:
	return Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func complete() -> void:
	if finished:
		return
	finished = true
	progress = 1.0
	sfx("chime")
	for i in 16:
		burst(Vector2(randf_range(120, 600), randf_range(400, 900)), 1, "spark", Color(1, 0.88, 0.5), 160.0, 1.0)
	praise("완성!")
	await get_tree().create_timer(1.1).timeout
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	await tw.finished
	done.emit()
	queue_free()


## 위쪽 제목과 진행 막대, 파티클, 칭찬 문구를 그린다. 자식의 _draw 마지막에 호출.
func draw_overlay_ui() -> void:
	for pt in _particles:
		var k: float = pt["life"] / pt["max"]
		var col: Color = pt["c"]
		col.a *= k
		match pt["kind"]:
			"leaf":
				var d := Vector2(cos(pt["rot"]), sin(pt["rot"])) * 10.0
				draw_line(pt["p"] - d, pt["p"] + d, col, 4.0, true)
			"spark":
				var r := 12.0 * (0.4 + k)
				draw_line(pt["p"] + Vector2(-r, 0), pt["p"] + Vector2(r, 0), col, 3.0, true)
				draw_line(pt["p"] + Vector2(0, -r), pt["p"] + Vector2(0, r), col, 3.0, true)
			_:
				draw_circle(pt["p"], 4.0, col)
	var bar_bg := Rect2(60, 60, 600, 120)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.95)
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 10
	draw_style_box(sb, bar_bg)
	draw_string(Art.FONT_UI_BOLD, Vector2(60, 108), title, HORIZONTAL_ALIGNMENT_CENTER, 600, 32, Art.INK)
	var bar := Rect2(110, 132, 500, 18)
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0, 0, 0, 0.1)
	bar_sb.set_corner_radius_all(9)
	draw_style_box(bar_sb, bar)
	if progress > 0.0:
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = Art.PERSIMMON
		fill_sb.set_corner_radius_all(9)
		draw_style_box(fill_sb, Rect2(bar.position, Vector2(maxf(18.0, bar.size.x * progress), bar.size.y)))
	if _praise_t > 0.0:
		var a := minf(1.0, _praise_t * 3.0)
		var y := 300.0 - (0.8 - _praise_t) * 60.0
		draw_string(Art.FONT_BRUSH, Vector2(3, y + 4), _praise, HORIZONTAL_ALIGNMENT_CENTER, 720, 96, Color(0, 0, 0, 0.25 * a))
		draw_string(Art.FONT_BRUSH, Vector2(0, y), _praise, HORIZONTAL_ALIGNMENT_CENTER, 720, 96, Color(Art.PERSIMMON_DARK, a))
