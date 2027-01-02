class_name LibraryPage
extends RefCounted
## 영주의 서재 안쪽: [소문과 공포] 저울 그림 · 의심 눈금 · 할 수 있는 일 카드 / [일기] / [책장].
## 웹으로 치면 탭 셋짜리 페이지를 그리는 render 함수 모음. 값은 SecretLogic · VillageLife에서 읽기만 함.

const WIDE: float = 560.0

## 고른 탭 (켜 있는 동안만 기억)
static var tab: String = "mood"
## 새 일기 점: 서재를 열면 안 읽음은 바로 지우고, [일기] 탭의 ●는 그 탭을 볼 때까지 남김
static var _new_diary: bool = false

var scene: TerritoryScene
var _t: TerritoryLogic
## 일을 마친 뒤 서재를 다시 그림
var _redraw: Callable


func _init(p_scene: TerritoryScene, redraw: Callable) -> void:
	scene = p_scene
	_t = scene.terr
	_redraw = redraw


func fill(box: VBoxContainer) -> void:
	box.custom_minimum_size.x = WIDE
	box.add_theme_constant_override("separation", DayKit.GAP)
	var life: VillageLife = _t.life
	_new_diary = (_new_diary or life.unread) and tab != "diary"
	life.unread = false
	box.add_child(DayKit.tabs([
		{"id": "mood", "name": "소문과 공포", "node": "LibTab_mood"},
		{"id": "diary", "name": "일기", "node": "LibTab_diary", "badge": "●" if _new_diary else ""},
		{"id": "books", "name": "책장", "node": "LibTab_books", "badge": str(life.pages.size()) if not life.pages.is_empty() else ""},
	], tab, func(id: String) -> void:
		tab = id
		_redraw.call()))
	match tab:
		"diary":
			_diary(box)
		"books":
			_books(box)
		_:
			_mood(box)


# ── 소문과 공포 ───────────────────────────────────────

func _mood(box: VBoxContainer) -> void:
	var sec: SecretLogic = _t.secret
	var pair: HBoxContainer = DayKit.row()
	box.add_child(pair)
	pair.add_child(_scale_card(sec).get_parent())
	pair.add_child(_suspicion_card(sec).get_parent())
	box.add_child(DayKit.section("할 수 있는 일"))
	var grid := GridContainer.new()
	grid.name = "Deeds"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", DayKit.GAP)
	grid.add_theme_constant_override("v_separation", DayKit.GAP)
	box.add_child(grid)
	_deeds(grid, sec)
	_trial(box, sec)
	box.add_child(DayKit.section("지금 통치가 주는 것"))
	_effects(box, sec.scale_text())
	var run: RunState = scene.the_run
	if run != null and run.threat_text() != "":  # 남작군 · 포위 · 진격 예고
		box.add_child(DayKit.text(run.threat_text(), DayKit.BODY, CozyTheme.WARN, WIDE - 20.0))
	if run != null:  # 드워프 호감 (C-099)
		var dwarf: HBoxContainer = DayKit.row()
		dwarf.add_child(DayKit.picture(PixelArt.icon("craft"), 20.0))
		dwarf.add_child(DayKit.text("드워프 호감 %d / 100" % run.dwarf_favor, DayKit.NOTE, CozyTheme.INK2))
		dwarf.add_child(DayKit.bar(run.dwarf_favor, 100.0, CozyTheme.HONEY, 8.0))
		dwarf.add_child(DayKit.text("「무너진 갱도」까지 끝내면 갱도장이 옴", DayKit.NOTE, CozyTheme.INK2))
		box.add_child(dwarf)


## 공포 ↔ 자애 저울: 지금 쪽으로 기울어진 그림 + 다음 단계까지
func _scale_card(sec: SecretLogic) -> VBoxContainer:
	var card: VBoxContainer = DayKit.card()
	_half(card)
	var line: HBoxContainer = DayKit.row()
	card.add_child(line)
	var pic := ScalePic.new()
	pic.value = _t.rule_scale
	pic.custom_minimum_size = Vector2(112, 72)
	line.add_child(pic)
	var words: VBoxContainer = DayKit.column(2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	words.add_child(DayKit.text("통치", DayKit.NOTE, CozyTheme.INK2))
	words.add_child(DayKit.text(sec.scale_name(), DayKit.TITLE, CozyTheme.GRAPE if _t.rule_scale < 0 else (CozyTheme.ROSE if _t.rule_scale > 0 else CozyTheme.INK)))
	words.add_child(DayKit.text(FearText.gauge(_t.rule_scale), DayKit.BODY))
	var next: Label = DayKit.text(sec.scale_next_text(), DayKit.NOTE, CozyTheme.INK2, 240.0)
	next.name = "ScaleNext"
	next.tooltip_text = sec.scale_text() + "\n" + sec.drift_text()
	next.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(next)
	return card


## 의심: 눈 열 칸 (10마다 한 칸) + 지금 영지민에게 생기는 일
func _suspicion_card(sec: SecretLogic) -> VBoxContainer:
	var card: VBoxContainer = DayKit.card()
	_half(card)
	var head: HBoxContainer = DayKit.row()
	card.add_child(head)
	head.add_child(DayKit.picture(PixelArt.icon("suspicion"), 48.0))
	var words: VBoxContainer = DayKit.column(0)
	head.add_child(words)
	words.add_child(DayKit.text(sec.gauge_name(), DayKit.NOTE, CozyTheme.INK2))
	var tint: Color = CozyTheme.LEAF if _t.suspicion < 40 else (CozyTheme.WARN if _t.suspicion < 70 else CozyTheme.BAD)
	words.add_child(DayKit.text("%d · %s" % [_t.suspicion, sec.stage_name()], DayKit.TITLE, tint))
	var cells: HBoxContainer = DayKit.row(3)
	cells.name = "SuspicionCells"
	card.add_child(cells)
	for i in 10:
		var cell := ColorRect.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.y = 12
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.color = tint if _t.suspicion >= (i + 1) * 10 else (tint.lerp(CozyTheme.LINE, 0.55) if _t.suspicion > i * 10 else CozyTheme.LINE)
		cells.add_child(cell)
	var people: String = sec.band_people_text()
	var band: Label = DayKit.text("영지민: " + people, DayKit.NOTE, CozyTheme.INK2, 240.0)
	band.name = "BandLine"
	band.tooltip_text = sec.band_tooltip()
	band.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(band)
	return card


func _half(card: VBoxContainer) -> void:
	var panel: Control = card.get_parent()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = (WIDE - DayKit.GAP) / 2.0


## 통치가 주는 것을 작은 딱지로: 「대신」 뒤는 나쁜 것 (분홍), 나머지는 초록
func _effects(box: VBoxContainer, all: String) -> void:
	var flow := HFlowContainer.new()
	flow.name = "ScaleEffects"
	flow.add_theme_constant_override("h_separation", DayKit.TIGHT)
	flow.add_theme_constant_override("v_separation", DayKit.TIGHT)
	for sentence: String in all.replace("장부소 금화 · 사혈 피", "장부소 금화와 사혈 피").split(". ", false):
		var bad: bool = sentence.begins_with("대신 ")
		for part: String in _parts(sentence.trim_prefix("대신 ")):
			flow.add_child(DayKit.badge(part, CozyTheme.PINK if bad else CozyTheme.MINT))
	box.add_child(flow)


## 「 · 」로 나누되 괄호 안은 그대로 둠
static func _parts(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for piece: String in text.split(" · ", false):
		if not out.is_empty() and out[-1].count("(") > out[-1].count(")"):
			out[-1] += " · " + piece
		else:
			out.append(piece)
	return out


# ── 할 수 있는 일 ─────────────────────────────────────

func _did(line: String) -> void:
	if line != "":
		scene.add_event(line)
		scene.prompt.text = line
	scene.refresh()
	_redraw.call()


func _deeds(grid: GridContainer, sec: SecretLogic) -> void:
	var r: TerritoryRules = _t.rules
	_deed(grid, "TitheButton", "gold", "교회 헌금", "금화 %d → 의심 −%d" % [sec.tithe_cost(), r.tithe_value], sec.tithe_block_reason(), func() -> void: _did(sec.pay_tithe()))
	if not _t.audit.sun_note and _t.audit.result.is_empty() and _t.day <= r.audit_day:  # 햇빛 병 진단서 (C-137, 감찰 전 한 번)
		var note: Button = _deed(grid, "SunNote", "orders", "햇빛 병 진단서", "금화 %d → 감찰 첫 질문 통과" % r.audit_note_gold, _t.audit.note_block(), func() -> void: _did(_t.audit.write_note()))
		note.tooltip_text += "\n저녁 첫 질문이 저절로 좋은 답"
	if _t.suspicion >= r.wolf_trade_from and not TerritoryRules.act_off("wolf_trade"):  # 늑대 거래 (C-161)
		var tonight: String = sec.wolf_tonight()
		for pick: String in ["sight", "ally"]:
			var gives: String = "서 영지 시야 +1칸" if pick == "sight" else "서 전투 한 번 늑대 지원"
			_deed(grid, "WolfTrade_" + pick, "blood", "늑대 거래", "피 %d → 오늘 밤 %s" % [sec.wolf_trade_cost(), gives],
				"오늘 밤은 이걸로 정함" if tonight == pick else ("오늘 밤은 다른 거래를 함" if tonight != "" else sec.wolf_trade_block()), func() -> void: _did(sec.wolf_trade(pick)))
	if _t.suspicion >= r.wolf_den_from or sec.wolf_den_used:
		_deed(grid, "WolfDen", "house", "늑대 굴 피난 (한 번)", "피 %d → 교단의 진격 하루 미룸" % r.wolf_den_blood, sec.wolf_den_block(), func() -> void: _did(sec.wolf_den()))
	if sec.bounty_scraps > 0:
		_deed(grid, "BurnScraps", "powder", "현상 수배서 태우기", "조각 %d/%d → 의심 −%d" % [sec.bounty_scraps, r.bounty_scraps_burn, r.bounty_burn_value], sec.burn_scraps_block(), func() -> void: _did(sec.burn_scraps()))


## 할 일 카드: [그림] 이름 / 드는 것 → 얻는 것 / 못 하는 까닭 (붉게)
func _deed(grid: Container, node_name: String, icon_id: String, title: String, trade: String, why: String, act: Callable) -> Button:
	var card: Button = DayKit.pick_card(false, act, node_name)
	card.toggle_mode = false
	card.custom_minimum_size = Vector2((WIDE - DayKit.GAP) / 2.0, 66)
	card.disabled = why != "" or scene.day_done
	card.tooltip_text = title + "\n" + trade + ("\n" + why if why != "" else "")
	var line: HBoxContainer = DayKit.row()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	card.add_child(line)
	line.add_child(DayKit.picture(PixelArt.icon(icon_id), 32.0))
	var words: VBoxContainer = DayKit.column(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	words.add_child(DayKit.text(title, DayKit.BODY, CozyTheme.INK2 if card.disabled else CozyTheme.INK))
	words.add_child(DayKit.text(trade, DayKit.NOTE, CozyTheme.INK2 if card.disabled else CozyTheme.LEAF))
	if why != "":
		words.add_child(DayKit.text(why, DayKit.NOTE, CozyTheme.BAD))
	DayKit.let_through(card)
	grid.add_child(card)
	return card


## 마녀 재판 (7일에 한 번): 고르고 세우기. 이미 정했으면 한 줄, 막혔으면 흐린 단추와 까닭
func _trial(box: VBoxContainer, sec: SecretLogic) -> void:
	if not sec.trial.is_empty():
		var who: Dictionary = _t.book.by_id(int(sec.trial.person))
		box.add_child(DayKit.badge("마녀 재판: 오늘 18:00 우물 앞 · %s" % String(who.get("name", "?")), CozyTheme.LEMON))
		return
	var blocked: bool = sec.trial_due() and sec.trial_block() != ""  # 성녀 영주 (C-157)
	if not blocked and not sec.trial_open():
		return
	var r: TerritoryRules = _t.rules
	var card: VBoxContainer = DayKit.card(CozyTheme.PINK)
	box.add_child(card.get_parent())
	card.add_child(DayKit.text("마녀 재판 (7일에 한 번)", DayKit.BODY))
	card.add_child(DayKit.text("한 사람을 내보내고 의심 −%d (수다쟁이 · 신앙심 −%d) · %s" % [r.trial_value, r.trial_value_gossip, FearText.gauge(-r.scale_trial)], DayKit.NOTE, CozyTheme.INK2))
	var line: HBoxContainer = DayKit.row()
	card.add_child(line)
	var pick := OptionButton.new()
	var ids: Array[int] = []
	if not blocked:
		pick.name = "TrialPick"
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for p in _t.book.people:
			var tag: String = " · 수다쟁이" if _t.book.has_trait(p, "chatty") else (" · 신앙심" if _t.book.has_trait(p, "pious") else "")
			pick.add_item("%s (기분 %d%s)" % [p.name, _t.book.mood(p), tag])
			ids.append(int(p.id))
		line.add_child(pick)
	else:
		pick.free()
	var go: Button = DayKit.button("이 사람을 재판에 세운다" if not blocked else "재판을 열 수 없음", "danger", func() -> void:
		if not blocked and pick.selected >= 0:
			_did(sec.schedule_trial(ids[pick.selected])), "TrialButton")
	line.add_child(go)
	var why: Label = DayKit.block(go, sec.trial_block() if blocked else "")
	if why != null:
		line.add_child(why)
	go.disabled = blocked or scene.day_done


# ── 일기 · 책장 ───────────────────────────────────────

func _diary(box: VBoxContainer) -> void:
	var life: VillageLife = _t.life
	if life.diary.is_empty():
		box.add_child(DayKit.empty("아직 비어 있어요. 밤이 지나면 한 장씩 적힙니다."))
		return
	for i in range(life.diary.size() - 1, -1, -1):  # 최근부터 모두
		var e: Dictionary = life.diary[i]
		var line: HBoxContainer = DayKit.row(10)
		var day: PanelContainer = DayKit.badge("%d일" % int(e.day), CozyTheme.LEMON)
		day.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		day.custom_minimum_size.x = 48
		line.add_child(day)
		line.add_child(DayKit.text(String(e.text), DayKit.BODY, CozyTheme.INK, WIDE - 72.0))
		box.add_child(line)


func _books(box: VBoxContainer) -> void:
	var life: VillageLife = _t.life
	if life.pages.is_empty():
		box.add_child(DayKit.empty("책장이 비어 있어요. 밤에 찾은 책장이 여기 꽂힙니다."))
		return
	for id: String in life.pages:
		var page: Dictionary = life.page(id)
		var card: VBoxContainer = DayKit.card()
		card.add_child(DayKit.text("「%s」" % String(page.get("title", id)), DayKit.BODY, CozyTheme.WARN))
		card.add_child(DayKit.text(String(page.get("text", "")), DayKit.BODY, CozyTheme.INK, WIDE - 24.0))
		box.add_child(card.get_parent())


## 통치 저울 그림 (도트 한 칸 = 2픽셀): 왼쪽 접시 해골 (공포) · 오른쪽 접시 하트 (자애). 값만큼 그쪽으로 기욺
class ScalePic extends Control:
	const DOT: float = 2.0
	const SKULL: Array[String] = ["01111100", "11111110", "10010010", "10010010", "11101110", "01111100", "01010100"]
	const HEART: Array[String] = ["01100110", "11111111", "11111111", "11111111", "01111110", "00111100", "00011000"]
	var value: int = 0

	func _dots(rows: Array[String], at: Vector2, color: Color) -> void:
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "1":
					draw_rect(Rect2(at + Vector2(x, y) * DOT, Vector2(DOT, DOT)), color)

	func _block(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(Vector2(roundf(x / DOT), roundf(y / DOT)) * DOT, Vector2(w, h)), color)

	func _draw() -> void:
		var mid: float = roundf(size.x / 2.0)
		var wood: Color = CozyTheme.WOOD
		_block(mid - 2, 10, 4, 50, wood)
		_block(mid - 16, 60, 32, 4, wood)
		_block(mid - 10, 56, 20, 4, CozyTheme.HONEY)
		_block(mid - 4, 4, 8, 8, CozyTheme.HONEY)
		var drop: float = clampf(value / 100.0, -1.0, 1.0) * 14.0  # + = 자애 (오른쪽)가 내려감
		var arm: float = 40.0
		for i in range(-10, 11):  # 기울어진 대
			_block(mid + i * 4.0 - 2, 12 + drop * i / 10.0, 4, 4, wood)
		for side: int in [-1, 1]:
			var x: float = mid + side * arm
			var y: float = 14 + drop * side
			_block(x - 1, y, 2, 10, CozyTheme.INK3)
			var skull: bool = side < 0
			_dots(SKULL if skull else HEART, Vector2(roundf((x - 8) / DOT), roundf((y + 8) / DOT)) * DOT, CozyTheme.GRAPE if skull else CozyTheme.ROSE)
			_block(x - 14, y + 24, 28, 4, CozyTheme.HONEY)
			_block(x - 10, y + 28, 20, 2, wood)
