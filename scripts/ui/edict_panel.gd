class_name EdictPanel
extends RefCounted
## 「칙령」 (cards.md 2장, C-113 · C-221 · C-295): 왼쪽 위 = 돌벽에 걸린 칙령 문서 다섯 자리 (차례 = 왼쪽부터), 그 밑 = 태그 네 칸, 왼쪽 아래 = 가진 칙령 선반 (서랍 6칸),
## 오른쪽 = 고른 칙령을 펼친 양피지 (효과 · 대가 · 걸리는 때 · 태그 모음 효과) + [걸기] / [내리기]. 카드를 두 번 누르면 바로 걸고 내림.
## 해 질 녘 화면과 낮 영주 메뉴 「칙령」 창이 같이 씀 (웹으로 치면 두 페이지가 같이 쓰는 컴포넌트). 낮에도 어두운 돌벽 (C-295).
## 바꾸면 바로 반영: 영지 TerritoryLogic.edict_set은 RunState.edict_set과 같은 객체라 낮 칙령은 그 순간부터 효과.
## state: {"pick": 고른 카드 (칙령 id / "decree:…"), "from": "altar" · "drawer"}. refresh: 바꾼 뒤 다시 그리기
## 칸 순서 = EdictSet.worn 순서 (거울의 「앞 칸」). 걸려 있던 칙령은 하루에 한 장만 내릴 수 있음

# ── 위치 · 크기 표 ──
const DOT: int = 3
## 왼쪽 (벽 + 선반) 폭 · 오른쪽 양피지 폭 · 선반 높이
const LEFT_W: float = 692.0
const PAPER_W: float = 366.0
const SHELF_H: float = 172.0
## 창 높이: 낮 창 · 출발 준비 (아래 띠가 있어 낮음)
const DAY_H: float = 536.0
const DUSK_H: float = 472.0
const CARD_SIZE: Vector2 = Vector2(108, 117)
const ART_HEIGHT: float = 48.0
## 벽에 걸린 문서 (doc.png 40 × 70의 세 배) · 문서 사이
const DOC: Vector2 = Vector2(120, 210)
const DOC_GAP: float = 14.0
const DOC_SLOTS: int = 5
const DRAWER_SLOTS: int = 6
## 못 내리는 카드의 어두움
const DIM: float = 0.45
# ── 그림 ──
const ART_PATH: String = "res://assets/ui/altar/%s.png"
const EDICT_ART_PATH: String = "res://assets/ui/edicts/%s.png"

const GOLD: Color = Color(1.0, 0.85, 0.5)
const BRONZE: Color = Color("95583b")
const DARK: Color = Color("1e1220")
const GRADE_NAMES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
const ROW: int = 15
const TAG: int = 13
## CardData.When 순서 → 작은 그림 (집 = 낮 영지 · 칼 = 밤)
const WHEN_SHORT: Array[String] = ["낮 영지", "밤 사냥", "낮과 밤"]
const WHEN_MARKS: Array[Array] = [["home"], ["battle"], ["home", "battle"]]
## 태그 칩 색 (보너스가 켜졌을 때)
const TAG_COLORS: Dictionary = {"blood": Color(0.6, 0.1, 0.14), "prosperity": Color(0.55, 0.42, 0.15), "shadow": Color(0.3, 0.22, 0.45), "dominion": Color(0.5, 0.35, 0.1)}

## 봉랍 색
const SEAL_COLORS: Dictionary = {"blood": Color("d8324a"), "prosperity": Color("eaa53a"), "shadow": Color("8f6ad0"), "dominion": Color("d0602a")}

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


## with_title: 제목 줄을 여기서 그릴지 (낮 영주 메뉴 창은 머리에 제목이 있어서 false)
static func build(box: Container, run: RunState, state: Dictionary, refresh: Callable, with_title: bool = true) -> void:
	_tidy(run, state)
	if with_title:
		var title: Label = _label(box, "칙령", 18, GOLD)
		title.name = "AltarTitle"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var height: float = DAY_H if CozyTheme.day() else DUSK_H
	var page := HBoxContainer.new()
	page.name = "EdictPage"
	page.add_theme_constant_override("separation", 10)
	page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(page)
	var wall := Wall.new()
	wall.name = "EdictSlots"
	wall.custom_minimum_size = Vector2(LEFT_W, height)
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.add_child(wall)
	_wall_docs(wall, run, state, refresh)
	_tag_row(wall, run)
	_shelf(wall, run, state, refresh)
	page.add_child(_paper(run, state, refresh, height))


## 고른 것이 그새 사라졌으면 잊음
static func _tidy(run: RunState, state: Dictionary) -> void:
	var pick: String = String(state.get("pick", ""))
	if pick != "" and not (run.spoils.edicts.has(pick) or run.spoils.edict_set.drawer.has(pick)):
		state.clear()
	elif pick != "":
		state["from"] = "altar" if run.spoils.edicts.has(pick) else "drawer"


# ── 하는 일 (단추 · 두 번 누르기 · 키가 같이 씀) ──────

## 위 · 아래 키: 걸린 것 → 가진 것 차례로 고름
static func step(run: RunState, state: Dictionary, delta: int) -> void:
	var all: Array = run.spoils.edict_set.worn + run.spoils.edict_set.drawer
	if all.is_empty():
		return
	var at: int = all.find(String(state.get("pick", "")))
	state["pick"] = String(all[posmod(at + delta, all.size()) if at >= 0 else (0 if delta > 0 else all.size() - 1)])
	_tidy(run, state)


## 고른 것의 할 일: 가진 칙령 = 빈 자리에 걸기 · 걸린 칙령 = 내리기 · 포고 = 쓰기. 됐으면 true
static func act(run: RunState, state: Dictionary) -> bool:
	var pick: String = String(state.get("pick", ""))
	if pick == "" or act_block(run, state) != "":
		return false
	if EdictSet.is_decree(pick):
		var said: String = run.spoils.use_decree(pick.trim_prefix(EdictSet.DECREE_PREFIX))
		if said != "" and run.territory != null:
			run.territory.castle.lines.append(said)
		state.clear()
	elif state.get("from") == "altar":
		run.spoils.unequip_edict(pick)
		state["from"] = "drawer"
	else:
		run.spoils.equip_edict(pick)
		state["from"] = "altar"
	return true


## 지금 못 하는 까닭 ("" = 됨)
static func act_block(run: RunState, state: Dictionary) -> String:
	var pick: String = String(state.get("pick", ""))
	if EdictSet.is_decree(pick):
		return ""
	if state.get("from") == "altar":
		if run.spoils.edict_set.drawer.size() >= run.spoils.drawer_slots():
			return "선반이 가득 찼습니다"
		return "" if run.spoils.can_take_down(pick) else "오늘은 이미 한 장 내렸습니다. 내일 내릴 수 있습니다."
	if run.spoils.edict_room():
		return ""
	return "빈 자리가 없습니다. 벽에서 바꿀 칙령을 누르세요." if run.spoils.swap_left() else "빈 자리가 없고, 오늘은 이미 한 장 내렸습니다."


# ── 벽 ────────────────────────────────────────────────

## 걸린 칙령 = 봉인된 문서 · 빈 자리 = 못만 박힌 벽 · 안 열린 자리 = 자물쇠와 여는 법. 가진 칙령을 골랐는데 못 내리는 문서는 어둡게
static func _wall_docs(wall: Wall, run: RunState, state: Dictionary, refresh: Callable) -> void:
	var pick: String = String(state.get("pick", ""))
	var from: String = String(state.get("from", ""))
	var row: Array[String] = run.spoils.edict_set.worn
	var slots: int = run.spoils.edict_slots()
	var called: String = run.spoils.edict_set.title()
	var plate: HBoxContainer = _head(wall, Rect2(18, 10, 400, 28), "걸린 칙령", "%d / %d" % [row.size(), slots])
	plate.name = "EdictPlate"
	if called != "":
		_chip(plate, "「%s」" % called, Color("8a5a14"))
	_swap_plate(wall, run)
	var hanging: bool = from == "drawer" and pick != "" and not EdictSet.is_decree(pick)
	var locks: Array[String] = run.spoils.locked_slots()
	for i in DOC_SLOTS:
		var at: Vector2 = wall.doc_at(i)
		if i < row.size():
			var card_id: String = row[i]
			var doc: Button = _doc(run, card_id, pick == card_id, at)
			if hanging and not run.spoils.edict_room() and not run.spoils.can_take_down(card_id):
				doc.modulate = Color(DIM, DIM, DIM)
			doc.pressed.connect(func() -> void:
				if hanging and not run.spoils.edict_room() and run.spoils.equip_edict(pick, card_id):
					state["from"] = "altar"
				elif from == "altar" and pick != card_id and run.spoils.place_edict(pick, i):
					state.clear()
				else:  # 고른 것이 없거나 오늘은 못 내림 → 그 문서를 펼침
					state["pick"] = card_id
					state["from"] = "altar"
				refresh.call())
			_double(doc, run, {"pick": card_id, "from": "altar"}, state, refresh)
			wall.add_child(doc)
		elif i < slots:
			var slot := Button.new()
			slot.name = "Slot_%d" % i
			slot.focus_mode = Control.FOCUS_NONE
			slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			for state_name: String in ["normal", "hover", "pressed"]:
				slot.add_theme_stylebox_override(state_name, CozyTheme.patch(Color(0, 0, 0, 0.35) if state_name == "normal" else Color(0.5, 0.1, 0.2, 0.5), Color("c83050"), Color(0, 0, 0, 0.2), 2, false, 4.0))
			slot.position = at + Vector2(6, 18)
			slot.size = DOC - Vector2(12, 24)
			slot.text = "+" if pick != "" and not EdictSet.is_decree(pick) else "빈 자리"
			slot.add_theme_font_size_override("font_size", 36 if slot.text == "+" else ROW)
			for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				slot.add_theme_color_override(color_name, GOLD)
			slot.pressed.connect(func() -> void:
				if from == "drawer":
					run.spoils.equip_edict(pick)
				else:
					run.spoils.place_edict(pick, i)
				state.clear()
				refresh.call())
			wall.add_child(slot)
		else:
			var shut := PanelContainer.new()
			shut.name = "SlotLocked_%d" % i
			shut.add_theme_stylebox_override("panel", CozyTheme.patch(Color(0, 0, 0, 0.45), Color("4a3a5c"), Color(0, 0, 0, 0.3), 2, false, 6.0))
			shut.position = at + Vector2(6, 18)
			shut.size = DOC - Vector2(12, 24)
			var col := DayKit.column(6)
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			shut.add_child(col)
			var lock := _mark_rect(pixel("slot_locked"))
			lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock.custom_minimum_size = Vector2(84, 90)
			col.add_child(lock)
			if i - slots < locks.size():
				var how: Label = DayKit.text(locks[i - slots], TAG, MoonTheme.INK, 90.0)
				how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				col.add_child(how)
			wall.add_child(shut)


## 문서 한 장 (이름 Edict_<id>): 태그 문양 · 이름 · 걸리는 때 · 태그 색 봉랍
static func _doc(run: RunState, card_id: String, picked: bool, at: Vector2) -> Button:
	var card: CardData = Spoils.load_edict(card_id)
	var tag: String = card.tags[0] if card != null and not card.tags.is_empty() else "decree"
	var doc := Button.new()
	doc.name = "Edict_" + card_id
	doc.focus_mode = Control.FOCUS_NONE
	doc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	doc.position = at + Vector2(0, -6 if picked else 0)
	doc.size = DOC
	doc.pivot_offset = Vector2(DOC.x / 2.0, 0)
	for look: String in ["normal", "hover", "pressed"]:
		var skin := StyleBoxTexture.new()
		skin.texture = PixelArt.texture("lord", "doc_on" if picked else "doc")
		skin.modulate_color = Color(1.08, 1.08, 1.05) if look == "hover" else Color.WHITE
		doc.add_theme_stylebox_override(look, skin)
	var col := DayKit.column(4)
	col.position = Vector2(14, 34)
	col.size = Vector2(DOC.x - 28, 112)
	doc.add_child(col)
	var own: Texture2D = CardTile.art(EDICT_ART_PATH % card_id)
	var pic: TextureRect = _mark_rect(own if own != null else pixel("sigil_" + tag))
	pic.name = "Art"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(90, 48)
	col.add_child(pic)
	var title: Label = DayKit.text(edict_name(run, card_id), ROW, Color("3a1a20"), DOC.x - 28)
	title.name = "Name"
	title.set_meta("grown", true)  # 「글자 크게」여도 두루마리 안에 들어가게
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 40
	col.add_child(title)
	if card != null:
		var marks := DayKit.row(4)
		marks.alignment = BoxContainer.ALIGNMENT_CENTER
		marks.add_child(DayKit.text(WHEN_SHORT[card.when], TAG, Color("7a4a30")))
		col.add_child(marks)
	var seal := TextureRect.new()
	seal.texture = PixelArt.texture("lord", "seal")
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.size = Vector2(32, 32)
	seal.position = Vector2(DOC.x / 2.0 - 16, DOC.y - 52)
	seal.modulate = Color(SEAL_COLORS.get(tag, Color("b02038")))
	doc.add_child(seal)
	if tag != "decree":
		var mini: TextureRect = _mark_rect(pixel("tiny_" + tag))
		mini.position = seal.position + Vector2(5, 5)
		doc.add_child(mini)
	DayKit.let_through(doc)
	return doc


## 오늘 칙령을 한 장 내렸나
static func _swap_plate(wall: Control, run: RunState) -> void:
	var left: bool = run.spoils.swap_left()
	var chip := PanelContainer.new()
	chip.name = "SwapPlate"
	chip.add_theme_stylebox_override("panel", _box_style(DARK, 4.0))
	chip.tooltip_text = "걸려 있던 칙령은 하루에 한 장만 내릴 수 있습니다. 빈 자리에 거는 것과 자리 옮기기는 언제나 됩니다."
	var side := HBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_END
	side.position = Vector2(LEFT_W - 316, 8)
	side.size = Vector2(300, 32)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(chip)
	wall.add_child(side)
	var line := DayKit.row(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(line)
	_plain(line, "오늘 내릴 수 있는 칙령", TAG, MoonTheme.INK)
	_plain(line, "1장" if left else "없음", ROW, GOLD if left else MoonTheme.INK3)


## 태그 네 칸 (벽 아래 대들보): 걸린 수만큼 점이 참. 모음 효과가 켜지면 색이 참
static func _tag_row(wall: Wall, run: RunState) -> void:
	var counts: Dictionary = run.spoils.edict_tag_counts()
	var tags := HBoxContainer.new()
	tags.name = "EdictTags"
	tags.position = Vector2(12, wall.beam_y() + 3)
	tags.size = Vector2(LEFT_W - 24, 32)
	tags.add_theme_constant_override("separation", 6)
	for tag: String in CardData.TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		var level: int = run.spoils.edict_tag_level(tag)
		var chip := PanelContainer.new()
		chip.name = "TagChip_" + tag
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", _box_style(TAG_COLORS[tag] if level > 0 else DARK, 1.0))
		chip.tooltip_text = "2장 모으면: %s\n3장 모으면 「%s」: %s" % [EdictSet.BONUS[tag].habit, EdictSet.BONUS[tag].title, EdictSet.BONUS[tag].crown]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 5)
		chip.add_child(row)
		row.add_child(side_mark(tag))
		_plain(row, tag_chip_text(tag, n, level), ROW, Color.WHITE if level > 0 else MoonTheme.INK2)
		tags.add_child(chip)
	wall.add_child(tags)


# ── 선반 ──────────────────────────────────────────────

## 가진 칙령 모두: 카드 줄 + 빈 칸 + 아직 안 넓힌 칸 (닫힌 문)
static func _shelf(wall: Wall, run: RunState, state: Dictionary, refresh: Callable) -> void:
	var pick: String = String(state.get("pick", ""))
	var top: float = wall.custom_minimum_size.y - SHELF_H
	var head: HBoxContainer = _head(wall, Rect2(18, top + 8, LEFT_W - 36, 28), "가진 칙령", "%d / %d" % [run.spoils.edict_set.drawer.size(), run.spoils.drawer_slots()])
	var count: Label = head.get_child(1)
	count.name = "DrawerTitle"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cost: int = run.spoils.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		var have: int = run.territory.blood if run.territory != null else run.blood
		buy.text = "한 칸 넓히기 · 피 %d%s" % [cost, " (모자람)" if have < cost else ""]
		buy.tooltip_text = "선반 %d → %d칸 (가진 피 %d)" % [run.spoils.drawer_slots(), run.spoils.drawer_slots() + 1, have]
		buy.disabled = have < cost
		_style_button(buy, 1.0)
		buy.add_theme_font_size_override("font_size", TAG)
		buy.custom_minimum_size = Vector2(150, 26)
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
			state["pick"] = entry
			state["from"] = "drawer"
			refresh.call())
		_double(tile, run, {"pick": entry, "from": "drawer"}, state, refresh)
		tile.position = wall.card_at(i)
		wall.add_child(tile)
	for i in range(run.spoils.drawer_slots(), DRAWER_SLOTS):
		_pic(wall, "drawer_locked", wall.card_at(i)).name = "DrawerLocked_%d" % i
	if run.spoils.edict_set.drawer.is_empty():
		var none: Label = DayKit.text("밤 사냥에서 돌아오면\n전리품으로 칙령을 고를 수 있습니다", ROW, MoonTheme.INK2)
		none.position = wall.card_at(0) + Vector2(10, 34)
		wall.add_child(none)


## 두 번 누르기 = 바로 걸기 · 내리기
static func _double(card: Button, run: RunState, target: Dictionary, state: Dictionary, refresh: Callable) -> void:
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
			state.merge(target, true)
			if act(run, state):
				refresh.call())


## 칙령 카드 한 장 (CardTile): ★ = 등급 · 바탕 = 등급 색 석판 · 그림 (assets/ui/edicts/<id>.png, 없으면 태그 문양) · 이름 (+) · 아래 작은 그림 = 태그 · 걸리는 때
static func edict_card(run: RunState, card_id: String, prefix: String, picked: bool) -> CardTile:
	var card: CardData = Spoils.load_edict(card_id)
	var tag: String = card.tags[0] if card != null and not card.tags.is_empty() else "decree"
	var grade: int = clampi(int(card.grade), 1, 4) if card != null else 1
	var own: Texture2D = CardTile.art(EDICT_ART_PATH % card_id)
	var tile: CardTile = CardTile.create().setup({"id": card_id, "name_prefix": prefix, "star": grade, "size": CARD_SIZE, "art_height": ART_HEIGHT, "name_size": TAG,
		"art": own if own != null else pixel("sigil_" + tag), "name": card.display_name if card != null else card_id,
		"plus": run.spoils.edict_set.is_plus(card_id), "pressed": picked, "skin": pixel("card_%d" % grade), "skin_on": pixel("card_%d_on" % grade)})
	for label: Node in tile.find_children("*", "Label", true, false):
		label.set_meta("grown", true)  # 카드 이름 칸은 크기가 정해져 있음
	if card != null:
		if tag != "decree":
			_pic(tile, "tiny_" + tag, Vector2(9, 87))
		var marks: Array = WHEN_MARKS[card.when]
		for k in marks.size():
			_pic(tile, "tiny_" + String(marks[k]), Vector2(CARD_SIZE.x - 30 - 21 * (marks.size() - 1 - k), 87))
	return tile


## 태그 칩 글 (앞의 작은 그림은 따로): 「피 1 / 2」 / 「피 2 / 3 · 버릇」 / 「피의 군주 3」
static func tag_chip_text(tag: String, n: int, level: int) -> String:
	if level >= EdictSet.TITLE:
		return "「%s」 %d장" % [EdictSet.BONUS[tag].title, n]
	return "%s %d / %d%s" % [CardData.TAG_NAMES[tag], n, EdictSet.TITLE if level > 0 else EdictSet.HABIT, " · 버릇" if level > 0 else ""]


# ── 펼친 양피지 (오른쪽) ──────────────────────────────

## 고른 칙령 하나를 크게. 고른 것이 없으면 (이름 EdictHint) 태그 모음 효과 넷
static func _paper(run: RunState, state: Dictionary, refresh: Callable, height: float) -> PanelContainer:
	var pick: String = String(state.get("pick", ""))
	var panel := PanelContainer.new()
	panel.name = "EdictInfo" if pick != "" else "EdictHint"
	panel.custom_minimum_size = Vector2(PAPER_W, height)
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(Color("fbeecb"), Color("b98a4a"), 14.0))
	var col := DayKit.column(8)
	panel.add_child(col)
	if pick == "":
		_idle(col, run, height < DAY_H)
		return panel
	var wide: float = PAPER_W - 30.0
	var decree: bool = EdictSet.is_decree(pick)
	var card: CardData = null if decree else Spoils.load_edict(pick)
	var info: Dictionary = run.plan.decrees.get(pick.trim_prefix(EdictSet.DECREE_PREFIX), {}) if decree else {}
	var tag: String = card.tags[0] if card != null and not card.tags.is_empty() else "decree"
	var head := DayKit.row(10)
	col.add_child(head)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box_style(DARK, 6.0))
	var own: Texture2D = CardTile.art(EDICT_ART_PATH % pick)
	frame.add_child(DayKit.picture(own if own != null else pixel("sigil_" + tag), 84.0))
	(frame.get_child(0) as Control).custom_minimum_size = Vector2(90, 56)
	head.add_child(frame)
	var words := DayKit.column(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var title: Label = DayKit.text(String(info.get("name", "포고")) if decree else edict_name(run, pick), 20, Color("3a1a20"), 220.0)
	title.name = "EdictName"
	words.add_child(title)
	var chips := DayKit.row(DayKit.TIGHT)
	words.add_child(chips)
	if decree:
		_chip(chips, "포고 · 한 번 쓰면 사라짐", Color("7a5a30"))
	elif card != null:
		var grade: int = clampi(int(card.grade), 0, 4)
		_chip(chips, GRADE_NAMES[grade], CardTile.STAR_COLORS[grade].darkened(0.35))
		_chip(chips, WHEN_SHORT[card.when], Color("3a4a7a") if card.when == CardData.When.NIGHT else Color("8a5a14"))
	col.add_child(HSeparator.new())
	var parts: PackedStringArray = (String(info.get("text", "")) if decree else (card.effect_text if card != null else "")).split("대가:", true, 1)
	var effect: Label = DayKit.text(parts[0].strip_edges().trim_suffix("·").trim_suffix("/").strip_edges(), DayKit.HEAD, Color("3a1a20"), wide)
	effect.name = "EdictEffect_0"
	col.add_child(effect)
	if parts.size() > 1:
		var price: VBoxContainer = DayKit.card(CozyTheme.PINK, 8.0)
		price.get_parent().name = "EdictCost"
		price.add_child(DayKit.text("대가", TAG, CozyTheme.BAD))
		price.add_child(DayKit.text(parts[1].strip_edges(), DayKit.BODY, Color("3a1a20"), wide - 20.0))
		col.add_child(price.get_parent())
	if card != null:
		for t: String in card.tags:
			_set_row(col, run, t, wide)
		var fit: String = run.spoils.fit_line(pick)
		if fit != "":
			var line: Label = DayKit.text(fit, TAG, CozyTheme.WARN, wide)
			line.name = "EdictFit"
			col.add_child(line)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	var from_altar: bool = state.get("from") == "altar"
	var go: Button = DayKit.button("포고 쓰기" if decree else ("내리기" if from_altar else "걸기"), "danger" if from_altar else "main", func() -> void:
		if act(run, state):
			refresh.call(), "DecreeUse" if decree else ("EdictUnequip" if from_altar else "EdictHang"))
	go.custom_minimum_size.y = 44
	go.add_theme_font_size_override("font_size", DayKit.HEAD)
	var why: Label = DayKit.block(go, act_block(run, state))
	if why != null:
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size.x = wide
		col.add_child(why)
	elif from_altar and run.spoils.edict_set.worn.size() > 1:
		col.add_child(DayKit.text("벽의 다른 칙령을 누르면 자리를 바꿉니다", TAG, CozyTheme.INK2, wide))
	col.add_child(go)
	return panel


## 태그 하나의 모음 효과: 몇 장 걸렸나 · 2장 · 3장이면 무엇이 생기나 (켜진 줄은 초록)
static func _set_row(col: VBoxContainer, run: RunState, tag: String, wide: float, brief: bool = false) -> void:
	if not EdictSet.BONUS.has(tag):
		return
	var n: int = int(run.spoils.edict_tag_counts().get(tag, 0))
	var bonus: Dictionary = EdictSet.BONUS[tag]
	var box: VBoxContainer = DayKit.card(CozyTheme.PAPER, 5.0)
	box.get_parent().name = "EdictSet_" + tag
	col.add_child(box.get_parent())
	var head := DayKit.row(6)
	box.add_child(head)
	head.add_child(side_mark(tag))
	head.add_child(DayKit.text("%s 칙령 %d장" % [CardData.TAG_NAMES[tag], n], DayKit.BODY))
	for entry: Array in [[EdictSet.HABIT, String(bonus.habit)], [EdictSet.TITLE, "「%s」 %s" % [bonus.title, bonus.crown]]]:
		var on: bool = n >= int(entry[0])
		if brief and not on and box.get_child_count() > 1:  # 자리가 좁으면 (출발 준비) 켜진 것 + 다음 하나만
			continue
		var line := DayKit.row(6)
		box.add_child(line)
		var mark: PanelContainer = DayKit.badge("%d장" % int(entry[0]), CozyTheme.MINT if on else CozyTheme.PAPER2, CozyTheme.GOOD if on else CozyTheme.INK2)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(mark)
		line.add_child(DayKit.text(String(entry[1]), DayKit.NOTE, CozyTheme.INK if on else CozyTheme.INK2, wide - 74.0))


## 고른 것이 없을 때: 얻은 칭호에 대한 세바스의 말 · 태그 모음 효과 넷
static func _idle(col: VBoxContainer, run: RunState, brief: bool) -> void:
	var wide: float = PAPER_W - 30.0
	var title: Label = DayKit.text("같은 문양을 모으면", 20, Color("3a1a20"))
	col.add_child(title)
	col.add_theme_constant_override("separation", 5)
	for tag: String in EdictSet.BONUS:
		_set_row(col, run, tag, wide, brief)
	for tag: String in EdictSet.BONUS:
		if run.spoils.edict_tag_level(tag) >= EdictSet.TITLE:
			col.add_child(DayKit.text("세바스: 「%s」" % EdictSet.BONUS[tag].say, TAG, CozyTheme.INK2, wide))
			return
	if run.decree_night_minutes > 0:
		col.add_child(DayKit.text("야간 행군령: 오늘 밤 +%d분" % run.decree_night_minutes, DayKit.BODY, CozyTheme.GOOD, wide))


# ── 모양 도우미 ───────────────────────────────────────

## 상자 바탕: 도트 모서리 · 청동 테두리 (낮 · 밤 같은 어두운 색)
static func _box_style(bg: Color, margin: float) -> StyleBox:
	return CozyTheme.patch(bg, BRONZE, bg.lightened(0.12), 2, false, margin)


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
static func side_mark(id: String) -> TextureRect:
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


static func _chip(row: Container, text: String, color: Color) -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", MoonTheme.box(color, color.lightened(0.3), 1, 0.0))
	(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 6.0
	(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 6.0
	_plain(chip, text, TAG, Color.WHITE)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)


## 줄바꿈 없는 짧은 글 (가로 줄 안)
static func _plain(row: Container, text: String, font_size: int, color: Color) -> Label:
	var label: Label = _label(row, text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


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


## 돌벽 · 쇠막대 · 대들보 · 선반. 빈 자리에는 못 하나
class Wall:
	extends Control

	## 벽이 높으면 (낮) 문서를 조금 내려 걺
	func doc_at(i: int) -> Vector2:
		return Vector2(18.0 + i * (EdictPanel.DOC.x + EdictPanel.DOC_GAP), 46.0 + (custom_minimum_size.y - EdictPanel.DUSK_H) * 0.5)

	func beam_y() -> float:
		return custom_minimum_size.y - EdictPanel.SHELF_H - 42.0

	func card_at(i: int) -> Vector2:
		return Vector2(9.0 + i * (EdictPanel.CARD_SIZE.x + 5.0), custom_minimum_size.y - 130.0)

	func _draw() -> void:
		var w: float = size.x
		var beam: float = beam_y()
		LordLook.tile(self, PixelArt.texture("cellar", "floor0"), Rect2(0, 0, w, beam), 3.0, Color(0.5, 0.42, 0.52))
		draw_rect(Rect2(0, 0, w, 44), Color(0.1, 0.05, 0.1, 0.75))
		for i in 6:  # 아래로 갈수록 어두운 벽
			draw_rect(Rect2(0, beam - (6 - i) * 10.0, w, 10), Color(0, 0, 0, 0.06 * (i + 1)))
		var rod: float = doc_at(0).y + 4.0
		draw_rect(Rect2(8, rod - 2, w - 16, 9), EdictPanel.DARK)
		draw_rect(Rect2(8, rod, w - 16, 3), Color("8d8698"))
		for x: float in [4.0, w - 16.0]:
			LordLook.box(self, Rect2(x, rod - 6, 12, 17), Color("e8b53c"), EdictPanel.DARK)
		_wood(Rect2(0, beam, w, 38))
		var top: float = custom_minimum_size.y - EdictPanel.SHELF_H
		draw_rect(Rect2(0, top, w, EdictPanel.SHELF_H), Color("2c1620"))
		_wood(Rect2(0, top - 4, w, 40))
		_wood(Rect2(0, top + EdictPanel.SHELF_H - 11, w, 11))
		for i in EdictPanel.DRAWER_SLOTS:
			draw_rect(Rect2(card_at(i), EdictPanel.CARD_SIZE), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(Vector2.ZERO, size), EdictPanel.DARK, false, 4.0)

	func _wood(r: Rect2) -> void:
		draw_rect(r, EdictPanel.DARK)
		draw_rect(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 4)), Color("5d3324"))
		draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, 2)), Color("8a5236"))
