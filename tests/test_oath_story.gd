extends SceneTree
## 새 이야기 (C-228) 서약 규칙 + 1일 밤: 합류 = 영주 스킬 하나 · 10레벨 + 다섯 명 = 12개 · 저장 · 굴 잠김 · 서 4칸 싸움 하나 (브란 구출) · 27단계 표 · 기존 새 게임은 그대로.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_oath_story.gd

const FIVE: Dictionary = {"h_brann": "dh_bless", "h_bram": "dh_stroke", "h_kas": "dh_veil", "h_sera": "dh_snuff", "h_elin": "dh_oath"}
var _failures: int = 0


func _init() -> void:
	_rules()
	_roof()
	_night()
	_late_first_night()
	_second_night()
	_unready_second_night()
	_prologue_levels()
	_party_slots()
	_refines_and_bosses()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _new_run(seed_value: int = 3) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = seed_value
	run.start()
	TestPreset.to_first_night(run)
	return run


func _known(run: RunState) -> Array:
	return run.training.lord_known().map(func(s: SkillData) -> String: return s.id)


func _join(run: RunState, named: String) -> void:
	var data: RescueData = RescueData.of(named)
	run.add_hunter(data.join_star, data.job, data.display_name, named)


func _reload(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


## 「지붕 하나」 (p_hut)는 집을 놓아야 끝남: 앞 단계에서 지은 벌목장만으로는 안 끝남
func _roof() -> void:
	print("[지붕 하나]")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	var t: TerritoryLogic = run.territory
	t.buildings.append({"uid": 9921, "id": "lumber_yard", "pos": Vector2i(0, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	_check(run.opening._first_building("lumber_yard").size() > 0 and not run.opening._met("p_hut", {}), "벌목장만 있으면 「지붕 하나」는 안 끝남")
	t.buildings.append({"uid": 9922, "id": "hovel", "pos": Vector2i(4, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	_check(run.opening._met("p_hut", {}), "움막을 놓으면 (공사 중이어도) 끝남")


func _rules() -> void:
	print("[서약 규칙]")
	var run: RunState = _new_run()
	_check(_known(run).is_empty() and run.training.lord_equipped().is_empty() and _reload(run).training.lord_known().is_empty(), "처음엔 낚아채기만 (스킬 없음) %s" % [_known(run)])
	for named: String in FIVE:
		var one: RunState = _new_run()
		_join(one, named)
		_check(_known(one) == [FIVE[named]] and one.rescue_log.oath_scenes == ([named] as Array[String]), "%s 합류 → %s 하나 · 장면 하나" % [named, FIVE[named]])
	_join(run, "h_bram")
	_check(run.training.lord_equipped() == (["dh_stroke"] as Array[String]), "하겐 합류: 한 획 하나만 (1번 칸) %s" % [run.training.lord_equipped()])
	_check(run.rescue_log.grant_oath("h_bram") == "" and run.rescue_log.grant_oath("h_odo") == "" and run.rescue_log.grant_oath("") == "", "같은 사람 두 번 · 1막 다섯이 아닌 사람 · 이름 없는 동료는 없음")
	var back: RunState = _reload(run)
	_check(_known(back) == _known(run) and back.rescue_log.oath_done == run.rescue_log.oath_done and back.rescue_log.grant_oath("h_bram") == "", "저장하고 불러와도 그대로 · 두 번 안 줌")
	var old: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()).replace("dh_stroke", "dh_whisper"))
	var moved: RunState = RunState.from_dict(run.plan, old)
	_check(_known(moved) == _known(run) and moved.training.lord_equipped() == run.training.lord_equipped(), "하겐에게 속삭임을 받은 옛 저장 → 한 획 %s" % [_known(moved)])
	_join(moved, "h_brann")
	_check(_known(moved).has("dh_bless") and _known(moved).has("dh_stroke"), "그다음 브란 → 피의 가호")
	var before: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))  # 순서를 바꾸기 전 저장 (C-320 전): 브란이 속삭임을 줌
	before.rescue_log.oath_done = ["h_bram", "h_brann"]
	before.training.cards.lord = ["dh_stroke", "dh_whisper"]
	before.training.lord_loadout = ["dh_stroke", "dh_whisper"]
	var filled: RunState = RunState.from_dict(run.plan, before)
	_check(_known(filled) == ["dh_stroke", "dh_whisper", "dh_bless"] and _known(_reload(filled)).size() == 3, "순서를 바꾸기 전 저장: 속삭임은 그대로, 피의 가호를 더 받음 %s" % [_known(filled)])
	var veiled: RunState = _new_run()  # 박쥐 장막 · 피의 가호는 서약 전 옛 규칙에서 레벨업으로 배웠어도 저장해도 남음
	for id: String in ["dh_veil", "dh_bless"]:
		veiled.training.skill_offer = {"unit_id": "lord", "level": 2, "ids": [id]}
		veiled.training.choose_skill(id)
	_check(_known(_reload(veiled)) == ["dh_veil", "dh_bless"] and _reload(veiled).training.lord_equipped() == (["dh_veil", "dh_bless"] as Array[String]), "레벨업으로 배운 박쥐 장막 · 피의 가호는 불러와도 남음 %s" % [_known(_reload(veiled))])
	var had: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))  # 시작 둘을 끼고 있던 저장
	had.training.lord_loadout = ["dh_veil", "dh_bless", "dh_stroke"]
	_check(RunState.from_dict(run.plan, had).training.lord_equipped() == (["dh_stroke"] as Array[String]), "시작 둘을 끼고 있던 저장: 한 획만 남음")
	print("[C-308: 레벨업은 강화만 · 새 스킬은 서약 다섯]")
	for seed_value in 12:
		var full: RunState = _new_run(seed_value + 1)
		var order: Array = FIVE.keys()
		full.shuffle(order)
		var picks: Array[int] = []
		var bad: int = 0
		for lv in range(1, 13):
			full.levels["lord"] = lv
			for i in 9:
				var offer: Dictionary = full.training.next_skill_pick()
				if offer.is_empty():
					break
				bad += offer.ids.filter(func(id: String) -> bool: return not String(id).begins_with("refine_")).size() + (0 if offer.ids.size() == 3 and offer.ids.any(func(id: String) -> bool: return id.ends_with(":" + LordTraining.SNATCH)) else 1)
				picks.append(int(offer.level))
				full.training.choose_skill(String(offer.ids[0]))
			if lv % 2 == 1 and not order.is_empty():
				_join(full, order.pop_back())
		var ids: Array = _known(full)
		var unique: Dictionary = {}
		for id: String in ids:
			unique[id] = true
		if seed_value == 0 or ids.size() != 5 or unique.size() != 5 or bad > 0 or picks != ([2, 4, 6, 8, 10] as Array[int]):
			_check(ids.size() == 5 and unique.size() == 5 and bad == 0 and not full.training.lord_refines.is_empty() and picks == ([2, 4, 6, 8, 10] as Array[int]), "씨앗 %d: 스킬 %d개 (서약만) · 고른 레벨 %s · 강화가 아닌 후보 %d번" % [seed_value + 1, ids.size(), picks, bad])


## C-308: 낚아채기 강화 값 · 경계 강적의 피 · 저장
func _refines_and_bosses() -> void:
	print("[C-308: 낚아채기 강화 · 경계 강적의 피]")
	var run: RunState = _new_run(4)
	_check(run.training.lord_known().is_empty(), "시작: 낚아채기만")
	run.levels["lord"] = 2
	var offer: Dictionary = run.training.next_skill_pick()
	_check(offer.ids.size() == 3 and offer.ids.all(func(id: String) -> bool: return id.ends_with(":" + LordTraining.SNATCH)), "아는 스킬이 없으면 셋 다 낚아채기 강화 %s" % [offer.ids])
	for id: String in ["refine_cd:snatch", "refine_pow:snatch", "refine_blood:snatch"]:
		run.training.skill_offer = {"unit_id": "lord", "level": 2, "ids": [id]}
		run.training.choose_skill(id)
	var back: RunState = _reload(run)
	_check(int(back.training.lord_refines[LordTraining.SNATCH].cd) == 1 and int(back.training.lord_refines[LordTraining.SNATCH].pow) == 1 and int(back.training.lord_refines[LordTraining.SNATCH].blood) == 1, "낚아채기 강화 저장 %s" % [back.training.lord_refines])
	run.leave_territory()
	var logic := DarkBattleLogic.new()
	logic.dark = DarkRules.kept()
	var plain: float = logic.snatch_cooldown()
	logic.snatch_up = run.training.lord_refines[LordTraining.SNATCH]
	_check(logic.snatch_cooldown() < plain, "재사용 %.2f → %.2f초" % [plain, logic.snatch_cooldown()])
	run.training.skill_offer = {}
	run.training.skill_done["lord"] = 2
	_check(run.training.next_skill_pick().is_empty(), "강적을 안 이겼으면 새 스킬 없음")
	run.territory.strong_kills = 1
	offer = run.training.next_skill_pick()
	_check(bool(offer.get("boss", false)) and offer.ids.size() == 3 and offer.ids.all(func(id: String) -> bool: return id.begins_with("dh_") and not RescueLog.oath_skill_ids().has(id)), "경계 강적 하나 → 서약에 없는 스킬 셋 중 하나 %s" % [offer.ids])
	run.training.choose_skill(String(offer.ids[0]))
	_check(run.training.lord_known().size() == 1 and run.training.next_skill_pick().is_empty() and int(run.training.skill_done["lord"]) == 2, "하나 배우면 끝 (레벨업은 그대로)")


## C-308: 길드가 없어도 두 칸, 길드 레벨마다 하나씩
func _party_slots() -> void:
	print("[C-308: 길드와 파티 칸]")
	var run: RunState = _new_run(5)
	_check(run.hunter_slots() == 2 and run.guild_level() == 0, "길드 없이 두 칸")
	var got: Array[int] = []
	for level in [1, 2, 3]:
		run.territory.buildings = run.territory.buildings.filter(func(b: Dictionary) -> bool: return b.id != "hunters_guild")
		run.territory.buildings.append({"uid": 900 + level, "id": "hunters_guild", "pos": Vector2i.ZERO, "days_left": 0, "assigned": "", "level": level, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
		got.append(run.hunter_slots())
	_check(got == [3, 4, 5], "길드 1 · 2 · 3레벨 = %s칸" % [got])


func _win(night: NightMapLogic, run: RunState) -> void:
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	run.opening.tick({"night": night})


func _night_of(run: RunState, asks: Array) -> NightMapLogic:
	run.depart()
	var night: NightMapLogic = run.make_night_map()
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	run.opening.tick({"night": night})
	return night


## 그 자리로 가서 싸움이 걸릴 때까지
func _go(night: NightMapLogic, at: String) -> void:
	night.move_to(at)
	if not night.is_waiting_battle() and night.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "fight"):
		night.site_work.act("fight")


func _night() -> void:
	print("[1일 밤]")
	var run: RunState = _new_run()
	_check(OpeningQuest.steps().size() == 23 and OpeningQuest.table().chapters.size() == 6, "23단계 · 6장 (6장 = 4일 농장 · 길드)")
	var asks: Array = []
	var night: NightMapLogic = _night_of(run, asks)
	_check(String(run.opening.current(true).id) == "p_wolves", "1일 낮은 끝낸 것으로, 늑대부터 (%s)" % String(run.opening.current(true).id))
	_check(run.quests.main_site(night.flags) == "w_t1", "할 일 ★ 줄 · 오늘의 목표 자리: 늑대는 서 1칸 (%s)" % run.quests.main_site(night.flags))
	for at: String in ["w_t1", "w_t2"]:
		_go(night, at)
		_solo(run, asks[-1], at)
		_win(night, run)
	night.move_to("w_t3")
	_check(run.quests.main_site(night.flags) == "w_t3", "우두머리 뒤: 큰 발자국은 서 3칸 (%s)" % run.quests.main_site(night.flags))
	night.site_work.act("search")
	_check(_known(run).is_empty(), "우두머리를 이겨도 새 스킬을 안 줌")
	_go(night, "w_t4")
	var first: Dictionary = asks[-1]
	_check(String(first.oath_rescue) == "h_brann" and run.night_encounter(first).dark_kind == "rescue", "서 4칸: 브란 구출 전투 (%s)" % night.pin_here().title)
	_solo(run, first, "브란 구출")
	# 못 구하고 새벽 → 다음 밤에도 구할 때까지 그 자리
	var run2: RunState = _reload(run)
	run2.field_flags = night.flags.duplicate()
	var asks2: Array = []
	var night2: NightMapLogic = _night_of(run2, asks2)
	_check(String(night2.pin_at("w_t4").get("oath_rescue", "")) == "h_brann" and night2.move_block_reason("w_t5") != "", "못 구한 밤 뒤: 같은 자리에 브란, 굴은 잠김")
	night.recruited.connect(run.rescue_log.on_rescued)
	_win(night, run)
	_check(run.opening.is_done("p_rescue") and _known(run) == ["dh_bless"] and run.rescue_log.oath_scenes.is_empty() and run.hunter_list.size() == 1 and String(run.hunter_list[0].named) == "h_brann", "이기면 브란 합류 · 피의 가호 하나 · 서약 장면은 전투 안에서 봄")
	_check(run.gear_rack.exclusives.get("h_brann", "") == "core" and night.party_ids.size() == 2 and run.tonight_party_ids().size() == 2, "브란의 전용 재료 · 그 밤부터 함께 %s" % [night.party_ids])
	_check(_reload(run).prologue_mates().size() == 1 and String(night.pin_here().get("kind", "")) != "breath", "저장 · 불러와도 동행 · 아직 숨 고르기 자리 없음")
	_check(String(run.opening.current(true).id) == "p_return1", "이기면 울음소리 → 귀환 단계")
	_check(run.quests.main_site(night.flags) == OpeningQuest.HOME_SITE and not night.map.site(OpeningQuest.HOME_SITE).is_empty(), "귀환 단계의 자리는 성 (%s)" % run.quests.main_site(night.flags))
	_check(night.move_block_reason("w_t5") == NightMapLogic.TOO_EARLY_LINE and night.strong_lock_reason("w_t5") == NightMapLogic.TOO_EARLY_LINE, "송곳니 굴: 「%s」" % night.move_block_reason("w_t5"))
	run.opening.tick({"returned": true})
	_check(run.opening.is_done("p_return1") and not run.opening.is_done("p_depart2") and String(run.opening.current(false).id) == "p_canteen", "귀환 → 다음은 2일 낮 식당 (4장 단계는 아직)")
	_check(run.opening.tick({"night": night}).is_empty() and not run.opening.is_done("p_depart2"), "귀환을 끝낸 그 밤에는 다음 밤의 출발 단계가 안 끝남")
	night.flags[NightMapLogic.READY_FLAG] = true
	_check(night.move_block_reason("w_t5") != NightMapLogic.TOO_EARLY_LINE and not night.breath_ready(), "2일 낮 준비를 끝냈으면 굴이 열림 (숨 고르기는 하겐을 구한 뒤)")


## 스킬 없이 낚아채기만으로 이기나 (1일 밤, 하겐의 서약 전)
func _solo(run: RunState, ask: Dictionary, label: String) -> void:
	var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(ask), 1)
	_check(logic.lord_skills.is_empty(), "%s: 전투에도 스킬이 없음 (%d)" % [label, logic.lord_skills.size()])
	for policy: Array in [["낚아채기만", DarkTypes.Policy.SNATCH_ONLY], ["조심스러운 손", DarkTypes.Policy.CAREFUL]]:
		var r: Array = _many(run, ask, policy[1])
		_check(r[0] == 20, "%s %s: %d / 20판 · 한 판 %.1f초" % [label, policy[0], r[0], r[1]])


## 요청한 싸움을 여러 판: [이긴 판, 한 판 평균 초, 본모습이 나온 판]. form = 첫 본모습 장면을 켬 (화면의 [자동]처럼 바로 누름)
func _many(run: RunState, ask: Dictionary, policy: DarkTypes.Policy, form: bool = false, press: bool = true) -> Array:
	var wins: int = 0
	var seconds: float = 0.0
	var shown: int = 0
	var clouds_ok: int = 0
	for seed_value in range(1, 21):
		var logic := run.dark_battle(run.night_encounter(ask), seed_value)
		logic.rng.seed = seed_value
		logic.ai_policy = policy
		if form:
			for u: DarkUnit in logic.stage_units:
				if u.data.id == "ash_fang":
					logic.bare_at_half = u
			var seen: Array = [0, 0]
			logic.moon_bared.connect(func() -> void:
				seen[0] += 1
				if press:
					logic.use_true_form())
			logic.clouds_back.connect(func() -> void: seen[1] += 1)
			logic.run_to_end(600.0)
			shown += 1 if seen[0] == 1 else 0
			clouds_ok += 1 if seen[1] == 1 or logic.true_form_left > 0.0 or logic.bare_left > 0.0 or logic.is_over() else 0
		else:
			logic.run_to_end(600.0)
		wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
		seconds += logic.time
	return [wins, seconds / 20.0, shown, clouds_ok]


## 송곳니를 이긴 뒤의 옆길 (C-269): 짐승 → 보물 → 도적. 가도 되고 안 가도 됨
func _side_path(run: RunState, night: NightMapLogic, asks: Array) -> void:
	var sites: Array = NightMapLogic.SIDE_PATH.keys()
	_check(night.side_open() and not night.returned and sites.all(func(at: String) -> bool: return night.site_visible(at) and not night.pin_at(at).is_empty()), "송곳니를 이기면 옆길 세 자리가 보임")
	_check(night.move_block_reason("w_b1_1") != "" and night.home_minutes() + night.minutes < night.night_length, "다른 옆길은 아직 안개 · 바로 돌아가도 됨 (%s)" % night.clock_text())
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(back.side_open() and not back.pin_at("w_b0_3").is_empty(), "저장 · 불러와도 옆길이 열려 있음")
	night.move_to("w_t4")
	_check(not night.breath_ready(), "숨 고르기는 송곳니 앞에서만: 다친 채로 갈지 돌아갈지 고름")
	night.move_to("w_t3")
	for h: float in [1.0, 0.6, 0.3]:  # 숨을 고른 뒤 · 다친 채
		for u: UnitData in run.tonight_party():
			run.hp[u.id] = roundi(run.unit_view(u.id).max_hp * h)
		night.party_power = run.party_power()
		var skulls: Array = ["w_b0_1", "w_b0_3"].map(func(at: String) -> int: return night.fight.danger(night.pin_at(at)))
		_check(h < 1.0 or skulls.max() <= 1, "옆길 해골 (HP %d%%): %s · 파티 %d · 적 %d" % [roundi(h * 100.0), skulls, roundi(night.party_power), roundi(night.fight.foe_power(night.pin_at("w_b0_3")))])
	for u: UnitData in run.tonight_party():
		run.hp.erase(u.id)
	for at: String in ["w_b0_1", "w_b0_3"]:
		var before: int = asks.size()
		if at == "w_b0_3":
			var gold: int = int(night.loot.get("gold", 0))
			night.move_to("w_b0_2")  # 보물은 닿으면 저절로 열림
			_check(int(night.loot.get("gold", 0)) > gold, "숨겨 둔 짐: 금화 +%d (%s · %s)" % [int(night.loot.get("gold", 0)) - gold, night.site, night.loot])
		_go(night, at)
		_check(asks.size() > before and String(asks[-1].dark_kind) == "night" and int(asks[-1].get("lesson", 0)) == 0, "%s: 보통 밤 전투 (%s)" % [at, asks[-1].enemies])
		if asks.size() <= before:
			return
		for group: String in [String((NightMapLogic.SIDE_PATH[at] as Dictionary).foes)]:  # 나올 수 있는 무리마다
			var ask: Dictionary = (asks[-1] as Dictionary).duplicate(true)
			ask.enemies = Array(group.split("|"))
			ask["dark_mult"] = night.fight.foe_mult({"site": at, "kind": String(night.pin_at(at).kind), "battles": [group], "level": ask.enemy_level, "index": 0, "done": false})
			var r: Array = _many(run, ask, DarkTypes.Policy.CAREFUL)
			_check(r[0] >= 17, "  %s: %d / 20판 · 한 판 %.1f초" % [group, r[0], r[1]])
		_win(night, run)
	_check(night.home_minutes() + night.minutes < night.night_length, "다 돌아도 해 뜨기 전에 돌아옴 (%s)" % night.clock_text())

## 「장부에 오르기」: 2일에는 안 나오고, 3일 대장간 뒤 또는 12:00부터 한 번
func _ledger_when() -> void:
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	run.opening.done.append("p_canteen")
	t.day = 2
	t.minute = 700
	_check(not OpeningFlow.ledger_due(run.opening, t), "2일에는 장부 이야기 없음")
	t.day = 3
	t.minute = 60
	_check(not OpeningFlow.ledger_due(run.opening, t), "3일 아침에도 아직")
	run.opening.done.append("p_smithy")
	_check(OpeningFlow.ledger_due(run.opening, t), "3일 대장간을 놓으면 장부 이야기")
	run.opening.done.erase("p_smithy")
	t.minute = 360
	_check(OpeningFlow.ledger_due(run.opening, t), "대장간이 늦어도 12:00에는 나옴")
	t.audit.ledger_told = true
	_check(not OpeningFlow.ledger_due(run.opening, t), "한 번만")


## 1일 밤을 못 끝내고 (바로 귀환) 맞은 2일 낮: 낮 단계 (식당 · 창고 · 농사)는 그대로 나아가고, 남은 1일 밤 단계는 2일 밤에 이어짐
func _late_first_night() -> void:
	print("[1일 밤을 못 끝낸 2일 낮]")
	_ledger_when()
	var run: RunState = _new_run()
	var night: NightMapLogic = _night_of(run, [])
	run.opening.tick({"returned": true, "night": night})
	_check(run.opening.is_done("p_depart") and not run.opening.is_done("p_return1") and String(run.opening.current(false).id) == "p_wolves", "바로 귀환: 1일 밤 단계는 남음 (1일에는 그대로 늑대 줄)")
	var t: TerritoryLogic = run.territory
	_check(not run.opening.passed("p_return1"), "1일에는 꼭 따라가기 2일 단계 (식당 · 요리사)가 안 열림")
	t.day = 2
	var waits: Array = (load("res://data/territory/guide.tres").oath_steps as Array).filter(func(s: Dictionary) -> bool: return String(s.get("after", "")) == "p_return1").map(func(s: Dictionary) -> String: return String(s.id))
	_check(waits.has("h_canteen") and run.opening.passed("p_return1") and not run.opening.is_done("p_return1"), "2일 낮: 귀환 단계가 남아도 꼭 따라가기 식당 단계 (h_canteen)가 열림 %s" % [waits])
	_check(String(run.opening.current(false).id) == "p_canteen" and run.opening.line(false).contains("따뜻한 한 끼"), "2일 낮: 식당부터 (%s)" % run.opening.line(false))
	_check(String(run.opening.current(true).id) == "p_wolves", "밤 차례는 그대로 늑대")
	var grain: int = t.logistics.stock("grain")
	t.buildings.append({"uid": 9911, "id": "canteen", "pos": Vector2i(0, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	t.buildings.append({"uid": 9912, "id": "storehouse", "pos": Vector2i(4, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	t.book.people[0]["work_pref"] = 9911
	t.book.people[0]["job_pref"] = "cook"
	var ids: Array = run.opening.tick().map(func(s: Dictionary) -> String: return String(s.id))
	_check(ids == ["p_canteen", "p_storage"] and t.logistics.stock("grain") > grain, "식당 · 창고 단계가 끝나고 보상도 받음 %s" % [ids])
	_check(not run.field_flags.has(NightMapLogic.READY_FLAG), "송곳니 굴은 1일 밤 귀환 단계까지 끝내야 열림")
	_check(String(run.opening.current(false).id) == "p_farm", "다음은 농사 연구 (%s)" % run.opening.current(false).id)
	t.research.current = "farming"
	run.opening.tick()
	_check(run.opening.is_done("p_farm") and String(run.opening.current(false).id) == "p_beds" and run.opening.line(false).contains("누울 자리"), "농사 다음은 누울 자리 (%s)" % run.opening.line(false))
	_check(run.opening.line(false).ends_with(OpeningQuest.BEDS_COUNT % [t.housing(), OpeningQuest.BEDS_GOAL]), "누울 자리 줄 끝에 지금 침대 / 필요한 침대 (%s)" % run.opening.line(false))
	var beds_short: int = OpeningQuest.BEDS_GOAL - t.housing()  # 움막은 1인용: 첫날 움막 + 하나 더
	_check(beds_short >= 1 and BuildUnlocks.STEP_BUILDINGS["p_beds"] == ["hovel"], "침대가 모자람 (%d칸)" % beds_short)
	for i in beds_short - 1:
		t.buildings.append({"uid": 9920 + i, "id": "hovel", "pos": Vector2i(8 + i * 2, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	_check(run.opening.tick().is_empty() and not run.opening.is_done("p_beds"), "목표보다 하나 모자라면 안 끝남")
	grain = t.logistics.stock("grain")
	t.buildings.append({"uid": 9919, "id": "hovel", "pos": Vector2i(8, 4), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	run.opening.tick()
	_check(run.opening.is_done("p_beds") and t.logistics.stock("grain") == grain + 5, "공사 중인 움막까지 세어 둘이면 끝 · 곡식 5")
	_bellows(run)
	var old_save := OpeningQuest.new(run)
	old_save.load_dict({"done": ["p_farm", "p_spoils"]})
	_check(old_save.is_done("p_beds"), "누울 자리가 생기기 전에 3일로 넘어간 저장: 지나간 것으로")
	_check(run.opening.is_done("p_farm") and String(run.opening.current(false).id) == "p_wolves" and run.opening.line(false).contains(OpeningQuest.WAIT_DUSK_OATH) and run.opening.number("p_wolves") == 5,
		"낮 단계를 다 하면 줄은 남은 밤 단계 (%s)" % run.opening.line(false))
	_check(run.opening.tick().is_empty() and not run.opening.is_done("p_depart2"), "낮에는 밤 단계가 안 끝남")
	var run2: RunState = _reload(run)
	_check(String(run2.opening.current(false).id) == "p_wolves" and run2.opening.done == run.opening.done, "저장 · 불러와도 그대로")
	var asks: Array = []
	var night2: NightMapLogic = _night_of(run2, asks)
	night2.recruited.connect(run2.rescue_log.on_rescued)
	_check(String(run2.opening.current(true).id) == "p_wolves" and night2.fang_too_early() and String(night2.pin_at("w_t3").get("oath_rescue", "")) == "" and String(night2.pin_at("w_t4").get("oath_rescue", "")) == "h_brann",
		"2일 밤: 늑대부터 이어짐 · 굴은 잠김 · 서 4칸에 브란")
	for at: String in ["w_t1", "w_t2"]:
		_go(night2, at)
		_win(night2, run2)
	night2.move_to("w_t3")
	night2.site_work.act("search")
	run2.opening.tick({"night": night2})
	_go(night2, "w_t4")
	_win(night2, run2)
	_check(run2.opening.is_done("p_rescue") and String(run2.opening.current(true).id) == "p_return1", "순서대로 늑대 → 우두머리 → 발자국 → 브란 → 울음소리 (%s)" % run2.opening.current(true).id)
	run2.opening.tick({"returned": true, "night": night2})
	_check(run2.opening.is_done("p_return1") and not run2.opening.is_done("p_depart2") and run2.field_flags.has(NightMapLogic.READY_FLAG) and String(run2.opening.current(false).id) == "p_depart2",
		"귀환 → 굴이 열리고, 다음 밤의 출발 단계는 아직 (%s)" % run2.opening.current(false).id)



## 2일 밤 (C-267 · C-320): 북쪽 산길에서 하겐 구출 → 숨 고르기 → 잿빛 송곳니 (HP 절반에서 첫 본모습) → 귀환
func _second_run(named: String) -> RunState:
	var run: RunState = _new_run()
	_join(run, named)
	if named == "h_bram":
		run.opening.bram = "joined"
	run.rescue_log.oath_scenes.clear()
	for s: Dictionary in OpeningQuest.steps():
		if int(s.chapter) <= 3 and not run.opening.done.has(String(s.id)):
			run.opening.done.append(String(s.id))
	for flag: String in ["opening:p_wolves", "clue:west_tutorial:1", "clue:west_tutorial:2", "clue:west_tutorial:3", "opening:p_howl", NightMapLogic.READY_FLAG]:
		run.field_flags[flag] = true
	return run


func _second_night() -> void:
	print("[2일 밤]")
	var old_night: NightMapLogic = _night_of(_second_run("h_bram"), [])
	_check(String(old_night.pin_at("w_t3").get("title", "")) == "길목의 무리" and old_night.pin_at("w_t4").get("oath_rescue", "") != "h_brann", "하겐을 이미 구한 옛 저장: 길목은 전처럼 늑대 넷")
	var run: RunState = _second_run("h_brann")
	var asks: Array = []
	var night: NightMapLogic = _night_of(run, asks)
	night.recruited.connect(run.rescue_log.on_rescued)
	_check(run.opening.is_done("p_depart2") and String(run.opening.current(true).id) == "p_pack", "출발 → 북쪽 산길 (%s)" % run.opening.current(true).id)
	_check(night.pin_at("w_t1").is_empty() and night.pin_at("w_t2").is_empty() and night.pin_at("w_t3").is_empty() and String(night.pin_at("n_t3").get("oath_rescue", "")) == "h_bram", "끝낸 자리는 비고 북 3칸에 하겐 (%s)" % night.pin_at("n_t3").get("title", ""))
	_check(night.move_block_reason("n_t1") == "" and night.move_block_reason("e_t1") == NightMapLogic.WEST_NORTH_LINE and not night.prologue_site("n_t4"), "2일 밤: 북쪽 산길은 3칸까지, 동쪽은 아직")
	_check(night.move_block_reason("w_t5").contains("하겐"), "송곳니 굴은 하겐과 함께 (%s)" % night.move_block_reason("w_t5"))
	night.move_to("n_t1")
	night.move_to("n_t2")
	_go(night, "n_t3")
	_check(not asks.is_empty() and run.night_encounter(asks[-1]).dark_kind == "rescue", "산길: 하겐 구출 전투")
	for policy: Array in [["낚아채기만", DarkTypes.Policy.SNATCH_ONLY], ["조심스러운 손", DarkTypes.Policy.CAREFUL]]:
		var r: Array = _many(run, asks[-1], policy[1])
		_check(r[0] == 20, "산길 %s: %d / 20판 · 한 판 %.1f초" % [policy[0], r[0], r[1]])
	_win(night, run)
	_check(_known(run) == ["dh_bless", "dh_stroke"] and run.opening.bram == "joined" and run.opening.bram_id() != "" and night.party_ids.size() == 3 and not run.gear_rack.exclusives.has("h_bram"), "하겐 합류 · 한 획 · 셋이 함께 · 그의 재료는 송곳니에게서 %s" % [night.party_ids])
	_check(run.opening.is_done("p_pack") and not night.prologue_locked("w_t4"), "이기면 다음은 송곳니 (%s)" % run.opening.current(true).id)
	for at: String in ["n_t2", "w_t2", "w_t3"]:  # 산길에서 오솔길로 서쪽 숲에
		night.move_to(at)
	_check(night.site == "w_t3", "북 2칸 → 서 2칸 오솔길로 그 밤에 서쪽으로 (%s, %d분)" % [night.site, night.minutes])
	night.move_to("w_t4")
	_check(night.breath_ready(), "서 4칸 숨 고르기")
	night.site_work.act("breath")
	run.opening.tick({"night": night})
	_go(night, "w_t5")
	_check(int(asks[-1].lesson) == 4 and String(asks[-1].dark_stage) == "pro_fang", "잿빛 송곳니: 안내 4")
	for policy: Array in [["낚아채기만 · 본모습 안 누름", DarkTypes.Policy.SNATCH_ONLY, false], ["조심스러운 손 · 본모습", DarkTypes.Policy.CAREFUL, true]]:
		var r: Array = _many(run, asks[-1], policy[1], true, policy[2])
		_check(r[0] == 20 and r[2] == 20 and r[3] == 20, "송곳니 %s: %d / 20판 · 한 판 %.1f초 · 구름이 걷힌 판 %d" % [policy[0], r[0], r[1], r[2]])
	var blood: int = int(night.loot.get("blood", 0))
	_win(night, run)
	_check(run.opening.is_done("p_fang") and int(night.loot.get("blood", 0)) == roundi(night.blood_full / 3.0) and int(night.loot.blood) >= blood + 2, "송곳니까지 이 밤에 번 영지 피 %d → %d (비율 전 %d의 1/3, C-321)" % [blood, int(night.loot.blood), int(night.blood_full)])
	_side_path(run, night, asks)
	run.opening.tick({"returned": true, "night": night})
	_check(String(run.opening.current(false).id) == "p_spoils", "귀환 → 3일 낮 첫 전리품 (%s)" % run.opening.current(false).id)
	# 「누울 자리」를 안 끝낸 채 송곳니를 잡음: 5장 낮 단계가 먼저, 누울 자리는 뒤로 (침대를 채우면 차례가 아니어도 끝)
	var op: OpeningQuest = run.opening
	var t: TerritoryLogic = run.territory
	_check(op.is_done("p_bellows"), "송곳니를 잡으면 「식은 화덕」은 지나간 것으로")
	op.done.erase("p_beds")
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool:
		var data: BuildingData = TerritoryLogic.building_data(String(b.id))
		return data == null or data.beds == 0 or String(b.get("ruin", "")) != "")
	_check(String(op.current(false).id) == "p_spoils" and op.passed("p_beds") and not op.is_done("p_beds") and op.active(), "누울 자리를 안 끝내고 송곳니를 잡아도 다음 낮은 첫 전리품 (%s)" % op.current(false).id)
	op.note("spoils")
	var ids: Array = op.tick().map(func(s: Dictionary) -> String: return String(s.id))
	_check(ids.has("p_spoils") and not ids.has("p_beds"), "첫 전리품은 끝나고 누울 자리는 남음 %s" % [ids])
	var need: int = OpeningQuest.BEDS_GOAL
	for i in need:
		t.buildings.append({"uid": 9940 + i, "id": "hovel", "pos": Vector2i(8 + i * 2, 8), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	ids = op.tick().map(func(s: Dictionary) -> String: return String(s.id))
	_check(ids.has("p_beds") and op.is_done("p_beds"), "미뤄 둔 동안에도 침대를 채우면 누울 자리가 끝남 %s" % [ids])
	# 「이빨을 벼릴 곳」: 첫 전리품의 벽돌을 연구 (피 항아리)에 써도 대장간을 놓을 수 있음 (모자란 판자 · 벽돌을 한 번만 채움)
	var smithy_cost: Dictionary = t.build_cost("smithy")
	t.gain("gold", int(smithy_cost.get("gold", 0)))
	t.pay({"brick": mini(4, t.amount_of("brick"))})
	_check(String(op.current(false).id) != "p_smithy" and not op.notes.has(OpeningQuest.SMITHY_STOCK_NOTE), "대장간 차례 전에는 자재를 안 채움 (%s)" % op.current(false).id)
	op.done.assign(OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id)).filter(func(id: String) -> bool: return OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id)).find(id) < op.number("p_smithy") - 1 and id != "p_beds"))
	op.take_messages()
	_check(String(op.current(false).id) == "p_smithy" and not t.can_pay(smithy_cost), "벽돌을 쓴 채 대장간 차례: 값이 모자람 (벽돌 %d / %d)" % [t.amount_of("brick"), int(smithy_cost.get("brick", 0))])
	op.tick()
	_check(t.can_pay(smithy_cost) and t.amount_of("brick") == int(smithy_cost.get("brick", 0)) and op.take_messages().has(OpeningQuest.SMITHY_STOCK_LINE), "대장간 차례가 되면 모자란 자재를 값까지 채움 (판자 %d · 벽돌 %d)" % [t.amount_of("plank"), t.amount_of("brick")])
	t.pay({"brick": 1})
	op.tick()
	_check(not t.can_pay(smithy_cost) and _reload(run).opening.notes.has(OpeningQuest.SMITHY_STOCK_NOTE), "한 번만 채움 (저장에도 남음)")
	# 「뿌릴 땅」 · 「송곳니 목걸이」: 노는 사람이 없으면 줄 끝에 일하는 사람을 빼 오라는 말 (있으면 안 붙음)
	var all_ids: Array = OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id))
	var jobs: Array = t.book.people.map(func(p: Dictionary) -> String: return String(p.job))
	var done_before: Array = op.done.duplicate()
	var day_was: int = t.day
	t.day = 4  # 「뿌릴 땅」은 4일부터
	for hand: String in OpeningQuest.HAND_STEPS:
		op.done.assign(all_ids.filter(func(id: String) -> bool: return id != hand))
		for p: Dictionary in t.book.people:
			p["job"] = "idle"
		var free_line: String = op.line(false)
		for p: Dictionary in t.book.people:
			p["job"] = "logger"
		_check(String(op.current(false).id) == hand and t.idle_people().is_empty() and op.line(false).ends_with(OpeningQuest.NO_HAND_HINT) and not free_line.contains(OpeningQuest.NO_HAND_HINT), "%s: 노는 사람이 없을 때만 빼 오라는 말 (%s / %s)" % [hand, op.line(false), free_line])
	for i in jobs.size():
		t.book.people[i]["job"] = jobs[i]
	t.day = day_was
	op.done.assign(done_before)
	op.done.erase("p_beds")
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return int(b.uid) < 9940 or int(b.uid) >= 9940 + need)
	for s: Dictionary in OpeningQuest.steps():
		if not op.done.has(String(s.id)) and String(s.id) != "p_beds":
			op.done.append(String(s.id))
	_check(String(op.current(false).id) == "p_beds" and op.active() and op.line(false).contains(OpeningQuest.BEDS_COUNT % [0, need]), "나머지를 다 하면 줄은 다시 누울 자리 · 침대 수 (%s)" % op.line(false))


## 「식은 화덕」 (2일 낮): 누울 자리 보상으로 값이 되고 · 「농사」가 아직이면 남은 시간 · 시작만 하면 끝 · 밤을 막지 않음 · 저장
func _bellows(run: RunState) -> void:
	var op: OpeningQuest = run.opening
	var t: TerritoryLogic = run.territory
	var reward: Dictionary = OpeningQuest.step_of("p_beds").reward
	_check(int(reward.wood) == 5 and int(reward.stone) == 3 and String(op.current(false).id) == "p_bellows", "누울 자리 (보상에 나무 5 · 돌 3) 다음은 식은 화덕 (%s)" % op.current(false).id)
	t.research.left_min = 90.0
	_check(op.line(false).ends_with(OpeningQuest.STUDY_BUSY % ["농사", 2]) and String(op.current(true).id) == "p_wolves", "「농사」가 아직이면 남은 시간 (%s) · 밤 차례는 그대로" % op.line(false))
	_check(op.tick().is_empty(), "시작 전엔 안 끝남")
	t.research.open = true
	t.research.done["farming"] = true
	t.research.current = ""
	_check(not op.line(false).contains("끝나기까지") and t.research.start(t, "bellows"), "「농사」 뒤에 「풀무」를 시작할 수 있음 (%s)" % op.line(false))
	op.tick()
	_check(op.is_done("p_bellows"), "시작만 하면 끝")
	# 안 시킨 채 송곳니를 잡은 저장 · 끝난 서장의 옛 저장
	var all_ids: Array = OpeningQuest.steps().map(func(s: Dictionary) -> String: return String(s.id))
	var old := OpeningQuest.new(run)
	old.load_dict({"done": all_ids.filter(func(id: String) -> bool: return id != "p_bellows")})
	_check(old.is_done("p_bellows") and not old.active(), "끝난 서장의 옛 저장은 다시 안 켜짐")
	# 옛 저장의 연구: 열린 건물 ↔ 끝난 연구 · 없앤 칸을 하던 중
	var saved: Dictionary = t.to_dict()
	saved.research = {"open": true, "level": 1, "done": ["ledger", "checkup", "farming"], "current": "ledger", "left_min": 60.0, "smithy_research": true}
	saved.unlocks.opened = ["hovel", "smithy"]
	var scraps: int = t.amount_of("ledger_scrap")
	var back: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	back.unlocks.check(back)
	_check(back.research.current == "" and back.amount_of("ledger_scrap") == scraps + 4 and not back.research.done.has("ledger") and not back.research.done.has("checkup"), "하던 「셈」은 멈추고 쪽지 4를 돌려줌 · 없앤 기록은 버림")
	_check(back.unlocks.is_open("smithy") and back.research.done.has("bellows") and back.unlocks.is_open("farm") and back.research.available("temper"), "열린 대장간 → 「풀무」 끝 · 끝낸 「농사」 → 농장이 열림 · 「담금질」로 이어짐")


## 식당 · 창고를 안 짓고 맞은 2일 밤: 하겐 구출은 그대로 열리고, 송곳니만 다음 밤으로 (★ 줄이 남은 건물을 말함)
func _unready_second_night() -> void:
	print("[준비 없이 맞은 2일 밤]")
	var run: RunState = _new_run()
	_join(run, "h_brann")
	run.rescue_log.oath_scenes.clear()
	for s: Dictionary in OpeningQuest.steps():
		if int(s.chapter) <= 2 and not run.opening.done.has(String(s.id)):
			run.opening.done.append(String(s.id))
	for flag: String in ["opening:p_wolves", "clue:west_tutorial:1", "clue:west_tutorial:2", "clue:west_tutorial:3", "opening:p_howl"]:
		run.field_flags[flag] = true
	var t: TerritoryLogic = run.territory
	t.day = 2
	_check(String(run.day_map().pin_at("n_t3").get("oath_rescue", "")) == "h_bram" and not run.field_flags.has(NightMapLogic.PACK_OPEN_FLAG), "낮 지도에도 북쪽 산길의 하겐 (런은 안 바뀜)")
	var asks: Array = []
	var night: NightMapLogic = _night_of(run, asks)
	night.recruited.connect(run.rescue_log.on_rescued)
	_check(run.opening.is_done("p_depart2") and String(run.opening.current(true).id) == "p_pack" and run.opening.line(true).contains("덫을 놓는 사냥꾼"), "창고 없이도 출발 → 북쪽 산길 (%s)" % run.opening.line(true))
	_check(String(night.pin_at("n_t3").get("oath_rescue", "")) == "h_bram" and run.quests.main_site(night.flags) == "n_t3", "창고 없이 맞은 2일 밤에도 북 3칸에 하겐 · 목표 자리도 거기 (%s)" % night.pin_at("n_t3").get("title", ""))
	_check(night.fang_too_early() and night.move_block_reason("w_t5") != "", "송곳니 굴은 잠김")
	night.move_to("n_t1")
	night.move_to("n_t2")
	_go(night, "n_t3")
	_check(not asks.is_empty() and run.night_encounter(asks[-1]).dark_kind == "rescue", "산길: 하겐 구출 전투")
	if asks.is_empty():
		return
	var r: Array = _many(run, asks[-1], DarkTypes.Policy.CAREFUL)
	_check(r[0] == 20, "산길 조심스러운 손: %d / 20판" % r[0])
	_win(night, run)
	_check(run.opening.is_done("p_pack") and run.opening.bram_id() != "" and night.party_ids.size() == 3, "하겐 합류 · 셋이 함께 %s" % [night.party_ids])
	for at: String in ["n_t2", "w_t2", "w_t3"]:
		night.move_to(at)
	_check(run.opening.current(true).is_empty() and run.opening.line(true).contains("식당과 창고를") and run.quests.main_site(night.flags) == OpeningQuest.HOME_SITE, "그 뒤 ★ 줄: 남은 건물 · 자리는 성 (%s)" % run.opening.line(true))
	night.move_to("w_t4")
	_check(not night.breath_ready() and night.move_block_reason("w_t5") == NightMapLogic.TOO_EARLY_LINE, "숨 고르기 · 굴은 아직 (「%s」)" % night.move_block_reason("w_t5"))
	run.field_flags.merge(night.flags, true)
	run.opening.tick({"returned": true, "night": night})
	_check(not run.opening.is_done("p_return2") and String(run.opening.current(false).id) == "p_canteen", "귀환: 4장 귀환 단계는 안 끝나고 낮엔 식당부터 (%s)" % run.opening.current(false).id)
	t.buildings.append({"uid": 9921, "id": "canteen", "pos": Vector2i(0, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	run.opening.tick()
	_check(not run.opening.is_done("p_canteen") and run.opening.line(true).contains("요리사 칸에 한 명을 앉히고 창고를") and run.opening.line(false).contains(OpeningQuest.COOK_GOAL), "식당만 놓고 요리사가 없으면 줄은 요리사 + 창고 (%s / %s)" % [run.opening.line(true), run.opening.line(false)])
	t.buildings.append({"uid": 9922, "id": "storehouse", "pos": Vector2i(4, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	run.opening.tick()
	_check(not run.opening.is_done("p_storage") and run.opening.not_ready() and run.opening.line(true) == OpeningQuest.NOT_READY_COOK_LINE, "식당 · 창고를 놓고 요리사만 없으면 줄은 요리사만 (%s)" % run.opening.line(true))
	t.buildings.pop_back()
	t.book.people[0]["work_pref"] = 9921
	t.book.people[0]["job_pref"] = "cook"
	run.opening.tick()
	_check(run.opening.is_done("p_canteen") and run.opening.not_ready() and run.opening.line(true).contains("창고를") and not run.opening.line(true).contains("식당"), "식당만 지었으면 줄은 창고만 (%s)" % run.opening.line(true))
	t.buildings.append({"uid": 9922, "id": "storehouse", "pos": Vector2i(4, 0), "days_left": 1, "level": 1, "assigned": "", "build_min": 10})
	run.opening.tick()
	_check(run.opening.is_done("p_storage") and run.field_flags.has(NightMapLogic.READY_FLAG) and String(run.opening.current(true).id) in ["p_depart2", "p_pack", "p_fang"], "창고를 놓으면 굴이 열리고 다음 밤은 숨 고르기부터 (%s)" % run.opening.current(true).get("id", ""))
	var night3: NightMapLogic = _night_of(run, [])
	_check(not night3.fang_too_early() and night3.pin_at("n_t3").is_empty() and night3.move_block_reason("w_t5") != NightMapLogic.TOO_EARLY_LINE, "다음 밤: 산길은 비고 굴이 열림")


## 서장 고정 핀을 다 이겼을 때 영주 레벨 (C-323): 1일 밤 끝 1레벨 · 길목 뒤 2레벨 · 송곳니 뒤에도 2레벨
## 실제 흐름 그대로: 구한 사람은 합류하고 (1일 브란 · 2일 하겐), 밤 사이는 귀환 (HP · 부상이 새 밤으로 넘어가지 않음)
func _prologue_levels() -> void:
	print("[서장 레벨]")
	var run: RunState = _new_run()
	var asks: Array = []
	var night: NightMapLogic = _night_of(run, asks)
	night.recruited.connect(run.rescue_log.on_rescued)
	for at: String in ["w_t1", "w_t2", "w_t3", "w_t4"]:
		if at == "w_t3":
			night.move_to(at)
			night.site_work.act("search")
			continue
		_go(night, at)
		_earn(run, night, asks)
	_check(int(run.levels.get("lord", 1)) == 2 and int(run.exp.get("lord", 0)) == 3, "1일 밤 끝: 영주 2레벨 (경험치 %d)" % int(run.exp.get("lord", 0)))
	run.rescue_log.oath_scenes.clear()
	for s: Dictionary in OpeningQuest.steps():
		if int(s.chapter) <= 3 and not run.opening.done.has(String(s.id)):
			run.opening.done.append(String(s.id))
	run.field_flags.merge(night.flags, true)
	run.field_flags[NightMapLogic.READY_FLAG] = true
	run.finish_return()  # 2일 밤
	night = _night_of(run, asks)
	night.recruited.connect(run.rescue_log.on_rescued)
	night.move_to("n_t1")
	night.move_to("n_t2")
	_go(night, "n_t3")
	_earn(run, night, asks)
	for at: String in ["n_t2", "w_t2", "w_t3"]:
		night.move_to(at)
	_check(int(run.levels.lord) == 2, "산길의 늑대 넷 뒤: 2레벨 (경험치 %d)" % int(run.exp.lord))
	night.move_to("w_t4")
	_go(night, "w_t5")
	_earn(run, night, asks)
	_check(int(run.levels.lord) == 2, "송곳니 뒤: 2레벨 그대로 (경험치 %d / 300)" % int(run.exp.lord))


## 마지막 요청을 끝까지 싸워 경험치를 받고 밤 지도에 이김을 남김
func _earn(run: RunState, night: NightMapLogic, asks: Array) -> void:
	var encounter: EncounterData = run.night_encounter(asks[-1])
	var logic: DarkBattleLogic = run.dark_battle(encounter, 1)
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.run_to_end(600.0)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY, "이김: %s" % [asks[-1].enemies])
	run.battle_done_lines(logic, encounter)
	_win(night, run)


