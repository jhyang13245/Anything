extends Control
## 엽전 쓰는 곳: 생산 건물 업그레이드와 집 꾸미기.
## home(merge_home)의 upgrade_generator / buy_decor / select_decor를 부른다.

signal closed

const Art = preload("res://scripts/art/art.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Data = preload("res://data/merge_data.gd")

var home
var _list: VBoxContainer
var _coins: Label


func setup(merge_home) -> void:
	home = merge_home
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(30, 120)
	panel.size = Vector2(660, 1040)
	panel.add_theme_stylebox_override("panel", UiTheme.paper_panel(28, 20))
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "장터와 꾸미기"
	title.add_theme_font_override("font", Art.FONT_SERIF_BOLD)
	title.add_theme_font_size_override("font_size", 36)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_coins = Label.new()
	_coins.add_theme_font_override("font", Art.FONT_UI_BOLD)
	_coins.add_theme_font_size_override("font_size", 30)
	_coins.add_theme_color_override("font_color", Color("9a6a10"))
	head.add_child(_coins)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_list)

	var close := Button.new()
	close.text = "닫기"
	close.theme_type_variation = "SecondaryButton"
	close.custom_minimum_size = Vector2(0, 90)
	close.pressed.connect(_close)
	box.add_child(close)
	_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_coins.text = "엽전 %d" % int(home._state["coins"])
	_list.add_child(_header("생산 건물 키우기"))
	for kind in home._state["charges"].keys():
		var lv := int(home._state.get("gen_levels", {}).get(kind, 0))
		var row := _row()
		var info := Label.new()
		var g: Dictionary = Data.GENERATORS[kind]
		if lv + 1 < Data.GEN_UPGRADES.size():
			var nxt: Dictionary = Data.GEN_UPGRADES[lv + 1]
			info.text = "%s Lv%d → Lv%d\n최대 +%d, 한 단계 위 재료 %d%%" % [g["name"], lv + 1, lv + 2, nxt["bonus_max"], int(nxt["tier_up"] * 100)]
			row.add_child(_expand(info))
			var b := _buy_button("%d 엽전" % nxt["cost"], int(home._state["coins"]) >= int(nxt["cost"]))
			b.pressed.connect(_on_upgrade.bind(kind))
			row.add_child(b)
		else:
			info.text = "%s Lv%d (최고)" % [g["name"], lv + 1]
			row.add_child(_expand(info))
		_list.add_child(row)
	_list.add_child(_header("집 꾸미기"))
	for slot in Data.DECOR:
		var row := _row()
		var name_label := Label.new()
		name_label.text = slot["name"]
		name_label.custom_minimum_size = Vector2(150, 0)
		name_label.add_theme_font_override("font", Art.FONT_UI_BOLD)
		row.add_child(name_label)
		if slot["need"] != "" and not home._state["flags"].get(slot["need"], false):
			var lock := Label.new()
			lock.text = "(이야기를 더 진행하면 열려요)"
			lock.add_theme_color_override("font_color", Art.INK_SOFT)
			lock.add_theme_font_size_override("font_size", 22)
			row.add_child(lock)
		else:
			var owned: Array = home._state.get("decor_owned", {}).get(slot["slot"], [0])
			var current := int(home._state.get("decor", {}).get(slot["slot"], 0))
			for i in slot["options"].size():
				var opt: Array = slot["options"][i]
				var text: String = opt[0]
				var has := owned.has(i) or owned.has(float(i))
				if i == current:
					text += "\n사용 중"
				elif has:
					text += "\n고르기"
				else:
					text += "\n%d 엽전" % opt[1]
				var b := _buy_button(text, i != current and (has or int(home._state["coins"]) >= int(opt[1])))
				b.custom_minimum_size = Vector2(150, 88)
				b.add_theme_font_size_override("font_size", 21)
				var slot_name: String = slot["slot"]
				var idx: int = i
				b.pressed.connect(_on_decor.bind(slot_name, idx, int(opt[1])))
				row.add_child(b)
		_list.add_child(row)


func _on_upgrade(kind: String) -> void:
	home.upgrade_generator(kind)
	_rebuild()


func _on_decor(slot_name: String, idx: int, cost: int) -> void:
	home.buy_decor(slot_name, idx, cost)
	_rebuild()


func _header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Art.FONT_SERIF_BOLD)
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Art.PERSIMMON_DARK)
	return l


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	return row


func _expand(l: Label) -> Label:
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 23)
	return l


func _buy_button(text: String, enabled: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(170, 80)
	b.add_theme_font_size_override("font_size", 24)
	return b


func _close() -> void:
	closed.emit()
	queue_free()
