extends Control
## 영지 설계 화면 (screens.md ⑧, territory.md). 새벽: 개간·건설·동료 배치 → 낮 시작 → 집사 보고 → 해 질 녘 출발.
## 규칙은 TerritoryLogic(런이 들고 있음)에 맡기고, 여기서는 그리기·입력만. 마우스 중심 (controls.md 3장).
## 지도는 위에서 본 칸 (쿼터뷰는 그래픽 단계에서) — 칸 클릭 = 건물 선택 / 짓기 / 개간.

const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"
## 지도 칸 최대 크기 (창이 작으면 줄어듦)
const MAX_CELL: float = 30.0

const GROUND_COLORS: Dictionary = {
	".": Color(0.25, 0.27, 0.2),
	"H": Color(0.2, 0.35, 0.15),
	"M": Color(0.18, 0.14, 0.2),
	"F": Color(0.08, 0.2, 0.1),
	"R": Color(0.35, 0.34, 0.36),
	"C": Color(0.35, 0.18, 0.4),
	"X": Color(0.22, 0.2, 0.18),
}

enum Mode { SELECT, BUILD, CLEAR, GATHER, DEMOLISH }

var _run: RunState
var _t: TerritoryLogic
var _mode: Mode = Mode.SELECT
var _build_id: String = ""
var _selected_uid: int = 0
var _hover: Vector2i = Vector2i(-1, -1)

## 팀버본식 HUD (screens.md ⑧-1): 네 구석 + 자원 바 + 도구 바
var _hud: TerritoryHud
var _grid: GridView
var _side: VBoxContainer
## 아래 도구 바 (도구 · 건물 묶음 · 관리)
var _bar: HBoxContainer
## 낮 시계 (분, 06:00 = 360 → 18:00 = 1080). 1초 = 1분 (day-cycle.md 0장). 18:00이면 집사 보고
## 한 시간마다 _t.work_hour() (생산·공사·수면 1/12씩, R-09). 영지에 다시 들어오면 이미 지난 시간부터
var _minute: float = TerritoryHud.DAY_START
## 0 일시정지 · 1 1배 · 2 2배
var _speed: int = 1
## ④ 사건 기록 (오늘): "09:40 …"
var _events: Array[String] = []
## 지도 오버레이: range · mood · lodging · mana → 켜짐
var _overlays: Dictionary = {}
## 포탈 확인 창 (screens.md ⑱) · 포탈 「예」로 낮을 빨리 감았나 (보고 다음 바로 사냥 맵)
var _portal_box: PanelContainer
var _portal_after_report: bool = false
var _prompt: Label
var _report_box: VBoxContainer
## 오른쪽 위: 세바스의 할 일 (0~4일) + 집사 지침 (day-play.md 9-2, day-events.md 1장)
var _todo_box: VBoxContainer
var _day_done: bool = false
## 성을 골랐나 (성 패널)
var _castle_selected: bool = false
## 고른 폐허 id (폐허 패널, day-play.md 9-1)
var _selected_ruin: String = ""
## 오른쪽 창: "" 동료 목록 / "gear:<유닛 id>" 장비 / "workshop" 강화·속성 / "residents" 하인 목록 / "resident:<id>" 하인 상태창
## / "ghoul:<id>" 구울 / "prison" 지하 감옥 / "oath" 피의 서약 / "market" 장터 (screens.md ⑮⑰)
var _side_view: String = ""
## 하인 목록 정렬 (mood 기분 나쁜 순 · blood 혈액량 · fear 공포)과 거르기 (job·race, "" 전부)
var _resident_sort: String = "mood"
var _resident_filter: String = ""
## 피의 서약 창: 후보 전부 보기 (직접 고르기)
var _oath_all: bool = false
## 지도 위 하인 동그라미 (걷기·클릭)
var _people: PeopleLayer
var _last_result: String = ""


func _ready() -> void:
	_run = GameState.run
	if _run == null or _run.territory == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_t = _run.territory
	_minute = TerritoryHud.DAY_START + _t.hour * 60
	_t.day = _run.territory_day()
	_run.sync_companions_to_territory()
	if not _run.prologue:
		_t.castle.open_market()  # 장날이면 상인 행렬 (merchant.md)
	_t.book.assign_homes()
	_t.book.assign_jobs()
	_build_ui()
	_log("%s 아침이 밝았다." % ("0일" if _run.prologue else "%d일" % _t.day))
	for line in _t.start_day():  # 06:00 정리 (새벽 사건·일자리·아침 자원). 낮 도중 다시 들어오면 이미 했으니 빈 배열
		_log(line)
	_refresh()
	if _run.prologue and _t.buildings.is_empty():
		_show_opening()
	elif _run.dawn_pending:
		_show_dawn_report()


# ── 낮 시계 (screens.md ⑧-1 ③, controls.md 1-1) ─────

func _process(delta: float) -> void:
	if _hud == null:
		return
	# 멈추는 때: 일시정지, 새벽 보고·알현·오프닝·집사 보고 창이 떠 있는 동안 (day-cycle.md 0장)
	if not _day_done and not _report_box.visible and not _portal_box.visible and _speed > 0:
		_minute += delta * _speed
		_run_hours()
		if _minute >= TerritoryHud.DAY_END:
			_minute = TerritoryHud.DAY_END
			_start_day()
	_hud.tick(delta)


## 지난 시간만큼 낮 한 시간씩 돌림 (R-09: 생산·채집·공사·수면을 1시간마다). 마지막 시간(17:00~18:00)은 18:00 집사 보고가 돌림
func _run_hours() -> void:
	var elapsed: int = mini(int(_minute - TerritoryHud.DAY_START) / 60, TerritoryLogic.HOURS - 1)
	var changed: bool = false
	while _t.hour < elapsed:
		for line in _t.work_hour():
			_log(line)
		changed = true
	if changed:
		_refresh()


func _input(event: InputEvent) -> void:
	if _hud == null or event.is_echo():
		return
	if _portal_box.visible:  # 포탈 창: Enter = 예, Esc = 아니오 (Space는 일시정지 키라 안 받음)
		if event.is_action_pressed("ui_accept") and not event.is_action_pressed("time_pause"):
			get_viewport().set_input_as_handled()  # 먼저: 「예」면 화면이 바뀌어 뷰포트가 없어짐
			_portal_yes()
		elif event.is_action_pressed("ui_cancel"):
			_portal_box.visible = false
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("time_pause"):
		_set_speed(0 if _speed > 0 else 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("time_speed"):
		_set_speed(2 if _speed != 2 else 1)
		get_viewport().set_input_as_handled()


func _set_speed(speed: int) -> void:
	_speed = speed
	_refresh()


## 사건 기록 한 줄 (지금 시각을 앞에)
func _log(text: String) -> void:
	var m: int = int(_minute)
	_events.append("%02d:%02d %s" % [m / 60, m % 60, text])


# ── HUD가 부르는 것 ───────────────────────────────────

## 도구 바 「도구」: select · demolish · clear · gather
func _pick_tool(tool: String) -> void:
	_hud.close_popup()
	_set_mode({"select": Mode.SELECT, "demolish": Mode.DEMOLISH, "clear": Mode.CLEAR, "gather": Mode.GATHER}[tool])


func _start_build(id: String) -> void:
	_set_mode(Mode.BUILD, id)


## 오른쪽 창 열기 ("" 동료 · prison · oath · market …)
func _open_view(view: String) -> void:
	_hud.close_popup()
	_selected_uid = 0
	_castle_selected = view in ["prison", "oath", "market"]
	_selected_ruin = ""
	_side_view = view
	_last_result = ""
	_refresh()


## 하인 목록: filter "" 전부 · "homeless" 집 없음 · "job" 일자리 순 (하인 패널 3줄)
func _open_residents(filter: String) -> void:
	_resident_filter = "homeless" if filter == "homeless" else ""
	_resident_sort = "job" if filter == "job" else "mood"
	_open_view("residents")


func _select_ruin(ruin_id: String) -> void:
	_open_view("")
	_set_mode(Mode.SELECT)
	_selected_ruin = ruin_id
	_refresh()


func _select_castle() -> void:
	_open_view("")
	_castle_selected = true
	_refresh()


func _quit_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


# ── 입력 (지도 칸) ────────────────────────────────────

func _on_cell_clicked(cell: Vector2i, button: int) -> void:
	_hud.close_popup()
	if button == MOUSE_BUTTON_LEFT and _mode == Mode.SELECT and _t.map.portal_rect().has_point(cell):
		_show_portal()  # 해 질 녘에도 눌림 (screens.md ⑱)
		return
	if _day_done:
		return
	var map_size: Vector2i = _t.map.size()
	if cell.x < 0 or cell.y < 0 or cell.x >= map_size.x or cell.y >= map_size.y:
		return  # 지도 바깥
	if button == MOUSE_BUTTON_RIGHT:
		_set_mode(Mode.SELECT)
		return
	match _mode:
		Mode.BUILD:
			var reason: String = _t.place_block_reason(_build_id, cell)
			if reason != "":
				_prompt.text = "못 지음: %s" % reason
				return
			_t.place(_build_id, cell)
			_prompt.text = "%s 건설 주문 — 낮 동안 지어집니다. (오른쪽 클릭: 그만 짓기)" % TerritoryLogic.building_data(_build_id).display_name
			_log("%s 건설 주문" % TerritoryLogic.building_data(_build_id).display_name)
		Mode.CLEAR:
			var reason: String = _t.clear(cell)
			_prompt.text = "개간했다." if reason == "" else "못 함: %s" % reason
			if reason == "":
				_log("개간 (%d, %d)" % [cell.x, cell.y])
		Mode.GATHER:
			var reason: String = _t.toggle_gather_zone(cell)
			_prompt.text = "채집 구역 %d곳 (오늘 채집 일꾼 %d명)" % [_t.gather_zones.size(), _t.gather_workers()] if reason == "" else "못 함: %s" % reason
		Mode.DEMOLISH:
			var b: Dictionary = _t.building_at(cell)
			if b.is_empty():
				_prompt.text = "철거할 건물을 클릭하세요. (오른쪽 클릭: 그만)"
			else:
				var b_name: String = TerritoryLogic.building_data(b.id).display_name
				_t.demolish(b.uid)
				if _selected_uid == b.uid:
					_selected_uid = 0
				_prompt.text = "%s 철거 — 비용 50%%를 돌려받았다." % b_name
				_log("%s 철거" % b_name)
		Mode.SELECT:
			var b: Dictionary = _t.building_at(cell)
			_selected_uid = b.uid if not b.is_empty() else 0
			_castle_selected = b.is_empty() and _t.ground(cell) == "C"
			var ruin: Dictionary = _t.ruin_at(cell)
			_selected_ruin = ruin.id if not ruin.is_empty() and b.is_empty() else ""
			_side_view = ""
			if b.is_empty() and not _castle_selected:
				match _t.ground(cell):
					"X":
						_prompt.text = "빈 성의 옛 주인이 남긴 폐허예요. 싸게 수리하거나, 일꾼을 보내 잔해를 뒤질 수 있어요."
					"F", "R":
						_prompt.text = "숲·바위는 「개간」으로 치우거나(숲 나무 +3, 바위 돌 +5) 「채집 구역」으로 매일 나무·돌을 얻을 수 있어요."
					"H", "M":
						_prompt.text = "약초밭·버섯 동굴은 「채집 구역」으로 정하면 일꾼이 매일 캐 와요."
					_:
						_prompt.text = "빈 땅이에요. 아래 도구 바의 건물 묶음에서 지을 건물을 고른 뒤 여기를 클릭하세요."
	_refresh()


func _set_mode(mode: Mode, build_id: String = "") -> void:
	_mode = mode
	_build_id = build_id
	match mode:
		Mode.BUILD:
			var data: BuildingData = TerritoryLogic.building_data(build_id)
			_prompt.text = "%s: 놓을 곳을 클릭 (%d×%d). 오른쪽 클릭 = 취소" % [data.display_name, data.size.x, data.size.y]
		Mode.CLEAR:
			_prompt.text = "개간: 숲(금화 %d) · 바위(금화 %d)를 클릭. 오른쪽 클릭 = 취소" % [_t.rules.clear_forest_gold, _t.rules.clear_rock_gold]
		Mode.GATHER:
			_prompt.text = "채집 구역: 숲(나무 2)·바위(돌 1, 철 가끔)·약초밭(약초)·버섯 동굴(버섯)을 클릭해 정하기/풀기. 공사에 안 쓴 일꾼이 번호 순서대로 가요."
		Mode.DEMOLISH:
			_prompt.text = "철거: 건물을 클릭하면 바로 헐고 비용 50%를 돌려받아요. 오른쪽 클릭 = 취소"
		Mode.SELECT:
			_prompt.text = "아래 도구 바의 건물 묶음(주거·식량·재료 …)에서 지을 건물을 고르고 빈 땅(풀밭)을 클릭하세요. 지은 건물·성을 클릭하면 정보가 나와요."
	_refresh()


# ── 낮 진행 ───────────────────────────────────────────

## 18:00 → 마지막 한 시간 + 하루 한 번 일 + 집사 보고. 포탈 「예」면 남은 시간을 여기서 한꺼번에 (빨리 감기)
func _start_day() -> void:
	_day_done = true
	_minute = TerritoryHud.DAY_END
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	_log("해가 진다. 세바스의 하루 보고")
	var report: Array[String] = _run.run_day()
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "집사 세바스의 %d일 보고" % _run.territory_day()
	head.add_theme_font_size_override("font_size", 20)
	_report_box.add_child(head)
	for line in report:
		var label := Label.new()
		label.text = "· " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_box.add_child(label)
	var bonuses: Array[String] = _t.night_bonuses()
	if not bonuses.is_empty():
		var summary := Label.new()
		summary.text = "오늘 밤 성채 보너스: " + ", ".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id)))
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		_report_box.add_child(summary)
	if _run.prologue:  # 0일 보고 다음: 포탈로 첫 사냥 안내 (act1-tutorial.md 0일 7번)
		var guide := Label.new()
		guide.text = "세바스: 해가 졌습니다, 주인님. 저 문을 지나면 사냥터입니다. 배를 채우고 오시죠. (성 옆 포탈을 누르세요)"
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.add_theme_color_override("font_color", Color(0.85, 0.8, 1.0))
		_report_box.add_child(guide)
	var go := Button.new()
	if _portal_after_report:  # 포탈 「예」로 빨리 감았으면 보고 다음 바로 사냥 맵 (screens.md ⑱)
		go.text = "사냥 맵으로 ▶ (%s · %d일 밤)" % [String(_run.departure_region(_run.next_night_day()).get("name", "?")), _run.next_night_day()]
		go.pressed.connect(_portal_go)
	else:
		go.text = "해 질 녘 준비 ▶ (%d일 밤)" % _run.next_night_day()
		go.pressed.connect(_depart)
	_report_box.add_child(go)
	_report_box.visible = true
	_refresh()


## 0일 오프닝 (act1-tutorial.md 0일차). 대사는 미확정 — 데이터(stage1_field.tres)에 있음
func _show_opening() -> void:
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "0일 · 깨어남"
	head.add_theme_font_size_override("font_size", 22)
	_report_box.add_child(head)
	for line in _run.plan.opening_lines:
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_box.add_child(label)
	var ok := Button.new()
	ok.text = "영지를 둘러본다 ▶"
	ok.pressed.connect(func() -> void: _report_box.visible = false)
	_report_box.add_child(ok)
	_report_box.visible = true


# ── 포탈 → 사냥 맵 (screens.md ⑱, day-cycle.md 0·1장) ──

## 포탈 확인 창: 해 질 녘 "이동하시겠습니까?" / 낮 "아직 해가 떠 있습니다 …" / 0일은 잠김 (세바스 한 줄)
func _show_portal() -> void:
	_hud.close_popup()
	for child in _portal_box.get_children():
		_portal_box.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_portal_box.add_child(box)
	var title := Label.new()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	title.text = "사냥 맵으로 이동하시겠습니까?" if _day_done else "아직 해가 떠 있습니다. 해 질 녘까지 기다렸다가 사냥 맵으로 이동하시겠습니까?"
	# 0일 튜토리얼 낮: 할 일이 남았으면 세바스 한 줄 (screens.md ⑱ 0일 줄, R-13). 남은 할 일은 1일로 넘어감
	if _run.prologue and not _day_done and _t.todos_left() > 0:
		var sebas := Label.new()
		sebas.text = "세바스: 할 일이 남았지만, 사냥이 먼저라면 말리지 않겠습니다."
		sebas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sebas.add_theme_color_override("font_color", Color(0.85, 0.8, 1.0))
		box.add_child(sebas)
	var region: Dictionary = _run.departure_region(_run.next_night_day())
	var names: PackedStringArray = []
	for unit in _run.next_party():
		names.append(unit.display_name)
	var m: int = int(_minute)
	var info := Label.new()
	info.text = "%s · %s · %02d:%02d" % [region.get("name", "갈 수 있는 곳 없음"), " + ".join(names), m / 60, m % 60]
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	box.add_child(info)
	box.add_child(buttons)
	var yes: Button = _portal_button("예", _portal_yes)
	yes.disabled = region.is_empty()
	buttons.add_child(yes)
	buttons.add_child(_portal_button("아니오", func() -> void: _portal_box.visible = false))
	var link := Button.new()
	link.text = "파티·지역 바꾸기 ›"
	link.flat = true
	link.focus_mode = Control.FOCUS_NONE
	link.size_flags_horizontal = Control.SIZE_SHRINK_END
	link.add_theme_font_size_override("font_size", 12)
	link.add_theme_color_override("font_color", Color(0.75, 0.65, 1.0))
	link.tooltip_text = "해 질 녘 준비 화면으로 (낮이면 남은 낮을 먼저 빨리 감음)"
	link.pressed.connect(_portal_change)
	box.add_child(link)
	_portal_box.visible = true


func _portal_button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	return button


## 「예」: 해 질 녘이면 바로 출발, 낮이면 남은 낮 빨리 감기 → 집사 보고 (보고 버튼이 사냥 맵으로)
func _portal_yes() -> void:
	_portal_box.visible = false
	if not _day_done:
		_portal_after_report = true
		_log("포탈: 남은 낮을 빨리 감는다")
		_start_day()
		return
	_portal_go()


## 「파티·지역 바꾸기 ›」: ① 해 질 녘 준비로 (낮이면 먼저 빨리 감기 → 보고 → 해 질 녘 준비 버튼)
func _portal_change() -> void:
	_portal_box.visible = false
	if not _day_done:
		_portal_after_report = false
		_start_day()
		return
	_depart()


## 해 질 녘 → 자동 저장 → 필드 (지역·파티는 해 질 녘 준비에서 마지막으로 정한 그대로)
func _portal_go() -> void:
	_run.leave_territory()
	if _run.is_finished():
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	var region: Dictionary = _run.departure_region(_run.current_day())
	if region.is_empty():  # 갈 곳이 없으면 해 질 녘 준비에서 고르게
		get_tree().change_scene_to_file(GameState.DUSK_SCENE)
		return
	GameState.depart_to_field(region.id)


## 집사 보고 다음: 해 질 녘 준비 화면으로 (출발·쉬기·자동 저장은 거기서)
func _depart() -> void:
	_run.leave_territory()
	if _run.is_finished():
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	get_tree().change_scene_to_file(GameState.DUSK_SCENE)


## 새벽 보고 (screens.md ⑦): 어젯밤 결과 + 오늘 할 일. 귀환·쉬기 뒤 영지에 처음 들어올 때 한 번
func _show_dawn_report() -> void:
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "%d일 새벽 · 세바스의 보고" % _run.territory_day()
	head.add_theme_font_size_override("font_size", 22)
	_report_box.add_child(head)
	var night: Dictionary = _run.last_night
	var lines: PackedStringArray = []
	if night.get("rested", false):
		lines.append("어젯밤은 관 속에서 푹 쉬셨습니다. 동료들의 피로가 모두 풀렸습니다.")
	else:
		var gained: Dictionary = night.get("gained", {})
		var parts: PackedStringArray = []
		for key: String in gained:
			if int(gained[key]) > 0:
				parts.append(_loot_label(key, int(gained[key])))
		lines.append("어젯밤 얻은 것: " + (", ".join(parts) if not parts.is_empty() else "없음"))
		if night.get("dawn_loss", false):
			lines.append("해가 뜬 뒤에 돌아오셔서 짐의 30%를 잃었습니다. 햇빛은 언제나 세금이 비쌉니다.")
		for line: String in night.get("prisoners", []):
			lines.append(line)
	for line: String in night.get("joined", []):
		lines.append(line)
	for line: String in night.get("night_work", []):
		lines.append(line)
	var meal: Dictionary = _run.last_meal
	if not meal.is_empty() and not meal.get("lord_fed", true):
		lines.append("어젯밤 영주님은 피가 모자라 굶으셨습니다 (최대 HP −%d%%)." % _t.rules.lord_hunger_hp_pct)
	if _t.castle.is_market_day():
		lines.append("오늘은 장날입니다. 상인 행렬이 성문 앞에 있습니다 (성 → 장터, 해 질 녘에 떠남).")
	if _t.castle.is_oath_day():
		lines.append("오늘은 보름입니다. 피의 서약을 올릴 수 있습니다 (성 → 피의 서약).")
	lines.append("영지: 피 %d · 금화 %d · 나무 %d · 돌 %d · 철 %d · 식량 %d · 하인 %d · 일꾼 %d명" % [_t.blood, _t.gold, _t.wood, _t.stone, _t.iron, _t.food, _t.residents, _t.workers()])
	var todos: Array[Dictionary] = _t.todos_today()
	if not todos.is_empty():
		lines.append("오늘의 할 일: " + " / ".join(todos.map(func(todo: Dictionary) -> String: return ("✓ " if _t.todos_done.has(todo.id) else "") + String(todo.text))))
	for line in lines:
		var label := Label.new()
		label.text = "· " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_box.add_child(label)
	var ok := Button.new()
	ok.text = "알현 시간 ▶" if not _t.castle.make_petitions().is_empty() else "영지 설계 ▶"
	ok.pressed.connect(func() -> void:
		_run.dawn_pending = false
		_show_audience())
	_report_box.add_child(ok)
	_report_box.visible = true


func _loot_label(key: String, amount: int) -> String:
	var label: String = {"residents": "하인", "exp": "경험치"}.get(key, "")
	return "%s %d" % [label if label != "" else TerritoryLogic.resource_name(key), amount]


# ── 표시 ──────────────────────────────────────────────

func _refresh() -> void:
	if _t == null:
		return
	var finished: Array[String] = []
	if not _day_done:  # 낮이 지나면 날이 바뀌므로 다음 날 할 일을 미리 끝내지 않게
		finished = _t.check_todos()
	if not finished.is_empty():
		_prompt.text = " / ".join(finished)
		for line in finished:
			_log(line)
	_grid.queue_redraw()
	_hud.refresh()
	_refresh_todos()
	_refresh_side()


## 세바스의 할 일 3개 (0~4일) + 집사 지침 버튼
func _refresh_todos() -> void:
	for child in _todo_box.get_children():
		child.queue_free()
	var hint: String = _t.tutorial_hint() if not _day_done else ""
	if hint != "":  # 0일 세바스 안내 (act1-tutorial.md)
		var guide := Label.new()
		guide.text = hint
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.custom_minimum_size = Vector2(300, 0)
		guide.add_theme_font_size_override("font_size", 13)
		guide.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
		_todo_box.add_child(guide)
	var todos: Array[Dictionary] = _t.todos_today()
	if not todos.is_empty() and not _day_done:  # 낮이 지나면 날이 바뀌므로 숨김
		var head := Label.new()
		head.text = "세바스의 할 일 (%d일) — 안 하셔도 괜찮습니다, 주인님." % _t.day
		head.add_theme_font_size_override("font_size", 15)
		head.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		_todo_box.add_child(head)
		for todo in todos:
			var done: bool = _t.todos_done.has(todo.id)
			var row := HBoxContainer.new()
			var label := Label.new()
			label.text = "%s %s%s" % ["✓" if done else "□", todo.text, "" if done else "  → " + _reward_text(todo.reward)]
			label.add_theme_font_size_override("font_size", 13)
			label.add_theme_color_override("font_color", Color(1, 1, 1, 0.45) if done else Color.WHITE)
			row.add_child(label)
			if not done and String(todo.get("choice", "")) != "":
				var choice := Button.new()
				choice.text = todo.choice
				choice.add_theme_font_size_override("font_size", 12)
				choice.disabled = _day_done
				choice.pressed.connect(func() -> void:
					_prompt.text = _t.choose_todo(todo.id)
					_refresh())
				row.add_child(choice)
			_todo_box.add_child(row)
	# 집사 지침은 아래 도구 바 「지침」으로 (screens.md ⑧-1 ⑥)
	var title := Label.new()
	title.text = "집사 지침: %s (아래 「지침」)" % TerritoryLogic.DIRECTIVES.get(_t.directive, "안 고름")
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	_todo_box.add_child(title)


func _reward_text(reward: Dictionary) -> String:
	if reward.is_empty():
		return "찾은 것"
	var parts: PackedStringArray = []
	for key: String in reward:
		var label: String = {"happiness": "행복", "fear": "공포"}.get(key, "")
		if key.begins_with("loyalty:"):
			var unit_id: String = key.get_slice(":", 1)
			label = "%s 충성" % _run.roster()[unit_id].display_name if _run.roster().has(unit_id) else "충성"
		if label == "":
			parts.append(_t.loot_text({key: reward[key]}))
		else:
			parts.append("%s +%d" % [label, reward[key]])
	return ", ".join(parts)


## 오른쪽: 고른 건물 패널 (효율·대성공·배치) 또는 동료 목록
func _refresh_side() -> void:
	for child in _side.get_children():
		child.queue_free()
	if _side_view.begins_with("gear:"):
		_gear_view(_side_view.get_slice(":", 1))
		return
	if _side_view == "workshop":
		_workshop_view()
		return
	if _side_view == "residents":
		_residents_view()
		return
	if _side_view.begins_with("resident:"):
		_resident_view(int(_side_view.get_slice(":", 1)))
		return
	if _side_view.begins_with("ghoul:"):
		_ghoul_view(int(_side_view.get_slice(":", 1)))
		return
	if _side_view == "prison":
		_prison_view()
		return
	if _side_view == "oath":
		_oath_view()
		return
	if _side_view == "market":
		_market_view()
		return
	if _selected_ruin != "":
		_ruin_view(_selected_ruin)
		return
	if _castle_selected:
		_castle_view()
		return
	var b: Dictionary = _t.by_uid(_selected_uid)
	if not b.is_empty():
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		_side_label(data.display_name, 20)
		if b.days_left > 0:
			_side_label("짓는 중: %d시간 남음 (일꾼이 일하는 낮 시간)" % _t.build_hours_left(b), 14)
		_side_label(data.effect_text, 13)
		if b.days_left == 0:
			var eff: float = _t.efficiency(b)
			_side_label("효율 %d%% · 대성공 %.1f%%" % [roundi(eff * 100), eff * _t.rules.critical_per_efficiency * 100], 14)
		if data.max_level > 1:
			var level: int = b.get("level", 1)
			var lines: PackedStringArray = ["레벨 %d / %d%s" % [level, data.max_level, " (오늘 낮에 오름)" if b.get("upgrading", false) else ""]]
			for lv in range(2, data.max_level + 1):
				lines.append("%s %d레벨 밤 보너스: %s" % ["✓" if level >= lv else "·", lv, TerritoryLogic.BONUS_TEXT.get(data.night_bonuses[lv - 2], "")])
			_side_label("\n".join(lines), 13)
			var cost: Dictionary = _t.upgrade_cost(b)
			if not cost.is_empty():
				var parts: PackedStringArray = []
				for key: String in cost:
					if TerritoryLogic.RESOURCE_NAMES.has(key):
						parts.append("%s %d" % [TerritoryLogic.resource_name(key), cost[key]])
					else:
						parts.append("%s %d (가진 것 %d)" % [_item_name(key), cost[key], _t.items.get(key, 0)])
				var reason: String = _t.upgrade_block_reason(b.uid)
				var up := Button.new()
				up.text = "업그레이드 → %d레벨: %s%s" % [level + 1, ", ".join(parts), "\n(%s)" % reason if reason != "" else ""]
				up.disabled = reason != "" or _day_done
				up.pressed.connect(func() -> void:
					_t.upgrade(b.uid)
					_refresh())
				_side.add_child(up)
		if data.talent_slot:
			var who: String = _run.roster()[b.assigned].display_name if b.assigned != "" else "없음"
			_side_label("배치: %s%s" % [who, "  (맞는 동료: %s)" % data.fit_companion if data.fit_companion != "" else ""], 14)
			for unit_id: String in _t.companions:
				var reason: String = _t.assign_block_reason(unit_id, b.uid)
				var button := Button.new()
				var who_name: String = _run.roster()[unit_id].display_name
				button.text = "%s 배치%s" % [who_name, " (%s)" % reason if reason != "" else ""]
				button.disabled = reason != "" or _day_done or b.assigned == unit_id
				button.pressed.connect(func() -> void:
					_t.assign(unit_id, b.uid)
					_refresh())
				_side.add_child(button)
			if b.assigned != "":
				var out := Button.new()
				out.text = "배치 해제"
				out.disabled = _day_done
				out.pressed.connect(func() -> void:
					_t.unassign(b.assigned)
					_refresh())
				_side.add_child(out)
		if b.id == "smithy" and b.days_left == 0:
			_smithy_section()
		if b.id == "blood_vault" and b.days_left == 0:
			_donation_section()
		if ResidentBook.WORK_BUILDINGS.has(b.id):
			_hands_section(b)
		var remove := Button.new()
		remove.text = "철거 (비용 50% 환불)"
		remove.disabled = _day_done
		remove.pressed.connect(func() -> void:
			_t.demolish(b.uid)
			_selected_uid = 0
			_refresh())
		_side.add_child(remove)
		return
	_view_button("하인 목록 (%d명)" % _t.residents, "residents")
	_side_label("장비", 20)
	var gear_row := HFlowContainer.new()
	for unit_id: String in _run.roster():
		var button := Button.new()
		button.text = "%s 장비" % _run.roster()[unit_id].display_name
		button.pressed.connect(func() -> void:
			_side_view = "gear:" + unit_id
			_refresh())
		gear_row.add_child(button)
	_side.add_child(gear_row)
	_side_label("동료", 20)
	for unit_id: String in _t.companions:
		var info: Dictionary = _t.companions[unit_id]
		var unit: UnitData = _run.roster()[unit_id]
		var place: Dictionary = _t.assigned_building(unit_id)
		var where: String = TerritoryLogic.building_data(place.id).display_name if not place.is_empty() else "쉬는 중"
		_portrait_row(PixelArt.unit(unit_id), "%s Lv%d · 영지 %s · 피로 %d · 충성 %d\n   %s" % [unit.display_name, info.level, info.aptitude, info.fatigue, info.get("loyalty", 50), where])
	_side_label("재료: " + (", ".join(_t.items.keys().map(func(k: String) -> String: return "%s %d" % [_item_name(k), _t.items[k]])) if not _t.items.is_empty() else "없음"), 12)
	var bonuses: Array[String] = _t.night_bonuses()
	_side_label("밤 보너스: " + (", ".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id))) if not bonuses.is_empty() else "없음 (건물을 2레벨로 올리면 생겨요)"), 12)


## 건물 일손 (residents.md 7장): 하인을 이 건물로 보내기·빼기 (벌목장은 일손이 있어야 돌아감)
func _hands_section(b: Dictionary) -> void:
	var book: ResidentBook = _t.book
	var hands: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return (p.job == "hand" and p.work == b.uid) or (p.job_pref == "hand" and int(p.get("work_pref", 0)) == b.uid))
	var limit: int = _t.rules.hands_per_building
	var names: PackedStringArray = []
	for p in hands:
		names.append(p.name)
	_side_label("하인 일손 %d/%d: %s" % [hands.size(), limit, ", ".join(names) if not names.is_empty() else "없음"], 13)
	if b.id == "lumber_yard" and hands.is_empty():
		_side_label("벌목장은 하인이 1명 이상 일해야 나무가 나와요.", 12)
	if b.days_left > 0:
		_side_label("보낸 하인은 완공되는 날부터 여기서 일해요.", 12)
	var row := HFlowContainer.new()
	for p in book.people:
		var here: bool = hands.has(p)
		if not here and hands.size() >= limit:
			continue
		var button := Button.new()
		button.text = ("%s 빼기" if here else "%s 보내기") % p.name
		button.tooltip_text = "지금: %s" % book.job_text(p)
		button.disabled = _day_done
		button.pressed.connect(func() -> void:
			p.job_pref = "" if here else "hand"
			p.work_pref = 0 if here else b.uid
			book.assign_jobs()
			_refresh())
		row.add_child(button)
	_side.add_child(row)


## 폐허 패널: 수리 · 잔해 뒤지기 (day-play.md 9-1)
func _ruin_view(ruin_id: String) -> void:
	var r: Dictionary = _t.map.ruin(ruin_id)
	var data: BuildingData = TerritoryLogic.building_data(r.building)
	_side_label(r.name, 20)
	_side_label("수리하면 %s (%d×%d): %s" % [data.display_name, data.size.x, data.size.y, data.effect_text], 13)
	var reason: String = _t.repair_block_reason(ruin_id)
	var repair := Button.new()
	repair.text = "수리 — %s · 일꾼 1, 오늘 낮에 끝남%s" % [TerritoryLogic.cost_text(r.repair_cost), "
(%s)" % reason if reason != "" else ""]
	repair.disabled = reason != "" or _day_done
	repair.pressed.connect(func() -> void:
		_t.repair(ruin_id)
		_selected_ruin = ""
		_selected_uid = _t.buildings[-1].uid
		_prompt.text = "%s 수리 주문 — 낮 동안 고쳐집니다." % r.name
		_refresh())
	_side.add_child(repair)
	_search_button(ruin_id)


## 잔해 뒤지기 버튼 (뒤질 게 남았을 때만)
func _search_button(ruin_id: String) -> void:
	var left: int = _t.searches_left(ruin_id)
	if _t.search_orders.has(ruin_id):
		var cancel := Button.new()
		cancel.text = "잔해 뒤지기 취소 (오늘 낮에 뒤질 예정)"
		cancel.disabled = _day_done
		cancel.pressed.connect(func() -> void:
			_t.cancel_search(ruin_id)
			_refresh())
		_side.add_child(cancel)
		return
	if left <= 0:
		_side_label("잔해: 더 나올 게 없어요.", 12)
		return
	var reason: String = _t.search_block_reason(ruin_id)
	var search := Button.new()
	search.text = "잔해 뒤지기 — 일꾼 1 (남은 횟수 %d)%s" % [left, "
(%s)" % reason if reason != "" else ""]
	search.disabled = reason != "" or _day_done
	search.pressed.connect(func() -> void:
		_t.order_search(ruin_id)
		_prompt.text = "일꾼 1명이 오늘 낮에 잔해를 뒤집니다. 찾은 건 집사 보고에서."
		_refresh())
	_side.add_child(search)


## 대장간 패널: 제작 주문 (equipment.md 6장)
func _smithy_section() -> void:
	var grade: int = _t.craft_grade()
	_side_label("제작 — 오늘 주문 %d/%d · 만들어질 등급: %s%s" % [_t.orders.size(), _t.max_orders(),
		["", "일반", "고급", "희귀", "유니크"][grade], "" if grade > BattleTypes.Grade.COMMON else " (볼크를 배치하면 고급)"], 14)
	for order in _t.orders:
		_side_label("  · 주문: %s (낮이 끝나면 완성)" % (load("res://data/equipment/%s.tres" % order.id) as EquipmentData).display_name, 12)
	for data in _t.craft_recipes():
		var cost: Dictionary = _t.craft_cost(data)
		var parts: PackedStringArray = [TerritoryLogic.cost_text(cost)]
		var stat: String = "공격 +%d" % data.attack if data.slot == EquipmentData.Slot.WEAPON else "HP +%d · 방어 +%d" % [data.hp, data.defense]
		var reason: String = _t.craft_block_reason(data)
		var button := Button.new()
		button.text = "%s (%s) — %s%s" % [data.display_name, stat, ", ".join(parts), " (%s)" % reason if reason != "" else ""]
		button.disabled = reason != "" or _day_done
		button.pressed.connect(func() -> void:
			_t.order_craft(data)
			_refresh())
		_side.add_child(button)
	var workshop := Button.new()
	workshop.text = "장비 강화 · 속성 부여 ▸"
	workshop.pressed.connect(func() -> void:
		_side_view = "workshop"
		_refresh())
	_side.add_child(workshop)


## 한 캐릭터의 장비: 칸마다 낀 것 + 낄 수 있는 것
func _gear_view(unit_id: String) -> void:
	var unit: UnitData = _run.roster()[unit_id]
	_side_label("%s의 장비" % unit.display_name, 20)
	for key in RunState.SLOT_KEYS:
		var current: Dictionary = _run.equipped_gear(unit_id, key)
		_side_label("%s: %s" % [{"weapon": "무기", "armor": "갑옷", "accessory": "장신구"}[key], _run.gear_name(current) if not current.is_empty() else "없음"], 14)
		if not current.is_empty():
			var off := Button.new()
			off.text = "  벗기"
			off.pressed.connect(func() -> void:
				_run.unequip(unit_id, key)
				_refresh())
			_side.add_child(off)
		for g in _run.gear:
			if RunState.slot_key(RunState.gear_data(g)) != key or g == current:
				continue
			var reason: String = _run.equip_block_reason(unit_id, g)
			if reason == "무기군이 다름":
				continue
			var button := Button.new()
			button.text = "  ▸ %s 끼기%s" % [_run.gear_name(g), " (%s)" % reason if reason != "" else ""]
			button.disabled = reason != ""
			button.pressed.connect(func() -> void:
				_run.equip(unit_id, g.uid)
				_refresh())
			_side.add_child(button)
	if _run.gear.is_empty():
		_side_label("가진 장비가 없어요. 대장간을 지어 만들어 보세요.", 12)
	_back_button()


## 강화·속성 (equipment.md 5장)
func _workshop_view() -> void:
	_side_label("장비 강화 · 속성", 20)
	_side_label("강화석 %d · 금화 %d · 피 %d" % [_t.items.get("temper_stone", 0), _t.gold, _t.blood], 13)
	if _last_result != "":
		_side_label(_last_result, 13)
	for g in _run.gear:
		var data: EquipmentData = RunState.gear_data(g)
		if data.slot == EquipmentData.Slot.ACCESSORY:
			continue
		_side_label(_run.gear_name(g), 14)
		var reason: String = _run.enhance_block_reason(g)
		var up := Button.new()
		up.text = "  강화 +%d → +%d (확률 %d%%, 강화석 1 · 금화 %d)%s" % [g.plus, g.plus + 1, roundi(_run.enhance_chance(g) * 100),
			g.plus * _t.rules.enhance_gold_per_plus, " (%s)" % reason if reason != "" else ""]
		up.disabled = reason != ""
		up.pressed.connect(func() -> void:
			_last_result = _run.enhance(g.uid)
			_refresh())
		_side.add_child(up)
		if data.slot == EquipmentData.Slot.WEAPON:
			var row := HFlowContainer.new()
			for element in ["fire", "ice", "silver", "dark"]:
				var why: String = _run.element_block_reason(g, element)
				var button := Button.new()
				button.text = "%s%s" % [BattleTypes.element_name(BattleTypes.ELEMENT_IDS[element]), "" if why == "" else " (%s)" % why]
				button.disabled = why != ""
				button.pressed.connect(func() -> void:
					_run.add_element(g.uid, element)
					_last_result = "%s에 %s 속성" % [_run.gear_name(g), BattleTypes.element_name(BattleTypes.ELEMENT_IDS[element])]
					_refresh())
				row.add_child(button)
			_side.add_child(row)
	_back_button()


# ── 성 · 하인 · 감옥 · 서약 · 장터 (residents.md · dungeon.md · thralls.md · merchant.md) ──

## 성 패널: 성의 일로 들어가는 문
func _castle_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("성", 20)
	_side_label("도망쳐 와 차지한 빈 성 (4×4). 하인 %d명이 살 수 있어요. 성에 사는 하인은 뱀파이어 이웃이라 공포 +%d." % [TerritoryLogic.CASTLE_CAPACITY, _t.rules.castle_fear], 13)
	_search_button("cellar")
	var kin_count: int = _run.kin.size()
	_side_label("해 질 녘 식사: 피 %d (영주 %d · 혈족 %d명 × %d · 구울 %d명 × %d). 모자라면 영주 최대 HP −%d%%" % [
		castle.meal_cost(kin_count), _t.rules.meal_lord, kin_count, _t.rules.meal_kin, _t.book.ghouls.size(), _t.rules.meal_ghoul, _t.rules.lord_hunger_hp_pct], 13)
	_view_button("하인 목록 (%d명 · 구울 %d)" % [_t.residents, _t.book.ghouls.size()], "residents")
	_view_button("지하 감옥 (포로 %d/%d)" % [castle.prisoners.size(), castle.prison_cells()], "prison")
	if castle.is_oath_day():
		_view_button("피의 서약 (보름 새벽)", "oath")
	else:
		var every: int = _t.rules.full_moon_every
		_side_label("피의 서약: 보름 새벽에만 (%d일마다, 다음은 %d일)" % [every, (_t.day / every + 1) * every], 12)
	if castle.is_market_day():
		_view_button("장터 (오늘은 장날, 해 질 녘에 떠남)", "market")
	else:
		var next: Array = Array(_t.rules.market_days).filter(func(d: int) -> bool: return d > _t.day)
		_side_label("장날: %s" % ("%d일" % next[0] if not next.is_empty() else "이번 막엔 더 없음"), 12)
	if castle.intel > 0:
		_side_label("심문으로 얻은 정보 %d개: 다음 밤 필드에서 숨은 곳이 보여요." % castle.intel, 12)
	_side_label("승급 의식 (아직 없음) %s — 지금 하인 %d · 피 %d" % [_t.stage_up_text(), _t.residents, _t.blood], 12)
	_side_label("아직 없는 것 (연결 단계)\n· 세바스의 찬장 (하급 회복약 하루 2개)\n· 의뢰 게시판 · 카드 장착 · 수동 저장", 12)


func _view_button(text: String, view: String) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func() -> void:
		if view == "residents":  # 성 → 하인 목록은 늘 전부
			_resident_filter = ""
		_side_view = view
		_last_result = ""
		_refresh())
	_side.add_child(button)


## 지도의 동그라미를 눌렀을 때 ("p:<id>" 하인 · "g:<id>" 구울)
func _select_person(key: String) -> void:
	_selected_uid = 0
	_castle_selected = false
	_selected_ruin = ""
	_side_view = ("resident:" if key.begins_with("p:") else "ghoul:") + key.get_slice(":", 1)
	_refresh()


## 하인 목록 (residents.md 7장): 정렬·거르기, 누르면 상태창
func _residents_view() -> void:
	var book: ResidentBook = _t.book
	_side_label("하인 %d명 · 행복 %d · 공포 %d" % [_t.residents, _t.happiness, _t.fear], 20)
	var sort_row := HFlowContainer.new()
	for key: String in ["mood", "blood", "fear", "job"]:
		var button := Button.new()
		button.text = {"mood": "기분 나쁜 순", "blood": "혈액량 낮은 순", "fear": "공포 높은 순", "job": "일자리 순"}[key]
		button.disabled = _resident_sort == key
		button.pressed.connect(func() -> void:
			_resident_sort = key
			_refresh())
		sort_row.add_child(button)
	_side.add_child(sort_row)
	var filter_row := HFlowContainer.new()
	for key: String in ["", "worker", "hand", "idle", "human", "dwarf", "werewolf", "homeless"]:
		var button := Button.new()
		button.text = {"": "전부", "worker": "일꾼", "hand": "일손", "idle": "쉬는 중", "human": "인간", "dwarf": "드워프", "werewolf": "늑대인간", "homeless": "집 없음"}[key]
		button.disabled = _resident_filter == key
		button.pressed.connect(func() -> void:
			_resident_filter = key
			_refresh())
		filter_row.add_child(button)
	_side.add_child(filter_row)
	var homeless: Array[Dictionary] = book.homeless()
	var list: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool:
		if _resident_filter == "homeless":
			return homeless.has(p)
		return _resident_filter == "" or p.job == _resident_filter or p.race == _resident_filter)
	var moods: Dictionary = {}
	var fears: Dictionary = {}
	for p in list:
		moods[p.id] = book.mood(p)
		fears[p.id] = book.fear_of(p)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka: int = moods[a.id]
		var kb: int = moods[b.id]
		match _resident_sort:
			"blood":
				ka = a.blood_vol
				kb = b.blood_vol
			"fear":
				ka = -fears[a.id]
				kb = -fears[b.id]
			"job":
				ka = {"worker": 0, "hand": 1000}.get(a.job, 100000) + int(a.work)
				kb = {"worker": 0, "hand": 1000}.get(b.job, 100000) + int(b.work)
		return ka < kb if ka != kb else a.id < b.id)
	for p in list:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s%s · %s · 기분 %d · 혈 %d · 공포 %d · %s" % [_mood_face(moods[p.id]), p.name, book.table.races.get(p.race, p.race),
			moods[p.id], p.blood_vol, fears[p.id], book.job_text(p) + ("" if p.get("shift", "day") == "day" else " (" + ResidentBook.SHIFT_TEXT.get(p.shift, "") + ")")]
		var id: int = p.id
		button.pressed.connect(func() -> void: _select_person("p:%d" % id))
		button.icon = PixelArt.servant(p.id)
		_side.add_child(button)
	if not book.ghouls.is_empty():
		_side_label("구울 %d명 (일꾼, 하인 수에는 안 셈)" % book.ghouls.size(), 14)
		for g in book.ghouls:
			var button := Button.new()
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.text = "· %s%s" % [g.name, "" if g.fed else " (굶음 %d일)" % g.hungry_days]
			var id: int = g.id
			button.pressed.connect(func() -> void: _select_person("g:%d" % id))
			button.icon = PixelArt.character("ghoul")
			_side.add_child(button)
	_back_to_castle()


func _mood_face(mood: int) -> String:
	return "(^^) " if mood >= 60 else ("(-_-) " if mood > 30 else "(T_T) ")


func _bar_text(label: String, value: int) -> String:
	var filled: int = clampi(roundi(value / 10.0), 0, 10)
	return "%s %s %d" % [label, "■".repeat(filled) + "□".repeat(10 - filled), value]


## 하인 상태창 (residents.md 2·3장, screens.md ⑮)
func _resident_view(id: int) -> void:
	var book: ResidentBook = _t.book
	var p: Dictionary = book.by_id(id)
	if p.is_empty():
		_side_label("이 하인은 이제 영지에 없어요.", 14)
		_back_to("residents")
		return
	var table: ResidentTable = book.table
	var mood: int = book.mood(p)
	_side_label("%s%s" % [_mood_face(mood), p.name], 20)
	_side_label("%s · %s · %s · 피 맛 %s" % [table.races.get(p.race, p.race), table.ages.get(p.age, p.age), table.origins.get(p.origin, p.origin), table.tastes.get(p.taste, p.taste)], 13)
	var home: String = "성" if p.home == 0 else "주거지 #%d" % p.home
	_side_label("집: %s · 일: %s · %s\n지금: %s · 효율 %d%%" % [home, book.job_text(p), ResidentBook.SHIFT_TEXT.get(p.get("shift", "day"), ""),
		book.activity(p), roundi(book.efficiency(p) * 100)], 13)
	_side_label("\n".join([_bar_text("포만감", p.satiety), _bar_text("잠", p.sleep), _bar_text("혈액량", p.blood_vol), _bar_text("건강", p.health)]), 13)
	var reasons: PackedStringArray = []
	for r in book.mood_reasons(p):
		reasons.append("  %s %+d" % [r.text, r.value])
	_side_label("기분 %d (기본 %d)\n%s" % [mood, _t.rules.mood_base, "\n".join(reasons) if not reasons.is_empty() else "  특별한 일 없음"], 13)
	_side_label("공포 %d · 충성 %d · 헌혈 %d번" % [book.fear_of(p), p.loyalty, p.donations], 13)
	var traits: PackedStringArray = []
	for trait_id: String in p.traits:
		traits.append("%s (%s)" % [table.trait_name(trait_id), table.trait_desc(trait_id)])
	_side_label("특성: " + (", ".join(traits) if not traits.is_empty() else "없음"), 12)
	var skills: PackedStringArray = []
	for key: String in p.skills:
		skills.append("%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	_side_label("솜씨: " + ", ".join(skills), 12)
	var relations: PackedStringArray = []
	for kind: String in ["family", "friends", "rivals"]:
		for other_id in p[kind]:
			var o: Dictionary = book.by_id(int(other_id))
			if not o.is_empty():
				relations.append("%s %s" % [{"family": "가족", "friends": "친구", "rivals": "앙숙"}[kind], o.name])
	if not relations.is_empty():
		_side_label("관계: " + ", ".join(relations), 12)
	# 영주의 손길
	var donate_row := HFlowContainer.new()
	for key: String in ["", "priority", "exclude"]:
		var button := Button.new()
		button.text = {"": "헌혈 보통", "priority": "헌혈 우선", "exclude": "헌혈 빼기"}[key]
		button.disabled = p.donate == key or _day_done
		button.pressed.connect(func() -> void:
			p.donate = key
			_refresh())
		donate_row.add_child(button)
	_side.add_child(donate_row)
	var job_row := HFlowContainer.new()
	for key: String in ["", "worker", "hand"]:
		var button := Button.new()
		button.text = {"": "일: 알아서", "worker": "일꾼으로", "hand": "일손으로"}[key]
		button.disabled = p.job_pref == key or _day_done
		button.pressed.connect(func() -> void:
			p.job_pref = key
			book.assign_jobs()
			_refresh())
		job_row.add_child(button)
	_side.add_child(job_row)
	var shift_row := HFlowContainer.new()
	for key: String in ResidentBook.SHIFT_TEXT:
		var button := Button.new()
		button.text = ResidentBook.SHIFT_TEXT[key]
		button.tooltip_text = {"day": "낮에 일하고 밤에 잠", "night": "영주가 사냥하는 밤에 일함: 산출 절반, 효율 −10%",
			"both": "낮·밤 둘 다: 산출 ×2, 수면 −80. 이틀이면 쓰러짐", "rest": "일 안 하고 잠"}[key]
		button.disabled = p.get("shift", "day") == key or _day_done
		button.pressed.connect(func() -> void:
			p.shift = key
			book.assign_jobs()
			_refresh())
		shift_row.add_child(button)
	_side.add_child(shift_row)
	var action_row := HFlowContainer.new()
	var move := Button.new()
	move.text = "집 옮기기"
	move.disabled = _day_done
	move.pressed.connect(func() -> void:
		var before: int = p.home
		var to: int = book.move_home(p)
		_prompt.text = "%s: %s" % [p.name, "새 집으로 옮겼어요." if to != before else "옮길 빈 집이 없어요."]
		_refresh())
	action_row.add_child(move)
	var summoned: bool = _t.castle.summon_day == _t.day
	for praise: bool in [true, false]:
		var button := Button.new()
		button.text = "불러서 칭찬" if praise else "불러서 경고"
		button.tooltip_text = "알현에 부르기 (하루 1명): " + ("기분 +5" if praise else "공포 +5")
		button.disabled = summoned or _day_done
		button.pressed.connect(func() -> void:
			_prompt.text = _t.castle.summon(p.id, praise)
			_refresh())
		action_row.add_child(button)
	_side.add_child(action_row)
	if not p.log.is_empty():
		var recent: PackedStringArray = []
		for l in p.log.slice(maxi(p.log.size() - 6, 0)):
			recent.append("  " + String(l))
		_side_label("일지\n" + "\n".join(recent), 12)
	_back_to("residents")


func _ghoul_view(id: int) -> void:
	var g: Dictionary = {}
	for one in _t.book.ghouls:
		if one.id == id:
			g = one
	if g.is_empty():
		_side_label("이 구울은 이제 없어요.", 14)
		_back_to("residents")
		return
	_side_label(g.name, 20)
	_side_label("구울 · 예전: %s\n말없이 일만 해요. 일꾼 1명. 해 질 녘 피 %d을 먹어요.\n%s" % [g.former, _t.rules.meal_ghoul,
		"배부름" if g.fed else "굶은 지 %d일 (%d일이면 날뜀)" % [g.hungry_days, _t.rules.ghoul_rampage_days]], 13)
	_back_to("residents")


func _back_to(view: String) -> void:
	var back := Button.new()
	back.text = "◂ 목록으로"
	back.pressed.connect(func() -> void:
		_side_view = view
		_refresh())
	_side.add_child(back)


func _back_to_castle() -> void:
	var back := Button.new()
	back.text = "◂ 성으로"
	back.pressed.connect(func() -> void:
		_side_view = ""
		_castle_selected = true
		_selected_uid = 0
		_selected_ruin = ""
		_refresh())
	_side.add_child(back)


## 지하 감옥 (dungeon.md 2장): 포로 카드 + 하루 행동 하나
func _prison_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("지하 감옥 (%d/%d칸)" % [castle.prisoners.size(), castle.prison_cells()], 20)
	_side_label("밤에 제압한 인간형 적이 포로로 와요. 포로도 식량 %.1f을 먹고, 가끔 탈옥해요. 포로 1명당 하루 한 가지." % _t.rules.food_per_prisoner, 12)
	if _last_result != "":
		_side_label(_last_result, 13)
	if castle.prisoners.is_empty():
		_side_label("비어 있어요. 밤에 인간형 적을 「제압」하면 데려와요.", 13)
	for p in castle.prisoners:
		_side_label("%s · 건강 %d · 심문 %d/%d%s" % [p.name, p.health, p.interrogations, _t.rules.interrogations, " · 오늘 함" if p.acted_day == _t.day else ""], 14)
		var row := HFlowContainer.new()
		for action: String in CastleLogic.PRISONER_ACTIONS:
			var reason: String = castle.prisoner_block_reason(p.id, action)
			var button := Button.new()
			button.text = CastleLogic.PRISONER_ACTIONS[action]
			button.tooltip_text = _prisoner_tip(action, p) + ("\n못 함: " + reason if reason != "" else "")
			button.disabled = reason != "" or _day_done
			var id: int = p.id
			button.pressed.connect(func() -> void:
				_last_result = castle.prisoner_action(id, action)
				_refresh())
			row.add_child(button)
		_side.add_child(row)
	_back_to_castle()


func _prisoner_tip(action: String, p: Dictionary) -> String:
	var r: TerritoryRules = _t.rules
	match action:
		"interrogate":
			return "다음 밤 필드 정보 +1 (숨은 곳이 보임)"
		"donate":
			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood, r.prisoner_donate_health]
		"ransom":
			return "금화 %d (풀어 줌)" % int(r.ransom.get(p.enemy, 0)) if r.ransom.has(p.enemy) else "몸값을 낼 곳이 없음"
		"persuade":
			return "성공하면 하인이 됨 (확률 %d%% + 공포 1당 %.1f%%)" % [roundi(r.persuade_base * 100), r.persuade_per_fear * 100]
		"keep":
			return "아무것도 안 함 (탈옥 확률이 줄어듦)"
		"sell":
			return "장날에 상인에게 팖"
		"execute":
			return "피 +%d, 하인 공포 +%d, 신앙형 동료 충성 %d" % [r.execute_blood, r.execute_fear, r.faith_execute_loyalty]
	return ""


## 피의 서약 (thralls.md): 보름 새벽, 구울 최대 3명 또는 혈족 1명
func _oath_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("피의 서약 (보름)", 20)
	_side_label("보름 새벽에 한 번: 구울(피 %d, 최대 %d명) 또는 혈족 1명(피 %d). 구울 %d/%d명" % [_t.rules.ghoul_cost, _t.rules.oath_ghoul_max,
		_t.rules.kin_cost, _t.book.ghouls.size(), castle.ghoul_cap()], 12)
	if _last_result != "":
		_side_label(_last_result, 13)
	_side_label("구울로 만들기", 16)
	var reason: String = castle.ghoul_block_reason()
	if reason != "":
		_side_label("못 함: " + reason, 12)
	for c in castle.ghoul_candidates(_oath_all):
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s (%s)" % [c.name, c.note]
		button.disabled = reason != "" or _day_done
		var kind: String = c.kind
		var id: int = c.id
		button.pressed.connect(func() -> void:
			_last_result = castle.make_ghoul(kind, id)
			_refresh())
		_side.add_child(button)
	var all := Button.new()
	all.text = "후보만 보기" if _oath_all else "직접 고르기 (하인 전부)"
	all.pressed.connect(func() -> void:
		_oath_all = not _oath_all
		_refresh())
	_side.add_child(all)
	_side_label("혈족으로 만들기 (동료, %d/%d명)" % [_run.kin.size(), _t.stage], 16)
	for unit_id: String in _t.companions:
		var unit: UnitData = _run.roster()[unit_id]
		var why: String = _run.kin_block_reason(unit_id)
		var forced: bool = why.begins_with("충성") and _run.kin_block_reason(unit_id, true) == ""
		var button := Button.new()
		button.text = "%s (충성 %d)%s" % [unit.display_name, int(_t.companions[unit_id].get("loyalty", 50)),
			" — 억지로 (피 %d)" % _t.rules.kin_forced_cost if forced else (" (%s)" % why if why != "" else "")]
		button.tooltip_text = "전투 HP +20%%, 공격 +15%%, 흡혈. 영지 적성 한 단계 ↓. 다음 밤 영주 최대 HP −%d%%.\n다른 인간 동료 충성 −5 (신앙형 −15, 두려움형 +5)" % _t.rules.kin_hp_pct
		button.disabled = (why != "" and not forced) or _day_done
		button.pressed.connect(func() -> void:
			_last_result = _run.make_kin(unit_id, forced)
			_refresh())
		_side.add_child(button)
	_back_to_castle()


## 장터 (merchant.md): 장날 하루만. 사기·팔기
func _market_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("장터 · 금화 %d" % _t.gold, 20)
	var mult: float = castle.price_mult()
	if mult < 1.0:
		_side_label("흥정: 값 −%d%% (핀치·공포)" % roundi((1.0 - mult) * 100), 12)
	if _last_result != "":
		_side_label(_last_result, 13)
	for i in castle.market.size():
		var entry: Dictionary = castle.market[i]
		var label: String = ""
		match String(entry.kind):
			"gear":
				label = _run.gear_name({"id": entry.id, "grade": entry.grade, "label": "", "plus": 0, "element": ""})
			"bundle", "item":
				label = "%s %d" % [TerritoryLogic.resource_name(entry.id) if TerritoryLogic.RESOURCE_NAMES.has(entry.id) else _item_name(entry.id), entry.amount]
			"slave":
				label = "노예 (%s) → 하인" % _t.book.table.races.get(entry.id, entry.id)
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s — 금화 %d%s" % [label, castle.price_of(entry), " (팔림)" if entry.sold else ""]
		button.disabled = entry.sold or _t.gold < castle.price_of(entry) or _day_done
		var index: int = i
		button.pressed.connect(func() -> void:
			_last_result = castle.buy(index)
			_run.collect_bought_gear()
			_refresh())
		_side.add_child(button)
	var sell: Array[Dictionary] = castle.sellables()
	if not sell.is_empty():
		_side_label("팔기", 16)
		for s in sell:
			var button := Button.new()
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.text = "%s 1개 팔기 (가진 것 %d) — 금화 %d" % [_item_name(s.id), s.count, s.price]
			button.disabled = _day_done
			var item_id: String = s.id
			button.pressed.connect(func() -> void:
				_last_result = castle.sell_item(item_id)
				_refresh())
			_side.add_child(button)
	_side_label("포로는 지하 감옥에서 「팔기」로 팔 수 있어요.", 12)
	_back_to_castle()


## 혈창고 헌혈 정책 (residents.md 5장)
func _donation_section() -> void:
	var book: ResidentBook = _t.book
	_side_label("헌혈 정책 (하루 %d자리, 혈액량 높은 하인부터)" % _t.rules.donation_slots, 14)
	var row := HFlowContainer.new()
	for key: String in _t.rules.donation_policies:
		var button := Button.new()
		button.text = "%s (혈액량 %d↑)" % [{"light": "가볍게", "normal": "보통", "squeeze": "짜내기"}.get(key, key), int(_t.rules.donation_policies[key])]
		button.tooltip_text = "짜내기: 뽑힌 하인 공포 +%d" % _t.rules.squeeze_fear if key == "squeeze" else ""
		button.disabled = book.policy == key or _day_done
		button.pressed.connect(func() -> void:
			book.policy = key
			_refresh())
		row.add_child(button)
	_side.add_child(row)
	var excluded: int = book.people.filter(func(p: Dictionary) -> bool: return p.donate == "exclude").size()
	var priority: int = book.people.filter(func(p: Dictionary) -> bool: return p.donate == "priority").size()
	_side_label("헌혈 빼기 %d명 · 우선 %d명 (하인 상태창에서 바꿈)" % [excluded, priority], 12)


## 알현 (audience.md): 새벽 보고 다음, 청원 0~2건
func _show_audience() -> void:
	var list: Array[Dictionary] = _t.castle.make_petitions()
	if list.is_empty():
		_report_box.visible = false
		return
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "알현 시간 · 청원 %d건" % list.size()
	head.add_theme_font_size_override("font_size", 22)
	_report_box.add_child(head)
	var entry: Dictionary = list[0]
	var data: Dictionary = _t.castle.petition_data(entry.petition)
	var p: Dictionary = _t.book.by_id(entry.resident)
	var who := Label.new()
	if not p.is_empty():
		who.text = "%s (%s · 기분 %d · 공포 %d)" % [p.name, _t.book.table.races.get(p.race, p.race), _t.book.mood(p), _t.book.fear_of(p)]
	_report_box.add_child(who)
	var text := Label.new()
	text.text = "「%s」" % data.get("text", "")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_box.add_child(text)
	for choice: String in ["a", "b", "skip"]:
		var button := Button.new()
		if choice == "skip":
			button.text = "세바스에게 맡긴다 (돌려보냄, 기분 −2)"
		else:
			button.text = "%s  (%s)" % [data.get(choice, ""), data.get(choice + "_tip", "")]
		button.pressed.connect(func() -> void:
			_prompt.text = _t.castle.answer_petition(0, choice)
			_show_audience()
			_refresh())
		_report_box.add_child(button)
	_report_box.visible = true


func _back_button() -> void:
	var back := Button.new()
	back.text = "◂ 돌아가기"
	back.pressed.connect(func() -> void:
		_side_view = ""
		_refresh())
	_side.add_child(back)


func _item_name(item_id: String) -> String:
	var path: String = "res://data/items/%s.tres" % item_id
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else item_id


## 그림(도트 초상, 32×48로 키움) + 글자 한 줄 (동료 창, R-11)
func _portrait_row(tex: Texture2D, text: String) -> void:
	var row := HBoxContainer.new()
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(32, 48)
		row.add_child(pic)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(260, 0)
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)
	_side.add_child(row)

func _side_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(300, 0)
	label.add_theme_font_size_override("font_size", font_size)
	_side.add_child(label)


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	margin.add_child(root)
	# 위: ① 하인 패널 · ② 자원 바 · ③ 날짜·시간 · ⑤ 성 문장 (screens.md ⑧-1)
	_hud = TerritoryHud.new(self)
	_hud.build_top(root)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	_prompt.clip_text = true
	root.add_child(_prompt)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	_grid = GridView.new()
	_grid.scene = self
	_grid.custom_minimum_size = Vector2(_t.map.size()) * 14.0
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_stretch_ratio = 1.4
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_grid)
	_people = PeopleLayer.new()
	_people.scene = self
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid.add_child(_people)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_todo_box = VBoxContainer.new()
	_todo_box.add_theme_constant_override("separation", 2)
	right.add_child(_todo_box)
	var side_scroll := ScrollContainer.new()
	side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(side_scroll)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 6)
	side_scroll.add_child(_side)
	# 아래: ④ 사건 기록 · ⑥ 도구 바 (「낮 시작」 버튼은 없앰 — 18:00이면 저절로 보고)
	_bar = _hud.build_bottom(root)
	_report_box = VBoxContainer.new()
	_report_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_report_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_report_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_report_box.custom_minimum_size = Vector2(520, 0)
	_report_box.visible = false
	add_child(_report_box)
	_portal_box = PanelContainer.new()
	var portal_style := StyleBoxFlat.new()
	portal_style.bg_color = Color(0.1, 0.07, 0.14, 0.97)
	portal_style.border_color = Color(0.65, 0.4, 0.95)
	portal_style.set_border_width_all(2)
	portal_style.set_corner_radius_all(6)
	portal_style.set_content_margin_all(16)
	_portal_box.add_theme_stylebox_override("panel", portal_style)
	_portal_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_portal_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_portal_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_portal_box.custom_minimum_size = Vector2(400, 0)
	_portal_box.z_index = 20
	_portal_box.visible = false
	add_child(_portal_box)
	_set_mode(Mode.SELECT)


## 분지 지도: 칸·건물·짓는 중·배치된 동료·지을 자리 미리 보기
class GridView extends Control:
	var scene: Node

	## 칸 크기: 창 크기에 맞춤 (지도가 화면을 넘지 않게, 최대 30픽셀)
	func cell_size() -> float:
		var map_size: Vector2 = Vector2(scene._t.map.size())
		return floorf(minf(minf(size.x / map_size.x, size.y / map_size.y), MAX_CELL))

	func _gui_input(event: InputEvent) -> void:
		var cs: float = cell_size()
		var motion := event as InputEventMouseMotion
		if motion != null:
			var cell := Vector2i(motion.position / cs)
			if cell != scene._hover:  # 같은 칸 안에서 움직이면 다시 그릴 필요 없음
				scene._hover = cell
				queue_redraw()
		var click := event as InputEventMouseButton
		if click != null and click.pressed:
			# 하인·구울 동그라미를 누르면 상태창 (성 칸 위는 성이 먼저)
			var cell := Vector2i(click.position / cs)
			if click.button_index == MOUSE_BUTTON_LEFT and scene._mode == Mode.SELECT and not scene._day_done and scene._t.ground(cell) != "C" and scene._t.building_at(cell).is_empty() and scene._t.ruin_at(cell).is_empty() and not scene._t.map.portal_rect().has_point(cell):
				var who: String = scene._people.hit(click.position, cs)
				if who != "":
					scene._select_person(who)
					accept_event()
					return
			scene._on_cell_clicked(cell, click.button_index)
			accept_event()

	func _draw() -> void:
		var cs: float = cell_size()
		var t: TerritoryLogic = scene._t
		var map_size: Vector2i = t.map.size()
		# 땅: 도트 타일 (R-11). 그림이 없으면 예전 색 네모
		for y in map_size.y:
			for x in map_size.x:
				var cell := Vector2i(x, y)
				var ch: String = t.ground(cell)
				var rect := Rect2(Vector2(cell) * cs, Vector2(cs, cs))
				var tex: Texture2D = PixelArt.ground_tile(ch, cell)
				if tex != null:
					draw_texture_rect(tex, rect, false)
				else:
					draw_rect(rect.grow(-1), GROUND_COLORS.get(ch if ch != "B" else ".", Color.BLACK))
		for i in t.gather_zones.size():
			var key: String = t.gather_zones[i]
			var zone := Vector2(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))
			var working: bool = i < t.gather_workers()
			draw_rect(Rect2(zone * cs, Vector2(cs, cs)).grow(-2), Color(0.3, 0.85, 1.0) if working else Color(0.3, 0.85, 1.0, 0.35), false, 2.0)
			_tag(zone * cs + Vector2(2, 2), str(i + 1), Color(0.6, 0.95, 1.0))
		# 성 (4×4)
		var castle_rect := Rect2(Vector2(8, 8) * cs, Vector2(4, 4) * cs)
		var castle_tex: Texture2D = PixelArt.building("castle")
		if castle_tex != null:
			draw_texture_rect(castle_tex, castle_rect, false)
		else:
			draw_string(ThemeDB.fallback_font, Vector2(8.5, 10.2) * cs, "성", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		# 포탈 (2×2): 낮엔 꺼진 돌문, 해 질 녘(집사 보고 다음)엔 보라 소용돌이 (screens.md ⑱)
		var portal: Rect2i = t.map.portal_rect()
		if portal.size != Vector2i.ZERO:
			var prect := Rect2(Vector2(portal.position) * cs, Vector2(portal.size) * cs)
			var ptex: Texture2D = PixelArt.building("portal_lit" if scene._day_done else "portal")
			if ptex != null:
				draw_texture_rect(ptex, prect, false)
			else:
				draw_rect(prect.grow(-2), Color(0.55, 0.3, 0.85) if scene._day_done else Color(0.35, 0.3, 0.4))
			if prect.has_point(Vector2(scene._hover) * cs + Vector2(1, 1)):
				_tag(prect.position + Vector2(1, 1), "포탈 → 사냥 맵", Color(0.85, 0.75, 1.0))
		if t.search_orders.has("cellar"):
			_tag(Vector2(8.1, 11.4) * cs, "지하 뒤지는 중", Color(1.0, 0.8, 0.4))
		# 폐허: 무너진 그림 + 고르면 금색 테두리
		var ruin_tex: Texture2D = PixelArt.building("ruin")
		for r: Dictionary in t.map.ruins:
			if r.building == "" or t.repaired_ruins.has(r.id):
				continue
			var rsize: Vector2 = Vector2(TerritoryLogic.building_data(r.building).size)
			var rrect := Rect2(Vector2(r.x, r.y) * cs, rsize * cs)
			var selected: bool = scene._selected_ruin == r.id
			if ruin_tex != null:
				draw_texture_rect(ruin_tex, rrect, false)
			else:
				draw_line(rrect.position, rrect.end, Color(0.45, 0.4, 0.35), 1.0)
			draw_rect(rrect.grow(-1), Color(1.0, 0.85, 0.3) if selected else Color(0.6, 0.55, 0.45, 0.5), false, 3.0 if selected else 1.0)
			var mark: String = " (뒤지는 중)" if t.search_orders.has(r.id) else ("" if t.searches_left(r.id) > 0 else " (빈)")
			if selected or mark != "" or rrect.has_point(Vector2(scene._hover) * cs + Vector2(1, 1)):
				_tag(rrect.position + Vector2(1, 1), "폐허" + mark, Color(0.9, 0.85, 0.75))
		if scene._castle_selected:
			draw_rect(castle_rect, Color(1.0, 0.85, 0.3), false, 3.0)
		for b in t.buildings:
			var data: BuildingData = TerritoryLogic.building_data(b.id)
			var rect := Rect2(Vector2(b.pos) * cs, Vector2(data.size) * cs)
			var tex: Texture2D = PixelArt.building(b.id)
			if tex != null:
				# 짓는 중이면 반투명 + 비계 줄
				draw_texture_rect(tex, rect, false, Color(1, 1, 1, 1.0 if b.days_left == 0 else 0.45))
				if b.days_left > 0:
					for k in 3:
						var x: float = rect.position.x + rect.size.x * (0.2 + 0.3 * k)
						draw_line(Vector2(x, rect.position.y + 2), Vector2(x, rect.end.y - 2), Color(0.8, 0.6, 0.3, 0.8), 1.5)
			else:
				draw_rect(rect.grow(-2), Color(0.6, 0.45, 0.25) if b.days_left == 0 else Color(0.4, 0.35, 0.3, 0.7))
			var selected: bool = b.uid == scene._selected_uid
			if selected:
				draw_rect(rect.grow(-1), Color(1.0, 0.85, 0.3), false, 3.0)
			# 이름은 고르거나 마우스를 올렸을 때만, 짓는 날·레벨은 늘
			var hovered: bool = rect.has_point(Vector2(scene._hover) * cs + Vector2(1, 1))
			var label: String = data.display_name if selected or hovered or tex == null else ""
			var badge: String = " (%d시간)" % scene._t.build_hours_left(b) if b.days_left > 0 else (" Lv%d" % b.get("level", 1) if data.max_level > 1 and b.get("level", 1) > 1 else "")
			if label + badge != "":
				_tag(rect.position + Vector2(1, 1), (label + badge).strip_edges(), Color.WHITE)
			if b.assigned != "":
				var face: Texture2D = PixelArt.unit(b.assigned)
				var corner := Rect2(rect.end - Vector2(cs * 0.7, cs * 1.05), Vector2(cs * 0.7, cs * 1.05))
				if face != null:
					draw_texture_rect(face, PixelArt.fit_bottom(face, corner), false)
				else:
					_tag(rect.position + Vector2(1, 16), "★" + scene._run.roster()[b.assigned].display_name, Color(1.0, 0.9, 0.5))
		_draw_overlays(cs, t)
		# 지을 자리 미리 보기 (그 건물 그림을 반투명으로)
		if scene._mode == Mode.BUILD and scene._hover.x >= 0:
			var data: BuildingData = TerritoryLogic.building_data(scene._build_id)
			var ok: bool = t.place_block_reason(scene._build_id, scene._hover) == ""
			var rect := Rect2(Vector2(scene._hover) * cs, Vector2(data.size) * cs)
			var tex: Texture2D = PixelArt.building(data.id)
			if tex != null:
				draw_texture_rect(tex, rect, false, Color(1, 1, 1, 0.55))
			draw_rect(rect, Color(0.3, 1.0, 0.4, 0.3) if ok else Color(1.0, 0.3, 0.3, 0.4))
			if data.id == "canteen" or data.id == "gallows":
				var radius: float = (8.0 if data.id == "canteen" else 6.0) * cs
				draw_circle((Vector2(scene._hover) + Vector2(data.size) / 2.0) * cs, radius, Color(1, 1, 1, 0.25), false, 1.5)

	## 그림 위에 읽히게: 검은 바탕 + 작은 글자
	func _tag(pos: Vector2, text: String, color: Color) -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(pos, Vector2(w + 4, 14)), Color(0, 0, 0, 0.6))
		draw_string(font, pos + Vector2(2, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)


	## 오버레이 (screens.md ⑧-1 ③): 범위 · 기분 지도 · 숙소 거리 (마력선은 2단계, 아직 그릴 것 없음)
	func _draw_overlays(cs: float, t: TerritoryLogic) -> void:
		var overlays: Dictionary = scene._overlays
		if overlays.get("range", false):
			var r: TerritoryRules = t.rules
			var radius: Dictionary = {"canteen": [r.canteen_radius, Color(0.4, 1.0, 0.5)], "plaza": [r.plaza_radius, Color(0.4, 1.0, 0.5)],
				"gallows": [r.gallows_radius, Color(1.0, 0.35, 0.35)], "well": [6.0, Color(0.5, 0.8, 1.0)]}
			for b in t.buildings:
				if radius.has(b.id) and b.days_left == 0:
					var center: Vector2 = t.center_of(b) * cs
					draw_circle(center, float(radius[b.id][0]) * cs, Color(radius[b.id][1], 0.08))
					draw_arc(center, float(radius[b.id][0]) * cs, 0, TAU, 48, radius[b.id][1], 1.5)
			# 성 반경 (뱀파이어 이웃: 기분 −, 공포 +)
			draw_arc(t.castle_center() * cs, r.castle_radius * cs, 0, TAU, 48, Color(0.8, 0.4, 1.0, 0.7), 1.0)
		if overlays.get("mood", false):
			var book: ResidentBook = t.book
			var homes: Dictionary = {}
			for p in book.people:
				var list: Array = homes.get(p.home, [])
				list.append(book.mood(p))
				homes[p.home] = list
			for uid: int in homes:
				var moods: Array = homes[uid]
				var avg: float = moods.reduce(func(a: int, m: int) -> int: return a + m, 0) / float(moods.size())
				var color: Color = Color(1.0, 0.3, 0.3).lerp(Color(0.3, 1.0, 0.4), clampf((avg - 30.0) / 50.0, 0.0, 1.0))
				var rect: Rect2
				if uid == 0:
					rect = Rect2(Vector2(8, 8) * cs, Vector2(4, 4) * cs)
				else:
					var b: Dictionary = t.by_uid(uid)
					rect = Rect2(Vector2(b.pos) * cs, Vector2(TerritoryLogic.building_data(b.id).size) * cs)
				draw_rect(rect, Color(color, 0.35))
				draw_string(ThemeDB.fallback_font, rect.position + Vector2(3, rect.size.y - 4), "기분 %d" % roundi(avg), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
		if overlays.get("lodging", false):
			var any: bool = false
			for b in t.buildings:
				if b.id == "barracks_rest" and b.days_left == 0:
					any = true
					draw_arc(t.center_of(b) * cs, 10.0 * cs, 0, TAU, 48, Color(1.0, 0.85, 0.4), 1.5)
			if not any:
				draw_string(ThemeDB.fallback_font, Vector2(6, 16), "숙소가 없어요 (숙소 거리 10칸)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.4))


## 지도 위 하인·구울 (residents.md 8장): 작은 동그라미가 집 → 일터 → 식당 → 집을 걸어 다님.
## 종족별 색, 구울은 잿빛, 굶으면 회색, 다투면 머리 위 "!". 매 프레임 이 층만 다시 그림 (지도 칸은 안 그림)
class PeopleLayer extends Control:
	const RACE_COLORS: Dictionary = {"human": Color(0.95, 0.85, 0.65), "dwarf": Color(0.85, 0.55, 0.3), "werewolf": Color(0.55, 0.7, 0.95)}
	## 한 바퀴 (집 → 일터 → 식당 → 집) 초
	const LOOP_SECONDS: float = 14.0
	var scene: Node
	var _time: float = 0.0
	## 마지막으로 그린 자리: "p:<id>" · "g:<id>" → 화면 좌표
	var _spots: Dictionary = {}

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	## 이 자리의 하인·구울 ("" = 없음)
	func hit(pos: Vector2, cs: float) -> String:
		var best: String = ""
		var best_d: float = cs * 0.45
		for key: String in _spots:
			var d: float = (_spots[key] as Vector2).distance_to(pos)
			if d < best_d:
				best_d = d
				best = key
		return best

	func _route_point(points: Array[Vector2], phase: float) -> Vector2:
		var n: int = points.size()
		var x: float = fposmod(phase, 1.0) * n
		var i: int = int(x) % n
		return points[i].lerp(points[(i + 1) % n], smoothstep(0.0, 1.0, x - floorf(x)))

	func _draw() -> void:
		var t: TerritoryLogic = scene._t
		var cs: float = scene._grid.cell_size()
		var book: ResidentBook = t.book
		var gate: Vector2 = t.castle_center() + Vector2(0, 2.3)
		var canteen: Dictionary = {}
		for b in t.buildings:
			if b.id == "canteen" and b.days_left == 0:
				canteen = b
		_spots.clear()
		var selected: String = scene._side_view.get_slice(":", 1) if scene._side_view.begins_with("resident:") else ""
		for p in book.people:
			var home: Vector2 = gate if p.home == 0 else book.home_center(p)
			var work: Vector2 = book.work_center(p)
			if p.home == 0 and work == book.home_center(p):
				work = gate
			var route: Array[Vector2] = [home, work]
			if not canteen.is_empty():
				route.append(t.center_of(canteen))
			if not book.works_in(p, "day"):
				route = [home]  # 밤 근무·쉬기·쓰러짐: 낮엔 집에서 잠
			# 집 앞에서 조금씩 흩어지게
			var jitter := Vector2(sin(p.id * 12.9898), cos(p.id * 78.233)) * 0.6
			var pos: Vector2 = (_route_point(route, _time / LOOP_SECONDS + p.id * 0.137) + jitter) * cs
			var color: Color = Color.WHITE.lerp(RACE_COLORS.get(p.race, Color.WHITE), 0.45)  # 종족은 옅은 물빛
			if p.satiety <= 0:
				color = Color(0.5, 0.5, 0.5)
			_person(PixelArt.servant(p.id), pos, cs, color)
			if str(p.id) == selected:
				draw_arc(pos + Vector2(0, cs * 0.45), cs * 0.35, 0, TAU, 16, Color(1.0, 0.85, 0.3), 2.0)
			if p.memories.any(func(m: Dictionary) -> bool: return m.key == "fight"):
				draw_string(ThemeDB.fallback_font, pos + Vector2(-3, -cs * 0.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.3, 0.3))
			_spots["p:%d" % p.id] = pos
		# 구울: 잿빛, 일터와 성 사이만 오감
		var sites: Array[Vector2] = t.work_sites()
		for g in book.ghouls:
			var work: Vector2 = sites[g.id % sites.size()] if not sites.is_empty() else gate + Vector2(1.5, 0)
			var pos: Vector2 = _route_point([gate, work], _time / LOOP_SECONDS * 0.8 + g.id * 0.21) * cs
			_person(PixelArt.character("ghoul"), pos, cs, Color.WHITE if g.fed else Color(0.6, 0.6, 0.6))
			_spots["g:%d" % g.id] = pos
		# 해 질 녘: 포탈 위 작은 화살표 깜빡임 ("이제 나갈 시간", screens.md ⑱)
		var portal: Rect2i = t.map.portal_rect()
		if scene._day_done and portal.size != Vector2i.ZERO and fmod(_time, 1.0) < 0.6:
			var tip: Vector2 = (Vector2(portal.position) + Vector2(portal.size.x / 2.0, -0.15)) * cs
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-cs * 0.3, -cs * 0.4), tip + Vector2(cs * 0.3, -cs * 0.4)]), Color(0.8, 0.6, 1.0))
		# 성문 앞: 영주와 집사 세바스 (서 있기만)
		_person(PixelArt.character("lord"), (gate + Vector2(-0.6, 0.3)) * cs, cs, Color.WHITE)
		_person(PixelArt.character("sebas"), (gate + Vector2(0.6, 0.3)) * cs, cs, Color.WHITE)
		# 장날: 성문 앞 천막
		if t.castle.is_market_day():
			var tent: Vector2 = (t.castle_center() + Vector2(2.6, 2.4)) * cs
			draw_colored_polygon(PackedVector2Array([tent + Vector2(0, -cs * 0.5), tent + Vector2(cs * 0.45, cs * 0.3), tent + Vector2(-cs * 0.45, cs * 0.3)]), Color(0.8, 0.3, 0.25))
			draw_string(ThemeDB.fallback_font, tent + Vector2(-cs * 0.45, cs * 0.75), "장터", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.85, 0.6))

	## 서 있는 사람 그림 하나 (몸 가운데 = pos). 그림이 없으면 동그라미
	func _person(tex: Texture2D, pos: Vector2, cs: float, tint: Color) -> void:
		if tex == null:
			draw_circle(pos, cs * 0.18, tint)
			return
		var size := Vector2(cs * 0.75, cs * 1.125)
		draw_texture_rect(tex, Rect2(pos - size / 2.0, size), false, tint)
