extends SceneTree
## 새 이야기 · 1일 밤 화면 (C-228): 시작 화면 → 밤 지도 → 늑대 · 우두머리 · 발자국 → 브란 구출 전투 (서약 · 피의 가호, C-320) → 큰 울음소리 → 귀환 → 시험판 끝.
## 스킬 칸이 서약 뒤에 생기는지 · 저장 파일을 안 건드리는지. 기본 창 1152 × 648.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_oath_click.gd  (화면 찍기: -- shot=폴더)

const TITLE: String = "res://scenes/ui/title.tscn"
const E := BattleUnit.Team.ENEMY

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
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
	await _until(gs.NIGHT_MAP_SCENE)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()  # 사용자의 「새 게임」 저장이 있는 상태
	gs.save_dawn()
	gs.end_run()
	var before: Array = [gs.save_path, gs.dawn_path].map(func(p: String) -> String: return FileAccess.get_md5(p))
	print("[시작 화면 → 1일 밤]")
	change_scene_to_file(TITLE)
	await _frames(8)
	await _snap("1_title")
	var button: Button = _find("TitleOath")
	_check(button != null, "시작 화면에 따로 버튼")
	await _click(button.get_global_rect().get_center())
	_check(await _until(gs.NIGHT_MAP_SCENE) and gs.trial and gs.run.oath_story, "밤 지도로 바로 · 새 이야기 규칙")
	await _wait(1.8)
	await _hush(gs)
	await _snap("2_map")
	print("[싸움마다 새것 하나]")
	_check(await _to_fight(gs, "w_t1") and current_scene._logic.lord_skills.is_empty() and not current_scene._item_box.visible, "늑대 둘: 스킬 없음 (꺼진 서약등만)")
	await _finish(gs)
	_check(await _to_fight(gs, "w_t2") and current_scene._logic.lord_skills.is_empty() and not current_scene._item_box.visible, "우두머리: 스킬 없음 (꺼진 서약등만)")
	_check(current_scene.time_scale() > 0.0 and current_scene._lesson_label.text.contains("불 밖으로"), "멈추지 않고, 불 밖으로 나올 때를 기다리라는 안내 (%s)" % current_scene._lesson_label.text)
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
	_check(await _to_fight(gs, "w_t4") and current_scene._skills_box.visible and current_scene._logic.lord_skills.is_empty() and not current_scene._hold_button.visible and not current_scene._form_button.visible, "브란 구출: 스킬 칸은 꺼진 서약등 · 태도 · 본모습 버튼 없음")
	print("[구출 전투 안의 서약]")
	var battle: Node = current_scene
	var rescue: Control = battle.rescue
	_check(rescue != null and rescue.runner.held.who == "브란", "브란이 매달린 채 말함")
	await _wait(1.0)
	await _snap("4_brann")
	for i in 900:
		if rescue.runner.held.get("do", "") == "oath":
			break
		if rescue._talking():
			rescue.runner.go_on()
			continue
		battle._logic.step()
		for foe: DarkUnit in battle._logic.stage_units:
			if foe.team == E and foe.on_stage() and not rescue.runner.freed.has("브란"):
				foe.hp = 0
				battle._logic._knock_out(foe)
		if i % 5 == 0:
			await process_frame
	await _frames(3)
	_check(rescue._oath != null and battle.time_scale() == 0.0, "약속 뒤 서약 장면")
	await _wait(1.4)
	await _snap("5_lamp")
	rescue._oath.close()
	await _frames(4)
	_check(battle._skills_box.visible and _shown_slots(battle)[0] == 0 and battle._logic.lord_skills[0].id == "dh_bless", "첫 스킬 칸에 피의 가호")
	await _snap("6_bless")
	await _finish(gs)
	await _frames(6)
	_check(_find("OathScene") == null and gs.run.hunter_list.size() == 1 and String(gs.run.hunter_list[0].named) == "h_brann", "돌아오면 브란이 합류해 있고 서약 장면은 다시 안 나옴")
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
	var after: Array = [gs.save_path, gs.dawn_path].map(func(p: String) -> String: return FileAccess.get_md5(p))
	_check(before == after and not FileAccess.file_exists(gs.suspend_path), "사용자의 저장 파일은 그대로 · 중단 저장도 안 남음")
	(_find("TrialTitle") as Button).pressed.emit()
	_check(await _until(TITLE) and gs.run == null and not gs.trial, "시작 화면으로")
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
