extends SceneTree
## 새 전투 「어둠 속의 손」 화면 (C-203 단계 1): 테스트 전투 메뉴 → 새 전투 → 클릭으로 낚아채기 · 스킬 조준 (시간 30%) · 일시정지 · 적에 올리기 (머리 위 창 없음, C-311) · 결과 창.
## 기본 창 1152 × 648.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_dark_battle_click.gd

const SELECT_SCENE: String = "res://scenes/ui/title.tscn"
const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (90초)")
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


func _move(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame


func _click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move(pos)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _run() -> void:
	root.size = Vector2i(1152, 648)  # headless 기본 창은 64×64라 그 밖 클릭이 버려짐
	var game_state: Node = root.get_node("GameState")
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = null
	change_scene_to_file(SELECT_SCENE)
	await process_frame
	await process_frame

	print("테스트 전투 메뉴")
	var menu: Node = current_scene
	(menu.find_child("TitleDev", true, false) as Button).pressed.emit()  # 타이틀 → 개발자 테스트 목록 (C-212)
	await process_frame
	await process_frame
	var entry: Button = menu.find_child("DarkBattle_test_party5", true, false)
	_check(entry != null and menu.find_children("DarkBattle_*", "Button", true, false).size() == 1, "테스트 전투는 5인 전투 하나뿐 (시작 전투는 타이틀 「초기 전투」로만)")
	if entry == null:
		quit(1)
		return
	_check(entry.text.contains("5인 전투"), "버튼 글: %s" % entry.text)
	entry.pressed.emit()
	await process_frame
	await process_frame

	print("셋팅 화면: 단계 · 스킬 · 동료 · 스위치")
	var setup: Control = menu.find_child("TestSetup", true, false)
	_check(setup != null, "5인 전투를 누르면 셋팅 화면")
	if setup == null:
		quit(1)
		return
	var inside: bool = true
	for node: Node in setup.find_children("*", "BaseButton", true, false):
		var r: Rect2 = (node as Control).get_global_rect()
		inside = inside and r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= 1152.5 and r.end.y <= 648.5
	_check(inside, "버튼이 모두 기본 창 안")
	_check(setup.find_children("Stage_*", "Button", true, false).size() == 8 and setup.find_children("Pick_*", "Button", true, false).size() == 15, "단계 8 · 스킬 15")
	var center := func(id: String) -> Vector2: return (setup.find_child(id, true, false) as Control).get_global_rect().get_center()
	await _click(center.call("Pick_dh_stroke"))
	_check(DarkTestPlan.skills.size() == 4 and DarkTestPlan.skills[3] == "dh_stroke", "한 획을 누르면 넷째 칸에")
	await _click(center.call("Pick_dh_mist"))
	_check(DarkTestPlan.skills.size() == 4, "칸이 다 차면 안 들어감")
	await _click(center.call("Pick_dh_stroke"))
	_check(DarkTestPlan.skills.size() == 3, "다시 누르면 빠짐")
	await _click(center.call("Branch_bram"))
	_check(DarkTestPlan.branches.bram == "a", "갈래 버튼: 없음 → 가")
	DarkTestPlan.branches.clear()
	await _click(center.call("SetupStart"))
	await process_frame
	await process_frame

	print("새 전투 화면")
	var scene: Node = current_scene
	var logic: DarkBattleLogic = scene.get("_logic") as DarkBattleLogic
	_check(scene.name == "DarkBattle" and logic != null, "새 전투 씬이 열림")
	if logic == null:
		quit(1)
		return
	for unit in logic.stage_units:  # 클릭할 자리가 안 흔들리게 모두 세워 둠
		unit.speed = 0.001
	var stage: Control = scene.find_child("Stage", true, false)
	var vials: Node = scene.find_child("BloodVials", true, false)
	_check(stage != null and stage.size.x > 600.0 and stage.size.y > 300.0, "무대가 화면 가운데 크게 (%s)" % (stage.size if stage != null else Vector2.ZERO))
	var fits: bool = true
	for node_name: String in ["Stage", "BloodVials", "SnatchRing", "Skill1", "Skill4", "Portraits", "PauseButton", "DawnBar", "NoticeLabel"]:
		var rect: Rect2 = (scene.find_child(node_name, true, false) as Control).get_global_rect()
		fits = fits and rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= 1152.5 and rect.end.y <= 648.5
	_check(fits, "기본 창 1152 × 648 안에 다 들어옴")
	_check(vials != null and vials.get_child_count() == 10, "아래 줄: 피 병 10칸")
	_check(scene.find_child("SnatchRing", true, false) != null, "낚아채기 재사용 고리")
	_check(scene.find_child("Skill1", true, false) != null and scene.find_child("Skill4", true, false) != null and (scene.find_child("Skill4", true, false) as Button).disabled, "스킬 칸 4 (넷째는 빈 칸)")
	_check((scene.find_child("Skill1", true, false) as Button).text.contains("박쥐 장막") and (scene.find_child("Skill2", true, false) as Button).text.contains("속삭임")
			and (scene.find_child("Skill3", true, false) as Button).text.contains("피의 가호"), "1 박쥐 장막 · 2 속삭임 · 3 피의 가호")
	_check(scene.find_child("Portraits", true, false).get_child_count() == 4, "동료 초상 4")
	_check(scene.find_child("DawnBar", true, false) != null and (scene.find_child("DawnLabel", true, false) as Label).text.contains("새벽까지"), "위: 새벽 띠 (남은 시간)")
	_check(logic.carried_blood == 4, "지닌 피 4로 시작")

	_check(logic.lord_walks and stage.call("_lord_visible", logic), "영주가 처음부터 무대에 보임")

	print("Esc 메뉴")
	await _key(KEY_ESCAPE)
	_check(PauseMenu.is_open() and paused, "Esc → 일시정지 메뉴")
	await _key(KEY_ESCAPE)
	await process_frame
	_check(not PauseMenu.is_open() and not paused, "Esc 다시 → 전투로")

	print("적에 올리기")
	var foes: Array = _foes(logic)
	var lit_foe: DarkUnit = foes[0]
	_check(logic.is_lit(lit_foe.pos), "처음엔 적이 모닥불 불빛 안")
	await _move(scene.call("stage_to_screen", lit_foe.pos))
	await process_frame
	var hint: Label = scene.find_child("HintLabel", true, false)
	_check(hint.text == "" and String(scene.call("_hint_text")) == "", "적에 올리면 안내 줄이 비어 있음 「%s」 (C-311)" % hint.text)
	var seers: int = logic.witnesses_for(lit_foe).size()
	var warning: String = String(scene.call("lit_warning", lit_foe))
	_check(warning.contains("불빛 안!") and warning.contains("%d명이 봐요" % seers) and warning.contains("의심 +"), "불빛 안 적의 붉은 상자 「%s」 (C-306)" % warning)
	for foe: DarkUnit in logic.stage_units:
		if not foe.is_ally() and foe.on_stage() and not logic.unit_lit(foe):
			_check(String(scene.call("lit_warning", foe)) == "", "어둠 속 적은 말풍선 없음 (C-311)")
			break
	_check(seers > 0 and not logic.witnesses_for(lit_foe).has(lit_foe), "볼 사람은 그대로 셈 (%d명)" % seers)
	stage.set("_pointed", lit_foe)
	_check(lit_foe.hp == lit_foe.data.max_hp and not bool(stage.call("_hp_shown", lit_foe)), "안 다친 적에 올려도 HP 바가 안 나타남")
	_check(bool(stage.call("_name_shown", lit_foe)), "올린 적의 발밑 이름은 그대로")
	lit_foe.hp -= 1
	_check(bool(stage.call("_hp_shown", lit_foe)), "다친 적은 HP 바가 보임")
	lit_foe.hp += 1
	var pal: DarkUnit = null
	for unit: DarkUnit in logic.stage_units:
		if unit.is_ally() and unit.on_stage() and unit.hp == unit.data.max_hp:
			pal = unit
	if pal != null:
		stage.set("_pointed", pal)
		_check(bool(stage.call("_hp_shown", pal)), "안 다친 동료에 올리면 HP 바가 보임")
	stage.set("_pointed", lit_foe)
	_check(logic.eye.distance_to(lit_foe.pos) < 3.0, "붉은 눈이 커서를 따라감")

	print("1번 키: 박쥐 장막 (대상 없음 = 바로)")
	await _key(KEY_1)
	_check(not logic.is_lit(lit_foe.pos) and logic.carried_blood == 2, "불이 꺼짐 · 지닌 피 4 → 2")
	await process_frame
	_check(logic.can_grab_unseen(lit_foe), "이제 같은 적이 어둠 속 (안 드러나고 낚아챌 수 있음)")

	print("클릭: 낚아채기")
	var hp: int = lit_foe.hp
	await _click(scene.call("stage_to_screen", lit_foe.pos))
	_check(lit_foe.hp < hp and logic.snatches == 1, "어둠 속 적을 클릭 → 피해 %d" % (hp - lit_foe.hp))
	_check(logic.snatch_cd > 1.0 and logic.carried_blood == 3, "재사용 1.5초가 돎 · 지닌 피 +1 (3)")
	hp = lit_foe.hp
	await _click(scene.call("stage_to_screen", lit_foe.pos))
	_check(lit_foe.hp == hp and logic.snatches == 1, "재사용 중엔 다시 눌러도 안 나감")
	logic.snatch_cd = 0.0
	await _click(scene.call("stage_to_screen", Vector2(60, 460)))
	_check(logic.snatches == 1, "빈 곳을 누르면 아무 일 없음")

	print("2번 키: 속삭임 조준 (시간 30%)")
	_check(is_equal_approx(float(scene.call("time_scale")), 1.0), "보통 때 시간 100%")
	await _key(KEY_2)
	_check(scene.get("_aim") != null and (scene.get("_aim") as SkillData).id == "dh_whisper", "대상을 찍는 스킬은 조준 상태로")
	_check(is_equal_approx(float(scene.call("time_scale")), 0.3), "조준 중엔 시간이 30%로")
	_check(logic.carried_blood == 3, "조준만으로는 지닌 피를 안 씀")
	await _key(KEY_ESCAPE)
	_check(scene.get("_aim") == null and is_equal_approx(float(scene.call("time_scale")), 1.0), "Esc로 취소")
	await _key(KEY_2)
	var lure: DarkUnit = foes[1]
	await _click(scene.call("stage_to_screen", lure.pos))
	_check(lure.lured > 0.0 and scene.get("_aim") == null and logic.carried_blood == 0, "적을 클릭 → 속삭임 (지닌 피 3 → 0) · 조준이 풀림")
	_check(logic.snatches == 1, "조준 중의 클릭은 낚아채기가 아님")
	await _key(KEY_2)
	_check(scene.get("_aim") == null, "지닌 피가 모자라면 조준에 안 들어감")

	print("Space: 일시정지")
	await _key(KEY_SPACE)
	var pause_label: Label = scene.find_child("PauseLabel", true, false)
	_check(bool(scene.get("_paused")) and pause_label.visible and is_equal_approx(float(scene.call("time_scale")), 0.0), "Space → 일시정지")
	var t: float = logic.time
	for i in 10:
		await process_frame
	_check(is_equal_approx(logic.time, t), "멈춘 동안 전투 시간이 안 흐름")
	logic.snatch_cd = 0.0
	hp = lit_foe.hp
	await _click(scene.call("stage_to_screen", lit_foe.pos))
	_check(lit_foe.hp == hp, "멈춘 동안은 볼 수만 있음 (낚아채기 안 나감)")
	await _key(KEY_SPACE)
	_check(not bool(scene.get("_paused")) and not pause_label.visible, "Space → 다시 흐름")
	await create_timer(0.5).timeout
	_check(logic.time > t, "전투 시간이 다시 흐름 (%.1f → %.1f초)" % [t, logic.time])

	print("Enter (battle_attack): 커서 아래 적 낚아채기")
	logic.snatch_cd = 0.0
	var before: int = logic.snatches
	await _move(scene.call("stage_to_screen", lit_foe.pos))
	await _key(KEY_ENTER)
	_check(logic.snatches == before + 1 or not lit_foe.on_stage(), "Enter로도 낚아챔")

	print("한 획 (C-203 3-1): 스킬 칸 → 끌어 긋기 → 미리보기 → 놓으면 그음 · 본모습 (6)")
	var stroke: SkillData = load("res://data/skills/dh_stroke.tres")
	logic.lord_skills.append(stroke)
	logic.skill_cd[stroke.id] = 0.0
	logic.carried_blood = 6
	logic.dazzle = 0.0
	var cut_a: DarkUnit = _foes(logic)[0]
	var cut_b: DarkUnit = _foes(logic)[1] if _foes(logic).size() > 1 else cut_a
	for unit: DarkUnit in [cut_a, cut_b]:
		unit.speed = 0.001
		unit.fleeing = false
	cut_a.pos = Vector2(150, 180)
	cut_b.pos = Vector2(260, 190)
	var hp_a: int = cut_a.hp
	scene.call("_press_skill", logic.lord_skills.size() - 1)
	_check(scene.get("_aim") == stroke, "한 획 칸을 누르면 조준 (끌어 긋기 대기)")
	var from: Vector2 = scene.call("stage_to_screen", Vector2(100, 185))
	var to: Vector2 = scene.call("stage_to_screen", Vector2(320, 185))
	await _move(from)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	down.global_position = from
	root.push_input(down)
	await process_frame
	await _move(to)
	_check(bool(scene.get("_line_on")) and is_equal_approx(float(scene.call("time_scale")), logic.dark.stroke_time_scale), "누른 채 끌면 긋는 중 · 시간 15%")
	_check(String(scene.call("_hint_text")).contains("벨 적 2명"), "미리보기: %s" % String(scene.call("_hint_text")))
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	up.global_position = to
	root.push_input(up)
	await process_frame
	_check(cut_a.hp < hp_a and scene.get("_aim") == null and not bool(scene.get("_line_on")) and float(logic.skill_cd[stroke.id]) > 0.0, "놓으면 그음: 선 위의 어둠 속 적이 베임 (%d → %d)" % [hp_a, cut_a.hp])
	var form_button: Button = scene.find_child("TrueFormButton", true, false)
	_check(form_button != null and form_button.is_visible_in_tree() and form_button.text.begins_with("갈증"), "갈증 게이지 버튼 「%s」" % (form_button.text if form_button != null else "없음"))
	var form_key := InputEventAction.new()
	form_key.action = "battle_true_form"
	form_key.pressed = true
	Input.parse_input_event(form_key)
	await process_frame
	await process_frame
	_check(logic.true_form_left <= 0.0, "게이지가 안 찼으면 6번 키로 본모습이 안 됨")
	logic.thirst_gauge = logic.thirst_max()
	Input.parse_input_event(form_key)
	await process_frame
	await process_frame
	_check(logic.true_form_left > 0.0, "게이지가 가득이면 6번 키 → 본모습 (%.1f초)" % logic.true_form_left)

	print("결과 창")
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.carried_blood = 6
	for unit in logic.stage_units:
		unit.speed = 70.0
	logic.run_to_end()
	_check(logic.is_over(), "AI 「조심스러운 손」으로 끝까지 (%s · %s)" % [logic.result_title(), logic.time_text()])
	await process_frame
	await process_frame
	var title: Label = scene.find_child("ResultTitle", true, false)
	_check(title != null and title.text == logic.result_title(), "결과 창 제목 「%s」" % (title.text if title != null else "없음"))
	_check(bool(scene.get("_over")) and is_equal_approx(float(scene.call("time_scale")), 0.0), "화면도 끝난 상태")
	_check((scene.find_child("ResultNext", true, false) != null) == (logic.get_result() == BattleOutcome.Result.VICTORY), "이겼을 때만 「다음 단계」")
	_check(scene.find_child("ResultSetup", true, false) != null, "결과 창에서도 스킬 셋팅")
	var ok: Button = scene.find_child("ResultOk", true, false)
	_check(ok != null and scene.find_child("ResultRetry", true, false) != null, "확인 · 다시 사냥 버튼")
	if ok != null:
		ok.pressed.emit()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.find_child("TitleDev", true, false) != null, "확인 → 타이틀로 (C-212)")

	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
