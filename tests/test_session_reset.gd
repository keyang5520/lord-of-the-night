extends SceneTree
## 한 판에만 사는 값 (GameState._reset_session)이 새 게임 · 불러오기 · 끝내기 뒤에 안 남는가.
## 방어전 도중 타이틀로 나가 새 게임을 하면 밤 전투가 앞 판의 방어전으로 열려 멈추던 버그 (4차 심사)

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	_failures += int(not ok)


func _dirty(gs: Node) -> void:
	gs.hunters_battle = true
	gs.field_region_chosen = true
	gs.prep_from_territory = true
	gs.field_encounter = EncounterData.new()
	gs.selected_encounter = EncounterData.new()


func _clean(gs: Node) -> bool:
	return not gs.hunters_battle and not gs.field_region_chosen and not gs.prep_from_territory and gs.field_encounter == null and gs.selected_encounter == null and gs.night_map == null and gs.dungeon == null


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	_dirty(gs)
	gs.end_run()
	_check(gs.run == null and _clean(gs), "끝내기 (타이틀로) 뒤에 남은 것 없음")
	_dirty(gs)
	gs.start_new_run()
	_check(_clean(gs), "새 게임 뒤에 남은 것 없음")
	_dirty(gs)
	_check(gs.load_run() and _clean(gs), "불러오기 뒤에 남은 것 없음")
	# 그 길 그대로: 방어전 도중 나와 새 게임 → 밤 전투 화면
	_dirty(gs)
	gs.start_new_run()
	var run: RunState = gs.run
	run.opening.skip()
	run.prologue = false
	gs.field_encounter = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	change_scene_to_file(gs.BATTLE_SCENE)
	for i in 10:
		await process_frame
	_check(current_scene != null and current_scene.battle != null and not current_scene.battle.stage_units.is_empty(), "새 판의 밤 전투가 열림")
	print("
결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
