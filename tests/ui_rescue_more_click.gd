extends "res://tests/ui_rescue_click.gd"
## 동료 구출 시험판 화면 (C-259) 하겐 · 카스 · 세라 · 엘린: 시작 화면 → 대사 → 풀려남 → 약속 → 되찾은 스킬 → 결과.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_rescue_more_click.gd (화면 찍기는 -- shot=폴더)

const MORE: Array[Array] = [["TitleRescueBram", "bram", "dh_stroke"], ["TitleRescueKas", "kas", "dh_veil"], ["TitleRescueSera", "sera", "dh_mist"], ["TitleRescueElin", "elin", "dh_tether"]]


func _run() -> void:
	root.size = Vector2i(1152, 648)
	change_scene_to_file(TITLE)
	await _frames(6)
	await _snap("title")
	for one: Array in MORE:
		await _one(one[0], one[1], one[2])
	print("")
	print("실패 %d" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _one(item: String, who: String, skill: String) -> void:
	print("[%s]" % who)
	await _click((root.find_child(item, true, false) as Button).get_global_rect().get_center())
	await _frames(8)
	var scene: Control = current_scene
	var rescue: Control = scene.rescue
	_check(rescue != null and rescue.waiting(), "대사로 시작")
	await _key(KEY_SPACE)
	await _snap(who + "_1_talk")
	await _key(KEY_ESCAPE)
	await _frames(20)
	while rescue.runner.held.is_empty() and rescue.runner.freed.is_empty() and scene.battle.time < 1.0:  # 엘린의 빛
		scene.battle.step()
	if rescue._talking():
		await _snap(who + "_1b_glow")
		await _key(KEY_ESCAPE)
	await _play(scene, 40)
	await _snap(who + "_2_fight")
	for i in 600:
		if rescue._talking():
			break
		if scene.battle.time > 12.0:
			_kill(scene)
		scene.battle.step()
	await _frames(40)
	_check(rescue._talking() and rescue.runner.freed.size() == 1, "풀려나 말함")
	rescue._shown = 999.0
	await _snap(who + "_3_freed")
	for i in 8:  # 말 사이에 쉼이 있는 동료 (카스)는 한 번 더
		if rescue._oath != null:
			break
		if rescue._talking():
			await _key(KEY_ESCAPE)
		await _play(scene, 10)
	_check(rescue._oath != null, "서약 장면")
	rescue._oath.close()
	await _frames(3)
	for i in 60:
		if rescue.runner.learning != "":
			break
		if rescue._talking():
			await _frames(30)
			await _snap(who + "_4_after")
			await _key(KEY_ESCAPE)
		await _play(scene, 3)
	_check(rescue.runner.learning == skill and rescue.waiting(), "배우는 동안 멈춤")
	_check(rescue._line.text.begins_with("%d번" % scene.battle.lord_skills.size()) and (skill == "dh_stroke" or not rescue.lesson_targets().is_empty()), "안내와 금색 고리")
	await _frames(20)
	var line_rect: Rect2 = rescue._line.get_global_rect()  # C-325: 안내 글은 맨 위, 양옆 칸 사이
	_check(rescue._line.visible and line_rect.end.y < scene._orders.get_global_rect().position.y and not line_rect.intersects(scene.foe_line.get_global_rect()) and not line_rect.intersects(scene.witness.get_global_rect()), "안내 글이 명령 칸 위 · 이름 칸과 목격자 칸을 안 가림 (%s)" % line_rect)
	await _snap(who + "_5_learn")
	await _key(KEY_0 + scene.battle.lord_skills.size())
	if skill == "dh_stroke":
		var line: PackedVector2Array = scene.guide_line()
		_check(scene.aim != null and line.size() == 2, "금색 선이 보임")
		await _move(_screen(scene, line[0]))
		await _button(_screen(scene, line[0]), true)
		await _move(_screen(scene, line[1]), true)
		await _snap(who + "_5b_line")
		await _button(_screen(scene, line[1]), false)
	elif skill == "dh_tether":  # 내던지기: 적을 누른 채 뒤로 당겼다 놓음
		var foe: DarkUnit = rescue.lesson_targets()[0]
		var seat: Vector2 = scene.stage_view.seat(foe)  # 보이는 자리
		await _move(_screen(scene, seat) - Vector2(0, 14))
		await _button(_screen(scene, seat) - Vector2(0, 14), true)
		await _move(_screen(scene, seat - Vector2(110, 0)) - Vector2(0, 14), true)
		await _snap(who + "_5b_pull")
		await _button(_screen(scene, seat - Vector2(110, 0)) - Vector2(0, 14), false)
	elif skill != "dh_veil":
		_check(scene.aim != null, "번호로 조준")
		await _click(_screen(scene, rescue.lesson_targets()[0].pos) - Vector2(0, 14))
	await _frames(3)
	_check(rescue.runner.learning == "" and not rescue.waiting(), "쓰면 시간이 다시 흐름")
	await _play(scene, 12)
	await _snap(who + "_6_used")
	for i in 600:
		if rescue._talking() or scene.over:
			break
		_kill(scene)
		scene.battle.step()
	await _frames(3)
	await _key(KEY_ESCAPE)
	await _frames(30)
	_check(scene.over and scene.battle.get_result() == BattleOutcome.Result.VICTORY, "결과 창")
	await _click((root.find_child("ResultOk", true, false) as Button).get_global_rect().get_center())
	await _frames(6)
	_check(current_scene.scene_file_path == TITLE, "확인 → 시작 화면")
