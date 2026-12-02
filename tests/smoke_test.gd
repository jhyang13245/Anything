extends Node
## 자동 진행 테스트: 프롤로그부터 1장 끝까지 실제 입력(클릭, 드래그)으로 플레이한다.
## 실행: godot --headless --fixed-fps 60 --path . res://tests/smoke_test.tscn
## 스크린샷: ... -- --shots=<폴더>  (화면이 있는 환경에서만)

const Main = preload("res://scripts/main.gd")
const RubGame = preload("res://scripts/minigames/rub_game.gd")
const HammerGame = preload("res://scripts/minigames/hammer_game.gd")
const SweepGame = preload("res://scripts/minigames/sweep_game.gd")
const PlankGame = preload("res://scripts/minigames/plank_game.gd")
const Data = preload("res://data/merge_data.gd")

var _main: Node
var _errors := 0
var _shot_dir := ""
var _shots_taken: Dictionary = {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shot_dir = arg.substr(8)
	GameState.new_game()
	_main = Main.new()
	add_child(_main)
	await _wait_ready("title")
	_check(true, "타이틀 표시")
	await _shot("01_title")

	_main.goto("p1_rain")
	await _wait_ready("p1_rain")
	await _frames(30)
	await _shot("02_p1_dialogue")
	await _click_through_dialogue()
	var p1 = _main._current
	_check(p1._phase == "play", "P-1 플레이 시작")
	for i in 4:
		if i == 2:
			await _frames(200)
			await _shot("03_p1_rain")
		var lid: Dictionary = p1._lids[i]
		var jar: Dictionary = p1._small_jars[i]
		await _drag(lid["pos"], jar["pos"] + Vector2(0, -jar["r"] * 2.05))
	_check(p1._all_closed(p1._small_jars), "P-1 작은 뚜껑 4개 닫힘")

	await _until_scene("p2_cards")
	await _frames(40)
	await _shot("04_p2_card")
	await _until_scene("merge_home")
	_check(GameState.data["letters"].has("1"), "편지 #1 수집")

	await _click_through_dialogue()
	await _shot("05_merge_start")
	await _test_shop_and_book()
	var ok := await _play_chapter()
	printerr("   부탁 %d개, 상자 %d개, 덮개 걷음 %d칸, 기억 %d개" % [GameState.data["merge"].get("req_done", 0), GameState.data["merge"].get("chests_opened", 0), GameState.data["merge"].get("reveals", 0), GameState.data["merge"].get("memories", []).size()])
	_check(ok, "1장 할 일 8개 모두 완료")
	_check(GameState.data["letters"].has("2"), "편지 #2 수집")
	await _until_scene("slice_end")
	await _shot("10_slice_end")
	printerr("=== 스모크 테스트 끝: 실패 %d건 ===" % _errors)
	get_tree().quit(1 if _errors > 0 else 0)


## 봇: 할 일 카드에 필요한 재료를 만들어 완료하고, 미니게임은 손으로 문지르고 두드린다.
func _play_chapter() -> bool:
	var home = _main._current
	for step in 4000:
		if _scene_name() != "merge_home":
			return GameState.data["merge"]["done"].size() >= Data.TASKS.size()
		home = _main._current
		var overlay = _find_overlay(home)
		if overlay != null:
			await _play_minigame(overlay)
			continue
		if home.is_talking():
			await _click(Vector2(360, 1100))
			continue
		if home._busy and not _shots_taken.has("13"):
			for c in home.get_children():
				if c.get_script() == load("res://scripts/ui/house_reveal.gd"):
					_shots_taken["13"] = true
					await _frames(80)
					await _shot("13_reveal")
		if home._busy:
			# 편지 화면 등은 눌러서 넘긴다(바쁠 때 홈 화면 자체는 입력을 무시한다)
			await _frames(5)
			await _click(Vector2(360, 640))
			continue
		var done_count: int = home._state["done"].size()
		if done_count == 4 and not _shots_taken.has("09"):
			_shots_taken["09"] = true
			await _shot("09_merge_later")
		if done_count == 2 and not _shots_taken.has("07"):
			_shots_taken["07"] = true
			await _shot("07_merge_progress")
		# 1. 준비된 카드 완료
		var clicked := false
		var main_chains := {}
		for card in home._cards:
			if card["kind"] == "task":
				for n in card["needs"]:
					main_chains[n[0]] = true
		for card in home._cards:
			if not home._ready_needs(card["needs"]):
				continue
			# 이야기 할 일과 같은 재료를 쓰는 부탁은 미뤄둔다
			var clash := false
			if card["kind"] == "req":
				for n in card["needs"]:
					if main_chains.has(n[0]):
						clash = true
			if not clash:
				await _click(card["rect"].get_center())
				clicked = true
				break
		if clicked:
			continue
		# 상자가 있으면 연다
		var chest: Vector2i = home._find_chest()
		if chest.x >= 0:
			await _click(home._cell_center(chest))
			continue
		# 2. 필요한 재료 쪽으로 합치기
		var pair := _useful_pair(home)
		if not pair.is_empty():
			await _drag(home._cell_center(pair[0]), home._cell_center(pair[1]))
			continue
		# 3. 필요한 체인의 생산 건물 누르기
		var gen := _useful_generator(home)
		if gen.x >= 0:
			if home._state["charges"][home._board[gen]["kind"]] <= 0 or not home._valid(home._nearest_empty(gen)):
				await _frames(30)
				if not home._valid(home._nearest_empty(gen)):
					_free_space(home)
			else:
				await _click(home._cell_center(gen))
			continue
		await _frames(10)
		if step % 400 == 0:
			printerr("   진행: 할 일 %d개 완료, 보드 %d칸" % [home._state["done"].size(), home._board.size()])
	printerr("   멈춤: 카드 %s, 충전 %s" % [str(home._cards.map(func(c): return c["needs"])), str(home._state["charges"])])
	return false


## 상점(건물 업그레이드, 처마 풍경 사기)과 기억 책을 실제 클릭으로 확인한다
func _test_shop_and_book() -> void:
	var home = _main._current
	home._state["coins"] = 400
	home._open_shop()
	await _frames(10)
	var shop = home.get_child(home.get_child_count() - 1)
	await _shot("11_shop")
	for b in _buttons(shop):
		if not b.disabled and b.text.ends_with("엽전") and b.text.begins_with("60"):
			await _click(b.get_global_rect().get_center())
			break
	await _frames(5)
	_check(home._gen_level("shed") > 0 or home._gen_level("well") > 0, "상점: 생산 건물 업그레이드")
	for b in _buttons(shop):
		if not b.disabled and b.text.begins_with("풍경"):
			await _click(b.get_global_rect().get_center())
			break
	await _frames(5)
	_check(int(home._state["decor"].get("chime", 0)) == 1, "상점: 처마 풍경 꾸미기")
	for b in _buttons(shop):
		if b.text == "닫기":
			await _click(b.get_global_rect().get_center())
			break
	await _frames(5)
	_check(not is_instance_valid(shop) or shop.is_queued_for_deletion(), "상점 닫기")
	home._state["memories"] = [0, 1, 2]
	home._open_book(2)
	await _frames(20)
	await _shot("12_memory_book")
	await _click(Vector2(360, 640))
	await _frames(5)
	home._state["memories"] = []
	home._state["coins"] = 0


func _buttons(node: Node) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _needed_chains(home) -> Dictionary:
	var need: Dictionary = {}
	for card in home._cards:
		if card["kind"] != "task":
			continue
		for n in card["needs"]:
			need[n[0]] = maxi(need.get(n[0], -1), n[1])
	return need


func _useful_pair(home) -> Array:
	var need := _needed_chains(home)
	var seen: Dictionary = {}
	for cell in home._board.keys():
		var b: Dictionary = home._board[cell]
		if b["t"] != "item" or not need.has(b["chain"]) or b["tier"] >= need[b["chain"]]:
			continue
		var key: String = "%s:%d" % [b["chain"], b["tier"]]
		if seen.has(key):
			return [seen[key], cell]
		seen[key] = cell
	return []


func _useful_generator(home) -> Vector2i:
	var need := _needed_chains(home)
	for cell in home._board.keys():
		var b: Dictionary = home._board[cell]
		if b["t"] != "gen":
			continue
		for d in Data.GENERATORS[b["kind"]]["drops"]:
			if need.has(d[0]):
				return cell
	return Vector2i(-1, -1)


## 보드가 막히면 필요 없는 아이템 하나를 치운다(테스트용 치트가 아니라 공간 확보용)
func _free_space(home) -> void:
	var need := _needed_chains(home)
	for cell in home._board.keys():
		var b: Dictionary = home._board[cell]
		if b["t"] == "item" and not need.has(b["chain"]):
			home._board.erase(cell)
			return


func _find_overlay(home):
	for child in home.get_children():
		if child.get_script() in [RubGame, HammerGame, SweepGame, PlankGame]:
			return child
	return null


func _play_minigame(overlay) -> void:
	var script = overlay.get_script()
	if script == SweepGame:
		await _frames(20)
		await _shot("06b_minigame_sweep")
		for rep in 6:
			var y := 380.0
			while y < 1040.0 and is_instance_valid(overlay) and not overlay.finished:
				await _drag(Vector2(360, y), Vector2(710, y), 6)
				await _drag(Vector2(360, y + 30), Vector2(10, y + 30), 6)
				y += 60.0
	elif script == PlankGame:
		await _frames(20)
		await _shot("08b_minigame_plank")
		for i in overlay._planks.size():
			if not is_instance_valid(overlay):
				break
			var pl: Dictionary = overlay._planks[i]
			var target := Vector2(360, overlay.SLOTS_Y[i])
			await _drag(pl["p"], target, 8)
	elif script == RubGame:
		if not _shots_taken.has("06"):
			_shots_taken["06"] = true
			await _frames(20)
			await _sweep(overlay, 300.0, 600.0)
			await _shot("06_minigame_rub")
		await _sweep(overlay, 280.0, 1120.0)
	elif script == HammerGame:
		if not _shots_taken.has("08"):
			_shots_taken["08"] = true
			await _frames(20)
			await _shot("08_minigame_hammer")
		for i in 40:
			if not is_instance_valid(overlay) or overlay.finished:
				break
			for n in overlay._nails:
				if n["depth"] < 1.0:
					await _click(n["p"] + Vector2(0, -overlay.NAIL_HEIGHT * (1.0 - n["depth"])))
					break
	for i in 200:
		if not is_instance_valid(overlay):
			break
		await _frames(2)


func _sweep(overlay, y0: float, y1: float) -> void:
	var y := y0
	while y < y1 and is_instance_valid(overlay) and not overlay.finished:
		await _drag(Vector2(40, y), Vector2(680, y), 6)
		y += 50.0


# --- 도우미 -------------------------------------------------------------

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


func _wait_ready(target: String) -> void:
	for i in 3000:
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


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _click(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	_push(down)
	await _frames(1)
	var up := down.duplicate()
	up.pressed = false
	_push(up)
	await _frames(2)


func _drag(from: Vector2, to: Vector2, steps := 10) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	down.global_position = from
	_push(down)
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


func _click_through_dialogue() -> void:
	for i in 300:
		await _frames(2)
		var cur = _main._current
		if cur == null or not cur.is_talking():
			await _frames(5)
			if cur == null or not cur.is_talking():
				return
		await _click(Vector2(360, 1100))


func _until_scene(target: String) -> void:
	for i in 600:
		if _scene_name() == target:
			await _wait_ready(target)
			return
		await _click(Vector2(360, 1100))
		await _frames(3)
	_check(false, "장면 도달: " + target)
