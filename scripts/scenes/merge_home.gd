extends "res://scripts/scenes/base_scene.gd"
## 1장 머지 홈: 위에는 고쳐지는 집, 가운데는 할 일·주민 부탁 카드, 아래는 머지 보드.
## 생산 건물을 눌러 재료를 꺼내고, 같은 재료 둘을 겹쳐 합치고, 할 일을 끝내 집을 고친다.
## 보드 위쪽은 잡초와 깨진 기와로 덮여 있다. 바로 옆에서 합치면 걷히고 숨은 것이 나온다.

const Data = preload("res://data/merge_data.gd")
const Icons = preload("res://scripts/art/icons.gd")
const Portraits = preload("res://scripts/art/portraits.gd")
const HouseView = preload("res://scripts/art/house_view.gd")
const RubGame = preload("res://scripts/minigames/rub_game.gd")
const HammerGame = preload("res://scripts/minigames/hammer_game.gd")
const SweepGame = preload("res://scripts/minigames/sweep_game.gd")
const PlankGame = preload("res://scripts/minigames/plank_game.gd")
const HouseReveal = preload("res://scripts/ui/house_reveal.gd")
const ShopView = preload("res://scripts/ui/shop_view.gd")
const MemoryBook = preload("res://scripts/ui/memory_book.gd")

const COLS := 7
const ROWS := 7
const CELL := 92.0
const BOARD_POS := Vector2(38, 616)
const CARD_Y := 464.0
const CARD_H := 136.0
const DRAG_THRESHOLD := 14.0
const BTN_BOOK := Vector2(452, 49)
const BTN_SHOP := Vector2(516, 49)

var _board: Dictionary = {}       # Vector2i -> {"t": "item"/"gen"/"chest", ...}
var _covers: Dictionary = {}      # Vector2i -> {"hp": 1~2, "hide": ""}
var _anim: Dictionary = {}
var _flyers: Array = []
var _floaters: Array = []         # 떠오르는 글씨 {"p", "text", "t", "c"}
var _state: Dictionary = {}
var _cards: Array = []

var _press_cell := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_pos := Vector2.ZERO
var _selected := Vector2i(-1, -1)
var _busy := false
var _idle := 0.0
var _toast := ""
var _toast_t := 0.0
var _level_flash := 0.0
var _xp_shown := 0.0
var _coins_shown := 0.0
var _combo := 0
var _last_merge := -10.0


func _ready() -> void:
	_load_state()
	set_rain(0.0)
	_refresh_cards()
	if not _state.get("intro_seen", false):
		_busy = true
		await say(Story.MERGE_INTRO)
		_state["intro_seen"] = true
		_state["last_gift_day"] = Time.get_date_string_from_system()
		_save_state()
		_busy = false
	elif _state.get("last_gift_day", "") != Time.get_date_string_from_system():
		_state["last_gift_day"] = Time.get_date_string_from_system()
		var cell := _nearest_empty(Vector2i(3, 4))
		if _valid(cell):
			_board[cell] = {"t": "chest"}
			_anim_of(cell)["pop"] = 1.0
			toast(Story.DAILY_GIFT)
			sfx("chime")
		_save_state()


# --- 저장 ---------------------------------------------------------------

func _load_state() -> void:
	_state = GameState.data.get("merge", {})
	if _state.is_empty() or not _state.has("board"):
		_state = {"board": [], "covers": [], "charges": {}, "gen_levels": {}, "recharge": 0.0, "done": [], "coins": 0, "xp": 0,
			"spawns": 0, "merges": 0, "reveals": 0, "chests_opened": 0, "flags": {}, "memories": [], "decor": {}, "decor_owned": {},
			"hearts": {}, "requests": [], "req_done": 0}
		for e in Data.START_BOARD:
			_state["board"].append(e)
		for e in Data.START_COVERS:
			_state["covers"].append(e)
		for kind in ["shed", "well"]:
			_state["charges"][kind] = Data.GENERATORS[kind]["max"]
	# 예전 저장 파일에 없는 항목은 기본값으로 채운다
	var defaults := {"covers": [], "gen_levels": {}, "reveals": 0, "chests_opened": 0, "memories": [], "decor": {}, "decor_owned": {},
		"hearts": {}, "requests": [], "req_done": 0, "flags": {}, "done": [], "spawns": 0, "merges": 0, "recharge": 0.0}
	for key in defaults.keys():
		if not _state.has(key):
			_state[key] = defaults[key]
	_board.clear()
	for e in _state["board"]:
		var cell := Vector2i(int(e[0]), int(e[1]))
		match str(e[2]):
			"gen":
				_board[cell] = {"t": "gen", "kind": e[3]}
			"chest":
				_board[cell] = {"t": "chest"}
			_:
				_board[cell] = {"t": "item", "chain": e[3], "tier": int(e[4])}
	_covers.clear()
	for e in _state.get("covers", []):
		_covers[Vector2i(int(e[0]), int(e[1]))] = {"hp": int(e[2]), "hide": str(e[3])}
	_xp_shown = float(_state["xp"])
	_coins_shown = float(_state["coins"])


func _save_state() -> void:
	var arr: Array = []
	for cell in _board.keys():
		var b: Dictionary = _board[cell]
		match b["t"]:
			"gen":
				arr.append([cell.x, cell.y, "gen", b["kind"], 0])
			"chest":
				arr.append([cell.x, cell.y, "chest", "", 0])
			_:
				arr.append([cell.x, cell.y, "item", b["chain"], b["tier"]])
	_state["board"] = arr
	var cov: Array = []
	for cell in _covers.keys():
		cov.append([cell.x, cell.y, _covers[cell]["hp"], _covers[cell]["hide"]])
	_state["covers"] = cov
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


func _free(cell: Vector2i) -> bool:
	return _valid(cell) and not _board.has(cell) and not _covers.has(cell)


# --- 매 프레임 ----------------------------------------------------------

func _tick(delta: float) -> void:
	_idle += delta
	_toast_t = maxf(0.0, _toast_t - delta)
	_level_flash = maxf(0.0, _level_flash - delta)
	_xp_shown = lerpf(_xp_shown, float(_state["xp"]), minf(1.0, delta * 6.0))
	_coins_shown = lerpf(_coins_shown, float(_state["coins"]), minf(1.0, delta * 6.0))
	for cell in _anim.keys():
		var a: Dictionary = _anim[cell]
		a["pop"] = maxf(0.0, a["pop"] - delta * 3.5)
		a["fly"] = maxf(0.0, a["fly"] - delta * 3.2)
		a["wiggle"] = maxf(0.0, a["wiggle"] - delta * 0.8)
		a["hit"] = maxf(0.0, a.get("hit", 0.0) - delta * 3.0)
	var alive: Array = []
	for f in _flyers:
		f["t"] += delta / f["dur"]
		if f["t"] < 1.0:
			alive.append(f)
		elif f.has("on_done"):
			f["on_done"].call()
	_flyers = alive
	var fl: Array = []
	for f in _floaters:
		f["t"] += delta
		if f["t"] < 1.1:
			fl.append(f)
	_floaters = fl
	# 다음 주민 부탁은 잠깐 뒤에 온다
	if float(_state.get("req_wait", 0.0)) > 0.0:
		_state["req_wait"] = float(_state["req_wait"]) - delta
		if _state["req_wait"] <= 0.0:
			_state["req_wait"] = 0.0
			var before: int = _state["requests"].size()
			_refresh_cards()
			if _state["requests"].size() > before:
				sfx("soft", 1.2, -6.0)
				toast("주민이 부탁하러 왔어요")
	# 생산 건물 충전
	_state["recharge"] = float(_state.get("recharge", 0.0)) + delta
	if _state["recharge"] >= Data.RECHARGE_SECONDS:
		_state["recharge"] = 0.0
		for kind in _state["charges"].keys():
			_state["charges"][kind] = mini(int(_state["charges"][kind]) + 1, _gen_max(kind))
	if _idle > 6.0 and not _busy:
		_idle = 0.0
		var pair := _find_merge_pair()
		for cell in pair:
			_anim_of(cell)["wiggle"] = 1.0


func _anim_of(cell: Vector2i) -> Dictionary:
	if not _anim.has(cell):
		_anim[cell] = {"pop": 0.0, "fly": 0.0, "wiggle": 0.0, "hit": 0.0, "from": Vector2.ZERO}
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
	_toast_t = 2.4


func floater(p: Vector2, text: String, color := Color("fff1c4")) -> void:
	_floaters.append({"p": p, "text": text, "t": 0.0, "c": color})


func _gen_level(kind: String) -> int:
	return int(_state.get("gen_levels", {}).get(kind, 0))


func _gen_max(kind: String) -> int:
	return int(Data.GENERATORS[kind]["max"]) + int(Data.GEN_UPGRADES[_gen_level(kind)]["bonus_max"])


# --- 입력 ---------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _busy or is_talking():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_idle = 0.0
		if event.pressed:
			if event.position.distance_to(BTN_BOOK) < 30:
				_open_book(-1)
				return
			if event.position.distance_to(BTN_SHOP) < 30:
				_open_shop()
				return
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
		if _valid(from) and _covers.has(from):
			_anim_of(from)["hit"] = 0.6
			toast("바로 옆에서 재료를 합치면 걷혀요")
			sfx("bump", 1.2, -8.0)
		_selected = Vector2i(-1, -1)
		return
	if not _dragging:
		_tap(from)
		return
	_dragging = false
	var to := _cell_at(pos)
	if not _valid(to) or to == from or _covers.has(to):
		_anim_of(from)["pop"] = 0.4
		if _valid(to) and _covers.has(to):
			toast("덮인 칸에는 놓을 수 없어요")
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
	_refresh_cards()


func _can_merge(a: Vector2i, b: Vector2i) -> bool:
	if not _board.has(a) or not _board.has(b):
		return false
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
	# 콤보
	if time - _last_merge < 1.8:
		_combo += 1
	else:
		_combo = 1
	_last_merge = time
	emit_particles(c, 1, "ring", Color(1, 0.92, 0.6, 0.9), 0.0, 0.45)
	emit_particles(c, 6 + new_tier * 2, "spark", Color(1, 0.86, 0.45), 180.0 + new_tier * 30.0, 0.6)
	sfx("pop", 0.9 + new_tier * 0.12 + (_combo - 1) * 0.06)
	_state["merges"] = int(_state.get("merges", 0)) + 1
	var bonus := 0
	if _combo >= 2:
		bonus = _combo - 1
		floater(c + Vector2(0, -50), "콤보 ×%d" % _combo, Color("ffd27a"))
	_add_xp(1 + new_tier + bonus)
	if new_tier == Data.max_tier(item["chain"]):
		toast("최고 단계: %s!" % Data.item_name(item["chain"], new_tier))
	_hit_covers_around(to)
	_refresh_cards()


## 합친 칸의 상하좌우 덮개를 한 번씩 친다
func _hit_covers_around(cell: Vector2i) -> void:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = cell + d
		if not _covers.has(n):
			continue
		var cov: Dictionary = _covers[n]
		cov["hp"] = int(cov["hp"]) - 1
		_anim_of(n)["hit"] = 1.0
		var cc := _cell_center(n)
		if cov["hp"] <= 0:
			_reveal(n)
		else:
			emit_particles(cc, 6, "dot", Color("8a8f96"), 200.0, 0.5)
			sfx("bump", 1.6, -6.0)


func _reveal(cell: Vector2i) -> void:
	var cov: Dictionary = _covers[cell]
	_covers.erase(cell)
	_state["reveals"] = int(_state.get("reveals", 0)) + 1
	var cc := _cell_center(cell)
	emit_particles(cc, 10, "leaf", Color("9c8e55"), 260.0, 0.7)
	sfx("cut", 1.1)
	var hidden: String = cov["hide"]
	if hidden == "chest":
		_board[cell] = {"t": "chest"}
		_anim_of(cell)["pop"] = 1.0
		floater(cc + Vector2(0, -40), "낡은 상자!", Color("ffd27a"))
		sfx("chime", 1.2, -4.0)
	elif hidden != "":
		var parts := hidden.split(":")
		_board[cell] = {"t": "item", "chain": parts[0], "tier": int(parts[1])}
		_anim_of(cell)["pop"] = 1.0
		floater(cc + Vector2(0, -40), Data.item_name(parts[0], int(parts[1])))
	_add_xp(2)


func _tap(cell: Vector2i) -> void:
	var b: Dictionary = _board[cell]
	match b["t"]:
		"gen":
			_spawn_from(cell)
			_selected = Vector2i(-1, -1)
		"chest":
			_open_chest(cell)
			_selected = Vector2i(-1, -1)
		_:
			_selected = cell if _selected != cell else Vector2i(-1, -1)
			_anim_of(cell)["pop"] = 0.35
			sfx("tap", 1.2, -10.0)


func _spawn_from(gen_cell: Vector2i) -> void:
	var kind: String = _board[gen_cell]["kind"]
	var charges := int(_state["charges"].get(kind, 0))
	if charges <= 0:
		var wait := ceili(Data.RECHARGE_SECONDS - float(_state.get("recharge", 0.0)))
		toast("%s이(가) 쉬는 중이에요 (%d초 뒤 1개)" % [Data.GENERATORS[kind]["name"], wait])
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
	if randf() < Data.CHEST_DROP_CHANCE:
		_board[target] = {"t": "chest"}
		floater(_cell_center(target) + Vector2(0, -40), "낡은 상자!", Color("ffd27a"))
		sfx("chime", 1.3, -6.0)
	else:
		var drop := _roll_drop(kind)
		var tier: int = drop[1]
		if randf() < float(Data.GEN_UPGRADES[_gen_level(kind)]["tier_up"]):
			tier = mini(tier + 1, Data.max_tier(drop[0]))
			floater(_cell_center(target) + Vector2(0, -40), "한 단계 위!", Color("c8f0a0"))
		_board[target] = {"t": "item", "chain": drop[0], "tier": tier}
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
	var first: Array = Data.GENERATORS[kind]["drops"][0]
	return [first[0], first[1]]


func _nearest_empty(from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if not _free(c):
				continue
			var d := Vector2(c - from).length()
			if d < best_d:
				best_d = d
				best = c
	return best


func _unlocked_chains() -> Array:
	var chains: Array = []
	for cell in _board.keys():
		if _board[cell]["t"] == "gen":
			for d in Data.GENERATORS[_board[cell]["kind"]]["drops"]:
				if not chains.has(d[0]):
					chains.append(d[0])
	return chains


# --- 상자와 기억 --------------------------------------------------------

func _open_chest(cell: Vector2i) -> void:
	_board.erase(cell)
	var loot: Array = []
	var chains := _unlocked_chains()
	for i in 2 + (1 if randf() < 0.35 else 0):
		var chain: String = chains[randi() % chains.size()]
		var r := randf()
		var tier := 1 if r < 0.5 else (2 if r < 0.75 else 0)
		loot.append([chain, mini(tier, Data.max_tier(chain))])
	var placed := 0
	for l in loot:
		var target := cell if placed == 0 else _nearest_empty(cell)
		if not _free(target):
			break
		_board[target] = {"t": "item", "chain": l[0], "tier": l[1]}
		var a := _anim_of(target)
		a["fly"] = 1.0
		a["from"] = _cell_center(cell)
		placed += 1
	var coins := randi_range(10, 25)
	_state["coins"] = int(_state["coins"]) + coins
	floater(_cell_center(cell) + Vector2(0, -50), "+%d 엽전" % coins, Color("ffd27a"))
	emit_particles(_cell_center(cell), 16, "spark", Color(1, 0.86, 0.45), 260.0, 0.8)
	sfx("chime")
	sfx("coin", 1.0, -6.0)
	_state["chests_opened"] = int(_state.get("chests_opened", 0)) + 1
	_save_state()
	_refresh_cards()
	# 기억 조각
	var found: Array = _state["memories"]
	if found.size() < Data.MEMORIES.size():
		var idx := found.size()
		found.append(idx)
		_save_state()
		_busy = true
		await get_tree().create_timer(0.5).timeout
		await _open_book(idx)
		if found.size() == Data.MEMORIES.size():
			_state["coins"] = int(_state["coins"]) + Data.MEMORY_COMPLETE_COINS
			toast("할머니의 기억을 모두 모았어요! +%d 엽전" % Data.MEMORY_COMPLETE_COINS)
			sfx("level")
			_save_state()
		_busy = false


func _open_book(highlight: int) -> void:
	var view = MemoryBook.new()
	view.setup(_state["memories"], highlight)
	add_child(view)
	await view.closed


func _open_shop() -> void:
	sfx("tap")
	var view = ShopView.new()
	view.setup(self)
	add_child(view)
	await view.closed


## 상점에서 부른다
func upgrade_generator(kind: String) -> void:
	var lv := _gen_level(kind)
	if lv + 1 >= Data.GEN_UPGRADES.size():
		return
	var cost := int(Data.GEN_UPGRADES[lv + 1]["cost"])
	if int(_state["coins"]) < cost:
		return
	_state["coins"] = int(_state["coins"]) - cost
	if not _state.has("gen_levels"):
		_state["gen_levels"] = {}
	_state["gen_levels"][kind] = lv + 1
	_state["charges"][kind] = _gen_max(kind)
	sfx("level")
	toast("%s Lv%d! 한 단계 위 재료가 나올 때가 있어요" % [Data.GENERATORS[kind]["name"], lv + 2])
	_save_state()


## 상점에서 부른다. 이미 가진 것이면 고르기만 한다.
func buy_decor(slot: String, index: int, cost: int) -> void:
	if not _state.has("decor_owned"):
		_state["decor_owned"] = {}
	if not _state.has("decor"):
		_state["decor"] = {}
	var owned: Array = _state["decor_owned"].get(slot, [0])
	var has := owned.has(index) or owned.has(float(index))
	if not has:
		if int(_state["coins"]) < cost:
			return
		_state["coins"] = int(_state["coins"]) - cost
		owned.append(index)
		_state["decor_owned"][slot] = owned
		sfx("coin")
	_state["decor"][slot] = index
	emit_particles(Vector2(360, 300), 14, "spark", Color(1, 0.9, 0.55), 220.0, 0.8)
	sfx("chime", 1.2, -4.0)
	_save_state()


# --- 경험치 -------------------------------------------------------------

func _add_xp(amount: int) -> void:
	var before := Data.level_for_xp(int(_state["xp"]))
	_state["xp"] = int(_state["xp"]) + amount
	var after := Data.level_for_xp(int(_state["xp"]))
	if after > before:
		_level_flash = 2.0
		sfx("level")
		toast("레벨 %d! 생산 건물이 가득 찼어요" % after)
		for kind in _state["charges"].keys():
			_state["charges"][kind] = _gen_max(kind)
		emit_particles(Vector2(56, 49), 16, "spark", Color(1, 0.85, 0.4), 260.0, 1.0)


# --- 할 일과 부탁 -------------------------------------------------------

func _main_task() -> Dictionary:
	for t in Data.TASKS:
		if not _state["done"].has(t["id"]):
			return t
	return {}


func _count(chain: String, tier: int) -> int:
	var n := 0
	for cell in _board.keys():
		var b: Dictionary = _board[cell]
		if b["t"] == "item" and b["chain"] == chain and b["tier"] == tier:
			n += 1
	return n


func _ready_needs(needs: Array) -> bool:
	for need in needs:
		if _count(need[0], need[1]) < need[2]:
			return false
	return true


func _fill_requests() -> void:
	if _state["done"].is_empty() or float(_state.get("req_wait", 0.0)) > 0.0:
		return
	var reqs: Array = _state["requests"]
	var tries := 0
	while reqs.size() < 2 and tries < 30:
		tries += 1
		var idx := randi() % Data.REQUESTS.size()
		var r: Dictionary = Data.REQUESTS[idx]
		if r.has("chain") and not _unlocked_chains().has(r["chain"]):
			continue
		var dup := false
		for other in reqs:
			if Data.REQUESTS[int(other)]["who"] == r["who"]:
				dup = true
		if not dup:
			reqs.append(idx)


func _refresh_cards() -> void:
	_fill_requests()
	_cards.clear()
	var entries: Array = []
	var main := _main_task()
	if not main.is_empty():
		entries.append({"kind": "task", "task": main, "needs": main["needs"]})
	for i in _state["requests"].size():
		var r: Dictionary = Data.REQUESTS[int(_state["requests"][i])]
		entries.append({"kind": "req", "req": r, "slot": i, "needs": r["needs"]})
	var n := entries.size()
	if n == 0:
		return
	var gap := 12.0
	var w := (680.0 - gap * (n - 1)) / n
	for i in n:
		var e: Dictionary = entries[i]
		e["rect"] = Rect2(20 + i * (w + gap), CARD_Y, w, CARD_H)
		_cards.append(e)


func _needed_by_cards(chain: String, tier: int) -> bool:
	for card in _cards:
		for need in card["needs"]:
			if need[0] == chain and need[1] == tier:
				return true
	return false


func _on_card(card: Dictionary) -> void:
	if not _ready_needs(card["needs"]):
		var missing: Array = []
		for need in card["needs"]:
			var have := _count(need[0], need[1])
			if have < need[2]:
				missing.append("%s %d개" % [Data.item_name(need[0], need[1]), need[2] - have])
		toast("필요: " + ", ".join(missing))
		sfx("bump", 1.3, -6.0)
		return
	if card["kind"] == "task":
		_complete_task(card["task"], card["rect"])
	else:
		_complete_request(card)


func _take_items(needs: Array, to: Vector2) -> void:
	for need in needs:
		var left: int = need[2]
		for cell in _board.keys():
			if left <= 0:
				break
			var b: Dictionary = _board[cell]
			if b["t"] == "item" and b["chain"] == need[0] and b["tier"] == need[1]:
				_board.erase(cell)
				var chain: String = need[0]
				var tier: int = need[1]
				_flyers.append({"from": _cell_center(cell), "to": to, "t": 0.0, "dur": 0.45,
					"draw": func(p: Vector2, k: float): Icons.draw_item(self, chain, tier, p, 0.9 - 0.4 * k)})
				left -= 1
	sfx("whoosh")


func _coins_fly(from: Vector2, amount: int) -> void:
	for i in mini(6, 2 + amount / 10):
		var p := from + Vector2(randf_range(-40, 40), randf_range(-20, 20))
		_flyers.append({"from": p, "to": Vector2(612, 49), "t": -i * 0.06, "dur": 0.6,
			"draw": func(q: Vector2, _k: float): _draw_coin(q, 14.0),
			"on_done": func(): sfx("coin", 1.0 + randf() * 0.2, -8.0)})
	_state["coins"] = int(_state["coins"]) + amount


func _complete_request(card: Dictionary) -> void:
	var r: Dictionary = card["req"]
	_take_items(r["needs"], card["rect"].get_center())
	_coins_fly(card["rect"].get_center(), int(r["coins"]))
	_add_xp(4)
	var who: String = r["who"]
	if not _state.has("hearts"):
		_state["hearts"] = {}
	var hearts := int(_state["hearts"].get(who, 0)) + 1
	_state["hearts"][who] = hearts
	floater(card["rect"].get_center() + Vector2(0, -60), "%s ♥ %d" % [who, hearts], Color("ff9aa8"))
	_state["requests"].remove_at(int(card["slot"]))
	_state["req_wait"] = 20.0
	_state["req_done"] = int(_state.get("req_done", 0)) + 1
	_save_state()
	_refresh_cards()
	var gift_index: int = Data.HEART_GIFTS.find(hearts)
	if gift_index >= 0:
		_busy = true
		await get_tree().create_timer(0.6).timeout
		await say([Story.HEART_LINES[who][gift_index]])
		var cell := _nearest_empty(Vector2i(3, 4))
		if _valid(cell):
			_board[cell] = {"t": "chest"}
			_anim_of(cell)["pop"] = 1.0
			sfx("chime")
		_save_state()
		_busy = false


func _complete_task(task: Dictionary, card_rect: Rect2) -> void:
	_busy = true
	_selected = Vector2i(-1, -1)
	_take_items(task["needs"], card_rect.get_center())
	_save_state()
	await get_tree().create_timer(0.5).timeout
	sfx("chime")
	if task["game"] != "":
		await _play_minigame(task["game"])
	var before: Dictionary = _state["flags"].duplicate()
	_state["flags"][task["flag"]] = true
	_state["done"].append(task["id"])
	if task.has("unlock"):
		_unlock_generator(task["unlock"])
	_save_state()
	if not task["focus"].is_empty():
		var reveal = HouseReveal.new()
		reveal.setup(before, _state["flags"], _state.get("decor", {}), task["focus"], task["title"] + " 완료!")
		add_child(reveal)
		await reveal.done
	_coins_fly(card_rect.get_center(), int(task["coins"]))
	_add_xp(int(task["xp"]))
	emit_particles(Vector2(360, 300), 18, "spark", Color(1, 0.9, 0.55), 260.0, 1.0)
	_save_state()
	_refresh_cards()
	await get_tree().create_timer(0.7).timeout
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
			view.setup("gate")
		"sweep":
			view = SweepGame.new()
			view.setup()
		"plank":
			view = PlankGame.new()
			view.setup()
		_:
			view = RubGame.new()
			view.setup(game)
	add_child(view)
	await view.done


func _unlock_generator(kind: String) -> void:
	var target := _nearest_empty(Vector2i(3, 6))
	if not _valid(target):
		for cell in _board.keys():
			if _board[cell]["t"] == "item":
				target = cell
				break
	_board[target] = {"t": "gen", "kind": kind}
	_state["charges"][kind] = _gen_max(kind)
	_anim_of(target)["pop"] = 1.0
	emit_particles(_cell_center(target), 14, "spark", Color(0.7, 1, 0.6), 220.0, 0.9)


func _chapter_end() -> void:
	await show_paper(Story.LETTER_2_TITLE, Story.LETTER_2)
	GameState.add_letter("2")
	await say(Story.CH1_END)
	go("slice_end")


# --- 그리기 -------------------------------------------------------------

func _draw() -> void:
	HouseView.draw(self, _state["flags"], _state.get("decor", {}), time)
	draw_line(Vector2(0, HouseView.BOTTOM), Vector2(720, HouseView.BOTTOM), Color(0.3, 0.2, 0.12, 0.3), 3.0)
	_draw_hud()
	_draw_cards()
	_draw_board()
	for f in _flyers:
		if f["t"] < 0.0:
			continue
		var k := clampf(f["t"], 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var p: Vector2 = f["from"].lerp(f["to"], e) + Vector2(0, -sin(k * PI) * 60.0)
		f["draw"].call(p, k)
	draw_particles()
	for f in _floaters:
		var k: float = f["t"] / 1.1
		var p: Vector2 = f["p"] + Vector2(0, -50.0 * k)
		var col: Color = f["c"]
		col.a = 1.0 - k * k
		draw_string(Art.FONT_UI_BOLD, p + Vector2(-200 + 2, 3), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 400, 30, Color(0, 0, 0, col.a * 0.5))
		draw_string(Art.FONT_UI_BOLD, p + Vector2(-200, 0), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 400, 30, col)
	_draw_tutorial()
	if _toast_t > 0.0:
		var a := minf(1.0, _toast_t * 3.0)
		var font := Art.FONT_UI_BOLD
		var w := minf(680.0, font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 60)
		var r := Rect2(360 - w / 2.0, 558, w, 50)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.13, 0.08, 0.9 * a)
		sb.set_corner_radius_all(25)
		draw_style_box(sb, r)
		draw_string(font, r.position + Vector2(0, 34), _toast, HORIZONTAL_ALIGNMENT_CENTER, w, 25, Color(1, 0.97, 0.9, a))


func _draw_coin(p: Vector2, r: float) -> void:
	draw_circle(p, r, Color("d9a63a"))
	draw_circle(p, r * 0.82, Color("f0c45a"))
	draw_rect(Rect2(p - Vector2(r, r) * 0.3, Vector2(r, r) * 0.6), Color("b9822a"))


func _fit(text: String, max_w: float, size_px: int, font: Font) -> int:
	var s := size_px
	while s > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > max_w:
		s -= 1
	return s


func _draw_hud() -> void:
	var bar := Rect2(16, 14, 688, 70)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Art.PAPER, 0.95)
	sb.set_corner_radius_all(35)
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, bar)
	var xp := int(round(_xp_shown))
	var lv := Data.level_for_xp(int(_state["xp"]))
	var badge := Vector2(56, 49)
	var pulse := 1.0 + 0.15 * sin(_level_flash * 12.0) * minf(1.0, _level_flash)
	draw_circle(badge, 28 * pulse, Art.PERSIMMON_DARK)
	draw_circle(badge, 24 * pulse, Art.PERSIMMON)
	draw_string(Art.FONT_UI_BOLD, badge + Vector2(-24, 10), str(lv), HORIZONTAL_ALIGNMENT_CENTER, 48, 28, Color("fff8ec"))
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
	# 기억 책 버튼
	draw_circle(BTN_BOOK, 26, Color("8a5a3a"))
	draw_rect(Rect2(BTN_BOOK + Vector2(-13, -15), Vector2(26, 30)), Color("fbf5e6"))
	draw_line(BTN_BOOK + Vector2(0, -15), BTN_BOOK + Vector2(0, 15), Color("8a5a3a"), 2.0)
	var mem_n: int = _state["memories"].size()
	draw_circle(BTN_BOOK + Vector2(18, 18), 12, Art.PERSIMMON_DARK)
	draw_string(Art.FONT_UI_BOLD, BTN_BOOK + Vector2(6, 25), str(mem_n), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color.WHITE)
	# 장터 버튼
	draw_circle(BTN_SHOP, 26, Art.PERSIMMON)
	draw_colored_polygon(PackedVector2Array([BTN_SHOP + Vector2(-16, -2), BTN_SHOP + Vector2(0, -16), BTN_SHOP + Vector2(16, -2)]), Color("fff8ec"))
	draw_rect(Rect2(BTN_SHOP + Vector2(-12, -2), Vector2(24, 16)), Color("fff8ec"))
	draw_rect(Rect2(BTN_SHOP + Vector2(-4, 4), Vector2(8, 10)), Art.PERSIMMON)
	if _can_afford_something():
		draw_circle(BTN_SHOP + Vector2(18, -18), 7, Color("e0405a"))
	# 엽전
	_draw_coin(Vector2(612, 49), 18.0)
	draw_string(Art.FONT_UI_BOLD, Vector2(636, 60), str(int(round(_coins_shown))), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Art.INK)


func _can_afford_something() -> bool:
	var coins := int(_state["coins"])
	for kind in _state["charges"].keys():
		var lv := _gen_level(kind)
		if lv + 1 < Data.GEN_UPGRADES.size() and coins >= int(Data.GEN_UPGRADES[lv + 1]["cost"]):
			return true
	return false


func _draw_cards() -> void:
	for card in _cards:
		var r: Rect2 = card["rect"]
		var is_ready := _ready_needs(card["needs"])
		if is_ready:
			r.position.y -= absf(sin(time * 3.0)) * 4.0
		var is_task: bool = card["kind"] == "task"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("fff6e2") if is_ready else Art.PAPER
		sb.set_corner_radius_all(20)
		sb.border_color = Art.PERSIMMON if is_ready else (Color("c8a060") if is_task else Color(0.55, 0.42, 0.28, 0.3))
		sb.set_border_width_all(4 if is_ready or is_task else 2)
		sb.shadow_color = Color(0, 0, 0, 0.2)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 5)
		draw_style_box(sb, r)
		var icon_y := r.position.y + 92
		if is_task:
			var task: Dictionary = card["task"]
			var rib := Rect2(r.position + Vector2(12, -12), Vector2(64, 28))
			var rsb := StyleBoxFlat.new()
			rsb.bg_color = Art.PERSIMMON_DARK
			rsb.set_corner_radius_all(14)
			draw_style_box(rsb, rib)
			draw_string(Art.FONT_UI_BOLD, rib.position + Vector2(0, 21), "이야기", HORIZONTAL_ALIGNMENT_CENTER, rib.size.x, 17, Color.WHITE)
			var fs := _fit(task["title"], r.size.x - 28, 24, Art.FONT_UI_BOLD)
			draw_string(Art.FONT_UI_BOLD, r.position + Vector2(14, 44), task["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Art.INK)
		else:
			var req: Dictionary = card["req"]
			Portraits.draw(self, req["who"], r.position + Vector2(36, 38), 26)
			var fs := _fit(req["text"], r.size.x - 82, 21, Art.FONT_UI_BOLD)
			draw_string(Art.FONT_UI_BOLD, r.position + Vector2(70, 34), req["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Art.character_color(req["who"]))
			draw_string(Art.FONT_UI_BOLD, r.position + Vector2(70, 58), req["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Art.INK)
			icon_y = r.position.y + 100
		var needs: Array = card["needs"]
		var x := r.position.x + 14
		var step := minf(110.0, (r.size.x - 20) / maxf(1.0, needs.size()))
		for need in needs:
			var have := mini(_count(need[0], need[1]), need[2])
			var ic := Vector2(x + 26, icon_y)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0, 0, 0, 0.05)
			bg.set_corner_radius_all(12)
			draw_style_box(bg, Rect2(ic - Vector2(26, 26), Vector2(52, 52)))
			Icons.draw_item(self, need[0], need[1], ic, 0.72)
			var ok: bool = have >= need[2]
			draw_string(Art.FONT_UI_BOLD, ic + Vector2(28, 10), "%d/%d" % [have, need[2]], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("4f8a3a") if ok else Art.INK_SOFT)
			x += step
		if not is_task:
			_draw_coin(r.end - Vector2(46, 22), 10.0)
			draw_string(Art.FONT_UI_BOLD, r.end - Vector2(34, 14), str(card["req"]["coins"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Art.INK)
		if is_ready:
			var btn := Rect2(r.end.x - 84, r.position.y + 8, 72, 40)
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Art.PERSIMMON
			bsb.set_corner_radius_all(20)
			bsb.border_color = Art.PERSIMMON_DARK
			bsb.border_width_bottom = 4
			draw_style_box(bsb, btn)
			draw_string(Art.FONT_UI_BOLD, btn.position + Vector2(0, 27), "완료" if is_task else "주기", HORIZONTAL_ALIGNMENT_CENTER, btn.size.x, 21, Color("fff8ec"))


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
	var hover := _cell_at(_drag_pos) if _dragging else Vector2i(-1, -1)
	for y in ROWS:
		for x in COLS:
			var cell := Vector2i(x, y)
			var rr := _cell_rect(cell).grow(-4)
			tile.bg_color = Color("efe4cd") if (x + y) % 2 == 0 else Color("e8dcc2")
			if cell == hover and _press_cell != cell and _can_merge(_press_cell, cell):
				tile.bg_color = Color("ffe2a8")
			draw_style_box(tile, rr)
	for cell in _covers.keys():
		_draw_cover(cell)
	for cell in _board.keys():
		if _dragging and cell == _press_cell:
			continue
		_draw_cell_content(cell, _cell_center(cell))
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
	if _dragging and _board.has(_press_cell):
		draw_circle(_drag_pos + Vector2(4, 30), 30, Color(0, 0, 0, 0.15))
		_draw_cell_content(_press_cell, _drag_pos + Vector2(0, -10), 1.2)
		# 합친 결과 미리보기
		if _valid(hover) and hover != _press_cell and _can_merge(_press_cell, hover):
			var b: Dictionary = _board[hover]
			var gp := _cell_center(hover) + Vector2(0, -78)
			draw_circle(gp, 34, Color(1, 0.96, 0.85, 0.95))
			draw_arc(gp, 34, 0, TAU, 32, Art.PERSIMMON, 3.0, true)
			Icons.draw_item(self, b["chain"], b["tier"] + 1, gp, 0.75)


func _draw_cover(cell: Vector2i) -> void:
	var cov: Dictionary = _covers[cell]
	var rr := _cell_rect(cell).grow(-3)
	var c := rr.get_center() + Vector2(sin(time * 50.0) * 4.0 * _anim_of(cell)["hit"], 0)
	var tsb := StyleBoxFlat.new()
	tsb.set_corner_radius_all(14)
	if int(cov["hp"]) >= 2:
		tsb.bg_color = Color("8f877c")
		draw_style_box(tsb, Rect2(c - rr.size / 2.0, rr.size))
		var shards := [Vector2(-22, -10), Vector2(10, -18), Vector2(20, 12), Vector2(-14, 16), Vector2(0, 0)]
		for i in shards.size():
			var p: Vector2 = c + shards[i]
			var col := Color("5e636b") if i % 2 == 0 else Color("70757d")
			draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 4), p + Vector2(0, -10), p + Vector2(16, 2), p + Vector2(4, 10)]), col)
		for i in 3:
			draw_line(c + Vector2(-34 + i * 30, 36), c + Vector2(-38 + i * 30, 14), Color("8a8250"), 3.0)
	else:
		tsb.bg_color = Color("a89a6a")
		draw_style_box(tsb, Rect2(c - rr.size / 2.0, rr.size))
		for i in 7:
			var base := c + Vector2(-36 + i * 12, 34)
			var sway := sin(time * 1.6 + i + cell.x) * 4.0
			draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(5, 0), base + Vector2(sway, -50 - (i % 3) * 8)]), Color("7d7a45").lerp(Color("9c8e55"), float(i % 3) / 2.0))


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
	match b["t"]:
		"gen":
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color("f6d9a2")
			bg.set_corner_radius_all(16)
			bg.border_color = Art.PERSIMMON
			bg.set_border_width_all(3)
			draw_style_box(bg, Rect2(pos - Vector2(42, 42) * sc, Vector2(84, 84) * sc))
			Icons.draw_generator(self, b["kind"], pos + Vector2(0, 4), 0.95 * sc)
			var ch := int(_state["charges"].get(b["kind"], 0))
			var badge := pos + Vector2(28, -30) * sc
			draw_circle(badge, 15, Art.PERSIMMON_DARK if ch > 0 else Color("8a8070"))
			draw_string(Art.FONT_UI_BOLD, badge + Vector2(-15, 7), str(ch), HORIZONTAL_ALIGNMENT_CENTER, 30, 18, Color("fff8ec"))
			var lv := _gen_level(b["kind"])
			if lv > 0:
				draw_string(Art.FONT_UI_BOLD, pos + Vector2(-40, 40) * sc, "Lv%d" % (lv + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Art.PERSIMMON_DARK)
			if ch < _gen_max(b["kind"]):
				var k := float(_state.get("recharge", 0.0)) / Data.RECHARGE_SECONDS
				draw_arc(pos, 44 * sc, -PI / 2, -PI / 2 + TAU * k, 32, Color(Art.PERSIMMON, 0.6), 3.0, true)
		"chest":
			var bob := sin(time * 3.0 + cell.x) * 3.0
			var cp := pos + Vector2(0, bob)
			draw_circle(cp, 40 * sc, Color(1, 0.86, 0.45, 0.25 + 0.15 * sin(time * 4.0)))
			var box := Rect2(cp + Vector2(-30, -10) * sc, Vector2(60, 38) * sc)
			draw_rect(box, Color("8a5a3a"))
			draw_rect(Rect2(cp + Vector2(-32, -24) * sc, Vector2(64, 16) * sc), Color("a8703f"))
			draw_rect(Rect2(cp + Vector2(-5, -18) * sc, Vector2(10, 18) * sc), Color("e0b040"))
			draw_line(cp + Vector2(-30, 8) * sc, cp + Vector2(30, 8) * sc, Color("5e3a22"), 3.0)
		_:
			Icons.draw_item(self, b["chain"], b["tier"], pos + Vector2(0, -4), 1.18 * sc)
			var tiers := Data.max_tier(b["chain"]) + 1
			for i in tiers:
				var dp := pos + Vector2(-((tiers - 1) * 9) / 2.0 + i * 9, 38)
				draw_circle(dp, 3.2, Art.PERSIMMON_DARK if i <= b["tier"] else Color(0, 0, 0, 0.15))
			if _needed_by_cards(b["chain"], b["tier"]):
				var ck := pos + Vector2(30, -30)
				draw_circle(ck, 12, Color("5f9a45"))
				draw_polyline(PackedVector2Array([ck + Vector2(-6, 0), ck + Vector2(-2, 5), ck + Vector2(6, -5)]), Color.WHITE, 3.0, true)


## 처음 하는 사람을 위한 손가락 안내 (단계마다 한 번씩)
func _draw_tutorial() -> void:
	if _busy or is_talking():
		return
	var text := ""
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var spawns := int(_state.get("spawns", 0))
	var merges := int(_state.get("merges", 0))
	var done: Array = _state["done"]
	if done.is_empty() and spawns < 2 and merges == 0:
		for cell in _board.keys():
			if _board[cell]["t"] == "gen" and _board[cell]["kind"] == "shed":
				from = _cell_center(cell)
		to = from
		text = "헛간을 눌러 재료를 꺼내세요"
	elif done.is_empty() and merges == 0:
		var pair := _find_merge_pair()
		if not pair.is_empty():
			from = _cell_center(pair[0])
			to = _cell_center(pair[1])
			text = "같은 재료를 끌어다 겹치면 합쳐져요"
	elif done.is_empty() and not _cards.is_empty() and _ready_needs(_cards[0]["needs"]):
		from = _cards[0]["rect"].position + Vector2(_cards[0]["rect"].size.x - 48, 28)
		to = from
		text = "재료가 모였어요! 완료를 누르세요"
	elif int(_state.get("chests_opened", 0)) == 0 and _find_chest().x >= 0:
		from = _cell_center(_find_chest())
		to = from
		text = "낡은 상자를 눌러 열어보세요"
	elif done.size() >= 1 and int(_state.get("reveals", 0)) == 0 and merges < 30:
		var cov := _cover_next_to_open()
		if cov.x >= 0:
			from = _cell_center(cov)
			to = from
			text = "덮인 칸 바로 옆에서 합치면 걷혀요"
	if text == "":
		return
	var k := fmod(time * 0.8, 1.0)
	var hand := from.lerp(to, smoothstep(0.1, 0.8, k)) if from != to else from + Vector2(0, sin(time * 6.0) * 8.0)
	var hp := hand + Vector2(18, 26)
	draw_circle(hp, 20, Color(1, 1, 1, 0.9))
	draw_circle(hp, 16, Color("f4c9a0"))
	draw_line(hp + Vector2(-6, -8), hp + Vector2(-14, -34), Color("f4c9a0"), 12.0, true)
	draw_arc(hand, 30 + sin(time * 6.0) * 6.0, 0, TAU, 32, Color(1, 1, 1, 0.8), 4.0, true)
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


func _find_chest() -> Vector2i:
	for cell in _board.keys():
		if _board[cell]["t"] == "chest":
			return cell
	return Vector2i(-1, -1)


func _cover_next_to_open() -> Vector2i:
	for cell in _covers.keys():
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if _free(cell + d) or _board.has(cell + d):
				return cell
	return Vector2i(-1, -1)
