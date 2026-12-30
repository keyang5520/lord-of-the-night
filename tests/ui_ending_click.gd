extends SceneTree
## 1막 끝 화면의 진 판 (C-119, 기본 창 1152×648. 이긴 판은 ui_ending_scene_click): 들킨 영주 (저장을 안 지우고 앞선 새벽으로 되돌아감).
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
	var title: Label = current_scene.find_child("EndingTitle", true, false)
	var next: Button = current_scene.find_child("EndingNext", true, false)
	_check(title.text == "들킨 영주" and gs.has_save(), "진 판: 제목 「들킨 영주」 · 저장은 그대로")
	_check(not (current_scene.find_child("EndingDawns", true, false) as Control).visible, "되돌아가기 버튼은 마지막 장에서만")
	var steps: int = 0
	while next.text == "▶" and steps < 20:
		next.pressed.emit()
		await _frames(2)
		steps += 1
	var box: Control = current_scene.find_child("EndingDawns", true, false)
	var text: Label = current_scene.find_child("EndingText", true, false)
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
