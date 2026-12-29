extends SceneTree
## 밤 파티 고르기 (C-168): 사냥 길드 1레벨 (2칸) · 동료 4명 → 영주 동그라미 → 「파티」 → 빼기 · 넣기 · 꽉 찬 칸 거절 · 다친 동료 흐림 →
## P 키 → 갈림길 확인 창 링크 둘 (「파티 바꾸기 ›」 · 「출발 준비 ›」) → [예] → 밤 지도 파티. 실제 클릭 · 키 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_party_click.gd

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button_index
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _press(button: Control, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _click(button.global_position + button.size / 2.0, button_index)
	await _frames(2)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find(parent: Node, node_name: String) -> Node:
	return parent.find_child(node_name, true, false)


## 파티 창 동료 카드 (PartyCard_<id> 상자 안의 카드 버튼)
func _card(scene: Control, id: String) -> Button:
	var box: Node = _find(scene, "PartyCard_" + id)
	if box == null:
		return null
	for child in box.get_children():
		if child is Button:
			return child
	return null


func _portal_point(scene: Control) -> Vector2:
	var r: Rect2i = scene.terr.map.portal_rect()
	scene.grid_view.focus_cell(Vector2(r.position) + Vector2(r.size) / 2.0)
	return scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(r.position) + Vector2(r.size) / 2.0)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	DepartureFx.skip_all = true  # 걸어 나가는 연출은 ui_land_click에서 봄 (C-210)
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var run: RunState = gs.run
	run.prologue = false
	run.territory.day = 2
	run.opening.done.assign(OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id)))  # 서장을 다 끝낸 2일 낮
	run.opening.end_shown = true
	if run.territory.research != null:  # 지하 연구실 연출 (C-154)은 ui_research_click에서 봄
		run.territory.research.open_cellar(run.territory)
		run.territory.research.visited = true
	gs.guide_set_on(false)  # 처음 안내는 ui_guide_click에서 봄
	gs.first_guide.clear()
	var t: TerritoryLogic = run.territory
	t.buildings.append({"uid": t.next_uid, "id": "hunters_guild", "pos": Vector2i(2, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	var x: String = run.add_hunter(1, "warrior")  # 늘 파티에 있는 한 사람 (길드 1레벨 = 3칸)
	var a: String = run.add_hunter(1, "warrior")
	var b: String = run.add_hunter(2, "archer")
	var c: String = run.add_hunter(3, "beast")
	var d: String = run.add_hunter(1, "healer")
	run.beds.hurt[d] = 40.0
	run.beds.down[d] = 100
	run.injured.append(d)
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene.talk):
		scene.talk.get_parent().queue_free()
		scene.talk = null
	scene.report_box.visible = false
	if is_instance_valid(scene.map_scene):
		scene.map_scene.queue_free()
	await _frames(3)
	print("[합류: 빈 칸 셋은 저절로, 넷째부터 밖]")
	_check(run.party_pick == [x, a, b] and run.hunter_slots() == 3, "길드 1레벨 = 3칸, 먼저 온 셋이 파티 (%s)" % [run.party_pick])
	_check(scene.event_lines.any(func(l: String) -> bool: return l.contains("파티 칸이 찼습니다")), "칸이 차서 밖 → 기록 「파티 칸이 찼습니다」")

	print("[영주 동그라미 → 「파티」]")
	var lord_button: Button = _find(scene, "LordButton")
	await _press(lord_button)
	var item: Button = _find(scene, "LordItem_party")
	_check(item != null and item.visible, "작은 동그라미 「파티」가 보임")
	var order: Array = scene.lord_menu.ITEMS.map(func(e: Array) -> String: return String(e[0]))
	_check(order.find("party") == order.find("companions") + 1, "「파티」는 동료 바로 다음 (%s)" % [order])
	await _press(item)
	_check(scene.lord_menu.window.visible and scene.lord_menu.current == "party", "가운데 파티 창이 열림")
	_check(_find(scene, "PartySlot_lord") != null and _find(scene, "PartySlot_" + a) != null and _find(scene, "PartySlot_" + b) != null, "칸 줄: 미라벨 + 고른 둘")
	_check(_find(scene, "PartySlot_locked") != null, "다음 레벨 칸 🔒")
	var head: Label = _find(scene, "PartyHead")
	_check(head != null and head.text.contains("3 / 3칸"), "「영주 + 동료 3 / 3칸」 (%s)" % (head.text if head != null else "?"))
	_check(_card(scene, d) != null and _card(scene, d).modulate.a < 0.9, "다친 동료 카드는 흐림")

	print("[누르기: 꽉 찬 칸 거절 → 빼기 → 넣기]")
	await _press(_card(scene, c))
	var msg: Label = _find(scene, "PartyMsg")
	_check(run.party_pick == [x, a, b] and msg != null and msg.text.contains("칸이 찼습니다"), "꽉 찬 칸에 넣기 → 거절 한 줄 (%s)" % (msg.text if msg != null else "?"))
	await _press(_find(scene, "PartySlot_" + a))
	_check(run.party_pick == [x, b], "파티 칸의 동료를 누르면 빠짐")
	await _press(_card(scene, c))
	_check(run.party_pick == [x, b, c], "밖의 카드를 누르면 빈 칸으로 (%s)" % [run.party_pick])
	_check(_card(scene, c) == null and _find(scene, "PartySlot_" + c) != null and _card(scene, a) != null, "파티에 든 동료는 위 칸에만, 빠진 동료는 아래 카드에만")
	await _press(_card(scene, d))
	_check(run.party_pick == [x, b, c], "다친 동료는 눌러도 안 들어감")
	await _press(_find(scene, "PartySlot_" + b), MOUSE_BUTTON_RIGHT)
	_check(scene.lord_menu.status.visible, "오른쪽 클릭 → 상태창")

	print("[P 키]")
	scene.lord_menu.status.visible = false
	scene.lord_menu.window.visible = false
	scene.lord_menu.current = ""
	await _key(KEY_P)
	await _frames(2)
	_check(scene.lord_menu.window.visible and scene.lord_menu.current == "party", "P → 파티 창")
	await _key(KEY_P)
	await _frames(2)
	_check(not scene.lord_menu.window.visible, "P 다시 → 닫힘")

	print("[갈림길 확인 창: 링크 둘]")
	scene.fast_to_dusk()
	await _frames(3)
	scene.terr.gate.applicants.clear()  # 낮 나그네 면접 (확률)은 ui_gate_click에서 봄
	for i in 3:  # 저녁에 이어서 뜨는 사건 창
		scene.report_box.visible = false
		await _frames(2)
	await _click(_portal_point(scene))  # 펼친 영주 동그라미 메뉴는 첫 클릭에 접힘
	await _click(_portal_point(scene))
	await _frames(2)
	_check(ConfirmBox.is_open(), "18:00 갈림길 → 확인 창")
	var box: Node = ConfirmBox.current if ConfirmBox.is_open() else root
	var party_link: Button = _find(box, "PortalParty")
	var prep_link: Button = _find(box, "PortalChange")
	_check(party_link != null and party_link.text == "파티 바꾸기 ›" and prep_link != null and prep_link.text == "출발 준비 ›", "「파티 바꾸기 ›」 · 「출발 준비 ›」")
	if party_link != null:
		await _press(party_link)
	_check(not ConfirmBox.is_open() and scene.lord_menu.window.visible and scene.lord_menu.current == "party", "「파티 바꾸기 ›」 → 확인 창 닫고 파티 창")
	scene.lord_menu.window.visible = false
	scene.lord_menu.current = ""
	await _click(_portal_point(scene))
	await _frames(2)
	await _key(KEY_ENTER)
	await _frames(10)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "[예] → 밤 지도 (%s)" % current_scene.scene_file_path)
	var night: NightMapLogic = gs.night_map
	_check(night != null and night.party_ids == ["lord", x, b, c], "밤 지도 파티 = 고른 순서 (%s)" % [night.party_ids if night != null else []])

	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(0 if _failures == 0 else 1)
