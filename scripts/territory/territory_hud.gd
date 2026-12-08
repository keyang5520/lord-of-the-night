class_name TerritoryHud
extends RefCounted
## 건설 재료 칸에 보이는 자원 (C-021: 판자 · 벽돌 더함)
const MATERIALS: Array[String] = ["wood", "stone", "plank", "brick", "iron"]
## 영지 HUD (screens.md ⑧-1, 팀버본식 배치). 화면 조각만 만들고 숫자를 채움 — 규칙은 TerritoryLogic, 누르면 영지 화면(scene)의 함수를 부름.
## ① 왼쪽 위 영지민 패널 · ② 자원 바 · ③ 오른쪽 위 날짜·시간 · ⑤ 성 문장  /  ④ 왼쪽 아래 사건 기록 · ⑥ 아래 도구 바.
## 버튼 아이콘은 Tabler Icons (MIT, assets/icons/). 그래픽 단계에서 고딕 아이콘으로 바꿔도 자리는 그대로.

const ICON_PATH: String = "res://assets/icons/%s.svg"
## 도구 바 버튼 크기 (아이콘 20 + 글자 11)
const TOOL_SIZE: Vector2 = Vector2(40, 46)
const DAY_START: int = 360
const DAY_END: int = 1080
## 도구 바: Tabler 아이콘 이름 → 도트 아이콘 (assets/pixel/icons, R-11)
const PIXEL_ICONS: Dictionary = {
	"pointer": "select", "bulldozer": "demolish", "axe": "clear", "shovel": "gather",
	"home": "house", "meat": "food", "pick": "material", "droplet": "blood", "coins": "gold", "hammer": "craft",
	"first-aid-kit": "support", "skull": "fear", "sparkles": "special", "tool": "ruin",
	"users": "servants", "sword": "companion", "route": "dispatch", "clipboard-list": "orders", "menu-2": "menu",
}
const DIM: Color = Color(1, 1, 1, 0.55)
const UP_COLOR: Color = Color(0.45, 0.9, 0.45)
const DOWN_COLOR: Color = Color(1.0, 0.45, 0.4)
## 영지 상태 3칸 색 (screens.md ⑧-1 ②-1): 초록 · 노랑 · 빨강
const GOOD: Color = Color(0.55, 0.9, 0.55)
const WARN: Color = Color(1.0, 0.85, 0.35)
const BAD: Color = Color(1.0, 0.4, 0.35)

## 건물 묶음 (buildings.csv category). "ruin" = 남은 폐허 (잔해 뒤지기, C-038)
const GROUPS: Array[Dictionary] = [
	{"id": "housing", "label": "주거", "icon": "home"},
	{"id": "food", "label": "식량", "icon": "meat"},
	{"id": "material", "label": "재료", "icon": "pick"},
	{"id": "blood", "label": "피", "icon": "droplet", "color": Color(1.0, 0.4, 0.4)},
	{"id": "gold", "label": "금화", "icon": "coins"},
	{"id": "craft", "label": "제작", "icon": "hammer"},
	{"id": "support", "label": "지원", "icon": "first-aid-kit"},
	{"id": "fear", "label": "공포", "icon": "skull"},
	{"id": "special", "label": "특수", "icon": "sparkles"},
	{"id": "ruin", "label": "잔해", "icon": "tool"},
]
## 오버레이 4개 (③ 3줄): id → [아이콘, 툴팁]
const OVERLAYS: Dictionary = {
	"range": ["circle-dashed", "범위: 식당·광장 (기분 +), 교수대 (기분 −), 우물"],
	"mood": ["map-2", "기분 지도: 집마다 사는 영지민의 기분 평균 (초록 좋음 · 빨강 나쁨)"],
	"lodging": ["ruler-measure", "숙소 거리: 숙소에서 10칸 넘게 떨어진 건물은 효율 −10%"],
	"mana": ["bolt", "마력선 (영지 2단계부터)"],
}

var scene: Node
var _t: TerritoryLogic

# ① 영지민 패널 (3줄째를 누르면 일자리 목록이 펼쳐짐, C-006 3장)
var _people_rows: Array[Button] = []
var _warn: Label
## 「일 현황」 칸 (screens.md ⑧-1, C-020): 영지민 패널 바로 아래, 늘 떠 있음
var _status_box: VBoxContainer
## 위 영지 상태 3칸 (의심 · 피로 평균 · 포만감 평균, screens.md ⑧-1 ②-1): key → {panel, value}
var _state_cells: Dictionary = {}
# ② 자원 바: 칸 id → {value: Label, trend: Label, sub: Control, panel: PanelContainer}
var _cells: Dictionary = {}
## 자원 바 패널 (아이콘 + 숫자 한 줄)
var res_strip: PanelContainer
# ③ 날짜·시간
var _day_label: Label
var _moon: TextureRect
var _speed_buttons: Array[Button] = []
## 근무 시간 − + · 「16 h」 · 24시간 시계 (C-039)
var _hours_less: Button
var _hours_more: Button
var _hours_label: Label
var _dial: DayDial
var _countdown: Button
var _overlay_buttons: Dictionary = {}
# ④ 사건 기록 (접기)
var _log_button: Button
var _log_toggle: Button
# ⑥ 도구 바
var _tool_buttons: Dictionary = {}
var _group_buttons: Dictionary = {}
## 지금 떠 있는 작은 창 (묶음 목록 · 자원 펼치기 · 성 메뉴 …)과 그 열쇠
var popup: PanelContainer
var popup_key: String = ""
var _popup_anchor: Control
var _popup_above: bool = false
var _blink: float = 0.0
## 영주 집 문장 (C-028: 영주 집 탭으로 옮겨 숨김)
var crest: Button
## 다음 일까지 넘기기 (C-031)
var skip_button: Button


func _init(p_scene: Node) -> void:
	scene = p_scene
	_t = scene._t


static func icon(id: String) -> Texture2D:
	return load(ICON_PATH % id)


# ── 만들기 ────────────────────────────────────────────

## 위 줄: ① 영지민 패널 | ② 자원 바 | ③ 날짜·시간 | ⑤ 성 문장
func build_top(parent: Container) -> void:
	var row := HBoxContainer.new()
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # Tabler SVG 아이콘은 부드럽게 (도트 그림만 Nearest)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	# ①
	var people := VBoxContainer.new()
	people.add_theme_constant_override("separation", 0)
	people.custom_minimum_size = Vector2(216, 0)
	var people_panel: PanelContainer = _panel(people)
	people_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(people_panel)
	for i in 3:
		var button := _flat_button(["mood-smile", "home", "hammer"][i], 12)
		button.clip_text = true
		var filter: String = ["", "homeless", "job"][i]
		button.pressed.connect(func() -> void: scene._open_residents(filter))
		people.add_child(button)
		_people_rows.append(button)
	_warn = Label.new()
	_warn.add_theme_font_size_override("font_size", 11)
	_warn.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	people.add_child(_warn)
	_status_box = VBoxContainer.new()
	_status_box.add_theme_constant_override("separation", 0)
	people.add_child(_status_box)
	# ②
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	# ② 아이콘 + 숫자 한 줄 (2026-12-08): 피 · 금화 · 나무 · 돌 · 판자 · 벽돌 · 철 · 음식 · 고정 칸 2 | ②-1 의심 · 피로 · 포만
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 0)
	res_strip = _panel(strip)
	res_strip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.add_child(res_strip)
	for key: String in ["blood", "gold"] + MATERIALS + ["food", "pin0", "pin1"]:
		_res_cell(strip, key)
	var sep := VSeparator.new()
	sep.add_theme_constant_override("separation", 8)
	strip.add_child(sep)
	for key: String in ["suspicion", "fatigue", "satiety"]:
		_state_cell(strip, key)
	# ③
	var time := VBoxContainer.new()
	time.add_theme_constant_override("separation", 2)
	time.custom_minimum_size = Vector2(230, 0)
	var time_panel: PanelContainer = _panel(time)
	time_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(time_panel)
	var line1 := HBoxContainer.new()
	time.add_child(line1)
	_day_label = Label.new()
	_day_label.add_theme_font_size_override("font_size", 13)
	line1.add_child(_day_label)
	_moon = TextureRect.new()
	_moon.texture = icon("moon")
	_moon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moon.custom_minimum_size = Vector2(16, 16)
	_moon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line1.add_child(_moon)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line1.add_child(spacer)
	skip_button = Button.new()
	skip_button.name = "SkipButton"
	skip_button.text = "▶▶▶"
	skip_button.tooltip_text = "다음 일까지 넘기기: 할 게 없을 때만 (급한 일 없음 · 지을 수 있는 게 없음). 다음 일이 생기면 멈춤 (C-031)"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.visible = false
	skip_button.pressed.connect(func() -> void: scene.start_skip())
	line1.add_child(skip_button)
	var menu_small := _icon_button("menu-2", "메뉴: 설정 · 저장 · 나가기 (C-028)")
	menu_small.name = "MenuButton"
	menu_small.pressed.connect(func() -> void: toggle_popup("menu", menu_small, false, _menu_popup))
	line1.add_child(menu_small)
	_build_clock(time)
	var line3 := HBoxContainer.new()
	line3.add_theme_constant_override("separation", 2)
	time.add_child(line3)
	_countdown = _flat_button("calendar-event", 11)
	_countdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_countdown.pressed.connect(func() -> void: toggle_popup("calendar", _countdown, false, _calendar_popup))
	line3.add_child(_countdown)
	for id: String in OVERLAYS:
		var button := _icon_button(OVERLAYS[id][0], OVERLAYS[id][1])
		button.toggle_mode = true
		button.toggled.connect(func(on: bool) -> void:
			scene._overlays[id] = on
			scene._grid.queue_redraw())
		line3.add_child(button)
		_overlay_buttons[id] = button
	# ⑤
	crest = Button.new()
	crest.icon = icon("building-castle")
	crest.tooltip_text = "영주 집 메뉴: 지하 감옥 · 장터 · 라이벌 · 카드 · 승급 의식 · 저장"
	crest.custom_minimum_size = Vector2(44, 44)
	crest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	crest.focus_mode = Control.FOCUS_NONE
	crest.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var crest_style := StyleBoxFlat.new()
	crest_style.bg_color = Color(0.35, 0.12, 0.18)
	crest_style.border_color = Color(0.85, 0.7, 0.35)
	crest_style.set_border_width_all(2)
	crest_style.set_corner_radius_all(22)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		crest.add_theme_stylebox_override(state, crest_style)
	crest.pressed.connect(func() -> void: toggle_popup("castle", crest, false, _castle_popup))
	row.add_child(crest)


## 아래 줄: ④ 사건 기록 | ⑥ 도구 바 (도구 · 건물 · 관리)
func build_bottom(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # Tabler SVG는 부드럽게, 도구 바 도트 아이콘만 Nearest
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var log_box := VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 0)
	_log_toggle = Button.new()
	_log_toggle.flat = true
	_log_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_log_toggle.focus_mode = Control.FOCUS_NONE
	_log_toggle.add_theme_font_size_override("font_size", 11)
	_log_toggle.pressed.connect(func() -> void:
		scene._set_pref("log_open", not scene._pref("log_open", true))
		refresh())
	log_box.add_child(_log_toggle)
	_log_button = Button.new()
	_log_button.flat = true
	_log_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_log_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_log_button.clip_text = true
	_log_button.custom_minimum_size = Vector2(220, 0)
	_log_button.add_theme_font_size_override("font_size", 11)
	_log_button.focus_mode = Control.FOCUS_NONE
	_log_button.tooltip_text = "사건 기록: 누르면 오늘 전체 기록"
	_log_button.pressed.connect(func() -> void: toggle_popup("log", _log_button, true, _log_popup))
	log_box.add_child(_log_button)
	var log_panel: PanelContainer = _panel(log_box)
	log_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(log_panel)
	var tools := HBoxContainer.new()
	tools.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tools.add_theme_constant_override("separation", 6)
	var tools_panel: PanelContainer = _panel(tools)
	tools_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	row.add_child(tools_panel)
	var tool_row: HBoxContainer = _tool_group(tools, "도구")
	for entry: Array in [["select", "pointer", "선택", "건물·영지민·성 고르기 (오른쪽 클릭: 언제나 선택으로)"],
			["demolish", "bulldozer", "철거", "건물 철거: 비용 50% 돌려받음"],
			["fell", "axe", "벌목", "벌목: 지도를 드래그하면 네모 안의 숲을 채집 영지민이 베어 냄 (숲 60분 → 나무 3, 땅에 쌓으면 창고로 나름). 주문된 칸만 다시 드래그 = 취소"],
			["mine", "pick", "채석", "채석: 지도를 드래그하면 네모 안의 바위를 채집 영지민이 깸 (바위 90분 → 돌 5 · 철 20%, 땅에 쌓으면 창고로 나름). 주문된 칸만 다시 드래그 = 취소"],
			["gather", "shovel", "채집", "채집 구역: 숲·바위·약초밭·버섯 동굴을 정하면 칸 없는 채집 영지민이 매일 캐 옴"]]:
		var id: String = entry[0]
		var button := _tool_button(tool_row, entry[1], entry[2], entry[3])
		button.toggle_mode = true
		button.pressed.connect(func() -> void: scene._pick_tool(id))
		_tool_buttons[id] = button
	tools.add_child(VSeparator.new())
	var build_row: HBoxContainer = _tool_group(tools, "건물")
	for g: Dictionary in GROUPS:
		var id: String = g.id
		var button := _tool_button(build_row, g.icon, g.label, "")
		if g.has("color") and PixelArt.icon(PIXEL_ICONS.get(g.icon, "")) == null:  # 도트 피 아이콘은 이미 빨강
			button.add_theme_color_override("icon_normal_color", g.color)
		button.pressed.connect(func() -> void: toggle_popup("group:" + id, button, true, _group_popup.bind(id)))
		_group_buttons[id] = button
	tools.add_child(VSeparator.new())
	var manage_row: HBoxContainer = _tool_group(tools, "관리")
	var residents := _tool_button(manage_row, "users", "영지민", "영지민 목록 (정렬·거르기)")
	residents.pressed.connect(func() -> void: scene._open_residents(""))
	var companions := _tool_button(manage_row, "sword", "동료", "동료 · 장비")
	companions.pressed.connect(func() -> void: scene._open_view("companions"))
	var dispatch := _tool_button(manage_row, "route", "파견", "낮 파견 (아직 없음 — 연결 단계)")
	dispatch.disabled = true
	var directive := _tool_button(manage_row, "clipboard-list", "지침", "집사 지침: 낮 사건을 세바스가 이 경향대로 처리")
	directive.pressed.connect(func() -> void: toggle_popup("directive", directive, true, _directive_popup))
	_tool_buttons["directive"] = directive
	var menu := _tool_button(manage_row, "menu-2", "메뉴", "설정 · 저장 · 나가기")
	menu.pressed.connect(func() -> void: toggle_popup("menu", menu, true, _menu_popup))
	popup = PanelContainer.new()
	popup.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	popup.visible = false
	popup.z_index = 10
	scene._ui_root.add_child(popup)  # 지도 위 UI 층 (C-006)
	return tools


# ── 채우기 ────────────────────────────────────────────

func refresh() -> void:
	_refresh_people()
	_refresh_resources()
	_refresh_time()
	_refresh_tools()
	var log_open: bool = scene._pref("log_open", true)
	_log_toggle.text = "%s 사건 기록 (%d)" % ["▾" if log_open else "▸", scene._events.size()]
	_log_button.visible = log_open
	_log_button.text = "\n".join(scene._events.slice(maxi(scene._events.size() - 5, 0))) if not scene._events.is_empty() else "(아직 없음)"
	_refresh_status()
	_refresh_states()
	if popup.visible and popup_key != "":  # 떠 있는 창의 숫자도 새로
		_fill_popup()


## ① 영지민 패널 3줄 + 경고
func _refresh_people() -> void:
	var book: ResidentBook = _t.book
	_people_rows[0].text = "행복 %d · 공포 %d │ 영지민 %d%s · 구울 %d" % [_t.happiness, _t.fear, book.population(),
		" (아이 %d)" % book.children.size() if not book.children.is_empty() else "", book.ghouls.size()]
	_people_rows[0].tooltip_text = "영지민 기분 평균 · 공포 평균 (포로는 지하 감옥)\n%s\n누르면 영지민 목록" % _mood_top3()
	var homeless: int = book.homeless().size()
	var room: int = _t.housing()
	var hearts: int = 0
	for b in _t.buildings:
		if _t.is_home(b):
			hearts += book.pairs_in(b)
	_people_rows[1].text = "정원 %d · 빈자리 %d · 집없음 %d%s" % [room, maxi(room - (_t.residents - homeless), 0), homeless, " · ♥%d" % hearts if hearts > 0 else ""]
	_people_rows[1].add_theme_color_override("font_color", Color(1.0, 0.4, 0.4) if homeless > 0 else Color.WHITE)
	_people_rows[1].tooltip_text = "정원 = 집마다 어른 자리의 합 (움막 2 · 오두막 2 · 공동 숙소 8 · 큰 집 4)\n집이 없으면 성문 앞에서 노숙 (잠 회복 −%d/시간 · 기분 %d)\n누르면 집 없는 영지민만" % [
		_t.rules.sleep_rough, _t.rules.mood_values.slept_rough]
	# 일 4종 + 쉬는 중 = 영지민 수 (residents.md 7-1, C-020). 구울은 따로
	var count: Dictionary = {"build": 0, "gather": 0, "food": 0, "owner": 0, "idle": 0}
	var eating: int = 0
	for p in book.people:
		if _t.logistics.eating(int(p.id)):  # 밥 먹으러 간 사람은 칸에 안 셈 (C-024 정한 것 ①)
			eating += 1
			continue
		count[p.job] = int(count.get(p.job, 0)) + 1
	var ghouls: int = book.working_ghouls()
	_people_rows[2].text = "건축 %d · 채집 %d · 식량 %d · 주인 %d · 쉬는 중 %d%s%s" % [
		count.build, count.gather, count.food, count.owner, count.idle, " · 밥 %d" % eating if eating > 0 else "", " · 구울 %d" % ghouls if ghouls > 0 else ""]
	_people_rows[2].tooltip_text = "영지민 한 명 = 일 하나 (면접 · 상태창 · 건물 칸 「+」에서 정함, 자동 배정 없음)\n건축: 짓기 · 재료 나르기 (낮에 짓는 사람 %d명)\n채집: 벌목장 · 채석장 칸, 칸이 없으면 벌목 · 채석 · 채집 구역\n식량: 사냥막 · 농장 … 칸 · 주인: 급식소 · 징세소 … (주인이 없으면 멈춤)\n쉬는 중: 일 없음 · 칸 없음 · 지침 · 빈혈\n밤 근무 %d명\n누르면 일별로 늘어선 영지민 목록" % [_t.builders(),
		book.people.filter(func(p: Dictionary) -> bool: return String(p.get("shift", "day")) in ["night", "both"]).size()]
	var w: Dictionary = _t.resident_warnings()
	var parts: PackedStringArray = []
	for key: String in ["hungry", "anemia", "tired"]:
		if int(w[key]) > 0:
			parts.append("%s %d" % [{"hungry": "굶주림", "anemia": "빈혈", "tired": "지침"}[key], w[key]])
	_warn.text = ("⚠ " + " · ".join(parts)) if not parts.is_empty() else ""
	_warn.visible = not parts.is_empty()


## 영지민 기분 이유를 모두 더해 크기 순 3개
func _mood_top3() -> String:
	var totals: Dictionary = {}
	for p in _t.book.people:
		for r in _t.book.mood_reasons(p):
			totals[r.text] = int(totals.get(r.text, 0)) + int(r.value)
	var keys: Array = totals.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return absi(totals[a]) > absi(totals[b]))
	var lines: PackedStringArray = []
	for key: String in keys.slice(0, 3):
		lines.append("  %s %+d (모두 더함)" % [key, totals[key]])
	return "기분 이유 상위 3\n" + ("\n".join(lines) if not lines.is_empty() else "  특별한 일 없음")


## ② 자원 바
func _refresh_resources() -> void:
	var cap: int = _t.blood_cap()
	var blood: Dictionary = _cells.blood
	blood.value.text = "%d/%d" % [_t.blood, cap]
	(blood.sub as ProgressBar).max_value = cap
	(blood.sub as ProgressBar).value = _t.blood
	blood.panel.tooltip_text = "피 %d / %d (상한)%s%s" % [_t.blood, cap, _change_line("blood"), "\n영주 집의 피가 넘칩니다! (상한의 90%% 넘음 · 승급하면 상한이 오름)" if _t.blood >= cap * 0.9 else ""]
	_cells.gold.value.text = str(_t.gold)
	_cells.gold.panel.tooltip_text = "금화 %d%s" % [_t.gold, _change_line("gold")]
	for res: String in MATERIALS:
		var cell: Dictionary = _cells[res]
		var full: bool = _t.amount_of(res) >= _t.logistics.capacity(res)
		cell.value.text = str(_t.amount_of(res))
		cell.value.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4) if full else Color.WHITE)
		cell.panel.tooltip_text = "%s%s\n%s%s\n누르면 건설 재료 펼치기" % [TerritoryLogic.RESOURCE_NAMES[res], _change_line(res), _storage_line(res).strip_edges(),
			"\n보관 칸이 꽉 찼어요 → 창고를 더 지으세요" if full else ""]
	var need: int = _t.food_need()
	_cells.food.value.text = str(_t.food)
	_cells.food.value.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3) if _t.food_short() else Color.WHITE)
	_cells.food.panel.tooltip_text = "음식 %d인분 · 하루 약 −%d인분%s (식당 · 창고, C-024)\n%s\n재료: %s\n배고프면(포만감 %d↓) 알아서 먹으러 감" % [
		_t.food, need, _change_line("food"), _t.kitchen.dishes_text(), _t.kitchen.ingredients_text(), _t.rules.eat_below]
	for i in 2:
		var cell: Dictionary = _cells["pin%d" % i]
		var id: String = _t.pinned[i]
		cell.icon.texture = _res_icon("pin%d" % i)
		_fit_filter(cell.icon)
		cell.value.text = str(_t.items.get(id, 0)) if id != "" else ""
		cell.panel.tooltip_text = "고정 칸 %d: %s %d%s\n누르면 바꾸기" % [i + 1, TerritoryLogic.resource_name(id), _t.items.get(id, 0), _change_line(id)] if id != "" else "고정 칸 %d: 비었음 (누르면 재료 아이템 고르기)" % (i + 1)


## "나무 40/40 · 땅 5 · 운반 2" (C-009 자원 바 툴팁)
func _storage_line(res: String) -> String:
	var lg: Logistics = _t.logistics
	var parts: PackedStringArray = ["%s %d/%d" % [TerritoryLogic.resource_name(res), _t.amount_of(res), lg.capacity(res)]]
	if lg.piled(res) > 0:
		parts.append("땅 %d" % lg.piled(res))
	if lg.carried(res) > 0:
		parts.append("운반 %d" % lg.carried(res))
	return "  " + " · ".join(parts)


## 보관 건물에 짐이 들어올 때 자원 칸 위로 "+2 나무"가 떠오름 (C-009). 같은 자원은 0.4초 안이면 합침
func show_gains(list: Array[Dictionary]) -> void:
	var sums: Dictionary = {}
	for d in list:
		sums[d.res] = int(sums.get(d.res, 0)) + int(d.n)
	for res: String in sums:
		var cell_key: String = res if res == "food" or res in MATERIALS else ""
		if cell_key == "":
			continue
		var panel: Control = _cells[cell_key].panel
		var label := Label.new()
		label.text = "+%d %s" % [sums[res], TerritoryLogic.resource_name(res)]
		label.add_theme_color_override("font_color", UP_COLOR)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_font_size_override("font_size", 13)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.top_level = true
		scene.add_child(label)
		label.global_position = panel.global_position + Vector2(panel.size.x * 0.5 - 20 + randf_range(-12, 12), panel.size.y)
		var tween: Tween = label.create_tween()
		tween.set_parallel(true)
		tween.tween_property(label, "global_position:y", label.global_position.y + 18.0, 1.2)
		tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.4)
		tween.chain().tween_callback(label.queue_free)


func _trend(label: Label, change: int) -> void:
	label.text = "▲" if change > 0 else ("▼" if change < 0 else "")
	label.add_theme_color_override("font_color", UP_COLOR if change > 0 else DOWN_COLOR)
	label.tooltip_text = "어제 이맘때보다 %+d" % change


## 툴팁 둘째 줄: 어제 낮 들고 난 것 · 어제 이맘때보다
func _change_line(key: String) -> String:
	return "\n%s · 어제 이맘때보다 %+d" % [_delta_text(key), _t.change_since_yesterday(key)]


func _delta_text(key: String) -> String:
	var d: int = int(_t.day_delta.get(key, 0))
	return "어제 낮 %+d" % d if d != 0 else "어제 낮 ±0"


## ③ 날짜·시간 (시계는 매 프레임 tick에서)
func _refresh_time() -> void:
	_day_label.text = "%s%d일 · %d단계 " % [_t.secret.estate_name + " · " if _t.secret.estate_name != "" else "", _t.day, _t.stage]
	var full: bool = _t.is_full_moon()
	_moon.modulate = Color(1.0, 0.85, 0.35) if full else Color(0.6, 0.65, 0.8)
	_moon.tooltip_text = "오늘은 보름" if full else "달: 보름까지 %d일" % (_t.rules.full_moon_every - _t.day % _t.rules.full_moon_every)
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == scene._speed)
	var events: Array[Dictionary] = _t.upcoming_events()
	var first: Dictionary = events[0]
	_countdown.text = "%s %s" % [first.text.get_slice(" ", 0), "오늘" if first.days == 0 else "까지 %d일" % first.days]
	if _t.first_days and _t.day <= _t.rules.inspection_day:  # C-030 · C-031 ③: 1~3일은 와인 시계, 4~7일은 감찰 D-n
		_countdown.text = "와인 %d병 · %s" % [_t.blood, "오늘 저녁 바닥" if _t.day == _t.rules.inspection_day else "3일 저녁 바닥"]  # C-032: 피 = 와인
	elif _t.audit.days_left() >= 0:
		_countdown.text = "감찰 %s" % ("오늘 18:00" if _t.audit.days_left() == 0 else "D-%d" % _t.audit.days_left())
	_countdown.tooltip_text = "다음 큰 일 (누르면 달력)\n" + "\n".join(events.map(func(e: Dictionary) -> String: return "  %s: %s" % [e.text, "오늘" if e.days == 0 else "%d일 뒤" % e.days]))
	skip_button.visible = scene.can_skip() or scene._skipping
	skip_button.text = "▶▶▶ 넘기는 중" if scene._skipping else "▶▶▶"
	var mana: Button = _overlay_buttons.mana
	mana.disabled = _t.stage < 2
	for id: String in _overlay_buttons:
		(_overlay_buttons[id] as Button).set_pressed_no_signal(scene._overlays.get(id, false))


## ⑥ 도구 바: 지금 도구 표시, 잠긴 묶음 흐리게
func _refresh_tools() -> void:
	var mode_tool: String = ["select", "build", "fell" if scene._clear_kind == "F" else "mine", "gather", "demolish", "road"][scene._mode]
	for id: String in ["select", "demolish", "fell", "mine", "gather", "road"]:
		var button: Button = _tool_buttons[id]
		button.set_pressed_no_signal(id == mode_tool)
		button.disabled = scene._day_done and id != "select"
	var all: Array[BuildingData] = _all_buildings()
	for g: Dictionary in GROUPS:
		var button: Button = _group_buttons[g.id]
		var names: PackedStringArray = []
		var open: bool = false
		if g.id == "ruin":
			for r in _ruins_left():
				names.append(r.name)
			open = not names.is_empty()
		else:
			for data in all:
				if data.category == g.id:
					names.append(data.display_name + ("" if data.unlock_stage <= _t.stage else " (%d단계)" % data.unlock_stage))
					open = open or data.unlock_stage <= _t.stage
		button.tooltip_text = "%s: %s" % [g.label, ", ".join(names) if not names.is_empty() else "없음"]
		button.modulate = Color.WHITE if open else Color(1, 1, 1, 0.4)
		button.disabled = scene._day_done
		button.set_pressed_no_signal(popup_key == "group:" + g.id)
	(_tool_buttons.directive as Button).text = "지침" if _t.directive != "" else "지침!"


## 매 프레임: 시계 + 피가 넘칠 때 깜빡임
func tick(delta: float) -> void:
	var minute: int = int(scene._minute)
	# 사냥 나가는 날은 18:00 (영주의 낮 끝), 첫 사냥 전 날은 근무가 끝나 잠드는 시각 (C-039)
	var end: int = int(scene.bed_minute()) if scene._run.manual_bedtime() else DAY_END
	var left: int = maxi(end - minute, 0)
	_dial.minute = scene._minute
	_dial.work_end = scene.bed_minute()
	_dial.late = left <= 120 and not scene._day_done
	_dial.queue_redraw()
	_dial.tooltip_text = "%02d:%02d · %s까지 %d:%02d
근무 06:00 ~ %02d:00 (%d시간)" % [minute / 60 % 24, minute % 60, "근무 끝" if end != DAY_END else "해 질 녘", left / 60, left % 60,
		(6 + _t.work_hours) % 24, _t.work_hours]
	_hours_label.text = "%d h" % _t.work_hours
	_hours_less.disabled = scene._day_done or not _t.can_work_hours(_t.work_hours - 1)
	_hours_more.disabled = scene._day_done or not _t.can_work_hours(_t.work_hours + 1)
	var blood: Control = _cells.blood.panel
	if _t.blood >= _t.blood_cap() * 0.9:
		_blink += delta
		blood.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.45, 0.45), 0.5 + 0.5 * sin(_blink * 5.0))
	else:
		blood.modulate = Color.WHITE


# ── 작은 창 (묶음 목록 · 자원 펼치기 · 성 메뉴 · 지침 · 메뉴 · 기록 · 달력) ──

## 같은 열쇠면 닫고, 아니면 이 버튼 옆에 연다 (above: 버튼 위로 · 아니면 아래로)
func toggle_popup(key: String, anchor: Control, above: bool, fill: Callable) -> void:
	if popup.visible and popup_key == key:
		close_popup()
		return
	popup_key = key
	_popup_anchor = anchor
	_popup_above = above
	popup.set_meta("fill", fill)
	_fill_popup()
	popup.visible = true
	_place_popup.call_deferred()
	_refresh_tools()


func close_popup() -> void:
	popup.visible = false
	popup_key = ""
	_refresh_tools()


func _fill_popup() -> void:
	for child in popup.get_children():
		popup.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	popup.add_child(box)
	(popup.get_meta("fill") as Callable).call(box)
	popup.reset_size()


func _place_popup() -> void:
	if not popup.visible or _popup_anchor == null:
		return
	popup.reset_size()
	var view: Vector2 = scene.get_viewport_rect().size
	var size: Vector2 = popup.get_combined_minimum_size()
	var pos: Vector2 = _popup_anchor.global_position
	pos.y = pos.y - size.y - 4 if _popup_above else pos.y + _popup_anchor.size.y + 4
	pos.x = clampf(pos.x, 4, view.x - size.x - 4)
	pos.y = clampf(pos.y, 4, view.y - size.y - 4)
	popup.position = pos


func _popup_title(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	box.add_child(label)


func _popup_line(box: VBoxContainer, text: String, color: Color = Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)


func _popup_button(box: VBoxContainer, text: String, on_press: Callable, disabled: bool = false, tip: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 12)
	button.disabled = disabled
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	box.add_child(button)
	return button


## 건물 묶음 목록: 누르면 짓기 모드
## 아직 없는 기능 자리 (흐린 버튼)
func _popup_off(box: VBoxContainer, text: String, tip: String = "") -> void:
	_popup_button(box, text, _noop, true, tip)


func _noop() -> void:
	pass


func _group_popup(box: VBoxContainer, group: String) -> void:
	var g: Dictionary = GROUPS.filter(func(e: Dictionary) -> bool: return e.id == group)[0]
	_popup_title(box, g.label)
	if group == "ruin":
		var ruins: Array[Dictionary] = _ruins_left()
		if ruins.is_empty():
			_popup_line(box, "남은 폐허가 없어요.", DIM)
		for r in ruins:
			var ruin_id: String = r.id
			var pick := func() -> void:
				close_popup()
				scene._select_ruin(ruin_id)
			_popup_button(box, "%s (잔해 뒤지기)" % r.name,
				pick, scene._day_done, "누르면 지도에서 이 폐허를 고름 (잔해 뒤지기 → 치워짐)")
		return
	for data in _all_buildings():
		if data.category != group:
			continue
		var lock: String = _t.build_lock(data.id)
		var locked: bool = data.unlock_stage > _t.stage or lock != ""
		var id: String = data.id
		var pick := func() -> void:
			close_popup()
			scene._start_build(id)
		var time: String = "%d초 · 건축 1명" % data.build_seconds
		var button := _popup_button(box, "%s  %d×%d · %s · %s%s" % [data.display_name, data.size.x, data.size.y,
			TerritoryLogic.cost_text(data.cost()), time, "  (영지 %d단계)" % data.unlock_stage if data.unlock_stage > _t.stage else ("  (%s)" % lock if lock != "" else "")],
			pick, locked or scene._day_done)
		scene.tip_on(button, "build:" + id, BuildingTip.for_build.bind(_t, data))  # 0.4초 뒤 건물 툴팁 (C-011)
		if locked:
			button.icon = icon("lock")
			button.add_theme_constant_override("icon_max_width", 14)
	if box.get_child_count() == 1:
		_popup_line(box, "아직 지을 수 있는 건물이 없어요.", DIM)


## 자원 칸 ▲ 펼치기 (screens.md ⑧-1 ②)
func _resource_popup(box: VBoxContainer, key: String) -> void:
	match key:
		"blood":
			var kin: int = scene._run.kin.size()
			_popup_title(box, "피 %d / %d" % [_t.blood, _t.blood_cap()])
			_popup_line(box, "상한: 영주 집 %d레벨 × %d (승급하면 늘어남)" % [maxi(_t.stage, 1), _t.rules.blood_cap_per_level])
			_popup_line(box, _delta_text("blood") + " (헌혈·버섯·잔해)  ·  어제보다 %+d" % _t.change_since_yesterday("blood"))
			_popup_line(box, "해 질 녘 식사: 영주 피 %d" % _t.castle.meal_cost(kin))
			_popup_line(box, "헌혈: 병원에서 하루 %d자리 (정책: 병원을 눌러 바꿈, 2단계부터)" % _t.rules.donation_slots)
			if _t.blood >= _t.blood_cap() * 0.9:
				_popup_line(box, "영주 집 피 보관이 거의 찼습니다 — 승급하면 늘어요.", DOWN_COLOR)
		"gold":
			_popup_title(box, "금화 %d" % _t.gold)
			_popup_line(box, _delta_text("gold") + "  ·  어제보다 %+d" % _t.change_since_yesterday("gold"))
			_popup_line(box, "징세소 %d곳: 영지민 1명당 1 × (1 + 공포%%)" % _t.count_built("tax_office"))
		"material":
			_popup_title(box, "건설 재료")
			for res: String in MATERIALS:
				_popup_line(box, "%s %d  ·  %s  ·  어제보다 %+d" % [TerritoryLogic.RESOURCE_NAMES[res], _t.amount_of(res), _delta_text(res), _t.change_since_yesterday(res)])
				_popup_line(box, _storage_line(res), DOWN_COLOR if _t.amount_of(res) >= _t.logistics.capacity(res) else DIM)
			_popup_line(box, "보관: 창고 (나무 · 돌 · 판자 · 벽돌 · 철). 꽉 차면 땅에 쌓임", DIM)
			var lumber: int = _t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "lumber_yard" and b.days_left == 0 and not _t.book.seated(b.uid).is_empty()).size()
			_popup_line(box, "벌목장 %d곳 (영지민이 일하는 곳 %d, 나무 → 판자) · 채석장 %d곳 (돌 → 벽돌)" % [_t.count_built("lumber_yard"), lumber, _t.count_built("quarry")])
			var zones: Dictionary = {"F": 0, "R": 0}
			for z: String in _t.gather_zones:
				var g: String = _t.ground(Vector2i(int(z.get_slice(",", 0)), int(z.get_slice(",", 1))))
				zones[g] = int(zones.get(g, 0)) + 1
			_popup_line(box, "채집 구역: 숲 %d · 바위 %d (지도에서 캐는 채집 영지민 %d명)" % [zones.F, zones.R, _t.gatherers()])
		"food":
			var need: int = _t.food_need()
			_popup_title(box, "음식 %d인분" % _t.food)
			_popup_line(box, "음식: " + _t.kitchen.dishes_text(), Color.WHITE)
			_popup_line(box, "재료: " + _t.kitchen.ingredients_text() + "  (식재창고에선 안 상함 · 창고 · 땅에선 생선 · 고기 1일 · 과일 3일)", DIM)
			_popup_line(box, "배고프면 (포만감 %d↓) 음식 → 과일 → 날것 순서로 먹음. 날생선 · 날고기는 배탈 30%% — 하루 약 %d인분" % [_t.rules.eat_below, need])
			if not _t.canteen_serving():
				_popup_line(box, "식당이 없거나 요리사가 없어 조리를 안 함 — 빵이 떨어지면 날것을 먹어요", DOWN_COLOR)
			_popup_line(box, "버팀: %s" % ("%d일" % (_t.food / need) if need > 0 else "먹는 사람 없음"), DOWN_COLOR if _t.food < need else Color.WHITE)
			_popup_line(box, _delta_text("food") + "  ·  어제보다 %+d" % _t.change_since_yesterday("food"))
			_popup_line(box, "사냥막 %d곳 · 농장 %d곳" % [_t.count_built("hunting_lodge"), _t.count_built("farm")])
		_:
			var slot: int = int(key.right(1))
			_popup_title(box, "고정 칸 %d: 재료 아이템 고르기" % (slot + 1))
			var ids: Array = _t.items.keys()
			if ids.is_empty():
				_popup_line(box, "가진 재료 아이템이 없어요 (밤에 가죽·약초 …를 모아 와요).", DIM)
			for id: String in ids:
				_popup_button(box, "%s %d" % [TerritoryLogic.resource_name(id), _t.items[id]], func() -> void:
					_t.pinned[slot] = id
					close_popup()
					scene._refresh())
			if _t.pinned[slot] != "":
				_popup_button(box, "비우기", func() -> void:
					_t.pinned[slot] = ""
					close_popup()
					scene._refresh())


## ⑤ 성 메뉴
func _castle_popup(box: VBoxContainer) -> void:
	var castle: CastleLogic = _t.castle
	_popup_title(box, "영주 집")
	_popup_button(box, "영주 집 정보 · 식사", func() -> void:
		close_popup()
		scene._select_castle())
	var lock: String = _t.feature_lock()  # 처음 3일 (C-020): 세바스 "감찰관이 다녀간 뒤에."
	_popup_button(box, "지하 감옥 (포로 %d/%d)%s" % [castle.prisoners.size(), castle.prison_cells(), " — 봉인된 문 (%s)" % lock if lock != "" else ""], func() -> void:
		close_popup()
		scene._open_view("prison"), lock != "")
	# C-022: 피의 서약 버튼 없앰 (구울 · 혈족 없음)
	var market := func() -> void:
		close_popup()
		scene._open_view("market")
	_popup_button(box, "장터" + ("" if castle.is_market_day() else " (장날에만)"), market, not castle.is_market_day() or lock != "")
	_popup_off(box, "라이벌 정보판 (아직 없음)")
	_popup_off(box, "카드 보관함 (아직 없음)")
	_popup_off(box, "승급 의식 (아직 없음)", "%s — 지금 영지민 %d · 피 %d" % [_t.stage_up_text(), _t.residents, _t.blood])
	_popup_off(box, "저장 (지금은 해 질 녘 출발 때 자동 저장)")


## 집사 지침 (day-events.md 1장)
func _directive_popup(box: VBoxContainer) -> void:
	_popup_title(box, "집사 지침: %s" % TerritoryLogic.DIRECTIVES.get(_t.directive, "(안 고름)"))
	_popup_line(box, "낮 사건을 세바스가 이 경향대로 처리해요.", DIM)
	if _t.feature_lock() != "":
		_popup_line(box, "세바스: 감찰관이 다녀간 뒤에. 그때까지 사건은 주인님이 직접 고르시죠. (%s)" % _t.feature_lock(), DOWN_COLOR)
	for id: String in TerritoryLogic.DIRECTIVES:
		var choose := func() -> void:
			_t.set_directive(id)
			scene._log("집사 지침: " + TerritoryLogic.DIRECTIVES[id])
			close_popup()
			scene._refresh()
		var button := _popup_button(box, TerritoryLogic.DIRECTIVES[id], choose, scene._day_done or _t.feature_lock() != "")
		button.toggle_mode = true
		button.set_pressed_no_signal(_t.directive == id)


func _menu_popup(box: VBoxContainer) -> void:
	_popup_title(box, "메뉴")
	_popup_off(box, "저장 (해 질 녘 출발 때 자동 저장)")
	var guide := _popup_button(box, "세바스의 안내 고리: %s" % ("켬" if _t.guide_on else "끔"), func() -> void:
		scene._guide.set_on(not _t.guide_on)
		close_popup(), false, "다음에 누를 곳을 고리로 짚어 줌 (C-027)")
	guide.name = "GuideToggle"
	_popup_button(box, "서재 (영주의 일기 · 책장)", func() -> void:
		close_popup()
		scene._tabs.open("library"))
	_popup_button(box, "타이틀로 나가기 (저장 안 함)", func() -> void:
		scene._quit_to_menu())


## ④ 오늘 전체 기록
func _log_popup(box: VBoxContainer) -> void:
	_popup_title(box, "오늘의 기록 (%d일)" % _t.day)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, mini(18 * maxi(scene._events.size(), 1), 300))
	box.add_child(scroll)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	if scene._events.is_empty():
		var empty := Label.new()
		empty.text = "아직 아무 일도 없었어요."
		list.add_child(empty)
	for line: String in scene._events:
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 12)
		list.add_child(label)


func _calendar_popup(box: VBoxContainer) -> void:
	_popup_title(box, "달력 (%d일)" % _t.day)
	for e in _t.upcoming_events():
		_popup_line(box, "%s: %s" % [e.text, "오늘" if e.days == 0 else "%d일 (%d일 뒤)" % [_t.day + e.days, e.days]])
	_popup_line(box, "보복 공격 예고 · 의뢰 기한은 아직 없음 (라이벌·의뢰 구현 때)", DIM)


# ── 일자리 목록 (① 3줄째 펼침, C-006 3장) ────────────

## 「일 현황」 칸 (screens.md ⑧-1, C-020 9-2): 0이 아닌 줄만, 다 0이면 "모두 일하는 중 ✔". 누르면 그 사람들 · 그 건물로 (다시 누르면 다음)
func _refresh_status() -> void:
	for child in _status_box.get_children():
		_status_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = _t.work_status()
	if rows.is_empty():
		var done := Label.new()
		done.text = "모두 일하는 중 ✔"
		done.add_theme_font_size_override("font_size", 11)
		done.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		_status_box.add_child(done)
		return
	for w: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		var button := _flat_button(String(w.icon), 11)
		button.text = "%s %d" % [w.text, w.count]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if w.red else Color(1.0, 0.85, 0.55))
		button.tooltip_text = {"idle": "일이 없거나 앉을 칸이 없는 영지민 → 누르면 그 사람들 목록 (상태창에서 일 · 칸 고르기)",
			"no_owner": "주인이 없어 멈춘 건물 → 누르면 그 건물 (빈 칸 「+」)", "empty_gather": "채집 칸이 빈 벌목장 · 채석장 → 누르면 차례로",
			"empty_food": "식량 칸이 빈 사냥막 · 농장 … → 누르면 차례로", "waiting": "재료가 다 안 온 현장 (건축 영지민이 창고에서 날라 옴) → 누르면 차례로"}.get(w.id, "")
		button.pressed.connect(scene._on_warning.bind(w))
		line.add_child(button)
		if w.get("builder_plus", false):
			var plus := Button.new()
			plus.text = "건축 1명 더?"
			plus.focus_mode = Control.FOCUS_NONE
			plus.add_theme_font_size_override("font_size", 10)
			plus.tooltip_text = "쉬는 영지민 한 명을 건축으로"
			plus.pressed.connect(func() -> void:
				_t.book.add_builder()
				scene._refresh())
			line.add_child(plus)
		_status_box.add_child(line)


## ②-1 영지 상태 3칸 숫자 · 색 · 툴팁 (screens.md ⑧-1)
func _refresh_states() -> void:
	var book: ResidentBook = _t.book
	var values: Dictionary = {"suspicion": _t.suspicion, "fatigue": book.average_fatigue(), "satiety": book.average_satiety()}
	for key: String in _state_cells:
		var cell: Dictionary = _state_cells[key]
		if key == "suspicion":  # 공공연한 비밀이 되면 의심 칸은 사라짐 (residents.md 10장)
			cell.panel.visible = not _t.secret.open_secret
		var v: int = int(values[key])
		cell.value.text = str(v)
		var color: Color
		match key:
			"suspicion":
				color = GOOD if v < 30 else (WARN if v <= 50 else BAD)
			"fatigue":
				color = GOOD if v < 30 else (WARN if v < 50 else BAD)
			_:
				color = GOOD if v >= 50 else (WARN if v >= 30 else BAD)
		cell.value.add_theme_color_override("font_color", color)
		match key:
			"suspicion":
				cell.panel.tooltip_text = "의심 %d / 100 (영지 하나의 값)\n0~29 초록 · 30~50 노랑 · 51↑ 빨강 — 감찰 기준선 50\n오름: 성 가까이 집이 있는 영지민 +1/일 · 의심 사건 · 수상한 지원자\n내림: 하루 −5 · 우물 처음 지음 −5\n100이 되면 「공공연한 비밀」" % v
			"fatigue":
				cell.panel.tooltip_text = "영지민 피로도 평균 %d (아이 뺌)\n50↑ 효율 −20%% · 80↑ 일 안 함 · 22:00에 재우면 내려감\n%s\n누르면 피로 높은 순 영지민 목록" % [v, "\n".join(book.worst_three("fatigue"))]
			_:
				cell.panel.tooltip_text = "영지민 포만감 평균 %d (아이 포함)\n배고프면 (%d↓) 알아서 식당에서 먹음\n%s\n누르면 포만감 낮은 순 영지민 목록" % [v, _t.rules.eat_below, "\n".join(book.worst_three("satiety"))]


## ②-1 한 줄: "피로 12" (누르면 그 순서로 정렬된 영지민 목록, 의심은 툴팁만)
func _state_cell(parent: Container, key: String) -> void:
	var button: Button = _icon_cell(parent, PixelArt.icon(key))
	if key != "suspicion":
		button.pressed.connect(func() -> void: scene._open_residents(key))
	_state_cells[key] = {"panel": button, "value": button.get_meta("value"), "title": {"suspicion": "의심", "fatigue": "피로", "satiety": "포만"}[key]}


func _all_buildings() -> Array[BuildingData]:
	return TerritoryLogic.buildable_list(3)


func _ruins_left() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for r: Dictionary in _t.map.ruins:
		if r.building != "" and not _t.cleared_ruins.has(r.id):
			list.append(r)
	return list


func _panel(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.15, 0.95)
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(child)
	return panel


func _flat_button(icon_id: String, font_size: int) -> Button:
	var button := Button.new()
	button.flat = true
	button.icon = icon(icon_id)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width", 14)
	button.add_theme_font_size_override("font_size", font_size)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _icon_button(icon_id: String, tip: String) -> Button:
	var button := Button.new()
	button.icon = icon(icon_id)
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(26, 24)
	button.add_theme_constant_override("icon_max_width", 16)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE
	return button


## 도구 바 묶음: 위에 작은 이름, 아래 버튼 줄
func _tool_group(parent: Container, title: String) -> HBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 0)
	parent.add_child(group)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", DIM)
	group.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	group.add_child(row)
	return row


func _tool_button(parent: Container, icon_id: String, text: String, tip: String) -> Button:
	var button := Button.new()
	var pixel: Texture2D = PixelArt.icon(PIXEL_ICONS.get(icon_id, ""))  # 도트 아이콘 (R-11), 없으면 Tabler
	button.icon = pixel if pixel != null else icon(icon_id)
	button.text = text
	button.tooltip_text = tip
	button.custom_minimum_size = TOOL_SIZE
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width", 20)
	button.add_theme_font_size_override("font_size", 11)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button


## 자원 칸 하나 (2026-12-08): 아이콘 + 숫자만. 이름 · 어제와 비교 · 상한은 툴팁, 누르면 펼치기 (재료 5개는 같은 펼치기)
func _res_cell(parent: Container, key: String) -> void:
	var popup_key: String = "material" if key in MATERIALS else key
	var button: Button = _icon_cell(parent, _res_icon(key))
	button.pressed.connect(func() -> void: toggle_popup("res:" + popup_key, button, false, _resource_popup.bind(popup_key)))
	var sub: ProgressBar = null
	if key == "blood":  # 피 상한 막대: 숫자 아래 얇게
		sub = ProgressBar.new()
		sub.show_percentage = false
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.75, 0.15, 0.2)
		sub.add_theme_stylebox_override("fill", fill)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(1, 1, 1, 0.12)
		sub.add_theme_stylebox_override("background", back)
		sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		sub.offset_top = -3
		sub.offset_left = 4
		sub.offset_right = -4
		button.add_child(sub)
	_cells[key] = {"value": button.get_meta("value"), "icon": button.get_meta("icon"), "sub": sub, "panel": button}


## 아이콘 + 숫자 버튼 하나 (자원 · 고정 칸 · 의심/피로/포만 공용). 글자 칸은 meta "value", 그림은 meta "icon"
func _icon_cell(parent: Container, tex: Texture2D) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(button)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(4, 0)
	button.add_child(row)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(20, 20)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit_filter(pic)
	row.add_child(pic)
	var value := Label.new()
	value.add_theme_font_size_override("font_size", 13)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	var fit := func() -> void:
		var need: Vector2 = row.get_combined_minimum_size()
		button.custom_minimum_size = Vector2(need.x + 8, maxf(need.y, 24) + 2)
		row.size = need
		row.position = Vector2(4, (button.custom_minimum_size.y - need.y) / 2.0)
	row.minimum_size_changed.connect(fit)
	fit.call()
	button.set_meta("value", value)
	button.set_meta("icon", pic)
	return button


## 도트 그림은 또렷하게 (Nearest), Tabler SVG는 부드럽게
static func _fit_filter(pic: TextureRect) -> void:
	var svg: bool = pic.texture != null and pic.texture.resource_path.ends_with(".svg")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if svg else CanvasItem.TEXTURE_FILTER_NEAREST


## 자원 아이콘: 도트 (assets/pixel/icons/<id>.png), 고정 칸이 비었거나 그림이 없는 재료 아이템이면 핀
func _res_icon(key: String) -> Texture2D:
	var id: String = key
	if key.begins_with("pin"):
		id = _t.pinned[int(key.right(1))] if _t != null else ""
	var tex: Texture2D = PixelArt.icon(id) if id != "" else null
	return tex if tex != null else icon("pin")




## 시간 칸 색 (C-039): 게임 HUD처럼 어두운 자줏빛 바탕 + 금테, 크림색 글 · 화살표
const CLOCK_BG := Color(0.17, 0.09, 0.15, 0.98)
const CLOCK_GOLD := Color(0.85, 0.68, 0.32)
const CLOCK_CREAM := Color(0.92, 0.84, 0.68)
const CLOCK_ON := Color(1.0, 0.8, 0.35)


## 속도 줄 · 근무 줄 · 24시간 시계 (C-039, screens.md ⑧ ③)
func _build_clock(parent: Container) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 3)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(left)
	# 속도: ‖ · > · >> · >>>
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 2)
	left.add_child(_clock_strip(speeds))
	var group := ButtonGroup.new()
	for speed in 4:
		var button := SpeedButton.new()
		button.kind = speed
		button.name = ["SpeedPause", "SpeedPlay", "SpeedFast", "SpeedFaster"][speed]
		button.tooltip_text = ["일시정지 (Space)", "1배 (F: 1배 → 2배 → 3배)", "2배 (F)", "3배 (F)"][speed]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(30, 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.pressed.connect(func() -> void: scene._set_speed(speed))
		speeds.add_child(button)
		_speed_buttons.append(button)
	# 근무 시간: − + 「16 h」
	var hours := HBoxContainer.new()
	hours.add_theme_constant_override("separation", 4)
	left.add_child(_clock_strip(hours))
	var tip: String = "근무 시간 (2~20시간): 영지민은 06:00부터 이만큼 일하고 알아서 잠\n줄이면 오래 자서 피로가 더 풀림 · 늘리면 더 일함 (오늘부터 바로, 지금 시각보다 짧게는 못 줄임)"
	_hours_less = _clock_square("−", "WorkHoursLess", tip)
	_hours_less.pressed.connect(func() -> void: scene.change_work_hours(-1))
	hours.add_child(_hours_less)
	_hours_more = _clock_square("+", "WorkHoursMore", tip)
	_hours_more.pressed.connect(func() -> void: scene.change_work_hours(1))
	hours.add_child(_hours_more)
	_hours_label = Label.new()
	_hours_label.name = "WorkHoursLabel"
	_hours_label.tooltip_text = tip
	_hours_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_hours_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hours_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hours_label.add_theme_font_size_override("font_size", 13)
	_hours_label.add_theme_color_override("font_color", CLOCK_CREAM)
	hours.add_child(_hours_label)
	_dial = DayDial.new()
	_dial.name = "DayDial"
	_dial.custom_minimum_size = Vector2(60, 60)
	_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_dial)


## 둥근 모서리 · 금테 띠
func _clock_strip(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CLOCK_BG
	style.border_color = CLOCK_GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(child)
	return panel


## 작은 네모 버튼 (− +)
func _clock_square(text: String, node_name: String, tip: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(22, 20)
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal": Color(0.42, 0.3, 0.26), "hover": Color(0.55, 0.4, 0.32), "pressed": Color(0.3, 0.2, 0.18), "disabled": Color(0.25, 0.2, 0.2)}[state]
		style.border_color = CLOCK_GOLD if state != "disabled" else Color(0.45, 0.38, 0.3)
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", CLOCK_CREAM)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45))
	return button


## 속도 버튼: ‖ (일시정지) · > · >> · >>> 을 직접 그림. 고른 것은 금빛 + 바탕
class SpeedButton extends Button:
	var kind: int = 0

	func _draw() -> void:
		var on: bool = button_pressed
		if on:
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0.42, 0.14, 0.24)
			bg.set_corner_radius_all(4)
			draw_style_box(bg, Rect2(Vector2(1, 1), size - Vector2(2, 2)))
		var color: Color = TerritoryHud.CLOCK_ON if on else (Color(1, 0.95, 0.85) if is_hovered() else TerritoryHud.CLOCK_CREAM)
		var c: Vector2 = size / 2.0
		var h: float = minf(size.y * 0.32, 7.0)
		if kind == 0:
			for dx: float in [-2.5, 2.5]:
				draw_line(c + Vector2(dx, -h), c + Vector2(dx, h), color, 2.5)
			return
		var gap: float = 5.0
		var start: float = c.x - (kind - 1) * gap / 2.0
		for i in kind:
			var x: float = start + i * gap
			draw_polyline(PackedVector2Array([Vector2(x - 2.5, c.y - h), Vector2(x + 2.5, c.y), Vector2(x - 2.5, c.y + h)]), color, 2.0)


## 24시간 시계 (C-039): 정오가 위 · 자정이 아래. 둘레 띠 = 근무 시간 (06:00 ~ 근무 끝, 금빛) · 잠 (푸른빛), 바늘 = 지금.
## 가운데 아래 지금 시각. 근무 끝 2시간 전부터 바늘이 붉어짐
class DayDial extends Control:
	var minute: float = 360.0
	var work_end: float = 1320.0
	var late: bool = false

	## 시각(0~1440분) → 각도 (정오 = 위)
	static func angle_of(m: float) -> float:
		return (m - 720.0) / 1440.0 * TAU - PI / 2.0

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 1.0
		draw_circle(c, r, TerritoryHud.CLOCK_GOLD)
		draw_circle(c, r - 2.0, Color(0.1, 0.06, 0.1))
		# 위 반쪽 낮빛 · 아래 반쪽 밤빛
		draw_circle(c, r - 7.0, Color(0.16, 0.12, 0.2))
		draw_arc(c, (r - 7.0) / 2.0, PI, TAU, 16, Color(0.3, 0.22, 0.22, 0.6), r - 7.0)
		# 둘레 띠: 잠 (전체) 위에 근무 (06:00 ~ 끝)
		var band: float = r - 4.5
		draw_arc(c, band, 0.0, TAU, 48, Color(0.28, 0.3, 0.55), 3.0)
		var end_m: float = clampf(work_end, 360.0, 360.0 + 1440.0)
		draw_arc(c, band, angle_of(360.0), angle_of(end_m), 48, Color(0.95, 0.68, 0.3), 3.0)
		# 눈금: 3시간마다 (00 · 06 · 12 · 18은 길게)
		for k in 8:
			var a: float = angle_of(k * 180.0)
			var dir := Vector2(cos(a), sin(a))
			var long: bool = k % 2 == 0
			draw_line(c + dir * (r - 7.0 - (4.0 if long else 2.0)), c + dir * (r - 7.0), Color(0.92, 0.84, 0.68, 0.8 if long else 0.45), 1.0)
		# 해 (정오) · 달 (자정)
		draw_circle(c + Vector2(0, -(r - 13.0)), 2.5, Color(1.0, 0.85, 0.4))
		draw_circle(c + Vector2(0, r - 13.0), 2.5, Color(0.8, 0.85, 1.0))
		draw_circle(c + Vector2(1.2, r - 13.8), 2.0, Color(0.16, 0.12, 0.2))
		# 바늘
		var hand: float = angle_of(fmod(minute, 1440.0))
		var color: Color = Color(1.0, 0.45, 0.35) if late else TerritoryHud.CLOCK_ON
		draw_line(c, c + Vector2(cos(hand), sin(hand)) * (r - 6.0), color, 2.5)
		draw_circle(c, 3.0, TerritoryHud.CLOCK_GOLD)
		# 지금 시각
		var font: Font = ThemeDB.fallback_font
		var text: String = "%02d:%02d" % [int(minute) / 60 % 24, int(minute) % 60]
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, c + Vector2(-w / 2.0, r * 0.62), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TerritoryHud.CLOCK_CREAM)
