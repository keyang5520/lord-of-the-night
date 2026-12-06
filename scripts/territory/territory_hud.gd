class_name TerritoryHud
extends RefCounted
## 영지 HUD (screens.md ⑧-1, 팀버본식 배치). 화면 조각만 만들고 숫자를 채움 — 규칙은 TerritoryLogic, 누르면 영지 화면(scene)의 함수를 부름.
## ① 왼쪽 위 하인 패널 · ② 자원 바 · ③ 오른쪽 위 날짜·시간 · ⑤ 성 문장  /  ④ 왼쪽 아래 사건 기록 · ⑥ 아래 도구 바.
## 버튼 아이콘은 Tabler Icons (MIT, assets/icons/). 그래픽 단계에서 고딕 아이콘으로 바꿔도 자리는 그대로.

const ICON_PATH: String = "res://assets/icons/%s.svg"
## 도구 바 버튼 크기 (아이콘 20 + 글자 11)
const TOOL_SIZE: Vector2 = Vector2(42, 46)
const DAY_START: int = 360
const DAY_END: int = 1080
## 도구 바: Tabler 아이콘 이름 → 도트 아이콘 (assets/pixel/icons, R-11)
const PIXEL_ICONS: Dictionary = {
	"pointer": "select", "bulldozer": "demolish", "axe": "clear", "shovel": "gather",
	"home": "house", "meat": "food", "pick": "material", "droplet": "blood", "coins": "gold", "hammer": "craft",
	"first-aid-kit": "support", "skull": "fear", "sparkles": "special", "tool": "repair",
	"users": "servants", "sword": "companion", "route": "dispatch", "clipboard-list": "orders", "menu-2": "menu",
}
const DIM: Color = Color(1, 1, 1, 0.55)
const UP_COLOR: Color = Color(0.45, 0.9, 0.45)
const DOWN_COLOR: Color = Color(1.0, 0.45, 0.4)

## 건물 묶음 (buildings.csv category). "repair" = 폐허 수리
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
	{"id": "repair", "label": "수리", "icon": "tool"},
]
## 오버레이 4개 (③ 3줄): id → [아이콘, 툴팁]
const OVERLAYS: Dictionary = {
	"range": ["circle-dashed", "범위: 하인 급식소·광장 (기분 +), 교수대 (기분 −), 우물"],
	"mood": ["map-2", "기분 지도: 집마다 사는 하인의 기분 평균 (초록 좋음 · 빨강 나쁨)"],
	"lodging": ["ruler-measure", "숙소 거리: 숙소에서 10칸 넘게 떨어진 건물은 효율 −10%"],
	"mana": ["bolt", "마력선 (영지 2단계부터)"],
}

var scene: Node
var _t: TerritoryLogic

# ① 하인 패널 (3줄째를 누르면 일자리 목록이 펼쳐짐, C-006 3장)
var _people_rows: Array[Button] = []
var _warn: Label
var _jobs_box: VBoxContainer
# ② 자원 바: 칸 id → {value: Label, trend: Label, sub: Control, panel: PanelContainer}
var _cells: Dictionary = {}
# ③ 날짜·시간
var _day_label: Label
var _moon: TextureRect
var _speed_buttons: Array[Button] = []
var _clock: ClockBar
var _clock_label: Label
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


func _init(p_scene: Node) -> void:
	scene = p_scene
	_t = scene._t


static func icon(id: String) -> Texture2D:
	return load(ICON_PATH % id)


# ── 만들기 ────────────────────────────────────────────

## 위 줄: ① 하인 패널 | ② 자원 바 | ③ 날짜·시간 | ⑤ 성 문장
func build_top(parent: Container) -> void:
	var row := HBoxContainer.new()
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # Tabler SVG 아이콘은 부드럽게 (도트 그림만 Nearest)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	# ①
	var people := VBoxContainer.new()
	people.add_theme_constant_override("separation", 0)
	people.custom_minimum_size = Vector2(228, 0)
	var people_panel: PanelContainer = _panel(people)
	people_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(people_panel)
	for i in 3:
		var button := _flat_button(["mood-smile", "home", "hammer"][i], 12)
		button.clip_text = true
		if i == 2:
			button.pressed.connect(func() -> void: set_jobs_open(not scene._pref("jobs_open", false)))
		else:
			var filter: String = ["", "homeless"][i]
			button.pressed.connect(func() -> void: scene._open_residents(filter))
		people.add_child(button)
		_people_rows.append(button)
	_warn = Label.new()
	_warn.add_theme_font_size_override("font_size", 11)
	_warn.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	people.add_child(_warn)
	_jobs_box = VBoxContainer.new()
	_jobs_box.add_theme_constant_override("separation", 0)
	people.add_child(_jobs_box)
	# ②
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	_res_cell(bar, "blood", "droplet", "피", 88)
	_res_cell(bar, "gold", "coins", "금화", 70)
	_res_cell(bar, "material", "pick", "재료", 116)
	_res_cell(bar, "food", "meat", "식량", 72)
	_res_cell(bar, "pin0", "pin", "", 54)
	_res_cell(bar, "pin1", "pin", "", 54)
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
	var group := ButtonGroup.new()
	for speed in 3:
		var button := _icon_button(["player-pause", "player-play", "player-track-next"][speed], ["일시정지 (Space)", "1배 (F: 1배 ↔ 2배)", "2배 (F)"][speed])
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(func() -> void: scene._set_speed(speed))
		line1.add_child(button)
		_speed_buttons.append(button)
	var line2 := HBoxContainer.new()
	time.add_child(line2)
	_clock = ClockBar.new()
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock.custom_minimum_size = Vector2(0, 16)
	line2.add_child(_clock)
	_clock_label = Label.new()
	_clock_label.add_theme_font_size_override("font_size", 12)
	line2.add_child(_clock_label)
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
	var crest := Button.new()
	crest.icon = icon("building-castle")
	crest.tooltip_text = "성 메뉴: 지하 감옥 · 피의 서약 · 장터 · 라이벌 · 카드 · 승급 의식 · 저장"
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
	for entry: Array in [["select", "pointer", "선택", "건물·하인·성 고르기 (오른쪽 클릭: 언제나 선택으로)"],
			["demolish", "bulldozer", "철거", "건물 철거: 비용 50% 돌려받음"],
			["clear", "axe", "개간", "개간: 숲·바위를 일꾼이 캐서 치움 (숲 60분 → 나무 3 · 바위 90분 → 돌 5, 땅에 쌓으면 일꾼이 창고로)"],
			["gather", "shovel", "채집", "채집 구역: 숲·바위·약초밭·버섯 동굴을 정하면 일꾼이 매일 캐 옴"]]:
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
	var residents := _tool_button(manage_row, "users", "하인", "하인 목록 (정렬·거르기)")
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
	_refresh_jobs()
	if popup.visible and popup_key != "":  # 떠 있는 창의 숫자도 새로
		_fill_popup()


## ① 하인 패널 3줄 + 경고
func _refresh_people() -> void:
	var book: ResidentBook = _t.book
	_people_rows[0].text = "행복 %d · 공포 %d │ 하인 %d · 구울 %d" % [_t.happiness, _t.fear, _t.residents, book.ghouls.size()]
	_people_rows[0].tooltip_text = "하인 기분 평균 · 공포 평균 (포로는 지하 감옥)\n%s\n누르면 하인 목록" % _mood_top3()
	var homeless: int = book.homeless().size()
	var room: int = _t.housing()
	_people_rows[1].text = "수용 %d · 빈자리 %d · 집없음 %d" % [room, maxi(room - _t.residents, 0), homeless]
	_people_rows[1].add_theme_color_override("font_color", Color(1.0, 0.4, 0.4) if homeless > 0 else Color.WHITE)
	_people_rows[1].tooltip_text = "성 %d자리 + 주거지 %d곳 × %d. 빈자리가 있으면 행복할 때 이주민이 옴\n누르면 집 없는 하인만" % [
		TerritoryLogic.CASTLE_CAPACITY, _t.count_built("house"), TerritoryLogic.HOUSE_CAPACITY]
	# 실제 사람 수: 일꾼 + 일손 + 놀고있음 = 하인 수 (C-005). 구울은 따로
	var workers: int = book.people.filter(func(p: Dictionary) -> bool: return p.job == "worker").size()
	var hands: int = book.people.filter(func(p: Dictionary) -> bool: return p.job == "hand").size()
	var idle: int = book.people.filter(func(p: Dictionary) -> bool: return p.job == "idle").size()
	var night: int = book.people.filter(func(p: Dictionary) -> bool: return p.job == "worker" and String(p.get("shift", "day")) == "night").size()
	var ghouls: int = book.working_ghouls()
	_people_rows[2].text = "%s 일꾼 %d · 일손 %d · 놀고있음 %d%s" % ["▾" if scene._pref("jobs_open", false) else "▸", workers, hands, idle, " · 구울 일꾼 %d" % ghouls if ghouls > 0 else ""]
	_people_rows[2].tooltip_text = "일꾼: 건설·채집 (하인 %d명당 1명이 자동으로, 최소 %d. 하인 상태창에서 바꿀 수 있음)\n낮 일꾼 %d명 (밤 근무 일꾼 %d명은 밤에만 일함)\n일손: 건물에서 일함 · 놀고있음: 쉬기·빈혈·일자리 없음\n누르면 일자리 목록 펼치기" % [
		_t.rules.residents_per_worker, _t.rules.min_workers, _t.workers(), night]
	var w: Dictionary = _t.resident_warnings()
	var parts: PackedStringArray = []
	for key: String in ["hungry", "anemia", "tired"]:
		if int(w[key]) > 0:
			parts.append("%s %d" % [{"hungry": "굶주림", "anemia": "빈혈", "tired": "지침"}[key], w[key]])
	_warn.text = ("⚠ " + " · ".join(parts)) if not parts.is_empty() else ""
	_warn.visible = not parts.is_empty()


## 하인 기분 이유를 모두 더해 크기 순 3개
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
	_trend(blood.trend, _t.change_since_yesterday("blood"))
	(blood.sub as ProgressBar).max_value = cap
	(blood.sub as ProgressBar).value = _t.blood
	blood.panel.tooltip_text = "피 (상한 %d)%s" % [cap, "\n혈창고가 넘칩니다! (상한의 90%% 넘음)" if _t.blood >= cap * 0.9 else ""]
	_cells.gold.value.text = str(_t.gold)
	_trend(_cells.gold.trend, _t.change_since_yesterday("gold"))
	_cells.gold.sub.text = _delta_text("gold")
	var mat: Dictionary = _cells.material
	mat.value.text = "나무 %d 돌 %d 철 %d" % [_t.wood, _t.stone, _t.iron]
	var full: bool = ["wood", "stone", "iron"].any(func(r: String) -> bool: return _t.amount_of(r) >= _t.logistics.capacity(r))
	mat.value.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4) if full else Color.WHITE)
	mat.panel.tooltip_text = "건설 재료 (보관 / 상한 · 땅의 더미 · 운반 중)\n%s%s" % ["\n".join(["wood", "stone", "iron"].map(_storage_line)),
		"\n보관 칸이 꽉 찬 자원이 있어요 → 목재 야적장 · 석재 창고" if full else ""]
	var trends: PackedStringArray = []
	for key: String in ["wood", "stone", "iron"]:
		var d: int = _t.change_since_yesterday(key)
		trends.append("%s%s" % [TerritoryLogic.RESOURCE_NAMES[key], ("+%d" % d) if d > 0 else (str(d) if d < 0 else "·")])
	mat.sub.text = " ".join(trends)
	mat.trend.text = ""
	var need: int = _t.food_need()
	_cells.food.value.text = str(_t.food)
	_trend(_cells.food.trend, _t.change_since_yesterday("food"))
	_cells.food.sub.text = "하루 −%d" % need
	_cells.food.sub.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if _t.food < need else DIM)
	_cells.food.panel.tooltip_text = "식량 (하인 급식소 · 성 지하 창고에 있는 것만)\n%s\n하루 −%d (07:00 · 18:00 두 끼)" % [_storage_line("food"), need]
	for i in 2:
		var cell: Dictionary = _cells["pin%d" % i]
		var id: String = _t.pinned[i]
		cell.value.text = "%s %d" % [TerritoryLogic.resource_name(id), _t.items.get(id, 0)] if id != "" else "—"
		_trend(cell.trend, _t.change_since_yesterday(id) if id != "" else 0)
		cell.sub.text = "고정 칸"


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
		var cell_key: String = "food" if res == "food" else ("material" if res in ["wood", "stone", "iron"] else "")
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


func _delta_text(key: String) -> String:
	var d: int = int(_t.day_delta.get(key, 0))
	return "어제 낮 %+d" % d if d != 0 else "어제 낮 ±0"


## ③ 날짜·시간 (시계는 매 프레임 tick에서)
func _refresh_time() -> void:
	_day_label.text = "%d일 · %d단계 " % [_t.day, _t.stage]
	var full: bool = _t.is_full_moon()
	_moon.modulate = Color(1.0, 0.85, 0.35) if full else Color(0.6, 0.65, 0.8)
	_moon.tooltip_text = "오늘은 보름 (피의 서약)" if full else "달: 보름까지 %d일" % (_t.rules.full_moon_every - _t.day % _t.rules.full_moon_every)
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == scene._speed)
	var events: Array[Dictionary] = _t.upcoming_events()
	var first: Dictionary = events[0]
	_countdown.text = "%s %s" % [first.text.get_slice(" ", 0), "오늘" if first.days == 0 else "까지 %d일" % first.days]
	_countdown.tooltip_text = "다음 큰 일 (누르면 달력)\n" + "\n".join(events.map(func(e: Dictionary) -> String: return "  %s: %s" % [e.text, "오늘" if e.days == 0 else "%d일 뒤" % e.days]))
	var mana: Button = _overlay_buttons.mana
	mana.disabled = _t.stage < 2
	for id: String in _overlay_buttons:
		(_overlay_buttons[id] as Button).set_pressed_no_signal(scene._overlays.get(id, false))


## ⑥ 도구 바: 지금 도구 표시, 잠긴 묶음 흐리게
func _refresh_tools() -> void:
	var mode_tool: String = ["select", "build", "clear", "gather", "demolish"][scene._mode]
	for id: String in ["select", "demolish", "clear", "gather"]:
		var button: Button = _tool_buttons[id]
		button.set_pressed_no_signal(id == mode_tool)
		button.disabled = scene._day_done and id != "select"
	var all: Array[BuildingData] = _all_buildings()
	for g: Dictionary in GROUPS:
		var button: Button = _group_buttons[g.id]
		var names: PackedStringArray = []
		var open: bool = false
		if g.id == "repair":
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
	_clock.minute = scene._minute
	_clock.queue_redraw()
	# 첫 사냥 전 날 (C-020): 22:00 취침 종까지, 지나면 02:00 쓰러짐까지
	var end: int = DAY_END
	if scene._run.manual_bedtime():
		end = int(scene.bed_minute()) if minute < int(scene.bed_minute()) else int(scene.collapse_minute())
	_clock.end_minute = end
	var left: int = maxi(end - minute, 0)
	_clock_label.text = " %02d:%02d · %s %d:%02d" % [minute / 60 % 24, minute % 60, "남은" if end != int(scene.collapse_minute()) else "쓰러지기까지", left / 60, left % 60]
	_clock_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4) if left <= 120 else Color.WHITE)
	var blood: PanelContainer = _cells.blood.panel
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
	if group == "repair":
		var ruins: Array[Dictionary] = _ruins_left()
		if ruins.is_empty():
			_popup_line(box, "고칠 폐허가 없어요.", DIM)
		for r in ruins:
			var data: BuildingData = TerritoryLogic.building_data(r.building)
			var ruin_id: String = r.id
			var pick := func() -> void:
				close_popup()
				scene._select_ruin(ruin_id)
			_popup_button(box, "%s → %s · %s" % [r.name, data.display_name, TerritoryLogic.cost_text(r.repair_cost)],
				pick, scene._day_done, "누르면 지도에서 이 폐허를 고름 (수리 · 잔해 뒤지기)")
		return
	for data in _all_buildings():
		if data.category != group:
			continue
		var locked: bool = data.unlock_stage > _t.stage
		var id: String = data.id
		var pick := func() -> void:
			close_popup()
			scene._start_build(id)
		var time: String = "바로 완공" if data.build_days == 0 else "%d시간 · 일꾼 1" % (data.build_days * TerritoryLogic.HOURS)
		var button := _popup_button(box, "%s  %d×%d · %s · %s%s" % [data.display_name, data.size.x, data.size.y,
			TerritoryLogic.cost_text(data.cost()), time, "  (영지 %d단계)" % data.unlock_stage if locked else ""],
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
			_popup_line(box, "상한: 기본 %d + 혈창고 %d곳 × %d" % [_t.rules.blood_cap_base, _t.count_built("blood_vault"), _t.rules.blood_cap_per_bank])
			_popup_line(box, _delta_text("blood") + " (헌혈·버섯·잔해)  ·  어제보다 %+d" % _t.change_since_yesterday("blood"))
			_popup_line(box, "해 질 녘 식사: 피 %d (영주 %d · 혈족 %d명 · 구울 %d명)" % [_t.castle.meal_cost(kin), _t.rules.meal_lord, kin, _t.book.ghouls.size()])
			_popup_line(box, "헌혈: 혈창고에서 하루 %d자리 (정책: 혈창고를 눌러 바꿈)" % _t.rules.donation_slots)
			if _t.blood >= _t.blood_cap() * 0.9:
				_popup_line(box, "혈창고가 넘칩니다 — 혈창고를 더 지으세요.", DOWN_COLOR)
		"gold":
			_popup_title(box, "금화 %d" % _t.gold)
			_popup_line(box, _delta_text("gold") + "  ·  어제보다 %+d" % _t.change_since_yesterday("gold"))
			_popup_line(box, "징세소 %d곳: 하인 1명당 1 × (1 + 공포%%)" % _t.count_built("tax_office"))
		"material":
			_popup_title(box, "건설 재료")
			for res: String in ["wood", "stone", "iron"]:
				_popup_line(box, "%s %d  ·  %s  ·  어제보다 %+d" % [TerritoryLogic.RESOURCE_NAMES[res], _t.amount_of(res), _delta_text(res), _t.change_since_yesterday(res)])
				_popup_line(box, _storage_line(res), DOWN_COLOR if _t.amount_of(res) >= _t.logistics.capacity(res) else DIM)
			_popup_line(box, "보관: 성 지하 창고 · 목재 야적장(나무) · 석재 창고(돌·철). 꽉 차면 땅에 쌓임", DIM)
			var lumber: int = _t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "lumber_yard" and b.days_left == 0 and not _t.book.hands_of(b.uid).is_empty()).size()
			_popup_line(box, "벌목장 %d곳 (하인이 일하는 곳 %d) · 채석장 %d곳" % [_t.count_built("lumber_yard"), lumber, _t.count_built("quarry")])
			var zones: Dictionary = {"F": 0, "R": 0}
			for z: String in _t.gather_zones:
				var g: String = _t.ground(Vector2i(int(z.get_slice(",", 0)), int(z.get_slice(",", 1))))
				zones[g] = int(zones.get(g, 0)) + 1
			_popup_line(box, "채집 구역: 숲 %d · 바위 %d (오늘 채집 일꾼 %d명)" % [zones.F, zones.R, _t.gather_workers()])
		"food":
			var need: int = _t.food_need()
			_popup_title(box, "식량 %d / %d" % [_t.food, _t.logistics.capacity("food")])
			_popup_line(box, _storage_line("food") + "  (하인 급식소 · 성 지하 창고)", DIM)
			_popup_line(box, "하루 먹는 양 %d — 07:00 · 18:00 두 끼로 나눠 먹음 (하인 · 인간 동료 · 포로, 하인 급식소가 줄여 줌)" % need)
			_popup_line(box, "식단: " + _t.food_mix_text() + ("" if _t.canteen_serving() else "  — 하인 급식소가 없어 찬 음식 (포만감 +15 · 기분 −3)"),
				Color.WHITE if _t.canteen_serving() else DOWN_COLOR)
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
	_popup_title(box, "성")
	_popup_button(box, "성 정보 · 식사 · 지하 창고", func() -> void:
		close_popup()
		scene._select_castle())
	_popup_button(box, "지하 감옥 (포로 %d/%d)" % [castle.prisoners.size(), castle.prison_cells()], func() -> void:
		close_popup()
		scene._open_view("prison"))
	var oath := func() -> void:
		close_popup()
		scene._open_view("oath")
	_popup_button(box, "피의 서약" + ("" if castle.is_oath_day() else " (보름 새벽에만)"), oath, not castle.is_oath_day())
	var market := func() -> void:
		close_popup()
		scene._open_view("market")
	_popup_button(box, "장터" + ("" if castle.is_market_day() else " (장날에만)"), market, not castle.is_market_day())
	_popup_off(box, "라이벌 정보판 (아직 없음)")
	_popup_off(box, "카드 보관함 (아직 없음)")
	_popup_off(box, "승급 의식 (아직 없음)", "%s — 지금 하인 %d · 피 %d" % [_t.stage_up_text(), _t.residents, _t.blood])
	_popup_off(box, "저장 (지금은 해 질 녘 출발 때 자동 저장)")


## 집사 지침 (day-events.md 1장)
func _directive_popup(box: VBoxContainer) -> void:
	_popup_title(box, "집사 지침: %s" % TerritoryLogic.DIRECTIVES.get(_t.directive, "(안 고름)"))
	_popup_line(box, "낮 사건을 세바스가 이 경향대로 처리해요.", DIM)
	for id: String in TerritoryLogic.DIRECTIVES:
		var choose := func() -> void:
			_t.set_directive(id)
			scene._log("집사 지침: " + TerritoryLogic.DIRECTIVES[id])
			close_popup()
			scene._refresh()
		var button := _popup_button(box, TerritoryLogic.DIRECTIVES[id], choose, scene._day_done)
		button.toggle_mode = true
		button.set_pressed_no_signal(_t.directive == id)


func _menu_popup(box: VBoxContainer) -> void:
	_popup_title(box, "메뉴")
	_popup_off(box, "저장 (해 질 녘 출발 때 자동 저장)")
	# 설정: 피 연출 (C-013). 끄면 핏자국·피 튀김이 회색 먼지로
	var gore := _popup_button(box, "", func() -> void: pass, false, "끄면 핏자국·피 튀김·시체 피가 회색 먼지로 바뀌어요 (규칙은 같음)")
	gore.toggle_mode = true
	gore.set_pressed_no_signal(GoreRules.gore_on())
	gore.text = "설정: 피 연출 %s" % ("켬" if GoreRules.gore_on() else "끔")
	gore.toggled.connect(func(on: bool) -> void:
		GoreRules.set_gore_on(on)
		gore.text = "설정: 피 연출 %s" % ("켬" if on else "끔")
		scene._grid.queue_redraw())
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

func set_jobs_open(open: bool) -> void:
	scene._set_pref("jobs_open", open)
	refresh()


## 일꾼 a/목표 (공사·채집·뒤지기) [−][+] / 건물마다 일손 n/칸 [−][+] / 놀고 있음 (이유별)
func _refresh_jobs() -> void:
	for child in _jobs_box.get_children():
		_jobs_box.remove_child(child)
		child.queue_free()
	_jobs_box.visible = scene._pref("jobs_open", false)
	if not _jobs_box.visible:
		return
	var book: ResidentBook = _t.book
	var workers: int = book.people.filter(func(p: Dictionary) -> bool: return p.job == "worker").size()
	var building: int = _t.buildings.filter(func(b: Dictionary) -> bool: return b.days_left > 0 or b.get("upgrading", false)).size()
	var gather: int = _t.gather_workers()
	var detail: String = "공사 %d · 채집 %d · 뒤지기 %d" % [building, gather, _t.search_orders.size()]
	var worker_minus := func() -> void:
		book.remove_worker()
		scene._refresh()
	var worker_plus := func() -> void:
		if not book.add_worker():
			scene._prompt.text = "일꾼으로 돌릴 하인이 없어요."
		scene._refresh()
	_job_row("일꾼 %d/%d" % [workers, _t.worker_target()], detail, Callable(), worker_minus, worker_plus, workers == 0, false)
	for b in _t.buildings:
		if not ResidentBook.WORK_BUILDINGS.has(b.id):
			continue
		var uid: int = b.uid
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var sent: int = book.sent_hands(uid).size()
		var y: Dictionary = _t.daily_yield(b)
		var warn: bool = not y.is_empty() and y.values().all(func(v: float) -> bool: return v <= 0.0)
		var open := func() -> void: scene._focus_building(uid)
		var minus := func() -> void:
			book.remove_hand(uid)
			scene._refresh()
		var plus := func() -> void:
			if not book.add_hand(uid):
				scene._prompt.text = "보낼 하인이 없어요."
			scene._refresh()
		_job_row("%s %d/%d%s" % [data.display_name, sent, book.hand_cap(b), " ⚠" if warn else ""], "짓는 중" if b.days_left > 0 else "",
			open, minus, plus, sent == 0 and book.hand_cap(b) == 0, sent >= book.max_hands(b))
	var reasons: Dictionary = {"no_job": 0, "rest": 0, "told": 0}
	for p in book.people:
		var r: String = book.idle_reason(p)
		if r != "":
			reasons[r] += 1
	var idle: int = reasons.no_job + reasons.rest + reasons.told
	var parts: PackedStringArray = []
	if reasons.no_job > 0:
		parts.append("일자리 없음 %d" % reasons.no_job)
	if reasons.rest > 0:
		parts.append("쉬는 중 %d" % reasons.rest)
	if reasons.told > 0:
		parts.append("놀게 함 %d" % reasons.told)
	var line := Label.new()
	line.text = "놀고 있음 %d%s" % [idle, "  (%s)" % " · ".join(parts) if not parts.is_empty() else ""]
	line.add_theme_font_size_override("font_size", 11)
	line.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4) if reasons.no_job > 0 else DIM)
	_jobs_box.add_child(line)


## 일자리 목록 한 줄: 이름(누르면 그 건물로) · 작은 설명 · [−][+]
func _job_row(title: String, detail: String, on_open: Callable, on_minus: Callable, on_plus: Callable, minus_off: bool, plus_off: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var name := Button.new()
	name.text = title
	name.flat = true
	name.alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.focus_mode = Control.FOCUS_NONE
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.add_theme_font_size_override("font_size", 11)
	name.tooltip_text = detail if detail != "" else title
	if on_open.is_valid():
		name.pressed.connect(on_open)
	else:
		name.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(name)
	if detail != "":
		var small := Label.new()
		small.text = detail
		small.add_theme_font_size_override("font_size", 10)
		small.add_theme_color_override("font_color", DIM)
		row.add_child(small)
	for k in 2:
		var button := Button.new()
		button.text = "−" if k == 0 else "+"
		button.custom_minimum_size = Vector2(20, 18)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 11)
		button.disabled = scene._day_done or (minus_off if k == 0 else plus_off)
		button.pressed.connect(on_minus if k == 0 else on_plus)
		row.add_child(button)
	_jobs_box.add_child(row)


# ── 부품 ──────────────────────────────────────────────

func _all_buildings() -> Array[BuildingData]:
	return TerritoryLogic.buildable_list(3)


func _ruins_left() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for r: Dictionary in _t.map.ruins:
		if r.building != "" and not _t.repaired_ruins.has(r.id):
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


## 자원 칸 하나: 아이콘 · 숫자 · ▲▼ · 펼치기 / 둘째 줄 (피는 상한 막대)
func _res_cell(parent: Container, key: String, icon_id: String, title: String, width: float) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.custom_minimum_size = Vector2(width, 0)
	var panel: PanelContainer = _panel(box)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = icon(icon_id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(14, 14)
	if key == "blood":
		pic.modulate = Color(1.0, 0.4, 0.4)
	pic.tooltip_text = title
	row.add_child(pic)
	var value := Label.new()
	value.add_theme_font_size_override("font_size", 12)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.clip_text = true
	row.add_child(value)
	var trend := Label.new()
	trend.add_theme_font_size_override("font_size", 10)
	trend.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(trend)
	var more := Button.new()
	more.text = "▴"
	more.flat = true
	more.focus_mode = Control.FOCUS_NONE
	more.add_theme_font_size_override("font_size", 11)
	more.custom_minimum_size = Vector2(14, 0)
	more.tooltip_text = "펼치기: 오늘 들고 난 것"
	more.pressed.connect(func() -> void: toggle_popup("res:" + key, panel, false, _resource_popup.bind(key)))
	row.add_child(more)
	var sub: Control
	if key == "blood":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.75, 0.15, 0.2)
		bar.add_theme_stylebox_override("fill", fill)
		sub = bar
	else:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", DIM)
		label.clip_text = true
		sub = label
	box.add_child(sub)
	_cells[key] = {"value": value, "trend": trend, "sub": sub, "panel": panel}


## 낮 시계 막대 06:00 → 18:00 (해 위치). 18:00에 가까울수록 붉어짐
class ClockBar extends Control:
	var minute: float = 360.0
	## 막대 끝 (18:00, 첫 사냥 전 날은 22:00 · 02:00)
	var end_minute: float = 1080.0

	func _draw() -> void:
		var y: float = size.y / 2.0
		var t: float = clampf((minute - 360.0) / (end_minute - 360.0), 0.0, 1.0)
		draw_line(Vector2(4, y), Vector2(size.x - 4, y), Color(1, 1, 1, 0.25), 2.0)
		var x: float = lerpf(4.0, size.x - 4.0, t)
		var late: Color = Color(1.0, 0.85, 0.35).lerp(Color(1.0, 0.35, 0.3), clampf((t - 0.75) / 0.25, 0.0, 1.0))
		draw_line(Vector2(4, y), Vector2(x, y), late, 2.0)
		for k in 3:  # 06 · 12 · 18
			var tx: float = lerpf(4.0, size.x - 4.0, k / 2.0)
			draw_line(Vector2(tx, y - 3), Vector2(tx, y + 3), Color(1, 1, 1, 0.4), 1.0)
		draw_circle(Vector2(x, y), 5.0, late)
