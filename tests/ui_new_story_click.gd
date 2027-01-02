extends "res://tests/ui_guide_click.gd"
## 새 이야기의 낮 화면 테스트 (C-267): 1일 벌목장 → 종 → 떠돌이 셋 → 일꾼 → 벌목장 완공까지 지켜봄 → 나무 모으기 → 움막 완공 → 갈림길,
## 2일 짐마차 → 식당 → 요리사 → 장부 → 창고 → 갈림길, 3일 칙령 끼우기 고리 → 농장 고리.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_new_story_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.

var _shot: String = ""
## 닫은 세바스 대화창의 말 전부 (다음 말이 바로 이어 떠서 같이 닫혀도 놓치지 않게)
var _heard: String = ""


func _close_dialogs(gs: Node) -> int:
	var n: int = 0
	for i in 40:
		if not gs.guide_busy():
			break
		var lines: String = " ".join(gs.first_guide._dialog._lines)
		if not _heard.ends_with(lines):
			_heard += "\n" + lines
		await _click(Vector2(576, 560))
		await process_frame
		if not gs.guide_busy():
			n += 1
			await process_frame
	return n


func _snap(id: String) -> void:
	if _shot == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


## 안내 단계를 고리대로 눌러 끝까지 (until이 끝날 때까지). 본 단계 차례를 돌려줌
func _follow(gs: Node, scene: Control, until: String) -> Array[String]:
	var t: TerritoryLogic = scene.terr
	var guide: TerritoryGuide = scene.guide_flow
	var seen: Array[String] = []
	for i in 4000:
		if i % 150 == 149:
			print("    … %d %s 모드%d %s 나무%d %d분 배속%d 창%s" % [i, guide.step.get("id", "-"), scene.tool_mode, guide.target, t.wood, t.minute, scene.day_speed, scene.report_box.visible])
		await process_frame
		if guide.is_done(until):
			break
		if gs.guide_busy():
			await _close_dialogs(gs)
			continue
		if is_instance_valid(scene.talk):
			if scene.talk.name == "LedgerTalk" and not _talks.has("LedgerTalk"):  # 「업그레이드」 고리가 남은 채 대화창이 겹침 (C-270)
				_check(not gs.first_guide.ringing() or gs.first_guide.covered(), "「장부에 오르기」 대화 동안 안내 고리가 가려짐")
			_talks.append(scene.talk.name)
			while is_instance_valid(scene.talk):
				await _click(Vector2(576, 560))
				await process_frame
			continue
		if is_instance_valid(scene.cutscene):
			_talks.append("chapter")
			await _click(Vector2(576, 300))
			continue
		var later: Button = _find_button(scene.report_box, "나중에") if scene.report_box.visible else null
		if later == null and scene.report_box.visible and find_dawn(scene) != null:  # 새벽 결산 창
			later = find_dawn(scene)
		if later != null:
			await _click(later.global_position + later.size / 2.0)
			continue
		if is_instance_valid(scene.map_scene):  # 「관과 책상」 (2일 창고 뒤): Esc로 건너뜀
			if not _talks.has("coffin"):
				_talks.append("coffin")
				_talks.append("minute %d" % t.minute)
			await _key(KEY_ESCAPE)
			await _frames_n(6)
			continue
		if scene.in_cellar and t.research.current == "farming":  # 연구를 시켰으면 나감
			if is_instance_valid(scene.research_screen):
				await _snap("2_lab_done")
				scene.research_screen.close()
			else:
				scene.leave_cellar()
			await _frames_n(6)
			continue
		var id: String = String(guide.step.get("id", ""))
		if id == "":
			if gs.run.opening.current(false).id == "p_farm" and gs.first_guide.ringing():  # 고리만 따라 누름
				await create_timer(0.4 * Engine.time_scale).timeout
				if _farm_path.size() < 8:
					_farm_path.append(gs.first_guide.ring_rect().get_center().round())
					await _snap("2_farm_%d" % _farm_path.size())
				await _click(gs.first_guide.ring_rect().get_center())
			continue
		if not seen.has(id):
			seen.append(id)
			for k in 3:
				await process_frame
			await _snap("%d_%s" % [t.day, id])
			_texts[id] = guide._say_label.text
		if scene.tool_mode == scene.Mode.BUILD:
			if not _texts.has("hold"):
				await process_frame
				_texts["hold"] = guide._say_label.text
				await _snap("%d_hold" % t.day)
				await _right_click_cell(scene, _free_cell(scene))  # 오른쪽 클릭 = 내려놓음
				_check(scene.tool_mode != scene.Mode.BUILD, "짓기 도구: 오른쪽 클릭으로 취소")
				continue
			await _click_cell(scene, _free_cell(scene))
			await process_frame
			if scene.tool_mode == scene.Mode.BUILD:
				await _key(KEY_ESCAPE)
			continue
		var last: Button = _last_pick_row(scene)
		if last != null and id in ["h_lumber", "h_owner"]:  # 토빈은 건축소에: 새로 온 사람을
			for p: Dictionary in t.book.people:
				if int(p.get("work", 0)) == 0 and scene.picker.find_child("Pick_%d" % int(p.id), true, false) != null and String(p.name) != "토빈":
					last = scene.picker.find_child("Pick_%d" % int(p.id), true, false)
		if last != null:
			await _click(last.get_global_rect().get_center())
		elif id == "h_decide":
			await _click(guide.target.get_center())
			await create_timer(0.4).timeout
			if guide.find_target("WandererBack_*") == null and not _texts.has("flipped"):
				await _frames_n(3)
				_texts["flipped"] = guide._say_label.text
				await _snap("1_flipped")
		elif id == "h_gate" and not Rect2(0, 0, 1152, 648).has_point(guide.target.get_center()):
			scene.on_cell_clicked(t.map.bell_rect().position, MOUSE_BUTTON_LEFT)
		elif guide.target.size != Vector2.ZERO:
			if id == "h_ruin" and guide._say_label.text.contains("+"):  # [철거]를 켠 뒤: 나오는 것이 실제 값으로
				_texts["ruin"] = guide._say_label.text
				await _snap("1_ruin")
			await _click(guide.target.get_center())
		elif id in ["h_yard_up", "h_wood", "h_hut_up"]:
			_speeds[id] = scene.day_speed
			if id == "h_wood" and not _texts.has("wood"):
				_texts["wood"] = guide._say_label.text
	return seen


## 새벽 결산 창의 닫는 단추
func find_dawn(scene: Control) -> Button:
	var last: Button = null
	for b: Button in scene.report_box.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and not String(b.name).begins_with("Wanderer"):
			last = b
	return last


var _texts: Dictionary = {}
## 「농사」 고리를 따라 누른 자리
var _farm_path: Array = []
var _speeds: Dictionary = {}
var _talks: Array = []


func _frames_n(n: int) -> void:
	for i in n:
		await process_frame


func _open(gs: Node) -> Control:
	change_scene_to_file(gs.run_scene())
	await _frames_n(10)
	return current_scene


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	var scene: Control = await _open(gs)
	var t: TerritoryLogic = scene.terr
	var guide: TerritoryGuide = scene.guide_flow
	t.rules.suspicious_chance = 0.0
	print("[1일 낮]")
	_check(t.wood == t.rules.oath_start_wood, "새 이야기 · 시작 나무 %d" % t.wood)
	scene.talk.skip_to_end()
	await process_frame
	var yes: Button = _find_button(scene.talk, "안내 받기")
	await _click(yes.global_position + yes.size / 2.0)
	Engine.time_scale = 6.0
	var seen: Array[String] = await _follow(gs, scene, "h_hut_up")
	_check(seen == ["h_builder", "h_yard", "h_gate", "h_decide", "h_lumber", "h_yard_up", "h_ruin", "h_wood", "h_hut", "h_hut_up"], "차례: 토빈 → 벌목장 → 종 → 떠돌이 → 일꾼 → 짓는 모습 → 폐허 철거 → 나무 → 움막 → 짓는 모습 (%s)" % [seen])
	_check(String(_texts.get("flipped", "")).contains("함께 영지로"), "카드를 다 뒤집으면 대사가 바뀜 (%s)" % _texts.get("flipped"))
	_check(String(_texts.get("hold", "")).contains("Esc"), "짓기 도구를 쥐면 취소 방법 (%s)" % _texts.get("hold"))
	_check(String(_texts.get("ruin", "")).contains("나무 +") and (not t.clear_jobs.is_empty() or not t.cleared_ruins.is_empty()), "폐허 철거: 얻는 자원을 말하고 치울 곳으로 표시 (%s · 치운 폐허 %d)" % [_texts.get("ruin"), t.cleared_ruins.size()])
	_check(String(_texts.get("wood", "")).contains("/ 4"), "나무 모으는 중 몇 개인지 (%s)" % _texts.get("wood"))
	_check(_speeds == {"h_yard_up": 3, "h_wood": 3, "h_hut_up": 3}, "지켜보는 동안 저절로 3배속 (%s)" % _speeds)
	_check(t.buildings.any(func(b: Dictionary) -> bool: return b.id == "hovel" and int(b.days_left) == 0), "움막이 다 지어짐 (%02d:%02d)" % [t.minute / 60, t.minute % 60])
	_check(not _talks.has("LedgerTalk") and not t.audit.ledger_told, "1일엔 장부 이야기 없음")
	await _frames_n(3)
	var said: String = " ".join(gs.first_guide._dialog._lines) if gs.guide_busy() else ""
	_check(said.contains("제가 여쭙겠습니다") and not said.contains("갈림길") and scene.day_speed == 1, "18:00 전에는 나가라고 안 함 · 1배속으로 되돌림 (C-306)")
	gs.run.field_flags["dusk_auto"] = true  # 저절로 감기는 아래에서 따로 봄
	await _close_dialogs(gs)
	_check(not guide._leading_to_gate(), "갈림길 고리 없음")
	await _snap("1_gate")
	_check(gs.run.opening.current(false).id == "p_depart", "서장 1장 끝 (%s)" % gs.run.opening.current(false).id)
	# 낮 할 일을 다 한 뒤: 저절로 해 질 녘까지 감음 (한 번) → 18:00에 멈춤 (저절로 나가지 않음)
	var dusk_skip: Button = scene.hud.dusk_button
	gs.run.field_flags.erase("dusk_auto")
	await process_frame
	await process_frame
	_check(scene.to_dusk and dusk_skip.is_visible_in_tree() and dusk_skip.disabled and scene.day_speed == 1 and t.minute < t.rules.dusk_minute, "안내가 끝나면 저절로 저녁으로 (%02d:%02d)" % [6 + t.minute / 60, t.minute % 60])
	PortalSide.show_portal(scene)  # 창이 뜨면 (낮 사건 · 갈림길 …) 거기서 멈춤 → 닫으면 다시 누를 수 있음
	await _frames_n(2)
	var stopped_at: int = t.minute
	_check(not scene.to_dusk and stopped_at < t.rules.dusk_minute, "창이 뜨면 감기를 멈춤 (%02d:%02d)" % [6 + stopped_at / 60, stopped_at % 60])
	ConfirmBox.close_any()
	await _frames_n(2)
	_check(dusk_skip.is_visible_in_tree() and not dusk_skip.disabled, "창을 닫으면 다시 누를 수 있음")
	await _click(dusk_skip.global_position + dusk_skip.size / 2.0)
	_check(ConfirmBox.is_open() and not scene.to_dusk, "누르면 확인 창 (저절로 감는 것은 한 번뿐)")
	ConfirmBox.close_any()
	await _frames_n(2)
	EveningFlow.start_dusk_skip(scene)
	var mid_seen: bool = false
	for i in 900:
		await process_frame
		if scene.to_dusk and t.minute > stopped_at + 30 and t.minute < t.rules.dusk_minute:
			mid_seen = true
		if t.dusk_day == t.day:
			break
	_check(mid_seen and t.dusk_day == t.day and t.minute == t.rules.dusk_minute and not scene.to_dusk and not scene.day_done and not scene.leaving and not scene.portal_after_report,
		"감아서 18:00에 멈춤 · 저절로 나가지 않음 (%02d:%02d · 사이 시각을 거침 %s)" % [6 + t.minute / 60, t.minute % 60, mid_seen])
	await _frames_n(2)
	_check(not dusk_skip.visible, "18:00 뒤에는 버튼 없음")
	print("[2일 낮]")
	gs.first_guide.clear()
	scene.fast_to_dusk()
	for i in 600:
		await process_frame
		if gs.guide_busy():
			await _close_dialogs(gs)
		if ConfirmBox.is_open():
			break
	_check(ConfirmBox.is_open() and ConfirmBox.current.yes_button == null and not ConfirmBox.current.no_button.visible and ConfirmBox.current.find_child("Alibi_sick", true, false) != null and not EveningFlow.can_skip_to_dawn(scene), "1일 18:00: 나가는 것만 (쉬기 · 새벽까지 없음, C-306)")
	await _snap("1_depart")
	var still: Array[float] = [scene.minute, scene.people.time, scene.people._work_time]
	await create_timer(1.0).timeout
	_check(scene.day_speed > 0 and still == ([scene.minute, scene.people.time, scene.people._work_time] as Array[float]), "나가는 선택지가 떠 있는 동안 시계 · 사람 몸짓이 멈춤")
	var went: Array[int] = []  # 저절로 뜨는 창이라 Esc · 창 밖 클릭으로는 안 나감 (버튼만)
	ConfirmBox.current.when_no = func() -> void: went.append(1)
	var esc_key := InputEventKey.new()
	esc_key.keycode = KEY_ESCAPE
	esc_key.physical_keycode = KEY_ESCAPE
	esc_key.pressed = true
	root.push_input(esc_key)
	await _click(Vector2(20, 20))
	await _frames_n(2)
	_check(ConfirmBox.is_open() and went.is_empty() and current_scene == scene, "1일 18:00: Esc · 창 밖 클릭으로는 안 나감 (버튼으로만)")
	ConfirmBox.close_any()
	await _frames_n(2)
	_check(not ConfirmBox.is_open() and went.is_empty() and current_scene == scene, "다른 창이 밀어내도 출발하지 않음")
	_check(scene.people.time > still[1], "창이 닫히면 사람이 다시 움직임")
	print("  해 질 녘 나무 %d · 빵 %d · 굶음 %d" % [t.wood, t.logistics.stock("food"), t.kitchen.missed])
	Engine.time_scale = 1.0
	EveningFlow.leave_by_gate(scene, false)
	await _frames_n(12)  # 밤 지도 (전투는 ui_oath_click이 봄): 서약까지 끝낸 것으로 하고 귀환
	await _close_dialogs(gs)
	_check(current_scene.goal_site() == "w_t1" and String(current_scene.quest_rows()[0].at) == "w_t1", "1일 밤 출발 직후: 오늘의 목표 고리 · 할 일 ★ 줄이 서 1칸 늑대를 가리킴 (%s)" % current_scene.goal_site())
	for flag: String in ["opening:p_wolves", "clue:west_tutorial:1", "clue:west_tutorial:2", "clue:west_tutorial:3", "opening:p_howl", "seen:p_howl"]:
		gs.night_map.flags[flag] = true
	gs.run.opening.tick({"night": gs.night_map})
	gs.run.rescue_log.oath_scenes.clear()
	current_scene._after_action()
	gs.night_map.go_home()
	current_scene._after_action()
	Engine.time_scale = 1.0
	for i in 400:
		await process_frame
		if current_scene != null and current_scene.scene_file_path.contains("reward"):
			break
	await _close_dialogs(gs)
	_check(current_scene.name == "RewardScene" or current_scene.scene_file_path.contains("reward"), "귀환 화면 (%s)" % current_scene.scene_file_path)
	await _snap("1_reward")
	Engine.time_scale = 6.0
	var go: Button = _find_button(current_scene, "새벽")
	await _click(go.get_global_rect().get_center())
	await _frames_n(6)
	_check(current_scene.scene_file_path.contains("territory"), "새벽 영지로")
	_talks.clear()
	scene = await _open(gs)
	t = scene.terr
	guide = scene.guide_flow
	_check(t.day == 2 and t.minute < 60, "2일 06:00 (%d분)" % t.minute)
	print("  %d일 아침 나무 %d" % [t.day, t.wood])
	_check(gs.run.opening.is_done("p_return1") and not gs.run.opening.is_done("p_canteen"), "2일 아침: 할 일은 식당부터 (%s)" % gs.run.opening.current(false).id)
	seen = await _follow(gs, scene, "h_canteen_up")
	_check(seen == ["h_canteen", "h_owner", "h_storage", "h_canteen_up"], "식당 → 요리사 → 창고 → 식당 짓는 모습 (%s)" % [seen])
	_check(gs.run.opening.chapter_shown == 3 and not _talks.has("LedgerTalk"), "2일에는 장 제목만, 장부 이야기는 3일 (%s)" % [_talks])
	_check(_talks.has("coffin") and t.research.open and (t.research.current == "farming" or t.research.done.has("farming")) and gs.run.opening.is_done("p_farm"), "창고 뒤 「관과 책상」 → 고리만 따라 눌러 농사 연구 (%s %s)" % [_talks, _farm_path])
	_check(gs.run.opening.current(false).id == "p_beds" and not t.buildings.any(func(b: Dictionary) -> bool: return b.id == "farm"), "농사 다음은 누울 자리 · 농장 짓기는 안 시킴 (%s)" % gs.run.opening.current(false).id)
	print("  창고 놓은 때 %02d:%02d 나무 %d" % [t.minute / 60, t.minute % 60, t.wood])
	for i in 20:
		if gs.guide_busy():
			break
		await process_frame
	said = " ".join(gs.first_guide._dialog._lines) if gs.guide_busy() else ""
	_check(said.contains("제가 여쭙겠습니다") and not said.contains("갈림길"), "2일 할 일이 끝나도 18:00 전에는 나가라고 안 함 (%s)" % said.left(40))
	await _close_dialogs(gs)
	print("[2일 낮: 누울 자리]")
	for i in 900:
		if gs.guide_busy():
			await _close_dialogs(gs)
		if _heard.contains("하나만 더"):
			break
		await process_frame
	print("  지금 줄: %s · 고리 %s · 말함 %s · 꼭 %s · 창 %s" % [gs.run.opening.line(false), gs.first_guide.ringing(), scene._opening_said, scene.guide_flow.hard_active(), scene.windows_up()])
	_check(_heard.contains("하나만 더") and gs.run.opening.line(false).contains("누울 자리"), "세바스 · 할 일 줄: 누울 자리")
	await _close_dialogs(gs)
	var beds_short: int = OpeningQuest.BEDS_GOAL - t.housing()
	t.gain("wood", maxi(int(t.build_cost("hovel").get("wood", 0)) * beds_short - t.wood, 0))  # 나무가 모이기를 기다리지 않음
	for y in range(0, 60, 3):
		for x in range(0, 96, 3):
			if beds_short > 0 and t.place_block_reason("hovel", Vector2i(x, y)) == "" and t.place("hovel", Vector2i(x, y)):
				beds_short -= 1
	for i in 240:
		if gs.run.opening.is_done("p_beds"):
			break
		await process_frame
	_check(beds_short == 0 and gs.run.opening.is_done("p_beds") and gs.run.opening.current(false).id == "p_bellows", "움막을 더 놓으면 (공사 중) 누울 자리 끝 · 다음은 식은 화덕 (남은 %d칸 · %s)" % [beds_short, gs.run.opening.current(false).id])
	t.research.advance(t, 999.0)  # 「농사」가 끝난 뒤
	await _frames_n(6)
	_check(t.unlocks.is_open("farm"), "「농사」 끝 → 농장이 열림")
	var lab_path: Array[Vector2] = []
	for i in 60:
		if t.research.current == "bellows":
			break
		if gs.guide_busy():
			await _close_dialogs(gs)
		elif gs.first_guide.ringing() and gs.first_guide.ring_rect().size != Vector2.ZERO:
			await create_timer(0.4 * Engine.time_scale).timeout
			lab_path.append(gs.first_guide.ring_rect().get_center().round())
			await _click(lab_path[-1])
		await _frames_n(4)
	_check(t.research.current == "bellows", "고리만 따라 눌러 「대장간 불 피우기」 시작 %s" % [lab_path])
	if is_instance_valid(scene.research_screen):
		scene.research_screen.close()
		await _frames_n(6)
	if scene.in_cellar:
		scene.leave_cellar()
		await _frames_n(6)
	for i in 240:
		if gs.run.opening.is_done("p_bellows"):
			break
		await process_frame
	_check(gs.run.opening.is_done("p_bellows") and gs.run.opening.current(false).id == "p_depart2", "시작만 하면 끝 · 다음은 해 질 녘 (%s)" % gs.run.opening.line(false))
	await _close_dialogs(gs)
	await _frames_n(40)
	_check(gs.run.field_flags.has(NightMapLogic.READY_FLAG), "송곳니 굴이 열림")
	print("[3일 낮: 칙령 끼우기]")
	for s: Dictionary in OpeningQuest.steps():
		if int(s.chapter) <= 4 and not gs.run.opening.done.has(String(s.id)):
			gs.run.opening.done.append(String(s.id))
	gs.run.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	gs.run.spoils.opening_spoils = true
	var entry: String = String(gs.run.spoils.make_spoils_offer()[0].entry)
	var skip_gold: int = t.gold
	gs.run.spoils.skip_edict()
	_check(not gs.run.spoils.can_skip_spoils() and t.gold == skip_gold and gs.run.spoils.opening_spoils and gs.run.spoils.edict_offer.has(entry), "서장 첫 전리품은 건너뛸 수 없음 (금화 %d)" % t.gold)
	gs.run.spoils.pick_spoil(entry)
	t.unlocks.opened.erase("farm")  # 연구 「농사」가 덜 끝난 것으로: 농장 단계가 열어 줘야 함 (C-285)
	t.research.done.erase("farming")
	_check(gs.run.spoils.edicts.is_empty() and gs.run.spoils.edict_set.drawer.size() == 1, "첫 칙령은 서랍에 (%s)" % [gs.run.spoils.edict_set.drawer])
	gs.first_guide.clear()
	gs.run.opening.chapter_shown = 5
	scene._opening_said = ""
	Engine.time_scale = 1.0
	for i in 900:
		await process_frame
		if gs.guide_busy():
			said = " ".join(gs.first_guide._dialog._lines)
			await _close_dialogs(gs)
			if said.contains("왼쪽 위"):
				break
	_check(said.contains("왼쪽 위") and scene.lord_menu.window.visible and scene.lord_menu.current == "edicts", "세바스: 칙령이 있는 곳 → 칙령 창을 같이 엶 (C-306) (%s)" % said.left(60))
	var path: Array[String] = []
	for i in 6:
		await create_timer(0.5).timeout
		if not gs.run.spoils.edicts.is_empty():
			break
		var r: Rect2 = gs.first_guide.ring_rect()
		path.append(str(r.get_center().round()))
		await _snap("3_edict_%d" % i)
		await _click(r.get_center())
	_check(gs.run.spoils.edicts.size() == 1, "고리만 따라 눌러 칙령을 끼움 (%s)" % [path])
	await create_timer(0.8).timeout
	said = " ".join(gs.first_guide._dialog._lines) if gs.guide_busy() else ""
	_check(said.contains("하루에 한 장만") and said.contains("같은 무늬"), "끼우면 바꾸는 법 · 무늬 말 (%s)" % said.left(40))
	await _close_dialogs(gs)
	await create_timer(0.8).timeout
	_check(gs.run.opening.is_done("p_edict") and not gs.first_guide.ringing(), "끼우면 단계 끝 · 고리 사라짐")
	print("[3일 낮 → 4일 아침: 뿌릴 땅]")
	_check(gs.run.opening.current(false).id == "p_smithy", "3일의 다음 할 일 = 대장간 (농장은 아직)")
	gs.run.opening.done.append_array(["p_smithy", "p_necklace"])
	_check(gs.run.opening.current(false).is_empty(), "목걸이까지 하면 3일 낮은 끝")
	t.day = gs.run.rescue_log.story_date(4)  # 이야기가 밀린 판이면 그만큼 뒤
	t.audit.envoy_choice = "polite"
	t.audit.ledger_told = true  # 「장부에 오르기」 대화는 ui_gate_click에서
	_check(gs.run.opening.current(false).get("id", "") == "p_field", "다음 할 일 = 농장 (%d일 · %s)" % [t.day, gs.run.opening.current(false).get("id", "없음")])
	scene.lord_menu.close()
	said = ""
	for i in 600:
		await process_frame
		if gs.guide_busy():
			said = " ".join(gs.first_guide._dialog._lines)
			await _close_dialogs(gs)
			if said.contains("뿌릴 땅"):
				break
	_check(said.contains("뿌릴 땅") and gs.first_guide.ringing() and t.unlocks.opened.has("farm"), "세바스 · 고리 · 연구가 덜 끝났어도 농장이 열림 (%s)" % said.left(50))
	path.clear()
	for i in 10:
		await create_timer(0.4).timeout
		if gs.run.opening.is_done("p_field"):
			break
		if scene.tool_mode == scene.Mode.BUILD:
			await create_timer(1.2).timeout  # 자리를 고르는 동안 고리가 안 끝나야 함
			_check(gs.first_guide.ringing() and not Rect2(0, 0, 1152, 648).intersects(gs.first_guide.ring_rect()), "자리를 고르는 동안 고리는 안 보이지만 안 끝남")
			t.wood = maxi(t.wood, 20)
			var spot := Vector2i(999, 999)  # 성에서 가장 가까운 빈 땅에 놓고 화면을 그리로
			for y in range(-40, 40):
				for x in range(-40, 40):
					var c := Vector2i(t.castle_center()) + Vector2i(x, y)
					if (Vector2(c) - t.castle_center()).length() < (Vector2(spot) - t.castle_center()).length() and t.place_block_reason("farm", c) == "":
						spot = c
			scene.on_cell_clicked(spot, MOUSE_BUTTON_LEFT)
			scene.set_mode(scene.Mode.SELECT)
			scene.grid_view.focus_cell(Vector2(spot) + Vector2(3, 3))
			path.append("place")
			continue
		var at: Rect2 = gs.first_guide.ring_rect()
		path.append(str(at.get_center().round()))
		await _snap("3_field_%d" % i)
		if scene.picker.visible:  # 목록 전체에 고리: 고를 수 있는 첫 줄
			var rows: Array = scene.picker.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and at.encloses(b.get_global_rect()))
			await _click((rows[0] as Button).get_global_rect().get_center() if not rows.is_empty() else at.get_center())
		else:
			await _click(at.get_center())
	_check(gs.run.opening.is_done("p_field"), "고리만 따라 농장을 놓고 한 명 앉힘 (%s)" % [path])
	Engine.time_scale = 1.0
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
