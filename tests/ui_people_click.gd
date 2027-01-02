extends SceneTree
## 건물에서 일하는 사람도 눌리게 (C-276): 6일 아침 테스트 영지에서 진짜 마우스 클릭으로
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_people_click.gd

var _failures: int = 0
var s: Control
var t: TerritoryLogic
var run: RunState


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _press(pos: Vector2, down: bool = true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	root.push_input(e)


func _hover(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)


func _click(pos: Vector2) -> void:
	_hover(pos)
	await process_frame
	for down in [true, false]:
		_press(pos, down)
		await process_frame


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


## 그 자리의 툴팁 글. 화면 없이 돌리면 엔진의 마우스 자리가 늘 (0, 0)이라, _update_tip이 쓰는 두 함수를 그 자리로 바로 부름
func _tip_at(pos: Vector2) -> String:
	var who: String = s.grid_view.person_pick(pos - s.grid_view.global_position)
	return "" if who == "" else s._person_tip(who)


## 창을 닫고 그 사람이 화면 가운데 오게
func _look_at(key: String) -> bool:
	s.close_selection()
	s.hud.close_popup()
	await _frames()
	if not s.people._bodies.has(key):
		return false
	var grid: Control = s.grid_view
	grid.focus_cell((s.people._bodies[key].box as Rect2).get_center() / grid.zoom_px - grid.origin / grid.zoom_px)
	await _frames()
	return true


func _at(key: String, foot: bool = false) -> Vector2:
	var b: Dictionary = s.people._bodies[key]
	return s.grid_view.global_position + (Vector2((b.box as Rect2).get_center().x, float(b.y) - 1.0) if foot else (b.box as Rect2).get_center())


## 몸 (발)에서 앞에 선 다른 사람이 안 가린 점. 다 가렸으면 가운데
func _clear_point(key: String, foot: bool) -> Vector2:
	var box: Rect2 = s.people._bodies[key].box
	var base: Vector2 = _at(key, foot)
	for dx: float in [0.0, -0.2, 0.2, -0.4, 0.4]:
		var pos: Vector2 = base + Vector2(box.size.x * dx, 0)
		if s.grid_view.person_pick(pos - s.grid_view.global_position) == key:
			return pos
	return base


## 그 사람의 몸과 발을 누르면 그 사람 상태창
func _click_person(key: String, want: String, label: String) -> void:
	for foot in [false, true]:
		if not await _look_at(key):
			_check(false, label + ": 지도에 없음")
			return
		var pos: Vector2 = _clear_point(key, foot)
		for i in 240:  # 동료 · 관리인은 걸어 다님 (C-290): 앞사람에게 다 가렸으면 비켜날 때까지 기다림
			if s.grid_view.person_pick(pos - s.grid_view.global_position) == key:
				break
			s.day_speed = 1
			await _look_at(key)
			s.day_speed = 0
			await _look_at(key)
			pos = _clear_point(key, foot)
		var who: String = s.grid_view.person_pick(pos - s.grid_view.global_position)
		await _click(pos)
		_check(who == key and s.side_view == want and s.selected_uid == 0 and s.select_panel.visible, "%s %s → 상태창 (%s · 눌린 사람 %s)" % [label, "발" if foot else "몸", s.side_view, who])


## 사람도 앞 건물도 없는, 그 건물 칸의 한 점
func _bare_spot(b: Dictionary) -> Vector2:
	var grid: Control = s.grid_view
	var area := Rect2i(b.pos, TerritoryLogic.building_data(b.id).size)
	for y in area.size.y:
		for x in area.size.x:
			var at: Vector2 = grid.cell_to_screen(Vector2(area.position + Vector2i(x, y)) + Vector2(0.5, 0.5))
			if int(t.building_at(area.position + Vector2i(x, y)).get("uid", 0)) == int(b.uid) and grid.person_pick(at) == "":
				return grid.global_position + at
	return Vector2(-1, -1)


func _workers(b_id: String) -> Array:
	return s.people._bodies.keys().filter(func(k: String) -> bool:
		var agent: Dictionary = t.logistics.agents.get(k, {})
		return k.begins_with("p:") and not agent.is_empty() and String(t.logistics.action(agent).get("b", "")) == b_id and WorkMotion.at_building(t.logistics.action(agent)))


## 사람 그림을 그 칸에 세움 (배속 0)
func _stand(key: String, at: Vector2) -> void:
	var agent: Dictionary = t.logistics.agents[key]
	agent.cell = Vector2i(at.floor())
	agent.path = [agent.cell]  # 걷는 중으로 두면 서 있는 사람끼리 벌리기 (_spread)를 안 탐
	agent.task = {}
	s.people._moves.erase(key)
	await _frames()


## 그 칸에 사람이 겹쳐 서 있어도 이정표 · 종이 먼저
func _sign_first(who: String, label: String, r: Rect2i) -> void:
	_check(r.size != Vector2i.ZERO, label + " 있음")
	await _stand(who, Vector2(r.position) + Vector2(r.size) / 2.0)
	await _look_at(who)
	var body_box: Rect2 = s.people._bodies[who].box
	var spot_box := Rect2(s.grid_view.cell_to_screen(Vector2(r.position)), Vector2(r.size) * s.grid_view.zoom_px)
	var at: Vector2 = body_box.intersection(spot_box).get_center()
	_check(body_box.intersects(spot_box), "%s 앞에 사람이 겹쳐 섬" % label)
	await _click(s.grid_view.global_position + at)
	_check(s.grid_view.person_pick(at) == "" and not s.side_view.begins_with("resident:"), "%s 칸은 사람보다 먼저" % label)
	await _key(KEY_ESCAPE)
	ConfirmBox.close_any()
	await _frames()


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	run = gs.run
	run.territory.guide_on = false
	t = run.territory
	var hunter: String = String(run.hunter_list[0].id)
	var seated: Dictionary = {}
	for b_id: String in ["lumber_yard", "canteen", "fishing_hut"]:
		for b: Dictionary in t.buildings.filter(func(q: Dictionary) -> bool: return q.id == b_id).slice(0, 1):
			for p: Dictionary in t.book.people:
				if t.book.free_seats(b) > 0 and not seated.has(p.id) and t.book.can_work_today(p) and t.book.seat(p, int(b.uid)):
					seated[p.id] = b_id
	var duty_why: String = run.set_duty(hunter, "lodge")
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	for p: Dictionary in t.book.people:  # 아침에 아무나 겁에 질리는데 (의심이 높을 때), 앉힌 사람이 걸리면 하루 종일 일을 안 함
		p.shut_day = -1
	s.day_speed = 3
	for i in 170:  # 테스트 영지의 출근길이 길어서 넉넉히
		await create_timer(0.5).timeout
		s.report_box.visible = false
		if s.day_done or ["lumber_yard", "canteen", "fishing_hut"].all(func(id: String) -> bool: return not _workers(id).is_empty()) and t.logistics.agents.has("h:" + hunter) \
				and (t.logistics.agents["h:" + hunter].path as Array).is_empty():
			break
	s.day_speed = 0
	await _frames()

	print("[일하는 영지민]")
	for id: String in ["lumber_yard", "canteen", "fishing_hut"]:
		var keys: Array = _workers(id)
		_check(not keys.is_empty(), "%s 일꾼 %d명이 일하는 중" % [id, keys.size()])
		if keys.is_empty():
			continue
		var key: String = keys[-1]
		var name: String = TerritoryLogic.building_data(id).display_name
		await _click_person(key, "resident:" + key.substr(2), name + " 일꾼")
		var b: Dictionary = t.by_uid(int(t.logistics.action(t.logistics.agents[key]).uid))
		await _look_at(key)
		var roof: Vector2 = _bare_spot(b)
		await _click(roof)
		_check(roof.x >= 0.0 and s.side_view == "" and s.selected_uid == int(b.uid), "%s에서 사람 없는 곳 → 건물 창" % name)

	print("[관리인 · 동료]")
	var sup: String = t.companions.keys().filter(func(id: String) -> bool: return not Foremen.assigned_building(t, id).is_empty())[0]
	for resting in [false, true]:
		if resting:
			Foremen.unassign(t, sup)
			s.refresh()
			await _frames()
		await _click_person("c:" + sup, "sup:" + sup, "쉬는 관리인" if resting else "감독 중인 관리인")
		_check(s.people._selected_key == "c:" + sup and (s.select_foot.find_child("SupBuilding", true, false) as Button).disabled == resting, "관리인 창 · 발밑 고리 · [건물 보기]%s" % (" 회색" if resting else ""))
		_check(s.side_box.find_children("*", "Label", true, false).all(func(l: Node) -> bool: return not ["피로", "잠자리", "숙소"].any(func(w: String) -> bool: return (l as Label).text.contains(w))), "관리인 창에 피로 · 잠자리 · 숙소 없음")
		s.close_selection()
		await _frames()
		var tip: String = _tip_at(_at("c:" + sup))
		_check(tip.contains("(관리인)") and tip.contains("맡은 건물 없음" if resting else "감독:") and not tip.contains("구울"), "관리인 툴팁 (%s)" % tip.replace("\n", " / "))
	await _look_at("c:" + sup)
	await _click(_at("c:" + sup))
	(s.select_foot.find_child("SupBack", true, false) as Button).pressed.emit()
	await _frames()
	_check(s.manager.visible and s.manager.tab == "sup", "「◂ 목록으로」 → 큰 창 관리인 탭")
	_check(duty_why == "" and run.duty_of(hunter) == "lodge", "동료가 사냥막 일을 함 (%s)" % duty_why)
	await _click_person("h:" + hunter, "hunter:" + hunter, "사냥막 앞 동료")

	print("[확대 · 툴팁]")
	var worker: String = _workers("canteen")[0]
	for zoom: float in [16.0, 64.0]:
		s.grid_view.set_zoom(zoom, s.grid_view.size / 2.0)
		await _click_person(worker, "resident:" + worker.substr(2), "확대 %d: 식당 일꾼" % int(zoom))
	s.grid_view.set_zoom(32.0, s.grid_view.size / 2.0)
	await _look_at(worker)
	_check(_tip_at(_at(worker)).begins_with(String(t.book.by_id(int(worker.substr(2))).name)), "툴팁 = 눌리는 사람")

	print("[건물이 먼저인 곳]")
	var canteen: Dictionary = t.by_uid(int(t.logistics.action(t.logistics.agents[worker]).uid))
	var stroller: String = ""
	for k: String in s.people._bodies:
		if k.begins_with("p:") and String(t.logistics.agents.get(k, {}).get("task", {}).get("type", "")) == "stroll":
			stroller = k
	var hidden: bool = false
	for b: Dictionary in t.buildings:  # 지붕 뒤에 몸이 가려지는 자리를 찾음
		await _stand(stroller, Vector2(b.pos) + Vector2(1, -1))
		if s.people._bodies.has(stroller) and s.people._bodies[stroller].behind:
			await _look_at(stroller)
			var at: Vector2 = Vector2.ZERO
			for dy in range(-24, 25, 4):  # 지붕 그림이 덮은 몸의 한 점
				var pos: Vector2 = _at(stroller) + Vector2(0, dy)
				if (s.people._bodies[stroller].box as Rect2).has_point(pos - s.grid_view.global_position) and s.grid_view.sprite_cell(pos - s.grid_view.global_position).x >= 0 and s.grid_view.person_pick(pos - s.grid_view.global_position) == "":
					at = pos
			if at == Vector2.ZERO:
				continue
			await _click(at)
			hidden = true
			_check(s.side_view == "" and (s.selected_uid != 0 or s.selected_ruin != ""), "%s 지붕 뒤에 가려진 사람 → 건물 · 잔해 창 (%s · %d · %s)" % [TerritoryLogic.building_data(b.id).display_name, s.side_view, s.selected_uid, s.selected_ruin])
			break
	_check(hidden, "가려진 사람을 시험함")
	await _sign_first(stroller, "갈림길", t.map.portal_rect())
	await _sign_first(stroller, "이정표", t.map.sign_rect())

	print("[안내 고리 · 철거 도구]")
	# 일꾼 몸이 그 건물 칸 위에 걸친 점
	await _look_at(worker)
	var on_house := Vector2.ZERO
	var body: Rect2 = s.people._bodies[worker].box
	for y in range(0, int(body.size.y), 2):
		var pt: Vector2 = Vector2(body.get_center().x, body.position.y + y)
		if int(t.building_at(s.grid_view.screen_to_cell(pt)).get("uid", 0)) == int(canteen.uid) and s.grid_view.person_pick(pt) == worker:
			on_house = s.grid_view.global_position + pt
	_check(on_house != Vector2.ZERO, "일꾼 몸이 식당 칸에 걸침")
	var guide: TerritoryGuide = s.guide_flow
	t.guide_on = true
	guide.step = {"id": "test"}
	guide.target = Rect2(on_house - Vector2(40, 40), Vector2(80, 80))
	_press(on_house)  # 한 프레임 안에서: 안내가 다시 계산하기 전에
	t.guide_on = false
	guide.step = {}
	guide.target = Rect2()
	_press(on_house, false)
	await _frames()
	_check(s.side_view == "" and s.selected_uid == int(canteen.uid), "꼭 따라가기 고리 안 → 건물 창")
	await _look_at(worker)
	var first: FirstGuide = gs.first_guide
	first._ring = func() -> Rect2: return Rect2(on_house - Vector2(40, 40), Vector2(80, 80))
	first._ring_scene = s
	first._ring_left = 15.0
	await _click(on_house)
	_check(not first.ringing() and s.side_view == "" and s.selected_uid == int(canteen.uid), "처음 안내 고리 안 → 건물 창")
	await _look_at(worker)
	await _click(on_house)
	_check(s.side_view == "resident:" + worker.substr(2), "고리가 없으면 같은 점 → 그 사람")
	await _look_at(worker)
	s.set_mode(s.Mode.DEMOLISH)
	await _click(on_house)
	_check(s.side_view == "" and ConfirmBox.is_open(), "철거 도구로 일꾼 → 건물 철거 확인 창")
	ConfirmBox.close_any()
	s.set_mode(s.Mode.SELECT)
	await _sign_first(stroller, "면접 종", t.map.bell_rect())  # 면접 창이 화면을 멈추므로 맨 끝

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
