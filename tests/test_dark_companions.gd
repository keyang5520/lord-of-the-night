extends SceneTree
## 새 전투 동료 구조 · 승급 · 사연 퀘스트 (C-203 단계 3-나, 4-1 ~ 4-3 · 4-6). 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_companions.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)
const ACT1: Array[String] = ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]

var _failures: int = 0


func _init() -> void:
	_run("데이터: 1막 다섯 · 합류 ★ · 사연 7 · 사연 무대 7", _test_data)
	_run("밤 동료는 이름 있는 다섯만: 무작위 경로에 모험가가 안 나옴 · 관리인은 나옴", _test_named_only)
	_run("영입 쪽지: 다섯만 걸림 · 브란 쪽지 (길드를 지으면) · 메인 보상 후보", _test_notes)
	_run("함께 이긴 횟수 → 사연이 열림 → 낮 준비 → 밤 전투 → 승급 (★1 → ★2)", _test_story_flow)
	_run("★3 사연: 갈래 선택 · 곁들인 값 · 새벽 승급 · 저장 왕복", _test_star3)
	_run("사연 7의 흐름: 열림 조건 · 준비 · 무대 · 선택", _test_all_stories)
	_run("★3 갈래 10 (전투)", _test_branches)
	_run("사연 무대의 특별 규칙: 덫 밑 그늘 · 거미줄 · 장막이 안 통하는 불", _test_stage_flags)
	_run("이름 부르기 (C-223): 다섯 · 헛부름 · 한 번 · 못 부르는 때 · 웨이브마다", _test_call)
	_run("부를 만한 순간 (C-223): 다섯 · 대기 · 하나만 · 서장", _test_call_hint)
	_run("다친 채 돌아온 동료 (C-263): 피로 · 다음 밤 시작 HP · 쉬기 · 저장", _test_wounds)
	_run("밤에 나갔다 온 동료 (게임 순서 그대로): 하루 닫기 → 출발 → 전투 → 귀환 → 낮", _test_night_order)
	_run("초반 부상 완화 · 내보내기 없음 · 옛 저장의 무작위 동료", _test_misc)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _new_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 11
	run.start()
	run.opening.skip()
	run.prologue = false
	run.territory.rules.act1_last_star = 3  # 1막에서는 닫아 둔 승급 사연 (2막)을 열어 검사
	return run


func _build(run: RunState, id: String, level: int = 1) -> void:
	run.territory.buildings.append({"id": id, "days_left": 0, "level": level, "uid": 9000 + run.territory.buildings.size(), "pos": Vector2i(0, 0), "assigned": ""})


func _join(run: RunState, named: String) -> String:
	var data: RescueData = RescueData.of(named)
	return run.add_hunter(data.join_star, data.job, data.display_name, named)


func _test_data() -> void:
	var act1: Array[String] = []
	var later: int = 0
	for file_name in DirAccess.get_files_at("res://data/rescues/"):
		var r: RescueData = load("res://data/rescues/" + file_name.trim_suffix(".remap")) as RescueData
		if r == null or r.kind != "hunter":
			continue
		if r.act == 1:
			act1.append(r.id)
		else:
			later += 1
	act1.sort()
	var want: Array[String] = ACT1.duplicate()
	want.sort()
	_check(act1 == want and later == 8, "hunters.csv act 열: 1막 = 하겐 · 브란 · 세라 · 카스 · 엘린 (나머지 %d명은 뒤 막 · 예비)" % later)
	_check(RescueData.of("h_brann").join_star == 2 and RescueData.of("h_sera").join_star == 2 and RescueData.of("h_kas").join_star == 2 and RescueData.of("h_elin").join_star == 2, "합류 ★: 넷 다 2")
	_check(RescueData.of("h_bram").join_star == 2 and OpeningQuest.BRAM_STAR == 2, "하겐은 지금 게임 값 ★2 그대로 (C-203 표의 ★1과 다름 → 물어볼 것)")
	var stories: Array[StoryData] = StoryQuests.all()
	_check(stories.size() == 7, "사연 7개")
	var bad: PackedStringArray = []
	var to3: int = 0
	for s in stories:
		to3 += 1 if s.to_star == 3 else 0
		if not ACT1.has(s.hunter) or DarkStageData.find(s.stage) == null or s.enemies.is_empty() or s.prep == "" or s.title == "" or (s.to_star == 3) != s.has_choice():
			bad.append(s.id)
	_check(bad.is_empty() and to3 == 5, "사연마다 동료 · 무대 · 적 · 낮 준비 · 제목이 있고, ★3 사연 다섯만 선택이 있음 %s" % ", ".join(bad))
	_check(DarkStageData.pick("west", "beast", 1) != "" and not DarkStageData.pick("west", "beast", 1).begins_with("story_") and not DarkStageData.pick("south", "ruin", 3).begins_with("story_"), "사연 무대는 보통 전투에 안 뽑힘")


func _test_named_only() -> void:
	var run: RunState = _new_run()
	_build(run, "hunters_guild", 3)
	var t: TerritoryLogic = run.territory
	# 성문 면접
	var hunters: int = 0
	var people: int = 0
	for i in 60:
		t.day = 9 + i
		t.rng.seed = i + 1
		for a: Dictionary in t.gate.open_today():
			hunters += 1 if String(a.get("kind", "")) == "hunter" else 0
			people += 1
	_check(hunters == 0, "성문 면접: 모험가 지원자가 안 나옴 (60일 · 그날 성문에 선 사람 %d명 가운데 0)" % people)
	# 옛 저장에 남은 모험가 도착 → 관리인으로
	t.arrivals.clear()
	t.arrivals.append({"type": "hunter", "star": 2, "why": "길 잃은 사람"})
	var before_h: int = run.hunter_list.size()
	var before_s: int = run.sup_list.size()
	var report: Array[String] = []
	run.take_arrivals(report)
	_check(run.hunter_list.size() == before_h and run.sup_list.size() == before_s + 1, "남아 있던 모험가 도착은 관리인으로 들어옴 (%s)" % (report[0] if not report.is_empty() else ""))


func _test_notes() -> void:
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	var board: QuestBoard = t.quest_board
	board.built_before = true  # 영주 집에 붙은 게시판 (C-336)
	t.day = 5
	var stars: Array = QuestBoard.STAGE_STARS[0]
	var offered: Array[String] = []
	for q: QuestData in QuestBoard.all():
		if q.kind == "recruit" and board._recruit_can_offer(q, QuestBoard.STAGE_STARS[3]):
			offered.append(q.id)
	var stage_now: int = board.recruit_stage()
	var hunters_offered: Array = offered.filter(func(id: String) -> bool: return String(QuestBoard.recruit_info(QuestBoard.data(id)).kind) == "hunter")
	_check(hunters_offered.all(func(id: String) -> bool: return ACT1.has(String(QuestBoard.recruit_info(QuestBoard.data(id)).named))), "걸릴 수 있는 동료 쪽지는 1막 다섯뿐 (단계 %d: %s)" % [stage_now, ", ".join(PackedStringArray(hunters_offered))])
	_check(not board._recruit_can_offer(QuestBoard.data("rc_debt_archer"), stars) and not board._recruit_can_offer(QuestBoard.data("rc_h_odo"), QuestBoard.STAGE_STARS[3]) and not board._recruit_can_offer(QuestBoard.data("rc_h_hargan"), QuestBoard.STAGE_STARS[3]),
			"무작위 동료 (빚진 활잡이) · 뒤 막 동료 (오도 · 그림발트) 쪽지는 안 걸림")
	_check(board._recruit_can_offer(QuestBoard.data("rc_miller"), stars), "관리인 쪽지 (쫓겨난 방앗간 일꾼)는 그대로 걸림")
	var tamer: QuestData = QuestBoard.data("rc_tamer")
	var stage_was: Callable = board.stage_of
	board.stage_of = func() -> int: return 1  # 쪽지는 단계 1부터
	t.unlocks.start_new()
	var before: bool = board._recruit_can_offer(tamer, [3])
	t.unlocks.opened["hunting_lodge"] = true
	_check(not before and board._recruit_can_offer(tamer, [3]), "은퇴한 조련사는 사냥막이 열린 뒤에만")
	board.stage_of = stage_was
	_check(int(QuestBoard.recruit_info(QuestBoard.data("rc_h_brann")).star) == 2 and int(QuestBoard.recruit_info(QuestBoard.data("rc_h_sera")).star) == 2, "쪽지의 ★ = 합류 ★ (브란 2 · 세라 2)")
	# 메인 보상 후보
	var picks2: Array[String] = run.quests._recruit_picks({"recruit_pick": ["rc_tax_officer", "rc_cook", "rc_h_sera"]})
	var picks4: Array[String] = run.quests._recruit_picks({"recruit_pick": ["rc_h_brann", "rc_h_grey", "rc_h_elin"]})
	_check(picks4.all(func(id: String) -> bool:
		var info: Dictionary = QuestBoard.recruit_info(QuestBoard.data(id))
		return String(info.kind) == "sup" or ACT1.has(String(info.named))), "빈 칸은 관리인으로 채움")


func _win(run: RunState, ids: Array, n: int = 1) -> void:
	for i in n:
		run.stories.note_victory(ids)


func _test_story_flow() -> void:
	var run: RunState = _new_run()
	_build(run, "hunters_guild", 3)
	var brann: String = _join(run, "h_brann")
	var bram: String = _join(run, "h_bram")
	_check(int(run.hunter(brann).star) == 2 and int(run.hunter(bram).star) == 2, "브란 · 하겐 ★2로 합류")
	run.hunter(brann)["star"] = 1  # ★1 → ★2 사연 검사
	# 실제 전투 기록으로 세는지
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var logic: DarkBattleLogic = run.instant_battle(enc, 3) as DarkBattleLogic
	run.record_battle(logic, enc)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and run.stories.wins_of("h_brann") == 1 and run.stories.wins_of("h_bram") == 1, "이긴 전투에 나간 동료마다 함께 이긴 횟수 +1")
	_win(run, [brann], 2)
	_check(run.stories.status("st_brann_1") == "" and run.stories.wins_of("h_brann") == 3, "3번: 아직 안 열림")
	_win(run, [brann])
	_check(run.stories.status("st_brann_1") == StoryQuests.OPEN and not run.stories.news.is_empty(), "4번: 사연 「거미줄 값」이 열림 + 세바스 한 줄")
	_check(run.stories.status("st_bram_1") == "", "하겐은 ★2로 합류해 ★1 → ★2 사연 「옛 사냥터」이 안 열림")
	var row: Dictionary = run.stories.journal()[0]
	_check(String(row.title).begins_with("✦ 👤 사연 · 브란") and String(row.line).begins_with("낮 준비"), "일지: %s — %s" % [String(row.title), String(row.line)])
	_check(run.stories.night_pins().is_empty(), "낮 준비 전에는 밤 지도에 사연 자리가 없음")
	# 낮 준비
	run.territory.steel = 0
	_check(run.stories.prep_block("st_brann_1") != "" and not run.stories.do_prep("st_brann_1"), "재료가 모자라면 준비 못 함 (%s)" % run.stories.prep_block("st_brann_1"))
	run.territory.logistics.put_item("steel", 5) if run.territory.amount_of("steel") < 3 else null
	run.territory.gain("gold", 100)
	var steel: int = run.territory.amount_of("steel")
	var gold: int = run.territory.amount_of("gold")
	_check(run.stories.do_prep("st_brann_1") and run.territory.amount_of("steel") == steel - 3 and run.territory.amount_of("gold") == gold - 30 and run.stories.status("st_brann_1") == StoryQuests.READY, "준비: 강철 3 · 금화 30을 치름")
	# 밤 지도 자리
	run.party_pick.erase(brann)
	run.party_out.append(brann)
	if run.tonight_party_ids().has(brann):
		_check(true, "(파티 칸 규칙상 브란이 그대로 파티)")
	else:
		_check(run.stories.night_pins().is_empty(), "그 동료가 파티에 없으면 사연 자리가 안 놓임")
	run.party_out.erase(brann)
	run._party_join(brann)
	var pins: Array[Dictionary] = run.stories.night_pins()
	_check(pins.size() == 1 and String(pins[0].stage) == "story_brann_1" and String(pins[0].realm) == "west" and int(pins[0].band) == 1, "파티에 있으면 사연 자리 하나 (서쪽 1띠 · 무대 story_brann_1)")
	run.night_index = 4
	var night: NightMapLogic = run.make_night_map()
	var at: String = ""
	for site: String in night.pins:
		if (night.pins[site] as Dictionary).has("dark_stage"):
			at = site
	_check(at != "" and night.site_realm(at) == "west" and String(night.recruit_points.get(at, "")) == "story:st_brann_1", "밤 지도에 사연 핀 (%s) · 서쪽" % at)
	if at == "":
		return
	var pin: Dictionary = night.pins[at]
	_check(String(pin.title).contains("사연") and not night.can_instant(pin) and night.fight.pin_enemies(pin).size() == 5, "핀: 「%s」 · 즉결 잠김 · 거미 5" % String(pin.title))
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.site = at
	night.site_work.act("fight")
	_check(not asks.is_empty() and String(asks[0].get("dark_stage", "")) == "story_brann_1", "전투 요청에 사연 무대가 실림")
	if asks.is_empty():
		return
	var story_enc: EncounterData = run.night_encounter(asks[0])
	_check(story_enc.stage == "story_brann_1" and story_enc.no_enrage, "전투 데이터: 무대 story_brann_1 · 새벽빛 없음")
	var battle := run.battle_of(story_enc)
	_check(battle.stage.id == "story_brann_1" and battle.no_dawn and not battle.stage.web_spots.is_empty(), "전투가 그 무대로 열림 (거미줄 구역 있음)")
	# 이김 → 새벽 승급
	var got: Array[String] = []
	night.recruited.connect(func(id: String) -> void: got.append(id))
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(got == (["story:st_brann_1"] as Array[String]), "이기면 밤 지도가 사연 승리를 알림")
	run.rescue_log.on_rescued("story:st_brann_1")
	_check(run.stories.status("st_brann_1") == StoryQuests.PROMOTE and run.stories.choice_pending() == "", "★2 사연은 선택 없이 새벽 승급 대기")
	var notes: Array[String] = []
	run._story_dawn(notes)
	_check(int(run.hunter(brann).star) == 2 and run.stories.status("st_brann_1") == StoryQuests.DONE and notes.any(func(n: String) -> bool: return n.contains("브란 승급")), "다음 새벽: 브란 ★2 (%s)" % (notes[0] if not notes.is_empty() else ""))
	_check(Units.of(brann).star == 2, "전투 유닛에도 ★2 (재주 값 · 능력치 배율이 ★2로)")
	# 지면 자리가 남음
	var run2: RunState = _new_run()
	_build(run2, "hunters_guild", 3)
	var b2: String = _join(run2, "h_brann")
	run2.hunter(b2)["star"] = 1
	_win(run2, [b2], 4)
	run2.stories.state["st_brann_1"] = StoryQuests.READY
	_check(run2.stories.night_pins().size() == 1 and run2.stories.status("st_brann_1") == StoryQuests.READY, "져서 쫓겨 와도 (on_won이 안 불림) 사연 자리는 남아 다시 갈 수 있음")


func _test_star3() -> void:
	var run: RunState = _new_run()
	_build(run, "hunters_guild", 3)
	var sera: String = _join(run, "h_sera")
	run.levels[sera] = 5
	_win(run, [sera], 5)
	_check(run.stories.status("st_sera") == "", "함께 이긴 5번이어도 동료 6레벨 전에는 안 열림")
	run.levels[sera] = 6
	run.stories.check_open()
	_check(run.stories.status("st_sera") == StoryQuests.OPEN and run.stories.need_wins(StoryQuests.find("st_sera")) == 5, "★2로 합류한 동료: 5번 + 6레벨에 ★3 사연이 열림")
	var brann: String = _join(run, "h_brann")
	run.levels[brann] = 6
	run.hunter(brann)["star"] = 2
	_win(run, [brann], 4)
	_check(run.stories.status("st_brann_2") == "" and run.stories.need_wins(StoryQuests.find("st_brann_2")) == 5, "4번: 아직 안 열림")
	_win(run, [brann])
	_check(run.stories.status("st_brann_2") == StoryQuests.OPEN, "5번: 「팔린 칼」이 열림")
	run.territory.logistics.put_item("steel", 10)
	_check(run.stories.do_prep("st_sera"), "낮 준비")
	run.rescue_log.on_rescued("story:st_sera")
	_check(run.stories.status("st_sera") == StoryQuests.WON and run.stories.choice_pending() == "st_sera", "★3 사연은 이긴 뒤 선택을 기다림")
	var notes: Array[String] = []
	run._story_dawn(notes)
	_check(int(run.hunter(sera).star) == 2 and notes.any(func(n: String) -> bool: return n.contains("정하셔야")), "안 고르면 승급 안 됨 + 세바스가 알림")
	# 저장 왕복 (선택 대기 중)
	var loaded: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(loaded.stories.status("st_sera") == StoryQuests.WON and loaded.stories.wins_of("h_sera") == 5 and loaded.stories.status("st_brann_2") == StoryQuests.OPEN, "저장 왕복: 함께 이긴 횟수 · 사연 상태")
	var gold: int = loaded.territory.amount_of("gold")
	var sus: int = loaded.territory.suspicion
	var lines: PackedStringArray = loaded.stories.choose("st_sera", "b")
	_check(loaded.territory.amount_of("gold") == gold + 120 and loaded.territory.suspicion == sus + 5 and lines.size() >= 3, "「현상금을 받는다」: 금화 +120 · 의심 +5 (%s)" % " / ".join(lines))
	_check(loaded.stories.choose("st_sera", "a").is_empty(), "한 번 정하면 못 바꿈")
	notes.clear()
	loaded._story_dawn(notes)
	var sera2: Dictionary = loaded.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.named) == "h_sera")[0]
	_check(int(sera2.star) == 3 and String(sera2.branch) == "b" and Units.of(String(sera2.id)).talent_branch == "b", "새벽: 세라 ★3 · 갈래 나 (정확한 셈)")
	var again: RunState = RunState.from_dict(loaded.plan, loaded.to_dict())
	var sera3: Dictionary = again.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.named) == "h_sera")[0]
	_check(int(sera3.star) == 3 and String(sera3.get("branch", "")) == "b" and Units.of(String(sera3.id)).talent_branch == "b" and again.stories.status("st_sera") == StoryQuests.DONE, "저장 왕복: ★3 · 갈래가 남음")
	var enc: EncounterData = again.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var logic := again.battle_of(enc)
	var unit: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.talent == "torch_shot")[0]
	_check(unit.talent_branch == "b" and unit.talent_star == 2, "전투의 세라: 재주 ★2 값 + 갈래 나")
	# 서 분노 쪽 선택
	var run2: RunState = _new_run()
	_build(run2, "hunters_guild", 3)
	_join(run2, "h_sera")
	run2.stories.state["st_sera"] = StoryQuests.WON
	run2.stories.choose("st_sera", "a")


func _test_all_stories() -> void:
	for story in StoryQuests.all():
		var run: RunState = _new_run()
		_build(run, "hunters_guild", 3)
		_build(run, "training_yard", 1)
		_build(run, "hunting_lodge", 2)
		var hid: String = _join(run, story.hunter)
		run.hunter(hid)["star"] = story.to_star - 1
		run.levels[hid] = 8
		_win(run, [hid], run.stories.need_wins(story))
		var opened: bool = run.stories.status(story.id) == StoryQuests.OPEN
		run.territory.gain("gold", 500)
		run.territory.logistics.put_item("steel", 10)
		run.territory.logistics.put_item("meat", 10)
		run.territory.items["herb"] = 10
		var prepped: bool = run.stories.do_prep(story.id)
		var pins: Array[Dictionary] = run.stories.night_pins()
		run.rescue_log.on_rescued("story:" + story.id)
		var chose: bool = true
		if story.has_choice():
			chose = run.stories.choice_pending() == story.id and not run.stories.choose(story.id, "a").is_empty()
		var notes: Array[String] = []
		run._story_dawn(notes)
		_check(opened and prepped and pins.size() == 1 and chose and int(run.hunter(hid).star) == story.to_star and (not story.has_choice() or String(run.hunter(hid).get("branch", "")) == "a"),
				"%s 「%s」: 열림 %s · 준비 %s · 자리 %d · 선택 %s → ★%d" % [story.hunter, story.title, opened, prepped, pins.size(), chose, int(run.hunter(hid).star)])
		# 전투가 그 무대 · 그 적으로 열리고 끝까지 돎
		var enc: EncounterData = run.night_encounter({"enemies": Array(story.enemies), "enemy_level": 6, "initiative": EncounterData.Initiative.PLAYER_FIRST, "dark_kind": "night", "dark_stage": story.stage})
		var logic := run.battle_of(enc)
		logic.rng.seed = 1
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end(240.0)
		var foes_n: int = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E).size()
		_check(logic.stage.id == story.stage and foes_n == story.enemies.size(), "  … 전투: 무대 %s (%s) · 적 %d (%d) · 240초 안에 에러 없이 돎 (%s)" % [story.stage, logic.stage.id, story.enemies.size(), foes_n, logic.result_title() if logic.is_over() else "진행 중"])


# ── 전투 쪽 ───────────────────────────────────────────

func _dark() -> DarkRules:
	var d: DarkRules = DarkRules.kept().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
	d.spawn_jitter = 0.0
	d.attack_start_jitter = 0.0
	d.unnoticed_seconds = 0.0
	d.talent_start_ratio = 0.0
	return d


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	for key: String in props:
		d.set(key, props[key])
	return d


func _man(unit_name: String, hp: int = 1000, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"humanoid": true, "faction": "bandit", "speed": 0.001}
	base.merge(props, true)
	return _data(unit_name, hp, 10, base)


func _ally_data(talent: String, branch: String, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"talent": talent, "talent_branch": branch, "star": 3 if branch != "" else 2, "speed": 0.001}
	base.merge(props, true)
	return _data("동료", 500, 20, base)


func _logic(allies: Array, enemies: Array, stage: String = "") -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true})]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = 10
	enc.stage = stage
	enc.no_enrage = true
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[i]


func _ally(logic: DarkBattleLogic, i: int = 0) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == P)[i]


func _test_branches() -> void:
	_check(DarkTypes.branch_name("trap", "a") == "길들인 이빨" and DarkTypes.branch_name("aid", "b") == "살아 계시죠" and DarkTypes.BRANCH_NAMES.size() == 5, "갈래 이름 10 (재주 5 × 가 · 나)")
	var plain := _logic([_ally_data("trap", "", {"star": 2})], [_man("도적")])
	_check(_ally(plain).talent_branch == "" and _ally(plain).talent_star == 2, "★2는 갈래 없음")
	# 하겐 가: 길들인 이빨
	var tame := _logic([_ally_data("trap", "a")], [_man("도적")])
	var foe: DarkUnit = _foe(tame, 0)
	foe.pos = FIRE + Vector2(-140, 0)
	tame.traps.append({"pos": foe.pos, "root": tame.dark.trap_tame_root, "branch": "a", "attack": 20})
	var x0: float = foe.pos.x
	tame._spring_traps()
	_check(is_equal_approx(foe.rooted, 6.0) and foe.pos.distance_to(Vector2(x0, 250)) > 39.0 and not tame.is_lit(foe.pos), "하겐 가 「길들인 이빨」: 덫에 걸린 적을 어둠 쪽으로 40 끌어옴 · 발 묶임 6초")
	# 하겐 나: 터지는 덫
	var blast := _logic([_ally_data("trap", "b")], [_man("하나"), _man("둘"), _man("셋"), _man("멀리")])
	for i in 3:
		_foe(blast, i).pos = FIRE + Vector2(20 * i, 0)
	_foe(blast, 3).pos = Vector2(850, 450)
	var bram: DarkUnit = _ally(blast)
	bram.pos = Vector2(430, 250)
	bram.traps_left = 2
	_check(blast.is_lit(FIRE) and blast._lay_trap(bram, 2) and blast.is_lit(blast.traps[0].pos), "하겐 나 「터지는 덫」: 불빛 안으로 던져 깖")
	blast.traps[0].pos = FIRE
	var hp0: int = _foe(blast, 0).hp
	blast._spring_traps()
	var stunned: int = 0
	for i in 4:
		stunned += 1 if _foe(blast, i).has_status(BattleTypes.Status.STUN) else 0
	_check(hp0 - _foe(blast, 0).hp == 40 and stunned == 3 and not _foe(blast, 3).has_status(BattleTypes.Status.STUN), "… 걸리면 피해 (공격력 20 × 2 = 40) + 걸린 적과 주변 2명 기절")
	# 브란 가: 등을 맡긴다
	var back := _logic([_ally_data("pull", "a")], [_man("도적", 1000, {"speed": 100.0})])
	var brann: DarkUnit = _ally(back)
	brann.pos = Vector2(300, 250)
	_foe(back, 0).pos = FIRE + Vector2(-120, 0)
	_check(back._pull(brann, 2) and _foe(back, 0).taunt_left > 0.0, "브란: 불빛 안의 적을 끌어냄")
	var froze: bool = false
	for i in 40:
		back.run_for(0.1)
		if _foe(back, 0).frozen > 0.5:
			froze = true
			break
	_check(froze and not back.is_lit(_foe(back, 0).pos), "브란 가 「등을 맡긴다」: 끌려 나온 적이 어둠에 들어서는 순간 1초 굳음")
	# 브란 나: 칼값
	var price := _logic([_ally_data("pull", "b")], [_man("싸우는 적"), _man("표적"), _man("보는 적")])
	var b2: DarkUnit = _ally(price)
	b2.pos = FIRE + Vector2(-30, 0)
	for i in 3:
		_foe(price, i).pos = FIRE + Vector2(30 * i, 40)
	var h1: int = _foe(price, 0).hp
	price.attack_with(b2, b2.data.basic_attack, _foe(price, 0))
	_check(h1 - _foe(price, 0).hp == 26, "브란 나 「칼값」: 불빛 안에서 공격 +30% (20 → 26)")
	_foe(price, 0).taunt_by = b2
	_foe(price, 0).taunt_left = 6.0
	var seen: Array[DarkUnit] = price.witnesses_for(_foe(price, 1))
	_check(seen.size() == 1 and seen[0] == _foe(price, 2), "… 그와 싸우는 사람 적은 목격자가 못 됨 (보는 적만 목격자)")
	# 세라 가: 젖은 화살
	var wet := _logic([_ally_data("torch_shot", "a")], [_man("횃불 든 적", 1000, {"light_role": "torch"}), _man("도적")])
	var sera: DarkUnit = _ally(wet)
	_foe(wet, 0).pos = Vector2(200, 100)
	_check(wet._torch_shot(sera) and _foe(wet, 0).torch_off > 1000.0, "세라 가 「젖은 화살」: 떨군 횃불은 다시 못 주움")
	_check(wet.is_lit(FIRE) and wet._torch_shot(sera) and not wet.is_lit(FIRE), "… 든 횃불이 없으면 모닥불도 쏴서 끔")
	sera.talent_cd = 99.0
	wet.run_for(4.2)
	_check(wet.is_lit(FIRE), "… 4초 뒤 다시 붙음")
	# 세라 나: 정확한 셈
	var count := _logic([_ally_data("torch_shot", "b")], [_man("횃불 든 적", 1000, {"light_role": "torch"}), _man("추적자", 1000, {"light_role": "tracker"})])
	_check(count._torch_shot(_ally(count)) and _foe(count, 0).has_status(BattleTypes.Status.VULNERABLE) and _foe(count, 0).torch_off < 100.0, "세라 나 「정확한 셈」: 횃불을 놓친 적 취약 10초")
	var thrown: int = 0
	count.flare_thrown.connect(func(_a: Vector2, _b: Vector2) -> void: thrown += 1)
	for i in 10:
		count.flare_cd = 0.0
		count._tracker_throw(Vector2(300, 300))
	_check(count.flares.is_empty(), "… 추적자의 횃불을 늘 떨굼 (10번 중 꽂힌 것 %d)" % count.flares.size())
	# 카스 가 · 나
	var drag := _logic([_ally_data("grab", "a", {"speed": 200.0})], [_man("달아나는 자", 1000, {"speed": 0.001})])
	var runner: DarkUnit = _foe(drag, 0)
	runner.pos = FIRE
	runner.fleeing = true
	runner.frozen = 9.0
	drag.run_for(3.0)
	_check(runner.has_status(BattleTypes.Status.STUN) or runner.pos.distance_to(FIRE) > 80.0, "카스: 달아나는 적을 붙잡음")
	_check(runner.pos.distance_to(FIRE) > 80.0, "카스 가 「남의 목」: 붙잡은 적을 어둠 쪽으로 90 끌고 옴 (%.0f)" % runner.pos.distance_to(FIRE))
	var debt := _logic([_ally_data("grab", "b", {"speed": 200.0})], [_man("달아나는 자", 1000, {"speed": 0.001, "reward_gold": 3})])
	var r2: DarkUnit = _foe(debt, 0)
	r2.pos = FIRE
	r2.fleeing = true
	r2.frozen = 9.0
	debt.run_for(3.0)
	_check(1000 - r2.hp >= 40 and debt.bonus_gold == 5, "카스 나 「빚 독촉」: 붙잡은 적에게 큰 피해 (공격력 × 2.0 = 40↑, 실제 %d) · 사람 적이면 금화 +5" % (1000 - r2.hp))
	# 엘린 가 · 나
	var sleep := _logic([_ally_data("aid", "a")], [_man("도적", 1000, {"speed": 100.0})])
	_foe(sleep, 0).pos = FIRE
	_check(sleep._incense(_ally(sleep)) and sleep.dark_zones[-1].has("slow"), "엘린 가 「잠드는 향」: 향 연기에 느려짐이 붙음")
	_check(is_equal_approx(sleep._smoke_slow(sleep.dark_zones[-1].pos), 0.3) and is_equal_approx(sleep._smoke_slow(Vector2(50, 50)), 0.0), "… 연기 안의 적 걸음 · 공격 간격 −30%")
	var alive := _logic([_ally_data("aid", "b"), _data("전사", 400, 10, {"speed": 0.001})], [_man("도적", 1000, {"speed": 0.001})])
	var elin: DarkUnit = _ally(alive, 0)
	var fallen: DarkUnit = _ally(alive, 1)
	fallen.hp = 0
	_check(alive._first_aid(elin) and fallen.hp == 120 and elin.revive_used, "엘린 나 「살아 계시죠」: 쓰러진 동료를 HP 30%로 일으킴 (120)")
	fallen.hp = 0
	_check(not alive._first_aid(elin) and fallen.hp == 0, "… 전투에 한 번")


func _test_stage_flags() -> void:
	var shade := _logic([_ally_data("trap", "", {"star": 2})], [_data("늑대", 500, 5, {"faction": "beast", "speed": 0.001})], "story_bram_1")
	var wolf: DarkUnit = _foe(shade, 0)
	_check(shade.stage_flag("trap_shade") and shade.is_lit(wolf.pos) and shade.unit_lit(wolf) and shade.would_expose(wolf), "「옛 사냥터」 무대: 달빛뿐이라 어디든 불빛 (낚아채면 드러남)")
	wolf.rooted = 3.0
	_check(not shade.unit_lit(wolf) and not shade.would_expose(wolf), "… 덫에 걸린 늑대 발밑만 그늘 → 안 드러나고 낚아챔")
	var web := _logic([_ally_data("pull", "", {"star": 2})], [_data("거미", 500, 5, {"faction": "beast", "speed": 0.001})], "story_brann_1")
	var spider: DarkUnit = _foe(web, 0)
	_check(web.in_web(spider.pos) and web.snatch_block_reason(spider).contains("거미줄") and not web.snatch(spider), "「거미줄 값」 무대: 거미줄 안의 적은 못 낚아챔")
	spider.pos = Vector2(250, 250)
	_check(not web.in_web(spider.pos) and web.snatch(spider), "… 끌려 나오면 낚아챌 수 있음")
	var fire := _logic([_ally_data("pull", "", {"star": 2})], [_man("용병")], "story_brann_2")
	var veil: SkillData = DarkLordAi.skill_of(fire, "dh_veil")
	var spot: Vector2 = fire.fires[0].pos
	_check(fire.stage_flag("no_veil") and veil != null and fire.is_lit(spot), "「팔린 칼」 무대: 큰 화톳불")
	fire._veil()
	_check(fire.is_lit(spot), "… 박쥐 장막이 모닥불을 못 끔")
	var normal := _logic([_ally_data("pull", "", {"star": 2})], [_man("도적")])
	normal._veil()
	_check(not normal.is_lit(FIRE) and not normal.stage_flag("no_veil"), "보통 무대에서는 그대로 꺼짐")


## 대기가 안 찬 채 불러서 재주가 나가는지. 부르기 전 준비는 저마다 다름
func _test_call() -> void:
	var talents: Array[String] = ["trap", "pull", "torch_shot", "grab", "aid"]
	for id in talents:
		var logic := _logic([_ally_data(id, "")], [_man("산적")])
		var who: DarkUnit = _ally(logic)
		var foe: DarkUnit = _foe(logic, 0)
		var heard: Array = []
		logic.ally_called.connect(func(u: DarkUnit) -> void: heard.append(u))
		who.talent_cd = 9.0
		who.incense_cd = 9.0
		foe.torch_radius = 0.0
		foe.fleeing = false
		who.hp = who.data.max_hp
		who.pos = Vector2(100, 250)
		foe.pos = Vector2(420, 250)  # 어둠 속
		if id == "trap":  # 대상 없음: 적이 하나도 없음
			foe.hp = 0
			_check(logic.use_role(who, true) == false, "하겐: 적이 없으면 안 나감")
			foe.hp = foe.data.max_hp
		else:
			_check(logic.call_ally(who) == String(DarkTypes.CALL_MISS[id]) and logic.calls_left == 1 and heard.is_empty(), "%s: 대상이 없으면 이유만, 횟수 그대로 (%s)" % [id, DarkTypes.CALL_MISS[id]])
		match id:
			"trap":
				who.traps_left = 0
				foe.pos = Vector2(150, 250)  # 80보다 가까움
			"pull":
				foe.pos = FIRE  # 끌어내기 사거리 밖의 불빛 안
			"torch_shot":
				foe.torch_radius = 60.0
			"grab":
				foe.fleeing = true
			"aid":
				who.hp = roundi(who.data.max_hp * 0.9)  # 평소 기준 (70%)보다 덜 다침
		var hp: int = who.hp
		var said: String = logic.call_ally(who)
		var fired: bool = {"trap": logic.traps.size() == 1 and who.traps_left == 0, "pull": who.pulling > 0.0 and foe.taunt_by == who, "torch_shot": foe.torch_off > 0.0, "grab": who.grab_target == foe, "aid": who.hp > hp}[id]
		_check(said == "" and fired and logic.calls_left == 0 and heard == [who], "%s: 대기 중에도 · 느슨한 조건으로 바로 나감 %s" % [id, said])
		_check(logic.call_ally(who).contains("이미 불렀어요"), "%s: 두 번째는 막힘" % id)
	var two := _logic([_ally_data("aid", ""), _ally_data("grab", "")], [_man("산적")])
	_ally(two).hp = 0
	_check(two.call_ally(_ally(two)) == "쓰러져서 못 와요" and two.calls_left == 1, "쓰러진 동료는 못 부름")
	_foe(two, 0).fleeing = true
	two.freeze(_ally(two, 1), 2.0)
	_check(two.call_ally(_ally(two, 1)) == "굳어서 못 움직여요" and two.calls_left == 1, "굳은 동료도 못 부름")
	two.kind = "prologue"
	_check(not two.calls_open() and two.call_ally(_ally(two, 1)) != "", "서장에는 없음")
	var wave := _logic([_ally_data("aid", "")], [_man("산적")])
	wave.defense_mode = true
	wave.calls_left = 0
	_check(wave.call_ally(_ally(wave)).contains("이번 웨이브"), "방어전: 이 웨이브에는 이미 부름")
	wave.later_waves = [[_man("다음")]]
	wave._spawn_wave()
	_check(wave.calls_left == 1, "방어전: 다음 웨이브에 다시 참")
	var four := _logic([_ally_data("aid", ""), _ally_data("grab", ""), _ally_data("trap", ""), _ally_data("pull", "")], [_man("산적")])
	_check(four.calls_left == 2, "동료 넷: 두 번 부름")
	_ally(four).hp = 1
	_check(four.call_ally(_ally(four)) == "" and four.calls_left == 1 and four.call_ally(_ally(four)).contains("이미 불렀어요"), "같은 동료는 한 번만")
	_foe(four, 0).fleeing = true
	_check(four.call_ally(_ally(four, 1)) == "" and four.calls_left == 0, "다른 동료를 한 번 더")


## 카드가 반짝이는 때: 까닭이 있고 대기가 한참 남았을 때만 · 하나만. 알린 때에 부르면 꼭 나감
func _test_call_hint() -> void:
	for id: String in DarkTypes.CALL_HINT_ORDER:
		var logic := _logic([_ally_data(id, "")], [_man("산적")])
		var who: DarkUnit = _ally(logic)
		var foe: DarkUnit = _foe(logic, 0)
		who.talent_cd = 9.0
		who.hp = who.data.max_hp
		who.pos = Vector2(100, 250)
		foe.pos = Vector2(420, 250)
		foe.torch_radius = 0.0
		foe.fleeing = false
		_check(logic.call_hint() == null, "%s: 까닭이 없으면 안 반짝임" % id)
		match id:
			"trap":
				who.hp = roundi(who.data.max_hp * 0.3)
				foe.pos = Vector2(200, 250)
			"pull":
				foe.pos = FIRE
				_check(logic.call_hint() == null, "끌어내기: 어둠에 적이 없어진 직후에는 아직")
				logic.no_prey_for = 3.0
			"torch_shot":
				foe.torch_radius = 60.0
				logic.no_prey_for = 3.0
			"grab":
				foe.fleeing = true
			"aid":
				who.hp = roundi(who.data.max_hp * 0.3)
		_check(logic.call_hint() == who, "%s: 부를 만한 순간에 반짝임" % id)
		who.talent_cd = 1.0
		_check(logic.call_hint() == null, "%s: 곧 스스로 쓸 재주면 안 반짝임" % id)
		who.talent_cd = 9.0
		_check(logic.call_ally(who) == "" and logic.call_hint() == null, "%s: 알린 때에 부르면 나가고, 쓴 뒤에는 안 반짝임" % id)
	var two := _logic([_ally_data("grab", ""), _ally_data("aid", "")], [_man("산적")])
	for unit in two.stage_units:
		if unit.is_ally():
			unit.talent_cd = 9.0
			unit.hp = roundi(unit.data.max_hp * 0.3)
	_foe(two, 0).fleeing = true
	_check(two.call_hint() == _ally(two, 1), "둘 다 부를 만하면 위급한 쪽 하나만")
	two.kind = "prologue"
	_check(two.call_hint() == null, "서장에는 없음")


func _test_wounds() -> void:
	var run: RunState = _new_run()
	_build(run, "hunters_guild", 1)
	var bram: String = _join(run, "h_bram")
	var brann: String = _join(run, "h_brann")
	var top: int = run.unit_view(bram).max_hp
	run.hp[bram] = roundi(top * 0.4)
	run.hp[brann] = roundi(run.unit_view(brann).max_hp * 0.6)
	var notes: Array[String] = []
	run._wound_dawn(notes)
	_check(run.beds.pct(bram) == 40 and int(run.fatigue.get(bram, 0)) == 15 and run.beds.pct(brann) in [59, 60] and int(run.fatigue.get(brann, 0)) == 0 and notes.size() == 1, "남은 HP 그대로 돌아옴 · 50%% 아래만 피로 +15 (%s)" % str(notes))
	run.hp[brann] = 1
	run._wound_dawn(notes)
	_check(run.beds.pct(brann) == 1 and int(run.fatigue.get(brann, 0)) == 30, "25% 아래면 크게 다침: 피로 +30")
	_test_beds(run, bram, brann)


## 치료소 침대 (companion-roster.md 2장)
func _test_beds(run: RunState, a: String, b: String) -> void:
	var t: TerritoryLogic = run.territory
	var beds: CompanionBeds = run.beds
	t.day += 1
	t.minute = 0
	beds.sync()
	beds.dawn()
	beds.hurt[a] = 40.0
	beds.hurt[b] = 10.0
	run.hunter(a).traits = []
	run.hunter(b).traits = []
	_check(run.set_duty(a, "heal") == "치료소가 없음", "치료소가 없으면 못 눕힘")
	t.minute = 60
	beds.sync()
	_check(is_equal_approx(beds.ratio(a), 42.0), "안 눕히면 1시간에 +2%% (%.1f)" % beds.ratio(a))
	run.hunter(a).traits = ["h_quick_heal"]
	t.minute = 120
	beds.sync()
	_check(is_equal_approx(beds.ratio(a), 45.0), "회복 빠름은 1.5배 (%.1f)" % beds.ratio(a))
	run.hunter(a).traits = []
	_build(run, "herb_hut", 1)
	var low: int = int(t.buildings[-1].uid)
	_check(beds.beds_in(t.by_uid(low)) == 2 and run.set_duty(a, "heal") == "" and int(run.hunter(a).bed) == low, "치료소 침대 2개 · 낮 일 「치료」로 눕힘")
	t.minute = 180
	beds.sync()
	_check(is_equal_approx(beds.ratio(a), 50.0) and is_equal_approx(beds.ratio(b), 16.0), "치료소 침대 +5%% · 안 누운 동료 +2%% (%.1f · %.1f)" % [beds.ratio(a), beds.ratio(b)])
	_build(run, "herb_hut", 2)
	var high: int = int(t.buildings[-1].uid)
	_check(run.set_duty(b, "heal") == "" and int(run.hunter(b).bed) == high and beds.beds_in(t.by_uid(high)) == 3, "빈 침대는 레벨이 높은 병원부터")
	t.minute = 240
	beds.sync()
	_check(is_equal_approx(beds.ratio(b), 25.0) and beds.dusk_pct(b) == 97, "병원 침대 +9%% · 저녁 6시에 97%% (%.1f · %d)" % [beds.ratio(b), beds.dusk_pct(b)])
	var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(back.beds.to_dict() == beds.to_dict() and int(back.hunter(b).bed) == high and back.beds.bed_of(b).get("uid", 0) == high, "저장 왕복: HP · 침대 그대로")
	beds.hurt[a] = 97.0
	t.minute = 300
	var lines: Array[String] = beds.sync()
	_check(not beds.is_hurt(a) and run.duty_of(a) != "heal" and lines.size() == 1 and run.set_duty(a, "heal") == "다친 데가 없음", "가득 차면 일어남 · 멀쩡하면 못 눕힘 (%s)" % str(lines))
	run.party_pick.assign([b])
	beds.leave()
	_check(run.duty_of(b) != "heal" and beds.sleepers(high).is_empty() and run.carried_hp(run.unit_view(b)) < run.unit_view(b).max_hp, "밤에 나가면 침대를 비우고 그때까지 찬 HP로")
	var before: float = beds.ratio(b)
	t.day += 1
	t.minute = 0
	beds.sync()
	_check(is_equal_approx(beds.ratio(b), before), "나간 밤 동안은 안 참")
	beds.dawn()
	t.stage = 2
	beds.knock(b)
	_check(beds.pct(b) == 0 and int(beds.down[b]) == 100 and run.blood_heal_cost(b) == 30, "쓰러지면 0%에서 · 100%까지 못 나감 · 피로 치료 30")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.erase("beds")
	saved["injury_days"] = {b: 2}
	saved["wounds"] = {a: 70}
	var old: RunState = RunState.from_dict(run.plan, saved)
	_check(old.beds.pct(b) == 0 and old.beds.is_down(b) and old.beds.pct(a) == 70 and not old.beds.is_down(a), "옛 저장: 부상 → 0% · 다침 → 적힌 HP")


## 게임과 같은 순서로 하룻밤. 갈림길로 나감 → 출발 → (쓰러짐) → 세 가지 새벽
func _test_night_order() -> void:
	for way: String in ["hunt", "rest", "defense"]:
		var run: RunState = _new_run()
		var t: TerritoryLogic = run.territory
		var beds: CompanionBeds = run.beds
		t.stage = 2
		_build(run, "hunters_guild", 1)
		_build(run, "herb_hut", 1)
		var out: String = _join(run, "h_kas")
		var home: String = _join(run, "h_bram")
		run.night_done = true  # 어젯밤에서 돌아온 낮
		run.departed = true
		for id: String in [out, home]:
			run.hunter(id).traits = []
			run.fatigue[id] = 0
			beds.hurt[id] = 40.0
		beds.sync()
		t.minute = 720
		beds.sync()
		beds.hurt[out] = 40.0
		beds.hurt[home] = 40.0
		beds.down[home] = 100
		run.party_pick.assign([out])
		if way == "rest":
			run.run_day()
			run.leave_territory()
			_check(beds.pct(home) == 40 and beds.lie_block(home) == "밤이 지나야 함", "쉰 밤: 하루를 닫은 뒤 새벽 전에는 그대로")
			run.rest_night()
			_check(beds.pct(home) == 64 and not beds.is_hurt(out), "쉰 밤: 쓰러진 동료는 +24%% · 안 쓰러진 동료는 가득 (%d%%)" % beds.pct(home))
			continue
		run.leave_by_gate()
		_check(beds.pct(out) == 40 and beds.dusk_pct(out) == 40 and beds.pct(home) == 40, "%s: 하루를 닫아도 안 지난 밤은 안 더함 (%d%%)" % [way, beds.pct(out)])
		var night: NightMapLogic = null
		if way == "hunt":
			run.depart()
			night = run.make_night_map()
		else:
			run.defense.start_hunters({})
		var top: int = run.unit_view(out).max_hp
		_check(run.carried_hp(run.unit_view(out)) == floori(top * 0.4), "%s: 보이던 40%%로 싸움" % way)
		var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
		_check(back.beds.night == 12 and back.beds.out.has(out), "%s: 밤에 저장해도 넘어간 12시간이 남음 (%d)" % [way, back.beds.night])
		run.hp[out] = 0
		beds.knock(out)
		run.injured.append(out)
		var notes: Array = []
		if way == "hunt":
			run.end_night_map(night)
			notes = run.last_night.notes
		else:
			run.defense.hunters.held = 3  # 다 막아 냄 (지면 치료소가 부서질 수 있음)
			notes = run.defense.finish_hunters()
		_check(beds.pct(out) == 0 and beds.pct(home) == 64, "%s: 나간 동료는 0%% · 남은 동료는 밤 12시간 +24%% (%d · %d)" % [way, beds.pct(out), beds.pct(home)])
		_check(notes.any(func(l: String) -> bool: return l.contains("빈 침대가 있습니다") and l.contains(String(run.hunter(out).name))), "%s: 아침에 빈 침대 한 줄, 어젯밤 다친 동료까지" % way)
		_check(beds.dusk_text(out) == "저녁 6시에 24%", "%s: 낮에는 저녁 HP를 미리 보여 줌 (%s)" % [way, beds.dusk_text(out)])
		t.minute = 60
		beds.sync()
		_check(beds.pct(out) == 2, "%s: 안 누워도 1시간에 +2%% (%d)" % [way, beds.pct(out)])
		var stuck: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
		stuck.beds.out = [out]  # 고치기 전의 저장
		stuck.beds.erase("night")
		var old: RunState = RunState.from_dict(run.plan, stuck)
		_check(old.beds.lie(out) == "", "%s: 막혀 있던 옛 저장을 열면 눕힘" % way)
		_check(beds.lie(out) == "" and beds.sleepers(int(run.hunter(out).bed)) == [out], "%s: 다음 날 아침에 침대에 눕힘" % way)
	var calm: RunState = _new_run()
	var calm_id: String = _join(calm, "h_bram")
	calm.hunter(calm_id).traits = []
	calm.prologue = true
	calm.beds.hurt[calm_id] = 40.0
	calm.beds.sync()
	calm.territory.minute = 960
	calm.beds.sync()
	calm.beds.hurt[calm_id] = 40.0
	calm.run_day()
	calm.end_quiet_day()
	_check(calm.beds.pct(calm_id) == 56 and not calm.beds.in_night(), "사냥 없는 날의 밤도 참 (22시부터 8시간, %d%%)" % calm.beds.pct(calm_id))


func _test_misc() -> void:
	var run: RunState = _new_run()
	_build(run, "hunters_guild", 1)
	var bram: String = _join(run, "h_bram")
	run.territory.stage = 1
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var logic := run.battle_of(enc)
	logic.start()
	for u in logic.stage_units:
		if u.is_ally():
			logic.damage(u, 99999, null, {})
	logic.get_lord().hp = 0
	logic.lord_down = true
	logic.check_over()
	run.record_battle(logic, enc)
	_check(run.injured.has(bram) and run.beds.pct(bram) == 30 and int(run.beds.down[bram]) == 50, "영지 1단계: 쓰러진 동료는 30%에서 시작 · 50%면 다시 나감")
	run.hunter(bram).traits = []
	run.beds.dawn()
	run.territory.minute += 600
	run.beds.sync()
	run._begin_night()
	_check(not run.injured.has(bram) and run.tonight_party_ids().has(bram) and run.beds.pct(bram) == 50, "10시간 뒤 50%% → 다시 나섬 (%d%%)" % run.beds.pct(bram))
	var run2: RunState = _new_run()
	_build(run2, "hunters_guild", 1)
	var bram2: String = _join(run2, "h_bram")
	run2.territory.stage = 2
	var enc2: EncounterData = run2.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc2.dark_kind = "night"
	var logic2 := run2.battle_of(enc2)
	logic2.start()
	for u in logic2.stage_units:
		if u.is_ally():
			logic2.damage(u, 99999, null, {})
	logic2.lord_down = true
	logic2.check_over()
	run2.record_battle(logic2, enc2)
	_check(run2.injured.has(bram2) and run2.beds.pct(bram2) == 0 and int(run2.beds.down[bram2]) == 100, "영지 2단계부터는 0%에서 가득 찰 때까지")
	# 옛 저장의 무작위 동료: 불러와도 안 죽고 그대로 싸움
	var old: RunState = _new_run()
	_build(old, "hunters_guild", 3)
	var rand_id: String = old.add_hunter(2, "warrior", "옛 동료")
	var loaded: RunState = RunState.from_dict(old.plan, old.to_dict())
	_check(not loaded.hunter(rand_id).is_empty() and Units.exists(rand_id) and Units.of(rand_id).talent == "pull", "옛 저장의 무작위 동료: 그대로 남음 (직업의 재주 · 사연은 없음)")
	loaded.stories.note_victory([rand_id])
	_check(loaded.stories.wins.is_empty() and loaded.stories.active().is_empty(), "… 함께 이긴 횟수 · 사연은 이름 있는 동료만")
