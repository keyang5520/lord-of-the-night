extends SceneTree
## 서장 메인 퀘스트 화면 테스트 (C-139, 기본 창 1152×648): 영지 ★ 줄 「서장 n/25」 · 단계 완료 기록 · 장 제목 큰 글 (시계 멈춤) ·
## ★ 줄을 누르면 세바스 한 줄 + 고리 · 밤 지도 서쪽만 (안개 장벽) · 몰린 사냥꾼 전투에 브람 손님 아군 · 서장 끝 장면.
## 1장 (꼭 따라가기)은 ui_guide_click에서 봄 → 여기선 끝낸 것으로 두고 2장부터.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_prologue_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0
const DAY_ONE: Array[String] = ["h_road", "h_road_erase", "h_builder", "h_place", "h_site", "h_yard", "h_gate", "h_decide", "h_lumber", "h_canteen", "h_owner"]
const CHAPTER_ONE: Array[String] = ["p_road", "p_carpenter", "p_hut", "p_lumber", "p_interview", "p_worker", "p_canteen"]


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


## 세바스 대화창을 끝까지 넘겨 닫음 (떠 있으면). 닫았으면 그 대사 전부
func _close_sebas(gs: Node) -> String:
	var fg: FirstGuide = gs.first_guide
	if not fg.busy():
		return ""
	var dialog: SebasDialog = fg._dialog
	var said: String = " / ".join(dialog._lines)
	dialog.skip_to_end()
	dialog.chosen.emit("")
	await _frames(2)
	return said


func _banner(scene: Node) -> ChapterBanner:
	var found: Array[Node] = scene.find_children("*", "ChapterBanner", true, false)
	return found[0] as ChapterBanner if not found.is_empty() else null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	var scene: Control = current_scene
	var t: TerritoryLogic = scene._t
	var op: OpeningQuest = gs.run.opening
	t.rules.suspicious_chance = 0.0
	scene._talk.skip_to_end()
	await process_frame
	var yes: Button = _find_button(scene._talk, "안내 받기")
	yes.pressed.emit()
	await _frames(3)
	print("[서장 1장 → ★ 줄]")
	var mq: Label = scene.find_child("MainQuest", true, false) as Label
	_check(op.active() and mq != null and mq.text.contains("서장 1/25") and mq.tooltip_text != "", "영지 ★ 줄: 「서장 1/25 · …」 · 툴팁 = 끝 조건 (%s)" % (mq.text if mq != null else "없음"))
	# 1장은 ui_guide_click이 봄: 꼭 따라가기를 끝낸 것으로
	await _close_sebas(gs)
	for id: String in DAY_ONE:
		if not t.guide_done.has(id):
			t.guide_done.append(id)
	scene._guide.step = {}
	for id: String in CHAPTER_ONE:
		op.done.append(id)
	op.chapter_shown = 1
	scene._refresh()
	await _frames(3)
	mq = scene.find_child("MainQuest", true, false) as Label
	_check(mq.text.contains("서장 8/25") and mq.text.contains("18:00"), "1장 끝 → 낮엔 「해 질 녘을 기다림 (18:00)」 (%s)" % mq.text)
	print("[해 질 녘 → 장 제목 · 세바스 한 줄]")
	t.minute = 18 * 60 + 1
	t.dusk_day = t.day
	scene._opening_wait = 0.0
	await _frames(4)
	var banner: ChapterBanner = _banner(scene)
	_check(banner != null and (banner.find_child("ChapterTitle", true, false) as Label).text.contains("첫 사냥") and scene._cutscene == banner, "18:00 성문이 열리면 큰 글 「서장 2장 — 첫 사냥」 (떠 있는 동안 시계 멈춤)")
	if banner != null:
		banner.finished.emit()
		banner.queue_free()
	await _frames(4)
	var said: String = await _close_sebas(gs)
	_check(said.contains("성문"), "그다음 세바스 한 줄 (출발) (%s)" % said)
	print("[★ 줄을 누르면 다시]")
	mq = scene.find_child("MainQuest", true, false) as Label
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	mq.gui_input.emit(click)
	await _frames(2)
	_check(gs.first_guide.busy() and String(" ".join(gs.first_guide._dialog._lines)).contains("성문"), "★ 줄 클릭 → 그 단계 세바스 한 줄 다시")
	await _close_sebas(gs)
	print("[밤 지도: 서쪽만]")
	gs.run.leave_territory()
	change_scene_to_file(gs.field_scene())
	await _frames(10)
	var night_scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	await _close_sebas(gs)
	await _close_sebas(gs)
	_check(night != null and night.west_only and night.move_block_reason("e_t1") == NightMapLogic.WEST_ONLY_LINE, "서장 밤: 서쪽만 (동 들머리는 세바스 한 줄로 막힘)")
	_check(op.is_done("p_depart") and String(night_scene.quest_lines()).contains("서장 9/25"), "출발 → 「서장 9/25」 (%s)" % String(night_scene.quest_lines()).get_slice("\n", 0))
	# 흔적 둘까지 찾은 것으로 → 몰린 사냥꾼 전투에 브람이 손님 아군
	night.flags["opening:p_wolves"] = true
	night.flags["clue:west_tutorial:1"] = true
	night.flags["clue:west_tutorial:2"] = true
	night.site = "w_t3"
	night.flags["seen:w_t3"] = true
	var request: Dictionary = {}
	night.battle_requested.connect(func(r: Dictionary) -> void: request.merge(r, true))
	night.move_to("w_t4")
	night.act("fight")
	_check(String(request.get("guest", "")) == "h_bram", "몰린 사냥꾼 [뛰어든다] → 전투 요청에 손님 브람")
	var enc: EncounterData = gs.run.make_field_encounter(request.enemies, int(request.enemy_level), int(request.initiative))
	var before: int = enc.party.size()
	gs.run.add_guest_ally(enc, "h_bram")
	_check(enc.party.size() == before + 1 and String(enc.party[-1].id) == RunState.GUEST_ID, "전투에 브람 (손님 아군)이 들어감")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	op.tick({"night": night})
	_check(op.bram == "guest" and op.is_done("p_rescue"), "이기면 흔적 ③ → 브람 손님방")
	print("[서장 끝]")
	gs.night_map = null
	for s: Dictionary in OpeningQuest.steps():
		if not op.done.has(String(s.id)):
			op.done.append(String(s.id))
	op.reveal_pending = true
	change_scene_to_file(gs.TERRITORY_SCENE)  # 새벽 영지 (밤 끝 흐름은 ui_field_click이 봄)
	await _frames(10)
	var day: Control = current_scene
	day._opening_wait = 0.0
	if is_instance_valid(day._talk):
		day._talk.queue_free()
	if day._report_box.visible:
		day._report_box.visible = false
	for i in 8:  # 영지에 들어오며 뜬 처음 안내는 닫음 (서장 끝 장면은 그 뒤에)
		await _frames(4)
		if op.end_shown:
			break
		await _close_sebas(gs)
	var end_banner: ChapterBanner = _banner(day)
	_check(op.end_shown and end_banner != null and (end_banner.find_child("ChapterTitle", true, false) as Label).text.contains("서장 끝"), "25단계 끝 → 큰 글 「서장 끝 — 잿빛 송곳니」")
	_check(gs.first_guide.busy() and String(" ".join(gs.first_guide._dialog._lines)).contains("공식적으로 이 동네의 괴물"), "세바스 「이제 아가씨는 공식적으로 이 동네의 괴물이십니다」")
	gs.first_guide.clear()
	for path in ["user://save.json", "user://suspend.json", "user://dawn.json"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("결과: %s" % ("통과 (실패 0)" if _failures == 0 else "실패 (실패 %d)" % _failures))
	quit(1 if _failures > 0 else 0)
