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
	_check(_find(current_scene, "CrusadeBackdrop") != null and current_scene._intro_left > 0.0 and current_scene._logic.time == 0.0, "영지 앞마당 배경 · 횃불 행렬 연출 동안 전투 시계 멈춤")
	current_scene._intro_left = 0.001
	await _frames(3)
	_check(current_scene.scene_file_path == gs.BATTLE_SCENE and gs.hunters_battle and run.territory.blood <= 30, "→ 1웨이브 전투 · 결계 피 −20 (%s)" % current_scene.scene_file_path)
	var logic: BattleLogic = current_scene._logic
	_check(current_scene._auto_button.disabled and not logic.auto_lord and current_scene._auto_button.tooltip_text == NightMapLogic.AUTO_LOCK_HARD, "교단의 진격: [자동] 늘 잠김 (C-163)")
	var enemies: int = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY).size()
	_check(logic.waves.size() == 2 and enemies == 2, "한 화면에서 3웨이브 (남은 2웨이브 대기) · 자경단 2명 (결계)")
	# 이긴 것으로 치고 세 웨이브를 넘김 (사이 숨 고르기 5초, HP 이어짐)
	for wave in 3:
		for u in logic.units:
			if u.team == BattleUnit.Team.ENEMY and u.is_active():
				u.hp = 0
				u.leave_field()
		if wave < 2:
			logic.run_for(5.3)
			await _frames(3)
			_check(logic.wave_index == wave + 1 and int(run.hunters.wave) == wave + 1, "%d웨이브 끝 → 5초 숨 고르기 → 다음 웨이브가 걸어 들어옴 (저장 %d)" % [wave + 1, int(run.hunters.wave)])
		else:
			logic.step()
			await _frames(3)
	_check(current_scene._over and current_scene._prompt_label.text.length() > 0, "3웨이브 승리 → 결과")
	_check(not gs.hunters_battle and run.night_done and run.territory.suspicion == 40, "3웨이브 승리 → 새벽 대기 · 의심 40")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
