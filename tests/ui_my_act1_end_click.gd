extends SceneTree
## 타이틀 「내가 끝낸 판」: 엔딩부터 · 13일 아침부터 · 하던 곳부터. 본편 저장은 그대로
## 실행: python tests/run_tests.py ui_my_act1_end_click

const TITLE: String = "res://scenes/ui/title.tscn"

var _failures: int = 0
var gs: Node


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (90초)")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  ok   " if cond else "  FAIL ", label)
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _title() -> void:
	change_scene_to_file(TITLE)
	await _frames(6)


func _press(id: String) -> void:
	(current_scene.find_child(id, true, false) as Button).pressed.emit()
	await _frames(12)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	await process_frame
	gs = root.get_node("GameState")
	gs.start_new_run()
	gs.save_run()
	var main_path: String = gs.save_path
	var before: String = FileAccess.get_md5(main_path)
	for dev: bool in [false, true]:
		TitleScene.dev_lines = dev
		await _title()
		var quit_line: Control = current_scene.find_child("TitleQuit", true, false)
		_check(quit_line.get_global_rect().end.y <= 648.0, "메뉴가 창 안 (개발용 줄 %s, 끝 %d)" % [dev, quit_line.get_global_rect().end.y])
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--snap="):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/title_%s.png" % [a.trim_prefix("--snap="), dev])
	_check(current_scene.find_child("TitleMyContinue", true, false) == null, "처음에는 [하던 곳부터]가 없음")

	print("[13일 아침부터]")
	await _press("TitleMyMorning")
	var run: RunState = gs.run
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and run.in_act2() and run.territory.day == 13 and run.territory.hour == 10, "저장한 그때 그대로 (%d일 %d시)" % [run.territory.day, run.territory.hour])
	_check(int(run.levels.lord) == 10 and run.hunter_list.size() == 5 and run.field_flags.has(Flags.ACT1_BARON + "drank"), "영주 Lv10 · 동료 다섯 · 고른 결말")
	var gold: int = run.territory.gold
	await _title()
	_check(gs.save_path == main_path and FileAccess.get_md5(main_path) == before, "본편 저장은 그대로")

	print("[하던 곳부터]")
	await _press("TitleMyContinue")
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.territory.day == 13 and gs.run.territory.gold == gold, "이어짐")

	print("[엔딩부터]")
	await _title()
	await _press("TitleMyEnding")
	run = gs.run
	_check(current_scene.scene_file_path == gs.ENDING_SCENE and run.current_day() == 12 and not run.in_act2() and current_scene.find_child("EndingCutscene", true, false) != null, "12일 밤의 엔딩이 처음부터 (%d일)" % run.current_day())
	current_scene._choose("jailed")
	current_scene._leave()
	await _frames(2)
	(current_scene.find_child("TurnScene", true, false) as TurnScene).skip()
	await _frames(12)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.in_act2() and gs.run.territory.day == 13, "「변경의 밤」을 지나 13일 아침")
	_check(gs.run.field_flags.has(Flags.ACT1_BARON + "jailed") and not gs.run.field_flags.has(Flags.ACT1_BARON + "drank"), "결말을 새로 고를 수 있음")
	await _title()
	_check(FileAccess.get_md5(main_path) == before, "본편 저장은 끝까지 그대로")
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
