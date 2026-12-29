extends SceneTree
## 강적의 심장이 실제 밤에서 이어지는지: 밤 지도의 강적 → 이김 → 결과 창 → 심장 장면에서 고르기 → 밤 지도 → 저장 · 불러오기 → 새벽에 다시 안 물음.
## 실행: python tests/run_tests.py ui_heart_night_click

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(85.0).timeout.connect(func() -> void:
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
	var run: RunState = _story_run(gs, 5, ["h_brann", "h_bram", "h_kas"])
	run.training.skill_done["lord"] = int(run.levels["lord"])
	var had: Array = run.training.cards_of("lord").duplicate()
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _until(func() -> bool: return gs.night_map != null and current_scene != null)
	await _wait(0.5)
	if gs.first_guide.busy() and gs.first_guide._dialog != null:
		gs.first_guide._dialog.skip_to_end()
		gs.first_guide._dialog.chosen.emit("")
	await _wait(0.5)
	var night: NightMapLogic = gs.night_map
	night.site = "e_t5"
	current_scene._refresh()
	print("[강적]")
	night.site_work.act("fight")
	if night.instant_asking():
		night.site_work.act("fight")
	_check(await _until(func() -> bool: return current_scene != null and current_scene.get("battle") != null), "검문소 대장과 전투")
	var battle: Node = current_scene
	await _wait(0.5)
	battle._ai_finish()
	_check(await _until(func() -> bool: return _find("ResultOk") != null or _find("BloodScene") != null, 25.0), "싸움이 끝남")
	_check(battle.battle.get_result() == BattleOutcome.Result.VICTORY, "이김")
	if _find("BloodScene") == null:
		await _press("ResultOk")
	print("[심장]")
	var find_blood: Callable = func() -> BloodScene:
		for n: Node in root.find_children("*", "", true, false):
			if n is BloodScene:
				return n as BloodScene
		return null
	_check(await _until(func() -> bool: return find_blood.call() != null), "심장 장면이 뜸")
	var blood: BloodScene = find_blood.call()
	if blood == null:
		quit(1)
		return
	blood.close()
	var cards: Array[Node] = blood.find_children("Heart_*", "Button", true, false)
	_check(String(blood.page().kind) == "choose" and not cards.is_empty(), "고르기 (카드 %d)" % cards.size())
	var id: String = String(cards[0].name).trim_prefix("Heart_evolve_")
	(cards[0] as Button).pressed.emit()
	await _frames(3)
	blood.close()
	_check(run.training.is_evolved(id) and run.training.cards_of("lord") == had, "「%s」의 모양이 바뀌고 새 스킬은 안 늘어남" % id)
	await _wait(0.5)
	if _find("ResultOk") != null and (_find("ResultOk") as Control).is_visible_in_tree():
		await _press("ResultOk")
	_check(await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, 12.0), "밤 지도로 돌아옴")
	print("[저장 · 새벽]")
	var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(back.training.is_evolved(id), "저장하고 불러와도 바뀐 채")
	run.end_night_map(gs.night_map)  # 성으로 돌아옴: 이긴 기록이 런으로 넘어감
	_check(run.field_flags.has(Flags.SLAIN + "e_t5") and (run.training.next_skill_pick().is_empty() or not bool(run.training.skill_offer.get("boss", false))), "새벽에 같은 심장을 또 묻지 않음")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
