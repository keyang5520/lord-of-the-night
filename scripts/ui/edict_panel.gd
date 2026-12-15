class_name EdictPanel
extends RefCounted
## 「칙령 제단」 (cards.md 2장, C-113): 박쥐 심장 문양에서 붉은 선으로 이어진 칸 6개 (위 3 · 아래 3) · 태그 칩 · 설명 칸 · 서랍 카드 줄.
## 해 질 녘 화면과 낮 영주 메뉴 「칙령」 창이 같이 씀 (웹으로 치면 두 페이지가 같이 쓰는 컴포넌트).
## 바꾸면 바로 반영: 영지 TerritoryLogic.edict_set은 RunState.edict_set과 같은 객체라 낮 칙령은 그 순간부터 효과.
## state: {"pick": 고른 카드 (칙령 id / "decree:…"), "from": "altar" · "drawer"}. refresh: 바꾼 뒤 다시 그리기
## 칸 순서 = 위 줄 왼쪽 → 오른쪽 → 아래 줄 왼쪽 → 오른쪽 (run.edicts 순서, 거울 칙령의 「왼쪽 칸」도 이 순서)

# ── 위치 · 크기 표 (배경 그림이 바뀌면 여기만 고침) ─────────────
const ALTAR_SIZE: Vector2 = Vector2(540, 300)
const CARD_SIZE: Vector2 = Vector2(84, 116)
const ART_HEIGHT: float = 44.0
## 칸 6개의 왼쪽 위 (제단 안 좌표)
const SLOT_POS: Array[Vector2] = [Vector2(78, 14), Vector2(228, 14), Vector2(378, 14), Vector2(78, 170), Vector2(228, 170), Vector2(378, 170)]
## 박쥐 심장 문양 가운데 (선이 시작하는 점)
const HEART_POS: Vector2 = Vector2(270, 150)
## 촛불 자리
const CANDLES: Array[Vector2] = [Vector2(26, 150), Vector2(514, 150)]
# ── 그림 자리 (없으면 도형 · 아이콘 · 글자, screens.md 「그림 자리」) ──
const BG_PATH: String = "res://assets/ui/altar/background.png"
const SLOT_EMPTY_PATH: String = "res://assets/ui/altar/slot_empty.png"
const SLOT_LOCKED_PATH: String = "res://assets/ui/altar/slot_locked.png"
const TITLE_PATH: String = "res://assets/ui/altar/title.png"
const EDICT_ART_PATH: String = "res://assets/ui/edicts/%s.png"

const GOLD: Color = Color(1.0, 0.85, 0.5)
const GRADE_NAMES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
## 태그 칩 색 (보너스가 켜졌을 때)
const TAG_COLORS: Dictionary = {"blood": Color(0.6, 0.1, 0.14), "prosperity": Color(0.55, 0.42, 0.15), "shadow": Color(0.3, 0.22, 0.45), "dominion": Color(0.5, 0.35, 0.1)}


static func build(box: Container, run: RunState, state: Dictionary, refresh: Callable) -> void:
	var pick: String = String(state.get("pick", ""))
	var from: String = String(state.get("from", ""))
	if pick != "" and not (run.edicts.has(pick) or run.edict_set.drawer.has(pick)):
		pick = ""
		state.clear()
	# 제목
	var title_tex: Texture2D = CardTile.art(TITLE_PATH)
	if title_tex != null:
		var title_pic := TextureRect.new()
		title_pic.name = "AltarTitle"
		title_pic.texture = title_tex
		title_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		box.add_child(title_pic)
	else:
		var title: Label = _label(box, "칙령 제단", 18, GOLD)
		title.name = "AltarTitle"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 제단 (칸 6개)
	var altar := Altar.new()
	altar.name = "EdictSlots"
	altar.custom_minimum_size = ALTAR_SIZE
	altar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var open: int = run.edict_slots()
	for i in SLOT_POS.size():
		altar.states.append("card" if i < run.edicts.size() else ("empty" if i < open else "locked"))
	box.add_child(altar)
	for i in SLOT_POS.size():
		var at: Vector2 = SLOT_POS[i]
		if i < run.edicts.size():
			var card_id: String = run.edicts[i]
			var card: CardTile = edict_card(run, card_id, "Edict_", true, pick == card_id)
			card.position = at
			card.pressed.connect(func() -> void:
				if pick != "" and from == "drawer":
					run.equip_edict(pick, card_id)
					state.clear()
				elif pick != "" and from == "altar" and pick != card_id:
					run.place_edict(pick, i)
					state.clear()
				elif pick == card_id:
					state.clear()
				else:
					state["pick"] = card_id
					state["from"] = "altar"
				refresh.call())
			altar.add_child(card)
		elif i < open:
			var slot := Button.new()
			slot.name = "Slot_%d" % i
			slot.focus_mode = Control.FOCUS_NONE
			slot.flat = true
			slot.position = at
			slot.size = CARD_SIZE
			slot.text = "+" if pick != "" else ""
			slot.add_theme_font_size_override("font_size", 22)
			slot.add_theme_color_override("font_color", GOLD)
			var empty_tex: Texture2D = CardTile.art(SLOT_EMPTY_PATH)
			if empty_tex != null:
				slot.icon = empty_tex
				slot.expand_icon = true
			var index: int = i
			slot.pressed.connect(func() -> void:
				if pick != "" and from == "drawer":
					run.equip_edict(pick)
					state.clear()
				elif pick != "" and from == "altar":
					run.place_edict(pick, index)
					state.clear()
				refresh.call())
			altar.add_child(slot)
		else:
			var locked_tex: Texture2D = CardTile.art(SLOT_LOCKED_PATH)
			var lock: Control
			if locked_tex != null:
				var pic := TextureRect.new()
				pic.texture = locked_tex
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				lock = pic
			else:
				var mark := Label.new()
				mark.text = "🔒"
				mark.add_theme_font_size_override("font_size", 24)
				mark.modulate = Color(1, 1, 1, 0.55)
				mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				lock = mark
			lock.name = "SlotLocked_%d" % i
			lock.position = at
			lock.size = CARD_SIZE
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			altar.add_child(lock)
	# 태그 칩 4개
	var counts: Dictionary = run.edict_tag_counts()
	var tags := HBoxContainer.new()
	tags.name = "EdictTags"
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", 6)
	for tag: String in CardData.TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		var level: int = run.edict_tag_level(tag)
		var chip: PanelContainer = CardTile.chip(tag_chip_text(tag, n, level), TAG_COLORS[tag] if level > 0 else Color(0.22, 0.2, 0.24), 12)
		chip.name = "TagChip_" + tag
		tags.add_child(chip)
	box.add_child(tags)
	# 설명 칸
	if pick != "":
		box.add_child(_info_box(run, pick, from, state, refresh))
	# 서랍
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var drawer_title: Label = _label(head, "서랍 %d / %d" % [run.edict_set.drawer.size(), run.drawer_slots()], 14, GOLD)
	drawer_title.name = "DrawerTitle"
	drawer_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	drawer_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cost: int = run.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		buy.focus_mode = Control.FOCUS_NONE
		var have: int = run.territory.blood if run.territory != null else run.blood
		buy.text = "서재: 서랍 넓히기 (피 %d)" % cost
		buy.tooltip_text = "서랍 %d → %d칸 (가진 피 %d)" % [run.drawer_slots(), run.drawer_slots() + 1, have]
		buy.disabled = have < cost
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.pressed.connect(func() -> void:
			run.buy_drawer_slot()
			refresh.call())
		head.add_child(buy)
	box.add_child(head)
	var drawer := HFlowContainer.new()
	drawer.name = "EdictDrawer"
	drawer.add_theme_constant_override("h_separation", 6)
	drawer.add_theme_constant_override("v_separation", 14)
	var pad := MarginContainer.new()  # ★이 카드 위에 걸쳐서 위 여백
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_child(drawer)
	for entry: String in run.edict_set.drawer:
		var tile: CardTile
		if EdictSet.is_decree(entry):
			var decree_id: String = entry.trim_prefix(EdictSet.DECREE_PREFIX)
			var decree: Dictionary = run.plan.decrees.get(decree_id, {})
			tile = CardTile.create().setup({"id": decree_id, "name_prefix": "Decree_", "star": 0, "size": CARD_SIZE, "art_height": ART_HEIGHT,
				"art_text": "📢", "name": String(decree.get("name", decree_id)), "bottom_left": "포고", "pressed": pick == entry})
		else:
			tile = edict_card(run, entry, "Drawer_", false, pick == entry)
		var key: String = entry
		tile.pressed.connect(func() -> void:
			if pick == key:
				state.clear()
			else:
				state["pick"] = key
				state["from"] = "drawer"
			refresh.call())
		drawer.add_child(tile)
	box.add_child(pad)
	if run.decree_night_minutes > 0:
		_label(box, "야간 행군령: 오늘 밤 +%d분" % run.decree_night_minutes, 13, Color(0.7, 0.85, 1.0))


## 칙령 카드 한 장 (CardTile): ★ = 등급 · 그림 (assets/ui/edicts/<id>.png, 없으면 태그 아이콘) · 이름 (+) · 태그 · ☀/☾
static func edict_card(run: RunState, card_id: String, prefix: String, equipped: bool, picked: bool) -> CardTile:
	var card: CardData = RunState.load_edict(card_id)
	var tag_icons: String = ""
	if card != null:
		for tag: String in card.tags:
			tag_icons += String(CardData.TAG_ICONS.get(tag, ""))
	return CardTile.create().setup({"id": card_id, "name_prefix": prefix, "star": clampi(int(card.grade), 1, 4) if card != null else 1,
		"size": CARD_SIZE, "art_height": ART_HEIGHT, "art": CardTile.art(EDICT_ART_PATH % card_id),
		"art_text": tag_icons.left(2) if tag_icons != "" else "📜", "name": card.display_name if card != null else card_id,
		"plus": run.edict_set.is_plus(card_id), "bottom_left": tag_icons, "bottom_right": card.when_icon() if card != null else "",
		"glow": equipped, "pressed": picked})


## 태그 칩 글: 「🩸 피 3 · 다음 4 · 2장 ✓」 / 「⚒ 번영 0 / 2」 / 「🩸 피 6 · 6장 ✓」
static func tag_chip_text(tag: String, n: int, level: int) -> String:
	var head: String = "%s %s %d" % [CardData.TAG_ICONS[tag], CardData.TAG_NAMES[tag], n]
	if level == 0:
		return "%s / 2" % head
	if level >= 6:
		return "%s · 6장 ✓" % head
	return "%s · 다음 %d · %d장 ✓" % [head, level + 2, level]


## 설명 칸: 이름 · 등급 · 태그 · ☀/☾ · 효과 + 할 일
static func _info_box(run: RunState, pick: String, from: String, state: Dictionary, refresh: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "EdictInfo"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.06, 0.08, 0.95)
	style.border_color = Color(GOLD, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var inner := VBoxContainer.new()
	panel.add_child(inner)
	if EdictSet.is_decree(pick):
		var decree_id: String = pick.trim_prefix(EdictSet.DECREE_PREFIX)
		var decree: Dictionary = run.plan.decrees.get(decree_id, {})
		_label(inner, "📢 %s · 포고 (한 번 쓰면 사라짐)" % decree.get("name", decree_id), 14, GOLD)
		_label(inner, String(decree.get("text", "")), 12, Color(0.9, 0.88, 0.85))
		var use := Button.new()
		use.name = "DecreeUse"
		use.text = "포고 쓰기"
		use.focus_mode = Control.FOCUS_NONE
		use.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		use.pressed.connect(func() -> void:
			var said: String = run.use_decree(decree_id)
			if said != "" and run.territory != null:
				run.territory.castle.lines.append(said)
			state.clear()
			refresh.call())
		inner.add_child(use)
		return panel
	var card: CardData = RunState.load_edict(pick)
	if card != null:
		_label(inner, "%s · %s · %s %s" % [edict_name(run, pick), GRADE_NAMES[clampi(int(card.grade), 0, 4)], card.tag_text(), card.when_icon()], 14, GOLD)
		_label(inner, card.effect_text, 12, Color(0.9, 0.88, 0.85))
	if from == "drawer":
		_label(inner, "바꿀 칸을 누르세요 (빈 칸이면 그대로 장착)", 12, Color(1.0, 0.75, 0.5))
	else:
		var row := HBoxContainer.new()
		var off := Button.new()
		off.name = "EdictUnequip"
		off.text = "장착 해제"
		off.focus_mode = Control.FOCUS_NONE
		off.disabled = run.edict_set.drawer.size() >= run.drawer_slots()
		off.tooltip_text = "서랍이 가득 찼어요" if off.disabled else "서랍으로"
		off.pressed.connect(func() -> void:
			run.unequip_edict(pick)
			state.clear()
			refresh.call())
		row.add_child(off)
		_label(row, "  다른 제단 칸을 누르면 자리 바꿈", 12, Color(1, 1, 1, 0.6))
		inner.add_child(row)
	return panel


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


## 제단 바탕: 배경 그림이 있으면 그것, 없으면 돌판 · 촛불 · 박쥐 심장 문양 (단색 도형). 선은 늘 그림
## (열린 칸 = 붉은 선, 안 열린 칸 = 흐린 점선, 빈 칸 = 점선 테두리)
class Altar:
	extends Control
	var states: Array[String] = []

	func _draw() -> void:
		var bg: Texture2D = CardTile.art(BG_PATH)
		if bg != null:
			draw_texture_rect(bg, Rect2(Vector2.ZERO, ALTAR_SIZE), false)
		else:
			draw_rect(Rect2(Vector2.ZERO, ALTAR_SIZE), Color(0.12, 0.1, 0.12))
			draw_rect(Rect2(Vector2.ZERO, ALTAR_SIZE), Color(0.3, 0.24, 0.22), false, 2.0)
			for c: Vector2 in CANDLES:
				draw_rect(Rect2(c + Vector2(-5, -6), Vector2(10, 26)), Color(0.85, 0.8, 0.68))
				draw_circle(c + Vector2(0, -12), 5.0, Color(1.0, 0.7, 0.25, 0.9))
				draw_circle(c + Vector2(0, -12), 10.0, Color(1.0, 0.6, 0.2, 0.15))
		for i in states.size():
			var at: Vector2 = SLOT_POS[i]
			var end: Vector2 = at + Vector2(CARD_SIZE.x / 2.0, CARD_SIZE.y if at.y < HEART_POS.y else 0.0)
			if states[i] == "locked":
				draw_dashed_line(HEART_POS, end, Color(0.6, 0.15, 0.18, 0.35), 2.0, 6.0)
			else:
				draw_line(HEART_POS, end, Color(0.85, 0.1, 0.15, 0.85), 3.0)
			if states[i] == "empty" and CardTile.art(SLOT_EMPTY_PATH) == null:
				_dashed_rect(Rect2(at, CARD_SIZE), Color(0.85, 0.7, 0.45, 0.6))
			elif states[i] == "locked" and CardTile.art(SLOT_LOCKED_PATH) == null:
				_dashed_rect(Rect2(at, CARD_SIZE), Color(1, 1, 1, 0.12))
		if bg == null:  # 박쥐 심장 문양
			var wing: Color = Color(0.45, 0.06, 0.1)
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(-8, -6), HEART_POS + Vector2(-62, -14), HEART_POS + Vector2(-48, 0),
				HEART_POS + Vector2(-56, 10), HEART_POS + Vector2(-34, 4), HEART_POS + Vector2(-8, 8)]), wing)
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(8, -6), HEART_POS + Vector2(62, -14), HEART_POS + Vector2(48, 0),
				HEART_POS + Vector2(56, 10), HEART_POS + Vector2(34, 4), HEART_POS + Vector2(8, 8)]), wing)
			draw_circle(HEART_POS + Vector2(-6, -3), 9.0, Color(0.8, 0.08, 0.14))
			draw_circle(HEART_POS + Vector2(6, -3), 9.0, Color(0.8, 0.08, 0.14))
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(-14, 0), HEART_POS + Vector2(14, 0), HEART_POS + Vector2(0, 16)]), Color(0.8, 0.08, 0.14))

	func _dashed_rect(r: Rect2, c: Color) -> void:
		draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), c, 2.0, 6.0)
		draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, c, 2.0, 6.0)
		draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), c, 2.0, 6.0)
		draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, c, 2.0, 6.0)
