extends SceneTree
## 교단의 진격 화면 흐름 (C-050, 기본 창 1152×648): 해 질 녘 「횃불」 창 → 준비 → [성을 지킨다] → 웨이브 전투 → 새벽.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_hunters_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _find(parent: Node, node_name: String) -> Node:
	for child in parent.get_children():
		if child.name == node_name:
			return child
		var found: Node = _find(child, node_name)
		if found != null:
			return found
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var run: RunState = gs.run
	run.prologue = false
	run.recruit("blacksmith")
	run.recruit("cook")
	run.night_index = 4
	run.territory.day = 9
	run.territory.blood = 50
	run.territory.secret.hunters_tonight = true
	print("[해 질 녘: 교단의 진격]")
	change_scene_to_file(gs.DUSK_SCENE)
	await _frames(10)
	var defend: Button = _find(current_scene, "Defend")
	var barrier: CheckBox = _find(current_scene, "Prep_barrier")
	_check(defend != null and _find(current_scene, "HuntAnyway") != null and barrier != null and not barrier.disabled, "「성을 지킨다 / 사냥을 나간다」 + 준비 (피의 결계 가능)")
	_check(_find(current_scene, "Prep_trap") != null and _find(current_scene, "Prep_call_all") != null, "준비: 함정 · 동료 모두 부르기 (C-057)")
	barrier.button_pressed = true
	defend.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == "res://scenes/battle/dark_battle.tscn" and gs.hunters_battle and run.territory.blood <= 30, "→ 새 전투 화면으로 1웨이브 · 결계 피 −20 (%s)" % current_scene.scene_file_path)
	var logic: DarkBattleLogic = current_scene.get("battle")
	var foes: Callable = func() -> Array: return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.on_stage())
	_check(logic.defense_mode and logic.stage.id == "crusade_yard" and logic.no_dawn and logic.kind == "crusade", "성 앞 방어: 영주 집 앞마당 무대 · 새벽빛 없음")
	_check(logic.later_waves.size() == 2 and logic.waves_total() == 3 and (foes.call() as Array).size() == 2, "한 화면에서 3웨이브 (남은 2웨이브 대기) · 자경단 2명 (결계)")
	_check(not bool(current_scene.get("auto")), "교단의 진격: [자동] 없음")
	var show: DarkDefenseView = current_scene.get("defense_view")
	var crowd: int = show.waiting()
	_check(show.title == "첫 번째 물결" and show.since < 2.0 and show.scene.stage_view.fx.sfx.played.get("horn", 0) == 1, "「첫 번째 물결」 큰 글자 + 뿔피리")
	var first: DarkUnit = (foes.call() as Array)[0]
	var x0: float = first.pos.x
	logic.run_for(1.0)
	_check(first.pos.x < x0, "적이 오른쪽에서 영주 집 문 쪽으로 걸어 들어옴 (횃불 행렬)")
	# 이긴 것으로 치고 세 웨이브를 넘김 (사이 숨 고르기 5초, HP 이어짐)
	for wave in 3:
		for u: DarkUnit in foes.call():
			logic.damage(u, 99999, null, {})
		if wave < 2:
			logic.run_for(5.4)
			await _frames(3)
			_check(show.title == ["두 번째 물결", "마지막 물결"][wave] and show.waiting() < crowd, "「%s」 · 기다리는 횃불이 줄어듦 (%d → %d)" % [show.title, crowd, show.waiting()])
			crowd = show.waiting()
			_check(logic.wave_index == wave + 1 and int(run.defense.hunters.wave) == wave + 1 and not (foes.call() as Array).is_empty(), "%d웨이브 끝 → 5초 숨 고르기 → 다음 웨이브가 걸어 들어옴 (저장 %d)" % [wave + 1, int(run.defense.hunters.wave)])
			if wave == 0:  # 웨이브 저장 뒤 이어 하기: 저장된 런은 2웨이브부터
				var saved: RunState = RunState.from_dict(run.plan, run.to_dict())
				var again: DarkBattleLogic = saved.defense.dark_defense(saved.defense.hunters_encounter(), 3)
				_check(FileAccess.file_exists(gs.save_path) and int(saved.defense.hunters.wave) == 1 and again.later_waves.size() == 1 and again.waves_total() == 3 and saved.defense.hunters_encounter().title.contains("2 / 3"), "웨이브를 넘길 때 저장됨 → 이어 하면 2웨이브부터 (남은 1웨이브 대기) [%s · wave %d · later %d · %s]" % [FileAccess.file_exists(gs.save_path), int(saved.defense.hunters.get("wave", -1)), again.later_waves.size(), saved.defense.hunters_encounter().title])
		else:
			logic.run_for(0.2)
			await _frames(4)
			_check(show.won and show.end_t >= 0.0 and _find(current_scene, "ResultTitle") == null, "이긴 뒤 장면이 먼저 (달아나는 횃불 → 창문)")
			show.skip_end()
			await _frames(3)
	var title: Label = _find(current_scene, "ResultTitle") as Label
	var body: Node = _find(current_scene, "ResultLines")  # 줄마다 글 하나 (C-267, NightReport.notes)
	var lines: String = "\n".join(body.get_children().map(func(l: Node) -> String: return (l as Label).text)) if body != null else ""
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and title != null and lines.contains("세 웨이브"), "3웨이브 승리 → 결과 창")
	_check(not gs.hunters_battle and run.night_done and run.territory.suspicion == 40, "3웨이브 승리 → 새벽 대기 · 의심 40")
	var ok: Button = _find(current_scene, "ResultOk") as Button
	if ok != null:
		ok.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE, "[새벽으로] → 영지 (%s)" % current_scene.scene_file_path)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
