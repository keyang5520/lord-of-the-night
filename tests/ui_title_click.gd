extends SceneTree
## 타이틀 화면 (C-212): 저장 없음 → 새 게임 / 저장 있음 → 「이어하기 (제 6일차 · …)」 · 키보드 · 불러오기 · 환경설정 · 배경음 · 개발자 테스트 목록.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_title_click.gd   (-- --shot=폴더)
## 주의: user://save.json을 새로 만든다.

const TITLE: String = "res://scenes/ui/title.tscn"

var _failures: int = 0
var _shot_dir: String = ""
var gs: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String) -> void:
	await _frames(12)
	if _shot_dir != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, id])


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find(id: String) -> Node:
	return root.find_child(id, true, false)


func _press(id: String) -> void:
	var b: Button = _find(id)
	if b == null or b.disabled or not b.is_visible_in_tree():
		_check(false, "버튼 없음: " + id)
		return
	var pos: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2.0)
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames(3)


func _open_title() -> void:
	change_scene_to_file(TITLE)
	await _frames(6)


func _focused() -> String:
	var owner: Control = root.gui_get_focus_owner()
	return String(owner.name) if owner != null else ""


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	print("[저장 없음]")
	gs.delete_save()
	for path: String in [gs.suspend_path, gs.dawn_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	await _open_title()
	_check((_find("TitleContinue") as Button).disabled and (_find("TitleLoad") as Button).disabled, "이어하기 · 불러오기는 못 누름")
	_check(_focused() == "TitleNew", "처음 고른 줄 = 새 게임 시작")
	await _shot("title_no_save")
	print("[저장 있음]")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	await _open_title()
	_check((_find("TitleContinue") as Button).text == "이어하기 (제 6일차 · 잿불 마을)", (_find("TitleContinue") as Button).text)
	_check(_focused() == "TitleContinue", "처음 고른 줄 = 이어하기")
	var art: TitleArt = _find("TitleArt")
	for shot: Array in [["night", 0.0], ["dawn", 0.23], ["day", 0.5], ["dusk", 0.77]]:
		art.time = TitleArt.CYCLE * float(shot[1]) + 0.8
		await _shot("title_" + String(shot[0]))
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	_check(_focused() == "TitleOpening", "↓ 세 번 → 초기 전투 (새 게임 · 내가 끝낸 판 아래)")
	var passed: PackedStringArray = []
	for i in 12:  # 시험판 줄 (개발용)은 늘거나 줄 수 있음
		await _key(KEY_DOWN)
		if _focused() == "TitleLoad":
			break
		passed.append(_focused())
	_check(passed.has("TitleRescue") and passed.has("TitleAct2Ending") and _focused() == "TitleLoad", "↓ 를 계속 누르면 시험판 줄들을 지나 불러오기 (%s)" % [passed])
	await _key(KEY_ENTER)
	await _frames(3)
	_check(PauseMenu.is_open() and _find("Load_auto") != null, "Enter → 불러오기 창")
	await _shot("title_load")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not PauseMenu.is_open() and not paused, "Esc → 타이틀로 (일시정지 메뉴 첫 장이 안 나옴)")
	_check(_focused() == "TitleLoad", "고르던 줄로 돌아옴")
	await _press("TitleSettings")
	_check(_find("SetVolume") != null and _find("GuideToggle") == null, "환경설정: 소리 · 전투만 (영지 설정은 없음)")
	await _shot("title_settings")
	await _press("PauseBack")
	_check(not PauseMenu.is_open(), "뒤로 → 닫힘")
	var bgm: bool = GameSettings.now.bgm_on
	await _press("TitleBgm")
	_check(GameSettings.now.bgm_on != bgm, "배경음 켬 / 끔")
	GameSettings.now.bgm_on = bgm
	gs.load_settings()
	_check(GameSettings.now.bgm_on != bgm, "설정 파일에 남음")
	await _press("TitleBgm")
	await _press("TitleDev")
	_check(_find("TestPreset_test_mid_day6") != null, "개발자 테스트 목록")
	await _shot("title_dev")
	await _key(KEY_ESCAPE)
	await _frames(4)
	_check(_find("TestList") == null and _focused() == "TitleDev", "Esc → 타이틀로")
	await _press("TitleNew")
	_check(ConfirmBox.is_open(), "저장이 있으면 새 게임 전에 물음")
	await _shot("title_confirm")
	ConfirmBox.close_any()
	await _frames(3)
	await _press("TitleLoad")
	await _press("Load_auto")
	await _press("ConfirmYes")
	await _frames(10)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.territory.day == 6, "불러오기 → 영지 6일")
	await _open_title()
	await _press("TitleContinue")
	await _frames(10)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.territory.day == 6, "이어하기 → 영지 6일")
	print("[1일차 · 혼자 하기]")
	await _open_title()
	await _press("TitleDev")
	await _press("TestPreset_test_solo_day1")
	await _press("ConfirmYes")
	await _frames(20)
	var land: Node = current_scene
	_check(land.scene_file_path == gs.TERRITORY_SCENE and gs.run.territory.day == 1, "목록에서 누름 → 1일 영지")
	_check(not is_instance_valid(land.cutscene) and not is_instance_valid(land.talk) and not land.report_box.visible and not gs.guide_busy(), "컷신 · 대화창 없이 바로 영지")
	await _shot("solo_day1")
	land.minute = TerritoryHud.DAY_START + 235.0  # 09:55 (떠돌이는 10:00)
	gs.run.territory.minute = 235
	for i in 1500:
		await process_frame
		if gs.run.territory.gate.waiting() > 0 or is_instance_valid(land.cutscene) or is_instance_valid(land.talk):
			break
	await _frames(5)
	_check(gs.run.territory.gate.waiting() == 3 and not is_instance_valid(land.cutscene) and not is_instance_valid(land.talk) and not gs.guide_busy(),
		"떠돌이 도착: 대화창 없이 종만 (%d명, %d분)" % [gs.run.territory.gate.waiting(), gs.run.territory.minute])
	gs.delete_save()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
