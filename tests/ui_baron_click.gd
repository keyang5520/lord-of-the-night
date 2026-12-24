extends SceneTree
## 새 이야기의 남작 사건 화면 (C-260): 7일 저녁 세 갈래 (식탁 · 마차 · 일찍 잔다) → 모두 8일로.
## 실행: Godot --path . --script res://tests/ui_baron_click.gd -- branch=dine|cart|rest [shot=<폴더>]

var _failures: int = 0
var _shot: String = ""
var _said: String = ""


func _initialize() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _snap(name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, name])


## 그 버튼이 나올 때까지 대사를 넘김. 지나간 말은 _said에
func _until(cut: Variant, name: String, snap_at: String = "", snap_name: String = "") -> Button:
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 40000:
		if not is_instance_valid(cut) or cut._done:
			return null
		var b: Button = cut.find_child(name, true, false) as Button if name != "" else null
		for o: Button in cut.find_children("Identity_*", "Button", true, false):  # 신분 확인: 첫 답
			if not o.is_queued_for_deletion():
				_click(o)
				await process_frame
				break
		if b != null and not b.is_queued_for_deletion():
			await process_frame
			await process_frame
			return b
		if not cut._say.is_empty() and not is_instance_valid(cut._box):
			var line: String = "%s: %s" % [cut._say.who, cut._say.text]
			if not _said.contains(line):
				_said += line + "\n"
			if snap_at != "" and line.contains(snap_at):
				cut._shown = 999.0
				snap_at = ""
				await _snap(snap_name)
			cut._advance_say()
		elif is_instance_valid(cut._box) and name != "" and cut.find_child("PanelNext", true, false) != null:
			_click(cut.find_child("PanelNext", true, false))
		await process_frame
	return null


func _click(b: Button) -> void:
	b.pressed.emit()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var branch: String = "dine"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
		if a.begins_with("branch="):
			branch = a.trim_prefix("branch=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.oath_story = true
	run.night_index += 1
	if branch != "rest" and not run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == "h_kas"):
		run.add_hunter(2, "assassin", "카스", "h_kas")
	var t: TerritoryLogic = run.territory
	t.day = 7
	t.minute = 700
	t.first_days = true
	t.audit.ledger_told = true
	t.audit.result = {}
	t.audit.envoy_choice = "polite"
	t.gate.applicants.clear()
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 12:
		await process_frame
	var scene: Control = current_scene
	t = scene._t
	scene._speed = 0
	scene._report_box.visible = false
	if is_instance_valid(scene._talk):
		scene._talk.get_parent().queue_free()
		scene._talk = null
	t.dusk_day = 7
	var worry: int = t.suspicion
	var done: Array = []
	scene._first_ui.show_audit(func() -> void: done.append(true))
	await process_frame
	var cut: MapCutscene = scene._map_scene
	print("[7일 저녁 · %s]" % branch)
	var b: Button = null
	b = await _until(cut, "Night" + branch.capitalize(), "어떤 바람에도", "baron_1_lamp")
	if b == null:
		var id_box: Node = cut.find_child("CutsceneChoice", true, false)
		_check(false, "밤 고르기가 안 나옴 (%s)" % [id_box.get_children() if id_box != null else "없음"])
		quit(1)
		return
	_check(_said.contains("baron: 기사단에서 받은") and _said.contains("깊은 숲에서"), "남작이 등불을 들고 와 말함")
	_check(cut._actors.has("baron"), "남작이 문 앞에 섬")
	_check(cut.find_child("NightSneak", true, false) == null and cut.find_child("NightCart", true, false) != null and cut.find_child("NightRest", true, false) != null, "밤 고르기 셋")
	await _snap("baron_2_choice")
	_click(b)
	match branch:
		"dine":
			for i in 2:
				_click(await _until(cut, "Answer"))
				await process_frame
				await process_frame
			b = await _until(cut, "BaronAsk")
			_check(b != null and _said.contains("h_kas: "), "셋째 질문은 남작 · 카스가 귀띔")
			await _snap("baron_3_table")
			_click(b)
			await _until(cut, "")
			_check(run.field_flags.has("audit7:asked") and String(t.audit.result.baron) == "bold", "되물음이 남음")
		"cart":
			for id: String in ["CartBag", "CartFloor", "CartLamp"]:
				b = await _until(cut, id)
				if b == null:
					break  # 들킴
				if id == "CartFloor":
					await _snap("baron_4_cart")
				_click(b)
				for i in 3:
					await process_frame
			if bool(t.audit.result.caught):
				_check(t.suspicion > worry, "들키면 의심이 오름")
			else:
				_check(run.field_flags.has("audit7:lamp") and run.field_flags.has("audit7:powder"), "카스가 있으면 세 곳")
			await _until(cut, "")
			_check(run.field_flags.has("audit7:orders"), "명령서를 봄")
		"rest":
			await _until(cut, "")
			_check(run.pending_hp_penalty == -BaronPlan.rules().sleep_hp_pct, "다음 밤 HP가 오름")
	for i in 3:
		await process_frame
	_check(_said.contains("mirabel: …저 등불을 어디서 봤지."), "세 갈래 모두 창밖의 등불로 끝남")
	_check(not done.is_empty() and scene._audit_stay(), "연출이 끝나고 손님이 묵는 밤 (사냥 없음)")
	var notes: Array[String] = t.audit.finish()
	_check(bool(t.audit.result.done) and String(t.audit.result.grade) != "", "8일 아침 등급이 나옴 (%s · 밤 %d점)" % [t.audit.result.grade, t.audit.result.night_score])
	_check(not notes.is_empty(), "결과 글이 있음")
	scene._first_ui.show_grade()
	await process_frame
	_check(not (scene._map_scene as MapCutscene).data.steps.any(func(s: Dictionary) -> bool: return String(s.get("id", "")) == "baron"), "8일 아침에는 남작이 없음")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
