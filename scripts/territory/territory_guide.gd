class_name TerritoryGuide
extends Control
## 세바스의 안내 고리 (C-027 5장, screens.md ⑧-1). 웹으로 치면 화면 맨 위에 깔리는 「투어」 오버레이:
## 다음에 누를 곳에 둥근 고리 + 세바스 한 줄. 무엇을 누를지만 알려 주고, 무엇을 고를지는 플레이어 몫.
## - 꼭 따라가기 (hard, 1일 아침): 화면을 어둡게 하고 고리 자리만 뚫어 둠 (다른 곳은 안 눌림), 시계 멈춤
## - 가벼운 안내 (soft, 1~3일): 고리만 깜빡, 다른 곳도 다 눌림. 60초 동안 안 되면 한 번 「주인님?」
## - 단계는 해낸 일로 넘어감 (고리를 안 눌러도 그 일이 되면). 단계 글은 data/territory/guide.tres, 조건 · 대상은 여기서 id로

const TABLE_PATH: String = "res://data/territory/guide.tres"
const GOLD: Color = Color(1.0, 0.85, 0.35)
const SHADE: Color = Color(0, 0, 0, 0.55)
const NUDGE_SECONDS: float = 60.0

var scene: Node
var _t: TerritoryLogic
var table: GuideTable
## 지금 단계 ({} = 없음) · 고리 자리 (화면 좌표, 크기 0 = 지도 아무 데나)
var step: Dictionary = {}
var target: Rect2 = Rect2()
var _shades: Array[ColorRect] = []
var _say: PanelContainer
var _say_label: Label
var _notes: Dictionary = {}
var _soft_id: String = ""
var _soft_time: float = 0.0
var _nudged: Dictionary = {}
var _pulse: float = 0.0
var _last_id: String = ""


func setup(p_scene: Node) -> void:
	scene = p_scene
	_t = scene._t
	table = load(TABLE_PATH)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var shade := ColorRect.new()
		shade.color = SHADE
		shade.mouse_filter = Control.MOUSE_FILTER_STOP  # 꼭 따라가기: 구멍 밖은 안 눌림
		shade.visible = false
		add_child(shade)
		_shades.append(shade)
	_say = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.16, 0.95)
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	_say.add_theme_stylebox_override("panel", style)
	_say.visible = false
	add_child(_say)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_say.add_child(row)
	_say_label = Label.new()
	_say_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say_label.custom_minimum_size = Vector2(260, 0)
	_say_label.add_theme_color_override("font_color", Color(0.9, 0.85, 1.0))
	row.add_child(_say_label)
	var close := Button.new()
	close.name = "GuideClose"
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "안내 끄기 (메뉴 ≡ 에서 다시 켬)"
	close.pressed.connect(func() -> void:
		set_on(false)
		scene._log("세바스: 알겠습니다. 알아서 하시지요."))
	row.add_child(close)


func set_on(on: bool) -> void:
	_t.guide_on = on
	_refresh()


## 화면이 알려 주는 일 (일 · 집 고르기 버튼을 눌렀음)
func note(kind: String) -> void:
	_notes[kind] = true


func is_done(id: String) -> bool:
	return _t.guide_done.has(id)


## 꼭 따라가기 중이라 시계를 멈추나 (공사 · 식당 짓기 기다림은 시계가 흐름)
func holds_clock() -> bool:
	if not _t.guide_on or step.is_empty() or step.strength != "hard":
		return false
	match String(step.id):
		"h_site", "h_place":
			return false
		"h_builder":  # 명단을 여는 동안 · 일을 고르는 동안은 멈춤
			return true
		"h_owner":
			return _canteen_ready()
		"h_canteen":
			return _t.buildings.all(func(b: Dictionary) -> bool: return b.id != "canteen")
		"h_house":
			return not _house_ordered()
	return true


func _process(delta: float) -> void:
	if scene == null:
		return
	_pulse += delta
	_refresh()
	if not step.is_empty() and step.strength == "soft":
		if _soft_id != String(step.id):
			_soft_id = String(step.id)
			_soft_time = 0.0
		_soft_time += delta
	queue_redraw()


## 지금 단계 고르기 · 끝난 단계 넘기기 · 고리 자리 · 어두운 판
func _refresh() -> void:
	step = {}
	if _t == null or not _t.guide_on or scene._day_done:
		_hide_all()
		return
	for s: Dictionary in table.steps:
		var id: String = s.id
		if is_done(id):
			continue
		if _done(id):
			_t.guide_done.append(id)
			if id == "h_owner":
				scene._log("세바스: 이제부터는 맡기겠습니다.")
			continue
		if s.strength == "hard":
			step = s
			break
		if _when(id):
			step = s
			break
	if step.is_empty():
		_hide_all()
		return
	if String(step.id) != _last_id:
		_last_id = String(step.id)
		_on_new_step(_last_id)
	target = _target_rect(String(step.id))
	var dark: bool = step.strength == "hard" and target.size != Vector2.ZERO
	if step.id == "h_owner" and not _canteen_ready():
		dark = false  # 식당을 짓는 중: 기다리는 동안 건축을 늘리는 등 다른 것도 누를 수 있게
	if dark and scene._report_box.is_visible_in_tree() and not scene._report_panel.get_global_rect().encloses(target):
		dark = false  # 가운데 창 (1일 「지붕」 등)이 떠 있으면 그 창부터 누를 수 있게 어둡게 안 함
	_layout_shades(dark)
	var text: String = String(step.text)
	if _second_look(String(step.id)) and String(step.get("text2", "")) != "":
		text = String(step.text2)
	if step.strength == "soft" and _soft_time >= NUDGE_SECONDS and not _nudged.has(step.id):
		text = "주인님? " + text
		if _soft_time >= NUDGE_SECONDS + 3.0:
			_nudged[step.id] = true
	_say_label.text = "세바스: " + text
	_say.visible = true
	_say.reset_size()
	var view: Vector2 = get_viewport_rect().size
	var size: Vector2 = _say.get_combined_minimum_size()
	var pos := Vector2((view.x - size.x) / 2.0, view.y - size.y - 60.0)
	if target.size != Vector2.ZERO:
		pos = Vector2(clampf(target.get_center().x - size.x / 2.0, 8.0, view.x - size.x - 8.0), target.end.y + 14.0)
		if pos.y + size.y > view.y - 8.0:
			pos.y = target.position.y - size.y - 14.0
	_say.position = pos


## 단계의 둘째 모습: 일 정하기 = 명단을 열었음 · 요리사 = 식당을 아직 짓는 중
func _second_look(id: String) -> bool:
	match id:
		"h_decide":  # 1일 떠돌이 카드
			return find_target("WandererCards") != null
		"h_builder":
			return scene._side_view == "residents"
		"h_owner":
			return not _canteen().is_empty() and not _canteen_ready()
	return false


func _canteen_ready() -> bool:
	return not _canteen().is_empty() and int(_canteen().days_left) == 0


## 꼭 따라가기 새 단계: 지난 단계에 연 창 (건물 창 · 건설 카드 창 · 명단)을 닫음. 건설 단계는 건설 탭을 그대로 둠
func _on_new_step(id: String) -> void:
	if not id.begins_with("h_") or id in ["h_gate", "h_decide", "h_place"]:
		return
	if id not in ["h_house", "h_canteen"] and scene._tabs.active == "build":
		scene._tabs.toggle("")
	if scene._selection_open():
		scene._close_selection()


## 일 정하기: 명단에서 일이 없는 영지민 중 화면 맨 위 줄의 [일 ▾]
func _idle_row() -> Rect2:
	var best: Rect2 = Rect2()
	for p in _t.book.people:
		if String(p.job_pref) == "":
			var r: Rect2 = _node_rect("RowJob_%d" % int(p.id))
			if r.size != Vector2.ZERO and (best.size == Vector2.ZERO or r.position.y < best.position.y):
				best = r
	return best if best.size != Vector2.ZERO else _node_rect("RowJob_*")


func _hide_all() -> void:
	for shade in _shades:
		shade.visible = false
	if _say != null:
		_say.visible = false
	target = Rect2()


## 어두운 판 4장 (위 · 아래 · 왼쪽 · 오른쪽)으로 고리 자리만 뚫음
func _layout_shades(on: bool) -> void:
	var view: Vector2 = get_viewport_rect().size
	var hole: Rect2 = target.grow(6.0)
	var rects: Array[Rect2] = [Rect2(0, 0, view.x, hole.position.y), Rect2(0, hole.end.y, view.x, view.y - hole.end.y),
		Rect2(0, hole.position.y, hole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, view.x - hole.end.x, hole.size.y)]
	for i in 4:
		_shades[i].visible = on
		_shades[i].position = rects[i].position
		_shades[i].size = rects[i].size.max(Vector2.ZERO)


func _draw() -> void:
	if step.is_empty() or target.size == Vector2.ZERO:
		return
	var soft: bool = step.strength == "soft"
	var big: bool = soft and _soft_time >= NUDGE_SECONDS and not _nudged.has(step.id)
	var radius: float = maxf(target.size.x, target.size.y) / 2.0 + 10.0 + 4.0 * sin(_pulse * 5.0) + (18.0 if big else 0.0)
	var alpha: float = 0.55 + 0.45 * sin(_pulse * 3.0) if soft else 1.0
	draw_arc(target.get_center(), radius, 0, TAU, 48, Color(GOLD, alpha), 4.0)


# ── 조건 ──────────────────────────────────────────────

func _canteen() -> Dictionary:
	for b in _t.buildings:
		if b.id == "canteen":
			return b
	return {}


func _decided() -> bool:
	var gate: GateLogic = _t.gate
	return gate.gate_day == _t.day and gate.total_today - gate.applicants.size() >= 1


func _has(id: String) -> bool:
	return _t.buildings.any(func(b: Dictionary) -> bool: return b.id == id)


## 이 단계가 이미 이뤄졌나 (해낸 일로 넘어감)
func _done(id: String) -> bool:
	match id:
		"h_gate":
			return _t.gate.gate_day == _t.day
		"h_decide":
			return _decided()
		"h_place":
			return not _t.only_start_village()
		"h_builder":  # 2026-12-09: 처음엔 다 일 없음 → 건축을 한 명이라도
			return _t.book.people.any(func(p: Dictionary) -> bool: return p.job_pref == "build") or _t.buildings.any(func(b: Dictionary) -> bool: return not b.get("start", false) and b.days_left == 0)
		"h_site":
			return _t.buildings.any(func(b: Dictionary) -> bool: return not b.get("start", false) and b.days_left == 0 and String(b.get("ruin", "")) == "")
		"h_house":  # 2026-12-09: 첫 움막 뒤 하나 더 (주문만 해도) — 떠돌이 셋은 집 2채
			return _houses_ordered() >= 2
		"h_canteen":
			return _has("canteen")
		"h_owner":
			return not _canteen().is_empty() and _t.has_owner(_canteen())
		"s_speed":
			return scene._speed_used
		"s_fell":
			return not _t.clear_orders.is_empty()
		"s_idle":
			return scene._side_view == "residents"
		"s_bed":  # C-039: 근무 시간을 한 번 바꿔 보거나 1일이 지나면
			return _t.day >= 2 or _t.work_hours != _t.rules.work_end_minute / 60
		"s_pantry":
			return _has("pantry")
		"s_dorm":
			return _has("dormitory")
		"s_check":
			return bool(scene._pref("todo_open", true))
		"s_skip":  # C-034 ⑦: 한 번 눌러 보면
			return scene._skipping
		"s_gaze":  # C-034 ⑥: 2일에 한 번 써 보거나 2일이 지나면
			return _t.day > _t.rules.gaze_from_day or _t.life.gaze_left() < _t.rules.gaze_per_day
		"s_bonfire":  # C-034 ①: 첫 사냥 날 (inspection_day = 3일) 한 번 — 오늘부터 18:00엔 안 물어봄
			return _t.day > _t.rules.inspection_day
	return false


## 가벼운 안내가 뜨는 때 (1~3일)
func _when(id: String) -> bool:
	if _t.day > _t.rules.inspection_day:
		return false
	match id:
		"s_speed":
			return _t.day == 1 and _t.minute >= 180
		"s_fell":
			return _t.wood < 10
		"s_idle":
			return _t.work_status().any(func(w: Dictionary) -> bool: return w.id == "idle")
		"s_bed":  # 1일 18:00: 근무 시간 −/+ 를 가리킴
			return _t.day == 1 and _t.minute >= 720
		"s_pantry":
			return _t.day >= 2 and _t.build_lock("pantry") == ""
		"s_dorm":
			return _t.day == _t.rules.inspection_day
		"s_check":
			return _t.day == _t.rules.inspection_day and _t.minute >= 360
		"s_skip":
			return scene.can_skip()
		"s_gaze":
			return _t.day == _t.rules.gaze_from_day and _t.minute >= 120
		"s_bonfire":
			return _t.day == _t.rules.inspection_day and _t.minute >= 600 and _t.life.bonfire_open()
	return false


# ── 고리 자리 ─────────────────────────────────────────

## 이 단계의 고리 자리 (화면 좌표). 없으면 크기 0
func _target_rect(id: String) -> Rect2:
	match id:
		"h_decide":
			if find_target("WandererCards") != null:  # 1일 떠돌이 3명: 뒤집힌 카드 → 다 뒤집으면 「함께 영지로」
				return _node_rect("WandererBack_*") if find_target("WandererBack_*") != null else _node_rect("WandererGo")
			var a: Rect2 = _node_rect("GateAccept")
			var r: Rect2 = _node_rect("GateReject")
			return a.merge(r) if a.size != Vector2.ZERO and r.size != Vector2.ZERO else a
		"h_place":  # 움막 짓기 도구를 쥐고 있으면 고리 없음, 놓쳤으면 건설 탭 → 움막
			return Rect2() if scene._mode == scene.Mode.BUILD else _build_path("house", "hovel")
		"h_builder":  # 👥 명단 → 첫 영지민 줄의 [일 ▾]
			if scene._side_view != "residents":
				return _node_rect("PeopleButton")
			return _idle_row()
		"h_site":
			for b in _t.buildings:
				if not b.get("start", false) and b.days_left > 0:
					return _world_rect(Vector2(b.pos), Vector2(TerritoryLogic.building_data(b.id).size))
		"h_house":
			return _build_path("house", "hovel")
		"h_canteen":
			return _build_path("food", "canteen")
		"h_owner":
			var c: Dictionary = _canteen()
			if c.is_empty():
				return Rect2()
			if scene._selected_uid == int(c.uid):
				return _node_rect("OwnerSlot")
			return _world_rect(Vector2(c.pos), Vector2(TerritoryLogic.building_data(c.id).size))
		"s_speed":
			return _node_rect("SpeedFast")
		"s_fell":
			return _node_rect("ToolButton_fell")  # 아래 둥근 아이콘 줄에 늘 있음
		"s_idle":
			return _node_rect("PeopleButton")
		"s_bed":
			return _node_rect("WorkHoursLess")
		"s_pantry":
			return _build_path("food", "pantry")
		"s_dorm":
			return _build_path("house", "dormitory")
		"s_check":
			return _node_rect("TodoPanel")
		"s_skip":
			return _node_rect("SkipButton")
		"s_gaze":  # 영주 집 (3×3)
			return _world_rect(_t.castle_center() - Vector2(1.5, 1.5), Vector2(3, 3))
		"s_bonfire":
			return _node_rect("BonfirePlan")
	return Rect2()


## 건설 탭 → 칩 → 건물 줄 (고리가 세 번 움직임, C-028 5장). 짓기 도구를 쥐었으면 지도 (자리는 플레이어가)
func _build_path(chip: String, building: String) -> Rect2:
	if scene._mode == scene.Mode.BUILD and scene._build_id == building:
		return Rect2()
	var tabs: TerritoryTabs = scene._tabs
	if tabs.active != "build":
		return _node_rect("Tab_build")
	if tabs.chip != chip:
		return _node_rect("BuildChip_" + chip)
	return _node_rect("BuildItem_" + building)


## 시작 마을 말고 움막 · 오두막을 하나라도 주문했나 (C-038)
func _house_ordered() -> bool:
	return _houses_ordered() > 0


func _houses_ordered() -> int:
	return _t.buildings.filter(func(b: Dictionary) -> bool: return not b.get("start", false) and b.id in ["hovel", "house"]).size()


## 이름으로 찾은 보이는 UI의 화면 사각형 (지워지는 중인 옛 노드는 건너뜀)
func _node_rect(node_name: String) -> Rect2:
	var found: Control = find_target(node_name)
	return found.get_global_rect() if found != null else Rect2()


func find_target(node_name: String) -> Control:
	for node in scene.find_children(node_name, "Control", true, false):
		var c: Control = node
		if c.is_visible_in_tree() and not c.is_queued_for_deletion():
			return c
	return null


## 지도 칸 사각형 → 화면 좌표
func _world_rect(cell: Vector2, size: Vector2) -> Rect2:
	var grid: Control = scene._grid
	var a: Vector2 = grid.global_position + grid.cell_to_screen(cell)
	var b: Vector2 = grid.global_position + grid.cell_to_screen(cell + size)
	return Rect2(a, b - a)
