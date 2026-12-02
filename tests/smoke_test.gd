extends Node
## 자동 진행 테스트: 모든 장면을 실제 입력(클릭, 드래그)으로 끝까지 진행해 본다.
## 실행: godot --headless --path . res://tests/smoke_test.tscn

const Main = preload("res://scripts/main.gd")

var _main: Node
var _errors := 0
var _shot_dir := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shot_dir = arg.substr(8)
	printerr("-- 테스트 시작")
	GameState.new_game()
	printerr("-- 새 게임")
	_main = Main.new()
	add_child(_main)
	printerr("-- main 추가")
	await _frames(5)
	printerr("-- 프레임 진행")
	_check(_scene_name() == "title", "타이틀에서 시작")
	await _shot("01_title")

	_step("P-1 시작")
	_main.goto("p1_rain")
	await _wait_ready("p1_rain")
	await _frames(30)
	await _shot("02_p1_dialogue")
	await _click_through_dialogue()
	var p1 = _main._current
	_check(p1._phase == "play", "P-1 플레이 시작")
	for i in 4:
		if i == 2:
			await _frames(400)
			await _shot("03_p1_rain_play")
		var lid: Dictionary = p1._lids[i]
		var jar: Dictionary = p1._small_jars[i]
		await _drag(lid["pos"], jar["pos"] + Vector2(0, -jar["r"] * 2.05))
	await _frames(3)
	_check(p1._all_closed(p1._small_jars), "P-1 작은 뚜껑 4개 닫힘")
	await _until_scene("p2_cards")

	_step("P-2 카드")
	await _frames(40)
	await _shot("04_p2_card")
	await _until_scene("p5_yard")
	_check(GameState.data["letters"].has("1"), "편지 #1 수집")

	_step("P-5")
	await _click_through_dialogue()
	var yard = _main._current
	_check(yard._phase == "play", "P-5 플레이 시작")
	var y := 380.0
	while y < 1120.0 and yard._phase == "play":
		if y > 700.0 and y < 770.0:
			await _shot("05_p5_yard")
		await _drag(Vector2(300, y), Vector2(420, y + 20))
		y += 60.0
	_check(yard._phase != "play", "P-5 길 내기 완료")
	await _until_scene("ch1_labels")

	_step("1장")
	await _click_through_dialogue()
	var ch1 = _main._current
	_check(ch1._phase == "play", "1장 플레이 시작")
	var before := GameState.actions_left()
	for i in [0, 1, 2, 3]:
		await _rub_label(ch1, i)
		if i == 1:
			await _shot("06_ch1_labels")
	_check(GameState.actions_left() == before - 4, "라벨 4개 = 작업 4회 사용")
	await _rub_label(ch1, 4)
	await _click_through_dialogue()
	_check(GameState.get_flag("ch1_miyoung_seen"), "'미영이 몫'은 안 읽힘 대사")
	await _click_through_dialogue()
	_check(ch1._phase == "open_jiwoo", "'지우 몫' 열기 단계")
	await _shot("07_ch1_open")
	await _click(ch1._jars[5]["pos"])
	await _frames(40)
	await _shot("08_letter2")
	await _until_scene("slice_end")
	_check(GameState.data["letters"].has("2"), "편지 #2 수집")

	_step("하루 작업제")
	_main.goto("ch1_labels")
	await _wait_ready("ch1_labels")
	await _click_through_dialogue()
	ch1 = _main._current
	GameState.data["actions_left"] = 0
	await _click(ch1._jars[0]["pos"] + Vector2(0, -15))
	await _frames(3)
	await _frames(20)
	await _shot("09_sunset")
	var day_before := GameState.day()
	for i in 13:
		await _click(Vector2(360, 600))
	await _frames(3)
	_check(GameState.day() == day_before + 1 and GameState.actions_left() == 12, "저녁 화면 뒤 다음 날")

	printerr("=== 스모크 테스트 끝: 실패 %d건 ===" % _errors)
	get_tree().quit(1 if _errors > 0 else 0)


func _wait_ready(target: String) -> void:
	for i in 2000:
		if _scene_name() == target and not _main._busy:
			await _frames(3)
			return
		await _frames(1)
	_check(false, "장면 준비: " + target)


func _shot(name: String) -> void:
	if _shot_dir == "":
		return
	await _frames(3)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_dir.path_join(name + ".png"))


func _step(t: String) -> void:
	printerr("-- " + t + " (장면: " + _scene_name() + ")")


func _scene_name() -> String:
	if _main._current == null:
		return ""
	for key in Main.SCENES.keys():
		if _main._current.get_script() == Main.SCENES[key]:
			return key
	return "?"


func _check(ok: bool, what: String) -> void:
	printerr(("[통과] " if ok else "[실패] ") + what)
	if not ok:
		_errors += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _click(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	_push(down)
	var up := down.duplicate()
	up.pressed = false
	_push(up)
	await _frames(2)


func _drag(from: Vector2, to: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	down.global_position = from
	_push(down)
	var steps := 10
	for i in range(1, steps + 1):
		var move := InputEventMouseMotion.new()
		var p := from.lerp(to, float(i) / steps)
		move.position = p
		move.global_position = p
		move.relative = (to - from) / steps
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		_push(move)
		await _frames(1)
	var up := down.duplicate()
	up.pressed = false
	up.position = to
	up.global_position = to
	_push(up)
	await _frames(2)


func _rub_label(scene, index: int) -> void:
	var rect: Rect2 = scene._label_rect(scene._jars[index])
	var c := rect.get_center()
	for i in 12:
		await _drag(c + Vector2(-60, 0), c + Vector2(60, 0))
		if scene._phase != "play":
			return


## 대화창이 떠 있으면 다 넘긴다.
func _click_through_dialogue() -> void:
	for i in 200:
		await _frames(2)
		var cur = _main._current
		if cur == null or not cur.is_talking():
			# 대화가 곧 시작될 수 있으니 조금 더 기다려 본다
			await _frames(5)
			if cur == null or not cur.is_talking():
				return
		await _click(Vector2(360, 1100))


## 원하는 장면이 될 때까지 화면을 계속 누른다.
func _until_scene(target: String) -> void:
	for i in 400:
		if _scene_name() == target:
			await _wait_ready(target)
			return
		await _click(Vector2(360, 1100))
		await _frames(3)
	_check(false, "장면 도달: " + target)
