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

enum Mode { SELECT, BUILD, CLEAR, GATHER }

var _run: RunState
var _t: TerritoryLogic
var _mode: Mode = Mode.SELECT
var _build_id: String = ""
var _selected_uid: int = 0
var _hover: Vector2i = Vector2i(-1, -1)

var _top: Label
var _grid: GridView
var _side: VBoxContainer
var _bar: HFlowContainer
var _prompt: Label
var _report_box: VBoxContainer
## 오른쪽 위: 세바스의 할 일 (0~4일) + 집사 지침 (day-play.md 9-2, day-events.md 1장)
var _todo_box: VBoxContainer
var _day_done: bool = false
## 성을 골랐나 (성 패널)
var _castle_selected: bool = false
## 고른 폐허 id (폐허 패널, day-play.md 9-1)
var _selected_ruin: String = ""
## 오른쪽 창: "" 동료 목록 / "gear:<유닛 id>" 장비 / "workshop" 강화·속성
var _side_view: String = ""
var _last_result: String = ""


func _ready() -> void:
	_run = GameState.run
	if _run == null or _run.territory == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_t = _run.territory
	_t.day = _run.territory_day()
	_run.sync_companions_to_territory()
	_build_ui()
	_refresh()
	if _run.prologue and _t.buildings.is_empty():
		_show_opening()
	elif _run.dawn_pending:
		_show_dawn_report()


# ── 입력 (지도 칸) ────────────────────────────────────

func _on_cell_clicked(cell: Vector2i, button: int) -> void:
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
		Mode.CLEAR:
			var reason: String = _t.clear(cell)
			_prompt.text = "개간했다." if reason == "" else "못 함: %s" % reason
		Mode.GATHER:
			var reason: String = _t.toggle_gather_zone(cell)
			_prompt.text = "채집 구역 %d곳 (오늘 채집 일꾼 %d명)" % [_t.gather_zones.size(), _t.gather_workers()] if reason == "" else "못 함: %s" % reason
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
						_prompt.text = "312년 된 폐허예요. 싸게 수리하거나, 일꾼을 보내 잔해를 뒤질 수 있어요."
					"F", "R":
						_prompt.text = "숲·바위는 「개간」으로 치우거나 「채집 구역」으로 매일 자재를 얻을 수 있어요."
					"H", "M":
						_prompt.text = "약초밭·버섯 동굴은 「채집 구역」으로 정하면 일꾼이 매일 캐 와요."
					_:
						_prompt.text = "빈 땅이에요. 아래 건물 바에서 지을 건물을 고른 뒤 여기를 클릭하세요."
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
			_prompt.text = "채집 구역: 숲(자재 2)·바위(자재 1, 철광석 가끔)·약초밭(약초)·버섯 동굴(버섯)을 클릭해 정하기/풀기. 공사에 안 쓴 일꾼이 번호 순서대로 가요."
		Mode.SELECT:
			_prompt.text = "아래 건물 바에서 지을 건물을 고르고 빈 땅(갈색)을 클릭하세요. 지은 건물·성을 클릭하면 정보가 나와요."
	_refresh()


# ── 낮 진행 ───────────────────────────────────────────

func _start_day() -> void:
	_day_done = true
	_set_mode(Mode.SELECT)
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
	var go := Button.new()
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
	lines.append("영지: 피 %d · 금화 %d · 자재 %d · 식량 %d · 주민 %d · 일꾼 %d명" % [_t.blood, _t.gold, _t.material, _t.food, _t.residents, _t.workers()])
	var todos: Array[Dictionary] = _t.todos_today()
	if not todos.is_empty():
		lines.append("오늘의 할 일: " + " / ".join(todos.map(func(todo: Dictionary) -> String: return ("✓ " if _t.todos_done.has(todo.id) else "") + String(todo.text))))
	for line in lines:
		var label := Label.new()
		label.text = "· " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_box.add_child(label)
	var ok := Button.new()
	ok.text = "영지 설계 ▶"
	ok.pressed.connect(func() -> void:
		_run.dawn_pending = false
		_report_box.visible = false)
	_report_box.add_child(ok)
	_report_box.visible = true


func _loot_label(key: String, amount: int) -> String:
	var label: String = {"blood": "피", "gold": "금화", "material": "자재", "meat": "고기", "residents": "주민", "exp": "경험치"}.get(key, "")
	return "%s %d" % [label if label != "" else _item_name(key), amount]


# ── 표시 ──────────────────────────────────────────────

func _refresh() -> void:
	if _t == null:
		return
	var finished: Array[String] = []
	if not _day_done:  # 낮이 지나면 날이 바뀌므로 다음 날 할 일을 미리 끝내지 않게
		finished = _t.check_todos()
	if not finished.is_empty():
		_prompt.text = " / ".join(finished)
	var under: int = _t.under_construction()
	_top.text =("0일 낮" if _run.prologue else "%d일 새벽" % _run.territory_day()) + " · 피 %d/%d · 금화 %d · 자재 %d · 식량 %d (하루 -%d) · 주민 %d/%d · 행복 %d · 공포 %d · 일꾼 %d (공사·뒤지기 %d · 채집 %d)" % [
		_t.blood, _t.blood_cap(), _t.gold, _t.material, _t.food, _t.food_need(),
		_t.residents, _t.housing(), _t.happiness, _t.fear, _t.workers(), under, _t.gather_workers()]
	_grid.queue_redraw()
	_refresh_bar()
	_refresh_todos()
	_refresh_side()


## 세바스의 할 일 3개 (0~4일) + 집사 지침 버튼
func _refresh_todos() -> void:
	for child in _todo_box.get_children():
		child.queue_free()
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
	var directive_row := HFlowContainer.new()
	var title := Label.new()
	title.text = "집사 지침: %s" % TerritoryLogic.DIRECTIVES.get(_t.directive, "(안 고름)")
	title.add_theme_font_size_override("font_size", 13)
	directive_row.add_child(title)
	for id: String in TerritoryLogic.DIRECTIVES:
		var button := Button.new()
		button.text = TerritoryLogic.DIRECTIVES[id]
		button.toggle_mode = true
		button.button_pressed = _t.directive == id
		button.add_theme_font_size_override("font_size", 12)
		button.disabled = _day_done
		button.tooltip_text = "낮 사건을 세바스가 이 경향대로 처리해요 (day-events.md)"
		button.pressed.connect(func() -> void:
			_t.set_directive(id)
			_refresh())
		directive_row.add_child(button)
	_todo_box.add_child(directive_row)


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


func _refresh_bar() -> void:
	for child in _bar.get_children():
		child.queue_free()
	for data in TerritoryLogic.buildable_list(3):
		var button := Button.new()
		var cost: PackedStringArray = []
		if data.cost_gold > 0:
			cost.append("금%d" % data.cost_gold)
		if data.cost_material > 0:
			cost.append("자%d" % data.cost_material)
		if data.cost_blood > 0:
			cost.append("피%d" % data.cost_blood)
		button.text = "%s\n%s" % [data.display_name, " ".join(cost)]
		button.tooltip_text = "%d×%d · %d일 · %s" % [data.size.x, data.size.y, data.build_days, data.effect_text]
		button.disabled = data.unlock_stage > _t.stage or _day_done
		if data.unlock_stage > _t.stage:
			button.text = "%s\n(영지 %d단계)" % [data.display_name, data.unlock_stage]
		button.custom_minimum_size = Vector2(92, 46)
		button.pressed.connect(_set_mode.bind(Mode.BUILD, data.id))
		_bar.add_child(button)
	var clear := Button.new()
	clear.text = "개간\n숲·바위"
	clear.custom_minimum_size = Vector2(80, 46)
	clear.disabled = _day_done
	clear.pressed.connect(_set_mode.bind(Mode.CLEAR))
	_bar.add_child(clear)
	var gather := Button.new()
	gather.text = "채집 구역\n%d곳" % _t.gather_zones.size()
	gather.custom_minimum_size = Vector2(80, 46)
	gather.disabled = _day_done
	gather.pressed.connect(_set_mode.bind(Mode.GATHER))
	_bar.add_child(gather)
	var day := Button.new()
	day.text = "낮 시작 ▶"
	day.custom_minimum_size = Vector2(110, 46)
	day.disabled = _day_done
	day.pressed.connect(_start_day)
	_bar.add_child(day)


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
	if _selected_ruin != "":
		_ruin_view(_selected_ruin)
		return
	if _castle_selected:
		_side_label("성", 20)
		_side_label("처음부터 있는 영주의 성 (4×4). 주민 %d명을 품어요." % TerritoryLogic.CASTLE_CAPACITY, 13)
		_search_button("cellar")
		_side_label("지금 되는 것
· 낮 시작 (아래 버튼)
· 저장: 해 질 녘 출발할 때 자동", 13)
		_side_label("아직 없는 것 (연결 단계)
· 세바스의 찬장 (하급 회복약 하루 2개)
· 의뢰 게시판
· 카드 장착 · 수동 저장
· 승급 의식 (주민 30 + 피 100 + 보스)", 13)
		return
	var b: Dictionary = _t.by_uid(_selected_uid)
	if not b.is_empty():
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		_side_label(data.display_name, 20)
		if b.days_left > 0:
			_side_label("짓는 중: %d일 남음" % b.days_left, 14)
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
				for key in ["gold", "material", "blood"]:
					if cost[key] > 0:
						parts.append("%s %d" % [{"gold": "금화", "material": "자재", "blood": "피"}[key], cost[key]])
				for item: String in cost["items"]:
					parts.append("%s %d (가진 것 %d)" % [_item_name(item), cost["items"][item], _t.items.get(item, 0)])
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
		var remove := Button.new()
		remove.text = "철거 (비용 50% 환불)"
		remove.disabled = _day_done
		remove.pressed.connect(func() -> void:
			_t.demolish(b.uid)
			_selected_uid = 0
			_refresh())
		_side.add_child(remove)
		return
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
		_side_label("%s Lv%d · 영지 %s · 피로 %d · 충성 %d\n   %s" % [unit.display_name, info.level, info.aptitude, info.fatigue, info.get("loyalty", 50), where], 13)
	_side_label("재료: " + (", ".join(_t.items.keys().map(func(k: String) -> String: return "%s %d" % [_item_name(k), _t.items[k]])) if not _t.items.is_empty() else "없음"), 12)
	var bonuses: Array[String] = _t.night_bonuses()
	_side_label("밤 보너스: " + (", ".join(bonuses.map(func(id: String) -> String: return TerritoryLogic.BONUS_TEXT.get(id, id))) if not bonuses.is_empty() else "없음 (건물을 2레벨로 올리면 생겨요)"), 12)


## 폐허 패널: 수리 · 잔해 뒤지기 (day-play.md 9-1)
func _ruin_view(ruin_id: String) -> void:
	var r: Dictionary = _t.map.ruin(ruin_id)
	var data: BuildingData = TerritoryLogic.building_data(r.building)
	_side_label(r.name, 20)
	_side_label("수리하면 %s (%d×%d): %s" % [data.display_name, data.size.x, data.size.y, data.effect_text], 13)
	var reason: String = _t.repair_block_reason(ruin_id)
	var repair := Button.new()
	repair.text = "수리 — 금화 %d · 자재 %d · 일꾼 1, 오늘 낮에 끝남%s" % [r.repair_gold, r.repair_material, "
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
		var parts: PackedStringArray = ["금화 %d" % cost.gold]
		for item: String in cost["items"]:
			parts.append("%s %d" % [_item_name(item), cost["items"][item]])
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
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	_top = Label.new()
	_top.add_theme_font_size_override("font_size", 15)
	root.add_child(_top)
	_prompt = Label.new()
	_prompt.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	root.add_child(_prompt)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)
	_grid = GridView.new()
	_grid.scene = self
	_grid.custom_minimum_size = Vector2(_t.map.size()) * 14.0
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_stretch_ratio = 1.4
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_grid)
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
	_bar = HFlowContainer.new()
	_bar.add_theme_constant_override("h_separation", 6)
	root.add_child(_bar)
	_report_box = VBoxContainer.new()
	_report_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_report_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_report_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_report_box.custom_minimum_size = Vector2(520, 0)
	_report_box.visible = false
	add_child(_report_box)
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
			scene._on_cell_clicked(Vector2i(click.position / cs), click.button_index)
			accept_event()

	func _draw() -> void:
		var cs: float = cell_size()
		var t: TerritoryLogic = scene._t
		var map_size: Vector2i = t.map.size()
		for y in map_size.y:
			for x in map_size.x:
				var cell := Vector2i(x, y)
				var ch: String = t.ground(cell)
				var color: Color = GROUND_COLORS.get(ch if ch != "B" else ".", Color.BLACK)
				draw_rect(Rect2(Vector2(cell) * cs, Vector2(cs, cs)).grow(-1), color)
				if ch == "F":
					draw_colored_polygon(PackedVector2Array([Vector2(cell) * cs + Vector2(cs / 2, 5), Vector2(cell) * cs + Vector2(cs - 6, cs - 6), Vector2(cell) * cs + Vector2(6, cs - 6)]), Color(0.15, 0.35, 0.18))
				elif ch == "R":
					draw_circle(Vector2(cell) * cs + Vector2(cs, cs) / 2.0, cs * 0.3, Color(0.5, 0.5, 0.52))
				elif ch == "H":
					for k in 3:
						draw_line(Vector2(cell) * cs + Vector2(cs * (0.25 + 0.25 * k), cs * 0.8), Vector2(cell) * cs + Vector2(cs * (0.25 + 0.25 * k), cs * 0.35), Color(0.45, 0.8, 0.35), 2.0)
				elif ch == "M":
					draw_circle(Vector2(cell) * cs + Vector2(cs, cs) / 2.0, cs * 0.25, Color(0.75, 0.45, 0.55))
		for i in t.gather_zones.size():
			var key: String = t.gather_zones[i]
			var zone := Vector2(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))
			var working: bool = i < t.gather_workers()
			draw_rect(Rect2(zone * cs, Vector2(cs, cs)).grow(-2), Color(0.3, 0.85, 1.0) if working else Color(0.3, 0.85, 1.0, 0.35), false, 2.0)
			draw_string(ThemeDB.fallback_font, zone * cs + Vector2(3, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.95, 1.0))
		draw_string(ThemeDB.fallback_font, Vector2(8.5, 10.2) * cs, "성", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		if t.search_orders.has("cellar"):
			draw_string(ThemeDB.fallback_font, Vector2(8.2, 11.6) * cs, "지하 뒤지는 중", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.8, 0.4))
		# 폐허: 점선 같은 테두리 + 이름 (고르면 금색)
		for r: Dictionary in t.map.ruins:
			if r.building == "" or t.repaired_ruins.has(r.id):
				continue
			var rsize: Vector2 = Vector2(TerritoryLogic.building_data(r.building).size)
			var rrect := Rect2(Vector2(r.x, r.y) * cs, rsize * cs).grow(-2)
			var selected: bool = scene._selected_ruin == r.id
			draw_rect(rrect, Color(1.0, 0.85, 0.3) if selected else Color(0.6, 0.55, 0.45, 0.8), false, 3.0 if selected else 1.5)
			draw_line(rrect.position, rrect.end, Color(0.45, 0.4, 0.35), 1.0)
			var mark: String = " (뒤지는 중)" if t.search_orders.has(r.id) else ("" if t.searches_left(r.id) > 0 else " (빈)")
			draw_string(ThemeDB.fallback_font, rrect.position + Vector2(2, 12), "폐허" + mark, HORIZONTAL_ALIGNMENT_LEFT, maxf(rrect.size.x - 2, cs * 2), 11, Color(0.85, 0.8, 0.7))
		if scene._castle_selected:
			draw_rect(Rect2(Vector2(8, 8) * cs, Vector2(4, 4) * cs), Color(1.0, 0.85, 0.3), false, 3.0)
		for b in t.buildings:
			var data: BuildingData = TerritoryLogic.building_data(b.id)
			var rect := Rect2(Vector2(b.pos) * cs, Vector2(data.size) * cs).grow(-2)
			var building_color := Color(0.6, 0.45, 0.25) if b.days_left == 0 else Color(0.4, 0.35, 0.3, 0.7)
			draw_rect(rect, building_color)
			if b.uid == scene._selected_uid:
				draw_rect(rect, Color(1.0, 0.85, 0.3), false, 3.0)
			var label: String = data.display_name + (" (%d일)" % b.days_left if b.days_left > 0 else (" Lv%d" % b.get("level", 1) if data.max_level > 1 else ""))
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 16), label, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 6, 13, Color.WHITE)
			if b.assigned != "":
				draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 32), "★" + scene._run.roster()[b.assigned].display_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 6, 12, Color(1.0, 0.9, 0.5))
		# 지을 자리 미리 보기
		if scene._mode == Mode.BUILD and scene._hover.x >= 0:
			var data: BuildingData = TerritoryLogic.building_data(scene._build_id)
			var ok: bool = t.place_block_reason(scene._build_id, scene._hover) == ""
			draw_rect(Rect2(Vector2(scene._hover) * cs, Vector2(data.size) * cs), Color(0.3, 1.0, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.3, 0.35))
			if data.id == "canteen" or data.id == "gallows":
				var radius: float = (8.0 if data.id == "canteen" else 6.0) * cs
				draw_circle((Vector2(scene._hover) + Vector2(data.size) / 2.0) * cs, radius, Color(1, 1, 1, 0.25), false, 1.5)
