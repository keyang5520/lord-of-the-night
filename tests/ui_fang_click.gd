extends "res://tests/ui_oath_click.gd"
## 새 이야기 2일 밤 화면 테스트 (C-267): 북쪽 산길의 하겐 구출 (C-320) → 잿빛 송곳니 HP 절반에서 구름이 걷히고 첫 본모습 → 결과 → 귀환 화면 → 3일 새벽.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_fang_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	TestPreset.to_first_night(gs.run)
	gs.field_region_chosen = true
	var run: RunState = gs.run
	var bran: RescueData = RescueData.of(OpeningQuest.BRANN)
	run.add_hunter(bran.join_star, bran.job, bran.display_name, bran.id)
	run.rescue_log.oath_scenes.clear()
	for s: Dictionary in OpeningQuest.steps():
		if int(s.chapter) <= 3 and not run.opening.done.has(String(s.id)):
			run.opening.done.append(String(s.id))
	run.opening.chapter_shown = 3
	for flag: String in ["opening:p_wolves", "clue:west_tutorial:1", "clue:west_tutorial:2", "clue:west_tutorial:3", "opening:p_howl", "seen:p_howl", NightMapLogic.READY_FLAG]:
		run.field_flags[flag] = true
	if OS.get_cmdline_user_args().has("realms"):
		await _realms(gs, run)
		quit(1 if _failures > 0 else 0)
		return
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _until(gs.NIGHT_MAP_SCENE)
	for i in 600:  # 장 제목 → 지도가 산길로 옮겨 감 → 세바스 한마디
		if gs.guide_busy() and current_scene._tour_on:
			break
		await process_frame
	_check(current_scene._tour_on and current_scene._tour_marks.size() == 1 and current_scene._tour_marks[0].id == "n_t3", "세바스가 말하는 자리를 지도에서 가리킴 (북쪽 산길)")
	await _snap("1_tour")
	await _hush(gs)
	_check(not current_scene._tour_on, "말이 끝나면 제자리로")
	await _snap("1_map")
	gs.night_map.move_to("n_t1")
	gs.night_map.move_to("n_t2")
	print("[북쪽 산길]")
	_check(await _to_fight(gs, "n_t3") and current_scene.rescue != null and _shown_slots(current_scene)[0] == 0 and current_scene.battle.lord_skills[0].id == "dh_bless" and current_scene.hold_button.visible and not current_scene.form_button.visible, "하겐 구출: 피의 가호 한 칸 · 태도 버튼 · 본모습은 아직")
	await _snap("2_pack")
	await _finish(gs)
	await _hush(gs)
	_check(gs.run.hunter_list.size() == 2 and gs.run.training.lord_equipped() == (["dh_bless", "dh_stroke"] as Array[String]), "하겐 합류 · 한 획")
	gs.night_map.move_to("n_t2")
	gs.night_map.move_to("w_t2")
	gs.night_map.move_to("w_t3")
	gs.night_map.move_to("w_t4")
	print("[잿빛 송곳니]")
	_check(await _to_fight(gs, "w_t5"), "송곳니 굴")
	var battle: Node = current_scene
	_check(battle.battle.bare_at_half != null and not battle.form_button.visible, "처음엔 본모습 버튼 없음")
	await _wait(0.6)
	await _snap("3_fang")
	var fang: DarkUnit = battle.battle.bare_at_half
	battle.battle._damage(fang, 9999, null, {"snatch": true, "lit": false})
	await _frames(3)
	_check(fang.hp == ceili(fang.data.max_hp / 2.0) and battle.battle.clouds.is_empty(), "한 방에 깎여도 절반에서 멈추고 구름이 걷힘")
	_check(battle.form_button.visible and battle.time_scale() == 0.0 and gs.guide_busy(), "본모습 버튼이 처음 보임 · 멈춤 · 세바스 한마디")
	await _hush(gs)
	_check(battle.time_scale() == 0.0, "대사를 닫아도 누를 때까지 멈춤")
	await _snap("4_moon")
	await _click(battle.form_button.get_global_rect().get_center())
	await _frames(2)
	_check(battle.battle.true_form_left > 0.0 and battle.time_scale() > 0.0, "누르면 본모습 · 시간이 흐름")
	await _wait(1.5)
	await _snap("5_form")
	battle.battle.true_form_left = 0.01
	await _wait(0.6)
	_check(not battle.battle.clouds.is_empty() or battle.over, "풀리면 구름이 돌아옴")
	battle._ai_finish()
	for i in 200:
		if _find("ResultOk") != null:
			break
		await process_frame
	await _wait(1.2)
	await _snap("6_result")
	_check(_find("OathLines") != null, "이긴 뒤 하겐과의 말")
	_find("ResultOk").pressed.emit()
	await _until(gs.NIGHT_MAP_SCENE)
	print("[옆길]")
	for i in 600:  # 돌아가는 길: 새로 열린 옆길을 지도에서 가리킴 (C-269)
		if gs.guide_busy() and current_scene._tour_on and current_scene._tour_marks.size() == 3:
			break
		await process_frame
	_check(current_scene._tour_on and current_scene._tour_marks.size() == 3, "송곳니를 이기면 옆길 세 자리를 가리킴")
	await _wait(1.5)
	await _snap("6_side")
	await _hush(gs)
	await _snap("6_side_map")
	_check(current_scene._shown("w_b0_3") and not current_scene._walls.has("w_b0_1"), "옆길의 안개가 걷힘 · 돌아가도 됨")
	print("[귀환]")
	gs.night_map.go_home()
	current_scene._after_action()
	await _until("res://scenes/ui/reward.tscn")
	await _hush(gs)
	await _wait(1.0)
	await _snap("7_reward")
	_check(_find("SpoilCards") != null, "첫 전리품 칙령 3장")
	await _wait(1.2)
	await _snap("8_cards")
	gs.end_run()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 서장이 끝난 첫 밤만 (-- realms): 네 영지 → 마을 → 문지기 → 주인 자리
func _realms(gs: Node, run: RunState) -> void:
	print("[서장 뒤 첫 밤]")
	run.opening.chapter_shown = 5
	for s: Dictionary in OpeningQuest.steps():
		if not run.opening.done.has(String(s.id)):
			run.opening.done.append(String(s.id))
	run.reward_pending = false
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _until(gs.NIGHT_MAP_SCENE)
	var seen: Array[String] = []
	for k in 4:
		for i in 900:
			if gs.guide_busy() and current_scene._tour_on and not current_scene._tour_marks.is_empty():
				break
			if gs.guide_busy() and not current_scene._tour_on:
				gs.first_guide._dialog.chosen.emit("")
			await process_frame
		if current_scene._tour_marks.is_empty():
			break
		seen.append(String(current_scene._tour_marks[0].id))
		await _snap("9_realms_%d" % k)
		gs.first_guide._dialog.chosen.emit("")
		await _frames(2)
	_check(seen == (["n_t23", "w_t7", "w_t17", "w_t23"] as Array[String]), "네 영지 → 서쪽 마을 → 문지기 → 주인 자리 (%s)" % str(seen))
	gs.end_run()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
