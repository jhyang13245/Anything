extends "res://scripts/scenes/base_scene.gd"
## 프롤로그 P-1: 2001년 소나기. 할머니는 큰 뚜껑을, 플레이어(일곱 살 지우)는 작은 뚜껑을 닫는다.
## 실패는 없다. 시간이 다 되면 할머니가 나머지를 닫아준다.

const TIME_LIMIT := 30.0
const GRANDMA_INTERVAL := 6.0
const SNAP_DISTANCE := 85.0
const LID_W := 46.0

var _phase := "intro"   # intro, play, done
var _elapsed := 0.0
var _grandma_timer := 0.0
var _grandma_arm := 0.0
var _rain: Array = []
var _clouds: Array = []
var _rng := RandomNumberGenerator.new()

var _big_jars: Array = []
var _small_jars: Array = []
var _lids: Array = []
var _drag_index := -1
var _hint: Label


func _ready() -> void:
	_rng.randomize()
	for x in [160.0, 320.0, 480.0]:
		_big_jars.append({"pos": Vector2(x, 730), "r": 72.0, "closed": false, "drop": 0.0})
	for x in [130.0, 285.0, 440.0, 595.0]:
		_small_jars.append({"pos": Vector2(x, 930), "r": 48.0, "closed": false, "drop": 0.0})
	for i in 4:
		var home := Vector2(195 + i * 110, 1065)
		_lids.append({"pos": home, "home": home, "used": false})
	for i in 5:
		_clouds.append({"x": _rng.randf_range(-100, 720), "y": _rng.randf_range(90, 300), "s": _rng.randf_range(0.8, 1.6), "v": _rng.randf_range(8, 22)})

	_hint = make_hint(Story.P1_HINT)
	_hint.visible = false
	set_rain(0.05)

	await say(Story.P1_INTRO)
	_phase = "play"
	_hint.visible = true


func _tick(delta: float) -> void:
	_update_rain(delta)
	for cl in _clouds:
		cl["x"] += cl["v"] * delta * (1.0 + _intensity() * 2.0)
		if cl["x"] > 840:
			cl["x"] = -140
	for jar in _big_jars + _small_jars:
		jar["drop"] = maxf(0.0, jar["drop"] - delta * 4.0)
	_grandma_arm = maxf(0.0, _grandma_arm - delta * 1.5)
	set_rain(_intensity())
	if _phase == "play":
		_elapsed += delta
		_grandma_timer += delta
		if _grandma_timer >= GRANDMA_INTERVAL:
			_grandma_timer = 0.0
			_grandma_close_one()
		if _all_closed(_small_jars):
			_finish(true)
		elif _elapsed >= TIME_LIMIT:
			_finish(false)


func _intensity() -> float:
	if _phase == "intro":
		return 0.05
	if _phase == "done":
		return 1.0
	return clampf(_elapsed / TIME_LIMIT, 0.12, 1.0)


func _update_rain(delta: float) -> void:
	var target := int(_intensity() * 260)
	while _rain.size() < target:
		_rain.append({"p": Vector2(_rng.randf_range(0, 800), _rng.randf_range(-1280, 0)), "l": _rng.randf_range(22, 40), "ground": _rng.randf_range(620, 1180)})
	for drop in _rain:
		drop["p"] += Vector2(-140, 1250) * delta
		if drop["p"].y > drop["ground"]:
			if _rng.randf() < 0.25:
				emit_particles(drop["p"], 2, "splash", Color(0.85, 0.9, 1.0, 0.7), 90.0, 0.25)
			drop["p"] = Vector2(_rng.randf_range(0, 820), _rng.randf_range(-200, -20))


func _grandma_close_one() -> void:
	for jar in _big_jars:
		if not jar["closed"]:
			_close_jar(jar)
			_grandma_arm = 1.0
			return


func _close_jar(jar: Dictionary) -> void:
	jar["closed"] = true
	jar["drop"] = 1.0
	sfx("lid", 1.0 if jar["r"] > 60 else 1.25)
	emit_particles(jar["pos"] + Vector2(0, -jar["r"] * 2.05), 1, "ring", Color(1, 0.95, 0.8, 0.8), 0.0, 0.5)


func _all_closed(jars: Array) -> bool:
	for jar in jars:
		if not jar["closed"]:
			return false
	return true


func _finish(success: bool) -> void:
	if _phase != "play":
		return
	_phase = "done"
	_hint.visible = false
	_drag_index = -1
	for jar in _big_jars + _small_jars:
		if not jar["closed"]:
			_close_jar(jar)
	if success:
		sfx("chime")
	await get_tree().create_timer(0.9).timeout
	await say(Story.P1_SUCCESS if success else Story.P1_TIMEOUT)
	await say(Story.P1_OUTRO)
	set_rain(0.0)
	go("p2_cards")


func _gui_input(event: InputEvent) -> void:
	if _phase != "play":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_index = _lid_at(event.position)
			if _drag_index >= 0:
				sfx("tap", 0.8, -6.0)
		elif _drag_index >= 0:
			_drop_lid(_drag_index)
			_drag_index = -1
	elif event is InputEventMouseMotion and _drag_index >= 0:
		_lids[_drag_index]["pos"] = event.position


func _lid_at(point: Vector2) -> int:
	for i in _lids.size():
		var lid: Dictionary = _lids[i]
		if not lid["used"] and point.distance_to(lid["pos"]) <= LID_W * 1.5:
			return i
	return -1


func _drop_lid(index: int) -> void:
	var lid: Dictionary = _lids[index]
	for jar in _small_jars:
		if jar["closed"]:
			continue
		var mouth: Vector2 = jar["pos"] + Vector2(0, -jar["r"] * 2.05)
		if lid["pos"].distance_to(mouth) <= SNAP_DISTANCE:
			lid["used"] = true
			_close_jar(jar)
			return
	var tw := create_tween()
	tw.tween_method(func(v: Vector2): lid["pos"] = v, lid["pos"], lid["home"], 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var t := _intensity()
	# 하늘: 쨍한 여름 → 먹구름
	var top := Color("8fc6e3").lerp(Color("55606b"), t)
	var mid := Color("cfe6ea").lerp(Color("7c868c"), t)
	var low := Color("f4e8c9").lerp(Color("a3a49c"), t)
	Art.sky(self, Rect2(0, 0, 720, 640), [top, mid, low])
	if t < 0.4:
		draw_circle(Vector2(560, 170), 60, Color(1, 0.97, 0.8, 0.35 * (1.0 - t * 2.5)))
		draw_circle(Vector2(560, 170), 40, Color(1, 0.96, 0.82, 1.0 - t * 2.5))
	for cl in _clouds:
		var cc := Color(1, 1, 1, 0.85).lerp(Color(0.38, 0.41, 0.46, 0.95), t)
		Art.cloud(self, Vector2(cl["x"], cl["y"]), cl["s"], cc)
	Art.mountains(self, 720, 470, 130, Color("8fb48c").lerp(Color("6c7d72"), t), 2.0)
	Art.mountains(self, 720, 540, 100, Color("6f9a6a").lerp(Color("55665a"), t), 5.0)
	# 감나무(여름, 푸른 잎)
	Art.persimmon_tree(self, Vector2(70, 640), 1.1, 0, 1.0, sin(time * (0.8 + t * 3.0)) * (0.3 + t))
	# 마당 흙(비에 젖어 짙어진다)
	Art.gradient_rect(self, Rect2(0, 600, 720, 680), Color("cbb48e").lerp(Color("8e7c62"), t), Color("b39a74").lerp(Color("776650"), t))
	# 장독대
	Art.platform(self, Rect2(30, 560, 660, 470), t)
	for jar in _big_jars:
		Art.jar(self, jar["pos"], jar["r"], jar["closed"] and jar["drop"] <= 0.0)
		if jar["closed"] and jar["drop"] > 0.0:
			Art.lid(self, jar["pos"] + Vector2(0, -jar["r"] * 2.05 - jar["r"] * 0.04), jar["r"] * 0.58 * 1.18, jar["drop"] * 30.0)
	for jar in _small_jars:
		Art.jar(self, jar["pos"], jar["r"], jar["closed"] and jar["drop"] <= 0.0)
		if jar["closed"] and jar["drop"] > 0.0:
			Art.lid(self, jar["pos"] + Vector2(0, -jar["r"] * 2.05 - jar["r"] * 0.04), jar["r"] * 0.58 * 1.18, jar["drop"] * 30.0)
	# 할머니
	Art.grandma(self, Vector2(615, 770), 1.15, _grandma_arm)
	# 소쿠리와 작은 뚜껑들
	var tray := Vector2(360, 1075)
	Art.soft_shadow(self, tray + Vector2(0, 26), 250, 30, 0.35)
	draw_colored_polygon(Art.ellipse(tray, 250, 54), Color("c9a46a"))
	draw_colored_polygon(Art.ellipse(tray + Vector2(0, -4), 228, 44), Color("b48f57"))
	for i in 12:
		var x := tray.x - 220 + i * 40
		draw_line(Vector2(x, tray.y - 40), Vector2(x + 20, tray.y + 40), Color(0, 0, 0, 0.08), 3.0)
	for i in _lids.size():
		var lid: Dictionary = _lids[i]
		if lid["used"]:
			continue
		var lift := 22.0 if i == _drag_index else 0.0
		Art.lid(self, lid["pos"] + Vector2(0, 10), LID_W, lift)
	# 빗줄기
	var rain_color := Color(0.88, 0.92, 1.0, 0.25 + t * 0.45)
	for drop in _rain:
		Art.rain_drop(self, drop["p"], drop["l"], rain_color)
	# 처마 끝(처마 밑에서 보는 구도)
	Art.roof_eave(self, -80, 800, 78, 120)
	draw_particles()
	# 진행 표시: 작은 독 4개
	var pill := Rect2(200, 104, 320, 64)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.9)
	sb.set_corner_radius_all(32)
	if _phase == "play":
		draw_style_box(sb, pill)
		draw_string(Art.FONT_UI_BOLD, pill.position + Vector2(24, 42), "작은 독", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Art.INK)
		for i in _small_jars.size():
			var c := pill.position + Vector2(150 + i * 42, 32)
			if _small_jars[i]["closed"]:
				draw_circle(c, 14, Art.LID)
				draw_circle(c + Vector2(-4, -4), 4, Color(1, 1, 1, 0.4))
			else:
				draw_arc(c, 13, 0, TAU, 24, Art.INK_SOFT, 3.0, true)
