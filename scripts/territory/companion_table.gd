class_name CompanionTable
extends RefCounted
## 사람 큰 창 (C-238)의 「동료」 · 「관리인」 탭: 영지민 탭과 같은 자리 (먼저 볼 카드 · 거르기 · 머리줄 · 사람 쪽지 · 아래 띠 · 상세)를 이 탭 내용으로 채움.
## 웹으로 치면 같은 레이아웃 컴포넌트에 탭마다 다른 「목록 줄 + 상세 패널」을 꽂는 것. 카드 · 칸 모양은 ResidentManager, 상세 부품은 영주 메뉴 (LordPeople) · 상태창 (SupSide) 것을 같이 씀.
## kind = "hunter" (동료, 밤 사냥) · "sup" (관리인, 낮에 건물 감독, C-099 · C-121). 이름 찾기 · 고른 사람 · 정렬 · 거르기는 탭마다 따로.

## 줄 안의 칸 폭
const HUNTER_CELLS: Dictionary = {"name": 184.0, "job": 50.0, "level": 28.0, "power": 150.0, "duty": 120.0, "state": 102.0, "party": 40.0}
const SUP_CELLS: Dictionary = {"name": 262.0, "fit": 120.0, "place": 206.0, "effect": 92.0}
## 머리줄: [key, 글, 폭, 누르면 정렬]
const HUNTER_HEAD: Array = [["name", "이름", 112.0, true], ["star", "★", 68.0, true], ["job", "직업", 50.0, true], ["level", "Lv", 28.0, true],
	["power", "HP · 공격 · 방어", 150.0, false], ["duty", "낮 할 일", 120.0, false], ["fatigue", "상태", 102.0, true], ["party", "파티", 40.0, false]]
const SUP_HEAD: Array = [["name", "이름", 190.0, true], ["star", "★", 68.0, true], ["fit", "솜씨가 맞는 곳", 120.0, false], ["place", "맡은 건물", 206.0, true], ["effect", "효과", 92.0, true]]
const ROW_H: float = 56.0
const FACE: float = 46.0
## 처음 누를 때 방향: true = 큰 값이 위
const FIRST_DESC: Dictionary = {"name": false, "star": true, "job": false, "level": true, "fatigue": true, "place": false, "effect": true}

var m: ResidentManager
var kind: String
## 정렬 칸 (동료 = ★ 높은 순 · 관리인 = 맡은 건물이 없는 사람 먼저, 같으면 ★ → 이름) · 반대로 · 이름 찾기 · 거르기 · 고른 사람 id
var sort_key: String = "star"
var sort_rev: bool = false
var search: String = ""
var filter: String = ""
var pick: String = ""


func _init(p_manager: ResidentManager, p_kind: String) -> void:
	m = p_manager
	kind = p_kind
	sort_key = "star" if kind == "hunter" else "place"


func _run() -> RunState:
	return m.scene.the_run


func _t() -> TerritoryLogic:
	return m.scene.terr


## 이 탭 사람 id 전부 (★ 높은 순 → 이름순)
func all_ids() -> Array[String]:
	return CompanionCards.hunter_ids(_run()) if kind == "hunter" else CompanionCards.supervisor_ids(_run(), _t())


func display_name(id: String) -> String:
	return String(_run().hunter(id).get("name", id)) if kind == "hunter" else Foremen.companion_name(_t(), id)


func star_of(id: String) -> int:
	return clampi(int(_run().hunter(id).get("star", 1)) if kind == "hunter" else Foremen.sup_star(_t(), id), 1, 5)


# ── 거르기 · 정렬 ─────────────────────────────────────

## 거르기 key: 동료 hurt · tired · rest · work · party · job:<직업> / 관리인 idle · misfit · work · star:<n>
func matches(id: String, key: String) -> bool:
	if key == "":
		return true
	if key.begins_with("star:"):
		return star_of(id) == int(key.get_slice(":", 1))
	if kind == "hunter":
		var run: RunState = _run()
		if key.begins_with("job:"):
			return String(run.hunter(id).get("job", "")) == key.get_slice(":", 1)
		var duty: String = String(run.hunter(id).get("duty", "rest"))
		match key:
			"hurt":
				return run.beds.is_hurt(id) or run.injured.has(id)
			"tired":
				return not matches(id, "hurt") and not worry_of(id).is_empty()
			"party":
				return run.hunter_party_ids().has(id)
			"rest":
				return duty == "rest"
			"work":
				return duty not in ["rest", CompanionBeds.DUTY]
		return true
	var place: Dictionary = Foremen.assigned_building(_t(), id)
	match key:
		"idle":
			return place.is_empty()
		"misfit":
			return not place.is_empty() and not CompanionCards.fit_buildings(_t(), id).is_empty() and not Foremen.sup_fits(_t(), id, String(place.id))
		"work":
			return not place.is_empty()
	return true


func _count(key: String) -> int:
	return all_ids().filter(func(id: String) -> bool: return matches(id, key)).size()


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
			return star_of(id)
		"job":
			return job_name(id)
		"level":
			return int(run.levels.get(id, 1))
		"fatigue":  # 다친 사람이 가장 위
			return int((run.fatigue as Dictionary).get(id, 0)) + (1000 if matches(id, "hurt") else 0)
		"place":  # 빈 손 → 안 맞는 곳 → 맞는 곳
			return 0 if matches(id, "idle") else (1 if matches(id, "misfit") else 2)
		"effect":
			return now_percent(id)
	return 0


func sort_by(key: String) -> void:
	if sort_key == key:
		sort_rev = not sort_rev
	else:
		sort_key = key
		sort_rev = false
	m.refresh()


## 누른 거르기를 다시 누르면 풀림
func set_filter(key: String) -> void:
	filter = "" if filter == key else key
	m.refresh()


## ↑ ↓: 위 · 아래 사람 (보이게 따라 굴림)
func step(delta: int) -> void:
	var ids: Array[String] = visible_ids()
	if ids.is_empty():
		return
	pick = ids[clampi(ids.find(pick) + delta, 0, ids.size() - 1)]
	m.refresh()
	m.show_row("CompanionRow_" + pick)


## Enter: 오른쪽의 큰 단추 (동료 = 파티에 넣기 · 빼기, 관리인 = 맡은 건물 보기)
func main_act() -> void:
	var main: Button = m.foot.find_child("DetailParty" if kind == "hunter" else "DetailBuilding", true, false)
	if main != null and not main.disabled:
		main.pressed.emit()


# ── 채우기 (ResidentManager.refresh가 부름) ───────────

func fill() -> void:
	if filter != "" and _count(filter) == 0:  # 고쳐서 아무도 안 남으면 모두 보기로
		filter = ""
	var ids: Array[String] = visible_ids()
	if not all_ids().has(pick) or not ids.is_empty() and not ids.has(pick):  # 거르기 · 이름 찾기에 안 보이는 사람은 오른쪽에도 안 둠
		pick = ""
	if pick == "" and not ids.is_empty():
		pick = ids[0]
	if kind == "hunter":
		_hunter_cards()
	else:
		_sup_cards()
	_fill_filters()
	_fill_head()
	if ids.is_empty():
		_empty()
	for id: String in ids:
		m.rows.add_child(_hunter_row(id) if kind == "hunter" else _sup_row(id))
	if all_ids().is_empty():
		m.detail.add_child(DayKit.text("밤에 구한 사람이 여기에 모여요" if kind == "hunter" else "관리인을 건물에 앉히면 그 건물이 더 빨리 일해요", DayKit.BODY, CozyTheme.INK2, 200.0))
		return
	if kind == "hunter":
		_hunter_quiet(ids)
		_hunter_detail(pick)
	else:
		_sup_quiet()
		_sup_detail(pick)


## 아무도 없음 (처음부터 · 이름 찾기에 안 걸림): 쪽지 한 장에 그림 · 얻는 법 한 줄
func _empty() -> void:
	var none: bool = all_ids().is_empty()
	var who: String = "동료" if kind == "hunter" else "관리인"
	var box: VBoxContainer = DayKit.empty("아직 %s 없습니다" % BattleTypes.josa(who, "이", "가") if none else "맞는 사람이 없어요", LordLook.icon("companion" if kind == "hunter" else "orders"))
	if none:
		var title: Label = box.get_child(-1)
		title.name = "CompanionsEmpty"
		title.add_theme_font_size_override("font_size", DayKit.HEAD)
		title.add_theme_color_override("font_color", CozyTheme.INK)
		var how: Label = DayKit.text("밤 사냥에서 위험에 빠진 사람을 구하면 함께합니다" if kind == "hunter" else "밤에 길 잃은 사람을 데려오면 만날 수 있습니다", DayKit.BODY, CozyTheme.INK2)
		how.name = "CompanionsHow"
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(how)
	var sheet: PanelContainer = ResidentManager.paper(24.0)
	sheet.add_child(box)
	m.rows.add_child(sheet)


## 먼저 볼 카드 넷: 다친 사람 [치료] · 지친 사람 [쉬게] · 쉬는 사람 · 오늘 밤 파티 [고르기]
func _hunter_cards() -> void:
	var run: RunState = _run()
	_care("hurt", "다친 사람", "bed", CozyTheme.PINK, "다쳐서 돌아온 동료", _send("hurt", CompanionBeds.DUTY, "치료", "빈 치료소 침대에 눕혀요"))
	_care("tired", "지친 사람", "fatigue", CozyTheme.PEACH, "피로가 쌓인 동료", _send("tired", "rest", "쉬게", "오늘 낮 할 일을 쉬기로"))
	_care("rest", "쉬는 사람", "house", CozyTheme.SKY, "낮 할 일이 쉬기인 동료")
	var choose: Button = m.small_button("고르기", func() -> void: m.scene.lord_menu.open("party"), "HunterPartyChip", "파티 창에서 대열까지 보며 골라요")
	choose.disabled = false
	var level: int = run.guild_level()
	var card: Button = m.care_card("party", "오늘 밤 파티", "%d / %d" % [run.hunter_party_ids().size(), maxi(run.hunter_slots(), run.prologue_mates().size())], not run.hunter_party_ids().is_empty(), LordLook.icon("flag"), CozyTheme.LILAC,
		filter == "party", "오늘 밤 같이 나갈 동료%s" % (" (길드 %d레벨)" % level if level > 0 else ""), set_filter.bind("party"), choose)
	card.size_flags_stretch_ratio = 1.1


func _care(key: String, title: String, icon: String, tint: Color, tip: String, fix: Button = null) -> void:
	var count: int = _count(key)
	m.care_card(key, title, str(count), count > 0, LordLook.icon(icon), tint, filter == key, "%s %d명" % [tip, count], set_filter.bind(key), fix)


## 한 번에 고치는 단추: key에 걸린 사람 가운데 바꿀 수 있는 사람의 낮 할 일을 duty로 (바꿀 사람이 없으면 null)
func _send(key: String, duty: String, words: String, tip: String) -> Button:
	var ids: Array = all_ids().filter(func(id: String) -> bool: return matches(id, key) and _can_duty(id, duty))
	if ids.is_empty():
		return null
	return m.small_button(words, func() -> void: give_duty(ids, duty), "Send_" + key, tip)


func _can_duty(id: String, duty: String) -> bool:
	var run: RunState = _run()
	return String(run.hunter(id).get("duty", "rest")) != duty and run.duty_block(id, duty) == "" and (not run.duty_applied or run.beds.is_hurt(id))


## 여러 명의 낮 할 일을 한꺼번에 (자리가 차면 거기서 멈춤)
func give_duty(ids: Array, duty: String) -> void:
	var done: int = 0
	for id: String in ids:
		if _can_duty(id, duty) and _run().set_duty(id, duty) == "":
			done += 1
	m.scene.prompt.text = "%d명의 낮 할 일을 바꿨어요.%s" % [done, " %d명은 자리가 없어요." % (ids.size() - done) if done < ids.size() else ""]
	m.scene.refresh()


## 먼저 볼 카드 셋: 빈 손 [앉히기] · 안 맞는 곳 · 감독 중
func _sup_cards() -> void:
	var fix: Button = null
	if _count("idle") > 0 and not _free_seats().is_empty():
		fix = m.small_button("모두 앉히기", seat_all, "SeatAll", "빈 손인 관리인을 비어 있는 건물에 (솜씨가 맞는 곳부터)")
	_care("idle", "빈 손", "fatigue", CozyTheme.LEMON, "맡은 건물이 없는 관리인", fix)
	_care("misfit", "안 맞는 곳", "suspicion", CozyTheme.PEACH, "솜씨와 다른 건물을 맡은 관리인")
	_care("work", "감독 중", "craft", CozyTheme.MINT, "건물을 맡은 관리인")


## [관리인, 건물 uid]: 빈 손 × 비어 있는 건물을 솜씨가 맞는 짝부터 하나씩
func _free_seats() -> Array[Array]:
	var t: TerritoryLogic = _t()
	var pairs: Array[Array] = []
	var used: Dictionary = {}
	for want_fit: bool in [true, false]:
		for id: String in all_ids():
			if used.has(id) or not matches(id, "idle"):
				continue
			for entry: Dictionary in SupSide.seats(t, id):
				if entry.who == "" and bool(entry.fit) == want_fit and not used.has(int(entry.b.uid)):
					pairs.append([id, int(entry.b.uid)])
					used[id] = true
					used[int(entry.b.uid)] = true
					break
	return pairs


func seat_all() -> void:
	var pairs: Array[Array] = _free_seats()
	for pair: Array in pairs:
		Foremen.assign(_t(), String(pair[0]), int(pair[1]))
	m.scene.prompt.text = "관리인 %d명이 감독을 시작해요" % pairs.size()
	m.scene.refresh()


## 거르기 한 줄: 전부 + 직업마다 (동료) · ★마다 (관리인). 한 가지뿐이면 전부만
func _fill_filters() -> void:
	var tabs: Array = [["", "전부", ""]]
	if kind == "hunter":
		tabs.append(["work", "일하는 중", "craft"])
	var seen: Array[String] = []
	for id: String in all_ids():
		var key: String = "job:" + String(_run().hunter(id).get("job", "")) if kind == "hunter" else "star:%d" % star_of(id)
		if not seen.has(key):
			seen.append(key)
			tabs.append([key, job_name(id) if kind == "hunter" else "★".repeat(star_of(id)), ""])
	if seen.size() < 2:
		tabs = tabs.filter(func(e: Array) -> bool: return not String(e[0]).contains(":"))
	for entry: Array in tabs:
		var key: String = entry[0]
		m.filter_tab("Filter_" + (key.replace(":", "_") if key != "" else "all"), "%s %d" % [entry[1], _count(key)], String(entry[2]), filter == key, set_filter.bind(key))


func _fill_head() -> void:
	for col: Array in (HUNTER_HEAD if kind == "hunter" else SUP_HEAD):
		var key: String = col[0]
		var width: float = col[2]
		if not bool(col[3]):
			var label: Label = DayKit.text(String(col[1]), DayKit.NOTE, CozyTheme.INK2)
			if key == "party":
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			m.head_row.add_child(ResidentManager.make_cell(label, width, ResidentManager.HEAD_H))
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
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", DayKit.NOTE)
		button.add_theme_color_override("font_color", ResidentManager.GOLD if sort_key == key else CozyTheme.INK2)
		button.tooltip_text = {"fatigue": "다친 사람 · 피로가 높은 사람부터", "place": "맡은 건물이 없는 사람부터"}.get(key, "눌러서 %s 순으로" % String(col[1])) + " (다시 누르면 반대)"
		button.pressed.connect(sort_by.bind(key))
		ResidentManager.no_pad(button)
		m.head_row.add_child(ResidentManager.make_cell(button, width, ResidentManager.HEAD_H))


# ── 사람 쪽지 한 줄 ───────────────────────────────────

## 줄 바탕 단추 + 안쪽 칸 줄 (영지민 창과 같은 모양). 두 번 누르면 지도에서 보기. warm = 먼저 볼 사람 (노란 바탕)
func _row_frame(id: String, tip: String, warm: bool) -> Array:
	var button := Button.new()
	button.name = "CompanionRow_" + id
	button.custom_minimum_size.y = ROW_H
	button.focus_mode = Control.FOCUS_NONE
	ResidentManager.row_style(button, warm, id == pick)
	button.tooltip_text = tip + "\n두 번 누르면 지도에서 보기"
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
			look_at(id))
	button.pressed.connect(func() -> void:
		pick = id
		m.refresh())
	var row: HBoxContainer = DayKit.row(ResidentManager.GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -6
	button.add_child(row)
	return [button, row]


func _cell(row: HBoxContainer, what: Control, key: String) -> void:
	row.add_child(ResidentManager.make_cell(what, float((HUNTER_CELLS if kind == "hunter" else SUP_CELLS)[key]), ROW_H))


func _text_cell(row: HBoxContainer, key: String, node_name: String, text: String, color: Color = CozyTheme.INK, size: int = DayKit.NOTE) -> void:
	var label: Label = DayKit.text(text, size, color)
	label.name = node_name
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cell(row, label, key)


## 얼굴 (★ 색 바탕) + 이름 / ★
func _name_cell(row: HBoxContainer, id: String, text: String) -> void:
	var cell: HBoxContainer = DayKit.row(8)
	cell.add_child(_face(id, FACE))
	var words: VBoxContainer = DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(words)
	var label: Label = DayKit.text(text, DayKit.BODY)
	label.name = "RowName_" + id
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(label)
	var stars: Label = DayKit.text("★".repeat(star_of(id)), DayKit.NOTE, ResidentManager.GOLD)
	stars.name = "RowStar_" + id
	words.add_child(stars)
	_cell(row, cell, "name")


## 얼굴 사진 한 장: 영주 메뉴의 카드와 같은 그림 · 같은 ★ 색 바탕
func _face(id: String, side: float, tall: float = 0.0) -> PanelContainer:
	var tint: Color = CardTile.STAR_COLORS[star_of(id)]
	var photo := PanelContainer.new()
	photo.add_theme_stylebox_override("panel", CozyTheme.tile(tint.lerp(CozyTheme.PAPER, 0.55), tint, 2.0))
	photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	photo.clip_contents = true
	photo.add_child(LordLook.portrait(LordLook.face(_run(), _t(), id), Vector2(side - 4.0, (tall if tall > 0.0 else side) - 4.0)))
	return photo


func job_name(id: String) -> String:
	var job: String = String(_run().hunter(id).get("job", ""))
	return String(_t().rules.hunter_job_names.get(job, job))


## 동료의 걱정거리 하나 [글, 바탕, 그림] (없으면 빈 목록): 부상 > 쓰러지기 직전 > 지침. 영주 메뉴 「동료」와 같은 판정
func worry_of(id: String) -> Array:
	var said: Array = LordPeople.state_of(_run(), id)
	if said[1] == CozyTheme.MINT:
		return []
	return [said[0], said[1], LordLook.icon("bed" if _run().beds.is_hurt(id) or _run().injured.has(id) else "fatigue")]


func _hunter_row(id: String) -> Button:
	var run: RunState = _run()
	var in_party: bool = run.hunter_party_ids().has(id)
	var tired: int = int(run.fatigue.get(id, 0))
	var worry: Array = worry_of(id)
	var frame: Array = _row_frame(id, "%s · %s Lv %d · 피로 %d → 오늘 저녁 %d%s" % [display_name(id), job_name(id), int(run.levels.get(id, 1)), tired, run.evening_fatigue(id), "\n⚔ 오늘 밤 파티" if in_party else ""], not worry.is_empty())
	var row: HBoxContainer = frame[1]
	_name_cell(row, id, "%s%s" % [display_name(id), " ⚔" if in_party else ""])
	_text_cell(row, "job", "RowJob_" + id, job_name(id))
	_text_cell(row, "level", "RowLevel_" + id, str(int(run.levels.get(id, 1))))
	var power: HBoxContainer = DayKit.row(4)
	power.name = "RowPower_" + id
	var stats: Dictionary = LordLook.stats_of(run, id)
	for key: String in stats:
		var pair: HBoxContainer = DayKit.row(3)
		pair.custom_minimum_size.x = 56 if key == "HP" else 42
		pair.add_child(DayKit.picture(LordLook.icon(String(LordLook.STATS[key][0])), 16.0))
		pair.add_child(DayKit.text(str(int(stats[key])), DayKit.NOTE))
		power.add_child(pair)
	_cell(row, power, "power")
	var day: HBoxContainer = DayKit.row(4)
	day.name = "RowDay_" + id
	day.add_child(DayKit.picture(LordLook.icon(String(LordLook.DUTY_ICONS.get(String(run.hunter(id).get("duty", "rest")), "fatigue"))), 16.0))
	var duty: OptionButton = CompanionCards.duty_pick(run, id, m.scene.refresh, 0.0, "")
	duty.name = "RowDuty_" + id
	duty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	duty.custom_minimum_size.y = 30
	CozyTheme.style_button(duty, CozyTheme.PAPER2, 6.0)
	day.add_child(duty)
	_cell(row, day, "duty")
	var state: HBoxContainer = DayKit.row(4)
	state.name = "RowState_" + id
	state.add_child(PersonLook.badge(String(worry[0]), worry[1], DayKit.NOTE, "", worry[2]) if not worry.is_empty() else DayKit.text("피로 %d" % tired, DayKit.NOTE, CozyTheme.INK2))
	_cell(row, state, "state")
	var why: String = party_block(id)
	var party: Button = DayKit.pick_card(in_party, _toggle_party.bind(id), "RowParty_" + id, CozyTheme.PAPER2)
	party.disabled = why != ""
	party.tooltip_text = why if why != "" else ("오늘 밤 파티에서 빼기" if in_party else "오늘 밤 파티에 넣기")
	var flag: TextureRect = DayKit.picture(LordLook.icon("flag"), 32.0)
	flag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	flag.modulate.a = 1.0 if in_party else 0.25
	party.add_child(flag)
	var hold := CenterContainer.new()
	hold.name = "RowFlag_" + id
	party.custom_minimum_size = Vector2(38, 38)
	hold.add_child(party)
	_cell(row, hold, "party")
	var keep: Array[Control] = [duty, party]
	m.ignore_mouse(row, keep)
	return frame[0]


func _toggle_party(id: String) -> void:
	_run().party_toggle(id)
	m.scene.refresh()


func now_percent(id: String) -> int:
	var place: Dictionary = Foremen.assigned_building(_t(), id)
	return SupSide.percent(_t(), id, String(place.id)) if not place.is_empty() else 0


func _sup_row(id: String) -> Button:
	var t: TerritoryLogic = _t()
	var place: Dictionary = Foremen.assigned_building(t, id)
	var traits: String = Foremen.sup_trait_names(t, id)
	var frame: Array = _row_frame(id, "%s · 관리인%s" % [Foremen.companion_name(t, id), "\n특성: " + traits if traits != "" else ""], place.is_empty())
	var row: HBoxContainer = frame[1]
	_name_cell(row, id, ("명인 " if star_of(id) >= 5 else "") + Foremen.companion_name(t, id))
	var fits: Array[String] = CompanionCards.fit_buildings(t, id)
	var fit: HBoxContainer = DayKit.row(6)
	fit.name = "RowFit_" + id
	if not fits.is_empty():
		fit.add_child(DayKit.picture(PixelArt.td_level(fits[0], 1), 32.0))
	fit.add_child(DayKit.text(TerritoryLogic.building_data(fits[0]).display_name if not fits.is_empty() else "어디나", DayKit.NOTE, CozyTheme.INK if not fits.is_empty() else CozyTheme.INK2))
	_cell(row, fit, "fit")
	var at: HBoxContainer = DayKit.row(6)
	at.name = "RowPlace_" + id
	if not place.is_empty():
		at.add_child(DayKit.picture(PixelArt.td_level(String(place.id), int(place.get("level", 1))), 40.0))
	var seat: OptionButton = SupSide.seat_pick(m.scene, id, "RowSeat_" + id)
	if place.is_empty():
		seat.text = "자리 정하기"
	seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.custom_minimum_size.y = 30
	seat.add_theme_font_size_override("font_size", DayKit.NOTE)
	CozyTheme.style_button(seat, CozyTheme.PAPER2 if not place.is_empty() else CozyTheme.MINT, 6.0)
	at.add_child(seat)
	_cell(row, at, "place")
	var effect: VBoxContainer = DayKit.column(-2)
	effect.name = "RowEffect_" + id
	effect.alignment = BoxContainer.ALIGNMENT_CENTER
	if place.is_empty():
		effect.add_child(DayKit.text("—", DayKit.NOTE, CozyTheme.INK3))
	else:
		var good: bool = Foremen.sup_fits(t, id, String(place.id))
		effect.add_child(DayKit.text("+%d%%" % now_percent(id), DayKit.HEAD, CozyTheme.GOOD if good else CozyTheme.INK))
		if good or matches(id, "misfit"):
			effect.add_child(DayKit.text("딱 맞음" if good else "안 맞는 곳", DayKit.NOTE, CozyTheme.GOOD if good else CozyTheme.WARN))
	_cell(row, effect, "effect")
	var keep: Array[Control] = [seat]
	m.ignore_mouse(row, keep)
	return frame[0]


# ── 지도에서 보기 ─────────────────────────────────────

## 지도 위 이 사람의 칸 (없으면 x = −9999)
func map_cell(id: String) -> Vector2:
	var a: Dictionary = _t().logistics.agents.get(("h:" if kind == "hunter" else "c:") + id, {})
	return Vector2(-9999, -9999) if a.is_empty() else Vector2(a.cell)


## 창을 닫고 카메라를 이 사람에게
func look_at(id: String) -> void:
	var at: Vector2 = map_cell(id)
	if at.x <= -9000.0:
		return
	m.scene.close_selection()
	m.scene.grid_view.focus_cell(at + Vector2(0.5, 0.5))


# ── 아래 띠 ───────────────────────────────────────────

## 동료: 밤 보너스 … [보이는 n명 한꺼번에 ▾]
func _hunter_quiet(ids: Array[String]) -> void:
	var bonuses: Array[String] = BuildingLevels.night_bonuses(_t())
	var said: String = " · ".join(bonuses.map(func(b: String) -> String: return String(TerritoryLogic.BONUS_TEXT.get(b, b))))
	var words: Label = DayKit.text("밤 보너스: " + (said if said != "" else "없음 (건물을 2레벨로 올리면 생겨요)"), DayKit.NOTE, CozyTheme.INK2)
	words.name = "NightBonus"
	words.tooltip_text = words.text
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.clip_text = true
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.quiet.add_child(DayKit.picture(LordLook.icon("star"), 16.0))
	m.quiet.add_child(words)
	if ids.size() < 2:
		return
	var all := OptionButton.new()
	all.name = "DutyAll"
	all.focus_mode = Control.FOCUS_NONE
	all.fit_to_longest_item = false
	all.custom_minimum_size = Vector2(190, 30)
	all.add_theme_font_size_override("font_size", DayKit.NOTE)
	all.tooltip_text = "위에 보이는 동료의 낮 할 일을 한 번에 바꿔요 (거르기를 먼저 누르면 그 사람들만)"
	CozyTheme.style_button(all, CozyTheme.MINT, 6.0)
	for entry: Array in RunState.DUTIES:
		all.add_item(String(entry[1]))
		all.set_item_disabled(all.item_count - 1, not ids.any(func(id: String) -> bool: return _can_duty(id, String(entry[0]))))
	all.select(-1)
	all.text = "%d명 낮 할 일 한꺼번에" % ids.size()
	all.disabled = m.scene.day_done
	all.item_selected.connect(func(i: int) -> void:
		var duty: String = String(RunState.DUTIES[i][0])
		give_duty(ids.filter(func(id: String) -> bool: return String(_run().hunter(id).get("duty", "rest")) != duty), duty))
	m.quiet.add_child(all)


## 관리인: 일꾼은 있는데 관리인이 없는 건물
func _sup_quiet() -> void:
	var t: TerritoryLogic = _t()
	var open: Array = t.buildings.filter(func(b: Dictionary) -> bool:
		return String(b.get("assigned", "")) == "" and int(b.get("days_left", 0)) == 0 and Foremen.can_supervise(TerritoryLogic.building_data(b.id)) and not t.book.sent_to(int(b.uid)).is_empty())
	var names: Array = open.map(func(b: Dictionary) -> String: return t.home_name(b))
	var words: Label = DayKit.text("관리인이 없는 일터 %d곳: %s" % [open.size(), " · ".join(names)] if not open.is_empty() else "일꾼이 있는 일터마다 관리인이 있어요", DayKit.NOTE, CozyTheme.INK2)
	words.name = "OpenSeats"
	words.custom_minimum_size.y = 30
	words.clip_text = true
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.tooltip_text = words.text
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	m.quiet.add_child(DayKit.picture(LordLook.icon("house"), 16.0))
	m.quiet.add_child(words)


# ── 오른쪽 상세 ───────────────────────────────────────

## 머리: 사진 · 이름 (이 창에서 가장 큰 글) · ★ · 한 줄 · 특성 딱지
func _detail_head(id: String, info: Dictionary, sub: String) -> void:
	var head: HBoxContainer = DayKit.row(10)
	head.name = "DetailHead"
	head.add_child(_face(id, 84.0, 100.0))
	var words: VBoxContainer = DayKit.column(3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var who: String = String(info.name)
	var title: Label = DayKit.text(who, DayKit.TITLE if who.length() <= 7 else DayKit.HEAD, CozyTheme.INK, 120.0)
	title.name = "DetailName"
	words.add_child(title)
	words.add_child(LordPeople.stars(int(info.star)))
	words.add_child(DayKit.text(sub, DayKit.NOTE, CozyTheme.INK2, 120.0))
	words.add_child(SupSide.traits(info.traits, DayKit.NOTE))
	m.detail.add_child(head)


func _hunter_detail(id: String) -> void:
	var run: RunState = _run()
	var info: Dictionary = CompanionCards.info_hunter(run, _t().rules, id)
	var level: int = int(run.levels.get(id, 1))
	_detail_head(id, info, "%s · Lv %d" % [job_name(id), level])
	var stats: HBoxContainer = DayKit.row(4)
	stats.name = "DetailStats"
	var now: Dictionary = LordLook.stats_of(run, id)
	var best: Dictionary = LordLook.best_stats(run)
	for key: String in now:
		var chip: PanelContainer = LordLook.chip(key, int(now[key]), int(now[key]) >= int(best[key]))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = key + (" · 동료 가운데 가장 높음" if int(now[key]) >= int(best[key]) else "")
		stats.add_child(chip)
	m.detail.add_child(stats)
	var worry: Array = worry_of(id)
	if not worry.is_empty():
		m.detail.add_child(SupSide.strip(run.beds.full_text(id) if run.beds.is_hurt(id) else "%s · 오늘 저녁 피로 %d" % [worry[0], run.evening_fatigue(id)], worry[1], worry[2], DayKit.NOTE))
	if run.blood_heal_cost(id) > 0:
		m.detail.add_child(StatusScreen.heal_button(run, id, m.scene.refresh))
	m.detail.add_child(CompanionCards.duty_buttons(run, id, m.scene.refresh))
	m.detail.add_child(LordPeople.gear_row(m.scene, id, true))
	var gift: Control = LordPeople.talent_row(m.scene, id, 220.0)
	if gift != null:
		m.detail.add_child(gift)
	m.detail.add_child(PersonLook.stat_line("star", "경험치", 100 if level >= run.level_cap_of(id) else clampi(roundi(100.0 * int(run.exp.get(id, 0)) / maxi(run.exp_to_next(level), 1)), 0, 100), CozyTheme.HONEY,
		"최고 레벨" if level >= run.level_cap_of(id) else "%d / %d" % [int(run.exp.get(id, 0)), run.exp_to_next(level)]))
	_foot_button("지도", look_at.bind(id), "DetailGo", "창을 닫고 이 동료에게로").disabled = map_cell(id).x <= -9000.0
	_status_button(id)
	var why: String = party_block(id)
	var inside: bool = run.party_pick.has(id) or run.prologue_mates().has(id)
	var party: Button = _foot_button("파티에서 빼기" if inside else "파티에 넣기", _toggle_party.bind(id), "DetailParty", why if why != "" else "오늘 밤 파티 (파티 창과 같음)")
	_main_look(party, CozyTheme.PEACH if inside else CozyTheme.MINT)
	party.disabled = why != ""
	if why != "":
		var said: Label = DayKit.text(why, DayKit.NOTE, CozyTheme.BAD, 200.0)
		said.name = "DetailPartyWhy"
		m.detail.add_child(said)
		m.detail.move_child(said, 2)  # 못 넣는 까닭은 능력치 바로 아래에


func _foot_button(words: String, act: Callable, node_name: String, tip: String) -> Button:
	var b: Button = DayKit.button(words, "plain", act, node_name)
	b.tooltip_text = tip
	m.foot.add_child(b)
	return b


func _main_look(b: Button, tint: Color) -> void:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.style_button(b, tint, 7.0)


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
	var place: Dictionary = Foremen.assigned_building(t, id)
	_detail_head(id, info, SupSide.role_text(t, id))
	var worry: Control = SupSide.trouble(t, id, DayKit.NOTE)
	if worry != null:
		m.detail.add_child(worry)
	if not place.is_empty():
		m.detail.add_child(SupSide.post_line(m.scene, id, place, DayKit.BODY))
	var good: bool = not place.is_empty() and Foremen.sup_fits(t, id, String(place.id))
	var parts: Array[Control] = [ResidentManager.title_text("어울리는 건물" if place.is_empty() else "옮길 만한 건물"), SupSide.place_cards(m.scene, id, DayKit.NOTE, 3 if good else 6),
		ResidentManager.title_text("효과 · 특성"), SupSide.about(t, id, info, DayKit.NOTE)]
	for i: int in ([2, 3, 0, 1] if good else [0, 1, 2, 3]):  # 딱 맞는 곳에 있으면 옮길 곳은 맨 아래
		m.detail.add_child(parts[i])
	_foot_button("지도", look_at.bind(id), "DetailGo", "창을 닫고 이 관리인에게로").disabled = map_cell(id).x <= -9000.0
	_status_button(id)
	var see: Button = _foot_button("건물 보기", func() -> void: m.scene.focus_building(int(place.uid)), "DetailBuilding", "맡은 건물 창" if not place.is_empty() else "맡은 건물이 없어요")
	_main_look(see, CozyTheme.PEACH)
	see.disabled = place.is_empty()


## [상태창]: 유닛 데이터가 있는 사람만 (무작위 관리인은 전투 유닛이 없음)
func _status_button(id: String) -> void:
	if Units.exists(id):
		_foot_button("상태창", func() -> void: m.scene.show_people_status(id), "DetailStatus", "능력치 · 장비 · 스킬 (「◂ 목록으로」로 돌아옴)")
