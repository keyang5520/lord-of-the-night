extends SceneTree
## 사냥꾼의 밤 화면 흐름 (C-050, 기본 창 1152×648): 해 질 녘 「횃불」 창 → 준비 → [성을 지킨다] → 웨이브 전투 → 새벽.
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
	print("[해 질 녘: 사냥꾼의 밤]")
	change_scene_to_file(gs.DUSK_SCENE)
	await _frames(10)
	var defend: Button = _find(current_scene, "Defend")
	var barrier: CheckBox = _find(current_scene, "Prep_barrier")
	_check(defend != null and _find(current_scene, "HuntAnyway") != null and barrier != null and not barrier.disabled, "「성을 지킨다 / 사냥을 나간다」 + 준비 (피의 결계 가능)")
	barrier.button_pressed = true
	defend.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == gs.BATTLE_SCENE and gs.hunters_battle and run.territory.blood <= 30, "→ 1웨이브 전투 · 결계 피 −20 (%s)" % current_scene.scene_file_path)
	var logic: BattleLogic = current_scene._logic
	_check(logic.no_flee and not logic.can_flee() and logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY).size() == 2, "도망 없음 · 자경단 2명 (결계)")
	# 이긴 것으로 치고 세 웨이브를 넘김
	for wave in 3:
		logic = current_scene._logic
		for u in logic.units:
			if u.team == BattleUnit.Team.ENEMY:
				u.hp = 0
		current_scene._show_run_result(PackedStringArray())
		await _frames(3)
		if wave < 2:
			var next: Button = null
			for b in current_scene._menu.get_children():
				if b is Button and (b as Button).text.contains("웨이브"):
					next = b
			_check(next != null, "%d웨이브 승리 → 다음 웨이브 버튼" % (wave + 1))
			next.pressed.emit()
			await _frames(10)
	_check(not gs.hunters_battle and run.night_done and run.territory.suspicion == 40, "3웨이브 승리 → 새벽 대기 · 의심 40")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
