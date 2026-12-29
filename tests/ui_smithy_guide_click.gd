extends "res://tests/ui_new_story_click.gd"
## 대장간 안내가 끝까지 이어지는지: 고리만 따라 눌러 목걸이 (사람은 안 앉혀도 됨) → 동료 무기 주문 → (새벽) → 장착. 뒤에 1일 밤 [귀환] 안내.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_smithy_guide_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)


## 고리가 가리키는 곳을 done()이 될 때까지 누름. 누른 자리마다 이름표를 찍음
func _walk(gs: Node, done: Callable, tag: String) -> bool:
	var until: int = Time.get_ticks_msec() + 20000
	var shot_at: Dictionary = {}
	while Time.get_ticks_msec() < until:
		await _frames_n(3)
		if done.call():
			return true
		if gs.guide_busy():
			if not shot_at.has("say"):
				shot_at["say"] = true
				_talks.append(" ".join(gs.first_guide._dialog._lines))
				await _snap(tag + "_say")
			await _close_dialogs(gs)
			continue
		var r: Rect2 = gs.first_guide.ring_rect()
		var pick: Control = _pick()
		if pick != null:  # 앉힐 사람 목록이 열림: 첫 사람
			await _click(pick.get_global_rect().get_center())
		elif r.size.x > 1.0 and Rect2(0, 0, 1152, 648).has_point(r.get_center()):
			if shot_at.size() < 8 and not shot_at.has(r.position.round()):
				shot_at[r.position.round()] = true
				await _snap("%s_%d" % [tag, shot_at.size()])
			await _click(r.get_center())
		else:
			_stuck = "고리 %s %s · 창 %s · 고른 건물 %d" % [gs.first_guide.ringing(), r, is_instance_valid(current_scene.smithy_screen), current_scene.selected_uid]
		await create_timer(0.1).timeout
	var sc: Control = current_scene
	print("    … 멈춤: %s · 조용 %s · 서장 조용 %s · 목걸이 단계 %s · %d일 · 무기 %s" % [_stuck, sc.calm(), sc.opening_quiet(), gs.run.opening.is_done("p_necklace"), sc.terr.day, SmithyGuide._pick(gs.run, sc.terr)])
	await _snap(tag + "_stuck")
	return false


var _stuck: String = ""


func _pick() -> Control:
	var scene: Control = current_scene
	if scene.get("picker") == null or not (scene.picker as Control).is_visible_in_tree():
		return null
	for b: Node in scene.picker.find_children("Pick_*", "Button", true, false):
		if not (b as Button).disabled:
			return b as Control
	return null


func _run() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	for s: Dictionary in OpeningQuest.steps():
		if String(s.id) == "p_necklace":
			break
		gs.run.opening.done.append(String(s.id))
	gs.run.opening.chapter_shown = 5
	gs.run.dawn_pending = false
	gs.run.territory.day = 3
	gs.run.territory.guide_on = true
	gs.run.territory.audit.ledger_told = true
	# 이빨은 어젯밤 숨은 자리에서 찾아 옴 (아침에 이미 있음)
	var bram: String = gs.run.add_hunter(RescueData.of("h_bram").join_star, RescueData.of("h_bram").job, "하겐", "h_bram")
	gs.run.gear_rack.exclusives["h_bram"] = "core"
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames_n(20)
	var scene: Control = current_scene
	for i in 40:
		if is_instance_valid(scene.talk):
			break
		await create_timer(0.2).timeout
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await _frames_n(3)
		_find_button(scene.talk, "안내 받기").pressed.emit()
		await _frames_n(3)
	for step: Dictionary in scene.guide_flow._steps():
		scene.terr.guide_done.append(String(step.id))
	for entry: Dictionary in (load("res://data/territory/guide.tres") as Resource).get("first"):
		gs.guide_mark(String(entry.id))
	var t: TerritoryLogic = scene.terr
	var rack: GearRack = gs.run.gear_rack
	print("[3일 낮: 목걸이]")
	t.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	t.gain("wood", 20)
	t.gain("ore", 6)
	t.gain("gold", 200)
	if t.book.people.is_empty():
		t.book.add_new(1, "migrant")
	await _close_dialogs(gs)
	scene.refresh()
	await _frames_n(4)
	_check(await _walk(gs, func() -> bool: return rack.exclusive_ordered("h_bram"), "smithy_a"), "고리만 따라 누르면 목걸이를 주문함 (새벽에 완성)")
	for i in 40:  # 벼리는 장면 → 완성 카드 → 닫기
		await create_timer(0.2).timeout
		if scene.find_child("ForgeOk", true, false) != null:
			break
	var ok_button: Button = scene.find_child("ForgeOk", true, false) as Button
	if ok_button != null:
		ok_button.pressed.emit()
	await _frames_n(3)
	TownWindows.make_room(scene)
	gs.first_guide.stop_ring()
	rack.exclusives.erase("h_bram")
	gs.run.opening.done.erase("p_necklace")
	_check(String(gs.run.opening.current(false).get("id", "")) != "p_necklace", "이빨을 못 찾았으면 목걸이 단계가 무기 안내를 막지 않음")
	gs.run.opening.done.append("p_necklace")
	rack.exclusives["h_bram"] = "order"
	# 하룻밤: 하루 주문은 하나라 무기는 목걸이가 나온 다음 날
	rack.finish_exclusive("ex_bram")
	t.orders.clear()
	t.day += 1
	print("[동료 무기 주문]")
	for i in 40:
		await create_timer(0.1).timeout
		if gs.guide_busy():
			break
	var short: String = " ".join(gs.first_guide._dialog._lines) if gs.guide_busy() else ""
	_check(short.contains("철 활") and short.contains("가죽 1"), "재료가 모자라면 무엇이 드는지 한 번 말함 (%s)" % short)
	await _close_dialogs(gs)
	t.gain("hide", 2)
	_talks.clear()
	_check(await _walk(gs, func() -> bool: return not t.orders.is_empty(), "smithy_b"), "이어서 무기 주문까지 고리가 이끎 (%s)" % [t.orders])
	_check(not _talks.is_empty() and String(_talks[0]).contains("하겐") and String(_talks[0]).contains("06:00"), "누구의 무기인지 · 언제 나오는지 말함 (%s)" % [_talks])
	await create_timer(0.8).timeout
	_check(not gs.first_guide.ringing() and t.guide_done.has(SmithyGuide.ORDERED), "주문하면 고리가 끝나고 기억함")
	TownWindows.make_room(scene)
	print("[완성 → 장착]")
	var id: String = String(t.orders[0].id) if not t.orders.is_empty() else "iron_blade"
	t.orders.clear()  # 새벽 정산 (run_day)이 하는 일: 주문 → 가진 장비
	var made: Dictionary = rack.add_gear(id)
	t.day += 1
	_talks.clear()
	_check(await _walk(gs, func() -> bool: return rack.gear_wearer(int(made.uid)) != "", "smithy_c"), "상태창이 열리고 [장착]까지 고리가 이끎")
	_check(rack.gear_wearer(int(made.uid)) == bram, "하겐이 무기를 낌 (%s)" % rack.gear_wearer(int(made.uid)))
	await _frames_n(3)
	scene.lord_menu.close()
	for i in 40:
		await create_timer(0.1).timeout
		if t.guide_done.has(SmithyGuide.WORN):
			break
	_check(t.guide_done.has(SmithyGuide.WORN) and gs.guide_busy(), "닫으면 마무리 한마디 · 다시 안 나옴")
	await _close_dialogs(gs)
	gs.end_run()
	print("[1일 밤: 귀환]")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	for s: Dictionary in OpeningQuest.steps():
		if String(s.id) == "p_return1":
			break
		if String(s.id) != "p_rescue":
			gs.run.opening.done.append(String(s.id))
	gs.run.opening.chapter_shown = 2
	gs.run.territory.guide_on = true
	gs.run.dawn_pending = false
	scene = await _open(gs)
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await _frames_n(3)
		_find_button(scene.talk, "안내 받기").pressed.emit()
	gs.run.territory.guide_on = true
	await _close_dialogs(gs)
	EveningFlow.leave_by_gate(scene, false)
	await _frames_n(12)
	await _close_dialogs(gs)
	for flag: String in ["clue:west_tutorial:1", "clue:west_tutorial:2", "clue:west_tutorial:3", "opening:p_howl", "seen:p_howl"]:
		gs.night_map.flags[flag] = true
	gs.run.rescue_log.oath_scenes.clear()
	current_scene._after_action()
	for i in 100:
		await process_frame
		if gs.guide_busy():
			break
	print("    서장 밤 단계 %s · 안내 %s" % [gs.run.opening.current(true).get("id", "-"), gs.guide_is_on()])
	var said: String = " ".join(gs.first_guide._dialog._lines) if gs.guide_busy() else ""
	_check(said.contains("[귀환]") and said.contains("30%"), "싸움이 끝나면 왜 · 어떻게 돌아가는지 (%s)" % said)
	await _snap("night_home_say")
	await _close_dialogs(gs)
	await _frames_n(5)
	var home: Button = current_scene.find_child("Home", true, false) as Button
	_check(gs.first_guide.ringing() and gs.first_guide.ring_rect().has_point(home.get_global_rect().get_center()) and current_scene._home_lit, "고리 = [귀환] · 단추가 금빛")
	await _snap("night_home")
	await _click(home.get_global_rect().get_center())
	await _frames_n(3)
	_check(ConfirmBox.is_open(), "누르면 귀환 확인 창")
	ConfirmBox.close_any()
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
