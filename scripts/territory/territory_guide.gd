class_name TerritoryGuide
extends Control
## 영지의 세바스 안내 (C-027 5장 · C-061, screens.md ⑧-2). 웹으로 치면 화면 맨 위에 깔리는 「투어」 오버레이.
## - 1일 꼭 따라가기 (steps, [안내 받기]일 때만): 단계가 바뀌면 세바스 대화창 한두 마디 → 화면을 어둡게 하고 고리 자리만 뚫어 둠
##   (다른 곳은 안 눌림), 시계 멈춤. 단계는 해낸 일로 넘어감 (고리를 안 눌러도 그 일이 되면)
## - 처음 하는 일 (first): 영지의 조건을 여기서 살피다가 처음 맞으면 GameState.first(id) → 대화창 → 고리 15초 (FirstGuide)
## 단계 글 · 대사는 data/territory/guide.tres, 조건 · 대상은 여기서 id로

const TABLE_PATH: String = "res://data/territory/guide.tres"
const GOLD: Color = Color(1.0, 0.85, 0.35)
const SHADE: Color = Color(0, 0, 0, 0.55)
## 말풍선 자리를 찾는 방향 (왼쪽 → 위 → 오른쪽 → 아래) · 바 · 알림과 띄우는 틈
const DIRS: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
const BAR_GAP: float = 6.0
## 처음 안내 조건을 살피는 간격 (실제 초)
const CHECK_SECONDS: float = 0.5
## 1장이 끝난 뒤 갈림길 고리가 남는 초 (임시 값, C-004): 그동안 다른 처음 안내는 기다림
const GATE_RING_SECONDS: float = 60.0
## 자원 바에 처음부터 있는 자원: 이것 말고 처음 얻으면 first_new_resource
const START_RESOURCES: Array[String] = ["blood", "gold", "wood", "stone", "food"]
## 처음 다 지으면 안내가 뜨는 건물 → 안내 id
const FIRST_BUILT: Dictionary = {"tax_office": "first_tax", "smithy": "first_smithy", "hospital": "first_hospital", "bakery": "first_bakery"}

var scene: Node
var _t: TerritoryLogic
var table: GuideTable
## 지금 단계 ({} = 없음) · 고리 자리 (화면 좌표, 크기 0 = 지도 아무 데나)
var step: Dictionary = {}
var target: Rect2 = Rect2()
## 어두운 판에 뚫을 구멍: 보통 고리 자리, 칸 「+」 목록이 열렸으면 목록 창 전체 (다른 줄 · 정렬 · 닫기도 눌림, C-101)
var _hole: Rect2 = Rect2()
## 이번 고리가 칸 「+」 목록의 줄들인가 (C-101: 네모 고리 · 목록 창을 피하는 말풍선 · text_pick)
var _in_picker: bool = false
var _shades: Array[ColorRect] = []
var _say: PanelContainer
var _say_label: Label
var _notes: Dictionary = {}
var _pulse: float = 0.0
var _last_id: String = ""
var _check_wait: float = 0.0
## 해낸 단계의 대사 (done_say): 다음 단계 대사 앞에 붙여 한 대화창으로 (대화창이 겹치면 앞의 것이 닫히니)
var _pending_say: Array[String] = []
var _lead_gate: bool = false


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
	_say.add_theme_stylebox_override("panel", CozyTheme.window(8.0))  # 밝은 종이 (C-217)
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say.visible = false
	add_child(_say)
	_say_label = Label.new()
	_say_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say_label.custom_minimum_size = Vector2(260, 0)
	_say_label.add_theme_color_override("font_color", CozyTheme.INK)
	_say.add_child(_say_label)
	# 꼭 따라가기 · 갈림길로 이끄는 동안 · 확인 창 · 출발하는 중엔 처음 안내가 줄에서 기다림
	_gs().first_guide.hold = func() -> bool: return is_instance_valid(self) and (hard_active() or _leading_to_gate() or ConfirmBox.is_open() or scene._leaving or is_instance_valid(scene._map_scene))  # 지도 위 연출 중에도 (C-231)


func _exit_tree() -> void:
	if _gs().first_guide != null:
		_gs().first_guide.hold = Callable()
		_gs().first_guide.clear()


func set_on(on: bool) -> void:
	_t.guide_on = on
	if not on:
		_gs().first_guide.clear()
	_refresh()


## 갈림길 고리가 떠 있는데 다른 곳을 누름 = 낮을 더 쓰기로 함: 기다리던 처음 안내를 다시 보여 줌
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or not _lead_gate or _gs().guide_busy():
		return
	if not scene.portal_rect().grow(8.0).has_point(click.position):
		_lead_gate = false


## 화면이 알려 주는 일 (일 · 집 고르기 버튼을 눌렀음)
func note(kind: String) -> void:
	_notes[kind] = true


func is_done(id: String) -> bool:
	return _t.guide_done.has(id)


## 1장이 끝나고 갈림길 고리로 밤을 가리키는 중인가 (다른 처음 안내가 이 고리를 덮지 않게)
func _leading_to_gate() -> bool:
	return _lead_gate and (_gs().first_guide.busy() or _gs().first_guide.ringing())


## 카메라를 갈림길로 옮기고 (아래 바 · 건물 창에 안 가리게) 세바스 대사 → 갈림길 고리
func lead_to_gate(lines: Array[String]) -> void:
	show_gate()
	_lead_gate = true
	_gs().first_guide.say_ring(lines, func() -> Rect2: return scene.portal_rect() if is_instance_valid(self) else Rect2(), GATE_RING_SECONDS)


## 화면을 갈림길로 (짓기 · 도로 · 옮기기 도구 끄기 → 카드 창 접기 → 고른 창 닫기, C-253 「출정 가능 ›」도 씀)
func show_gate() -> void:
	if scene._mode in [scene.Mode.BUILD, scene.Mode.ROAD, scene.Mode.MOVE]:
		scene._set_mode(scene.Mode.SELECT)
	scene._tabs.toggle("")
	if scene._selection_open():
		scene._close_selection()
	var portal: Rect2i = _t.map.portal_rect()
	scene._grid.focus_cell(Vector2(portal.position) + Vector2(portal.size) / 2.0)


## 1일 꼭 따라가기 중인가
func hard_active() -> bool:
	return _t.guide_on and not step.is_empty()


## 꼭 따라가기 중이라 시계를 멈추나 (공사 · 벌목장 짓기 · 나무 모으기 기다림은 시계가 흐름)
func holds_clock() -> bool:
	if not hard_active():
		return false
	match String(step.id):
		"h_site", "h_place", "h_gate":  # C-076 ④: 떠돌이가 와도 공사는 계속 (시계 흐름)
			return false
		"h_canteen":
			return not _has("canteen") and _t.can_pay(_t.build_cost("canteen"))
	return true


func _process(delta: float) -> void:
	if scene == null:
		return
	_pulse += delta
	if _t != null and _t.guide_on:
		_hovel_line()
	_refresh()
	_check_wait -= delta
	if _check_wait <= 0.0:
		_check_wait = CHECK_SECONDS
		_check_firsts()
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
				scene._log("세바스: 저녁부터 따뜻한 밥이 나옵니다. 갈림길을 누르면 해 질 녘까지 넘깁니다.")  # 서장 7단계 끝 (C-139 · C-150)
			_pending_say.append_array(_on_step_done(s))
			continue
		step = s
		break
	if step.is_empty():
		if not _pending_say.is_empty():  # 마지막 단계를 해낸 대사 (C-150: 아가씨 식사 · 고리 = 갈림길 15초)
			var lines: Array[String] = _pending_say.duplicate()
			_pending_say.clear()
			lead_to_gate(lines)
		_hide_all()
		return
	if String(step.id) != _last_id:
		_last_id = String(step.id)
		_on_new_step(step)
	_in_picker = false
	target = _target_rect(String(step.id))
	_hole = scene._picker.get_global_rect() if _in_picker else target
	var dark: bool = target.size != Vector2.ZERO and holds_clock()
	if step.id == "h_place":
		dark = false  # 움막 자리 고르기: 지도 아무 데나 (C-061 ③)
	if dark and not get_viewport_rect().has_point(target.get_center()):
		dark = false  # 고리가 화면 밖 (갈림길 종): 지도를 움직여 찾아갈 수 있게
	if dark and scene._report_box.is_visible_in_tree() and not scene._report_panel.get_global_rect().encloses(target):
		dark = false  # 가운데 창이 떠 있으면 그 창부터 누를 수 있게 어둡게 안 함
	_layout_shades(dark and not _gs().guide_busy())
	var text: String = String(step.text)
	if _in_picker and String(step.get("text_pick", "")) != "":
		text = String(step.text_pick)  # 칸 「+」 목록이 열린 뒤 (C-101)
	elif _second_look(String(step.id)) and String(step.get("text2", "")) != "":
		text = String(step.text2)
	_say_label.text = "세바스: " + text
	_say.visible = not _gs().guide_busy()
	_place_say()


## 말풍선 놓기: 고리가 없으면 아래 가운데 쌓기 줄 (건설 바 · 급한 일 · 안내 줄 위, C-102)에 한 칸으로, 있으면 고리 둘레 빈 곳
func _place_say() -> void:
	if target.size != Vector2.ZERO:
		scene.dock_top = null
		_say.reset_size()
		_say.position = _say_pos(_say.get_combined_minimum_size())
		return
	scene.dock_top = _say
	scene._layout_dock_stack()


## 고리가 있을 때 말풍선 자리 (C-101): 고리 · 그 창(건물 창 · 칸 목록)과 화면의 바 · 알림 · 상자를 가리지 않는 곳, 왼쪽 → 위 → 오른쪽 → 아래 순
func _say_pos(box: Vector2) -> Vector2:
	var view: Vector2 = get_viewport_rect().size
	var avoid: Rect2 = ring_bounds()
	for window: Control in [scene._picker, scene._select_panel]:
		if window != null and window.is_visible_in_tree() and window.get_global_rect().intersects(target.grow(2.0)):
			avoid = avoid.merge(window.get_global_rect())
	if _in_picker and scene._select_panel.is_visible_in_tree():
		avoid = avoid.merge(scene._select_panel.get_global_rect())  # 목록은 건물 창 옆에 붙음: 둘 다 피함
	var gap: float = 14.0
	var cx: float = clampf(target.get_center().x - box.x / 2.0, 8.0, view.x - box.x - 8.0)
	var cy: float = clampf(target.get_center().y - box.y / 2.0, 8.0, view.y - box.y - 8.0)
	var candidates: Array[Vector2] = [Vector2(avoid.position.x - gap - box.x, cy), Vector2(cx, avoid.position.y - gap - box.y),
		Vector2(avoid.end.x + gap, cy), Vector2(cx, avoid.end.y + gap)]
	var screen := Rect2(Vector2(8, 8), view - Vector2(16, 16))
	var bars: Array[Rect2] = _bar_rects()
	for i in candidates.size():  # 바 · 알림에 걸리면 그 방향으로 더 밀어 냄 (아래 바 칩의 고리 → 급한 일 알약 위까지)
		var pos: Vector2 = _slide(Rect2(candidates[i], box), DIRS[i], bars)
		if screen.encloses(Rect2(pos, box)):
			return pos
	var free: Vector2 = _nearest_free(Rect2(Vector2(cx, cy), box), avoid.grow(gap - BAR_GAP), bars, screen)
	if free != Vector2.INF:
		return free
	for pos in candidates:  # 다 막혔으면 고리 · 그 창만이라도 안 가리게
		var r := Rect2(pos, box)
		if screen.encloses(r) and not r.intersects(avoid):
			return pos
	var below := Vector2(cx, target.end.y + gap)  # 자리가 없으면 예전처럼 고리 아래 (아래도 없으면 위)
	return below if below.y + box.y <= view.y - 8.0 else Vector2(cx, target.position.y - box.y - gap)


## 말풍선이 가리면 안 되는 것들의 화면 사각형: 아래 바 · 카드 창 · 급한 일 · 안내 줄 · 자원 바 · 시계 · 할 일 · 영주 탭 · 열린 창
func _bar_rects() -> Array[Rect2]:
	var tabs: TerritoryTabs = scene._tabs
	var hud: TerritoryHud = scene._hud
	var out: Array[Rect2] = []
	for c: Control in [tabs.dock_panel, tabs.build_panel, tabs.road_bar, tabs.urgent, tabs.panel, scene._prompt_panel, scene._unlock_bubble,
			hud.res_strip, hud.time_panel, hud.popup, scene._todo_panel, scene._lord_menu.card, scene._select_panel, scene._picker, scene._report_panel]:
		if c != null and c.is_visible_in_tree():
			out.append(c.get_global_rect())
	return out


## 네 방향이 다 막혔을 때 (오른쪽 창 + 아래 바 끝 칩): 바들의 모서리에 맞닿는 자리 가운데 고리에서 가장 가까운 빈 곳. 없으면 INF
func _nearest_free(r: Rect2, ring: Rect2, bars: Array[Rect2], screen: Rect2) -> Vector2:
	var blocks: Array[Rect2] = [ring]
	blocks.append_array(bars)
	var xs: Array[float] = [r.position.x]
	var ys: Array[float] = [r.position.y]
	for b in blocks:
		xs.append_array([b.position.x - BAR_GAP - r.size.x, b.end.x + BAR_GAP])
		ys.append_array([b.position.y - BAR_GAP - r.size.y, b.end.y + BAR_GAP])
	var best: Vector2 = Vector2.INF
	for x in xs:
		for y in ys:
			var spot := Rect2(Vector2(x, y), r.size)
			if not screen.encloses(spot) or (best != Vector2.INF and r.position.distance_to(spot.position) >= r.position.distance_to(best)):
				continue
			if not blocks.any(func(b: Rect2) -> bool: return spot.grow(BAR_GAP - 1.0).intersects(b)):
				best = spot.position
	return best


## 네모를 dir 쪽으로 밀어 어느 바와도 안 겹치는 자리 (화면 밖으로 나갈 수도 있음: 부르는 쪽이 살핌)
func _slide(r: Rect2, dir: Vector2, bars: Array[Rect2]) -> Vector2:
	var again: bool = true
	while again:
		again = false
		for bar in bars:
			if not r.grow(BAR_GAP - 1.0).intersects(bar):
				continue
			match dir:
				Vector2.LEFT: r.position.x = bar.position.x - BAR_GAP - r.size.x
				Vector2.UP: r.position.y = bar.position.y - BAR_GAP - r.size.y
				Vector2.RIGHT: r.position.x = bar.end.x + BAR_GAP
				Vector2.DOWN: r.position.y = bar.end.y + BAR_GAP
			again = true  # 한 방향으로만 밀리니 반드시 끝남
	return r.position


## 고리가 그려지는 넓이 (동그라미는 감싸는 네모, 목록은 네모 고리)
func ring_bounds() -> Rect2:
	if target.size == Vector2.ZERO:
		return Rect2()
	return FirstGuide.ring_extent(target, _in_picker)


## 단계의 둘째 모습: 카드를 열었음 · 건축소 창 · 벌목장이 서 있음 · 식당 짓는 중 · 나무 부족
func _second_look(id: String) -> bool:
	match id:
		"h_decide":  # 1일 떠돌이 카드
			return find_target("WandererCards") != null
		"h_builder":
			return not _carpenter().is_empty() and scene._selected_uid == int(_carpenter().uid)
		"h_canteen":
			return not _t.can_pay(_t.build_cost("canteen"))
	return false


## 서장 1장 움막 완공 (C-153: 「지붕 하나」는 놓으면 넘어가고, 완공 대사는 따로): 사건 기록 + 토빈 머리 위 말풍선, 시계 안 멈춤
const HOVEL_LINE: String = "제 집이요? 지하 말고 진짜 집이요?!"
func _hovel_line() -> void:
	if not is_done("h_site") or _t.guide_done.has("tobin_home"):
		return
	var hut: Dictionary = {}
	for b in _t.buildings:
		if not b.get("start", false) and _t.is_home(b):
			hut = b
	if hut.is_empty():
		return
	_t.guide_done.append("tobin_home")
	var who: Array[Dictionary] = _t.book.people.filter(func(p: Dictionary) -> bool: return int(p.get("stand", 0)) != 0 or String(p.name) == "토빈")
	if who.is_empty():
		who = _t.book.builders()
	if who.is_empty():
		return
	var p: Dictionary = who[0]  # 첫 건축공이 새 집에 삶 (완공 때 저절로 들어갔든, 여기서 넣었든, C-076 ②-끝)
	if int(p.home) == 0:
		_t.book.set_home(p, int(hut.uid))
	var home: Dictionary = _t.by_uid(int(p.home)) if int(p.home) != 0 else {}
	if not home.is_empty() and not home.get("start", false):
		scene._log("%s 새 움막에 들어갔다." % BattleTypes.josa(String(p.name), "이", "가"))
	scene._log("[%s] %s" % [String(p.name), HOVEL_LINE])
	scene._bubbles.append({"pid": int(p.id), "text": HOVEL_LINE, "left": scene.CHATTER_SECONDS})


## 꼭 따라가기 새 단계: 지난 단계에 연 창을 닫고, 세바스 대화창 (say) → 그 단계가 대신하는 처음 안내는 본 것으로
func _on_new_step(s: Dictionary) -> void:
	var id: String = String(s.id)
	for first_id: String in {"h_decide": ["first_interview"], "h_gate": ["first_wanderers"], "h_builder": ["first_carpenter"], "h_place": ["first_build"], "h_site": ["first_build"], "h_yard": ["first_build"], "h_lumber": ["first_slot"]}.get(id, []):
		_gs().guide_mark(first_id)
	if id not in ["h_decide", "h_place"]:
		if scene._mode in [scene.Mode.BUILD, scene.Mode.ROAD]:  # 지난 단계의 짓기 · 도로 도구를 내려놓음 (새 단계 대화창이 ESC를 먹으니)
			scene._set_mode(scene.Mode.SELECT)
		if id not in ["h_storage", "h_yard", "h_canteen"] and scene._tabs.active == "build":
			scene._tabs.toggle("")
		if scene._selection_open():
			scene._close_selection()
	if id == "h_gate":  # C-076 ④: 갈림길이 화면 밖일 수 있으니 카메라를 종으로 (C-220)
		scene.focus_bell()
	elif id == "h_lumber" and not _first_of("lumber_yard").is_empty():  # 면접 뒤: 카메라를 갈림길에서 벌목장으로 되돌림
		scene._grid.focus_cell(_t.center_of(_first_of("lumber_yard")))
	elif id == "h_owner" and not _canteen().is_empty():  # C-153: 공사 중 식당을 눌러 칸을 열므로 식당을 화면 가운데로 (할 일 상자에 가리지 않게)
		scene._grid.focus_cell(_t.center_of(_canteen()))
	var lines: Array[String] = _pending_say.duplicate()
	_pending_say.clear()
	lines.append_array(_lines(s.get("say", [])))
	if not lines.is_empty():
		_gs().first_guide.say(lines)


## 꼭 따라가기 한 단계를 해냄: 움막 완공 → 노숙하던 첫 건축공이 그 움막에 들어감 (C-076 ②-끝, 미리 다른 집에 넣었으면 그대로) · done_say
func _on_step_done(s: Dictionary) -> Array[String]:
	return _lines(s.get("done_say", []))


func _lines(raw: Array) -> Array[String]:
	var out: Array[String] = []
	for line in raw:
		out.append(String(line))
	return out


## 처음 안내 표의 대사 (C-076: [혼자 하기]일 때 떠돌이 도착 한 마디 등)
func lines_of(id: String) -> Array[String]:
	for f: Dictionary in table.first:
		if String(f.id) == id:
			return _lines(f.get("lines", []))
	return []


func _hide_all() -> void:
	for shade in _shades:
		shade.visible = false
	if _say != null:
		_say.visible = false
		scene.dock_top = null
	target = Rect2()
	_hole = Rect2()
	_in_picker = false


## 어두운 판 4장 (위 · 아래 · 왼쪽 · 오른쪽)으로 고리 자리만 뚫음 (칸 목록이 열렸으면 목록 창 전체, C-101)
func _layout_shades(on: bool) -> void:
	var view: Vector2 = get_viewport_rect().size
	var hole: Rect2 = _hole.grow(6.0)
	var rects: Array[Rect2] = [Rect2(0, 0, view.x, hole.position.y), Rect2(0, hole.end.y, view.x, view.y - hole.end.y),
		Rect2(0, hole.position.y, hole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, view.x - hole.end.x, hole.size.y)]
	for i in 4:
		_shades[i].visible = on
		_shades[i].position = rects[i].position
		_shades[i].size = rects[i].size.max(Vector2.ZERO)


func _draw() -> void:
	if step.is_empty() or target.size == Vector2.ZERO or _gs().guide_busy():
		return
	FirstGuide.draw_ring(self, target, _pulse, GOLD, _in_picker)  # 목록의 줄 전체는 늘 네모 고리 (C-101)


# ── 꼭 따라가기 조건 ──────────────────────────────────

func _canteen() -> Dictionary:
	return _first_of("canteen")


func _first_of(id: String) -> Dictionary:
	for b in _t.buildings:
		if b.id == id:
			return b
	return {}


## 다 지은 건축소 (시작 마을에 1채, C-059)
func _carpenter() -> Dictionary:
	for b in _t.buildings:
		if b.id == "carpenter" and b.days_left == 0:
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
		"h_storage":  # 창고를 놓으면 (C-153: 공사가 길어 완공은 안 기다림)
			return _has("storehouse")
		"h_gate":  # C-076 ④: 떠돌이 면접 창을 엶 (떠돌이가 없는 판이면 바로 넘어감)
			var gate: GateLogic = _t.gate
			return _decided() or find_target("WandererCards") != null or (gate.gate_day == _t.day and not gate.first_interview_pending())
		"h_decide":  # 떠돌이 면접이 이미 지난 판에서 안내를 켰으면 넘어감 (기다릴 사람이 없는데 말풍선 · 멈춘 시계가 남지 않게)
			return _decided() or not _t.gate.first_interview_pending()
		"h_builder":  # C-059: 건축소 칸에 한 명이라도 (건축공만 지음)
			return not _t.book.builders().is_empty()
		"h_place":
			return not _t.only_start_village()
		"h_site":  # 움막을 놓으면 (C-153). 완공 때 토빈 한 줄은 _hovel_line
			return _t.buildings.any(func(b: Dictionary) -> bool: return not b.get("start", false) and String(b.get("ruin", "")) == "")
		"h_yard":  # C-076 ③: 벌목장을 놓음 (완공은 안 기다림)
			return _has("lumber_yard")
		"h_lumber":  # 벌목장 칸에 한 명
			var yard: Dictionary = _first_of("lumber_yard")
			return not yard.is_empty() and not _t.book.sent_to(yard.uid).is_empty()
		"h_canteen":
			return _has("canteen")
		"h_owner":  # 요리사 칸에 한 명 (공사 중에 미리 앉혀도, C-153)
			return not _canteen().is_empty() and not _t.book.sent_to(int(_canteen().uid)).is_empty()
	return false


# ── 고리 자리 ─────────────────────────────────────────

## 이 단계의 고리 자리 (화면 좌표). 없으면 크기 0
func _target_rect(id: String) -> Rect2:
	match id:
		"h_storage":  # 건설 → 재료 → 창고
			if not _has("storehouse"):
				return _build_path("material", "storehouse")
		"h_decide":
			if find_target("WandererCards") != null:  # 1일 떠돌이 3명: 뒤집힌 카드 → 다 뒤집으면 「함께 영지로」
				return _node_rect("WandererBack_*") if find_target("WandererBack_*") != null else _node_rect("WandererGo")
			var a: Rect2 = _node_rect("GateAccept")
			var r: Rect2 = _node_rect("GateReject")
			if a.size == Vector2.ZERO:
				return scene.bell_rect()  # 면접 창이 닫혀 있으면 다시 종 (C-220)
			return a.merge(r) if r.size != Vector2.ZERO else a
		"h_builder":  # 건축소 → (창이 열리면) 빈 칸 「+」
			return _seat_path(_carpenter(), "SeatSlot")
		"h_place":  # 움막 짓기 도구를 쥐고 있으면 고리 없음 (자리는 플레이어가)
			return _build_path("house", "hovel")
		"h_site":
			for b in _t.buildings:
				if not b.get("start", false) and b.days_left > 0:
					return building_rect(b)
		"h_yard":
			return _build_path("material", "lumber_yard") if not _has("lumber_yard") else Rect2()
		"h_gate":  # 갈림길 면접 종 (C-220)
			return scene.bell_rect()
		"h_lumber":
			var yard: Dictionary = _first_of("lumber_yard")
			if yard.is_empty():
				return Rect2()
			return _seat_path(yard, "SeatSlot")  # 공사 중이어도 미리 앉힘 (C-153)
		"h_canteen":
			return _build_path("food", "canteen") if _t.can_pay(_t.build_cost("canteen")) else Rect2()
		"h_owner":
			return _seat_path(_canteen(), "OwnerSlot")
	return Rect2()


## 건물 → (창이 열리면) 빈 칸 「+」 → (목록이 열리면) 고를 수 있는 줄 전체 (C-065 · C-101: 누구든 앉히면 넘어감)
func _seat_path(b: Dictionary, slot_name: String) -> Rect2:
	if b.is_empty():
		return Rect2()
	if scene._picker.visible and scene._picker.uid == int(b.uid):
		_in_picker = true
		return pick_rows_rect()
	if scene._selected_uid == int(b.uid):
		return _node_rect(slot_name)
	return building_rect(b)


## 건설 탭 → 칩 → 건물 줄 (고리가 세 번 움직임, C-028 5장). 짓기 도구를 쥐었으면 지도 (자리는 플레이어가)
func _build_path(chip: String, building: String) -> Rect2:
	if scene._mode == scene.Mode.BUILD and scene._build_id == building:
		return Rect2()
	var tabs: TerritoryTabs = scene._tabs
	if tabs.active != "build" or tabs.chip != chip:  # 아래 바 칩 버튼이 곧 건설 (C-180)
		return _node_rect("BuildChip_" + chip)
	return _node_rect("BuildItem_" + building)


## 건물 짓는 길에 고리 (서장 단계, C-240): 그 건물이 든 칩 → 카드 → 짓기 도구를 쥐면 없음.
## 시작 건물이 아닌 그 건물이 이미 서 있거나 공사 중이어도 없음
func ring_build(building: String) -> Callable:
	var chip_id: String = ""
	for entry: Array in TerritoryTabs.CHIPS:
		if (entry[2] as Array).has(building):
			chip_id = String(entry[0])
	return func() -> Rect2:
		if not is_instance_valid(self) or chip_id == "":
			return Rect2()
		for b in _t.buildings:
			if b.id == building and not b.get("start", false):
				return Rect2()
		return _build_path(chip_id, building)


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


## 건물의 화면 사각형
func building_rect(b: Dictionary) -> Rect2:
	return _world_rect(Vector2(b.pos), Vector2(TerritoryLogic.building_data(b.id).size))


## 지도 칸 사각형 → 화면 좌표
func _world_rect(cell: Vector2, size: Vector2) -> Rect2:
	var grid: Control = scene._grid
	var a: Vector2 = grid.global_position + grid.cell_to_screen(cell)
	var b: Vector2 = grid.global_position + grid.cell_to_screen(cell + size)
	return Rect2(a, b - a)


## 건물 하나에 고리 (안내가 닫힌 뒤 15초): 그 건물이 사라지면 고리도 없음
func ring_building(uid: int) -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(self):
			return Rect2()
		for b in _t.buildings:
			if int(b.uid) == uid:
				return building_rect(b)
		return Rect2()


## 그 건물 창이 열려 있으면 칸 「+」, 아니면 건물 · 목록이 열렸으면 고를 수 있는 줄 전체 (C-065 · C-101)
func ring_seat(uid: int, slot_name: String) -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(self):
			return Rect2()
		if scene._picker.visible and scene._picker.uid == uid:
			return pick_rows_rect()
		if scene._selected_uid == uid and find_target(slot_name) != null:
			return _node_rect(slot_name)
		return ring_building(uid).call()


# ── 처음 하는 일 (영지, C-061 3-2 · 3-3 · 3-5) ─────────

## 영지에서 살피는 처음 안내 (CHECK_SECONDS마다). 창이 떠 있거나 하루가 끝났으면 쉼. 안내를 꺼 둔 동안 일어난 일도 본 것으로 (_gs().first)
func _check_firsts() -> void:
	if _t == null or _gs().guide_busy() or is_instance_valid(scene._talk) or is_instance_valid(scene._cutscene) or is_instance_valid(scene._map_scene):
		return
	if scene._leaving:  # 이미 떠나는 중 (낮에 갈림길 「예」): 「갈림길을 누르십시오」는 안 함
		if not _t.guide_done.has("first_departure") and scene.gate_lit():
			_gs().guide_mark("first_departure")
		return
	if scene.portal_open():  # 해 질 녘 갈림길 횃불이 켜짐 (보고 창을 닫은 뒤)
		_first("first_departure", func() -> Rect2: return scene.portal_rect() if is_instance_valid(self) else Rect2())
	if scene._mode == scene.Mode.ROAD and not _t.guide_done.has("first_road"):  # 처음 도로를 쥠 (C-150): 꼭 따라가기 중에도 줄에서 안 기다리고 바로
		_gs().first("first_road", null, func() -> void: pass)
	if scene._day_done or scene._ui_blocking():
		return
	var sites: Array[Dictionary] = []
	for b in _t.buildings:
		if _t.is_build_site(b):
			sites.append(b)
	var shop: Dictionary = _carpenter()
	var builders: int = _t.book.builders().size()
	if not sites.is_empty() and builders == 0 and not shop.is_empty():
		_first("first_carpenter", ring_seat(int(shop.uid), "SeatSlot"))
	for b in _t.pending_sites():  # 처음 예비 현장 (C-081, 임시 대사)
		_first("first_pending_site", ring_building(int(b.uid)))
		break
	if builders > 0 and sites.any(func(b: Dictionary) -> bool: return _t.waiting_carpenter(b)) and not shop.is_empty():
		_first("first_build_wait", ring_building(int(shop.uid)))
	for b in _t.buildings:
		if b.get("start", false) or int(b.days_left) > 0:
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		if data.slot_kind() != "" and data.beds == 0:
			_first("first_slot", ring_seat(int(b.uid), "OwnerSlot" if data.slots_owner > 0 else "SeatSlot"))
		if FIRST_BUILT.has(b.id):
			_first(String(FIRST_BUILT[b.id]), ring_building(int(b.uid)))
		if _t.logistics.is_craft(b):  # 가공 건물을 처음 다 지음 (C-077): 몇 개 만들지 정해야 일함
			_first("first_craft", ring_building(int(b.uid)))
		match _t.logistics.stop_reason(b):
			"full":
				_first("first_cap", "BuildChip_material")  # 창고가 든 「재료」 칩 (C-240)
			"input":
				_first("first_no_input", ring_building(int(b.uid)))
	if is_done("h_owner") or not _t.guide_on:
		if _t.work_status().any(func(w: Dictionary) -> bool: return w.id == "idle"):
			_first("first_idle", "PeopleButton")
	for res: String in _t.logistics.stock_of:
		if res not in START_RESOURCES and _t.logistics.stock(res) > 0:
			_first("first_new_resource", "ResourceBar")
			break
	if _t.stage_up_block_reason() == "" and not _t.stage_up_cost().is_empty():
		_first("first_promote", func() -> Rect2: return _world_rect(_t.castle_center() - Vector2(1.5, 1.5), Vector2(3, 3)) if is_instance_valid(self) else Rect2())
	if _t.checkups_total > 0:  # 치료소가 처음 검진한 뒤 (C-069)
		_first("first_checkup")
	if _t.kitchen.missed > 0:
		_first("first_hungry", ring_building(int(_canteen().uid)) if not _canteen().is_empty() else null)
	for p in _t.book.people:
		if int(p.get("fatigue", 0)) >= 60:
			_first("first_tired")
			break
	var run: RunState = _gs().run
	if run != null and (not run.edicts.is_empty() or not run.edict_set.drawer.is_empty()):
		_first("first_edict", "LordButton")  # 왼쪽 위 영주 동그라미 (C-092 · C-218)
	if _t.companions_revealed or (_gs().run != null and not _gs().run.recruited.is_empty()):
		_first("first_companion")
	if _t.suspicion > 0:
		_first("first_suspicion")
	if _t.suspicion >= 70:
		_first("first_suspicion_high")
	if _t.secret.hunters_warned_day == _t.day:  # 교회 예고 (지금은 사냥꾼 예고 C-050, C-057 교단의 진격이 생기면 그 예고로)
		_first("first_crusade_notice")
	if _t.first_days and _t.day == _t.rules.audit_day:
		_first("first_inspection")


func _first(id: String, ring: Variant = null) -> void:
	if _t.guide_done.has(id):
		return
	_gs().first(id, ring)


## 전역 상태 (GameState 오토로드). 화면 테스트 스크립트가 이 클래스를 먼저 컴파일하므로 이름 대신 노드 경로로
func _gs() -> Node:
	return get_node("/root/GameState")


## 칸 「+」 목록의 고를 수 있는 줄 전체를 합친 네모 (C-101, 스크롤 밖으로 나간 부분은 잘라냄). 없으면 목록 창 전체
func pick_rows_rect() -> Rect2:
	var rows: Node = scene._picker.find_child("PickerRows", true, false)
	var out := Rect2()
	if rows != null:
		for row: Node in rows.get_children():
			if row is Button and not (row as Button).disabled and (row as Button).is_visible_in_tree():
				var r: Rect2 = (row as Button).get_global_rect()
				out = r if out.size == Vector2.ZERO else out.merge(r)
		var view: Node = rows.get_parent()
		if out.size != Vector2.ZERO and view is ScrollContainer:
			out = out.intersection((view as Control).get_global_rect())
	return out if out.size != Vector2.ZERO else scene._picker.get_global_rect()
