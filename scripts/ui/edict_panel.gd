class_name EdictPanel
extends RefCounted
## 칙령 바꾸기 (cards.md 2장, C-055 · C-092): 장착 칸 ↔ 서랍, 자리 (거울 칙령은 왼쪽 칸을 복사), 포고 쓰기, 서랍 넓히기, 태그 보너스 진행.
## 해 질 녘 화면과 낮 영주 메뉴 「칙령」 창이 같이 씀 (웹으로 치면 두 페이지가 같이 쓰는 컴포넌트).
## 바꾸면 바로 반영: 영지 TerritoryLogic.edict_set은 RunState.edict_set과 같은 객체라 낮 칙령은 그 순간부터 효과.
## state: {"swap": 칸이 찼을 때 장착하려고 고른 서랍 칙령 id}. refresh: 바꾼 뒤 다시 그리기

static func build(box: Container, run: RunState, state: Dictionary, refresh: Callable) -> void:
	var swap: String = String(state.get("swap", ""))
	_label(box, "칙령 %d / %d칸 · 서랍 %d / %d" % [run.edicts.size(), run.edict_slots(), run.edict_set.drawer.size(), run.drawer_slots()], 16, Color(1.0, 0.85, 0.5))
	var counts: Dictionary = run.edict_tag_counts()
	if not counts.is_empty():
		var parts: PackedStringArray = []
		for tag: String in CardData.TAG_NAMES:
			if counts.has(tag):
				var n: int = int(counts[tag])
				var next: int = 2 if n < 2 else (4 if n < 4 else 6)
				parts.append("%s %d/%d" % [CardData.TAG_NAMES[tag], n, next] if n < 6 else "%s %d ✓" % [CardData.TAG_NAMES[tag], n])
		var tags: Label = _label(box, "태그 보너스: " + " · ".join(parts), 12, Color(0.85, 0.8, 0.7))
		tags.name = "EdictTags"
	if swap != "":
		_label(box, "「%s」와 바꿀 장착 칙령을 누르세요." % edict_name(run, swap), 13, Color(1.0, 0.85, 0.5))
	var slots := HFlowContainer.new()
	slots.name = "EdictSlots"
	for i in run.edicts.size():
		var card_id: String = run.edicts[i]
		var row := HBoxContainer.new()
		var main := Button.new()
		main.name = "Edict_" + card_id
		main.focus_mode = Control.FOCUS_NONE
		main.text = "%d. %s" % [i + 1, edict_name(run, card_id)]
		var card: CardData = RunState.load_edict(card_id)
		main.tooltip_text = "%s %s\n%s" % [card.when_icon(), card.tag_text(), card.effect_text] if card != null else ""
		main.custom_minimum_size = Vector2(150, 32)
		if swap != "":
			main.pressed.connect(func() -> void:
				run.equip_edict(swap, card_id)
				state["swap"] = ""
				refresh.call())
		else:
			main.disabled = run.edict_set.drawer.size() >= run.drawer_slots()
			main.tooltip_text += "\n(누르면 서랍으로)"
			main.pressed.connect(func() -> void:
				run.unequip_edict(card_id)
				refresh.call())
		row.add_child(main)
		for step: int in [-1, 1]:
			var move := Button.new()
			move.text = "◀" if step < 0 else "▶"
			move.focus_mode = Control.FOCUS_NONE
			move.disabled = i + step < 0 or i + step >= run.edicts.size()
			move.pressed.connect(func() -> void:
				run.move_edict(card_id, step)
				refresh.call())
			row.add_child(move)
		slots.add_child(row)
	box.add_child(slots)
	var drawer := HFlowContainer.new()
	drawer.name = "EdictDrawer"
	for entry: String in run.edict_set.drawer:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(150, 32)
		if EdictSet.is_decree(entry):
			var decree_id: String = entry.trim_prefix(EdictSet.DECREE_PREFIX)
			var decree: Dictionary = run.plan.decrees.get(decree_id, {})
			button.name = "Decree_" + decree_id
			button.text = "📢 %s 쓰기" % decree.get("name", decree_id)
			button.tooltip_text = String(decree.get("text", ""))
			button.pressed.connect(func() -> void:
				var said: String = run.use_decree(decree_id)
				if said != "" and run.territory != null:
					run.territory.castle.lines.append(said)
				refresh.call())
		else:
			button.name = "Drawer_" + entry
			button.text = "📜 %s 장착" % edict_name(run, entry)
			var card: CardData = RunState.load_edict(entry)
			button.tooltip_text = card.effect_text if card != null else ""
			button.toggle_mode = true
			button.button_pressed = swap == entry
			button.pressed.connect(func() -> void:
				if run.edicts.size() < run.edict_slots():
					run.equip_edict(entry)
					state["swap"] = ""
				else:
					state["swap"] = "" if swap == entry else entry
				refresh.call())
		drawer.add_child(button)
	var cost: int = run.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		buy.focus_mode = Control.FOCUS_NONE
		var have: int = run.territory.blood if run.territory != null else run.blood
		buy.text = "서재: 서랍 넓히기 (피 %d)" % cost
		buy.tooltip_text = "서랍 %d → %d칸 (가진 피 %d)" % [run.drawer_slots(), run.drawer_slots() + 1, have]
		buy.disabled = have < cost
		buy.pressed.connect(func() -> void:
			run.buy_drawer_slot()
			refresh.call())
		drawer.add_child(buy)
	box.add_child(drawer)
	if run.decree_night_minutes > 0:
		_label(box, "야간 행군령: 오늘 밤 +%d분" % run.decree_night_minutes, 13, Color(0.7, 0.85, 1.0))


static func edict_name(run: RunState, card_id: String) -> String:
	var card: CardData = RunState.load_edict(card_id)
	return (card.display_name if card != null else card_id) + (" +" if run.edict_set.is_plus(card_id) else "")


static func _label(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label
