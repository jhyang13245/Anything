extends "res://scripts/scenes/base_scene.gd"
## 1장 머지 홈: 위에는 고쳐지는 집, 가운데는 할 일 카드, 아래는 머지 보드.
## 헛간·우물·텃밭을 눌러 재료를 꺼내고, 같은 재료 둘을 겹쳐 합치고, 할 일을 완료해 집을 고친다.

const Data = preload("res://data/merge_data.gd")
const Icons = preload("res://scripts/art/icons.gd")
const RubGame = preload("res://scripts/minigames/rub_game.gd")
const HammerGame = preload("res://scripts/minigames/hammer_game.gd")

const COLS := 7
const ROWS := 7
const CELL := 92.0
const BOARD_POS := Vector2(38, 616)
const HOUSE := Rect2(0, 96, 720, 360)
const CARD_Y := 466.0
const CARD_H := 132.0
const DRAG_THRESHOLD := 14.0

var _board: Dictionary = {}       # Vector2i -> {"t": "item"/"gen", "chain", "tier", "kind"}
var _anim: Dictionary = {}        # Vector2i -> {"pop": 0~1, "fly": 0~1, "from": Vector2, "wiggle": 0~1}
var _flyers: Array = []           # 날아가는 아이콘 {"from", "to", "t", "dur", "draw": Callable}
var _state: Dictionary = {}
var _cards: Array = []            # 화면에 보이는 할 일 [{"task": Dictionary, "rect": Rect2, "ready": bool}]

var _press_cell := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_pos := Vector2.ZERO
var _selected := Vector2i(-1, -1)
var _busy := false
var _idle := 0.0
var _toast := ""
var _toast_t := 0.0
var _house_flash: Dictionary = {}
var _level_flash := 0.0
var _hud_xp_shown := 0.0
var _coins_shown := 0.0


func _ready() -> void:
	_load_state()
	set_rain(0.0)
	_refresh_cards()
	if not _state.get("intro_seen", false):
		_busy = true
		await say(Story.MERGE_INTRO)
		_state["intro_seen"] = true
		_save_state()
		_busy = false


# --- 저장 ---------------------------------------------------------------

func _load_state() -> void:
	_state = GameState.data.get("merge", {})
	if _state.is_empty() or not _state.has("board"):
		_state = {"board": [], "charges": {}, "recharge": 0.0, "done": [], "coins": 0, "xp": 0, "spawns": 0, "merges": 0, "flags": {}}
		for e in Data.START_BOARD:
			_state["board"].append(e)
		for kind in ["shed", "well"]:
			_state["charges"][kind] = Data.GENERATORS[kind]["max"]
	_board.clear()
	for e in _state["board"]:
		var cell := Vector2i(int(e[0]), int(e[1]))
		if e[2] == "gen":
			_board[cell] = {"t": "gen", "kind": e[3]}
		else:
			_board[cell] = {"t": "item", "chain": e[3], "tier": int(e[4])}
	_hud_xp_shown = float(_state["xp"])
	_coins_shown = float(_state["coins"])


func _save_state() -> void:
	var arr: Array = []
	for cell in _board.keys():
		var b: Dictionary = _board[cell]
		if b["t"] == "gen":
			arr.append([cell.x, cell.y, "gen", b["kind"], 0])
		else:
			arr.append([cell.x, cell.y, "item", b["chain"], b["tier"]])
	_state["board"] = arr
	GameState.data["merge"] = _state
	GameState.save_game()


# --- 좌표 ---------------------------------------------------------------

func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(BOARD_POS + Vector2(cell.x * CELL, cell.y * CELL), Vector2(CELL, CELL))


func _cell_center(cell: Vector2i) -> Vector2:
	return _cell_rect(cell).get_center()


func _cell_at(p: Vector2) -> Vector2i:
	var local := (p - BOARD_POS) / CELL
	var cell := Vector2i(int(floor(local.x)), int(floor(local.y)))
	if cell.x < 0 or cell.y < 0 or cell.x >= COLS or cell.y >= ROWS:
		return Vector2i(-1, -1)
	return cell


func _valid(cell: Vector2i) -> bool:
	return cell.x >= 0


# --- 매 프레임 ----------------------------------------------------------

func _tick(delta: float) -> void:
	_idle += delta
	_toast_t = maxf(0.0, _toast_t - delta)
	_level_flash = maxf(0.0, _level_flash - delta)
	_hud_xp_shown = lerpf(_hud_xp_shown, float(_state["xp"]), minf(1.0, delta * 6.0))
	_coins_shown = lerpf(_coins_shown, float(_state["coins"]), minf(1.0, delta * 6.0))
	for k in _house_flash.keys():
		_house_flash[k] = maxf(0.0, _house_flash[k] - delta * 0.7)
	for cell in _anim.keys():
		var a: Dictionary = _anim[cell]
		a["pop"] = maxf(0.0, a.get("pop", 0.0) - delta * 3.5)
		a["fly"] = maxf(0.0, a.get("fly", 0.0) - delta * 3.2)
		a["wiggle"] = maxf(0.0, a.get("wiggle", 0.0) - delta * 0.8)
	var alive: Array = []
	for f in _flyers:
		f["t"] += delta / f["dur"]
		if f["t"] < 1.0:
			alive.append(f)
		elif f.has("on_done"):
			f["on_done"].call()
	_flyers = alive
	# 생산 건물 충전
	_state["recharge"] = float(_state.get("recharge", 0.0)) + delta
	if _state["recharge"] >= Data.RECHARGE_SECONDS:
		_state["recharge"] = 0.0
		for kind in _state["charges"].keys():
			_state["charges"][kind] = mini(int(_state["charges"][kind]) + 1, Data.GENERATORS[kind]["max"])
	# 오래 멈춰 있으면 합칠 수 있는 짝을 흔들어 알려준다
	if _idle > 6.0 and not _busy:
		_idle = 0.0
		var pair := _find_merge_pair()
		if not pair.is_empty():
			for cell in pair:
				_anim_of(cell)["wiggle"] = 1.0


func _anim_of(cell: Vector2i) -> Dictionary:
	if not _anim.has(cell):
		_anim[cell] = {"pop": 0.0, "fly": 0.0, "wiggle": 0.0, "from": Vector2.ZERO}
	return _anim[cell]


func _find_merge_pair() -> Array:
	var seen: Dictionary = {}
	for cell in _board.keys():
		var b: Dictionary = _board[cell]
		if b["t"] != "item" or b["tier"] >= Data.max_tier(b["chain"]):
			continue
		var key: String = "%s:%d" % [b["chain"], b["tier"]]
		if seen.has(key):
			return [seen[key], cell]
		seen[key] = cell
	return []


func toast(text: String) -> void:
	_toast = text
	_toast_t = 2.2


# --- 입력 ---------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _busy or is_talking():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_idle = 0.0
		if event.pressed:
			for card in _cards:
				if card["rect"].has_point(event.position):
					_on_card(card)
					return
			_press_cell = _cell_at(event.position)
			_press_pos = event.position
			_dragging = false
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and _valid(_press_cell):
		if not _dragging and event.position.distance_to(_press_pos) > DRAG_THRESHOLD and _board.has(_press_cell):
			_dragging = true
			_selected = Vector2i(-1, -1)
			sfx("tap", 0.8, -8.0)
		if _dragging:
			_drag_pos = event.position


func _release(pos: Vector2) -> void:
	var from := _press_cell
	_press_cell = Vector2i(-1, -1)
	if not _valid(from) or not _board.has(from):
		_selected = Vector2i(-1, -1)
		return
	if not _dragging:
		_tap(from)
		return
	_dragging = false
	var to := _cell_at(pos)
	if not _valid(to) or to == from:
		_anim_of(from)["pop"] = 0.4
		return
	if not _board.has(to):
		_board[to] = _board[from]
		_board.erase(from)
		_anim_of(to)["pop"] = 0.5
		sfx("tap", 1.0, -6.0)
	elif _can_merge(from, to):
		_merge(from, to)
	else:
		var tmp: Dictionary = _board[to]
		_board[to] = _board[from]
		_board[from] = tmp
		_anim_of(to)["pop"] = 0.5
		_anim_of(from)["pop"] = 0.5
		sfx("whoosh", 1.2, -8.0)
	_save_state()


func _can_merge(a: Vector2i, b: Vector2i) -> bool:
	var x: Dictionary = _board[a]
	var y: Dictionary = _board[b]
	return x["t"] == "item" and y["t"] == "item" and x["chain"] == y["chain"] and x["tier"] == y["tier"] and x["tier"] < Data.max_tier(x["chain"])


func _merge(from: Vector2i, to: Vector2i) -> void:
	var item: Dictionary = _board[to]
	var new_tier: int = item["tier"] + 1
	_board.erase(from)
	_board[to] = {"t": "item", "chain": item["chain"], "tier": new_tier}
	_anim_of(to)["pop"] = 1.0
	var c := _cell_center(to)
	emit_particles(c, 1, "ring", Color(1, 0.92, 0.6, 0.9), 0.0, 0.45)
	emit_particles(c, 6 + new_tier * 2, "spark", Color(1, 0.86, 0.45), 180.0 + new_tier * 30.0, 0.6)
	sfx("pop", 0.9 + new_tier * 0.14)
	_state["merges"] = int(_state.get("merges", 0)) + 1
	_add_xp(1 + new_tier)
	if new_tier == Data.max_tier(item["chain"]):
		toast("최고 단계: %s!" % Data.item_name(item["chain"], new_tier))
	_refresh_cards()


func _tap(cell: Vector2i) -> void:
	var b: Dictionary = _board[cell]
	if b["t"] == "gen":
		_spawn_from(cell)
		_selected = Vector2i(-1, -1)
	else:
		_selected = cell if _selected != cell else Vector2i(-1, -1)
		_anim_of(cell)["pop"] = 0.35
		sfx("tap", 1.2, -10.0)


func _spawn_from(gen_cell: Vector2i) -> void:
	var kind: String = _board[gen_cell]["kind"]
	var charges := int(_state["charges"].get(kind, 0))
	if charges <= 0:
		toast("%s이(가) 쉬는 중이에요. 잠깐만요" % Data.GENERATORS[kind]["name"])
		_anim_of(gen_cell)["wiggle"] = 0.6
		sfx("bump")
		return
	var target := _nearest_empty(gen_cell)
	if not _valid(target):
		toast("보드가 꽉 찼어요! 같은 재료를 합쳐보세요")
		_anim_of(gen_cell)["wiggle"] = 0.6
		sfx("bump")
		return
	_state["charges"][kind] = charges - 1
	var drop := _roll_drop(kind)
	_board[target] = {"t": "item", "chain": drop[0], "tier": drop[1]}
	var a := _anim_of(target)
	a["fly"] = 1.0
	a["from"] = _cell_center(gen_cell)
	_anim_of(gen_cell)["pop"] = 0.6
	sfx("pop", 1.5, -6.0)
	_state["spawns"] = int(_state.get("spawns", 0)) + 1
	_save_state()
	_refresh_cards()


func _roll_drop(kind: String) -> Array:
	var r := randf()
	var acc := 0.0
	for d in Data.GENERATORS[kind]["drops"]:
		acc += d[2]
		if r <= acc:
			return [d[0], d[1]]
	var last: Array = Data.GENERATORS[kind]["drops"][0]
	return [last[0], last[1]]


func _nearest_empty(from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if _board.has(c):
				continue
			var d := Vector2(c - from).length()
			if d < best_d:
				best_d = d
				best = c
	return best


# --- 경험치와 엽전 ------------------------------------------------------

func _add_xp(amount: int) -> void:
	var before := Data.level_for_xp(int(_state["xp"]))
	_state["xp"] = int(_state["xp"]) + amount
	var after := Data.level_for_xp(int(_state["xp"]))
	if after > before:
		_level_flash = 2.0
		sfx("level")
		toast("레벨 %d! 생산 건물이 가득 찼어요" % after)
		for kind in _state["charges"].keys():
			_state["charges"][kind] = Data.GENERATORS[kind]["max"]
		emit_particles(Vector2(80, 48), 14, "spark", Color(1, 0.85, 0.4), 260.0, 1.0)


# --- 할 일 --------------------------------------------------------------

func _active_tasks() -> Array:
	var list: Array = []
	for t in Data.TASKS:
		if not _state["done"].has(t["id"]):
			list.append(t)
		if list.size() >= 2:
			break
	return list


func _count(chain: String, tier: int) -> int:
	var n := 0
	for cell in _board.keys():
		var b: Dictionary = _board[cell]
		if b["t"] == "item" and b["chain"] == chain and b["tier"] == tier:
			n += 1
	return n


func _task_ready(task: Dictionary) -> bool:
	for need in task["needs"]:
		if _count(need[0], need[1]) < need[2]:
			return false
	return true


func _refresh_cards() -> void:
	_cards.clear()
	var tasks := _active_tasks()
	for i in tasks.size():
		var rect := Rect2(20 + i * 350, CARD_Y, 330, CARD_H)
		_cards.append({"task": tasks[i], "rect": rect, "ready": _task_ready(tasks[i])})


func _needed_by_cards(chain: String, tier: int) -> bool:
	for card in _cards:
		for need in card["task"]["needs"]:
			if need[0] == chain and need[1] == tier:
				return true
	return false


func _on_card(card: Dictionary) -> void:
	var task: Dictionary = card["task"]
	if not _task_ready(task):
		var missing: Array = []
		for need in task["needs"]:
			var have := _count(need[0], need[1])
			if have < need[2]:
				missing.append("%s %d개" % [Data.item_name(need[0], need[1]), need[2] - have])
		toast("필요: " + ", ".join(missing))
		sfx("bump", 1.3, -6.0)
		return
	_complete_task(task, card["rect"])


func _complete_task(task: Dictionary, card_rect: Rect2) -> void:
	_busy = true
	_selected = Vector2i(-1, -1)
	# 재료가 카드로 날아간다
	for need in task["needs"]:
		var left: int = need[2]
		for cell in _board.keys():
			if left <= 0:
				break
			var b: Dictionary = _board[cell]
			if b["t"] == "item" and b["chain"] == need[0] and b["tier"] == need[1]:
				_board.erase(cell)
				var chain: String = need[0]
				var tier: int = need[1]
				_flyers.append({"from": _cell_center(cell), "to": card_rect.get_center(), "t": 0.0, "dur": 0.45,
					"draw": func(p: Vector2, k: float): Icons.draw_item(self, chain, tier, p, 0.9 - 0.4 * k)})
				left -= 1
	sfx("whoosh")
	_save_state()
	await get_tree().create_timer(0.5).timeout
	sfx("chime")
	# 직접 고치기
	if task["game"] != "":
		await _play_minigame(task["game"])
	# 집이 바뀐다
	_state["flags"][task["flag"]] = true
	_house_flash[task["flag"]] = 1.0
	_state["done"].append(task["id"])
	emit_particles(Vector2(360, 300), 18, "spark", Color(1, 0.9, 0.55), 260.0, 1.0)
	# 보상
	for i in 6:
		var from := card_rect.get_center() + Vector2(randf_range(-40, 40), randf_range(-20, 20))
		_flyers.append({"from": from, "to": Vector2(640, 48), "t": -i * 0.06, "dur": 0.6,
			"draw": func(p: Vector2, _k: float): _draw_coin(p, 14.0),
			"on_done": func(): sfx("coin", 1.0 + randf() * 0.2, -8.0)})
	_state["coins"] = int(_state["coins"]) + int(task["coins"])
	_add_xp(int(task["xp"]))
	if task.has("unlock"):
		_unlock_generator(task["unlock"])
	_save_state()
	_refresh_cards()
	await get_tree().create_timer(0.9).timeout
	await say(_story(task["story"]))
	if task["id"] == "meju":
		await _chapter_end()
		return
	_refresh_cards()
	_busy = false


func _story(const_name: String) -> Array:
	var consts: Dictionary = (Story as Script).get_script_constant_map()
	return consts.get(const_name, [])


func _play_minigame(game: String) -> void:
	var view
	match game:
		"hammer":
			view = HammerGame.new()
			view.setup("gate" if not _state["flags"].get("gate", false) else "maru")
		_:
			view = RubGame.new()
			view.setup(game)
	add_child(view)
	await view.done


func _unlock_generator(kind: String) -> void:
	var target := _nearest_empty(Vector2i(3, 6))
	if not _valid(target):
		# 보드가 꽉 찼으면 가장 낮은 단계 아이템 자리를 쓴다
		for cell in _board.keys():
			if _board[cell]["t"] == "item":
				target = cell
				break
	_board[target] = {"t": "gen", "kind": kind}
	_state["charges"][kind] = Data.GENERATORS[kind]["max"]
	_anim_of(target)["pop"] = 1.0
	emit_particles(_cell_center(target), 14, "spark", Color(0.7, 1, 0.6), 220.0, 0.9)


func _chapter_end() -> void:
	await show_paper(Story.LETTER_2_TITLE, Story.LETTER_2)
	GameState.add_letter("2")
	await say(Story.CH1_END)
	go("slice_end")


# --- 그리기 -------------------------------------------------------------

func _draw() -> void:
	_draw_house()
	_draw_hud()
	_draw_cards()
	_draw_board()
	for f in _flyers:
		var k := clampf(f["t"], 0.0, 1.0)
		if f["t"] < 0.0:
			continue
		var e := k * k * (3.0 - 2.0 * k)
		var p: Vector2 = f["from"].lerp(f["to"], e) + Vector2(0, -sin(k * PI) * 60.0)
		f["draw"].call(p, k)
	draw_particles()
	_draw_tutorial()
	if _toast_t > 0.0:
		var a := minf(1.0, _toast_t * 3.0)
		var font := Art.FONT_UI_BOLD
		var w := font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 60
		var r := Rect2(360 - w / 2.0, 560, w, 50)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.13, 0.08, 0.88 * a)
		sb.set_corner_radius_all(25)
		draw_style_box(sb, r)
		draw_string(font, r.position + Vector2(0, 34), _toast, HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(1, 0.97, 0.9, a))


func _flag(name: String) -> bool:
	return _state["flags"].get(name, false)


func _draw_house() -> void:
	var r := HOUSE
	Art.sky(self, Rect2(0, 0, 720, r.end.y), [Color("bcdbe6"), Color("e3ecdf"), Color("f1ead6")])
	Art.mountains(self, 720, 230, 70, Color("a9c1a3"), 2.5)
	# 지붕과 벽
	Art.roof_eave(self, 60, 660, 170, 90)
	Art.hanok_wall(self, Rect2(110, 170, 500, 130))
	# 툇마루
	var maru := Rect2(90, 298, 540, 30)
	if _flag("maru"):
		Art.maru(self, maru)
	else:
		Art.gradient_rect(self, maru, Color("8a6a4e"), Color("6e5440"))
		for i in 5:
			draw_rect(Rect2(maru.position.x + 40 + i * 105, maru.position.y + 6, 36, 18), Color(0.15, 0.1, 0.06))
		draw_line(maru.position + Vector2(300, 4), maru.position + Vector2(360, 22), Color("5a4232"), 6.0)
	if _flag("maru_clean") or _flag("maru"):
		draw_rect(Rect2(maru.position, Vector2(maru.size.x, 6)), Color(1, 1, 1, 0.18))
	# 메주
	if _flag("meju"):
		for i in 4:
			var p := Vector2(200 + i * 90, 210)
			draw_line(p + Vector2(0, -36), p, Color("d8c79a"), 3.0)
			Icons.draw_item(self, "bean", 3, p + Vector2(0, 18), 0.6)
	# 마당
	Art.gradient_rect(self, Rect2(0, 328, 720, r.end.y - 328), Color("c9b08a"), Color("b39874"))
	# 장독대
	Art.platform(self, Rect2(450, 360, 250, 90))
	var dusty := 0.0 if _flag("jars") else 0.6
	Art.jar(self, Vector2(500, 420), 30, true, Color(1, 1, 1), dusty)
	Art.jar(self, Vector2(575, 425), 38, true, Color(1, 1, 1), dusty)
	Art.jar(self, Vector2(650, 420), 28, true, Color(1, 1, 1), dusty)
	# 가마솥
	var pot := Vector2(250, 410)
	draw_rect(Rect2(pot.x - 50, pot.y, 100, 34), Art.STONE_DARK)
	draw_colored_polygon(Art.ellipse(pot + Vector2(0, -6), 44, 26), Color("2c2c30"))
	draw_colored_polygon(Art.ellipse(pot + Vector2(0, -24), 50, 10), Color("3e3e44"))
	if not _flag("pot"):
		for i in 5:
			draw_circle(pot + Vector2(-30 + i * 15, -6 + (i % 2) * 8), 8, Color("a4583a", 0.8))
	else:
		draw_colored_polygon(Art.ellipse(pot + Vector2(-18, -14), 12, 4), Color(1, 1, 1, 0.3))
	# 대문
	var gate_tilt := 0.0 if _flag("gate") else 0.22
	var g := Vector2(60, 450)
	draw_line(g, g + Vector2(sin(gate_tilt) * 120, -120), Art.WOOD_DARK, 10.0)
	draw_line(g + Vector2(90, 0), g + Vector2(90 + sin(gate_tilt) * 120, -120), Art.WOOD_DARK, 10.0)
	draw_line(g + Vector2(sin(gate_tilt) * 90, -90), g + Vector2(90 + sin(gate_tilt) * 90, -90), Art.WOOD, 8.0)
	draw_line(g + Vector2(sin(gate_tilt) * 40, -40), g + Vector2(90 + sin(gate_tilt) * 40, -40), Art.WOOD, 8.0)
	# 잡초
	if not _flag("weeds"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 90:
			var p := Vector2(rng.randf_range(0, 720), rng.randf_range(340, r.end.y + 4))
			if p.x > 450 and p.y < 450:
				continue
			var sway := sin(time * 1.5 + i) * 3.0
			draw_line(p, p + Vector2(-4 + sway, -26), Color("9c8e55"), 3.0)
			draw_line(p, p + Vector2(5 + sway, -20), Color("857c48"), 3.0)
	# 고양이
	_draw_cat(Vector2(560, 298), 0.55)
	# 방금 고친 곳 반짝임
	for k in _house_flash.keys():
		var a: float = _house_flash[k]
		if a > 0.0:
			draw_rect(Rect2(0, r.position.y, 720, r.size.y), Color(1, 0.95, 0.75, a * 0.25))
	draw_line(Vector2(0, r.end.y), Vector2(720, r.end.y), Color(0.3, 0.2, 0.12, 0.3), 3.0)


func _draw_cat(p: Vector2, s: float) -> void:
	var body := Color("e0a25a")
	draw_colored_polygon(Art.ellipse(p + Vector2(0, -22) * s, 38 * s, 24 * s), body)
	draw_circle(p + Vector2(-30, -48) * s, 20 * s, body)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-46, -58) * s, p + Vector2(-40, -80) * s, p + Vector2(-30, -64) * s]), body)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-26, -64) * s, p + Vector2(-16, -80) * s, p + Vector2(-12, -58) * s]), body)
	draw_line(p + Vector2(34, -16) * s, p + Vector2(58, -40 + sin(time * 2.0) * 8.0) * s, body, 9.0 * s, true)
	var blink := 1.0 if fmod(time, 4.0) > 0.15 else 0.2
	draw_colored_polygon(Art.ellipse(p + Vector2(-38, -50) * s, 3.5 * s, 4.5 * s * blink), Art.INK)
	draw_colored_polygon(Art.ellipse(p + Vector2(-24, -50) * s, 3.5 * s, 4.5 * s * blink), Art.INK)


func _draw_coin(p: Vector2, r: float) -> void:
	draw_circle(p, r, Color("d9a63a"))
	draw_circle(p, r * 0.82, Color("f0c45a"))
	draw_rect(Rect2(p - Vector2(r, r) * 0.3, Vector2(r, r) * 0.6), Color("b9822a"))


func _draw_hud() -> void:
	var bar := Rect2(16, 14, 688, 70)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.94)
	sb.set_corner_radius_all(35)
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, bar)
	# 레벨 배지
	var xp := int(round(_hud_xp_shown))
	var lv := Data.level_for_xp(int(_state["xp"]))
	var badge := Vector2(56, 49)
	var pulse := 1.0 + 0.15 * sin(_level_flash * 12.0) * minf(1.0, _level_flash)
	draw_circle(badge, 28 * pulse, Art.PERSIMMON_DARK)
	draw_circle(badge, 24 * pulse, Art.PERSIMMON)
	draw_string(Art.FONT_UI_BOLD, badge + Vector2(-24, 10), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 48, 28, Color("fff8ec"))
	# 경험치 막대
	var lo: int = Data.LEVEL_XP[mini(lv - 1, Data.LEVEL_XP.size() - 1)]
	var hi: int = Data.LEVEL_XP[mini(lv, Data.LEVEL_XP.size() - 1)]
	var ratio := 1.0 if hi <= lo else clampf(float(xp - lo) / float(hi - lo), 0.0, 1.0)
	var xb := Rect2(96, 36, 300, 26)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0, 0, 0, 0.1)
	bsb.set_corner_radius_all(13)
	draw_style_box(bsb, xb)
	if ratio > 0.0:
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color("8fbf5a")
		fsb.set_corner_radius_all(13)
		draw_style_box(fsb, Rect2(xb.position, Vector2(maxf(26.0, xb.size.x * ratio), xb.size.y)))
	draw_string(Art.FONT_UI_BOLD, xb.position + Vector2(0, 20), "%d / %d" % [xp, hi], HORIZONTAL_ALIGNMENT_CENTER, xb.size.x, 18, Art.INK)
	# 엽전
	_draw_coin(Vector2(560, 49), 18.0)
	draw_string(Art.FONT_UI_BOLD, Vector2(588, 60), str(int(round(_coins_shown))), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Art.INK)


func _draw_cards() -> void:
	for card in _cards:
		var task: Dictionary = card["task"]
		var r: Rect2 = card["rect"]
		var is_ready := _task_ready(task)
		var lift := 0.0
		if is_ready:
			lift = absf(sin(time * 3.0)) * 4.0
		r.position.y -= lift
		var sb := StyleBoxFlat.new()
		sb.bg_color = Art.PAPER if not is_ready else Color("fff6e2")
		sb.set_corner_radius_all(20)
		sb.border_color = Art.PERSIMMON if is_ready else Color(0.55, 0.42, 0.28, 0.3)
		sb.set_border_width_all(4 if is_ready else 2)
		sb.shadow_color = Color(0, 0, 0, 0.2)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 5)
		draw_style_box(sb, r)
		draw_string(Art.FONT_UI_BOLD, r.position + Vector2(20, 38), task["title"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 25, Art.INK)
		var x := r.position.x + 22
		for need in task["needs"]:
			var have := mini(_count(need[0], need[1]), need[2])
			var ic := Vector2(x + 30, r.position.y + 88)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0, 0, 0, 0.05)
			bg.set_corner_radius_all(12)
			draw_style_box(bg, Rect2(ic - Vector2(30, 30), Vector2(60, 60)))
			Icons.draw_item(self, need[0], need[1], ic, 0.85)
			var ok: bool = have >= need[2]
			draw_string(Art.FONT_UI_BOLD, ic + Vector2(34, 10), "%d/%d" % [have, need[2]], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("4f8a3a") if ok else Art.INK_SOFT)
			x += 120
		if is_ready:
			var btn := Rect2(r.end.x - 96, r.position.y + 60, 80, 52)
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Art.PERSIMMON
			bsb.set_corner_radius_all(26)
			bsb.border_color = Art.PERSIMMON_DARK
			bsb.border_width_bottom = 5
			draw_style_box(bsb, btn)
			draw_string(Art.FONT_UI_BOLD, btn.position + Vector2(0, 34), "완료", HORIZONTAL_ALIGNMENT_CENTER, btn.size.x, 24, Color("fff8ec"))


func _draw_board() -> void:
	var board_rect := Rect2(BOARD_POS - Vector2(12, 12), Vector2(COLS * CELL + 24, ROWS * CELL + 24))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("d9c7a5")
	sb.set_corner_radius_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	draw_style_box(sb, board_rect)
	var tile := StyleBoxFlat.new()
	tile.set_corner_radius_all(14)
	for y in ROWS:
		for x in COLS:
			var cell := Vector2i(x, y)
			var rr := _cell_rect(cell).grow(-4)
			tile.bg_color = Color("efe4cd") if (x + y) % 2 == 0 else Color("e8dcc2")
			if _dragging and _cell_at(_drag_pos) == cell and _valid(_press_cell) and _board.has(cell) and _press_cell != cell and _can_merge(_press_cell, cell):
				tile.bg_color = Color("ffe2a8")
			draw_style_box(tile, rr)
	# 아이템
	for cell in _board.keys():
		if _dragging and cell == _press_cell:
			continue
		_draw_cell_content(cell, _cell_center(cell))
	# 선택 표시와 설명
	if _valid(_selected) and _board.has(_selected):
		var rr := _cell_rect(_selected).grow(-2)
		draw_rect(rr, Art.PERSIMMON, false, 4.0)
		var b: Dictionary = _board[_selected]
		if b["t"] == "item":
			var text: String = Data.item_name(b["chain"], b["tier"])
			if b["tier"] < Data.max_tier(b["chain"]):
				text += "  →  둘을 합치면 " + Data.item_name(b["chain"], b["tier"] + 1)
			else:
				text += "  (최고 단계)"
			var w := Art.FONT_UI_BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40
			var tip := Rect2(clampf(rr.get_center().x - w / 2.0, 10, 710 - w), rr.position.y - 52, w, 44)
			var tsb := StyleBoxFlat.new()
			tsb.bg_color = Color(0.2, 0.13, 0.08, 0.9)
			tsb.set_corner_radius_all(22)
			draw_style_box(tsb, tip)
			draw_string(Art.FONT_UI_BOLD, tip.position + Vector2(0, 30), text, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(1, 0.97, 0.9))
	# 끌고 있는 아이템
	if _dragging and _board.has(_press_cell):
		draw_circle(_drag_pos + Vector2(4, 30), 30, Color(0, 0, 0, 0.15))
		_draw_cell_content(_press_cell, _drag_pos + Vector2(0, -10), 1.2)


func _draw_cell_content(cell: Vector2i, center: Vector2, extra_scale := 1.0) -> void:
	var b: Dictionary = _board[cell]
	var a := _anim_of(cell)
	var pos := center
	if a["fly"] > 0.0:
		var k: float = 1.0 - a["fly"]
		pos = a["from"].lerp(center, k) + Vector2(0, -sin(k * PI) * 70.0)
	var sc := (1.0 + 0.35 * sin(a["pop"] * PI)) * extra_scale
	if a["wiggle"] > 0.0:
		pos.x += sin(time * 40.0) * 5.0 * a["wiggle"]
	if b["t"] == "gen":
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("f6d9a2")
		bg.set_corner_radius_all(16)
		bg.border_color = Art.PERSIMMON
		bg.set_border_width_all(3)
		draw_style_box(bg, Rect2(pos - Vector2(42, 42) * sc, Vector2(84, 84) * sc))
		Icons.draw_generator(self, b["kind"], pos + Vector2(0, 4), 0.95 * sc)
		var ch := int(_state["charges"].get(b["kind"], 0))
		var mx: int = Data.GENERATORS[b["kind"]]["max"]
		var badge := pos + Vector2(28, -30) * sc
		draw_circle(badge, 15, Art.PERSIMMON_DARK if ch > 0 else Color("8a8070"))
		draw_string(Art.FONT_UI_BOLD, badge + Vector2(-15, 7), str(ch), HORIZONTAL_ALIGNMENT_CENTER, 30, 18, Color("fff8ec"))
		if ch < mx:
			var k := float(_state.get("recharge", 0.0)) / Data.RECHARGE_SECONDS
			draw_arc(pos, 44 * sc, -PI / 2, -PI / 2 + TAU * k, 32, Color(Art.PERSIMMON, 0.6), 3.0, true)
	else:
		Icons.draw_item(self, b["chain"], b["tier"], pos + Vector2(0, -4), 1.18 * sc)
		# 단계 점
		var tiers := Data.max_tier(b["chain"]) + 1
		for i in tiers:
			var dp := pos + Vector2(-((tiers - 1) * 9) / 2.0 + i * 9, 38)
			draw_circle(dp, 3.2, Art.PERSIMMON_DARK if i <= b["tier"] else Color(0, 0, 0, 0.15))
		if _needed_by_cards(b["chain"], b["tier"]):
			var ck := pos + Vector2(30, -30)
			draw_circle(ck, 12, Color("5f9a45"))
			draw_polyline(PackedVector2Array([ck + Vector2(-6, 0), ck + Vector2(-2, 5), ck + Vector2(6, -5)]), Color.WHITE, 3.0, true)


## 처음 하는 사람을 위한 손가락 안내
func _draw_tutorial() -> void:
	if _busy or is_talking():
		return
	var text := ""
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var spawns := int(_state.get("spawns", 0))
	var merges := int(_state.get("merges", 0))
	if _state["done"].is_empty():
		if spawns < 2 and merges == 0:
			for cell in _board.keys():
				if _board[cell]["t"] == "gen" and _board[cell]["kind"] == "shed":
					from = _cell_center(cell)
			to = from
			text = "헛간을 눌러 재료를 꺼내세요"
		elif merges == 0:
			var pair := _find_merge_pair()
			if not pair.is_empty():
				from = _cell_center(pair[0])
				to = _cell_center(pair[1])
				text = "같은 재료를 끌어다 겹치면 합쳐져요"
		elif not _cards.is_empty() and _task_ready(_cards[0]["task"]):
			from = _cards[0]["rect"].end - Vector2(56, 40)
			to = from
			text = "재료가 모였어요! 완료를 누르세요"
	if text == "":
		return
	var k := fmod(time * 0.8, 1.0)
	var hand := from.lerp(to, smoothstep(0.1, 0.8, k)) if from != to else from + Vector2(0, sin(time * 6.0) * 8.0)
	# 손가락
	var hp := hand + Vector2(18, 26)
	draw_circle(hp, 20, Color(1, 1, 1, 0.9))
	draw_circle(hp, 16, Color("f4c9a0"))
	draw_line(hp + Vector2(-6, -8), hp + Vector2(-14, -34), Color("f4c9a0"), 12.0, true)
	draw_arc(hand, 30 + sin(time * 6.0) * 6.0, 0, TAU, 32, Color(1, 1, 1, 0.8), 4.0, true)
	# 말풍선
	var font := Art.FONT_UI_BOLD
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44
	var r := Rect2(clampf(hand.x - w / 2.0, 10, 710 - w), clampf(hand.y - 110, 470, 1200), w, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.95)
	sb.set_corner_radius_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 8
	draw_style_box(sb, r)
	draw_string(font, r.position + Vector2(0, 35), text, HORIZONTAL_ALIGNMENT_CENTER, w, 24, Art.INK)
