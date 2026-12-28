extends "res://tests/support/nightmap_test.gd"
## 서장 밤 · 강한 몹 · 결전 · 남작군


func _tests() -> void:
	_run("강한 몹 · 흔적 (C-119): 늘 지도에 · 잠김/열림 · 흔적 3 → 문지기 · 발자국 · 할 일", _test_strong)
	_run("핵심부 결전 (C-119): 확인 · 연속 전투 3 · 준비 효과 · 승리 = 1막 끝 · 패배 → 반격 → 게임 오버", _test_finale)
	_run("C-141: 메인 하위 단계 · 서브 퀘스트 · 일지 · 퀘스트 보상", _test_quests)
	_run("C-163 즉결: 조건 · [싸운다] / [즉결] · 같은 시드 자동 전투와 같음", _test_instant)
	_run("C-160 저울 밤 전투 기본 효과: 실시간 · 영주 차례 멈춤 · 즉결 모두 같은 전투 시작", _test_scale_battle_paths)
	_run("C-161: 의심 10구간 → 밤 지도 (끄나풀 · 현상금 사냥꾼 · 수도원 +1레벨 · 종 · 늑대 거래)", _test_suspicion_bands)


## C-119 강한 몹: 경계 강적 · 문지기 · 핵심부가 밤마다 지도에. 문지기는 그 영지 흔적 3, 핵심부는 문지기 처치로 열림
func _test_strong() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.pins_maker.place_pins()
	var strong: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "boss")
	var cores: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "core")
	var clues: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "clue")
	_check(strong.size() == 8 and cores.size() == 4 and clues.size() == 12 and night.map.strong.size() == 8 and night.map.finale.size() == 4, "밤마다 강한 몹 8 (경계 강적 4 · 문지기 4) · 핵심부 4 · 흔적 12 (영지마다 3)")
	_check(night.strong_state("n_t5") == "open" and night.strong_lock_reason("n_t5") == "" and night.strong_state("n_t17") == "locked" and night.strong_lock_reason("n_t17").contains("흔적 0/3") and night.strong_state("n_t23") == "locked" and night.strong_lock_reason("n_t23").contains("2막") and night.strong_lock_reason("e_t23").contains("문지기"),
		"경계 강적은 늘 열림 · 문지기는 잠김 (흔적 0/3) · 핵심부는 문지기를 쓰러뜨려야 (C-133: 서 · 남 · 북 핵심부는 1막 잠김)")
	_check(night.pin_tooltip("n_t17").contains("잠김") and night.pin_tooltip("n_t5").contains("아무 밤에나") and String(night.pins.n_t17.title) == "국경 사령관" and int(night.pins.n_t17.level) == 10 and int(night.pins.n_t5.level) == 4 and int(night.pins.w_t5.level) == 1, "살펴보기: 잠김 · 여는 조건 / 열림 · 이름 · 레벨 (5칸 Lv4 · 17칸 Lv10 · 송곳니 Lv1, C-139)")
	for realm in REALMS:
		for i in range(1, 4):
			var at: String = night.map.sites_by_role("clue%d" % i, realm)[0]
			_check(bool(night.map.site(at).twig_end) and int(night.pins[at].clue) == i, "%s 흔적 %d = 잔가지 끝 (%s)" % [realm, i, at])
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	# 잠긴 문지기: 가도 싸우지 않음
	_stand(night, "n_t16")
	night.move_to("n_t17")
	_check(requests.is_empty() and night.site == "n_t17" and night.site_work.pin_options()[0].id == "locked" and not night.site_work.pin_options()[0].enabled and not night.can_move("n_t18"), "잠긴 문지기 자리: 전투 없음 · 여는 조건이 보임 · 안쪽은 못 감")
	night.site_work.act("pass")
	_check(not night.pin_at("n_t17").is_empty(), "물러나도 핀은 그대로")
	# 흔적: 살피기 · 지키는 적
	var c1: String = night.map.sites_by_role("clue1", "north")[0]
	var c2: String = night.map.sites_by_role("clue2", "north")[0]
	var c3: String = night.map.sites_by_role("clue3", "north")[0]
	_check(night.footprint_sites().has("n_t%d" % int(night.map.site(c1).near_k)) and night.footprint_sites().size() == 4, "발자국: 영지마다 다음 흔적 쪽 줄기 칸 (%s)" % [night.footprint_sites()])
	night.pins[c1].battles = []
	_stand(night, c1)
	_check(night.site_work.pin_options()[0].id == "search", "지키는 적이 없는 흔적: [살핀다]")
	night.site_work.act("search")
	_check(night.footprint_sites().has("n_t%d" % int(night.map.site(c2).near_k)), "발자국이 다음 흔적 쪽으로 옮겨 감")
	night.pins[c2].battles = ["ore_beast"]
	_stand(night, night.road_neighbors(c2)[0])
	night.move_to(c2)
	_check(requests.size() == 1, "지키는 적이 있는 흔적: 도착하면 전투")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.clue_count("north") == 2 and night.pin_at(c2).is_empty(), "이기면 흔적 2/3")
	night.pins[c3].battles = []
	_stand(night, c3)
	var said: String = night.site_work.act("search")
	_check(night.clue_count("north") == 3 and said.contains("열렸다") and night.strong_state("n_t17") == "open", "흔적 3/3 → 문지기 자리가 열림 (%s)" % said)
	# 다음 밤: 흔적은 1막 동안 남고 문지기는 아무 밤에나
	var next: NightMapLogic = _night(7)
	next.night_length = 99999
	next.flags = night.flags.duplicate()
	next.pins_maker.place_pins()
	_check(next.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "clue").size() == 9 and next.strong_state("n_t17") == "open", "다음 밤: 찾은 흔적 자리는 보통 잔가지 끝 · 문지기는 열린 채")
	var asks: Array[Dictionary] = []
	next.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(next, "n_t16")
	next.move_to("n_t17")
	_check(asks.size() == 1 and (asks[0].enemies as Array).has("dwarf_commander") and int(asks[0].enemy_level) == 10 and asks[0].initiative == EncounterData.Initiative.PLAYER_FIRST, "열린 문지기: 도착하면 전투 (국경 사령관 Lv10)")
	next.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var third: NightMapLogic = _night(8)
	third.flags = next.flags.duplicate()
	third.pins_maker.place_pins()
	_check(not third.pins.has("n_t17") or third.pins.n_t17.kind != "boss", "쓰러뜨린 강한 몹은 다음 밤에 없음")
	_check(third.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "clue" and third.site_realm(String(p.site)) == "north").is_empty() and not third.footprint_sites().any(func(s: String) -> bool: return s.begins_with("n_")), "문지기를 쓰러뜨린 영지엔 흔적 · 발자국이 더 없음")
	# 경계 강적
	var elite: NightMapLogic = _night(6)
	elite.night_length = 99999
	elite.pins_maker.place_pins()
	elite.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_stand(elite, "e_t4")
	elite.move_to("e_t5")
	elite.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	# 튜토리얼 밤에도 강한 몹은 지도에
	var tut: NightMapLogic = _night(1, ["lord"], 22 * 60)
	tut.pins_maker.place_pins()
	_check(tut.pins.has("n_t17") and tut.pins.has("w_t23"), "1일 밤에도 강한 몹 · 핵심부가 지도에")


## C-119 영지 분노: 영지마다 0~100. 8칸부터의 전투 +3 · 털기 +5 · 흔적 +5 · 처치 +10 / +25 · 거점 마을 일 −10 · 안 간 밤 −15
## C-119 핵심부 결전: 확인 → 연속 전투 3 (성벽 → 안뜰 → 영주) · 준비 효과 3 · 이기면 1막 끝 · 지면 그 영지 분노 100 → 2일 뒤 반격 → 그 밤도 지면 게임 오버
func _test_finale() -> void:
	# C-133: 서 · 남 · 북 핵심부는 문지기를 잡아도 1막 내내 잠김
	var lock: NightMapLogic = _night(12, ["lord", "blacksmith"])
	lock.night_length = 99999
	lock.flags["gate:north"] = true
	lock.flags["slain:n_t17"] = true
	lock.pins_maker.place_pins()
	_stand(lock, "n_t23")
	var lock_ids: Array = lock.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(lock_ids == ["locked", "pass"] and String(lock.site_work.pin_options()[0].label).contains("2막") and lock.strong_state("n_t23") == "locked" and lock.pin_tooltip("n_t23").contains("2막"),
		"C-133: 북 문지기를 잡아도 핵심부는 잠김 「아직 이 땅의 주인과 싸울 때가 아니다. (2막)」 · [물러난다]만")
	lock.site_work.act("finale")
	_check(not lock.finale_fighting(), "잠긴 핵심부는 결전을 못 시작")
	var night: NightMapLogic = _night(12, ["lord", "blacksmith"])
	night.night_length = 99999
	night.flags["gate:east"] = true
	night.flags["slain:e_t17"] = true
	night.baron = {"k": 6, "base": 8, "gone": true}
	night.pins_maker.place_pins()
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(night, "e_t22")
	night.move_to("e_t23")
	var ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(asks.is_empty() and ids == ["finale", "surrender", "pass"] and not night.site_work.pin_options()[1].enabled and night.pin_tooltip("e_t23").contains("결전"), "케일 남작령 핵심부: 도착해도 바로 안 싸움 — [결전] · [항복 권고 (⚑가 6칸에 멈춰 꺼짐, C-134)] · [물러난다]")
	night.site_work.act("finale")
	_check(asks.size() == 1 and bool(asks[0].finale) and (asks[0].reserves as Array).is_empty() and night.finale_fighting(), "결전 시작: 성벽 (적 4 · Lv12) — 준비 효과 없음")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not night.can_move("e_t22") and night.go_home() == "" and night.site_work.pin_options().size() == 1 and night.site_work.pin_options()[0].label.contains("안뜰"), "결전 중엔 돌아갈 수 없음 · 다음 전투만")
	night.site_work.act("fight")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	night.site_work.act("fight")
	_check(asks.size() == 3 and (asks[2].enemies as Array).has("baron"), "세 번째 전투 = 영주 (베르톨트 케일)")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.finale_result == "won" and night.finale_realm == "east" and String(night.flags.get("act_won", "")) == "east" and night.returned, "셋을 다 이기면 결전 승리 · 밤 끝")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	run.night_index = 11
	run.end_night_map(night)
	_check(run.act_over == "won:east" and run.is_finished() and not run.has_next_night(), "런: 결전 승리 = 1막 끝")
	# 준비 효과: 거점 마을 호감 60↑ · 잠잠한 영지 둘 · 항복 권고
	var prep: NightMapLogic = _night(12, ["lord", "blacksmith"])
	prep.night_length = 99999
	prep.flags["gate:east"] = true
	prep.flags["favor:goblin_market"] = 70
	prep.pins_maker.place_pins()
	var reqs: Array[Dictionary] = []
	prep.battle_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	_stand(prep, "e_t23")
	_check(prep.realm_favor("east") == 70 and prep.site_work.pin_options()[1].enabled, "남작군 ⚑가 출발 칸 (또는 아직 없음)이면 항복 권고가 켜짐 (C-134)")
	prep.site_work.act("surrender")
	_check(reqs.size() == 1 and int(prep.pins.e_t23.index) == 1, "항복 권고 → 안뜰부터")
	# 패배 → 분노 100 → 2일 뒤 반격 → 지면 게임 오버
	prep.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(prep.finale_result == "lost" and prep.returned and prep.site == "castle", "결전 패배: 성으로 끌려옴 (게임 오버 아님)")
	var run2 := RunState.new(load("res://data/run/stage1_field.tres"))
	run2.start()
	run2.opening.skip()
	run2.prologue = false
	run2.night_index = 11
	run2.end_night_map(prep)
	run2.night_index = 13
	run2.defense.start_hunters({})
	_check((run2.defense.hunters.waves[2].enemies as Array).has("baron") and int(run2.defense.hunters.waves[0].level) == 12, "결전 패배 뒤의 반격: 영주가 직접 옴 (Lv12)")
	run2.defense.hunters.held = 1
	run2.defense.finish_hunters()
	_check(run2.act_over == "conquered:east" and run2.is_finished(), "그 반격도 못 막으면 게임 오버 (1막 처음부터)")
	var run3 := RunState.new(load("res://data/run/stage1_field.tres"))
	run3.start()
	run3.opening.skip()
	run3.prologue = false
	run3.night_index = 11
	run3.defense.counter = {"day": 12, "realm": "west", "finale": true}
	run3.defense.start_hunters({})
	run3.defense.hunters.held = 3
	run3.defense.finish_hunters()
	# 교단의 진격: 못 막으면 「들킨 영주」
	var run4 := RunState.new(load("res://data/run/stage1_field.tres"))
	run4.start()
	run4.opening.skip()
	run4.prologue = false
	run4.night_index = 9
	run4.territory.secret.hunters_tonight = true
	run4.defense.start_hunters({})
	_check(int(run4.defense.hunters.waves[0].level) == 14 and not run4.defense.hunters.has("counter"), "교단의 진격: 적 레벨 14 (핵심부 +2)")
	run4.defense.hunters.held = 2
	run4.defense.finish_hunters()
	_check(run4.act_over == "exposed", "교단의 진격을 못 막으면 「들킨 영주」로 1막 끝")


## C-141: 메인 하위 단계 (건너뛰기) · 서브 퀘스트 시작 / 끝 / 포기 / 놓침 / 지나침 · 게시판 쪽지 한 번 · 고정 3 · ⚔ 조우 핀 · 저장
func _test_quests() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	for s: Dictionary in OpeningQuest.steps():  # 서장을 끝까지 함 (건너뛴 서장이면 서 영지 서브는 처음 들어설 때)
		run.opening.done.append(String(s.id))
	run.night_index = 3
	run.territory.day = 4
	var q: QuestLog = run.quests
	var lines: Array[String] = []
	q.update(lines)
	_check(q.active_ids().has("sq_west") and q.pinned_ids().has("sq_west") and lines.any(func(l: String) -> bool: return l.begins_with("✦ 새 이야기")), "서장 뒤: ♛ 울음숲의 주인이 저절로 고정 · 「✦ 새 이야기」")
	_check(q.side_line("sq_west").contains("흔적 0/3"), "서 영지 서브 줄: 흔적 0/3 (%s)" % q.side_line("sq_west"))
	# 하위 단계 건너뛰기: 공부를 안 했어도 감찰이 끝나면 단계 끝 · 하위 단계마다 금화 15 · 「찾아온 사람들」
	var gold: int = run.territory.gold
	run.territory.audit.result = {"done": true, "grade": "C"}
	run.night_index = 6
	run.territory.day = 7
	lines.clear()
	q.update(lines)
	_check(run.territory.gold >= gold + QuestRewards.STEP_GOLD * 2 + QuestRewards.row(2).gold, "하위 단계 금화 15 × 2 + 💀2 기본 금화 (%d → %d)" % [gold, run.territory.gold])
	_check(q.recruits.size() == 1 and not (q.recruits[0].picks as Array).is_empty(), "② 끝 → 「찾아온 사람들」 후보 (%s)" % [q.recruits])
	var pick: String = String(q.recruits[0].picks[0])
	var said: String = q.take_recruit(pick)
	_check(said != "" and run.territory.quest_board.recruit_gone.has(pick) and q.recruits.is_empty(), "한 명을 고름 → 합류 (또는 손님방) · 쪽지에 다시 안 나옴 (%s)" % said)
	run.night_index = 7
	run.field_flags["slain:e_t5"] = true
	# ⚔ 조우: 시작 → 다음 날 단계 → 이김 → 끝
	run.field_flags["side:sq_n_relic:start"] = run.current_day()
	lines.clear()
	q.update(lines)
	_check(q.info("sq_n_relic").status == "active" and int(q.info("sq_n_relic").step) == 0, "은빛 순례자: 시작")
	_check(q.side_line("sq_n_relic").contains("⚔ ") and not q.side_line("sq_n_relic").contains("🌙"), "밤 조우 한 줄 = 사냥 ⚔ (C-239): %s" % q.side_line("sq_n_relic"))
	run.night_index += 1
	q.update(lines)
	_check(int(q.info("sq_n_relic").step) == 1, "다음 날 → 2단계 (은도끼 수도사단)")
	var sus: int = run.territory.suspicion
	run.field_flags["side:sq_n_relic:s1"] = run.current_day()
	q.update(lines)
	_check(q.info("sq_n_relic").status == "done" and run.territory.suspicion <= sus, "수도사들을 이김 → 끝 · 의심 −")
	# 지나침 2번 · 먹음 · 놓침
	run.field_flags["side:sq_n_miner:pass"] = 2
	run.field_flags["side:sq_n_trapped_wolf:bad"] = run.current_day()
	q.update(lines)
	_check(q.info("sq_n_miner").status == "passed" and q.ended_ids().has("sq_n_miner"), "두 번 지나침 → 「지나침」 (끝낸 것)")
	_check(q.info("sq_n_trapped_wolf").status == "done" and String(q.info("sq_n_trapped_wolf").note) == "먹음", "피를 마심 → 그 자리에서 끝 (먹음)")
	run.field_flags["side:sq_n_outrider:start"] = run.current_day()
	q.update(lines)
	run.night_index = QuestLog.OUTRIDER_LAST_DAY
	q.update(lines)
	_check(q.info("sq_n_outrider").status == "missed", "척후를 12일까지 못 막음 → 놓침")
	# 게시판: 받으면 ✦ · 포기하면 「포기」 · 다시 안 붙음
	var t: TerritoryLogic = run.territory
	t.buildings.append({"uid": t.next_uid, "id": "quest_board", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.quest_board.offers.clear()
	t.quest_board.fill(t.rng)
	var note: Dictionary = t.quest_board.offers[0]
	t.quest_board.accept(int(note.uid))
	q.update(lines)
	var bid: String = "sq_b_" + String(note.id)
	_check(q.info(bid).status == "active" and String(q.info(bid).branch) == "board", "게시판 쪽지를 받음 → ✦ 📌")
	_check(q.give_up(bid) != "", "일지에서 포기")
	q.update(lines)
	_check(q.info(bid).status == "gave_up", "→ 끝낸 것 「포기」")
	for i in 3:
		t.quest_board.offers.clear()
		t.quest_board.fill(t.rng)
		_check(t.quest_board.offers.all(func(o: Dictionary) -> bool: return String(o.id) != String(note.id)), "포기한 쪽지는 다시 안 붙음 (%d)" % i)
	# 고정 3개까지
	for id: String in q.active_ids():
		q.pin(id, false)
	var actives: Array[String] = q.active_ids()
	run.field_flags["side:sq_n_serfs:start"] = run.current_day()
	run.field_flags["entered:goblin_market"] = true
	run.field_flags["arrived:south"] = true
	q.update(lines)
	actives = q.active_ids()
	for id: String in actives:
		q.pin(id, false)
	for i in mini(actives.size(), 3):
		q.pin(actives[i], true)
	_check(actives.size() >= 4 and q.pinned_ids().size() == 3 and q.pin(actives[3], true) != "", "고정은 3개까지 (%d개 진행 중)" % actives.size())
	# 저장 · 불러오기
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.quests.sides.size() == q.sides.size() and copy.quests.pinned_ids() == q.pinned_ids() and copy.quests.main_stage == q.main_stage and copy.territory.quest_board.history.has(String(note.id)), "저장: 서브 · 고정 · 메인 단계 · 게시판 기록")
	# 퀘스트 전리품: 💀4 = 금색 1장 보장
	q.spoils.append({"title": "울음숲의 주인", "grade": 4})
	_check(not run.spoils.start_quest_spoil().is_empty() and run.spoils.edict_gold_guaranteed() and run.spoils.picks_left == 1, "퀘스트 전리품 💀4 → 금색 1장 보장")
	run.spoils.skip_edict()
	_check(run.spoils.quest_spoil_now.is_empty() and not run.spoils.quest_rewards_pending(), "고르면 끝")
	# 밤: ⚔ 조우 핀 · 지나침 깃발
	var night: NightMapLogic = _night(9)
	night.night_length = 99999
	night.side_state = {}
	var at: String = night.pins_maker.side_site(NightMapLogic.SIDE_MEET["sq_n_trapped_wolf"])
	_check(at != "" and String(night.map.site(at).realm) == "west", "늑대인간 사냥꾼 자리: 서 영지 가지 (%s)" % at)
	var meet: Dictionary = _pin("side", at, [], 1, "sq_n_trapped_wolf")
	meet.side = "sq_n_trapped_wolf"
	night.pins[at] = meet
	night.site = at
	var options: Array = night.site_work.pin_options()
	var pass_opt: String = ""
	for o: Dictionary in options:
		if String(o.label).begins_with("지나간다"):
			pass_opt = String(o.id)
	_check(pass_opt != "", "조우 글 창에 [지나간다] (%s)" % [options.map(func(o: Dictionary) -> String: return String(o.label))])
	night.site_work.act(pass_opt)
	_check(int(night.flags.get("side:sq_n_trapped_wolf:pass", 0)) == 1, "지나감 → pass 1")
	_check(NightMapLogic.GROUP_ICONS.rest == "⛺" and NightMapLogic.GROUP_ICONS.side == "✦", "쉼터 ⛺ · 서브 ✦")


func _test_instant() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 5
	var night: NightMapLogic = run.make_night_map()
	night.night_length = 99999
	night.flags["slain:w_t5"] = true
	night.party_power = 99999.0  # 해골 0
	night.pins = {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"], 1), "w_t3": _pin("beast", "w_t3", ["wolf|sigil_wolf"], 1), "e_t1": _pin("beast", "e_t1", ["wolf"], 1)}
	_check(night.can_instant(night.pins.w_t2) and night.can_instant(night.pins.w_t3) and night.can_instant(night.pins.e_t1), "싸우지 않고 이기기: 해골 0이면 정예가 섞여도 · 낯선 땅이어도 (C-266)")
	night.party_power = 1.0
	_check(not night.can_instant(night.pins.w_t2), "해골이 있으면 즉결 없음")
	night.party_power = 99999.0
	var guest: Dictionary = _pin("beast", "w_t2", ["wolf"], 1)
	guest.guest = "bram"
	_check(not night.can_instant(guest) and not night.can_instant(night.pins_maker.make_pin("boss", "w_t17", [])), "손님 · 강한 몹은 즉결 없음")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(night, "w_t1")
	night.move_to("w_t2")
	var ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(asks.is_empty() and night.instant_asking() and ids == ["fight", "instant"], "도착 → [싸운다] / [즉결] 작은 창 (%s)" % [ids])
	_check(not night.can_move("w_t1") and night.move_block_reason("w_t1") == NightMapLogic.INSTANT_ASK_LINE and night.go_home() == "", "고르는 동안 못 떠남 (도망 없음)")
	var minutes: int = night.minutes
	night.site_work.act("instant")
	_check(asks.size() == 1 and bool(asks[0].get("instant", false)) and not night.instant_asking(), "[즉결] → 요청에 instant")
	# 즉결 = 같은 시드의 [자동] 전투 (전투 화면과 같은 BattleLogic)
	var hp_before: Dictionary = run.hp.duplicate()
	var quick: DarkBattleLogic = run.instant_battle(run.night_encounter(asks[0]), 11)
	var auto: DarkBattleLogic = DarkBattleLogic.from_encounter(run.night_encounter(asks[0]), run)
	auto.rng.seed = 11
	auto.ai_policy = DarkTypes.Policy.CAREFUL
	auto.start()
	auto.run_to_end()
	_check(quick.get_result() == auto.get_result() and quick.get_lord().hp == auto.get_lord().hp and quick.get_reward_gold() == auto.get_reward_gold() and quick.get_blood_to_storage() == auto.get_blood_to_storage() and quick.get_reward_items() == auto.get_reward_items() and quick.get_reward_exp() == auto.get_reward_exp(),
		"즉결 결과 = 같은 시드 자동 전투 결과 (HP %d · 피 %d · 금화 %d)" % [quick.get_lord().hp, quick.get_blood_to_storage(), quick.get_reward_gold()])
	_check(quick.get_result() == BattleOutcome.Result.VICTORY, "약한 늑대 둘: 이김")
	run.battle_done_lines(quick, run.night_encounter(asks[0]))
	RunState.settle_night_battle(quick, night)
	_check(night.minutes == minutes + night.rules.minutes_battle + quick.extra_minutes and night.pin_at("w_t2").is_empty() and int(night.loot.get("blood", 0)) == quick.get_blood_to_storage() and not night.is_waiting_battle(),
		"정산: 밤 시간 +30분 · 핀 끝 · 피 전리품 (전투 화면과 같은 함수)")
	_check(int(run.hp.get("lord", -1)) == quick.get_lord().hp and hp_before != run.hp, "영주 HP가 런에 남음 (%d)" % int(run.hp.get("lord", -1)))
	# 설정 「묻지 않고 즉결」: 창 없이 바로
	night.recruit_points.clear()
	night.instant_no_ask = true
	night.pins["w_t3"] = _pin("beast", "w_t3", ["wolf"], 1)
	night.move_to("w_t3")
	_check(asks.size() == 2 and bool(asks[1].get("instant", false)), "설정 켬: 도착하면 바로 즉결")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	# 털기: 정예 굴림 뒤 정예가 섞이면 보통 전투로
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.loot_more_elite_chance = 1.0
	night.rules.loot_more_elite_from = 1
	night.rules.loot_more_elites = "bandit:sigil_wolf"  # 정예 등급으로 (테스트)
	var camp: Dictionary = night.pins_maker.make_pin("bandit", "w_t4", [])
	camp.level = 1
	camp.battles = ["bandit", "bandit", "bandit"]
	night.pins["w_t4"] = camp
	night.instant_no_ask = false
	night.move_to("w_t4")
	night.site_work.act("instant")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var opts: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	night.site_work.act("instant")
	_check(opts.has("instant") and asks.size() == 4 and bool(asks[3].get("instant", false)) and night.tier(String((asks[3].enemies as Array)[-1])) != BattleTypes.Tier.NORMAL,
		"더 털기: 정예가 섞여도 해골 0이면 그대로 싸우지 않고 이김 (%s · %s · %d)" % [asks[-1].enemies, opts, asks.size()])


## C-160: 저울 −50↓ 「공포의 기운」 · +50↑ 「영지의 기도」가 밤 지도 전투 준비 (night_encounter → from_encounter)로 들어감.
## 실시간 · 영주 차례 멈춤 (C-164) · 즉결 (C-163)이 모두 이 길
func _test_scale_battle_paths() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 5
	var night: NightMapLogic = run.make_night_map()
	night.night_length = 99999
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.pins = {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"], 1)}
	_stand(night, "w_t1")
	night.move_to("w_t2")
	if night.instant_asking():
		night.site_work.act("fight")
	_check(asks.size() == 1, "늑대 무리 전투 요청")
	run.territory.rule_scale = -60
	for stop: bool in [false, true]:
		var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(run.night_encounter(asks[0]), run)
		logic.start()
		var foes: Array = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
		_check(not foes.is_empty() and foes.all(func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.WEAKEN)), "저울 −60 %s: 칙령 없이 적 전원 약화 3초" % ("영주 차례 멈춤" if stop else "실시간"))
	var quick: DarkBattleLogic = run.instant_battle(run.night_encounter(asks[0]), 11)
	_check(is_equal_approx(float(quick.edicts.get("dread_aura", 0.0)), 3.0), "즉결도 같은 시작 효과 (공포의 기운 3초)")
	run.territory.rule_scale = 60
	var kind: DarkBattleLogic = run.instant_battle(run.night_encounter(asks[0]), 11)
	_check(int(kind.edicts.get("land_prayer", 0)) == 10 and not kind.edicts.has("dread_aura"), "저울 +60: 영지의 기도가 전투에 넘어감")
	kind.prayer_used = true
	run.battle_done_lines(kind, run.night_encounter(asks[0]))
	_check(run.prayer_spent and not run.night_encounter(asks[0]).edicts.has("land_prayer"), "기도를 받은 뒤엔 그 밤 다음 전투에 안 넘김")


## C-161: 의심 10구간이 밤 지도에 거는 것
func _test_suspicion_bands() -> void:
	# 종 (90↑): 교회 핀 + 순찰대 핀 하나 더
	var night := _night(10)
	night.suspicion_stage = 3
	night.sus.bell = true
	night.pins_maker.place_pins()
	var bells: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return bool(p.get("bell", false)))
	var churches: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "church")
	_check(bells.size() == 1 and bool(bells[0].patrol) and (bells[0].battles as Array).size() == 2, "90↑ 종: 순찰대 핀 +1 (교회 핀 모두 %d)" % churches.size())
	# 수도원 70↑: 남 영지 적 +1레벨 (핀 레벨 그대로, 전투 레벨 +1)
	var s2 := _night(10)
	var south: String = _realm_site(s2, "south")
	var pin: Dictionary = _pin("beast", south, ["wolf"], 4)
	_check(s2.fight.pin_level(pin) == 4, "의심 낮음: 남 핀 레벨 그대로")
	s2.sus.south_level = 1
	_check(s2.fight.pin_level(pin) == 5 and s2.fight.pin_level(_pin("beast", _realm_site(s2, "east"), ["wolf"], 4)) == 4, "70↑: 남 영지만 +1레벨")
	# 끄나풀 · 현상금 사냥꾼: 그 영지 첫 전투에 섞임 → 이기면 잡은 셈
	var e := _night(10)
	e.sus.spy = true
	e.sus.bounty = true
	var east: String = _realm_site(e, "east")
	_stand(e, east)
	e.pins[east] = _pin("bandit_camp", east, ["bandit|bandit_archer", "bandit"], 3)
	var got: Array = []
	e.battle_requested.connect(func(req: Dictionary) -> void: got.append(req))
	e.fight.request_pin_battle(e.pins[east])
	var first: Dictionary = got[0] if not got.is_empty() else {}
	_check((first.get("enemies", []) as Array).has("baron_spy") and (first.get("enemies", []) as Array).has("bounty_hunter"), "동 첫 전투: 끄나풀 + 현상금 사냥꾼 (%s)" % [first.get("enemies", [])])
	e.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(e.sus.spies_caught == 1 and e.sus.hunters_caught == 1, "이기면 잡은 셈 (끄나풀 1 · 사냥꾼 1)")
	if int(e.pins[east].index) < (e.pins[east].battles as Array).size():
		e.fight.request_pin_battle(e.pins[east])
		_check(not (got[-1].enemies as Array).has("baron_spy"), "같은 영지 두 번째 전투: 안 섞임")
		e.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	# 늑대 거래: 시야 +1 · 지원 (서 전투 한 번)
	var w := _night(10)
	var west: String = _realm_site(w, "west")
	var base_sight: int = w.sight_of(west)
	w.sus.wolf = "sight"
	_check(w.sight_of(west) == base_sight + 1 and w.sight_of(_realm_site(w, "east")) == w.rules.sight_steps, "늑대 거래 시야: 서 영지 +1칸")
	w.sus.wolf = "ally"
	_stand(w, west)
	w.pins[west] = _pin("beast", west, ["wolf"], 2)
	var reqs: Array = []
	w.battle_requested.connect(func(req: Dictionary) -> void: reqs.append(req))
	w.fight.request_pin_battle(w.pins[west])
	_check(not reqs.is_empty() and String(reqs[0].guest) == "wolf", "늑대 거래 지원: 서 전투에 손님 「wolf」")
	# 저장
	var copy := NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(e.to_dict())), e.rules)
	_check(copy.sus.spy and copy.sus.spies_caught == 1 and copy.sus.fought.has("east"), "중단 저장: 밤 의심 효과")
	# 런: 밤 시작 때 채움 · 밤 끝에 잡은 것 → 영지
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.opening.skip()
	run.prologue = false
	run.territory.suspicion = 85
	run.territory.blood = 100
	var rn: NightMapLogic = run.make_night_map()
	_check(rn.sus.value == 85 and rn.sus.spy and rn.sus.bounty and rn.sus.south_level == 1 and not rn.sus.bell, "런: 의심 85 → 끄나풀 · 사냥꾼 · 수도원 +1 · 종 없음")
	rn.sus.spies_caught = 1
	rn.sus.hunters_caught = 1
	rn.minutes = rn.night_length - 60
	var gold0: int = run.territory.gold
	var sus0: int = run.territory.suspicion
	run.end_night_map(rn)
	var notes: Array = run.last_night.get("notes", [])
	_check(run.territory.secret.bounty_scraps == 1 and run.territory.gold >= gold0 + run.territory.rules.bounty_gold and run.territory.suspicion < sus0 and notes.any(func(n: String) -> bool: return n.contains("끄나풀")), "밤 끝: 조각 1 · 금화 +15 · 의심 −5 · 새벽 한 줄")
