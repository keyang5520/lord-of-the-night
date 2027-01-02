extends SceneTree
## 동료 구출 (C-259)이 밤 지도와 영지 화면에서 이어지는지: 세바스가 자리를 가리킴 → 얼굴 핀 → 구출 전투 → 이김 → 칸 고르기 창 → 합류 · 못 구한 동료가 새벽에 찾아오는 장면.
## 저장 파일은 안 건드림 (GameState.trial). 기본 창 1152 × 648.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_rescue_night_click.gd  (화면 찍기: -- shot=폴더)

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(180.0, true, false, true).timeout.connect(func() -> void:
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


func _until(cond: Callable, seconds: float = 8.0) -> bool:
	var left: float = seconds
	while left > 0.0 and not cond.call():
		await _wait(0.05)
		left -= 0.05
	return cond.call()


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _press(node_name: String) -> void:
	var b: Button = _find(node_name) as Button
	_check(b != null and b.is_visible_in_tree() and not b.disabled, "버튼 %s" % node_name)
	if b != null:
		b.pressed.emit()
	await _frames(3)


func _snap(file: String) -> void:
	if _shot == "":
		return
	await _frames(4)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


## 4일 밤을 앞둔 새 이야기: 하겐 · 브란 · 카스와 함께, 스킬 네 칸이 참
func _story_run(gs: Node, day: int, joined: Array) -> RunState:
	gs.start_new_run()
	TestPreset.to_first_night(gs.run)
	gs.field_region_chosen = true
	var run: RunState = gs.run
	run.opening.skip()
	run.field_flags["slain:w_t5"] = true
	run.prologue = false
	run.night_index = day - 1
	run.territory.buildings.append({"uid": 9902, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "level": 1, "assigned": "", "build_min": 0})
	run.levels["lord"] = day + 1
	for named: String in joined:
		var d: RescueData = RescueData.of(named)
		run.add_hunter(d.join_star, d.job, d.display_name, named, [d.trait_id] if d.trait_id != "" else [])
	run.rescue_log.oath_scenes.clear()
	run.territory.guide_on = true
	for e: Dictionary in gs.first_guide.table.first:
		if not run.territory.guide_done.has(String(e.id)):
			run.territory.guide_done.append(String(e.id))
	return run


func _run() -> void:
	await _frames(2)
	var gs: Node = root.get_node("GameState")
	var run: RunState = _story_run(gs, 4, ["h_brann", "h_bram", "h_kas"])
	for id: String in ["dh_dread"]:  # 검문소 대장에게서
		(run.training.cards.get_or_add("lord", []) as Array).append(id)
		run.training.auto_equip("lord", id)
	_check(run.training.lord_equipped().size() == 4, "되찾은 스킬까지 네 칸이 참 %s" % [run.training.lord_equipped()])
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _until(func() -> bool: return gs.night_map != null and current_scene != null)
	var map: Control = current_scene
	print("[밤 지도]")
	_check(await _until(func() -> bool: return gs.first_guide.busy()), "세바스가 말함")
	_check(map._tour_marks.size() == 1 and String(map._tour_marks[0].id) == "w_t6" and String(map._tour_marks[0].name) == "세라", "그동안 지도가 세라의 자리를 가리킴")
	_check(String(map.quest_lines()).contains("세라 구하기"), "할 일 줄에 「세라 구하기」")
	await _wait(0.6)
	await _snap("01_tour")
	gs.first_guide._dialog.skip_to_end()
	gs.first_guide._dialog.chosen.emit("")
	_check(await _until(func() -> bool: return not map._tour_on), "말이 끝나면 지도가 돌아옴")
	await _frames(3)
	var night: NightMapLogic = gs.night_map
	night.site = "w_t6"
	map._refresh()
	map._show_pin()
	await _wait(0.4)
	_check(String((_find("PinTitle") as Label).text).contains("세라 구하기 · 횃불 세는 궁수"), "핀 창 이름")
	await _snap("02_pin")
	await _press("Pin_fight")
	_check(await _until(func() -> bool: return _find("Rescue") != null), "바로 구출 전투")
	var battle: Node = current_scene
	print("[전투]")
	await _wait(0.6)
	await _snap("03_battle")
	_check(battle.battle.kind == "rescue" and battle.in_night() and battle.battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage()).size() == 3, "파티 셋과 싸움 · 세라는 아직 갇혀 있음")
	battle._ai_finish()
	_check(await _until(func() -> bool: return _find("ResultOk") != null, 20.0), "결과 창")
	_check(battle.battle.get_result() == BattleOutcome.Result.VICTORY, "이김")
	_check(run.hunter_list.size() == 4 and String(run.hunter_list[-1].named) == "h_sera" and not run.gear_rack.exclusives.has("h_sera"), "결과 창이 뜰 때 이미 합류 (여기서 꺼도 안 잃음) · 전용 재료는 숨은 자리에서")
	_check(root.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).is_visible_in_tree() and (l as Label).text.contains("오늘 밤부터 함께 싸웁니다 · HP")), "결과 창: 오늘 밤 남은 싸움을 함께")
	await _wait(0.3)
	await _snap("04_result")
	await _press("ResultOk")
	print("[칸 고르기]")
	_check(await _until(func() -> bool: return _find("OathSlots") != null), "「피안개」를 어느 칸에 낄지 물음")
	_check(_find("OathScene") == null, "서약 장면은 다시 안 나옴")
	await _wait(0.4)
	await _snap("05_slot")
	await _press("OathSlot2")
	_check(run.training.lord_equipped()[1] == "dh_mist" and run.rescue_log.oath_swap == "", "2번 칸에 끼움")
	_check(not String(current_scene.quest_lines()).contains("세라 구하기"), "할 일 줄에서 사라짐")
	await _wait(0.4)
	await _snap("06_after")
	print("[이어지는 전투 · C-269]")
	var sera: String = String(run.hunter_list[-1].id)
	night = gs.night_map
	_check(run.hunter_slots() == 3 and night.party_ids.has(sera) and night.party_ids.size() == 5, "칸은 셋이지만 세라까지 다섯이 함께 %s" % [night.party_ids])
	run.hp["lord"] = roundi(run.unit_view("lord").max_hp * 0.5)
	run.hp[sera] = roundi(run.unit_view(sera).max_hp * 0.5)
	# 핀은 판마다 달라서 (도적이 없는 밤 · 횃불이 없는 무리 · 깊은 칸의 센 무리면 세라가 못 쏨) 동쪽 줄기 한 칸에 횃불 든 순찰병 둘을 정해 둠
	var patrol: String = ""
	for at: String in night.pins:
		if patrol == "" and at.begins_with("e_t") and night.site_open(at) and night.dark_kind(night.pins[at]) == "night" and not night.held(at):
			patrol = at
	if patrol == "":
		patrol = "e_t2"
	night.pins[patrol] = {"kind": "bandit", "site": patrol, "battles": ["road_patrol|road_patrol"], "level": 4, "enemy_first": [], "index": 0, "event": "", "done": false}
	night.site = patrol
	current_scene._refresh()
	current_scene._show_pin()
	await _wait(0.3)
	await _snap("06b_next_pin")
	night.site_work.act("fight")
	_check(await _until(func() -> bool: return current_scene != null and current_scene.get("battle") != null and _find("Rescue") == null), "다음 전투가 열림")
	battle = current_scene
	var hurt: Array = battle.battle.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and u.data.id in ["lord", sera])
	_check(hurt.size() == 2 and hurt.all(func(u: BattleUnit) -> bool: return absf(u.hp_ratio() - 0.5) < 0.03), "HP 절반이던 둘은 절반으로 시작")
	var archer: DarkUnit = battle.battle.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.data.id == sera)[0]
	var called: bool = false  # 세라가 알아서 쏘는 때는 판마다 달라서 (횃불 든 적이 혼자 밝히는 자리에 설 때), 8초 안에 안 쏘면 이름을 불러 바로 쏘게 함 (C-223)
	if not await _until(func() -> bool: return _find("TalentLine") != null, 8.0):
		called = await _until(func() -> bool: return _find("TalentLine") != null or battle.battle.call_ally(archer) == "", 20.0)
	_check(await _until(func() -> bool: return _find("TalentLine") != null, 2.0), "세라가 재주를 처음 쓸 때 설명 한 줄%s" % (" (이름을 불러서)" if called else ""))
	_check(_find("TalentLine") != null and String((_find("TalentLine") as Label).text).begins_with("세라의 재주"), "이미 싸워 본 셋은 안 나오고 막 영입한 세라만")
	_check(is_equal_approx(battle.time_scale(), 0.3), "그동안 시간 30%")
	await _snap("06c_talent")
	_check(await _until(func() -> bool: return _find("TalentLine") == null, 5.0) and run.field_flags.has("talent_told:" + sera), "잠깐 뒤 사라지고 다시 안 나옴")
	print("[못 구한 동료]")
	var late: RunState = _story_run(gs, 3, ["h_brann", "h_bram"])
	late.rescue_log.rescue_days["h_kas"] = 2
	late.departed = true
	late.rest_night()
	_check(late.rescue_log.oath_scenes.is_empty() and late.hunter_list.size() == 2, "이틀이 지나도 카스가 안 옴")
	late.finish_return()
	late.territory.gold += 10  # 금고가 움직인 날에만 결산 창이 뜸 (screens.md ⑦-1)
	change_scene_to_file(gs.TERRITORY_SCENE)
	_check(await _until(func() -> bool: return current_scene != null and current_scene.get("report_box") != null and current_scene.report_box.visible, 15.0), "영지 새벽: 바로 결산 창")
	await _wait(1.0)
	_check(_find("OathScene") == null, "새벽에 서약 장면이 안 뜸")
	await _snap("07_dawn")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
