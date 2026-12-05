class_name WitchPanel
extends PanelContainer
## 마녀 창 (C-016 필드 → C-018 영지 보라 늪): 상점 (금화/피) · 팔기 · 의뢰 1개 · 이야기 · 떠나기.
## 영지 화면이 만들어 붙이고, 영주가 문 앞에 닿으면 open(). 떠 있는 동안 영지 시계는 멈춤 (영지 화면이 visible을 봄).
## 웹으로 치면 모달 컴포넌트: 상태는 RunState.witch(WitchLogic)에 있고, 이 창은 버튼을 누를 때마다 통째로 다시 그림.

## 한 일을 사건 기록에 (영지 화면의 _log)
signal logged(text: String)

var run: RunState
var _box: VBoxContainer
var _tab: String = "home"
var _said: String = ""


func _init(p_run: RunState = null) -> void:
	run = p_run
	name = "WitchPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(520, 0)
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.05, 0.11, 0.95)  # 보라 늪 (C-018)
	style.border_color = Color(0.5, 0.85, 0.4)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	_box = VBoxContainer.new()
	add_child(_box)


## 문 앞에 닿음: 오늘 상점·의뢰 준비 (기한 넘긴 의뢰는 실패) → 인사
func open() -> void:
	var failed: String = run.witch_open()
	if failed != "":
		logged.emit(failed)
	_tab = "home"
	_said = run.witch.rules.greeting
	visible = true
	refresh()


func close() -> void:
	visible = false


func refresh() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var w: WitchLogic = run.witch
	_label("마녀의 집 · 친분 %d (%s)" % [w.friendship, w.tier_name()], 18, Color(0.75, 1.0, 0.7))
	_label("가진 금화 %d · 피 %d   (창이 떠 있는 동안 시계는 멈춤 · 상점은 매일 06:00에 바뀜)" % [run.witch_money("gold"), run.witch_money("blood")], 12, Color(1, 1, 1, 0.6))
	var tabs := HBoxContainer.new()
	for pair: Array in [["shop", "상점"], ["quest", "의뢰"], ["talk", "이야기"], ["leave", "떠나기"]]:
		var button := Button.new()
		button.text = pair[1]
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = pair[0] != "leave"
		button.button_pressed = _tab == pair[0]
		var tab: String = pair[0]
		button.pressed.connect(func() -> void:
			if tab == "leave":
				close()
				return
			if tab == "talk":
				_said = w.next_talk()
			_tab = tab
			refresh())
		tabs.add_child(button)
	_box.add_child(tabs)
	match _tab:
		"home", "talk":
			_label(_said, 14, Color.WHITE)
		"shop":
			_shop()
		"quest":
			_quest()


func _shop() -> void:
	var list: Array[Dictionary] = run.witch.visible_stock()
	for i in list.size():
		var entry: Dictionary = list[i]
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s (%d개)" % [run.witch_item_name(entry), int(entry.left)]
		label.custom_minimum_size = Vector2(190, 0)
		var path: String = "res://data/items/%s.tres" % entry.item
		label.tooltip_text = (load(path) as ItemData).description if ResourceLoader.exists(path) else "상인 저주 장신구 표가 생기면 (구현 전)"
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(label)
		for with_blood: bool in [false, true]:
			var button := Button.new()
			var reason: String = run.witch_buy_block(entry, with_blood)
			button.text = ("피 %d" if with_blood else "금화 %d") % int(entry["blood" if with_blood else "gold"]) + ("" if reason == "" else " (%s)" % reason)
			button.disabled = reason != ""
			button.focus_mode = Control.FOCUS_NONE
			var index: int = i
			button.pressed.connect(func() -> void:
				logged.emit(run.witch_buy(index, with_blood))
				refresh())
			row.add_child(button)
		_box.add_child(row)
	_label("팔기 (정가의 %d%%, 창고 · 소지품)" % roundi(run.witch.rules.sell_ratio * 100), 14, Color(1, 1, 1, 0.8))
	var any: bool = false
	for item: String in run.witch.rules.sell_items:
		var count: int = run.witch_holding(item)
		if count <= 0:
			continue
		any = true
		var button := Button.new()
		button.text = "%s %d개 → 금화 %d" % [run.witch_item_name({"item": item}), count, count * run.witch_sell_price(item)]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			logged.emit(run.witch_sell(item))
			refresh())
		_box.add_child(button)
	if not any:
		_label("팔 재료가 없다 (약초 · 뼈 · 늑대 송곳니 · 검은 장미)", 12, Color(1, 1, 1, 0.5))


func _quest() -> void:
	var w: WitchLogic = run.witch
	if not w.quest.is_empty():
		var deadline: String = "" if w.quest.get("chain", false) else (" · %d일 낮까지 넘김" % int(w.quest.deadline))
		_label(run.witch_quest_text() + deadline, 15, Color.WHITE)
		var block: String = run.witch_turn_in_block()
		var options: Array[Dictionary] = w.reward_options()
		if options.is_empty():
			options.append({})
		for i in options.size():
			var button := Button.new()
			var reward: String = reward_text(options[i])
			button.text = ("넘기기" if reward == "" else "넘기고 받기: " + reward) + ("" if block == "" else " (%s)" % block)
			button.disabled = block != ""
			button.focus_mode = Control.FOCUS_NONE
			var choice: int = i
			button.pressed.connect(func() -> void:
				logged.emit(run.witch_turn_in(choice))
				refresh())
			_box.add_child(button)
		return
	if w.offer.is_empty():
		_label("(임시) 늙은 마녀: 오늘은 부탁할 게 없단다. 내일 오렴.", 14, Color.WHITE)
		return
	var rewards: PackedStringArray = []
	var mult: float = w.rules.regular_reward_mult if w.tier() >= 1 else 1.0
	for reward: Dictionary in w.offer.get("rewards", []):
		var scaled: Dictionary = {}
		for key: String in reward:
			scaled[key] = maxi(roundi(int(reward[key]) * mult), 1)
		rewards.append(reward_text(scaled))
	var days: String = "기한 없음" if w.offer.get("chain", false) else ("다음 사냥 밤에 잡아 그 새벽에" if int(w.offer.get("days", 0)) <= 1 else "%d일 안에" % int(w.offer.days))
	_label("의뢰: %s (%s)\n보상: %s" % [w.offer.text, days, " 또는 ".join(rewards) if not rewards.is_empty() else "다음 부탁 · 친분"], 14, Color.WHITE)
	var accept := Button.new()
	accept.text = "받기 (한 번에 1개)"
	accept.focus_mode = Control.FOCUS_NONE
	accept.pressed.connect(func() -> void:
		logged.emit(run.witch_accept())
		refresh())
	_box.add_child(accept)


## 보상 한 묶음 → "치유 물약 2, 금화 40"
func reward_text(reward: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in reward:
		var label: String = {"gold": "금화", "blood": "피", "cursed_trinket": "저주 장신구"}.get(key, "")
		if label == "":
			label = run.witch_item_name({"item": key})
		parts.append("%s %d" % [label, reward[key]])
	return ", ".join(parts)


func _label(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(500, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)
