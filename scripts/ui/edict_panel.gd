class_name EdictPanel
extends RefCounted
## 「칙령 제단」 (cards.md 2장, C-113 · C-221 · C-295): 폐허 성당 그림 한 장 위에
## 왼쪽 = 돌 제단의 칸 6개 (위 3 = 전투 칸 · 아래 3 = 영지 칸, C-297), 오른쪽 = 나무 서랍장 (3 × 2), 아래 계단 = 태그 네 칸. 그림 밑에 설명 칸 (늘 자리가 있음).
## 해 질 녘 화면과 낮 영주 메뉴 「칙령」 창이 같이 씀 (웹으로 치면 두 페이지가 같이 쓰는 컴포넌트). 낮에도 어두운 색 (피의 제단이라, C-295).
## 바꾸면 바로 반영: 영지 TerritoryLogic.edict_set은 RunState.edict_set과 같은 객체라 낮 칙령은 그 순간부터 효과.
## state: {"pick": 고른 카드 (칙령 id / "decree:…"), "from": "altar" · "drawer"}. refresh: 바꾼 뒤 다시 그리기
## 칸 순서 = 줄마다 왼쪽 → 오른쪽 (EdictSet.battle · home 순서, 거울 칙령의 「왼쪽 칸」도 그 줄 안에서)

# ── 위치 · 크기 표 (배경 그림이 바뀌면 여기만 고침. 그림은 tools/building_art/altar_art.py, 한 칸 = 화면 3픽셀) ──
const DOT: int = 3
const ALTAR_SIZE: Vector2 = Vector2(900, 390)
const CARD_SIZE: Vector2 = Vector2(108, 117)
const ART_HEIGHT: float = 48.0
## 한 쪽의 칸 수 · 고른 카드가 못 들어가는 줄의 어두움 (C-297)
const SLOTS_PER_SIDE: int = 3
const DIM: float = 0.45
## 줄 이름 판 (전투 · 영지)
const ROW_LABEL: Array[Rect2] = [Rect2(14, 134, 42, 24), Rect2(14, 260, 42, 24)]
## 제단 칸 6개 · 서랍 6칸의 왼쪽 위
const SLOT_POS: Array[Vector2] = [Vector2(69, 87), Vector2(198, 87), Vector2(327, 87), Vector2(69, 231), Vector2(198, 231), Vector2(327, 231)]
const DRAWER_POS: Array[Vector2] = [Vector2(531, 87), Vector2(648, 87), Vector2(765, 87), Vector2(531, 231), Vector2(648, 231), Vector2(765, 231)]
## 칸 틀은 카드보다 둘레 3칸씩 큼
const FRAME: Vector2 = Vector2(9, 9)
## 글자 판: 제단 가운데 「전투 n / n · 영지 n / n」 · 서랍장 처마 「서랍」 · 계단의 태그 줄
const PLATE: Rect2 = Rect2(156, 45, 195, 27)
const DRAWER_HEAD: Rect2 = Rect2(522, 45, 360, 24)
const TAG_ROW: Rect2 = Rect2(9, 360, 882, 27)
## 촛불 (심지 위, 그림 칸)
const FLAMES: Array[Vector2] = [Vector2(498, 276), Vector2(6, 291), Vector2(720, 12), Vector2(732, 21)]
# ── 그림 ──
const ART_PATH: String = "res://assets/ui/altar/%s.png"
const EDICT_ART_PATH: String = "res://assets/ui/edicts/%s.png"

const GOLD: Color = Color(1.0, 0.85, 0.5)
const BRONZE: Color = Color("95583b")
const DARK: Color = Color("1e1220")
const GRADE_NAMES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
## 글 크기 (C-221, 일지 창과 같은 규칙): 고른 카드 이름 · 묶음 제목 · 본문. 13 아래로 줄이지 않음
const BIG: int = 17
const ROW: int = 15
const BODY: int = 14
const TAG: int = 13
const INFO_HEIGHT: float = 82.0  # 「둘 다」 칙령의 두 줄까지 (창이 안 흔들리게)
## CardData.Slot 순서 → 작은 그림 (칼 = 전투 · 집 = 영지, C-297) · 서랍에서 골랐을 때 안내
const SIDE_MARKS: Array[Array] = [["battle"], ["home"], ["battle", "home"]]
const SIDE_HINTS: Array[String] = ["전투 칸에 넣을 수 있어요", "영지 칸에 넣을 수 있어요", "어느 칸이든 넣을 수 있어요"]
## 태그 칩 색 (보너스가 켜졌을 때)
const TAG_COLORS: Dictionary = {"blood": Color(0.6, 0.1, 0.14), "prosperity": Color(0.55, 0.42, 0.15), "shadow": Color(0.3, 0.22, 0.45), "dominion": Color(0.5, 0.35, 0.1)}

static var _pixels: Dictionary = {}


## 제단 도트 그림: 3배로 키워 둠 (필터를 안 바꿔도 또렷하고, 화면 배율이 바뀌어도 안 깨짐)
static func pixel(id: String) -> Texture2D:
	if not _pixels.has(id):
		var img: Image = CardTile.art(ART_PATH % id).get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(img.get_width() * DOT, img.get_height() * DOT, Image.INTERPOLATE_NEAREST)
		_pixels[id] = ImageTexture.create_from_image(img)
	return _pixels[id]


## 창 바탕 · 머리 띠 (낮 영주 메뉴 창)
static func window_style() -> StyleBox:
	return CozyTheme.tile(MoonTheme.PARCH, BRONZE, 10.0)


static func band_style() -> StyleBox:
	var style: StyleBoxTexture = CozyTheme.tile(MoonTheme.HEAD, Color("8a2040"), 3.0)
	style.content_margin_left = 10.0
	return style


## with_title: 제목 줄을 여기서 그릴지 (낮 영주 메뉴 창은 머리 띠에 제목이 있어서 false)
static func build(box: Container, run: RunState, state: Dictionary, refresh: Callable, with_title: bool = true) -> void:
	var pick: String = String(state.get("pick", ""))
	var from: String = String(state.get("from", ""))
	if pick != "" and not (run.spoils.edicts.has(pick) or run.spoils.edict_set.drawer.has(pick)):
		pick = ""
		state.clear()
	if with_title:
		var title: Label = _label(box, "칙령 제단", 18, GOLD)
		title.name = "AltarTitle"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var altar := Altar.new()
	altar.name = "EdictSlots"
	altar.custom_minimum_size = ALTAR_SIZE
	altar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(altar)
	_altar_slots(altar, run, state, refresh, pick, from)
	_drawer_slots(altar, run, state, refresh, pick)
	altar.add_child(_tag_row(run))
	box.add_child(_info_box(run, pick, from, state, refresh))
	if run.decree_night_minutes > 0:
		_label(box, "야간 행군령: 오늘 밤 +%d분" % run.decree_night_minutes, BODY, Color(0.7, 0.85, 1.0))


## 왼쪽 제단 (C-297): 위 줄 = 전투 칸 · 아래 줄 = 영지 칸. 가운데 판 「전투 n / n · 영지 n / n」 · 왼쪽 기둥의 줄 이름
## 낀 칸 = 청동 틀 · 빈 칸 = 붉은 빛 · 안 열린 칸 = 자물쇠 (줄마다 오른쪽부터). 고른 카드가 못 들어가는 줄은 어둡게
static func _altar_slots(altar: Altar, run: RunState, state: Dictionary, refresh: Callable, pick: String, from: String) -> void:
	var plate: HBoxContainer = _head(altar, PLATE, "전투", _count(run, CardData.Slot.BATTLE))
	_plain(plate, "· 영지", ROW, MoonTheme.INK)
	_plain(plate, _count(run, CardData.Slot.HOME), ROW, GOLD)
	plate.name = "EdictPlate"
	plate.alignment = BoxContainer.ALIGNMENT_CENTER
	var picked_edict: bool = pick != "" and not EdictSet.is_decree(pick)
	for side: CardData.Slot in EdictSet.SIDES:
		var row: Array[String] = run.spoils.edict_set.cells(side)
		var fits: bool = picked_edict and EdictSet.sides_for(pick).has(side)
		var tone: Color = Color.WHITE if fits or not picked_edict else Color(DIM, DIM, DIM)
		_row_label(altar, side).modulate = tone
		for k in SLOTS_PER_SIDE:
			var i: int = int(side) * SLOTS_PER_SIDE + k
			var at: Vector2 = SLOT_POS[i]
			var open: bool = k < run.spoils.edict_slots_of(side)
			var frame: TextureRect = _pic(altar, "slot_on" if k < row.size() else ("slot_empty" if open else "slot_locked"), at - FRAME)
			frame.name = "Frame_%d" % i if k < row.size() or open else "SlotLocked_%d" % i
			frame.modulate = tone
			if k < row.size():
				var card_id: String = row[k]
				var card: CardTile = edict_card(run, card_id, "Edict_", pick == card_id)
				card.position = at
				card.modulate = tone
				card.pressed.connect(func() -> void:
					if pick == card_id or (from == "drawer" and run.spoils.equip_edict(pick, card_id)) or (from == "altar" and run.spoils.place_edict(pick, side, k)):
						state.clear()
					else:  # 고른 것이 없거나 다른 쪽 카드 → 그 카드를 고름
						state["pick"] = card_id
						state["from"] = "altar"
					refresh.call())
				altar.add_child(card)
			elif open:
				if fits or not picked_edict:
					altar.glows.append(_pic(altar, "slot_empty_glow", at - FRAME))
				var slot := Button.new()
				slot.name = ("Slot_%d" if fits or not picked_edict else "SlotOff_%d") % i
				slot.focus_mode = Control.FOCUS_NONE
				for state_name: String in ["normal", "hover", "pressed"]:
					slot.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
				slot.position = at
				slot.size = CARD_SIZE
				slot.text = "+" if fits else ""
				slot.add_theme_font_size_override("font_size", 28)
				for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
					slot.add_theme_color_override(color_name, GOLD)
				slot.pressed.connect(func() -> void:
					if not fits:
						return
					if from == "drawer":
						run.spoils.equip_edict(pick, "", side)
					else:
						run.spoils.place_edict(pick, side, k)
					state.clear()
					refresh.call())
				altar.add_child(slot)


static func _count(run: RunState, side: CardData.Slot) -> String:
	return "%d / %d" % [run.spoils.edict_set.cells(side).size(), run.spoils.edict_slots_of(side)]


## 줄 이름 「전투」 · 「영지」: 왼쪽 기둥의 작은 어두운 판 (두 줄의 세로 가운데, 촛불 옆)
static func _row_label(altar: Altar, side: CardData.Slot) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = "RowLabel_%d" % int(side)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _box_style(DARK, 2.0))
	chip.position = ROW_LABEL[side].position
	chip.size = ROW_LABEL[side].size
	altar.add_child(chip)
	_plain(chip, CardData.SIDE_NAMES[side], TAG, MoonTheme.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return chip


## 태그 네 칸 (제단 앞 계단): 같은 너비, 보너스가 켜진 태그는 색이 참
static func _tag_row(run: RunState) -> HBoxContainer:
	var counts: Dictionary = run.spoils.edict_tag_counts()
	var tags := HBoxContainer.new()
	tags.name = "EdictTags"
	tags.position = TAG_ROW.position
	tags.size = TAG_ROW.size
	tags.add_theme_constant_override("separation", 6)
	for tag: String in CardData.TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		var level: int = run.spoils.edict_tag_level(tag)
		var chip := PanelContainer.new()
		chip.name = "TagChip_" + tag
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", _box_style(TAG_COLORS[tag] if level > 0 else DARK, 1.0))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 5)
		chip.add_child(row)
		row.add_child(_mark(tag))
		_plain(row, tag_chip_text(tag, n, level), BODY, Color.WHITE if level > 0 else MoonTheme.INK2)
		tags.add_child(chip)
	return tags


## 오른쪽 서랍장: 처마에 「서랍 n / n」 + 넓히기 단추, 칸 6개 (빈 칸은 배경 그림 그대로, 아직 안 넓힌 칸은 닫힌 문)
static func _drawer_slots(altar: Altar, run: RunState, state: Dictionary, refresh: Callable, pick: String) -> void:
	var head: HBoxContainer = _head(altar, DRAWER_HEAD, "서랍", "%d / %d" % [run.spoils.edict_set.drawer.size(), run.spoils.drawer_slots()])
	var count: Label = head.get_child(1)
	count.name = "DrawerTitle"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cost: int = run.spoils.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		var have: int = run.territory.blood if run.territory != null else run.blood
		buy.text = "한 칸 넓히기 · 피 %d" % cost
		buy.tooltip_text = "서랍 %d → %d칸 (가진 피 %d)" % [run.spoils.drawer_slots(), run.spoils.drawer_slots() + 1, have]
		buy.disabled = have < cost
		_style_button(buy, 1.0)
		buy.add_theme_font_size_override("font_size", TAG)
		buy.custom_minimum_size = Vector2(140, 24)
		buy.pressed.connect(func() -> void:
			run.spoils.buy_drawer_slot()
			refresh.call())
		head.add_child(buy)
	for i in run.spoils.edict_set.drawer.size():
		var entry: String = run.spoils.edict_set.drawer[i]
		var tile: CardTile
		if EdictSet.is_decree(entry):
			var decree_id: String = entry.trim_prefix(EdictSet.DECREE_PREFIX)
			var decree: Dictionary = run.plan.decrees.get(decree_id, {})
			tile = CardTile.create().setup({"id": decree_id, "name_prefix": "Decree_", "star": 0, "size": CARD_SIZE, "art_height": ART_HEIGHT, "name_size": TAG,
				"art": pixel("sigil_decree"), "name": String(decree.get("name", decree_id)), "bottom_left": "  포고", "pressed": pick == entry,
				"skin": pixel("card_0"), "skin_on": pixel("card_0_on")})
		else:
			tile = edict_card(run, entry, "Drawer_", pick == entry)
		tile.pressed.connect(func() -> void:
			if pick == entry:
				state.clear()
			else:
				state["pick"] = entry
				state["from"] = "drawer"
			refresh.call())
		tile.position = DRAWER_POS[i]
		altar.add_child(tile)
	for i in range(run.spoils.drawer_slots(), DRAWER_POS.size()):
		_pic(altar, "drawer_locked", DRAWER_POS[i]).name = "DrawerLocked_%d" % i


## 칙령 카드 한 장 (CardTile): ★ = 등급 · 바탕 = 등급 색 석판 · 그림 (assets/ui/edicts/<id>.png, 없으면 태그 문양) · 이름 (+) · 아래 작은 그림 = 태그 · 끼우는 쪽
static func edict_card(run: RunState, card_id: String, prefix: String, picked: bool) -> CardTile:
	var card: CardData = Spoils.load_edict(card_id)
	var tag: String = card.tags[0] if card != null and not card.tags.is_empty() else "decree"
	var grade: int = clampi(int(card.grade), 1, 4) if card != null else 1
	var own: Texture2D = CardTile.art(EDICT_ART_PATH % card_id)
	var tile: CardTile = CardTile.create().setup({"id": card_id, "name_prefix": prefix, "star": grade, "size": CARD_SIZE, "art_height": ART_HEIGHT, "name_size": TAG,
		"art": own if own != null else pixel("sigil_" + tag), "name": card.display_name if card != null else card_id,
		"plus": run.spoils.edict_set.is_plus(card_id), "pressed": picked, "skin": pixel("card_%d" % grade), "skin_on": pixel("card_%d_on" % grade)})
	if card != null:
		if tag != "decree":
			_pic(tile, "tiny_" + tag, Vector2(9, 87))
		var marks: Array = SIDE_MARKS[card.side]
		for k in marks.size():
			_pic(tile, "tiny_" + String(marks[k]), Vector2(CARD_SIZE.x - 30 - 21 * (marks.size() - 1 - k), 87))
	return tile


## 태그 칩 글 (앞의 작은 그림은 따로): 「피 3 · 다음 4 · 2장 ✓」 / 「번영 0 / 2」 / 「피 6 · 6장 ✓」
static func tag_chip_text(tag: String, n: int, level: int) -> String:
	var head: String = "%s %d" % [CardData.TAG_NAMES[tag], n]
	if level == 0:
		return "%s / 2" % head
	if level >= 6:
		return "%s · 6장 ✓" % head
	return "%s · 다음 %d · %d장 ✓" % [head, level + 2, level]


## 설명 칸: 왼쪽 = 이름 · 등급 · 태그 · 끼우는 쪽 + 효과 (「둘 다」 칙령은 쪽마다 한 줄, 낀 쪽만 밝게), 오른쪽 = 할 일 단추. 고른 카드가 없으면 쓰는 법 한 줄 (이름 EdictHint)
static func _info_box(run: RunState, pick: String, from: String, state: Dictionary, refresh: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "EdictInfo" if pick != "" else "EdictHint"
	panel.custom_minimum_size = Vector2(0, INFO_HEIGHT)
	panel.add_theme_stylebox_override("panel", _box_style(MoonTheme.HEAD if pick != "" else DARK, 6.0))
	if pick == "":
		var empty: bool = run.spoils.edicts.is_empty() and run.spoils.edict_set.drawer.is_empty()
		var hint: Label = _label(panel, "아직 칙령이 없어요. 밤 사냥에서 돌아오면 전리품으로 고를 수 있어요." if empty else "카드를 누르면 효과가 여기에 보여요.", BODY, Color(1, 1, 1, 0.7))
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF  # 처음 열 때 폭 0으로 재어져 창이 커지지 않게
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return panel
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(620, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 6)
	row.add_child(words)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	words.add_child(head)
	var act := VBoxContainer.new()
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	act.add_theme_constant_override("separation", 4)
	row.add_child(act)
	if EdictSet.is_decree(pick):
		var decree_id: String = pick.trim_prefix(EdictSet.DECREE_PREFIX)
		var decree: Dictionary = run.plan.decrees.get(decree_id, {})
		_name(head, String(decree.get("name", decree_id)))
		_tag(head, "포고 · 한 번 쓰면 사라짐", CardTile.STAR_COLORS[0])
		_label(words, String(decree.get("text", "")), BODY, Color.WHITE).custom_minimum_size.x = 620
		var use: Button = _act_button("DecreeUse", "포고 쓰기")
		use.pressed.connect(func() -> void:
			var said: String = run.spoils.use_decree(decree_id)
			if said != "" and run.territory != null:
				run.territory.castle.lines.append(said)
			state.clear()
			refresh.call())
		act.add_child(use)
		return panel
	var card: CardData = Spoils.load_edict(pick)
	if card != null:
		var grade: int = clampi(int(card.grade), 0, 4)
		_name(head, edict_name(run, pick))
		_tag(head, GRADE_NAMES[grade], CardTile.STAR_COLORS[grade])
		for tag: String in card.tags:
			head.add_child(_mark(tag))
			_plain(head, String(CardData.TAG_NAMES.get(tag, tag)), TAG, MoonTheme.INK)
		for mark: String in SIDE_MARKS[card.side]:
			head.add_child(_mark(mark))
		_plain(head, CardData.SIDE_NAMES[card.side], TAG, MoonTheme.INK)
		var worn: CardData.Slot = run.spoils.edict_set.side_of(pick)
		var lines: PackedStringArray = card.effect_text.split(". ") if card.side == CardData.Slot.EITHER else PackedStringArray([card.effect_text])
		if lines.size() > 1:
			words.add_theme_constant_override("separation", 1)
		for i in lines.size():
			var lit: bool = lines.size() == 1 or worn == CardData.Slot.EITHER or int(worn) == i
			var line: Label = _label(words, lines[i], BODY, Color.WHITE if lit else Color(1, 1, 1, 0.45))
			line.name = "EdictEffect_%d" % i
			line.custom_minimum_size.x = 620
	if from == "drawer":
		_aside(act, SIDE_HINTS[card.side] if card != null else "")
	else:
		var off: Button = _act_button("EdictUnequip", "장착 해제")
		off.disabled = run.spoils.edict_set.drawer.size() >= run.spoils.drawer_slots()
		off.tooltip_text = "서랍이 가득 찼어요" if off.disabled else "서랍으로"
		off.pressed.connect(func() -> void:
			run.spoils.unequip_edict(pick)
			state.clear()
			refresh.call())
		act.add_child(off)
		_aside(act, "다른 칸을 누르면 자리 바꿈")
	return panel


# ── 모양 도우미 ───────────────────────────────────────

## 상자 바탕: 도트 모서리 · 청동 테두리 (낮 · 밤 같은 어두운 색)
static func _box_style(bg: Color, margin: float) -> StyleBox:
	return CozyTheme._patch(bg, BRONZE, bg.lightened(0.12), 2, false, margin)


static func _style_button(button: Button, margin: float) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _box_style(Color("5a1830"), margin))
	button.add_theme_stylebox_override("hover", _box_style(Color("8a2040"), margin))
	button.add_theme_stylebox_override("pressed", _box_style(Color("3a1020"), margin))
	button.add_theme_stylebox_override("disabled", _box_style(DARK, margin))
	for look: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(look, Color("fff4dc"))
	button.add_theme_color_override("font_disabled_color", MoonTheme.INK3)


## 그림 하나 (마우스는 그대로 통과)
static func _pic(parent: Node, id: String, at: Vector2) -> TextureRect:
	var pic: TextureRect = _mark_rect(pixel(id))
	pic.position = at
	parent.add_child(pic)
	return pic


## 글 옆 작은 그림 (태그 · 칼 · 집)
static func _mark(id: String) -> TextureRect:
	var pic: TextureRect = _mark_rect(pixel("mini_" + id))
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pic


static func _mark_rect(tex: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## 글자 판: 이름 · 수 (바로 옆)
static func _head(altar: Control, at: Rect2, title: String, count: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = at.position
	row.size = at.size
	row.add_theme_constant_override("separation", 8)
	altar.add_child(row)
	_plain(row, title, ROW, MoonTheme.INK)
	_plain(row, count, ROW, GOLD)
	return row


static func _name(row: Container, text: String) -> void:
	_plain(row, text, BIG, Color.WHITE)


static func _tag(row: Container, text: String, color: Color) -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", MoonTheme.box(color.darkened(0.45), color, 1, 0.0))
	(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 5.0
	(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 5.0
	_plain(chip, text, TAG, Color.WHITE)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)


## 줄바꿈 없는 짧은 글 (가로 줄 안)
static func _plain(row: Container, text: String, font_size: int, color: Color) -> Label:
	var label: Label = _label(row, text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


static func _aside(box: Container, text: String) -> void:
	var label: Label = _plain(box, text, TAG, Color(1, 1, 1, 0.6))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _act_button(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	_style_button(button, 6.0)
	button.custom_minimum_size = Vector2(150, 34)
	button.add_theme_font_size_override("font_size", ROW)
	return button


static func edict_name(run: RunState, card_id: String) -> String:
	var card: CardData = Spoils.load_edict(card_id)
	return (card.display_name if card != null else card_id) + (" +" if run.spoils.edict_set.is_plus(card_id) else "")


static func _label(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


## 배경 그림 + 살아 있는 것: 촛불 흔들림 · 빈 칸의 붉은 빛이 천천히 밝아졌다 어두워짐
class Altar:
	extends Control
	var glows: Array[TextureRect] = []
	var _time: float = 0.0
	var _beat: int = 0

	func _process(delta: float) -> void:
		_time += delta
		for glow: TextureRect in glows:
			glow.modulate.a = 0.7 + 0.3 * sin(_time * 2.4)
		var beat: int = int(_time * 5.0)
		if beat != _beat:
			_beat = beat
			queue_redraw()

	func _draw() -> void:
		draw_texture(EdictPanel.pixel("background"), Vector2.ZERO)
		for i in FLAMES.size():
			draw_texture(EdictPanel.pixel("flame_%d" % ((_beat + i) % 2)), FLAMES[i])
