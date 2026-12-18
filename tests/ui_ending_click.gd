extends SceneTree
## 1막 끝 화면 (C-119, 기본 창 1152×648): 결전 승리 엔딩 (글 넘기기 → 메뉴, 저장은 그대로) · 들킨 영주 (저장을 지움 = 1막 처음부터).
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
	_check(title != null and text != null and next != null and text.text.contains("베르톨트 케일") and next.text == "▶", "엔딩 화면: 제목 · 글 (무릎 꿇은 남작) · [▶]")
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
	_check(current_scene.scene_file_path == "res://scenes/battle/battle_select.tscn", "[메뉴로] → 메뉴")
	print("[케일 남작령 결전 승리 엔딩 (C-132)]")
	gs.start_new_run()
	gs.run.prologue = false
	gs.run.act_over = "won:east"
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	text = current_scene.find_child("EndingText", true, false)
	next = current_scene.find_child("EndingNext", true, false)
	_check(text.text.contains("베르톨트 케일") and text.text.contains("카시안이 질렀다"), "① 남작이 인장 반지를 내려놓음 · 「불은 카시안이 질렀다!」")
	next.pressed.emit()
	await _frames(2)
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
	_check(seen.contains("잿불령") and seen.contains("정화령 2차") and seen.contains("너무 평범하군") and seen.contains("숨을 시간은 끝났습니다") and next.text == "메뉴로",
		"깃발 · 명령서 · 카시안 · 「숨을 시간은 끝났습니다」 → [메뉴로]")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH))
	_check(saved.get("field_flags", {}).has("act1_baron:jailed"), "남작 처리는 저장에 남음 (2막에 흔적)")
	print("[들킨 영주]")
	gs.start_new_run()
	gs.run.prologue = false
	gs.run.act_over = "exposed"
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(10)
	title = current_scene.find_child("EndingTitle", true, false)
	next = current_scene.find_child("EndingNext", true, false)
	_check(title.text == "들킨 영주" and not gs.has_save(), "진 판: 제목 「들킨 영주」 · 저장을 지움 (1막 처음부터)")
	steps = 0
	while next.text == "▶" and steps < 20:
		next.pressed.emit()
		await _frames(2)
		steps += 1
	_check(next.text.contains("1막 처음부터"), "마지막 장: [메뉴로 (1막 처음부터)]")
	next.pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == "res://scenes/battle/battle_select.tscn" and gs.run == null, "메뉴로 · 런 없음")
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
