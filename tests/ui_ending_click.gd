extends SceneTree
## 1막 끝 화면 (C-119, 기본 창 1152×648): 결전 승리 엔딩 (글 넘기기 → 메뉴, 저장은 그대로) · 들킨 영주 (저장을 안 지우고 앞선 새벽으로 되돌아감).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_ending_click.gd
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


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	print("[결전 승리 엔딩]")
	gs.start_new_run()
	gs.run.prologue = false
	gs.run.night_index = 11
	gs.run.act_over = "won:east"
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	var title: Label = current_scene.find_child("EndingTitle", true, false)
	var text: Label = current_scene.find_child("EndingText", true, false)
	var next: Button = current_scene.find_child("EndingNext", true, false)
	_check(title != null and text != null and next != null and text.text.contains("성문 등") and next.text == "▶", "엔딩 화면: 제목 · 글 (되찾은 등) · [▶]")
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(text.get_global_rect()) and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(next.get_global_rect()), "글 · 버튼이 화면 안")
	var seen: String = text.text
	var steps: int = 0
	while next.text == "▶" and steps < 20:
		next.pressed.emit()
		await _frames(2)
		seen += "\n" + text.text
		steps += 1
	_check(seen.contains("나라를 지으시죠") and seen.contains("카시안") and next.text == "메뉴로", "끝까지 넘기면 「나라를 지으시죠」 · [메뉴로] (%d장)" % (steps + 1))
	_check(gs.has_save(), "이긴 판의 저장은 그대로")
	next.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == "res://scenes/ui/title.tscn", "[메뉴로] → 메뉴")
	print("[케일 남작령 결전 승리 엔딩 (C-132)]")
	gs.start_new_run()
	gs.run.prologue = false
	gs.run.act_over = "won:east"
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	text = current_scene.find_child("EndingText", true, false)
	next = current_scene.find_child("EndingNext", true, false)
	next.pressed.emit()  # 되찾은 등 다음 장
	await _frames(2)
	_check(text.text.contains("베르톨트 케일") and text.text.contains("카시안이 질렀다"), "① 남작이 인장 반지를 내려놓음 · 「불은 카시안이 질렀다!」")
	var talk: String = ""
	for i in 2:  # 7년을 쫓은 사람과의 대화 → 고르기
		next.pressed.emit()
		await _frames(2)
		talk += text.text
	_check(talk.contains("나도 흔들었소") and talk.contains("안에서 열렸으니까"), "고르기 앞의 대화")
	var jail: Button = current_scene.find_child("EndingChoice_jailed", true, false)
	_check(jail != null and jail.is_visible_in_tree() and not next.visible and current_scene.find_child("EndingChoice_drank", true, false).is_visible_in_tree(),
		"② 고르기: [피를 마신다] · [감옥에 가둔다] ([▶] 숨김)")
	jail.pressed.emit()
	await _frames(2)
	_check(text.text.contains("지하 감옥") and next.visible and not jail.is_visible_in_tree() and gs.run.field_flags.has("act1_baron:jailed"), "감옥 → 뒷글 · 「act1_baron:jailed」 남김")
	seen = text.text
	steps = 0
	while next.text == "▶" and steps < 20:
		next.pressed.emit()
		await _frames(2)
		seen += "\n" + text.text
		steps += 1
	_check(seen.contains("잿불령") and steps == 6 and seen.contains("정화령 2차") and seen.contains("너무 평범하군") and seen.contains("숨을 시간은 끝났습니다") and next.text == "메뉴로",
		"깃발 · 명령서 · 카시안 · 「숨을 시간은 끝났습니다」 → [메뉴로]")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	_check(saved.get("field_flags", {}).has("act1_baron:jailed"), "남작 처리는 저장에 남음 (2막에 흔적)")
	print("[들킨 영주]")
	gs.start_new_run()
	gs.run.prologue = false
	for day: int in [7, 8, 8, 9]:  # 새벽 저장 (같은 날을 두 번 저장해도 하루 앞 새벽은 그대로)
		gs.run.territory.day = day
		gs.run.night_index = day - 2
		gs.run.night_done = true
		gs.run.territory.gold = day * 100
		gs.save_dawn()
	_check(gs.rewind_dawns().map(func(d: Dictionary) -> int: return d.day) == [8, 9], "되돌아갈 새벽 = 8일 · 9일")
	gs.run.act_over = "exposed"
	gs.save_dawn()
	_check(gs.rewind_dawns().size() == 2, "진 직후의 저장은 새벽 사본을 안 덮음")
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	title = current_scene.find_child("EndingTitle", true, false)
	next = current_scene.find_child("EndingNext", true, false)
	_check(title.text == "들킨 영주" and gs.has_save(), "진 판: 제목 「들킨 영주」 · 저장은 그대로")
	_check(not (current_scene.find_child("EndingDawns", true, false) as Control).visible, "되돌아가기 버튼은 마지막 장에서만")
	steps = 0
	while next.text == "▶" and steps < 20:
		next.pressed.emit()
		await _frames(2)
		steps += 1
	var box: Control = current_scene.find_child("EndingDawns", true, false)
	text = current_scene.find_child("EndingText", true, false)
	_check(text.text == EndingText.REWIND and box.visible and box.get_child_count() == 2 and next.text == "메뉴로", "마지막 장: 세바스의 한마디 · [앞선 새벽으로] [마지막 새벽으로] [메뉴로]")
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(next.get_global_rect()) and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(text.get_global_rect()), "버튼이 화면 안")
	next.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == "res://scenes/ui/title.tscn" and gs.run == null and gs.continue_info().contains("무너진 밤"), "메뉴로 → 타이틀 「%s」" % gs.continue_info())
	_check(gs.load_run() and gs.run_scene() == gs.ENDING_SCENE, "이어하기 → 다시 엔딩 (새벽 고르기)")
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	(current_scene.find_child("EndingDawn_8", true, false) as Button).pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.act_over == "" and gs.run.territory.day == 8 and gs.run.territory.gold == 800, "[앞선 새벽으로] → 8일 새벽 영지 (%s · %d일 · 금화 %d)" % [current_scene.scene_file_path, gs.run.territory.day, gs.run.territory.gold])
	gs.end_run()
	_check(gs.load_run() and gs.run.territory.day == 8 and gs.run.act_over == "", "되돌아간 뒤 끄고 이어하기 → 8일 새벽부터")
	_check(gs.rewind_dawns().map(func(d: Dictionary) -> int: return d.day) == [8], "앞날의 새벽 사본은 지워짐")
	print("[새벽 사본이 없는 옛 저장]")
	gs.delete_dawn()
	gs.run.act_over = "conquered:east"
	gs.save_run()
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	next = current_scene.find_child("EndingNext", true, false)
	for i in 20:
		if next.text != "▶":
			break
		next.pressed.emit()
	_check(next.text == "메뉴로" and current_scene.find_child("EndingDawns", true, false).get_child_count() == 0 and gs.has_save(), "버튼 없이 [메뉴로], 저장은 그대로")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
