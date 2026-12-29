class_name TerritoryHud
extends RefCounted
## 자원 바 묶음 칸 (C-079): 피 · 금화 · 나무류 · 돌류 · 금속류 · 식량 (Logistics.BAR_GROUPS, 묶음 안 자원은 rules.resource_groups).
## 묶음 칸 아이콘 (도트 아이콘 id)
const GROUP_ICONS: Dictionary = {"blood": "blood", "gold": "gold", "wood": "wood", "stone": "stone", "metal": "iron", "food": "food", "magic": "material", "other": "material"}  # 마법 묶음 (C-112): 그림은 그래픽 단계에서
## 펼침 목록 줄 아이콘: 자기 그림이 없는 자원은 가까운 그림 (그래픽 단계에서 바꿈)
const ROW_ICONS: Dictionary = {"ore": "iron", "steel": "iron", "fruit": "food", "grain": "food", "flour": "food", "fish": "food", "meat": "food", "smoked": "food",
	"beast_sinew": "material", "ledger_scrap": "material", "faded_scripture": "material", "ore_husk": "material", "moon_herb": "material", "shadow_silk": "material", "moon_fang": "material", "soul_ash": "material", "votive_wax": "material", "mana_ore": "material", "rune_stone": "material", "alch_oil": "material", "mana_stone": "material", "arcane_ink": "material", "realm_mark": "material"}
## 식량 묶음 안의 재료 (요리사가 씀, 식량 숫자에 안 들어감)
const FOOD_INGREDIENTS: Array[String] = ["grain", "flour", "fish", "meat", "smoked"]
## 영지 HUD (screens.md ⑧-1, 팀버본식 배치). 화면 조각만 만들고 숫자를 채움 — 규칙은 TerritoryLogic, 누르면 영지 화면(scene)의 함수를 부름.
## ① 왼쪽 위 영지민 패널 · ② 자원 바 · ③ 오른쪽 위 날짜·시간 · ⑤ 성 문장  /  ④ 왼쪽 아래 사건 기록 · ⑥ 아래 도구 바.
## 버튼 아이콘은 Tabler Icons (MIT, assets/icons/). 그래픽 단계에서 고딕 아이콘으로 바꿔도 자리는 그대로.

const ICON_PATH: String = "res://assets/icons/%s.svg"
## 도구 바 버튼 크기 (아이콘 20 + 글자 11)
const TOOL_SIZE: Vector2 = Vector2(40, 46)
## 오른쪽 위 시계 상자 · 할 일 상자의 안쪽 너비 (둘이 같아 양 끝이 맞음) · 상자 옆 여백
const SIDE_INNER: float = 248.0
const SIDE_MARGIN: float = 8.0
## 왼쪽 아래 사건 기록 창 (C-219): 화면 가장자리 여백 · 목록이 가장 낮을 때의 높이
const LOG_MARGIN: float = 8.0
const LOG_MIN_HEIGHT: float = 54.0
## 기록 한 줄의 폭 (넘으면 다음 줄로)
const LOG_TEXT_W: float = 344.0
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
	{"id": "welfare", "label": "복지", "icon": "mood-smile"},
	{"id": "decor", "label": "장식", "icon": "sparkles"},
	{"id": "monument", "label": "기념물", "icon": "building-castle"},
	{"id": "fear", "label": "공포", "icon": "skull"},
	{"id": "special", "label": "특수", "icon": "sparkles"},
	{"id": "ruin", "label": "잔해", "icon": "tool"},
]

var scene: TerritoryScene
var _t: TerritoryLogic

# ① 영지민 패널 (3줄째를 누르면 일자리 목록이 펼쳐짐, C-006 3장)
var people_rows: Array[Button] = []
## 통치 저울 막대 · 「+35 고마움」 (C-157)
var _scale_bar: ScaleBar
var _scale_label: Label
var _warn: Label
## 「일 현황」 칸 (screens.md ⑧-1, C-020): 영지민 패널 바로 아래, 늘 떠 있음
var _status_box: VBoxContainer
## 위 영지 상태 3칸 (의심 · 피로 평균 · 포만감 평균, screens.md ⑧-1 ②-1): key → {panel, value}
var _state_cells: Dictionary = {}
# ② 자원 바: 칸 id → {value: Label, trend: Label, sub: Control, panel: PanelContainer}
var _cells: Dictionary = {}
## 자원 바 패널 (아이콘 + 숫자 한 줄)
var res_strip: PanelContainer
## 자원 바 끝 사람 칸 (이름 PeopleButton): 영지민 + 동료 수 (C-248)
var people_cell: VBoxContainer
## 재료 묶음 칸 (누르면 나무 · 돌 · 쇠 · 마법 칸이 펴짐)
var materials_cell: VBoxContainer
const MATERIALS: Array[String] = ["wood", "stone", "metal", "magic"]
const CALM_FROM_DAY: int = 5
## 지침 줄 (근무 · 식사 · 즉시 취침)과 펴는 버튼
var _orders_rows: Array[Control] = []
var _orders_button: Button
# ③ 날짜·시간
var time_panel: PanelContainer
var _day_label: Label
var _counter_label: Label  # ⚔ 반격 예고 한 줄 (있을 때만, C-119)
var _speed_buttons: Array[Button] = []
const HOURS_TIP: String = "근무 시간 (2~20시간): 영지민은 06:00부터 이만큼 일하고 알아서 잠\n줄이면 오래 자서 피로가 더 풀림 · 늘리면 더 일함 (오늘부터 바로, 지금 시각보다 짧게는 못 줄임)"
## 근무 시간 − + · 「16 h」 · 24시간 시계 (C-039)
var _hours_less: Button
var _hours_more: Button
var _hours_label: Label
## 식사 기준 줄 (C-116): 「식사 50」 [−][+] · [즉시 취침]
var _meal_label: Label
var _meal_less: Button
var _meal_more: Button
var _sleep_button: Button
var _dial: DayDial
var _countdown: Button
## 「지도 (M)」 (C-222): 낮에 보는 밤의 땅 지도. 첫 밤을 다녀온 뒤부터
var map_button: Button
## 「출정 가능 ›」 (C-253): 18:00 순서 뒤 ~ 04:00, 누르면 화면이 갈림길로
var depart_button: Button
# ④ 사건 기록 (접기)
var _log_button: Button
var _log_toggle: Button
# ⑥ 도구 바
var tool_buttons: Dictionary = {}
var _group_buttons: Dictionary = {}
## 지금 떠 있는 작은 창 (묶음 목록 · 자원 펼치기 · 성 메뉴 …)과 그 열쇠
## 시계 옆 ≡ (메뉴에서 연 작은 창의 자리)
var _menu_anchor: Button
var popup: PanelContainer
var popup_key: String = ""
var _popup_anchor: Control
var _popup_above: bool = false
var _blink: float = 0.0
## 영주 집 문장 (C-028: 영주 집 탭으로 옮겨 숨김)
var crest: Button
## [새벽까지 ▶▶] (C-068): 18:00 ~ 06:00 영지에 있는 동안
var dawn_button: Button
var dusk_button: Button


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	_t = scene.terr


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
	_build_people_panel(row)
	_build_resource_bar(row)
	_build_time_panel(row)
	# ⑤
	crest = Button.new()
	crest.icon = icon("building-castle")
	crest.tooltip_text = "영주 집 메뉴: 지하 감옥 · 라이벌 · 카드 · 승급 의식 · 저장"
	crest.custom_minimum_size = Vector2(44, 44)
	crest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	crest.focus_mode = Control.FOCUS_NONE
	crest.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var crest_style := StyleBoxFlat.new()
	crest_style.bg_color = MoonTheme.HEAD
	crest_style.border_color = MoonTheme.SILVER
	crest_style.set_border_width_all(2)
	crest_style.set_corner_radius_all(0)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		crest.add_theme_stylebox_override(state, crest_style)
	crest.pressed.connect(func() -> void: toggle_popup("castle", crest, false, _castle_popup))
	row.add_child(crest)


## ① 왼쪽 위: 사람 · 경고 · 상태 줄
func _build_people_panel(row: HBoxContainer) -> void:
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
		button.pressed.connect(func() -> void: scene.open_residents(filter))
		people.add_child(button)
		people_rows.append(button)
		if i == 0:  # 통치 저울 (C-157): 가운데 0에서 양쪽으로 차는 막대 + 「+35 고마움」, 마우스를 올리면 단계 효과
			var scale_row := HBoxContainer.new()
			scale_row.name = "ScaleRow"
			scale_row.add_theme_constant_override("separation", 6)
			scale_row.tooltip_text = " "
			scale_row.mouse_filter = Control.MOUSE_FILTER_PASS
			var fear_mark := Label.new()
			fear_mark.text = "☠"
			fear_mark.add_theme_font_size_override("font_size", 13)
			fear_mark.add_theme_color_override("font_color", ScaleBar.FEAR_COLOR)
			scale_row.add_child(fear_mark)
			_scale_bar = ScaleBar.new()
			_scale_bar.name = "ScaleBar"
			_scale_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			scale_row.add_child(_scale_bar)
			var kind_mark := Label.new()
			kind_mark.text = "♥"
			kind_mark.add_theme_font_size_override("font_size", 13)
			kind_mark.add_theme_color_override("font_color", ScaleBar.KIND_COLOR)
			scale_row.add_child(kind_mark)
			_scale_label = Label.new()
			_scale_label.name = "ScaleLabel"
			_scale_label.add_theme_font_size_override("font_size", 13)
			_scale_label.mouse_filter = Control.MOUSE_FILTER_PASS
			scale_row.add_child(_scale_label)
			people.add_child(scale_row)
	_warn = Label.new()
	_warn.add_theme_font_size_override("font_size", 13)
	_warn.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	people.add_child(_warn)
	_status_box = VBoxContainer.new()
	_status_box.add_theme_constant_override("separation", 0)
	people.add_child(_status_box)


## ② 가운데 위: 자원 묶음 칸 · 상태 칸 · 사람 칸
func _build_resource_bar(row: HBoxContainer) -> void:
	# ②
	var balance := Control.new()  # 오른쪽 시계 + 문장만큼 왼쪽을 비워 자원 바가 화면 가운데에 오게 (C-180)
	balance.name = "ResourceBarBalance"
	balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balance.custom_minimum_size = Vector2(220, 0)  # 1152 창에서 자원 숫자가 길어져도 시계가 안 밀리게 조금 덜 비움
	row.add_child(balance)
	var bar := HBoxContainer.new()
	bar.name = "ResourceBarRow"
	bar.add_theme_constant_override("separation", 4)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER  # 자원 바는 위 가운데 (C-180)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	# ② 묶음 칸 6개 (C-079): 피 · 금화 · 나무류 · 돌류 · 금속류 · 식량, 숫자 = 묶음 합계 | ②-1 의심 · 피로 · 포만
	# 묶음 칸을 누르면 그 묶음만 칸 바로 아래로 세로 목록 (여러 개 동시에), 다시 누르기 · ▲ · Esc(전부)로 접힘. 피는 툴팁만, 금화는 금고 창 (C-205)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 0)
	res_strip = _panel(strip)
	res_strip.name = "ResourceBar"
	res_strip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.add_child(res_strip)
	for key: String in Logistics.BAR_GROUPS:
		_res_cell(strip, key)
		var cell: Control = _cells[key].panel
		cell.name = "ResGroup_" + key
		if key == "blood":
			continue
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				if key == "gold":
					TownWindows.open_vault(scene)
				else:
					toggle_drop(key)
				cell.accept_event())
	materials_cell = _icon_cell(strip, PixelArt.icon("material"), CozyTheme.PEACH)  # 5일부터 재료 넷 (나무 · 돌 · 쇠 · 마법)을 한 칸으로
	materials_cell.name = "MaterialsCell"
	materials_cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	materials_cell.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			scene.set_pref("materials_open", not scene.pref("materials_open", false))
			close_drops()
			_refresh_resources()
			_refresh_states()
			materials_cell.accept_event())
	var sep := VSeparator.new()
	sep.add_theme_constant_override("separation", 8)
	CozyTheme.style_separator(sep)
	strip.add_child(sep)
	for key: String in ["suspicion", "fatigue", "satiety"]:
		_state_cell(strip, key)
	var sep2 := VSeparator.new()
	sep2.add_theme_constant_override("separation", 8)
	CozyTheme.style_separator(sep2)
	strip.add_child(sep2)
	# 사람 칸 (2026-12-08: 영지민 탭 대신): 사람 아이콘 + 영지민 + 동료 수 (C-248), 누르면 오른쪽에 영지민 명단 (2)
	people_cell = _icon_cell(strip, PixelArt.icon("servants"), CozyTheme.SKY)
	people_cell.name = "PeopleButton"
	people_cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	people_cell.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			scene.open_view("" if scene.side_view == "residents" else "residents")
			people_cell.accept_event())


## ③ 오른쪽 위: 날 · 시계 · 출정 · 달력 · 지도
func _build_time_panel(row: HBoxContainer) -> void:
	# ③
	var time := VBoxContainer.new()
	time.add_theme_constant_override("separation", 2)
	time.custom_minimum_size = Vector2(SIDE_INNER, 0)
	time_panel = _panel(time)
	var time_style: StyleBox = time_panel.get_theme_stylebox("panel")
	time_style.content_margin_left = SIDE_MARGIN
	time_style.content_margin_right = SIDE_MARGIN
	time_style.content_margin_top = 6
	time_style.content_margin_bottom = 6
	time_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(time_panel)
	var line1 := HBoxContainer.new()
	time.add_child(line1)
	_day_label = Label.new()
	_day_label.add_theme_font_size_override("font_size", 13)
	_day_label.add_theme_color_override("font_color", CozyTheme.INK)
	_day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # 길어도 상자가 넓어지지 않게 (전체는 툴팁)
	_day_label.mouse_filter = Control.MOUSE_FILTER_PASS
	line1.add_child(_day_label)
	dawn_button = Button.new()
	dawn_button.name = "DawnSkip"
	dawn_button.text = "새벽까지 ▶▶"
	dawn_button.tooltip_text = "오늘 밤은 나가지 않고 06:00까지 넘기기 (쉰 밤: 동료 피로 0 · 부상 회복)"
	dawn_button.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(dawn_button, CozyTheme.LILAC, 3.0)
	dawn_button.add_theme_font_size_override("font_size", 13)
	dawn_button.visible = false
	dawn_button.pressed.connect(func() -> void: EveningFlow.ask_skip_to_dawn(scene))
	line1.add_child(dawn_button)
	dusk_button = Button.new()  # 새 이야기 서장: 낮 할 일을 다 하고 18:00을 기다릴 때만 (새벽까지 ▶▶와 같은 자리 · 같이 보이지 않음)
	dusk_button.name = "DuskSkip"
	dusk_button.text = "저녁까지 ▶▶"
	dusk_button.tooltip_text = "18:00까지 빨리 감기 (도중에 일이 생기면 멈춤 · 출발은 18:00에 물음)"
	dusk_button.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(dusk_button, CozyTheme.LILAC, 3.0)
	dusk_button.add_theme_font_size_override("font_size", 13)
	dusk_button.visible = false
	dusk_button.pressed.connect(func() -> void: EveningFlow.ask_skip_to_dusk(scene))
	line1.add_child(dusk_button)
	_orders_button = _clock_square("지침", "OrdersToggle", "근무 시간 · 식사 기준 · 즉시 취침")
	_orders_button.add_theme_font_size_override("font_size", 13)
	_orders_button.pressed.connect(func() -> void:
		scene.set_pref("orders_open", not scene.pref("orders_open", false))
		_refresh_time())
	var menu_small := _icon_button("menu-2", "메뉴 [Esc]: 저장 · 불러오기 · 설정 · 나가기")
	menu_small.name = "MenuButton"
	menu_small.pressed.connect(open_menu)
	_menu_anchor = menu_small
	line1.add_child(menu_small)
	_counter_label = Label.new()
	_counter_label.name = "CounterLine"
	_counter_label.add_theme_font_size_override("font_size", 13)
	_counter_label.add_theme_color_override("font_color", CozyTheme.ROSE)
	_counter_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_counter_label.visible = false
	time.add_child(_counter_label)
	_build_clock(time)
	depart_button = Button.new()
	depart_button.name = "DepartReady"
	depart_button.text = "출정 가능 ›"
	depart_button.tooltip_text = "밤 사냥을 나갈 수 있습니다 (04:00까지). 누르면 화면이 갈림길로 갑니다."
	depart_button.add_theme_font_size_override("font_size", 13)
	CozyTheme.style_button(depart_button, CozyTheme.LEMON, 3.0)
	depart_button.focus_mode = Control.FOCUS_NONE
	depart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	depart_button.visible = false
	depart_button.pressed.connect(func() -> void: scene.guide_flow.show_gate())
	time.add_child(depart_button)
	var line3 := HBoxContainer.new()
	line3.add_theme_constant_override("separation", 2)
	time.add_child(line3)
	_countdown = _flat_button("calendar-event", 11)
	_countdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.ink_button(_countdown, true)
	_countdown.pressed.connect(func() -> void: toggle_popup("calendar", _countdown, false, _calendar_popup))
	line3.add_child(_countdown)
	line3.add_child(_orders_button)
	map_button = _icon_button("map-2", "밤의 땅 지도 [M]: 오늘 밤 갈 곳을 미리 보기")
	map_button.name = "MapButton"
	map_button.text = "지도 (M)"
	map_button.add_theme_font_size_override("font_size", 13)
	map_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	map_button.visible = false
	map_button.pressed.connect(func() -> void: TownWindows.open_day_map(scene))
	line3.add_child(map_button)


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
	_log_toggle.add_theme_font_size_override("font_size", 13)
	_log_toggle.pressed.connect(func() -> void:
		scene.set_pref("log_open", not scene.pref("log_open", true))
		refresh())
	log_box.add_child(_log_toggle)
	_log_button = Button.new()
	_log_button.flat = true
	_log_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_log_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_log_button.clip_text = true
	_log_button.custom_minimum_size = Vector2(220, 0)
	_log_button.add_theme_font_size_override("font_size", 13)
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
	for entry: Array in [["demolish", "bulldozer", "철거", ""]]:  # 선택 버튼 없음 (C-180: 늘 기본, 오른쪽 클릭 · Esc)
		var id: String = entry[0]
		var button := _tool_button(tool_row, entry[1], entry[2], entry[3])
		button.toggle_mode = true
		button.pressed.connect(func() -> void: scene.pick_tool(id))
		tool_buttons[id] = button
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
	residents.pressed.connect(func() -> void: scene.open_residents(""))
	var companions := _tool_button(manage_row, "sword", "동료", "동료 · 관리인 목록 (6)")
	companions.pressed.connect(func() -> void: scene.open_people("hunter"))
	var dispatch := _tool_button(manage_row, "route", "파견", "낮 파견 (아직 없음 — 연결 단계)")
	dispatch.disabled = true
	var directive := _tool_button(manage_row, "clipboard-list", "지침", "집사 지침: 낮 사건을 세바스가 이 경향대로 처리")
	directive.pressed.connect(func() -> void: toggle_popup("directive", directive, true, _directive_popup))
	tool_buttons["directive"] = directive
	var menu := _tool_button(manage_row, "menu-2", "메뉴", "설정 · 저장 · 나가기")
	menu.pressed.connect(open_menu)
	popup = PanelContainer.new()
	popup.theme = CozyTheme.theme()  # 사건 기록 · 집사 지침 · 달력: 밝은 종이 (C-217)
	popup.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	popup.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	popup.visible = false
	popup.z_index = 10
	scene.ui_root.add_child(popup)  # 지도 위 UI 층 (C-006)
	return tools


# ── 채우기 ────────────────────────────────────────────

func refresh() -> void:
	_refresh_people()
	_refresh_resources()
	_refresh_drops()
	_refresh_time()
	_refresh_tools()
	var log_open: bool = scene.pref("log_open", true)
	_log_toggle.text = "%s 사건 기록 (%d)" % ["▾" if log_open else "▸", scene.event_lines.size()]
	_log_button.visible = log_open
	_log_button.text = "\n".join(scene.event_lines.slice(maxi(scene.event_lines.size() - 5, 0))) if not scene.event_lines.is_empty() else "(아직 없음)"
	_refresh_status()
	_refresh_states()
	if popup.visible and popup_key != "":  # 떠 있는 창의 숫자도 새로
		_fill_popup()


## ① 영지민 패널 3줄 + 경고
func _refresh_people() -> void:
	var book: ResidentBook = _t.book
	people_rows[0].text = "행복 %d │ 영지민 %d" % [_t.happiness, book.population()]
	people_rows[0].tooltip_text = "영지민 기분 평균 (포로는 지하 감옥)\n%s\n누르면 영지민 목록" % _mood_top3()
	_scale_bar.value = _t.rule_scale
	_scale_label.text = "%+d %s" % [_t.rule_scale, _t.secret.scale_name()]
	var scale_tip: String = "통치 저울 %+d · %s (− 공포 · + 자애, %s)\n%s\n%s" % [_t.rule_scale, _t.secret.scale_name(), _t.secret.drift_text(), _t.secret.scale_text(), _t.secret.scale_next_text()]
	_scale_bar.tooltip_text = scale_tip
	_scale_label.tooltip_text = scale_tip
	(_scale_bar.get_parent() as Control).tooltip_text = scale_tip
	var homeless: int = book.homeless().size()
	var room: int = _t.housing()
	var hearts: int = 0  # 연인 · 부부가 같은 집에 사는 쌍 (C-256)
	if _t.life != null:
		for pair: Array in _t.life.bond_pairs():
			var x: Dictionary = book.by_id(int(pair[0]))
			if _t.life.bond_of(int(x.id)).kind != "crush" and int(x.home) != 0 and int(x.home) == int(book.by_id(int(pair[1])).home):
				hearts += 1
	people_rows[1].text = "정원 %d · 빈자리 %d · 집없음 %d%s" % [room, _t.free_adult_beds(), homeless, " · ♥%d" % hearts if hearts > 0 else ""]
	people_rows[1].add_theme_color_override("font_color", Color(1.0, 0.4, 0.4) if homeless > 0 else Color.WHITE)
	people_rows[1].tooltip_text = "정원 = 집마다 어른 자리의 합 (1인용 1 · 2인용 2 · 여관 4 / 6 / 8 · 최고급 4)\n집이 없으면 갈림길에서 노숙 (잠 회복 −%d/시간 · 기분 %d)\n누르면 집 없는 영지민만" % [
		_t.rules.sleep_rough, _t.rules.mood_values.slept_rough]
	# 일 = 건물 칸 (residents.md 7-1, C-052). 노는 영지민 = 칸 없음 + 반경에 할 일이 떨어진 채집 칸.
	var count: Dictionary = {"build": 0, "gather": 0, "food": 0, "cook": 0, "tax": 0, "owner": 0, "idle": 0}
	var idle: Array[Dictionary] = _t.idle_people()
	var eating: int = 0
	for p in book.people:
		if _t.logistics.eating(int(p.id)):  # 밥 먹으러 간 사람은 칸에 안 셈 (C-024 정한 것 ①)
			eating += 1
			continue
		count[p.job] = int(count.get(p.job, 0)) + 1
	people_rows[2].text = "건축공 %d · 채집 %d · 식량 %d · 주인 %d · 노는 영지민 %d%s" % [
		count.build, count.gather, count.food, count.cook + count.tax + count.owner, idle.size(), " · 밥 %d" % eating if eating > 0 else ""]
	people_rows[2].tooltip_text = "일 = 건물 칸 (건물 창 빈 칸 「+」 · 상태창 「일터」에서 앉힘 · 자애 +30↑이면 노는 사람이 스스로 앉음)\n건축공: 건축소 칸, 공사 · 재료 나르기 (지금 짓는 사람 %d명 — 건축공이 없으면 노는 영지민이 지음)\n채집: 벌목장 · 채석장 · 채집꾼 칸\n식량: 사냥막 · 농장 … 칸 · 주인: 식당 · 장부소 … (주인이 없으면 멈춤)\n노는 영지민: 칸 없음 · 할 일이 떨어짐\n밤 근무 %d명\n누르면 일별로 늘어선 영지민 목록" % [_t.builders(),
		book.people.filter(func(p: Dictionary) -> bool: return String(p.get("shift", "day")) in ["night", "both"]).size()]
	var w: Dictionary = WorkReport.resident_warnings(_t)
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
## 아직 쓸 일이 없는 칸은 숨기고, 처음 손에 들어오거나 쓰이는 날 나타남 (그때 한 번 반짝). 한 번 보인 칸은 계속 보임
var _open_cells: Dictionary = {}


func _open_cell(key: String, panel: Control, on: bool) -> void:
	if _open_cells.get(key, false):
		return
	var first: bool = not _open_cells.has(key)
	_open_cells[key] = on
	panel.visible = on
	if on and not first and panel.is_inside_tree():
		panel.modulate = Color(1.6, 1.5, 1.1)
		panel.create_tween().tween_property(panel, "modulate", Color.WHITE, 0.9)


func _refresh_resources() -> void:
	var cap: int = _t.blood_cap()
	var blood: Dictionary = _cells.blood
	blood.value.text = "%d/%d" % [_t.blood, cap]
	(blood.sub as ProgressBar).max_value = cap
	(blood.sub as ProgressBar).value = _t.blood
	blood.panel.tooltip_text = "피 %d / %d" % [_t.blood, cap]  # 툴팁은 「있는 것 / 넣을 수 있는 것」만 (2026-12-08), 자세한 건 누르면
	_cells.gold.value.text = str(_t.gold)
	_cells.gold.panel.tooltip_text = "금화 %d" % _t.gold + _t.logistics.bound_line("gold") + "\n누르면 금고 창"
	var lg: Logistics = _t.logistics
	for group: String in ["wood", "stone", "metal"]:  # 묶음 합계 (C-079), 안이 하나라도 가득이면 주황, 다 숨김이면 흐림
		var cell: Dictionary = _cells[group]
		var full: bool = lg.group_rows(group).any(func(res: String) -> bool: return lg.stock(res) >= lg.capacity(res))
		cell.value.text = str(lg.group_total(group))
		(cell.value as Label).add_theme_color_override("font_color", CozyTheme.FULL if full else CozyTheme.INK)
		cell.panel.modulate.a = 0.45 if lg.group_empty(group) else 1.0
		var parts: PackedStringArray = []
		for res: String in lg.group_rows(group):
			parts.append("%s %d" % [Goods.title(res), lg.stock(res)])
		cell.panel.tooltip_text = "%s %d%s — 누르면 펼침" % [Logistics.GROUP_NAMES[group], lg.group_total(group), " (%s)" % " · ".join(parts) if not parts.is_empty() else " (아직 없음)"]
		var tied: int = 0
		for res: String in lg.group_items(group):
			tied += _t.pending_need_total(res)
		if tied > 0:  # 기다리는 예비 현장에 필요한 양 (C-116)
			cell.panel.tooltip_text += "\n기다리는 현장에 필요 %d" % tied
	for group: String in _cells:
		_open_cell(group, _cells[group].panel, group in ["blood", "gold", "wood", "food"] or (_t.logistics.group_total(group) > 0 and _t.day >= 2) or _t.day >= 5)
	var tidy: bool = _t.day >= CALM_FROM_DAY
	var spread: bool = scene.pref("materials_open", false)
	materials_cell.visible = tidy
	var sum: int = 0
	var each: PackedStringArray = []
	for group: String in MATERIALS:
		sum += lg.group_total(group)
		each.append("%s %d" % [Logistics.GROUP_NAMES.get(group, group), lg.group_total(group)])
		_cells[group].panel.visible = (spread or not tidy) and bool(_open_cells.get(group, false))
	(materials_cell.get_meta("value") as Label).text = "◂" if spread else "재료 %d ▸" % sum
	materials_cell.tooltip_text = " · ".join(each) + "\n누르면 칸이 " + ("접힘" if spread else "펴짐")
	var edible: int = _t.edible()
	_cells.food.value.text = str(edible)
	(_cells.food.value as Label).add_theme_color_override("font_color", CozyTheme.BAD if _t.food_short() else CozyTheme.INK)
	_cells.food.panel.tooltip_text = food_tooltip()
	var folk: int = _t.book.people.size()
	var mates: int = _t.hunters.size()  # 동료도 사람 수에 (C-248). 승급 · 세금은 영지민만
	(people_cell.get_meta("value") as Label).text = str(folk + mates)
	people_cell.tooltip_text = "사람 %d명 (영지민 %d · 동료 %d) — 누르면 영지민 · 동료 · 관리인 창 (2 · 동료는 6)" % [folk + mates, folk, mates]


## 자원 바 칸 하나를 붉게 n번 깜빡임 (C-150: 1일 18:00 첫 식사 때 피 칸). 칸이 없으면 아무것도 안 함
func flash_cell(key: String, times: int = 3) -> void:
	if not _cells.has(key):
		return
	var panel: Control = _cells[key].panel
	var tween: Tween = panel.create_tween()
	for i in times:
		tween.tween_property(panel, "modulate", Color(1.0, 0.35, 0.35), 0.18)
		tween.tween_property(panel, "modulate", Color.WHITE, 0.18)


## 「+n」 알림이 뜰 자원 바 칸 (C-079): 그 자원의 묶음 칸 (판자 → 나무류, 철광석 → 금속류, 과일 · 곡식 · 빵 → 식량). 없으면 ""
func gain_cell(res: String) -> String:
	var group: String = _t.logistics.group_of(res)
	return group if _cells.has(group) else ""


## 식당 요리 종류별 합 (식당 건물 전부): "귀리죽 8 · 구운 생선 4"
func _canteen_dishes_text() -> String:
	var kitchen: Kitchen = _t.kitchen
	var sum: Dictionary = {}
	for uid: int in kitchen.dishes:
		if kitchen.kind_of(uid) != "canteen":
			continue
		for id: String in kitchen.dishes[uid]:
			sum[id] = int(sum.get(id, 0)) + int(kitchen.dishes[uid][id])
	var parts: PackedStringArray = []
	for id: String in sum:
		if int(sum[id]) > 0:
			parts.append("%s %d" % [kitchen.dish_name(id), int(sum[id])])
	return " · ".join(parts)


## 재료 줄 (과일 빼고, 훈제 고기는 0이면 안 보임): "곡식 10 · 밀가루 2 · 생선 3 · 고기 0" / 다 0이면 "재료 없음"
func _ingredients_line() -> String:
	var parts: PackedStringArray = []
	var any: bool = false
	for res: String in FOOD_INGREDIENTS:
		var n: int = _t.logistics.stock(res)
		if res == "smoked" and n == 0:
			continue
		any = any or n > 0
		parts.append("%s %d" % [String(_t.rules.ingredient_names.get(res, res)), n])
	return " · ".join(parts) if any else "재료 없음"


## 식량 칸 툴팁 (C-067 3장): 바로 먹을 것 (식당 요리 · 빵집 빵 · 세바스의 빵 · 과일) · 재료 · 하루에 먹는 양
func food_tooltip() -> String:
	var kitchen: Kitchen = _t.kitchen
	var edible: int = _t.edible()
	var lines: PackedStringArray = ["식량 %d — 바로 먹을 수 있는 것" % edible]
	var fruit: int = _t.logistics.stock("fruit")
	if edible == 0:
		lines.append("  먹을 게 없어요. 식당이나 채집꾼 오두막에 사람을 앉혀 보세요")
	else:
		var canteen: int = kitchen.total_kind("canteen")
		if canteen > 0:
			var kinds: String = _canteen_dishes_text()
			lines.append("  식당 요리 %d인분%s" % [canteen, ": " + kinds if kinds != "" else ""])
		if kitchen.total_kind("bread") > 0:
			lines.append("  빵집 빵 %d인분" % kitchen.total_kind("bread"))
		if kitchen.total_kind("") > 0:
			lines.append("  영주 집 세바스의 빵 %d인분" % kitchen.total_kind(""))
	if fruit > 0 or (edible > 0 and _t.count_built("forager_hut") > 0):
		lines.append("  과일 %d / %d (따고 3일 지나면 상함)" % [fruit, _t.logistics.capacity("fruit")])
	lines.append("재료 (요리사가 씀): " + _ingredients_line())
	lines.append("하루에 먹는 양 약 %d" % _t.food_need())
	if _t.food_short():
		lines.append(WorkReport.food_short_text(_t))
	return "\n".join(lines)
## 보관 건물에 짐이 들어올 때 자원 칸 위로 "+2 나무"가 떠오름 (C-009). 같은 자원은 0.4초 안이면 합침
func show_gains(list: Array[Dictionary]) -> void:
	var sums: Dictionary = {}
	for d in list:
		sums[d.res] = int(sums.get(d.res, 0)) + int(d.n)
	for res: String in sums:
		var cell_key: String = gain_cell(res)  # 묶음 칸 (C-067)
		if cell_key == "":
			continue
		var panel: Control = _cells[cell_key].panel
		var row: Control = (_drops[cell_key] as Control).find_child("Row_" + res, true, false) if _drops.has(cell_key) else null
		if row != null:  # 펼쳐 있으면 그 줄 옆 (C-079)
			panel = row
		var label := Label.new()
		label.text = "+%d %s" % [sums[res], Goods.title(res)]
		label.add_theme_color_override("font_color", UP_COLOR)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_font_size_override("font_size", 13)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.top_level = true
		scene.add_child(label)
		label.global_position = panel.global_position + (Vector2(panel.size.x + 4, -2) if row != null else Vector2(panel.size.x * 0.5 - 20 + randf_range(-12, 12), panel.size.y))
		var tween: Tween = label.create_tween()
		tween.set_parallel(true)
		tween.tween_property(label, "global_position:y", label.global_position.y + 18.0, 1.2)
		tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.4)
		tween.chain().tween_callback(label.queue_free)


## ③ 날짜·시간 (시계는 매 프레임 tick에서)
func _refresh_time() -> void:
	_day_label.text = "%d일 · %s" % [_t.day, _t.audit.place_name()]  # C-136: 「잿불 마을」 → 감찰 B↑ 「잿불령」
	var counter: String = scene.the_run.defense.counter_text() if scene.the_run != null else ""  # 반격 예고 (C-119): 「○○ 진격까지 2일」
	_counter_label.text = "⚔ " + counter
	_counter_label.visible = counter != ""
	_day_label.tooltip_text = "%s · 영지 %d단계" % [_day_label.text, _t.stage]
	var orders: bool = scene.pref("orders_open", false) or _t.day < 2
	for row: Control in _orders_rows:
		row.visible = orders
	_orders_button.visible = _t.day >= 2
	_orders_button.text = "지침 ▴" if orders else "지침 ▾"
	_dial.custom_minimum_size = Vector2(60, 60) if orders else Vector2(44, 44)
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == scene.day_speed)
	var events: Array[Dictionary] = WorkReport.upcoming_events(_t)
	_countdown.text = "달력"  # 다가오는 큰 일이 없으면 (C-118: 달 줄 없음)
	if not events.is_empty():
		var first: Dictionary = events[0]
		_countdown.text = "%s %s" % [(first.text as String).get_slice(" ", 0), "오늘" if first.days == 0 else "까지 %d일" % first.days]
	if _t.audit.shown_days_left() >= 0:  # 감찰 D-n (C-030 · C-150 장부 대화 뒤)
		_countdown.text = "감찰 %s" % ("오늘 18:00" if _t.audit.shown_days_left() == 0 else "D-%d" % _t.audit.shown_days_left())
	_countdown.tooltip_text = "다음 큰 일 (누르면 달력)\n" + "\n".join(events.map(func(e: Dictionary) -> String: return "  %s: %s" % [e.text, "오늘" if e.days == 0 else "%d일 뒤" % e.days]))
	dawn_button.visible = EveningFlow.can_skip_to_dawn(scene)
	dawn_button.disabled = scene.to_dawn
	dawn_button.text = "넘기는 중 ▶▶" if scene.to_dawn else "새벽까지 ▶▶"
	map_button.visible = scene.the_run != null and scene.the_run.day_map_open()


## ⑥ 도구 바: 지금 도구 표시, 잠긴 묶음 흐리게
func _refresh_tools() -> void:
	var mode_tool: String = ["select", "build", "", "", "demolish", "road", ""][scene.tool_mode]  # MOVE (C-072)는 도구 바에 없음
	for id: String in ["select", "demolish", "road"]:
		if not tool_buttons.has(id):
			continue
		var button: Button = tool_buttons[id]
		button.set_pressed_no_signal(id == mode_tool)
		button.disabled = scene.day_done and id != "select"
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
					open = open or (data.unlock_stage <= _t.stage and _t.unlocks.is_open(data.id))  # 열림 사슬 (C-148)
		button.tooltip_text = "%s: %s" % [g.label, ", ".join(names) if not names.is_empty() else "없음"]
		button.modulate = Color.WHITE if open else Color(1, 1, 1, 0.4)
		button.disabled = scene.day_done
		button.set_pressed_no_signal(popup_key == "group:" + g.id)


## 근무 줄 글 (C-116): 「근무 06:00 ~ 22:00」 + 아래 「남은 2:15」, 근무가 끝나면 「잠 · 06:00까지」. clock = 화면 시계 분 (06:00 = 360)
func work_text(clock: float) -> String:
	var end: int = DAY_START + _t.work_end()
	var head: String = "근무 06:00 ~ %02d:%02d" % [end / 60 % 24, end % 60]
	var left: int = ceili(float(end) - clock)
	if left <= 0 or _t.minute >= _t.work_end():
		return head + "\n잠 · 06:00까지"
	return head + "\n남은 %d:%02d" % [left / 60, left % 60]


## 매 프레임: 시계 + 피가 넘칠 때 깜빡임
func tick(delta: float) -> void:
	var minute: int = int(scene.minute)
	var to_dusk: bool = scene.to_dusk or EveningFlow.can_skip_to_dusk(scene)  # 창 · 안내가 뜨고 닫힐 때 바로 따라가게 매 프레임
	if to_dusk != dusk_button.visible or scene.to_dusk != dusk_button.disabled:
		dusk_button.visible = to_dusk
		dusk_button.disabled = scene.to_dusk
		dusk_button.text = "넘기는 중 ▶▶" if scene.to_dusk else "저녁까지 ▶▶"
	var depart: bool = scene.departure_shown() and not scene.to_dawn and not scene.leaving
	if depart != depart_button.visible:  # 「출정 가능 ›」 (C-253): 새로 보일 때 한 번 밝게 3번 깜빡임
		depart_button.visible = depart
		if depart:
			var tween: Tween = depart_button.create_tween()
			for i in 3:
				tween.tween_property(depart_button, "modulate", Color(1.25, 1.2, 1.0), 0.18)
				tween.tween_property(depart_button, "modulate", Color.WHITE, 0.18)
	# 18:00 전은 해 질 녘까지, 18:00 뒤는 새벽까지 (C-068). 사냥 없는 날은 근무가 끝나 잠드는 시각 (C-039)
	var end: int = DAY_END
	var end_name: String = "해 질 녘"
	if scene.the_run.manual_bedtime():
		end = int(scene.bed_minute())
		end_name = "근무 끝"
	elif _t.dusk_day == _t.day:
		end = DAY_START + TerritoryLogic.NIGHT_END
		end_name = "새벽"
	var left: int = maxi(end - minute, 0)
	_dial.minute = scene.minute
	_dial.work_end = scene.bed_minute()
	_dial.late = left <= 120 and not scene.day_done
	_dial.queue_redraw()
	_dial.tooltip_text = "%02d:%02d · %s까지 %d:%02d\n근무 06:00 ~ %02d:00 (%d시간)" % [minute / 60 % 24, minute % 60, end_name, left / 60, left % 60,
		(6 + _t.work_hours) % 24, _t.work_hours]
	_hours_label.text = work_text(scene.minute)
	var work_minutes: int = _t.work_end()
	var work_mood: int = _t.long_work_mood(work_minutes)
	var hours_tip: String = "%s\n%s: 내일 기분 %s" % [HOURS_TIP, TerritoryLogic.work_length_text(work_minutes), "−%d" % absi(work_mood) if work_mood < 0 else "그대로"]
	for item: Control in [_hours_less, _hours_more, _hours_label]:
		item.tooltip_text = hours_tip
	_hours_less.disabled = scene.day_done or not _t.can_work_hours(_t.work_hours - 1)
	_hours_more.disabled = scene.day_done or not _t.can_work_hours(_t.work_hours + 1)
	_meal_label.text = "식사 %d" % _t.meal_line
	_meal_less.disabled = scene.day_done or _t.meal_line - _t.rules.meal_line_step < _t.rules.meal_line_min
	_meal_more.disabled = scene.day_done or _t.meal_line + _t.rules.meal_line_step > _t.rules.meal_line_max
	_sleep_button.disabled = scene.day_done or not _t.can_sleep_now()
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
	if log_visible():  # 다시 채워도 왼쪽 아래 자리 그대로
		scene.layout_dock_stack()


func _place_popup() -> void:
	if not popup.visible or _popup_anchor == null:
		return
	if popup_key == "log":  # 왼쪽 아래 (C-219)
		scene.layout_dock_stack()
		return
	popup.reset_size()
	var view: Vector2 = scene.get_viewport_rect().size
	var size: Vector2 = popup.get_combined_minimum_size()
	var pos: Vector2 = _popup_anchor.global_position
	pos.y = pos.y - size.y - 4 if _popup_above else pos.y + _popup_anchor.size.y + 4
	pos.x = clampf(pos.x, 4, view.x - size.x - 4)
	pos.y = clampf(pos.y, 4, view.y - size.y - 4)
	popup.position = pos


func popup_title(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", CozyTheme.WARN)
	box.add_child(label)


func popup_line(box: VBoxContainer, text: String, color: Color = Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", CozyTheme.ink(color))  # 이 줄들은 늘 크림 바탕 창 (서재 · 작은 창) 안
	box.add_child(label)


func popup_button(box: VBoxContainer, text: String, on_press: Callable, disabled: bool = false, tip: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 13)
	button.disabled = disabled
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	box.add_child(button)
	return button


## 건물 묶음 목록: 누르면 짓기 모드
## 아직 없는 기능 자리 (흐린 버튼)
func _popup_off(box: VBoxContainer, text: String, tip: String = "") -> void:
	popup_button(box, text, _noop, true, tip)


func _noop() -> void:
	pass


func _group_popup(box: VBoxContainer, group: String) -> void:
	var g: Dictionary = GROUPS.filter(func(e: Dictionary) -> bool: return e.id == group)[0]
	popup_title(box, g.label)
	if group == "ruin":
		var ruins: Array[Dictionary] = _ruins_left()
		if ruins.is_empty():
			popup_line(box, "남은 폐허가 없어요.", DIM)
		for r in ruins:
			var ruin_id: String = r.id
			var pick := func() -> void:
				close_popup()
				scene.select_ruin(ruin_id)
			popup_button(box, "%s (잔해 뒤지기)" % r.name,
				pick, scene.day_done, "누르면 지도에서 이 폐허를 고름 (잔해 뒤지기 → 치워짐)")
		return
	for data in _all_buildings():
		if data.category != group:
			continue
		var lock: String = _t.build_lock(data.id)
		var locked: bool = data.unlock_stage > _t.stage or lock != ""
		if not _t.unlocks.is_open(data.id) and not _t.unlocks.is_next(data, _t):
			continue  # 열림 사슬 (C-148): 회색 칸은 「다음 고리」만
		var id: String = data.id
		var pick := func() -> void:
			_t.unlocks.fresh.erase(id)
			close_popup()
			scene.start_build(id)
		var time: String = "%d초 · 건축 1명" % data.build_seconds
		var button := popup_button(box, "%s  %d×%d · %s · %s%s" % [data.display_name, data.size.x, data.size.y,
			TerritoryLogic.cost_text(data.cost()), time, "  (%s)" % lock if lock != "" else ("  (영지 %d단계)" % data.unlock_stage if data.unlock_stage > _t.stage else "")],
			pick, locked or scene.day_done)
		scene.tip_on(button, "build:" + id, BuildingTip.for_build.bind(_t, data))  # 0.4초 뒤 건물 툴팁 (C-011)
		if locked:
			button.icon = icon("lock")
			button.add_theme_constant_override("icon_max_width", 14)
	if box.get_child_count() == 1:
		popup_line(box, "아직 지을 수 있는 건물이 없어요.", DIM)


# ── 자원 바 묶음 펼침 (C-079): 누른 묶음만 그 칸 바로 아래로, 여러 개 동시에 ──────────

## 열린 묶음 → 목록 창 (PanelContainer, 지도 위 UI 층). 저장하지 않음
var _drops: Dictionary = {}
## 줄을 누를 때 다음으로 갈 건물 차례: 자원 → 번호
var _row_turn: Dictionary = {}


## 묶음을 펼치거나 접음
func toggle_drop(group: String) -> void:
	if _drops.has(group):
		close_drop(group)
		return
	var panel := PanelContainer.new()
	panel.name = "ResDrop_" + group
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel.mouse_filter = Control.MOUSE_FILTER_STOP  # 목록 위에서는 지도 클릭이 안 됨
	panel.z_index = 10
	panel.add_theme_stylebox_override("panel", CozyTheme.window(7.0))
	scene.ui_root.add_child(panel)
	_drops[group] = panel
	_fill_drop(group)


func close_drop(group: String) -> void:
	if not _drops.has(group):
		return
	var panel: Control = _drops[group]
	_drops.erase(group)
	panel.queue_free()


## Esc: 열린 묶음 모두 접기
func close_drops() -> void:
	for group: String in _drops.keys():
		close_drop(group)


func drops_open() -> bool:
	return not _drops.is_empty()


## 열린 목록을 새 숫자로 (refresh마다). 줄 구성이 같으면 그 자리에서 글 · 막대 · 툴팁만 바꿈 (마우스 툴팁이 꺼지지 않게)
func _refresh_drops() -> void:
	for group: String in _drops:
		var panel: PanelContainer = _drops[group]
		var specs: Array[Dictionary] = _drop_specs(group)
		var names: PackedStringArray = []
		for spec in specs:
			names.append(String(spec.name))
		if panel.get_meta("rows", PackedStringArray()) != names:
			_fill_drop(group)
			continue
		var box: Node = panel.get_child(0)
		for spec in specs:
			var row: Control = box.get_node(NodePath(String(spec.name)))
			if spec.has("res"):
				row.tooltip_text = spec.tip
				(row.get_node("Text") as Label).text = spec.text
				var bar: ProgressBar = row.get_node_or_null("Fill")
				if bar != null:
					_paint_bar(bar, int(spec.now), int(spec.cap))


func _fill_drop(group: String) -> void:
	var panel: PanelContainer = _drops[group]
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	panel.add_child(box)
	var names: PackedStringArray = []
	for spec in _drop_specs(group):
		names.append(String(spec.name))
		if spec.has("res"):
			_drop_row(box, spec)
		else:
			_drop_text(box, spec)
	panel.set_meta("rows", names)
	var fold := Button.new()  # ▲ 손잡이: 이 묶음만 접음
	fold.name = "DropFold"
	fold.text = "▲"
	fold.flat = true
	fold.focus_mode = Control.FOCUS_NONE
	fold.add_theme_font_size_override("font_size", 13)
	fold.tooltip_text = "접기"
	CozyTheme.ink_button(fold)
	fold.pressed.connect(func() -> void: close_drop(group))
	var open_store := Button.new()  # 맨 아래 「창고 열기」 (C-140)
	open_store.name = "DropStorage"
	open_store.text = "창고 열기 (I)"
	open_store.flat = true
	open_store.focus_mode = Control.FOCUS_NONE
	open_store.add_theme_font_size_override("font_size", 13)
	CozyTheme.ink_button(open_store)
	open_store.pressed.connect(func() -> void:
		close_drop(group)
		TownWindows.open_storage(scene))
	if not group in ["blood", "gold"]:
		box.add_child(open_store)
	box.add_child(fold)
	_place_drop.call_deferred(group)


## 칸 바로 아래에 붙임 (너비 = 묶음 칸 너비, 글이 길면 늘어남)
func _place_drop(group: String) -> void:
	if not _drops.has(group):
		return
	var panel: PanelContainer = _drops[group]
	var cell: Control = _cells[group].panel
	panel.reset_size()
	var size: Vector2 = panel.get_combined_minimum_size()
	panel.size = Vector2(maxf(size.x, cell.size.x), size.y)
	panel.global_position = cell.global_position + Vector2(0, cell.size.y + 6)


## 목록 줄 명세: 자원 줄 {name, res, icon, text, now, cap, tip, color} · 글 줄 {name, text}
func _drop_specs(group: String) -> Array[Dictionary]:
	var lg: Logistics = _t.logistics
	var list: Array[Dictionary] = []
	if group == "food":
		return _food_specs()
	for res: String in lg.group_rows(group):
		list.append(_stock_spec(res, CozyTheme.INK))
	if list.is_empty():
		list.append({"name": "Empty", "text": "아직 없음"})
	return list


func _stock_spec(res: String, color: Color) -> Dictionary:
	var lg: Logistics = _t.logistics
	return {"name": "Row_" + res, "res": res, "icon": res, "text": "%s %d" % [Goods.title(res), lg.stock(res)],
		"now": lg.stock(res), "cap": lg.capacity(res), "tip": lg.row_tip(res), "color": color}


## 식량 묶음 (C-067 · C-079): 먹을 것 (식당 요리 종류별 · 빵집 빵 · 세바스의 빵 · 과일) / 얇은 줄 / 재료 (회색)
func _food_specs() -> Array[Dictionary]:
	var kitchen: Kitchen = _t.kitchen
	var lg: Logistics = _t.logistics
	var list: Array[Dictionary] = []
	var sums: Dictionary = _canteen_dish_sums()
	for id: String in sums:
		var n: int = int(sums[id])
		list.append({"name": "Row_dish_" + id, "res": "dishes", "icon": "food", "text": "%s %d" % [kitchen.dish_name(id), n], "now": n, "cap": -1,
			"tip": "식당 요리 %s %d인분" % [kitchen.dish_name(id), n], "color": CozyTheme.INK})
	if _t.count_built("bakery") > 0 or kitchen.total_kind("bread") > 0:
		var n: int = kitchen.total_kind("bread")
		list.append({"name": "Row_bread", "res": "bread", "icon": "food", "text": "빵 %d" % n, "now": n, "cap": -1, "tip": "빵집 빵 %d인분" % n, "color": CozyTheme.INK})
	if kitchen.total_kind("") > 0:
		var n: int = kitchen.total_kind("")
		list.append({"name": "Row_castle_bread", "res": "", "icon": "food", "text": "세바스의 빵 %d" % n, "now": n, "cap": -1, "tip": "영주 집 세바스의 빵 %d인분" % n, "color": CozyTheme.INK})
	if lg.seen.has("fruit") or lg.stock("fruit") > 0:
		list.append(_stock_spec("fruit", CozyTheme.INK))
	if list.is_empty():
		list.append({"name": "Empty", "text": "먹을 것 없음"})
	var rows: Array[String] = FOOD_INGREDIENTS.filter(func(res: String) -> bool: return lg.seen.has(res) or lg.stock(res) > 0)
	if not rows.is_empty():
		list.append({"name": "Ingredients", "text": "── 재료 ──"})
		for res: String in rows:
			list.append(_stock_spec(res, CozyTheme.INK2))
	return list


## 식당 요리 종류별 합 (식당 건물 전부): {요리 id: 인분}
func _canteen_dish_sums() -> Dictionary:
	var kitchen: Kitchen = _t.kitchen
	var sum: Dictionary = {}
	for uid: int in kitchen.dishes:
		if kitchen.kind_of(uid) != "canteen":
			continue
		for id: String in kitchen.dishes[uid]:
			if int(kitchen.dishes[uid][id]) > 0:
				sum[id] = int(sum.get(id, 0)) + int(kitchen.dishes[uid][id])
	return sum


## 목록 한 줄: 아이콘 · 글 · 오른쪽 작은 세로 막대 (지금 / 상한, 90%↑ 주황 · 상한 빨강, 상한 없으면 막대 없음).
## 마우스 = 툴팁, 누르면 그 자원을 만드는 건물로 카메라 (여럿이면 차례로)
func _drop_row(box: VBoxContainer, spec: Dictionary) -> void:
	var res: String = spec.res
	var row := HBoxContainer.new()
	row.name = spec.name
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = spec.tip
	if res != "" and not _t.logistics.producers(res).is_empty():
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_go_producer(res)
			row.accept_event())
	box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = _row_icon(String(spec.icon))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(16, 16)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var label := Label.new()
	label.name = "Text"
	label.text = spec.text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", spec.color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	if int(spec.cap) <= 0:
		return
	var bar := ProgressBar.new()
	bar.name = "Fill"
	bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(5, 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = CozyTheme.LINE
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	_paint_bar(bar, int(spec.now), int(spec.cap))
	row.add_child(bar)


## 세로 막대 채우기 · 색 (90%↑ 주황, 상한 = 빨강). 색 이름은 meta "tone" (테스트용)
func _paint_bar(bar: ProgressBar, now: int, cap: int) -> void:
	bar.max_value = cap
	bar.value = mini(now, cap)
	var tone: String = "full" if now >= cap else ("near" if now >= cap * 0.9 else "ok")
	bar.set_meta("tone", tone)
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = {"full": CozyTheme.BAD, "near": Color("f09a3e"), "ok": Color("7cbf6b")}[tone]


func _drop_text(box: VBoxContainer, spec: Dictionary) -> void:
	var label := Label.new()
	label.name = spec.name
	label.text = spec.text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", CozyTheme.INK2)
	box.add_child(label)


## 줄을 누름: 그 자원을 만드는 다 지은 건물로 카메라 (누를 때마다 다음 건물). 없으면 아무것도 안 함
func _go_producer(res: String) -> void:
	var list: Array[int] = _t.logistics.producers(res) if res != "" else []
	if list.is_empty():
		return
	var i: int = int(_row_turn.get(res, 0)) % list.size()
	_row_turn[res] = i + 1
	scene.grid_view.focus_cell(_t.center_of(_t.by_uid(list[i])))


## ⑤ 성 메뉴
func _castle_popup(box: VBoxContainer) -> void:
	var castle: CastleLogic = _t.castle
	popup_title(box, "영주 집")
	popup_button(box, "영주 집 정보 · 식사", func() -> void:
		close_popup()
		scene.select_castle())
	if _t.research.open:  # 지하실 (C-154): 감옥 · 연구대
		popup_button(box, "지하실 (포로 %d/%d)" % [castle.prisoners.size(), castle.prison_cells()], func() -> void:
			close_popup()
			scene.enter_cellar())
	# C-022: 피의 서약 버튼 없앰 (구울 · 혈족 없음)
	_awaken_button(box)
	_popup_off(box, "라이벌 정보판 (아직 없음)")
	_popup_off(box, "카드 보관함 (아직 없음)")
	var ritual_block: String = BuildingLevels.stage_up_block_reason(_t)
	var ritual: Button = popup_button(box, "승급 의식 — %s" % BuildingLevels.stage_up_text(_t), func() -> void:
		close_popup()
		scene.do_stage_up(), ritual_block != "", ritual_block if ritual_block != "" else "피 · 금화를 쓰고 영지 단계 +1: 피 상한 +100 · 다음 건물 · 영주 식사가 늘어남")
	ritual.name = "StageUp"


## 영주 각성 (C-050): 피 60 → 100 → 150 차례로, 1막 최대 3번. 하는 곳은 지하실 피의 제단 (C-201) — 여기선 그리로 데려감
func _awaken_button(box: VBoxContainer) -> void:
	var run: RunState = scene.the_run
	if run == null:
		return
	if run.awaken_cost() == 0:
		_popup_off(box, "영주 각성 3/3 (다 함)", "최대 HP +20% · 스킬 칸 +1 · 갈증이 더 일찍")
		return
	var next: String = RunState.AWAKEN_TEXT[run.awakening]
	var reason: String = run.awaken_block_reason()
	var button: Button = popup_button(box, "영주 각성 %d/3 — 피 %d: %s" % [run.awakening, run.awaken_cost(), next], func() -> void:
		close_popup()
		TownWindows.open_altar(scene), _t.research.facility_level("altar") == 0, reason if reason != "" else "지하실 피의 제단으로 (피를 써서 영주가 강해집니다)")
	button.name = "Awaken"


## 집사 지침 (day-events.md 1장)
func _directive_popup(box: VBoxContainer) -> void:
	popup_title(box, "집사 지침: %s" % TerritoryLogic.DIRECTIVES.get(_t.directive, "(안 고름)"))
	popup_line(box, "낮 사건을 세바스가 이 경향대로 처리해요.", DIM)
	if _t.feature_lock() != "":
		popup_line(box, "세바스: 감찰관이 다녀간 뒤에. 그때까지 사건은 아가씨가 직접 고르시죠. (%s)" % _t.feature_lock(), DOWN_COLOR)
	for id: String in TerritoryLogic.DIRECTIVES:
		var choose := func() -> void:
			_t.set_directive(id)
			scene.add_event("집사 지침: " + TerritoryLogic.DIRECTIVES[id])
			close_popup()
			scene.refresh()
		var button := popup_button(box, TerritoryLogic.DIRECTIVES[id], choose, scene.day_done or _t.feature_lock() != "")
		button.toggle_mode = true
		button.set_pressed_no_signal(_t.directive == id)


## ≡ · Esc = 일시정지 메뉴 (C-207). 영지에만 있는 것 (사건 기록 · 집사 지침 · 서재)은 메뉴 맨 아래 작은 버튼 줄로
func open_menu() -> void:
	close_popup()
	var links: Array = [
		["사건 기록", open_log, "MenuLog"],
		["집사 지침%s" % (" !" if _t.directive == "" and _t.feature_lock() == "" else ""), func() -> void: toggle_popup("directive", _menu_anchor, false, _directive_popup), "DirectiveButton"],
		["서재%s" % (" ●" if _t.life.unread else ""), func() -> void: scene.tabs.open("library"), "MenuLibrary"],
	]
	var minute: int = int(scene.minute)
	PauseMenu.open("territory", "제 %d일차 · %02d:%02d" % [_t.day, minute / 60 % 24, minute % 60], {
		"links": links, "on_change": scene.refresh,
		"save_block": "하루를 닫는 중이라 잠시 뒤에 저장할 수 있어요" if scene.day_done else ""})


## 사건 기록은 왼쪽 아래에 (C-219). 왼쪽을 쓰는 서재 창 · 영주 메뉴는 접음
func open_log() -> void:
	if scene.tabs.active == "library":
		scene.tabs.toggle("")
	if scene.lord_menu.is_open():
		scene.lord_menu.close()
	toggle_popup("log", _menu_anchor, false, _log_popup)


func log_visible() -> bool:
	return popup.visible and popup_key == "log"


## 사건 기록 창을 왼쪽 아래에 놓음 (C-219): 밑변 = bottom, 위는 top 아래까지. 자리가 낮으면 목록을 줄여 스크롤
func place_log(top: float, bottom: float) -> Rect2:
	var scroll: ScrollContainer = popup.find_child("LogScroll", true, false)
	var want: float = scroll.get_meta("full_height")
	var frame: float = popup.get_combined_minimum_size().y - scroll.custom_minimum_size.y
	scroll.custom_minimum_size.y = clampf(bottom - top - frame, minf(LOG_MIN_HEIGHT, want), want)
	popup.size = popup.get_combined_minimum_size()
	popup.position = Vector2(LOG_MARGIN, bottom - popup.size.y).round()
	return Rect2(popup.position, popup.size)


## ④ 오늘 전체 기록
func _log_popup(box: VBoxContainer) -> void:
	popup_title(box, "오늘의 기록 (%d일)" % _t.day)
	var scroll := ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tall: float = 0.0
	scroll.add_child(list)
	if scene.event_lines.is_empty():
		var empty := Label.new()
		empty.text = "아직 아무 일도 없었어요."
		list.add_child(empty)
	for line: String in scene.event_lines:
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 13)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = LOG_TEXT_W
		list.add_child(label)
		tall += label.get_theme_font("font").get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, LOG_TEXT_W, 13).y + 4.0
	scroll.custom_minimum_size = Vector2(LOG_TEXT_W + 16.0, clampf(tall, 24.0, 300.0))
	scroll.set_meta("full_height", scroll.custom_minimum_size.y)


func _calendar_popup(box: VBoxContainer) -> void:
	popup_title(box, "달력 (%d일)" % _t.day)
	for e in WorkReport.upcoming_events(_t):
		popup_line(box, "%s: %s" % [e.text, "오늘" if e.days == 0 else "%d일 (%d일 뒤)" % [_t.day + e.days, e.days]])


# ── 일자리 목록 (① 3줄째 펼침, C-006 3장) ────────────

## 「일 현황」 칸 (screens.md ⑧-1, C-020 9-2): 0이 아닌 줄만, 다 0이면 "모두 일하는 중 ✔". 누르면 그 사람들 · 그 건물로 (다시 누르면 다음)
func _refresh_status() -> void:
	for child in _status_box.get_children():
		_status_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = WorkReport.work_status(_t)
	if rows.is_empty():
		var done := Label.new()
		done.text = "모두 일하는 중 ✔"
		done.add_theme_font_size_override("font_size", 13)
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
		button.tooltip_text = {"idle": "건물 칸에 앉지 않은 영지민 (반경에 할 일이 떨어진 채집 칸 포함) → 누르면 빈 칸이 있는 건물로 차례로",
			"no_builder": "짓는 사람이 없음 (건축공 · 노는 영지민 · 쉬는 근무 영지민이 없음) → 건축소를 짓거나 칸을 비우기",
			"no_owner": "주인이 없어 멈춘 건물 → 누르면 그 건물 (빈 칸 「+」)", "empty_gather": "채집 칸이 빈 벌목장 · 채석장 → 누르면 차례로",
			"empty_food": "식량 칸이 빈 사냥막 · 농장 … → 누르면 차례로", "waiting": "재료가 다 모였는데 건축공을 기다리는 현장 → 누르면 차례로",
			"blueprint": "예비 현장: 재료 · 금화가 모자라 기다림 (창고에 다 모이면 놓은 순서대로 한꺼번에 차감) → 누르면 차례로"}.get(w.id, "")
		button.pressed.connect(scene.on_warning.bind(w))
		line.add_child(button)
		_status_box.add_child(line)


## ②-1 영지 상태 3칸 숫자 · 색 · 툴팁 (screens.md ⑧-1)
func _refresh_states() -> void:
	var book: ResidentBook = _t.book
	var values: Dictionary = {"suspicion": _t.suspicion, "fatigue": book.average_fatigue(), "satiety": book.average_satiety()}
	for key: String in _state_cells:
		var cell: Dictionary = _state_cells[key]
		if key == "suspicion":  # 공공연한 비밀 뒤엔 이름이 「소문」 (C-050, 게이지는 계속)
			cell.title = _t.secret.gauge_name()
		var v: int = int(values[key])
		_open_cell("state:" + key, cell.panel, key == "suspicion" or _t.day >= 2 or v >= 40 and key == "fatigue")
		cell.value.text = str(v) if key != "suspicion" else "%d %s" % [v, _t.secret.stage_name()]
		var color: Color
		match key:
			"suspicion":
				color = CozyTheme.GOOD if v < 30 else (CozyTheme.WARN if v <= 50 else CozyTheme.BAD)
			"fatigue":
				color = CozyTheme.GOOD if v < 30 else (CozyTheme.WARN if v < 50 else CozyTheme.BAD)
			_:
				color = CozyTheme.GOOD if v >= 50 else (CozyTheme.WARN if v >= 30 else CozyTheme.BAD)
		(cell.value as Label).add_theme_color_override("font_color", color)
		cell.panel.tooltip_text = "%s %d / 100" % [cell.title, v]  # 숫자만 (2026-12-08)
		if key == "suspicion":  # 의심 10구간 (C-161): 지금 구간 효과 + 다음 구간까지 · 눈금 다시 그림
			cell.panel.tooltip_text = _t.secret.band_tooltip()
			(cell.ticks as Control).queue_redraw()
	var room: bool = not (_t.day >= CALM_FROM_DAY and scene.pref("materials_open", false))  # 재료를 펴면 피로 · 포만은 잠깐 자리를 내줌 (줄이 화면 밖으로 안 밀리게)
	for key: String in ["fatigue", "satiety"]:
		(_state_cells[key].panel as Control).visible = room and bool(_open_cells.get("state:" + key, false))


## ②-1 한 칸: 아이콘 + 숫자, 보기 전용 (툴팁 「피로 12 / 100」)
func _state_cell(parent: Container, key: String) -> void:
	var cell: VBoxContainer = _icon_cell(parent, PixelArt.icon(key), {"suspicion": CozyTheme.LILAC, "fatigue": CozyTheme.SKY}.get(key, CozyTheme.MINT))
	var ticks: Control = null
	if key == "suspicion":
		cell.name = "SuspicionChip"
		ticks = Control.new()  # 눈금 10개 (C-161): 지금 구간까지 채움
		ticks.name = "SuspicionTicks"
		ticks.custom_minimum_size = Vector2(44, 4)
		ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ticks.draw.connect(_draw_band_ticks.bind(ticks))
		cell.add_child(ticks)
	_state_cells[key] = {"panel": cell, "value": cell.get_meta("value"), "ticks": ticks, "title": {"suspicion": "의심", "fatigue": "피로", "satiety": "포만"}[key]}


## 의심 게이지 눈금 10칸: 지난 구간은 채움 (평온 초록 · 소문 노랑 · 감시 주황 · 수배 빨강), 지금 구간은 진한 테
func _draw_band_ticks(c: Control) -> void:
	if _t == null:
		return
	var b: int = _t.secret.band()
	var w: float = c.size.x / 10.0
	for i in 10:
		var rect := Rect2(i * w + 0.5, 0, w - 1.0, c.size.y)
		var col: Color = CozyTheme.GOOD if i < 3 else (CozyTheme.WARN if i < 6 else (CozyTheme.FULL if i < 8 else CozyTheme.BAD))
		c.draw_rect(rect, col if i < b or b >= 10 else Color(col, 0.25))
		if i == b:
			c.draw_rect(rect, col, false, 1.0)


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
	var style: StyleBoxTexture = CozyTheme.window()  # 밝은 종이 상자 (C-211)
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
	CozyTheme.style_button(button, CozyTheme.PAPER2, 3.0)
	CozyTheme.ink_button(button, true)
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
	label.add_theme_font_size_override("font_size", 13)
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
	button.add_theme_font_size_override("font_size", 13)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button


## 자원 칸마다 파스텔 바탕 (C-211)
const CELL_TINTS: Dictionary = {"blood": CozyTheme.PINK, "gold": CozyTheme.LEMON, "wood": CozyTheme.PEACH, "stone": CozyTheme.SKY, "metal": CozyTheme.LILAC, "food": CozyTheme.MINT}


## 자원 칸 하나 (2026-12-08): 아이콘 + 숫자만, 보기 전용 (누르는 것 없음). 툴팁은 「이름 있는 수 / 넣을 수 있는 수」
func _res_cell(parent: Container, key: String) -> void:
	var cell: VBoxContainer = _icon_cell(parent, PixelArt.icon(String(GROUP_ICONS.get(key, key))), CELL_TINTS.get(key, CozyTheme.PAPER2))
	var sub: ProgressBar = null
	if key == "blood":  # 피 상한 막대: 숫자 아래 얇게
		sub = ProgressBar.new()
		sub.show_percentage = false
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.custom_minimum_size = Vector2(0, 3)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("e0485f")
		sub.add_theme_stylebox_override("fill", fill)
		var back := StyleBoxFlat.new()
		back.bg_color = CozyTheme.PINK.darkened(0.15)
		sub.add_theme_stylebox_override("background", back)
		cell.add_child(sub)
	_cells[key] = {"value": cell.get_meta("value"), "sub": sub, "panel": cell}


## 아이콘 + 숫자 칸 하나 (자원 · 의심/피로/포만 공용, 툴팁만 받음). 글자 칸은 meta "value"
func _icon_cell(parent: Container, tex: Texture2D, tint: Color) -> VBoxContainer:
	var cell := VBoxContainer.new()
	var pill: StyleBoxTexture = CozyTheme.tile(tint, CozyTheme.edge(tint))  # 칸 바탕: 상자를 더 넣지 않고 칸이 직접 그림
	cell.draw.connect(func() -> void: cell.draw_style_box(pill, Rect2(1, 0, cell.size.x - 2, cell.size.y)))
	cell.add_theme_constant_override("separation", 0)
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.mouse_filter = Control.MOUSE_FILTER_STOP  # 툴팁
	parent.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(row)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(2, 0)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(20, 24)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(pic)
	var value := Label.new()
	value.add_theme_font_size_override("font_size", 13)
	value.add_theme_color_override("font_color", CozyTheme.INK)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	var pad2 := pad.duplicate() as Control
	pad2.custom_minimum_size = Vector2(4, 0)
	row.add_child(pad2)
	cell.set_meta("value", value)
	return cell


## 어두운 창 · 영주 동그라미가 쓰는 시계 색 (C-180 달밤의 성채, 시계 자신은 C-211부터 CozyTheme): 짙은 자두색 바탕 + 달빛 은테, 밝은 글 · 고른 것은 밝은 보라
const CLOCK_CREAM := Color(0.925, 0.9, 0.96)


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
		button.pressed.connect(func() -> void: scene.set_speed(speed))
		speeds.add_child(button)
		_speed_buttons.append(button)
	# 근무 시간: − + 「16 h」
	var hours := HBoxContainer.new()
	hours.add_theme_constant_override("separation", 4)
	_orders_rows.append(_clock_strip(hours))
	left.add_child(_orders_rows[-1])
	_hours_less = _clock_square("−", "WorkHoursLess", HOURS_TIP)
	_hours_less.pressed.connect(func() -> void: scene.change_work_hours(-1))
	hours.add_child(_hours_less)
	_hours_more = _clock_square("+", "WorkHoursMore", HOURS_TIP)
	_hours_more.pressed.connect(func() -> void: scene.change_work_hours(1))
	hours.add_child(_hours_more)
	_hours_label = Label.new()
	_hours_label.name = "WorkHoursLabel"
	_hours_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_hours_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hours_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hours_label.add_theme_font_size_override("font_size", 13)
	_hours_label.add_theme_color_override("font_color", CozyTheme.INK)
	hours.add_child(_hours_label)
	# 식사 기준 (영주 지침, C-116): 「식사 50」 [−][+] · [즉시 취침]
	var meal := HBoxContainer.new()
	meal.add_theme_constant_override("separation", 4)
	_orders_rows.append(_clock_strip(meal))
	left.add_child(_orders_rows[-1])
	var meal_tip: String = "식사 기준 (영주 지침, %d~%d): 영지민은 포만감이 이 아래로 떨어지면 하던 일을 마치고 밥 먹으러 감\n높이면 자주 먹어 덜 지침 · 낮추면 일을 덜 끊음 (영지 전체 하나)" % [_t.rules.meal_line_min, _t.rules.meal_line_max]
	_meal_less = _clock_square("−", "MealLineLess", meal_tip)
	_meal_less.pressed.connect(func() -> void: scene.change_meal_line(-1))
	meal.add_child(_meal_less)
	_meal_more = _clock_square("+", "MealLineMore", meal_tip)
	_meal_more.pressed.connect(func() -> void: scene.change_meal_line(1))
	meal.add_child(_meal_more)
	_meal_label = Label.new()
	_meal_label.name = "MealLineLabel"
	_meal_label.tooltip_text = meal_tip
	_meal_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_meal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_meal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meal_label.add_theme_font_size_override("font_size", 13)
	_meal_label.add_theme_color_override("font_color", CozyTheme.INK)
	meal.add_child(_meal_label)
	_sleep_button = _clock_square("즉시 취침", "SleepNow", "지금 모두 일을 멈추고 잠자리에 듦 (확인 창). 오늘만, 내일은 원래 근무 시간대로")
	_sleep_button.add_theme_font_size_override("font_size", 13)
	_sleep_button.pressed.connect(func() -> void: scene.ask_sleep_now())
	meal.add_child(_sleep_button)
	_dial = DayDial.new()
	_dial.name = "DayDial"
	_dial.custom_minimum_size = Vector2(60, 60)
	_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_dial)


## 둥근 도트 모서리 띠
func _clock_strip(child: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE)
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
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # 두 줄짜리 근무 칸에서도 같은 크기
	button.add_theme_font_size_override("font_size", 14)
	CozyTheme.style_button(button, CozyTheme.PEACH, 2.0)
	return button


## 속도 버튼: ‖ (일시정지) · > · >> · >>> 을 직접 그림. 고른 것은 노란 칸 (C-211)
class SpeedButton extends Button:
	var kind: int = 0

	func _draw() -> void:
		var on: bool = button_pressed
		if on:
			draw_style_box(CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD), Rect2(Vector2.ZERO, size))
		var color: Color = CozyTheme.INK if on else (CozyTheme.ROSE if is_hovered() else CozyTheme.INK2)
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


## 24시간 시계 (C-039): 정오가 위 · 자정이 아래. 둘레 띠 = 근무 시간 (06:00 ~ 근무 끝, 주황) · 잠 (보라), 바늘 = 지금.
## 가운데 아래 지금 시각. 근무 끝 2시간 전부터 바늘이 붉어짐
class DayDial extends Control:
	const NIGHT_FACE := Color("cdbcf0")
	var minute: float = 360.0
	var work_end: float = 1320.0
	var late: bool = false

	## 시각(0~1440분) → 각도 (정오 = 위)
	static func angle_of(m: float) -> float:
		return (m - 720.0) / 1440.0 * TAU - PI / 2.0

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 1.0
		draw_circle(c, r, CozyTheme.WOOD)
		draw_circle(c, r - 2.0, CozyTheme.PAPER)
		# 위 반쪽 낮빛 · 아래 반쪽 밤빛
		draw_circle(c, r - 7.0, NIGHT_FACE)
		draw_arc(c, (r - 7.0) / 2.0, PI, TAU, 16, CozyTheme.SKY, r - 7.0)
		# 둘레 띠: 잠 (전체) 위에 근무 (06:00 ~ 끝)
		var band: float = r - 4.5
		draw_arc(c, band, 0.0, TAU, 48, Color("a78bd8"), 3.0)
		var end_m: float = clampf(work_end, 360.0, 360.0 + 1440.0)
		draw_arc(c, band, angle_of(360.0), angle_of(end_m), 48, Color("f5a04a"), 3.0)
		# 눈금: 3시간마다 (00 · 06 · 12 · 18은 길게)
		for k in 8:
			var a: float = angle_of(k * 180.0)
			var dir := Vector2(cos(a), sin(a))
			var long: bool = k % 2 == 0
			draw_line(c + dir * (r - 7.0 - (4.0 if long else 2.0)), c + dir * (r - 7.0), Color(CozyTheme.INK, 0.6 if long else 0.3), 1.0)
		# 해 (정오) · 달 (자정)
		draw_circle(c + Vector2(0, -(r - 13.0)), 3.5, Color("ffb52e"))
		draw_circle(c + Vector2(0, r - 13.0), 2.5, Color("fff3b0"))
		draw_circle(c + Vector2(1.2, r - 13.8), 2.0, NIGHT_FACE)
		# 바늘
		var hand: float = angle_of(fmod(minute, 1440.0))
		var color: Color = CozyTheme.BAD if late else CozyTheme.INK
		draw_line(c, c + Vector2(cos(hand), sin(hand)) * (r - 6.0), color, 2.5)
		draw_circle(c, 3.0, CozyTheme.ROSE)
		# 지금 시각
		var font: Font = ThemeDB.fallback_font
		var text: String = "%02d:%02d" % [int(minute) / 60 % 24, int(minute) % 60]
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, c + Vector2(-w / 2.0, r * 0.62), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CozyTheme.INK)


func _row_icon(res: String) -> Texture2D:
	return PixelArt.icon(String(ROW_ICONS.get(res, res)))
