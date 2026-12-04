extends SceneTree
## 영지 화면에 실제 마우스 클릭을 넣어 보는 UI 테스트 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_territory_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	# 마우스를 가만히 두면 툴팁 창이 떠서 다음 클릭을 가로챌 수 있음 → 테스트에선 툴팁 끔
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	# 멈추면(버튼을 못 찾는 등) 기다리지 말고 실패로 끝냄
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()  # 진짜 마우스처럼 먼저 올려 둠 (hover 상태)
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _rect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var grid: Control = scene._grid
	var bar: Control = scene._bar
	var hud: TerritoryHud = scene._hud
	var cs: float = grid.cell_size()
	print("[영지 화면 클릭]  칸 %d픽셀, 도구 바 x %d~%d y %d~%d" % [cs, bar.global_position.x, bar.global_position.x + bar.size.x, bar.global_position.y, bar.global_position.y + bar.size.y])
	_check(scene._report_box.visible, "0일 오프닝 창이 뜸")
	var minute: float = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "오프닝 창이 떠 있는 동안 시계 멈춤")
	scene._report_box.visible = false

	# 배치 (screens.md ⑧-1): 네 구석이 화면 안, 서로 안 겹침
	print("[HUD 배치 1152×648]")
	var people: Control = hud._people_rows[0].get_parent()
	var crest: Control = hud._clock.get_parent().get_parent().get_parent().get_parent().get_child(-1)
	var top_row: Control = people.get_parent().get_parent()
	_check(_rect(bar).end.y <= 648 and _rect(bar).end.x <= 1152, "도구 바가 화면 안 (%s)" % _rect(bar))
	_check(_rect(top_row).end.x <= 1152 and _rect(crest).end.x <= 1152, "위 줄(하인·자원·시간·성 문장)이 화면 안 (끝 x %d)" % _rect(crest).end.x)
	_check(_rect(top_row).end.y <= grid.global_position.y, "위 줄이 지도를 덮지 않음")
	_check(grid.global_position.y + 20 * cs <= bar.global_position.y + 1, "지도가 도구 바를 덮지 않음")
	_check(_rect(hud._log_button).end.x <= bar.global_position.x, "④ 사건 기록과 ⑥ 도구 바가 안 겹침")
	_check(_rect(people).position.x < _rect(hud._cells.blood.panel).position.x and _rect(hud._cells.pin1.panel).end.x <= _rect(hud._day_label).position.x, "① 하인 | ② 자원 | ③ 시간 순서")
	_check(_find_button(bar, "낮 시작") == null, "「낮 시작」 버튼 없음")
	var tool_count: int = 0
	for b in [hud._tool_buttons.select, hud._tool_buttons.demolish, hud._group_buttons.housing, hud._group_buttons.repair, hud._tool_buttons.directive]:
		if (b as Button).icon != null:
			tool_count += 1
	_check(tool_count == 5, "도구 바 버튼에 아이콘")

	# 낮 시계: 1배로 흐름 → Space 일시정지 → F 2배
	print("[낮 시계]")
	minute = scene._minute
	for i in 5:
		await process_frame
	_check(scene._minute > minute, "시계가 흐름 (%.2f → %.2f)" % [minute, scene._minute])
	await _key(KEY_SPACE)
	_check(scene._speed == 0, "Space → 일시정지")
	minute = scene._minute
	await process_frame
	await process_frame
	_check(scene._minute == minute, "일시정지 중 시계 멈춤")
	await _key(KEY_F)
	_check(scene._speed == 2, "F → 2배")
	await _click(_rect(hud._speed_buttons[0]).get_center())
	_check(scene._speed == 0, "⏸ 버튼 클릭 → 일시정지")

	# ① 하인 패널 클릭 → 하인 목록, 둘째 줄 → 집 없는 하인
	print("[하인 패널 · 자원 칸]")
	await _click(_rect(hud._people_rows[0]).get_center())
	_check(scene._side_view == "residents" and scene._resident_filter == "", "하인 패널 1줄 클릭 → 하인 목록")
	await _click(_rect(hud._people_rows[1]).get_center())
	_check(scene._side_view == "residents" and scene._resident_filter == "homeless", "하인 패널 2줄 클릭 → 집 없는 하인 목록")
	# ② 자원 칸 ▴ 펼치기
	var more: Button = hud._cells.food.panel.get_child(0).get_child(0).get_child(-1)
	await _click(_rect(more).get_center())
	await process_frame
	_check(hud.popup.visible and hud.popup_key == "res:food" and _rect(hud.popup).end.y <= 648, "식량 ▴ → 펼침 (%s)" % _rect(hud.popup))
	await _click(_rect(more).get_center())
	_check(not hud.popup.visible, "식량 ▴ 다시 → 닫힘")
	# ⑤ 성 문장 → 성 메뉴 → 지하 감옥
	await _click(_rect(crest).get_center())
	await process_frame
	_check(hud.popup.visible and hud.popup_key == "castle", "성 문장 → 성 메뉴")
	await _click(_rect(_find_button(hud.popup, "지하 감옥")).get_center())
	_check(scene._side_view == "prison" and not hud.popup.visible, "성 메뉴 「지하 감옥」")
	scene._side_view = ""

	await _click(grid.global_position + Vector2(9.5, 9.5) * cs)
	_check(scene._castle_selected and scene._side.get_child_count() > 0, "성 클릭 → 성 정보 창")
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._prompt.text.begins_with("빈 땅"), "빈 땅 클릭 → 안내 문구 (%s)" % scene._prompt.text)

	# ⑥ 건물 묶음 「주거」 → 위로 목록 → 「주거지」
	print("[도구 바]")
	await _click(_rect(hud._group_buttons.housing).get_center())
	await process_frame
	_check(hud.popup.visible and _rect(hud.popup).end.y <= hud._group_buttons.housing.global_position.y, "「주거」 → 도구 바 위로 목록이 펼쳐짐 (%s)" % _rect(hud.popup))
	var house_button: Button = _find_button(hud.popup, "주거지")
	await _click(_rect(house_button).get_center())
	_check(scene._mode == 1 and scene._build_id == "house" and not hud.popup.visible, "목록 「주거지」 클릭 → 짓기 모드")
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._t.buildings.size() == 1, "빈 땅 클릭 → 주거지 건설 주문")
	_check(scene._events.any(func(l: String) -> bool: return l.contains("주거지 건설 주문")), "사건 기록에 「주거지 건설 주문」")
	await _click(grid.global_position + Vector2(9.5, 9.5) * cs, MOUSE_BUTTON_RIGHT)
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._selected_uid == scene._t.buildings[0].uid, "오른쪽 클릭으로 짓기 끝 → 지은 건물 클릭 → 선택")
	# 잠긴 묶음: 특수(2단계)는 흐림
	_check(hud._group_buttons.special.modulate.a < 1.0, "잠긴 묶음 「특수」는 흐림")

	# 채집 구역: 도구 「채집」 → 숲 칸 클릭
	var gather_button: Button = hud._tool_buttons.gather
	await _click(gather_button.global_position + gather_button.size / 2.0)
	var forest := Vector2i(-1, -1)
	for y in 20:
		for x in 20:
			if forest.x < 0 and scene._t.ground(Vector2i(x, y)) == "F":
				forest = Vector2i(x, y)
	await _click(grid.global_position + (Vector2(forest) + Vector2(0.5, 0.5)) * cs)
	_check(scene._t.gather_zones.size() == 1, "「채집 구역」 → 숲 클릭 → 채집 구역 1곳")
	await _click(grid.global_position + Vector2(9.5, 9.5) * cs, MOUSE_BUTTON_RIGHT)

	# 업그레이드 버튼: 사냥막을 지어 완공시킨 뒤 선택
	scene._t.gold += 100
	scene._t.wood += 100
	scene._t.stone += 100
	scene._t.place("hunting_lodge", Vector2i(12, 10))
	scene._t.buildings[-1].days_left = 0
	scene._refresh()
	await _click(grid.global_position + Vector2(12.5, 10.5) * cs)
	await process_frame
	var up: Button = null
	for child in scene._side.get_children():
		if child is Button and child.text.begins_with("업그레이드"):
			up = child
	_check(up != null and up.disabled and up.text.contains("부족"), "사냥막 선택 → 업그레이드 버튼 (가죽이 없어 잠김: %s)" % (up.text if up != null else "없음"))
	scene._t.items["hide"] = 3
	scene._refresh()
	await process_frame
	for child in scene._side.get_children():
		if child is Button and child.text.begins_with("업그레이드"):
			up = child
	await _press(up)
	_check(scene._t.buildings[-1].upgrading, "가죽 3개 → 업그레이드 클릭 → 오늘 낮에 2레벨로")

	# 장비: 대장간 → 철 칼 주문 → 낮 → 영주 장비 → 끼기
	scene._t.gold += 200
	scene._t.iron += 20
	scene._t.wood += 100
	scene._t.stone += 100
	scene._t.buildings.append({"uid": scene._t.next_uid, "id": "smithy", "pos": Vector2i(15, 15), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	scene._t.next_uid += 1
	scene._refresh()
	await _click(grid.global_position + Vector2(15.5, 15.5) * cs)
	await process_frame
	var craft: Button = _find_button(scene._side, "철 칼")
	_check(craft != null and not craft.disabled, "대장간 클릭 → 「철 칼」 제작 버튼")
	await _press(craft)
	_check(scene._t.orders.size() == 1, "철 칼 주문")
	scene._start_day()
	await process_frame
	_check(gs.run.gear.size() == 1, "낮이 지나면 철 칼 완성 (보고: %s)" % " / ".join(gs.run.last_report.filter(func(l: String) -> bool: return l.contains("대장간"))))
	scene._report_box.visible = false
	scene._day_done = false
	scene._selected_uid = 0
	scene._refresh()
	await process_frame
	var lord_gear: Button = _find_button(scene._side, "뱀파이어 영주 장비")
	await _press(lord_gear)
	await process_frame
	var wear: Button = _find_button(scene._side, "  ▸ 철 칼 끼기")
	await _press(wear)
	_check(not gs.run.equipped_gear("lord", "weapon").is_empty(), "「영주 장비」 → 「철 칼 끼기」 클릭 → 장착")

	# 폐허 (day-play.md 9-1): 무너진 주거지 클릭 → 수리 버튼, 성 클릭 → 지하 창고 뒤지기
	scene._side_view = ""
	await _click(grid.global_position + Vector2(4.5, 9.5) * cs)
	await process_frame
	_check(scene._selected_ruin == "ruin_house_a", "폐허 클릭 → 폐허 창")
	var repair: Button = _find_button(scene._side, "수리")
	await _press(repair)
	_check(scene._t.repaired_ruins.has("ruin_house_a") and scene._t.building_at(Vector2i(4, 9)).get("id", "") == "house", "「수리」 클릭 → 주거지 수리 주문")
	await _click(grid.global_position + Vector2(9.5, 9.5) * cs)
	await process_frame
	var search: Button = _find_button(scene._side, "잔해 뒤지기")
	await _press(search)
	_check(scene._t.search_orders.has("cellar"), "성 → 「잔해 뒤지기」 클릭 → 지하 창고 뒤지기 주문")

	# 하인 (residents.md): 성 → 하인 목록 → 한 명 → 상태창 → 헌혈 빼기
	await _press(_find_button(scene._side, "하인 목록"))
	await process_frame
	_check(scene._side_view == "residents", "성 → 「하인 목록」")
	var first: Dictionary = scene._t.book.people[0]
	var person: Button = null
	for child in scene._side.get_children():
		if child is Button and (child as Button).text.contains(first.name + " ·"):
			person = child
	await _press(person)
	await process_frame
	_check(scene._side_view == "resident:%d" % first.id, "하인 클릭 → 상태창 (%s)" % first.name)
	await _press(_find_button(scene._side, "헌혈 빼기"))
	_check(first.donate == "exclude", "상태창 「헌혈 빼기」")
	# 지하 감옥: 포로 → 심문
	scene._t.castle.add_prisoner("bandit")
	scene._side_view = "prison"
	scene._refresh()
	await process_frame
	await _press(_find_button(scene._side, "심문"))
	_check(scene._t.castle.intel == 1, "지하 감옥 「심문」 → 정보 +1")
	# 장날: 나무 묶음 사기
	scene._t.day = 4
	scene._t.castle.open_market()
	scene._t.gold = 500
	scene._side_view = "market"
	scene._refresh()
	await process_frame
	var wood: int = scene._t.wood
	await _press(_find_button(scene._side, "나무 20"))
	_check(scene._t.wood == wood + 20, "장터 「나무 20」 사기")
	# 지도 위 하인 동그라미가 그려짐
	_check(scene._people._spots.size() >= scene._t.residents, "지도 위 하인 %d명이 걸어 다님" % scene._people._spots.size())

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


## 버튼을 실제로 클릭 (스크롤 안에 있으면 먼저 보이게 굴림)
func _press(button: Button) -> void:
	var node: Node = button.get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node != null:
		(node as ScrollContainer).ensure_control_visible(button)
		await process_frame
		await process_frame
	await _click(button.global_position + button.size / 2.0)


## 창 안(하위 노드 포함)에서 글자가 이것으로 시작하는 버튼
func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null
