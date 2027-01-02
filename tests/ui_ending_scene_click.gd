extends SceneTree
## 1막 엔딩의 움직이는 장면 (EndingPlay · EndingCutscene): 견본 판 · 피를 마신 판 · 동료 없는 판 · 다섯 · 건너뛰기 · 보다가 끈 저장 · 다시 보기.
## 실행: Godot --path . --script res://tests/ui_ending_scene_click.gd [-- --snap=<폴더>]

var _failures: int = 0
var _snap_dir: String = ""
var gs: Node


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.trim_prefix("--snap=")
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과 (100초)")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(file: String) -> void:
	if _snap_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_snap_dir, file])


func _find(id: String) -> Node:
	return current_scene.find_child(id, true, false)


func _new_run(mates: Array) -> RunState:
	gs.start_new_run()
	var run: RunState = gs.run
	run.opening.skip()
	run.prologue = false
	run.night_index = 11
	run.act_over = "won:east"
	var ids: Array[String] = ["lord"]
	for h: Array in [["하겐", "h_bram"], ["세라", "h_sera"], ["카스", "h_kas"], ["브란", "h_brann"], ["엘린", "h_elin"]]:
		if not run.has_named(h[1]):
			run.add_hunter(4, "", h[0], h[1])
	for named: String in mates:
		for h: Dictionary in run.hunter_list:
			if h.named == named:
				ids.append(String(h.id))
	run.field_flags[Flags.FINALE_PARTY] = ",".join(PackedStringArray(ids))
	return run


func _open() -> EndingCutscene:
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(4)
	return _find("EndingCutscene") as EndingCutscene


## 한 장면을 끝까지 보며 본 것을 모음. pick = 고르기에서 누를 것
func _watch(cut: EndingCutscene, tag: String, pick: String = "", shots: Dictionary = {}) -> Dictionary:
	var got: Dictionary = {"text": "", "picks": 0, "dark_lamp": false, "hung": false, "lit": 0, "lit_max": 0, "shade": -1.0, "back": false, "actors": [], "papers": [], "captions": []}
	var seen: Dictionary = {}
	Engine.time_scale = 6.0 if tag in ["a", "b"] else 14.0  # 견본 판만 천천히
	while is_instance_valid(cut) and not cut._done:
		for id: String in cut._actors:
			if not got.actors.has(id):
				got.actors.append(id)
		if cut._caption != "" and not got.captions.has(cut._caption):
			got.captions.append(cut._caption)
		if not cut._smile.is_empty():
			var shade: float = EndingCutscene.shade_at(cut._smile.t)
			got.back = got.back or shade < float(got.shade)
			got.shade = shade
			for at: float in [0.4, 2.1, 4.6]:
				if float(cut._smile.t) >= at and not seen.has(at):
					seen[at] = true
					await _snap("%s_smile%d" % [tag, int(at * 10)])
		if not cut._still.is_empty() and float(cut._still.t) > 1.5 and not seen.has(cut._still.tex):
			seen[cut._still.tex] = true
			await _snap("%s_still%d" % [tag, seen.size()])
		if not cut._close.is_empty() and float(cut._close.t) > 2.6 and not seen.has(cut._close.look):
			seen[cut._close.look] = true
			await _snap("%s_lamp_%s" % [tag, cut._close.look])
		if cut._floor.has("lamp") and cut._floor.lamp.look == "out" and not cut._stage.lit:
			got.dark_lamp = true
		got.hung = got.hung or bool(cut._stage.hung)
		if not cut._windows.is_empty():
			var on: int = range(EndingCutscene.WINDOWS.size()).filter(func(i: int) -> bool: return cut.window_light(i) > 0.5).size()
			got.lit = on
			got.lit_max = maxi(got.lit_max, on)
			if float(cut._windows.t) > 1.2 and not seen.has("win"):
				seen["win"] = true
				await _snap("%s_windows" % tag)
		if not cut._paper.is_empty() and float(cut._paper.k) > 1.0:
			var page: String = "%s %d" % [cut._paper.title, cut._paper.shown]
			if not got.papers.has(page):
				got.papers.append(page)
				await _snap("%s_paper%d" % [tag, got.papers.size()])
		var button: Button = _find("EndingChoice_" + pick) as Button if pick != "" else null
		if button != null and is_instance_valid(cut._box):
			got.picks += 1
			await _frames(4)
			await _snap("%s_pick" % tag)
			cut.skip()
			_check(is_instance_valid(cut._box) and Rect2(Vector2.ZERO, cut.size).encloses((cut._box as Control).get_global_rect()), "고르기 창이 화면 안, 건너뛰어지지 않음")
			button.pressed.emit()
			await _frames(2)
		elif not cut._say.is_empty():
			var line: String = "%s: %s\n" % [cut._say.who, cut._say.text]
			if not (got.text as String).contains(line):
				got.text += line
				for word: String in shots:
					if line.contains(word):
						cut._shown = 999.0
						await _frames(2)
						await _snap("%s_%s" % [tag, shots[word]])
			cut._shown = 999.0
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	await _turn()
	return got


## 엔딩과 아침 사이의 「변경의 밤」이 떠 있으면 넘김
func _turn() -> void:
	var turn := _find("TurnScene") as TurnScene
	if turn == null:
		return
	_check(not (_find("EndingNext") as Button).is_visible_in_tree() and gs.run.in_act2(), "「변경의 밤」: 저장은 이미 다음 날 아침")
	turn._clock = TurnScene.TITLE_AT + 1.5
	await _frames(2)
	_check((_find("TurnTitle") as Label).text == TurnScene.TITLE, "제목이 뜸")
	await _snap("turn")
	turn.skip()
	await _frames(6)


func _in_act2(run: RunState) -> void:
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and run.in_act2() and run.act_over == "" and run.territory.day == 13, "2막 첫 아침: 13일 영지 (%s · %d일)" % [current_scene.scene_file_path.get_file(), run.territory.day])
	_check(gs.continue_info().begins_with("제 13일차") and not gs.save_slots().any(func(s: Dictionary) -> bool: return str(s).contains("피의 깃발")), "저장 이름: %s" % gs.continue_info())


func _flag(run: RunState, id: String) -> bool:
	return run.field_flags.has(Flags.ACT1_BARON + id)


## 모닥불 한 장 → 장면 2
func _next_page() -> EndingCutscene:
	(_find("EndingNext") as Button).pressed.emit()
	await _frames(3)
	return _find("EndingCutscene") as EndingCutscene


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	print("[견본: 카스와 하겐 · 감옥 · 믿게 한 판]")
	var run: RunState = _new_run(["h_bram", "h_kas"])
	run.field_flags[Flags.JONAS_END] = "truth"
	run.field_flags[Flags.LIE + "trust"] = 3
	_check(EndingText.village(run) == "trusted", "믿게 한 판")
	var got: Dictionary = await _watch(await _open(), "a", "jailed", {"살려": "beg", "기억해": "sly", "알고 있었어": "down", "거짓말": "doubt", "덤으로": "ring", "맹세로": "out", "붉은 달": "moon", "필요 없어": "jail"})
	_check(got.captions == ["12일 밤, 케일 남작의 성"] and got.actors.has("h_kas") and got.actors.has("h_bram"), "자막의 날짜 · 같이 간 둘")
	_check(got.text.find("안에서 열렸으니까") > 0 and got.text.find("안에서 열렸으니까") < got.text.find("거짓말하는 거 아니야?") and not got.text.contains("문을 맡긴다"), "성문은 남작의 고백에서")
	_check(got.shade == EndingCutscene.SHADES - 1.0 and not got.back, "그림자가 되돌아가지 않고 다 걷힘")
	_check(got.dark_lamp and got.picks == 1 and _flag(run, "jailed") and got.text.contains("한 줄도 빼지 말고"), "등불이 꺼지고 방이 어두워짐 · 고르기 한 번 · 저장")
	_check((_find("EndingText") as Label).text == String(EndingText.FIRE_END.truth) and (_find("EndingNext") as Button).text == "▶" and (_find("EndingNext") as Button).is_visible_in_tree(), "모닥불 한 장")
	await _frames(50)
	await _snap("a_fire")
	got = await _watch(await _next_page(), "b", "", {"찾아왔어": "home", "목검도": "sword", "세워 둬": "stand", "걸면 돼": "hang", "나라를": "land", "평범하군": "archive"})
	_check(got.hung and got.lit_max == EndingCutscene.WINDOWS.size() and got.lit == got.lit_max, "붉은 등 · 창문이 모두 켜짐")
	_check(got.papers.size() == 7 and got.text.contains("cassian: 미라벨…") and got.captions == ["해 뜨기 전, 잿불 마을", "같은 새벽, 수도 기록청"], "일기 · 장부 · 명령서 %s" % [got.papers])
	_check(not got.actors.has("tobin") and current_scene.scene_file_path == gs.TERRITORY_SCENE and run.field_flags.has("act1_ending_seen"), "세바스 혼자 기다림 · 끝나면 2막 아침")
	_in_act2(run)
	print("[피를 마신 판 · 카스 없이 · 어긋난 판]")
	run = _new_run(["h_sera", "h_elin"])
	got = await _watch(await _open(), "c", "drank", {"겁 맛": "drank"})
	_check(got.text.contains("겁 맛이었어") and not got.text.contains("필요 없어") and _flag(run, "drank") and got.text.contains("h_sera: 거짓말하는 거 아니에요?"), "겁 맛 · 세라가 자기 말투로")
	got = await _watch(await _next_page(), "d")
	_check(EndingText.village(run) == "slip" and got.lit_max == 1 and got.lit == 0 and got.text.contains("h_sera: 등은 여기"), "창문 하나가 켜졌다 꺼짐")
	print("[동료 없음 · 감옥]")
	run = _new_run([])
	got = await _watch(await _open(), "e", "jailed", {"…거짓말.": "alone"})
	_check(got.text.contains("mirabel: …거짓말.") and got.text.contains("mirabel: …안 꺼지는 등이라더니.") and got.text.contains("이 등을 걸 곳"), "미라벨 혼자 끝까지")
	got = await _watch(await _next_page(), "f", "", {"걸겠습니다": "hang"})
	_check(got.text.contains("sebas: 등은 여기 걸겠습니다.") and got.hung, "세바스가 등을 걺")
	print("[한 명 · 다섯]")
	run = _new_run(["h_brann"])
	got = await _watch(await _open(), "g", "jailed")
	_check(got.text.contains("h_brann: 거짓말하는 거 아냐?") and got.text.contains("이 등을 걸 곳"), "한 명이 말하고 데려감")
	run = _new_run(["h_brann", "h_bram", "h_kas", "h_sera", "h_elin"])
	got = await _watch(await _open(), "h", "jailed", {"누가 그랬을까": "all"})
	_check(got.actors.size() == 8 and got.text.contains("h_kas: 거짓말하는"), "다섯이 다 서고 카스가 말함")
	got = await _watch(await _next_page(), "i", "", {"찾아왔어": "home"})
	_check(got.hung, "다섯이 돌아옴")
	print("[공포의 길 창문]")
	var cut := EndingCutscene.new()
	cut._windows = {"how": "fear", "t": 9.0}
	_check(range(12).all(func(i: int) -> bool: return cut.window_light(i) == 0.0), "하나도 안 켜짐")
	cut.free()
	print("[건너뛰기 · 보다가 끈 저장]")
	run = _new_run(["h_kas", "h_bram"])
	cut = await _open()
	await _frames(20)
	cut.skip()
	await _frames(3)
	_check(is_instance_valid(cut) and _find("EndingChoice_drank") != null and not _flag(run, "drank"), "건너뛰면 고르기에서 멈춤")
	_check(cut._floor.lamp.look == "out" and not cut._stage.lit and cut._actors.baron.kneel, "건너뛴 뒤에도 꺼진 등 · 무릎 꿇은 남작")
	cut = await _open()
	cut.skip()
	await _frames(2)
	(_find("EndingChoice_drank") as Button).pressed.emit()
	await _frames(2)
	gs.end_run()
	_check(gs.load_run() and _flag(gs.run, "drank"), "고른 직후에 꺼도 남음")
	cut = await _open()
	cut.skip()
	await _frames(3)
	_check(not is_instance_valid(cut) and (_find("EndingNext") as Button).is_visible_in_tree(), "다시 열면 묻지 않고 모닥불 장까지")
	cut = await _next_page()
	cut.skip()
	await _frames(6)
	await _turn()
	_in_act2(gs.run)
	_check(_flag(gs.run, "drank"), "장면 2도 건너뛰면 2막 아침 · 고른 것이 남음")
	print("[1막 완료 (2막이 이어지기 전에 끝낸 저장) → 다시 보기 · 메뉴 · 2막]")
	run = _new_run(["h_kas"])
	run.field_flags["act1_ending_seen"] = true
	cut = await _open()
	_check(cut != null and _find("ActDoneCard") == null, "남작을 어떻게 할지 안 고른 저장은 엔딩부터")
	run.field_flags[Flags.ACT1_BARON + "jailed"] = true
	gs.save_run()
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(6)
	_check(_find("ActDoneCard") != null and _find("EndingCutscene") == null, "1막 완료 카드")
	_check((_find("EndingNext") as Button).text == "다음 이야기로" and (_find("EndingMenu") as Button).is_visible_in_tree() and (_find("EndingText") as Label).text.begins_with("13일 아침"), "[엔딩 다시 보기] · [메뉴로] · [2막으로] 「%s」" % (_find("EndingText") as Label).text)
	await _snap("done")
	(_find("EndingAgain") as Button).pressed.emit()
	await _frames(3)
	cut = _find("EndingCutscene") as EndingCutscene
	_check(cut != null and not (_find("EndingMenu") as Button).is_visible_in_tree(), "새 장면을 처음부터")
	cut.skip()
	await _frames(3)
	cut = await _next_page()
	cut.skip()
	await _frames(6)
	_check(current_scene.scene_file_path == gs.ENDING_SCENE and _find("ActDoneCard") != null and not gs.run.in_act2(), "다시 보기가 끝나면 1막 완료 카드로")
	(_find("EndingMenu") as Button).pressed.emit()
	await _frames(6)
	_check(current_scene.scene_file_path == "res://scenes/ui/title.tscn" and gs.load_run() and gs.run.act_over == "won:east" and not gs.run.in_act2(), "[메뉴로] → 저장은 1막 완료 그대로")
	change_scene_to_file(gs.ENDING_SCENE)
	await _frames(6)
	var next: Button = _find("EndingNext")
	next.pressed.emit()
	next.pressed.emit()  # 두 번 눌러도 한 번만
	gs.end_run()  # 넘어가는 순간에 꺼짐
	_check(gs.load_run(), "저장이 열림")
	change_scene_to_file(gs.run_scene())
	await _frames(6)
	_in_act2(gs.run)
	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
