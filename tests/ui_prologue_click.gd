extends SceneTree
## 서장 메인 퀘스트 화면 테스트 (C-139, 기본 창 1152×648): 영지 ★ 줄 「서장 n/20」 · 단계 완료 기록 · 장 제목 큰 글 (시계 멈춤) ·
## ★ 줄을 누르면 세바스 한 줄 + 고리 · 밤 지도 서쪽만 (안개 장벽) · 몰린 사냥꾼 전투에 브람 손님 아군 → 이기면 동행 · 숨 고르기 · 2일 아침 (영주 집 앞에 아무도 없음, C-204) · 서장 끝 장면.
## 1장 (꼭 따라가기)은 ui_guide_click에서 봄 → 여기선 끝낸 것으로 두고 2장부터.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_prologue_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _failures: int = 0
const DAY_ONE: Array[String] = ["h_builder", "h_place", "h_site", "h_storage", "h_yard", "h_gate", "h_decide", "h_lumber", "h_canteen", "h_owner"]
const CHAPTER_ONE: Array[String] = ["p_carpenter", "p_hut", "p_storage", "p_lumber", "p_interview", "p_worker", "p_canteen"]


func _initialize() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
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


func _right(row: Button) -> String:
	return row.get_node("Row/Right").text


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
	var mq: Button = scene.find_child("MainQuest", true, false) as Button
	_check(op.active() and mq != null and _right(mq) == "서장 1/20" and mq.tooltip_text != "", "영지 ★ 줄: 「서장 1/20 · …」 · 툴팁 = 끝 조건 (%s)" % (_right(mq) if mq != null else "없음"))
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
	mq = scene.find_child("MainQuest", true, false) as Button
	var goal_line: Label = scene.find_child("MainGoal", true, false) as Label
	_check(_right(mq) == "서장 8/20" and goal_line.text.contains("18:00") and not goal_line.text.contains("갈림길"), "1장 끝 → 낮엔 「18:00에 출발」 (나가라는 말 없음, C-306) (%s)" % goal_line.text)
	print("[해 질 녘 → 장 제목 · 세바스 한 줄]")
	scene.ask_depart_on = false  # 「출발을 준비할까요?」는 ui_portal_click에서 봄
	t.minute = 18 * 60 + 1
	t.dusk_day = t.day
	scene._opening_wait = 0.0
	await _frames(4)
	var banner: ChapterBanner = _banner(scene)
	_check(banner != null and (banner.find_child("ChapterTitle", true, false) as Label).text.contains("첫 사냥") and scene._cutscene == banner, "18:00 갈림길이 열리면 큰 글 「서장 2장 — 첫 사냥」 (떠 있는 동안 시계 멈춤)")
	if banner != null:
		banner.finished.emit()
		banner.queue_free()
	await _frames(4)
	var said: String = await _close_sebas(gs)
	_check(said.contains("서쪽"), "그다음 세바스 한 줄 (출발: 서쪽 숲) (%s)" % said)
	print("[★ 줄을 누르면 다시]")
	mq = scene.find_child("MainQuest", true, false) as Button
	mq.pressed.emit()
	await _frames(2)
	_check(gs.first_guide.busy() and String(" ".join(gs.first_guide._dialog._lines)).contains("서쪽"), "★ 줄 클릭 → 그 단계 세바스 한 줄 다시")
	await _close_sebas(gs)
	print("[밤 지도: 서쪽만]")
	gs.run.leave_territory()
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	var night_scene: Control = current_scene
	var night: NightMapLogic = gs.night_map
	await _close_sebas(gs)
	await _close_sebas(gs)
	_check(night != null and night.west_only and night.move_block_reason("e_t1") == NightMapLogic.WEST_ONLY_LINE, "서장 밤: 서쪽만 (동 들머리는 세바스 한 줄로 막힘)")
	_check(op.is_done("p_depart") and String(night_scene.quest_lines()).contains("서장 9/20"), "출발 → 「서장 9/20」 (%s)" % String(night_scene.quest_lines()).get_slice("\n", 0))
	# 흔적 둘까지 찾은 것으로 → 몰린 사냥꾼 전투에 브람이 손님 아군
	night.flags["opening:p_wolves"] = true
	night.flags["clue:west_tutorial:1"] = true
	night.flags["clue:west_tutorial:2"] = true
	night.site = "w_t3"
	night.flags["seen:w_t3"] = true
	var request: Dictionary = {}
	night.battle_requested.connect(func(r: Dictionary) -> void: request.merge(r, true))
	night.move_to("w_t4")
	_check(String(request.get("guest", "")) == "h_bram" and String(request.get("intro", "")) == "bram_rescue", "몰린 사냥꾼: 도착하면 바로 전투 요청 (손님 브람 · 전투 앞 연출, C-167)")
	_check(String(request.get("dark_kind", "")) == "prologue" and String(request.get("dark_stage", "")) == "pro_bram", "서장 전투는 새 전투 「어둠 속의 손」 (무대 pro_bram, C-203 6-1)")
	var enc: EncounterData = gs.run.night_encounter(request)
	_check(enc.dark_kind == "prologue" and String(enc.party[-1].id) == RunState.GUEST_ID, "전투에 브람 (손님 아군)이 들어감")
	var fight: DarkBattleLogic = gs.run.dark_battle(enc, 7)
	var guest_unit: DarkUnit = fight.cornered
	_check(guest_unit != null and guest_unit.hp == guest_unit.data.max_hp - roundi(guest_unit.data.max_hp * 0.3), "브람은 늑대에 한 입 물린 HP 70%로 불 곁에서 시작")
	fight.ai_policy = DarkTypes.Policy.SNATCH_ONLY
	fight.run_to_end(600.0)
	_check(fight.get_result() == BattleOutcome.Result.VICTORY and guest_unit.hp >= 1, "「낚아채기만」으로 끝까지 → 이김 (%s · 브람 HP %d)" % [fight.time_text(), guest_unit.hp])
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	op.tick({"night": night})
	var bram: String = op.bram_id()
	_check(op.bram == "joined" and op.is_done("p_rescue") and bram != "" and night.party_ids.has(bram) and gs.run.hunter_list.size() == 1, "이기면 흔적 ③ → 브람이 동료로 이 밤부터 동행")
	var breath: Array = night.pin_options().filter(func(o: Dictionary) -> bool: return String(o.id) == "breath")
	_check(not breath.is_empty() and String(night_scene.quest_lines()).contains("서장 13/20"), "구출 자리: [숨 고르기] · 「서장 13/20」 (%s)" % String(night_scene.quest_lines()).get_slice("\n", 0))
	night.act("breath")
	op.tick({"night": night})
	_check(op.is_done("p_rest") and night.party_floor_pct == NightMapLogic.BREATH_PCT, "숨 고르기 → 13단계 완료 (HP 50%까지)")
	print("[2일 아침: 브람은 보통 동료]")
	gs.night_map = null
	for id: String in ["p_fang", "p_return1", "p_spoils"]:
		op.done.append(id)
	gs.run.field_flags["slain:" + NightMapLogic.FANG_SITE] = true
	op.chapter_shown = 3
	op.reveal_pending = true
	change_scene_to_file(gs.TERRITORY_SCENE)  # 새벽 영지 (밤 끝 흐름은 ui_field_click이 봄)
	await _frames(10)
	var day: Control = current_scene
	day._opening_wait = 0.0
	if is_instance_valid(day._talk):
		day._talk.queue_free()
	if day._report_box.visible:
		day._report_box.visible = false
	await _frames(4)
	_check(not day._people._spots.has("bram:" + bram), "브람이 영주 집 앞에 서 있지 않음 (C-204)")
	_check(day.find_child("BramGuestTodo", true, false) == null, "할 일 상자에 「브람 — 영주 집 앞」 없음")
	await _close_sebas(gs)
	day._lord_menu.show_status(bram)
	await _frames(3)
	_check(day._lord_menu.status.visible and day._lord_menu.status.unit_id == bram and day.find_child("StatusBramHome", true, false) == null, "브람 상태창: 「길드를 지으면 들어갑니다」 줄 없음")
	day._lord_menu.close()
	await _todo_opens_gear(gs, day, op)
	print("[서장 끝]")
	for s: Dictionary in OpeningQuest.steps():
		if not op.done.has(String(s.id)):
			op.done.append(String(s.id))
	day._refresh()
	await _close_sebas(gs)
	day._opening_wait = 0.0
	for i in 8:  # 영지에 들어오며 뜬 처음 안내는 닫음 (서장 끝 장면은 그 뒤에)
		await _frames(4)
		if op.end_shown:
			break
		await _close_sebas(gs)
	var end_banner: ChapterBanner = _banner(day)
	_check(op.end_shown and end_banner != null and (end_banner.find_child("ChapterTitle", true, false) as Label).text.contains("서장 끝"), "24단계 끝 → 큰 글 「서장 끝 — 잿빛 송곳니」")
	_check(gs.first_guide.busy() and String(" ".join(gs.first_guide._dialog._lines)).contains("공식적으로 이 동네의 괴물"), "세바스 「이제 아가씨는 공식적으로 이 동네의 괴물이십니다」")
	gs.first_guide.clear()
	await _dark_scene_part(gs)
	for path in [gs.save_path, gs.suspend_path, gs.dawn_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("결과: %s" % ("통과 (실패 0)" if _failures == 0 else "실패 (실패 %d)" % _failures))
	quit(1 if _failures > 0 else 0)


## C-235: 할 일 「장비 장착」 → 영주 상태창 장신구 격자 (송곳니 이빨을 고른 채) · 「칙령 장착」 → 칙령 창. 안내를 꺼도 같음
func _todo_opens_gear(gs: Node, day: Control, op: OpeningQuest) -> void:
	print("[할 일 「장비 장착」 · 「칙령 장착」 → 그 창 (C-235)]")
	for st: Dictionary in OpeningQuest.steps():
		if String(st.id) == "p_equip":
			break
		if not op.done.has(String(st.id)):
			op.done.append(String(st.id))
	var tooth: Dictionary = gs.run.add_gear(OpeningQuest.FANG_TOOTH)
	day._refresh()
	for i in 4:
		await _close_sebas(gs)
	gs.first_guide.clear()
	var press_main := func() -> void:
		var row: Button = day.find_child("MainQuest", true, false) as Button
		row.pressed.emit()
		await _frames(3)
	var menu: Node = day._lord_menu
	var status: Node = menu.status
	_check(String(op.current(false).get("id", "")) == "p_equip" and (day.find_child("MainQuest", true, false) as Button).tooltip_text.contains("장비 칸이 열려요"), "단계 「장비 장착」 · 툴팁 「누르면 장비 칸이 열려요」")
	gs.guide_set_on(false)
	await press_main.call()
	_check(status.visible and status.unit_id == "lord" and status.mode == "accessory" and status.picked == "gear:%d" % int(tooth.uid), "[혼자 하기]: 줄을 누르면 영주 상태창 장신구 격자 · 송곳니 이빨을 고른 채 (%s · %s)" % [status.mode, status.picked])
	menu.close()
	gs.guide_set_on(true)
	await press_main.call()
	_check(status.visible and status.mode == "accessory" and status.picked == "gear:%d" % int(tooth.uid) and not gs.first_guide.busy(), "[안내 받기]: 같은 창 · 세바스 대화창은 안 뜸")
	day._opening_replay()
	await _frames(2)
	_check(status.visible and status.mode == "accessory", "상태창을 연 채 다시 눌러도 안 닫힘")
	var act: Button = status.find_child("GridAction", true, false) as Button
	_check(act != null and act.text == "장착" and not act.disabled, "[장착] 버튼이 바로 보임")
	if act != null:
		act.pressed.emit()
	await _frames(3)
	op.tick({})
	day._refresh()
	await _frames(2)
	_check(op.is_done("p_equip"), "[장착] → 「장비 장착」 완료")
	menu.close()
	for i in 4:
		await _close_sebas(gs)
	gs.first_guide.clear()
	_check(String(op.current(false).get("id", "")) == "p_edict", "다음 단계 「칙령 장착」 (%s)" % String(op.current(false).get("id", "")))
	await press_main.call()
	_check(menu.window.visible and menu.current == "edicts", "「칙령 장착」 줄 → 칙령 창")
	day._opening_replay()
	await _frames(2)
	_check(menu.window.visible and menu.current == "edicts", "칙령 창을 연 채 다시 눌러도 안 닫힘")
	menu.close()
	gs.guide_set_on(false)
	await press_main.call()
	_check(menu.window.visible and menu.current == "edicts", "[혼자 하기]에서도 칙령 창")
	menu.close()
	gs.guide_set_on(true)


## 서장 전투 1: 첫 낚아채기 전까지 시간이 멈추고 고리로 가리킴 · 안 배운 버튼은 숨김
func _first_fight(gs: Node) -> void:
	print("[서장 전투 1: 누를 곳]")
	var saved: EncounterData = gs.field_encounter
	gs.field_encounter = gs.run.night_encounter({"enemies": ["wolf", "wolf"], "enemy_level": 1, "initiative": EncounterData.Initiative.PLAYER_FIRST,
		"dark_kind": "prologue", "dark_stage": "pro_wolves", "dark_mult": [0.3, 0.6], "lesson": 1})
	change_scene_to_file("res://scenes/battle/dark_battle.tscn")
	await create_timer(0.8).timeout
	await _close_sebas(gs)
	await create_timer(0.5).timeout
	var battle: Node = current_scene
	var logic: DarkBattleLogic = battle.get("_logic")
	var mark: DarkUnit = battle.call("first_target")
	_check(logic.time == 0.0 and mark != null, "첫 낚아채기 전: 시간 멈춤 · 금색 고리 (%.1f초)" % logic.time)
	_check(not battle.find_child("Skills", true, false).visible and not battle.find_child("Items", true, false).visible and not battle.find_child("SubdueButton", true, false).visible, "안 배운 버튼은 숨김 (스킬 · 아이템 · 제압)")
	battle.call("_click_stage", mark.pos)
	await create_timer(0.5).timeout
	_check(logic.snatches == 1 and logic.time > 0.0 and battle.call("first_target") == null, "고리의 늑대를 누르면 낚아채고 시간이 흐름")
	gs.field_encounter = saved


## 새 전투 화면으로 「몰린 사냥꾼」을 끝까지 (C-203 6-1): 전투 앞 글 → 안내 문장 → 「낚아채기만」으로 이김 → 결과 창의 서약 글 → 밤 지도 → 브람 동행
func _dark_scene_part(gs: Node) -> void:
	print("[새 전투 화면: 몰린 사냥꾼]")
	gs.start_new_run()
	gs.run.leave_territory()
	gs.run.depart()
	gs.night_map = null
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	for z in 40:  # 장 제목 (1.5초) → 세바스 → 처음 안내
		await create_timer(0.1).timeout
		var night_say: String = await _close_sebas(gs)
		_check(not night_say.contains("카드"), "밤 지도 안내에 옛 전투 말 (카드)이 없음 (%s)" % night_say.left(20)) if night_say != "" else null
	var night: NightMapLogic = gs.night_map
	await _first_fight(gs)
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(10)
	await _close_sebas(gs)
	_check(gs.run.carried_blood == DarkBattleLogic.load_rules().prologue_carry, "서장 밤: 지닌 피 3을 챙긴 채")
	night.flags["opening:p_wolves"] = true
	night.flags["clue:west_tutorial:1"] = true
	night.flags["clue:west_tutorial:2"] = true
	night.site = "w_t3"
	night.flags["seen:w_t3"] = true
	night.move_to("w_t4")
	await create_timer(1.0).timeout
	await _frames(5)
	var battle: Node = current_scene
	var is_dark: bool = battle.scene_file_path == "res://scenes/battle/dark_battle.tscn"
	_check(is_dark, "도착 → 새 전투 화면 (%s)" % battle.scene_file_path)
	if not is_dark:
		return
	var logic: DarkBattleLogic = battle.get("_logic")
	var line: Label = battle.find_child("LessonLine", true, false) as Label
	_check(logic.stage.id == "pro_bram" and logic.kind == "prologue" and line != null and line.text.contains("브람"), "무대 pro_bram · 전투 앞 글 (%s)" % (line.text.get_slice("
", 1) if line != null else "없음"))
	battle.set("_intro_left", 0.01)
	await _frames(3)
	_check(line != null and line.text.contains("동료는 알아서"), "몇 초 뒤 안내 문장으로 바뀜")
	var whisper: int = -1
	for i in logic.lord_skills.size():
		if logic.lord_skills[i].id == "dh_whisper":
			whisper = i + 1
	_check(not line.text.contains("{") and (whisper < 0 or line.text.contains("속삭임 (%d번)" % whisper)), "안내의 스킬 번호 = 화면 칸 번호 (%s)" % line.text.left(40))
	await _close_sebas(gs)
	logic.ai_policy = DarkTypes.Policy.SNATCH_ONLY
	logic.run_to_end(600.0)
	await _frames(4)
	var title: Label = battle.find_child("ResultTitle", true, false) as Label
	var oath: Label = battle.find_child("OathLines", true, false) as Label
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and title != null and oath != null and oath.text.contains("밤의 서약"), "이기면 결과 창에 브람의 서약 글 (%s)" % (title.text if title != null else "없음"))
	var ok: Button = battle.find_child("ResultOk", true, false) as Button
	if ok != null:
		ok.pressed.emit()
	await _frames(10)
	await _close_sebas(gs)
	gs.run.opening.tick({"night": gs.night_map})
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and gs.run.opening.is_done("p_rescue") and gs.run.opening.bram_id() != "", "밤 지도로 돌아옴 · 브람이 동료로 동행")
	gs.first_guide.clear()
