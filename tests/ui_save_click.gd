extends SceneTree
## 저장 · 불러오기가 끝까지 이어지는지 (C-224, 기본 창 1152×648):
## 브람을 구한 뒤 불러오기 · 귀환 보상 화면에서 끄기 · 결전을 이긴 직후 끄기 · 1막 완료 뒤 이어하기 · 깨진 저장 파일.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_save_click.gd
## 주의: user:// 의 저장 파일을 새로 만들었다가 지운다.

const TITLE: String = "res://scenes/ui/title.tscn"

var _failures: int = 0
var gs: Node


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (90초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _find(node_name: String) -> Node:
	return current_scene.find_child(node_name, true, false)


## 게임을 껐다 켜서 「이어하기」를 누른 것과 같음
func _restart() -> void:
	gs.end_run()
	change_scene_to_file(TITLE)
	await _frames(6)
	var resume: Button = _find("TitleContinue")
	_check(not resume.disabled, "이어하기를 누를 수 있음: %s" % resume.text)
	if not resume.disabled:
		resume.pressed.emit()
	await _frames(12)


## 6일 낮 테스트 영지에서 밤 지도로
func _to_night() -> void:
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.leave_by_gate()
	gs.depart_to_field(String(gs.run.departure_region(gs.run.current_day()).get("id", "")))
	await _frames(12)


func _clean() -> void:
	gs.delete_save()
	gs.delete_dawn()
	gs.clear_suspend()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	_clean()
	_test_flags()
	await _test_reward()
	await _test_ending()
	_test_broken_files()
	_clean()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _test_flags() -> void:
	print("[브람을 구한 뒤 불러오기: 밤 지도 진행이 남음]")
	var intros: Array[String] = (load(RunState.FRONTIER_MAP) as NightMapData).intro_ids()
	_check(intros.has("bram_rescue"), "서장 지도의 연출 id: %s" % [intros])
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var flags: Dictionary = gs.run.field_flags
	for key: String in ["seen:bram_rescue", "seen:e_t1", "slain:e_t5", "clue:east:1", "base_open:e_t7", "held:e_t2"]:
		flags[key] = true
	var before: Array = flags.keys()
	gs.run.deploy_site = "e_t7"
	gs.save_run()
	gs.load_run()
	_check(before.all(func(key: String) -> bool: return gs.run.field_flags.has(key)) and gs.run.deploy_site == "e_t7", "깃발 %d개 · 출전 위치가 그대로 (%d개)" % [before.size(), gs.run.field_flags.size()])
	gs.run.field_flags["seen:village:wolf_village"] = true  # 자리가 아닌 깃발이 섞여도 안 지움
	gs.save_run()
	gs.load_run()
	_check(gs.run.field_flags.has("seen:village:wolf_village") and before.all(func(key: String) -> bool: return gs.run.field_flags.has(key)), "마을 첫 방문 깃발이 있어도 진행 그대로")
	gs.run.field_flags = {"seen:castle": true, "seen:bandit_camp": true}
	gs.save_run()
	gs.load_run()
	_check(gs.run.field_flags.is_empty(), "정말 옛 지도의 저장은 전처럼 비움")


func _test_reward() -> void:
	print("[귀환 보상 화면에서 끄기]")
	await _to_night()
	var night: NightMapLogic = gs.night_map
	_check(night != null, "밤 지도")
	gs.save_suspend()
	await _restart()
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and FileAccess.file_exists(gs.suspend_path), "밤 이어하기 → 그 자리 · 바로 다시 꺼도 남게 중단 저장")
	night = gs.night_map
	night.flags["slain:e_t5"] = true
	night.loot["gold"] = 123
	night.wins = 3
	var gold: int = gs.run.territory.gold
	night.go_home()
	current_scene._after_action()
	await create_timer(1.3).timeout
	await _frames(10)
	_check(current_scene.scene_file_path == gs.REWARD_SCENE and gs.run.spoils.picks_left > 0, "귀환 → 보상 화면 (남은 고르기 %d)" % gs.run.spoils.picks_left)
	var got: int = gs.run.territory.gold
	var offer: PackedStringArray = gs.run.spoils.edict_offer.duplicate()
	var picks: int = gs.run.spoils.picks_left
	_check(got > gold, "금화 %d → %d" % [gold, got])
	await _restart()
	_check(current_scene.scene_file_path == gs.REWARD_SCENE and gs.run.territory.gold == got and gs.run.field_flags.has("slain:e_t5"), "껐다 켜도 보상 화면 · 금화 %d · 잡은 적 그대로" % gs.run.territory.gold)
	_check(gs.run.spoils.edict_offer == offer and gs.run.spoils.picks_left == picks, "같은 전리품 3장 · 고르기 %d번 그대로" % gs.run.spoils.picks_left)
	(_find("Skip") as Button).pressed.emit()
	await _frames(3)
	var left: int = gs.run.spoils.picks_left
	await _restart()
	_check(gs.run.spoils.picks_left == left and left < picks, "하나 고른 뒤 끄면 그다음부터 (남은 고르기 %d)" % gs.run.spoils.picks_left)
	current_scene._go_territory()
	await _frames(10)
	await _restart()
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and not gs.run.reward_pending, "영지로 간 뒤에는 영지부터")


func _test_ending() -> void:
	print("[결전을 이긴 직후 끄기 · 1막 완료]")
	await _to_night()
	var night: NightMapLogic = gs.night_map
	night.finale_result = "won"
	night.finale_realm = "east"
	night.returned = true
	current_scene._after_action()
	await create_timer(1.3).timeout
	await _frames(10)
	_check(current_scene.scene_file_path == gs.ENDING_SCENE and gs.run.act_over == "won:east", "결전 승리 → 엔딩")
	await _restart()
	_check(current_scene.scene_file_path == gs.ENDING_SCENE and (_find("EndingText") as Label).text.contains("베르톨트 케일"), "남작 처리를 고르기 전에 꺼도 엔딩부터")
	(_find("EndingNext") as Button).pressed.emit()
	(_find("EndingChoice_jailed") as Button).pressed.emit()
	await _frames(2)
	await _restart()
	(_find("EndingNext") as Button).pressed.emit()
	await _frames(2)
	_check((_find("EndingText") as Label).text.contains("지하 감옥") and not (_find("EndingChoices") as Control).visible, "고른 뒤에 끄면 다시 묻지 않음")
	var next: Button = _find("EndingNext")
	for i in 20:
		if next.text != "▶":
			break
		next.pressed.emit()
	next.pressed.emit()
	await _frames(8)
	_check(current_scene.scene_file_path == TITLE and (_find("TitleContinue") as Button).text.contains("1막 완료"), "타이틀: %s" % (_find("TitleContinue") as Button).text)
	await _restart()
	_check((_find("EndingTitle") as Label).text == "1막 완료" and (_find("EndingText") as Label).text.contains("지하 감옥"), "이어하기 → 「1막 완료」 화면")
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	_check(view.encloses((_find("EndingText") as Control).get_global_rect()) and view.encloses((_find("EndingNext") as Control).get_global_rect()), "글 · 버튼이 화면 안")
	(_find("EndingAgain") as Button).pressed.emit()
	await _frames(2)
	_check((_find("EndingText") as Label).text.contains("베르톨트 케일") and not (_find("EndingAgain") as Button).visible, "[엔딩 다시 보기] → 처음부터")


func _damage(path: String) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text.left(text.length() / 2))
	file.close()


func _test_broken_files() -> void:
	print("[저장하다 꺼져 깨진 파일]")
	_clean()
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run.territory.gold = 111
	gs.save_run()
	gs.run.territory.gold = 222
	gs.save_run()
	_damage(gs.save_path)
	_check(gs.load_run() and gs.run.territory.gold == 111, "자동 저장이 깨지면 바로 앞 저장으로 (금화 %d)" % gs.run.territory.gold)
	gs.run.territory.gold = 333
	gs.save_dawn()
	gs.save_run()
	_damage(gs.save_path)
	_damage(gs.save_path + ".bak")
	_check(gs.continue_info() != "" and gs.load_run() and gs.run.territory.gold == 333, "그것도 깨지면 마지막 새벽으로 (%s)" % gs.continue_info())
	_check(gs.save_slots().any(func(slot: Dictionary) -> bool: return slot.id == "dawn"), "불러오기 목록에도 마지막 새벽")
	gs.save_run()
	DirAccess.rename_absolute(gs.save_path, gs.save_path + ".tmp")
	gs.delete_dawn()
	_check(gs.load_run() and gs.run.territory.gold == 333, "바꿔치기 도중에 꺼져도 새 저장을 읽음")
	gs.save_run()
	_clean()
	_check(not gs.has_save() and gs.continue_info() == "" and gs.save_slots().is_empty(), "저장을 지우면 사본도 모두 지워짐")
