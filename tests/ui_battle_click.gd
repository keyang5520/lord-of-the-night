extends SceneTree
## 반자동 전투 화면 (C-045, battle.md 0장): 영주 차례 메뉴 → 집중 공격(적 칸 오른쪽 클릭) → 턴 종료(Space) →
## 동료 자동 → [자동] 버튼(A)으로 끝까지 → 결과에 「이긴 이유」. 보스 전투는 [자동]이 꺼진 채 시작.
## 실행: Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/ui_battle_click.gd

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _right_click(view: Control) -> void:
	var pos: Vector2 = view.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _wait_until(cond: Callable, seconds: float) -> bool:
	var waited: float = 0.0
	while not cond.call() and waited < seconds:
		await create_timer(0.1).timeout
		waited += 0.1
	return cond.call()


func _open(encounter_path: String) -> Node:
	var game_state: Node = root.get_node("GameState")
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = load(encounter_path)
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	return current_scene


func _run() -> void:
	var game_state: Node = root.get_node("GameState")
	game_state.battle_auto = false
	game_state.battle_speed = 4

	print("[영주 차례 · 집중 공격 · 턴 종료]")
	var scene: Node = await _open("res://data/encounters/stage1_02.tres")
	var logic: BattleLogic = scene._logic
	_check(scene._phase == scene.Phase.LORD and scene._actor == logic.get_lord(), "아군 턴은 영주 차례부터 (플레이어 조종)")
	var enemy_view: SlotView = null
	for view: SlotView in scene._slot_views:
		if view.team == BattleUnit.Team.ENEMY and view.unit != null:
			enemy_view = view
			break
	await _right_click(enemy_view)
	_check(logic.focus_target == enemy_view.unit, "적 칸 오른쪽 클릭 → 집중 공격 표시")
	await _key(KEY_SPACE)
	_check(scene._phase == scene.Phase.COMPANIONS, "Space = 턴 종료 → 동료 자동 행동")
	var reached: bool = await _wait_until(func() -> bool: return scene._phase == scene.Phase.LORD or scene._phase == scene.Phase.OVER, 20.0)
	_check(reached and logic.round_number >= 2 or logic.is_over(), "동료 → 적 턴 → 다음 영주 차례 (%d라운드)" % logic.round_number)

	print("[자동 버튼]")
	await _key(KEY_A)
	_check(game_state.battle_auto, "A = [자동] 켬")
	var over: bool = await _wait_until(func() -> bool: return scene._phase == scene.Phase.OVER, 60.0)
	_check(over and logic.get_result() == BattleLogic.Result.VICTORY, "[자동]으로 끝까지 → 승리")
	_check(scene._prompt_label.text.contains("이긴 이유"), "결과에 「이긴 이유」 (%s)" % scene._prompt_label.text.get_slice("\n", 0))

	print("[보스 전투는 자동이 꺼진 채]")
	scene = await _open("res://data/encounters/stage1_10.tres")
	_check(not game_state.battle_auto and scene._phase == scene.Phase.LORD, "보스전: [자동] 꺼진 채 시작")
	game_state.battle_auto = false
	game_state.battle_speed = 1

	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
