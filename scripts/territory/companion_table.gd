class_name CompanionTable
extends RefCounted
## 사람 큰 창 (C-238)의 「동료」 · 「관리인」 탭: 영지민 탭과 같은 자리 (요약 칩 · 거르기 · 머리줄 · 표 · 상세)를 이 탭 내용으로 채움.
## 웹으로 치면 같은 레이아웃 컴포넌트에 탭마다 다른 「표 정의 + 상세 패널」을 꽂는 것. 줄 · 칸 모양은 ResidentManager 것을 같이 씀.
## kind = "hunter" (동료, 밤 사냥) · "sup" (관리인, 낮에 건물 감독, C-099 · C-121). 이름 찾기 · 고른 사람 · 정렬 · 거르기는 탭마다 따로.

const BAR_W: float = 44.0
## 표 칸: [key, 머리글, 폭, 정렬 가능]
const HUNTER_COLUMNS: Array = [
	["name", "이름", 132.0, true],
	["star", "★", 62.0, true],
	["job", "직업", 60.0, true],
	["level", "Lv", 34.0, true],
	["state", "상태", 84.0, false],
	["duty", "낮 일", 104.0, false],
	["fatigue", "피로", 54.0, true],
	["home", "집", 96.0, false],
	["go", "", 30.0, false],
]
const SUP_COLUMNS: Array = [
	["name", "이름", 140.0, true],
	["star", "★", 62.0, true],
	["fit", "맞는 건물", 110.0, false],
	["place", "맡은 건물", 130.0, false],
	["effect", "효과", 70.0, false],
	["fatigue", "피로", 54.0, true],
	["go", "", 30.0, false],
]
## 처음 누를 때 방향: true = 큰 값이 위
const FIRST_DESC: Dictionary = {"name": false, "star": true, "job": false, "level": true, "fatigue": true}
const HUNTER_FILTERS: Array = [["", "전부"], ["party", "파티"], ["rest", "쉬는"], ["work", "일하는"], ["down", "부상·지침"]]
const SUP_FILTERS: Array = [["", "전부"], ["work", "감독 중"], ["rest", "쉬는"]]

var m: ResidentManager
var kind: String
## 정렬 칸 · 반대로 ("star" = ★ 높은 순 → 이름순) · 이름 찾기 · 거르기 · 고른 사람 id
var sort_key: String = "star"
var sort_rev: bool = false
var search: String = ""
var filter: String = ""
var pick: String = ""


func _init(p_manager: ResidentManager, p_kind: String) -> void:
	m = p_manager
	kind = p_kind


func _run() -> RunState:
	return m.scene._run


func _t() -> TerritoryLogic:
	return m.scene._t


## 이 탭 사람 id 전부 (★ 높은 순 → 이름순)
func all_ids() -> Array[String]:
	return CompanionCards.hunter_ids(_run()) if kind == "hunter" else CompanionCards.supervisor_ids(_run(), _t())


func display_name(id: String) -> String:
	return String(_run().hunter(id).get("name", id)) if kind == "hunter" else _t().companion_name(id)


# ── 거르기 · 정렬 ─────────────────────────────────────

func matches(id: String, key: String) -> bool:
	var run: RunState = _run()
	if kind == "hunter":
		var duty: String = String(run.hunter(id).get("duty", "rest"))
		match key:
			"party":
				return run.hunter_party_ids().has(id)
			"rest":
				return duty == "rest"
			"work":
				return duty != "rest"
			"down":
				return run.injury_days.has(id) or not run.can_go_out(id)
		return true
	var working: bool = not _t().assigned_building(id).is_empty()
	match key:
		"work":
			return working
		"rest":
			return not working
	return true


func visible_ids() -> Array[String]:
	var needle: String = search.to_lower()
	var list: Array[String] = []
	for id: String in all_ids():
		if needle != "" and not display_name(id).to_lower().contains(needle):
			continue
		if matches(id, filter):
			list.append(id)
	var base: Array[String] = all_ids()  # 같은 값이면 처음 순서 (★ → 이름)
	list.sort_custom(func(a: String, b: String) -> bool:
		var va: Variant = _sort_value(a)
		var vb: Variant = _sort_value(b)
		if va != vb:
			var desc: bool = bool(FIRST_DESC.get(sort_key, false)) != sort_rev
			return va > vb if desc else va < vb
		return base.find(a) < base.find(b))
	return list


func _sort_value(id: String) -> Variant:
	var run: RunState = _run()
	match sort_key:
		"name":
			return display_name(id)
		"star":
			return int(run.hunter(id).get("star", 1)) if kind == "hunter" else _t().sup_star(id)
		"job":
			var job: String = String(run.hunter(id).get("job", ""))
			return String(_t().rules.hunter_job_names.get(job, job))
		"level":
			return int(run.levels.get(id, 1))
		"fatigue":
			return int(run.fatigue.get(id, 0)) if kind == "hunter" else int(_t().companions.get(id, {}).get("fatigue", 0))
	return 0


func sort_by(key: String) -> void:
	if sort_key == key:
		sort_rev = not sort_rev
	else:
		sort_key = key
		sort_rev = false
	m.refresh()


func set_filter(key: String) -> void:
	filter = key
	m.refresh()


# ── 채우기 (ResidentManager.refresh가 부름) ───────────

func fill() -> void:
	var ids: Array[String] = visible_ids()
	if not all_ids().has(pick):
		pick = ""
	if pick == "" and not ids.is_empty():
		pick = ids[0]
	_fill_chips()
	_fill_filters()
	_fill_head()
	var rows: VBoxContainer = m._rows
	if all_ids().is_empty():
		_empty(rows)
	else:
		for id: String in ids:
			rows.add_child(_hunter_row(id) if kind == "hunter" else _sup_row(id))
		if ids.is_empty():
			var none := Label.new()
			none.text = "  맞는 %s 없어요." % ("동료가" if kind == "hunter" else "관리인이")
			none.add_theme_color_override("font_color", CozyTheme.INK2)
			rows.add_child(none)
	if pick != "":
		if kind == "hunter":
			_hunter_detail(pick)
		else:
			_sup_detail(pick)
	elif not all_ids().is_empty():
		m._detail_label("사람을 고르면 여기에 자세히 나와요.", 13, CozyTheme.INK2)


## 0명: 표 자리에 「아직 … 없습니다」 + 얻는 법 한 줄 (상세는 비움)
func _empty(rows: VBoxContainer) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 40
	rows.add_child(gap)
	var none := Label.new()
	none.name = "CompanionsEmpty"
	none.text = "아직 동료가 없습니다" if kind == "hunter" else "아직 관리인이 없습니다"
	none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	none.add_theme_font_size_override("font_size", 16)
	rows.add_child(none)
	var how := Label.new()
	how.name = "CompanionsHow"
	how.text = "동료: 밤 사냥에서 위험에 빠진 사람을 구하면 합류" if kind == "hunter" else "관리인: 밤에 길 잃은 사람 · 구출, 지하 감옥 포로 설득"
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	how.add_theme_font_size_override("font_size", 13)
	how.add_theme_color_override("font_color", CozyTheme.INK2)
	rows.add_child(how)


func _fill_chips() -> void:
	var run: RunState = _run()
	var t: TerritoryLogic = _t()
	if kind == "hunter":
		var bonuses: Array[String] = t.night_bonuses()
		var bonus_text: String = "밤 보너스: " + (", ".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id))) if not bonuses.is_empty() else "없음 (건물을 2레벨로 올리면 생겨요)")
		var room: String = "동료 %d / %d" % [run.hunter_list.size(), run.hunter_cap()] if not run.oath_story else "동료 %d" % run.hunter_list.size()  # 새 이야기: 서약한 다섯은 길드 자리를 안 차지 (C-259)
		_chip("sword", room, ("동료 %d명 · 둘 수 있는 수 %d (길드)\n%s" % [run.hunter_list.size(), run.hunter_cap(), bonus_text]) if not run.oath_story else "동료 %d명 (서약한 동료는 길드 자리를 차지하지 않음)\n%s" % [run.hunter_list.size(), bonus_text], CozyTheme.INK, Callable()).name = "HunterCountChip"
		var going: int = run.hunter_party_ids().size()
		var cap: int = maxi(run.hunter_slots(), run.prologue_mates().size())
		var level: int = run.guild_level()
		var party := _chip("users", "오늘 밤 파티 %d / %d%s" % [going, cap, " (길드 %d레벨)" % level if level > 0 else ""], "누르면 파티 창 (밤 파티 고르기)", CozyTheme.INK, func() -> void: m.scene._lord_menu.open("party"))
		party.name = "HunterPartyChip"
		return
	var resting: int = all_ids().filter(func(id: String) -> bool: return matches(id, "rest")).size()
	_chip("users", "관리인 %d" % all_ids().size(), "관리인 = 낮에 건물 감독 (건물 창의 감독 칸에서 앉힘)", CozyTheme.INK, Callable())
	_chip("player-pause", "쉬는 %d" % resting, "맡은 건물이 없는 관리인 %d명 (누르면 그 사람만)" % resting, CozyTheme.WARN if resting > 0 else CozyTheme.INK2,
		func() -> void: set_filter("" if filter == "rest" else "rest")).name = "HeaderChip_rest"


func _chip(icon: String, text: String, tip: String, color: Color, on_press: Callable) -> Button:
	var chip := Button.new()
	chip.flat = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.text = text
	chip.tooltip_text = tip
	if icon != "":
		chip.icon = TerritoryHud.icon(icon)
	chip.add_theme_color_override("font_color", color)
	chip.add_theme_color_override("icon_normal_color", color)
	chip.add_theme_font_size_override("font_size", 15)
	if on_press.is_valid():
		chip.pressed.connect(on_press)
	else:
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.mouse_default_cursor_shape = Control.CURSOR_ARROW
	m._chips.add_child(chip)
	return chip


func _fill_filters() -> void:
	for entry: Array in (HUNTER_FILTERS if kind == "hunter" else SUP_FILTERS):
		var key: String = entry[0]
		var button := Button.new()
		button.name = "Filter_" + (key if key != "" else "all")
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.text = "%s %d" % [entry[1], all_ids().filter(func(id: String) -> bool: return matches(id, key)).size()]
		button.add_theme_font_size_override("font_size", 13)
		button.set_pressed_no_signal(filter == key)
		button.pressed.connect(set_filter.bind(key))
		m._filter_row.add_child(button)


func _columns() -> Array:
	return HUNTER_COLUMNS if kind == "hunter" else SUP_COLUMNS


func _width(key: String) -> float:
	for col: Array in _columns():
		if col[0] == key:
			return col[2]
	return 40.0


func _fill_head() -> void:
	for col: Array in _columns():
		var key: String = col[0]
		var width: float = col[2]
		if not bool(col[3]):
			var label := Label.new()
			label.text = String(col[1])
			label.add_theme_font_size_override("font_size", 12)
			label.add_theme_color_override("font_color", CozyTheme.INK2)
			m._head.add_child(ResidentManager._cell(label, width, ResidentManager.HEAD_H))
			continue
		var button := Button.new()
		button.name = "SortHead_" + key
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		var arrow: String = ""
		if sort_key == key:
			arrow = " ▼" if (bool(FIRST_DESC.get(key, false)) != sort_rev) else " ▲"
		button.text = String(col[1]) + arrow
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if key == "fatigue" else HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 12)
		button.add_theme_color_override("font_color", ResidentManager.GOLD if sort_key == key else CozyTheme.INK2)
		button.tooltip_text = "눌러서 %s 순으로 (다시 누르면 반대)" % String(col[1])
		button.pressed.connect(sort_by.bind(key))
		ResidentManager._no_pad(button)
		m._head.add_child(ResidentManager._cell(button, width, ResidentManager.HEAD_H))


# ── 표 한 줄 ──────────────────────────────────────────

## 줄 바탕 단추 + 안쪽 칸 줄 (영지민 창과 같은 모양)
func _row_frame(id: String, tip: String) -> Array:
	var button := Button.new()
	button.name = "CompanionRow_" + id
	button.custom_minimum_size.y = ResidentManager.ROW_H
	button.focus_mode = Control.FOCUS_NONE
	ResidentManager._row_style(button, false, id == pick)
	button.tooltip_text = tip
	button.pressed.connect(func() -> void:
		pick = id
		m.refresh())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -6
	row.add_theme_constant_override("separation", ResidentManager.GAP)
	button.add_child(row)
	return [button, row]


func _text_cell(row: HBoxContainer, key: String, node_name: String, text: String, color: Color = CozyTheme.INK, font_size: int = 12) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	row.add_child(ResidentManager._cell(label, _width(key), ResidentManager.ROW_H))
	return label


func _name_cell(row: HBoxContainer, id: String, face_tex: Texture2D, text: String) -> void:
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override("separation", 4)
	var face := TextureRect.new()
	face.texture = face_tex
	face.custom_minimum_size = Vector2(22, 22)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cell.add_child(face)
	var label := Label.new()
	label.name = "RowName_" + id
	label.text = text
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 14)
	cell.add_child(label)
	row.add_child(ResidentManager._cell(cell, _width("name"), ResidentManager.ROW_H))


func _bar_cell(row: HBoxContainer, id: String, value: int) -> void:
	var cell := CenterContainer.new()
	cell.name = "RowBar_fatigue_" + id
	cell.add_child(m.scene._mini_bar(value, false, BAR_W))
	row.add_child(ResidentManager._cell(cell, _width("fatigue"), ResidentManager.ROW_H))


func _go_cell(row: HBoxContainer, id: String, enabled: bool, tip: String, on_press: Callable) -> Button:
	var go := Button.new()
	go.name = "RowGo_" + id
	go.text = "◎"
	go.flat = true
	go.focus_mode = Control.FOCUS_NONE
	go.disabled = not enabled
	go.tooltip_text = tip
	go.pressed.connect(on_press)
	row.add_child(ResidentManager._cell(go, _width("go"), ResidentManager.ROW_H))
	return go


func _hunter_face(id: String) -> Texture2D:
	var h: Dictionary = _run().hunter(id)
	var art: Texture2D = PixelArt.hunter(h)  # 지도와 같은 도트 (이름 있는 동료, C-230)
	if art != null:
		return art
	return PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", "")))


func _sup_face(id: String) -> Texture2D:
	var info: Dictionary = _t().companions.get(id, {})
	if PixelArt.COMPANION_FILES.has(id):  # 이름 있는 관리인은 지도와 같은 도트 (C-274, 루 · 오스릭은 유닛 데이터가 없음)
		return PixelArt.overseer_face(id)
	if PixelArt.is_foreman(id, info):  # 이름 없는 ★1~3도 지도와 같은 도트
		return PixelArt.overseer_face(id, info)
	var fits: Array[String] = CompanionCards._fit_buildings(_t(), id)
	return PortraitArt.supervisor(id, String(info.get("master", "")), fits[0] if not fits.is_empty() else "")


## 동료 상태 한 칸: 부상 n일 (빨강) > 못 나갈 만큼 지침 (노랑) > 지금 하는 낮 일
func hunter_state(id: String) -> Array:
	var run: RunState = _run()
	if run.injury_days.has(id):
		return ["부상 %d일" % int(run.injury_days[id]), CozyTheme.BAD]
	if not run.can_go_out(id):
		return ["지침", CozyTheme.WARN]
	if run.wound_start_pct(id) < 100:  # 다친 채 돌아옴 (C-263): 쉬게 하면 덜함
		return ["다침 HP %d%%" % run.wound_start_pct(id), CozyTheme.WARN]
	var duty: String = String(run.hunter(id).get("duty", "rest"))
	for entry: Array in RunState.DUTIES:
		if entry[0] == duty:
			return [String(entry[1]), CozyTheme.INK2 if duty == "rest" else CozyTheme.INK]
	return [duty, CozyTheme.INK]


func _hunter_row(id: String) -> Button:
	var run: RunState = _run()
	var t: TerritoryLogic = _t()
	var h: Dictionary = run.hunter(id)
	var in_party: bool = run.hunter_party_ids().has(id)
	var job: String = String(h.get("job", ""))
	var state: Array = hunter_state(id)
	var frame: Array = _row_frame(id, "%s · %s Lv%d · 피로 %d%s" % [h.name, t.rules.hunter_job_names.get(job, job), int(run.levels.get(id, 1)), int(run.fatigue.get(id, 0)), "\n⚔ 오늘 밤 파티" if in_party else ""])
	var button: Button = frame[0]
	var row: HBoxContainer = frame[1]
	var keep: Array[Control] = []
	_name_cell(row, id, _hunter_face(id), "%s%s" % [h.name, " ⚔" if in_party else ""])
	_text_cell(row, "star", "RowStar_" + id, "★".repeat(int(h.get("star", 1))), ResidentManager.GOLD)
	_text_cell(row, "job", "RowJob_" + id, String(t.rules.hunter_job_names.get(job, job)))
	_text_cell(row, "level", "RowLevel_" + id, str(int(run.levels.get(id, 1))))
	_text_cell(row, "state", "RowState_" + id, String(state[0]), state[1])
	var duty: OptionButton = CompanionCards.duty_pick(run, id, m.scene._refresh, _width("duty"), "")
	duty.name = "RowDuty_" + id
	duty.flat = true
	ResidentManager._no_pad(duty)
	duty.custom_minimum_size.x = 0
	row.add_child(ResidentManager._cell(duty, _width("duty"), ResidentManager.ROW_H))
	keep.append(duty)
	_bar_cell(row, id, int(run.fatigue.get(id, 0)))
	var home: int = int(h.get("home", 0))
	_text_cell(row, "home", "RowHome_" + id, t.home_name(t.by_uid(home)) if home != 0 and not t.by_uid(home).is_empty() else "없음", CozyTheme.INK if home != 0 else CozyTheme.INK2)
	keep.append(_go_cell(row, id, hunter_cell(id).x > -9000.0, "창을 닫고 이 동료에게로", look_at.bind(id)))
	m._ignore_mouse(row, keep)
	return button


func _sup_row(id: String) -> Button:
	var t: TerritoryLogic = _t()
	var info: Dictionary = t.companions.get(id, {})
	var place: Dictionary = t.assigned_building(id)
	var star: int = clampi(t.sup_star(id), 1, 5)
	var frame: Array = _row_frame(id, "%s · 관리인 Lv%d · 피로 %d" % [t.companion_name(id), int(info.get("level", 1)), int(info.get("fatigue", 0))])
	var button: Button = frame[0]
	var row: HBoxContainer = frame[1]
	var keep: Array[Control] = []
	_name_cell(row, id, _sup_face(id), ("명인 " if star >= 5 else "") + t.companion_name(id))
	_text_cell(row, "star", "RowStar_" + id, "★".repeat(star), ResidentManager.GOLD)
	var fits: Array[String] = CompanionCards._fit_buildings(t, id)
	_text_cell(row, "fit", "RowFit_" + id, TerritoryLogic.building_data(fits[0]).display_name if not fits.is_empty() else "—", CozyTheme.INK if not fits.is_empty() else CozyTheme.INK2)
	_text_cell(row, "place", "RowPlace_" + id, t.home_name(place) if not place.is_empty() else "쉬는 중", CozyTheme.INK if not place.is_empty() else CozyTheme.WARN)
	_text_cell(row, "effect", "RowEffect_" + id, sup_effect(id))
	_bar_cell(row, id, int(info.get("fatigue", 0)))
	keep.append(_go_cell(row, id, not place.is_empty(), "맡은 건물로" if not place.is_empty() else "맡은 건물이 없어요", _show_building.bind(id)))
	m._ignore_mouse(row, keep)
	return button


## 관리인 효과 칸: 맡은 건물이 맞는 건물이면 맞는 보너스, 아니면 다른 건물 보너스, 쉬면 —
func sup_effect(id: String) -> String:
	var t: TerritoryLogic = _t()
	var place: Dictionary = t.assigned_building(id)
	if place.is_empty():
		return "—"
	var star: int = clampi(t.sup_star(id), 1, 5)
	var fit: bool = CompanionCards._fit_buildings(t, id).has(String(place.id))
	return "+%d%%" % roundi((t.rules.sup_fit_bonus[star - 1] if fit else t.rules.sup_other_bonus[star - 1]) * 100.0)


# ── 위치 · 건물 ───────────────────────────────────────

## 지도 위 동료 칸 (없으면 x = −9999)
func hunter_cell(id: String) -> Vector2:
	var a: Dictionary = _t().logistics.agents.get("h:" + id, {})
	if a.is_empty():
		return Vector2(-9999, -9999)
	return Vector2(a.cell)


func look_at(id: String) -> void:
	var at: Vector2 = hunter_cell(id)
	if at.x <= -9000.0:
		return
	m.scene._close_selection()
	m.scene._grid.focus_cell(at + Vector2(0.5, 0.5))


func _show_building(id: String) -> void:
	var place: Dictionary = _t().assigned_building(id)
	if not place.is_empty():
		m.scene._focus_building(int(place.uid))


# ── 오른쪽 상세 ───────────────────────────────────────

func _card(info: Dictionary, face: Texture2D) -> void:
	var card: Button = CompanionCards.make_card(info, face)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var holder := CenterContainer.new()
	holder.name = "DetailCard"
	var pad := MarginContainer.new()  # ★이 카드 위에 걸쳐서 위 여백
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_child(card)
	holder.add_child(pad)
	m._detail.add_child(holder)
	var text := RichTextLabel.new()  # 카드 툴팁에만 있던 특성 · 고유 글
	text.name = "DetailTraits"
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size.x = 200
	text.add_theme_font_size_override("normal_font_size", 12)
	text.add_theme_font_size_override("bold_font_size", 13)
	text.add_theme_color_override("default_color", CozyTheme.INK)
	text.text = CompanionCards.tip(info)
	m._detail.add_child(text)


func _hunter_detail(id: String) -> void:
	var run: RunState = _run()
	var t: TerritoryLogic = _t()
	var info: Dictionary = CompanionCards.info_hunter(run, t.rules, id)
	if run.hunter_party_ids().has(id):
		info.name = "⚔ " + String(info.name)
	_card(info, PortraitArt.hunter(id, String(info.named), String(info.job)))
	var day := VBoxContainer.new()
	day.name = "DetailDay"
	day.add_theme_constant_override("separation", 2)
	day.add_child(CompanionCards.duty_pick(run, id, m.scene._refresh, 200.0))
	day.add_child(CompanionCards.home_pick(run, id, m.scene._refresh, 200.0))
	m._detail.add_child(day)
	var state: Array = hunter_state(id)
	m._detail_label("피로 지금 %d → 오늘 저녁 %d · %s" % [int(run.fatigue.get(id, 0)), run.evening_fatigue(id), String(state[0])], 12, state[1]).name = "DetailFatigue"
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 6)
	var in_party: bool = run.party_pick.has(id) or run.prologue_mates().has(id)
	var why: String = party_block(id)
	var party := Button.new()
	party.name = "DetailParty"
	party.text = "파티에서 빼기" if in_party else "파티에 넣기"
	party.focus_mode = Control.FOCUS_NONE
	party.disabled = why != ""
	party.tooltip_text = why if why != "" else "오늘 밤 파티 (파티 창과 같음)"
	party.pressed.connect(func() -> void:
		run.party_toggle(id)
		m.scene._refresh())
	buttons.add_child(party)
	var go := Button.new()
	go.name = "DetailGo"
	go.text = "◎ 위치"
	go.focus_mode = Control.FOCUS_NONE
	go.disabled = hunter_cell(id).x <= -9000.0
	go.pressed.connect(look_at.bind(id))
	buttons.add_child(go)
	_status_button(buttons, id)
	m._detail.add_child(buttons)
	if why != "":
		m._detail_label(why, 12, CozyTheme.INK2).name = "DetailPartyWhy"


## 파티에 넣기 · 빼기를 못 하는 까닭 ("" = 됨). RunState.party_toggle과 같은 차례, 상태는 안 바꿈
func party_block(id: String) -> String:
	var run: RunState = _run()
	if run.prologue_mates().has(id):
		return "서장 동안 늘 동행"
	if run.party_pick.has(id):
		return ""
	var block: String = run.party_block_reason(id)
	if block != "":
		return block
	if run.hunter_slots() <= 0 and run.prologue_mates().is_empty():
		return "길드를 지으면 동료를 데려갈 수 있어요"
	if run.party_free() <= 0:
		return "칸이 찼습니다 — 파티에 든 동료를 빼세요"
	return ""


func _sup_detail(id: String) -> void:
	var t: TerritoryLogic = _t()
	var info: Dictionary = CompanionCards.info_supervisor(t, id)
	var c: Dictionary = t.companions.get(id, {})
	_card(info, PixelArt.foreman_bust(id, c) if PixelArt.is_foreman(id, c) else PortraitArt.supervisor(id, String(info.master), String(info.fit)))
	var place: Dictionary = t.assigned_building(id)
	m._detail_label("%s · 피로 %d" % ["👁 감독: " + t.home_name(place) if not place.is_empty() else "💤 쉬는 중", int(c.get("fatigue", 0))], 12, CozyTheme.INK).name = "DetailPlace"
	var bed: bool = t.sup_sleep_bed(id)  # 잠자리 (C-328)
	var sleep := m._detail_label("잠자리: %s%s" % [t.sup_sleep_name(id), "" if bed else " · 쉴 때 피로가 절반만 풀림"], 12, CozyTheme.INK2 if bed else CozyTheme.WARN)
	sleep.name = "DetailSleep"
	sleep.mouse_filter = Control.MOUSE_FILTER_STOP
	sleep.tooltip_text = "" if bed else "동료 숙소를 지으면 피로가 다 풀려요 (연구 「객실」)"
	var hunger: int = t.companion_hunger_stage(id)
	if bool(c.get("kin", false)):  # 혈족: 갈증 · 기분과 까닭 (C-014 · C-015)
		m._detail_label(t.kin_thirst_tip(id), 12, CozyTheme.BAD if hunger > 0 else CozyTheme.INK2).name = "DetailThirst"
		var mood: int = t.kin_mood(id)
		var reasons: PackedStringArray = []
		for r in t.kin_mood_reasons(id):
			reasons.append("· %s %+d" % [r.text, r.value])
		m._detail_label("혈족 기분 %d (기본 %d)\n%s" % [mood, t.rules.kin_mood_base, "\n".join(reasons) if not reasons.is_empty() else "· 특별한 일 없음"], 12, CozyTheme.INK).name = "DetailKinMood"
	elif hunger > 0:
		m._detail_label("%s · 식당에서 같이 먹음" % TerritoryLogic.HUNGER_NAMES[hunger], 12, CozyTheme.WARN)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 6)
	var see := Button.new()
	see.name = "DetailBuilding"
	see.text = "건물 보기"
	see.focus_mode = Control.FOCUS_NONE
	see.disabled = place.is_empty()
	see.tooltip_text = "맡은 건물 창 (관리인은 건물 창의 감독 칸에서 앉혀요)" if not place.is_empty() else "맡은 건물이 없어요 — 건물 창의 감독 칸에서 앉혀요"
	see.pressed.connect(_show_building.bind(id))
	buttons.add_child(see)
	_status_button(buttons, id)
	m._detail.add_child(buttons)


## [상태창 ▸]: 유닛 데이터가 있는 사람만 (무작위 관리인은 전투 유닛이 없음)
func _status_button(box: Control, id: String) -> void:
	if not Units.exists(id):
		return
	var status := Button.new()
	status.name = "DetailStatus"
	status.text = "상태창 ▸"
	status.focus_mode = Control.FOCUS_NONE
	status.tooltip_text = "능력치 · 장비 · 스킬 (「◂ 목록으로」로 돌아옴)"
	status.pressed.connect(func() -> void: m.scene.show_people_status(id))
	box.add_child(status)
