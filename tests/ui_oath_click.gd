extends SceneTree
## 새 이야기 · 1일 밤 화면 (C-228): 시작 화면 → 밤 지도 → 늑대 · 우두머리 · 발자국 · 브람 → 서약 장면 → 한 획을 써 보는 싸움 → 큰 울음소리 → 귀환 → 시험판 끝.
## 스킬 칸이 하나씩 느는지 · 첫 한 획까지 멈추는지 · 저장 파일을 안 건드리는지. 기본 창 1152 × 648.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_oath_click.gd  (화면 찍기: -- shot=폴더)

const TITLE: String = "res://scenes/ui/title.tscn"
const E := BattleUnit.Team.ENEMY

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(100.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## 무대 위에서 끌기 (누름 → 움직임 → 뗌)
func _drag(battle: Node, from: Vector2, to: Vector2, shot: String = "") -> void:
	var view: Control = battle._stage_view
	for i in 3:
		var at: Vector2 = view.global_position + view.to_view(from if i == 0 else to)
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		root.push_input(move)
		await process_frame
		if i == 1:
			if shot != "":
				await _snap(shot)
			continue
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = i == 0
		e.position = at
		e.global_position = at
		root.push_input(e)
		await process_frame


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _snap(file: String) -> void:
	if _shot == "":
		return
	await _frames(4)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


## 세바스 대화창을 다 닫음
func _hush(gs: Node) -> void:
	for i in 20:
		await _frames(2)
		while current_scene != null and current_scene.get("_tour_on") == true and not gs.first_guide.busy():  # 지도 훑어보기 (C-267)
			await process_frame
		if not gs.first_guide.busy():
			await _frames(2)
			if not gs.first_guide.busy():
				return
		gs.first_guide._dialog.skip_to_end()
		gs.first_guide._dialog.chosen.emit("")


func _until(path: String, seconds: float = 20.0) -> bool:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if current_scene != null and current_scene.scene_file_path == path:
			await _frames(4)
			return true
		await process_frame
	return false


func _shown_slots(battle: Node) -> Array:
	return range(battle._skill_buttons.size()).filter(func(i: int) -> bool: return battle._skill_buttons[i].is_visible_in_tree())


## 그 자리로 가서 싸움이 걸리면 전투 화면까지
func _to_fight(gs: Node, at: String) -> bool:
	await _hush(gs)
	gs.night_map.move_to(at)
	if not gs.night_map.is_waiting_battle():
		gs.night_map.act("fight")
	return await _until(gs.BATTLE_SCENE)


func _finish(gs: Node) -> void:
	current_scene._ai_finish()
	await _frames(20)
	var ok: Button = null
	for i in 200:
		ok = _find("ResultOk")
		if ok != null:
			break
		await process_frame
	ok.pressed.emit()
	await _until(gs.field_scene())


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()  # 사용자의 「새 게임」 저장이 있는 상태
	gs.save_dawn()
	gs.end_run()
	var before: Array = [gs.SAVE_PATH, gs.DAWN_PATH].map(func(p: String) -> String: return FileAccess.get_md5(p))
	print("[시작 화면 → 1일 밤]")
	change_scene_to_file(TITLE)
	await _frames(8)
	await _snap("1_title")
	var button: Button = _find("TitleOath")
	_check(button != null, "시작 화면에 따로 버튼")
	await _click(button.get_global_rect().get_center())
	_check(await _until(gs.field_scene()) and gs.trial and gs.run.oath_story, "밤 지도로 바로 · 새 이야기 규칙")
	await _wait(1.8)
	await _hush(gs)
	await _snap("2_map")
	print("[싸움마다 새것 하나]")
	_check(await _to_fight(gs, "w_t1") and _shown_slots(current_scene) == [] and not current_scene._item_box.visible, "늑대 둘: 스킬 칸 없음")
	await _finish(gs)
	_check(await _to_fight(gs, "w_t2") and _shown_slots(current_scene) == [] and not current_scene._item_box.visible, "우두머리: 스킬 칸 없음")
	_check(not current_scene.waiting_skill() and current_scene.time_scale() > 0.0 and current_scene._lesson_label.text.contains("불 밖으로"), "멈추지 않고, 불 밖으로 나올 때를 기다리라는 안내 (%s)" % current_scene._lesson_label.text)
	await _snap("3_alpha")
	await _finish(gs)
	await _hush(gs)
	gs.night_map.move_to("w_t3")
	current_scene._after_action()
	await _frames(20)
	_check(current_scene._here_button.is_visible_in_tree() and current_scene._here_button.text != "", "흔적 자리: 가운데 큰 금색 단추 (C-306) (%s)" % current_scene._here_button.text)
	await _snap("3_search")
	gs.night_map.act("search")
	current_scene._after_action()
	_check(await _to_fight(gs, "w_t4") and _shown_slots(current_scene) == [] and not current_scene._hold_button.visible, "브람 구출: 스킬 칸 없음 · 태도 버튼 없음")
	await _wait(5.5)
	_check(not current_scene.waiting_skill() and current_scene._lesson_label.text.contains("떼어 내세요"), "늑대를 떼어 내라는 안내 (%s)" % current_scene._lesson_label.text)
	await _snap("4_bram")
	await _finish(gs)
	print("[서약 장면]")
	var oath: OathScene = _find("OathScene")
	_check(oath != null and String(oath.pages[0].kind) == "scene" and String(oath.pages[1].who) == "미라벨" and String(oath.pages[3].kind) == "vow" and oath.pages.size() == 7, "돌아오면 서약 장면 (손을 내밂 · 약속 · 대답 · 맞잡은 손 · 한 줄 · 등 · 스킬, C-306)")
	await _wait(1.6)
	await _snap("5_oath")
	_check(not gs.first_guide.busy(), "장면 동안 세바스는 기다림")
	for i in 20:
		if String(oath.page().kind) == "lamp":
			break
		if String(oath.page().kind) == "vow":
			await _wait(2.6)
			await _snap("5_vow")
		oath.advance()
		await _frames(2)
	_check(String(oath.page().kind) == "lamp", "약속 · 대답 · 맞잡은 손 뒤 지하의 등")
	await _wait(1.4)
	await _snap("6_lamp")
	oath.advance()
	await _wait(0.6)
	_check(String(oath.page().kind) == "skill", "돌려받은 스킬")
	await _snap("7_skill")
	await _click(Vector2(500, 300))
	await _frames(6)
	await _snap("8_sebas")
	_check(gs.first_guide.busy() and String(gs.first_guide._dialog._lines[0]).contains("서약이 돌아왔군요"), "장면 뒤 세바스 한 마디")
	await _hush(gs)
	print("[한 획을 써 보는 싸움]")
	_check(await _until(gs.BATTLE_SCENE), "저절로 둘째 싸움")
	var battle: Node = current_scene
	_check(_shown_slots(battle) == [0] and battle.waiting_skill() and battle.time_scale() == 0.0, "한 획 한 칸 · 첫 한 획까지 멈춤")
	_check(battle._logic.carried_blood >= 2, "피는 값만큼 채워 줌 (%d)" % battle._logic.carried_blood)
	var line: PackedVector2Array = battle.guide_line()
	_check(line.size() == 2 and (battle._logic.stroke_preview(line[0], line[1]).hits as Array).size() == 3, "금색 선이 어둠 속 늑대 셋을 지남")
	await _wait(0.5)
	await _snap("9_stroke_wait")
	await _click(battle._skill_buttons[0].get_global_rect().get_center())
	_check(battle._aim != null and battle._aim.id == "dh_stroke", "1번 칸 → 조준")
	await _drag(battle, line[0], line[0] + Vector2(-80, 0))
	_check(battle.waiting_skill() and battle._aim != null, "엉뚱한 데 그으면 안 쓰고 다시")
	await _drag(battle, line[0], line[1], "10_stroke")
	_check(not battle.waiting_skill() and battle.time_scale() > 0.0, "금색 선대로 그으면 시간이 흐름")
	var hurt: int = battle._logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.hp < u.data.max_hp).size()
	_check(hurt == 3, "늑대 셋이 한 번에 베임 (%d)" % hurt)
	await _wait(0.4)
	await _snap("11_stroke_after")
	var told: float = 20.0  # 영입 뒤 첫 전투: 브람의 재주 소개 (C-269)
	while told > 0.0 and _find("TalentLine") == null and not battle._over:
		await _wait(0.05)
		told -= 0.05
	_check(_find("TalentLine") != null and String((_find("TalentLine") as Label).text).begins_with("브람의 재주"), "브람이 덫을 처음 놓을 때 설명 한 줄")
	await _snap("11_talent")
	await _finish(gs)
	print("[큰 울음소리 · 귀환]")
	var howl: OathScene = _find("HowlScene")
	_check(howl != null, "울음소리 장면")
	await _wait(0.9)
	await _snap("11_howl")
	await _wait(1.8)
	howl.advance()
	await _snap("12_howl_talk")
	howl.close()
	await _frames(4)
	_check(gs.run.opening.is_done("p_howl") and gs.night_map.flags.has("seen:p_howl"), "본 것으로")
	await _hush(gs)
	gs.night_map.go_home()
	current_scene._after_action()
	_check(await _until(gs.REWARD_SCENE), "귀환 정산")
	await _frames(10)
	await _snap("13_reward")
	current_scene._go_territory()
	await _frames(4)
	_check(_find("TrialEnd") != null, "시험판 끝 화면 (영지로 안 감)")
	await _snap("14_end")
	var after: Array = [gs.SAVE_PATH, gs.DAWN_PATH].map(func(p: String) -> String: return FileAccess.get_md5(p))
	_check(before == after and not FileAccess.file_exists(gs.SUSPEND_PATH), "사용자의 저장 파일은 그대로 · 중단 저장도 안 남음")
	(_find("TrialTitle") as Button).pressed.emit()
	_check(await _until(TITLE) and gs.run == null and not gs.trial, "시작 화면으로")
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
