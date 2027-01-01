extends "res://tests/support/town_test.gd"
## 밤과 이어지는 것: 식사 · 칙령 · 각성 · 서장


func _tests() -> void:
	_run("런 연결: 밤 전리품 → 영지, 피로, 리라·핀치", _test_run_link)
	_run("밤 보너스 → 전투·런", _test_night_bonuses)
	_run("뱀파이어 식사 · 포로 잡기 (런)", _test_meal_and_capture)
	_run("C-050: 피 경제 · 영주 각성 · 의심 100 · 교단의 진격", _test_c050)
	_run("밤에 쓴 영지 물건 · 중단 저장", _test_night_stock)


func _test_run_link() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	t.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	t.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	_check(t != null and t.residents == 3 and not run.roster().has("blacksmith") and run.prologue and run.territory_day() == 1 and t.day == 1 and t.first_days and run.next_night_day() == 1,
		"필드 런은 1일 낮(영지)부터, 떠돌이 3명·동료 없음 → 첫 사냥은 1일 밤 (C-064)")
	run.leave_territory()
	_check(not run.prologue and run.current_day() == 1 and run.tutorial_step() == 1, "출발 → 1일 밤 (튜토리얼 밤 1)")
	run.depart()
	run.depart()
	_check(run.tonight_party_ids() == ["lord"] and run.fatigue.is_empty(), "면접에서 안 받았으면 첫 밤은 영주 혼자 (볼크 · 마르타는 갈림길 면접으로, C-020 ⑥)")
	_check(run.rescue_log.recruit_points().is_empty(), "밤 지도에 숨은 동료 없음 (볼크는 2일 갈림길 면접)")
	var field: NightMapLogic = run.make_night_map()
	run.recruit("blacksmith")  # 관리인는 밤 기한 구출로 (C-099 ⑤, _test_rescues)
	run.recruit("cook")
	t.day = 1
	_check(run.tonight_party_ids() == ["lord"], "C-099: 감독은 전투에 안 나감 · 길드가 없으면 영주 혼자 (%s)" % [run.tonight_party_ids()])
	field.party_ids = run.tonight_party_ids()
	var joined_copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(joined_copy.recruited == ["blacksmith", "cook"] and joined_copy.companion_roster().has("cook"), "저장: 합류한 관리인")
	var lonely := RunState.new(load("res://data/run/stage1_field.tres"))
	lonely.start()
	lonely.leave_territory()
	lonely.rest_night()
	_check(not lonely.roster().has("blacksmith") and lonely.last_night.joined.is_empty(), "면접에서 안 받으면 볼크는 새벽에 찾아오지 않음")
	field.loot = {"blood": 100, "gold": 30, "wood": 8, "stone": 2, "meat": 2, "hide": 1, "residents": 3, "potion_small": 1}
	run.end_night_map(field)
	_check(t.blood == 100 and t.gold == t.rules.start_gold + 30 and t.wood == t.rules.start_wood + 8 and t.stone == t.rules.start_stone + 2 and t.food == t.rules.start_bread and t.logistics.stock("meat") == 6, "피(상한 100까지, C-022)·금화는 바로, 나무·돌은 창고 (60칸), 식량은 급식소가 없어 땅 더미 (피 %d 금화 %d 나무 %d 돌 %d 식량 %d, C-021)" % [t.blood, t.gold, t.wood, t.stone, t.food])
	var portal: Vector2i = t.logistics.portal_door()
	_check(t.logistics.stock("meat") >= 6 and t.kitchen.store_total(Logistics.CASTLE) == t.rules.start_bread, "고기 2 → 고기 재료 6은 바로 자원에, 세바스의 빵 8인분 그대로 (C-024 · C-059, 포탈 %s)" % portal)
	_check(t.residents == 6 and t.items.get("hide") == 1 and run.inventory.potion_small == 4, "길 잃은 사람 → 영지민 +3 (3 → 6), 가죽 → 영지 재료, 포션 → 소지품")

	run.night_index = 3
	run.recruit("hunter")  # 리라 · 핀치 = 구해 온 감독 (C-099 ⑤)
	run.recruit("tax_officer")
	for unit_id: String in ["tax_officer", "hunter", "blacksmith", "cook"]:
		run.sup_traits[unit_id] = []  # 무작위 감독 특성 (C-099)이 피로 · 효율을 바꾸지 않게
	run.sync_companions_to_territory()
	t.day = 7  # 감찰 뒤 (처음 3일 잠금이 풀림)
	t.unlocks.open_all()  # 건물 잠금 없이 (C-148)
	_rich(t)
	t.residents = 40
	t.buildings.clear()
	for r: Dictionary in t.map.ruins:  # 헐린 집터 (C-343)는 치운 땅에서
		if r.get("plot", false):
			t.cleared_ruins[r.id] = true
	var o: Vector2i = Vector2i.ZERO
	var shop := _shop(t, o + Vector2i(62, 26))  # C-178: 성벽 지도 96×60
	_check(t.place("tax_office", o + Vector2i(56, 26)) and t.place("hunting_lodge", o + Vector2i(56, 32)), "성 옆 빈 땅에 징세소·사냥막")
	t.buildings.erase(shop)  # 아래는 징세소 · 사냥막만 봄
	for b in t.buildings:
		b.days_left = 0
	Foremen.assign(t, "tax_officer", t.buildings[0].uid)
	Foremen.assign(t, "hunter", t.buildings[1].uid)
	var gold: int = t.gold
	var night: NightMapLogic = run.make_night_map()
	night.loot = {"gold": 100}
	run.end_night_map(night)
	_check(t.gold == gold + 110, "핀치가 징세소에: 밤에 얻은 금화 +10%")
	run.fatigue["tax_officer"] = 50  # 옛 저장에 남은 값
	run.sync_companions_to_territory()
	run.run_day()
	_check(not run.fatigue.has("tax_officer") and not Foremen.assigned_building(t, "tax_officer").is_empty(), "관리인은 하루를 감독해도 피로가 없음")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.buildings.size() == run.territory.buildings.size() + 1 and not Foremen.assigned_building(copy.territory, "tax_officer").is_empty() and not copy.fatigue.has("tax_officer"), "저장 → 불러오기: 영지 · 배치")


func _test_night_bonuses() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.recruit("blacksmith")
	run.prologue = false
	var t: TerritoryLogic = run.territory
	t.stage = 2
	for id in ["smithy", "herb_hut", "canteen", "hunting_lodge", "gallows"]:
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 3, "upgrading": false})
		t.next_uid += 1
	t.residents = 14
	var list: Array[String] = run.night_bonuses()
	_check(list.size() == 8, "1단계 건물 5개 × 3레벨 = 밤 보너스 8가지 (겹치는 것은 한 번) (%d)" % list.size())
	var encounter: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var lord_base: UnitData = load("res://data/units/lord.tres")
	var logic := run.battle_of(encounter)
	var lord: BattleUnit = logic.get_lord()
	_check(lord.data.attack == lord_base.attack + 1 and lord.data.max_hp == roundi(lord_base.max_hp * 1.1), "대장간 공격력 +1, 식당 최대 HP +10%")
	logic.start()
	_check(lord.cooldowns.is_empty(), "사냥막 3레벨: 전투 시작 때 영주 카드가 모두 차 있음")
	_check(logic.units.all(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER or u.has_status(BattleTypes.Status.WEAKEN)), "교수대 3레벨: 적 전원 약화")
	run.depart()
	_check(int(run.fatigue.get("blacksmith", 0)) == 0, "출정 피로 0 (C-052)")


func _test_meal_and_capture() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.leave_territory()
	t.blood = 10
	run.depart()
	_check(t.blood == 7 and run.last_meal.lord_fed and run.lord_hp_penalty == 0, "해 질 녘 출발: 영주 식사 피 3")
	run.night_done = true
	run.finish_return()
	t.blood = 2
	run.depart()
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = (load("res://data/units/lord.tres") as UnitData).at_level(lord.level)
	_check(t.blood == 2 and run.lord_hp_penalty == 15 and lord.max_hp == roundi(base.max_hp * 0.85), "피가 모자라면 영주 굶주림: 이 밤 최대 HP −15%")
	# 포로 잡기: 제압한 도적 → 귀환하면 감옥
	var battle_encounter: EncounterData = run.make_field_encounter(["bandit", "wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var battle := run.battle_of(battle_encounter)
	for u in battle.units:
		if u.team == BattleUnit.Team.ENEMY:
			if u.data.id == "bandit":
				u.subdued = true
			else:
				u.hp = 0
	battle._result = BattleOutcome.Result.VICTORY
	run.record_battle(battle, battle_encounter)
	_check(run.captives == ["bandit"], "제압한 도적 = 포로 (전리품 없음)")
	run.end_night_map(run.make_night_map())
	_check(t.castle.prisoners.size() == 1 and run.last_night.prisoners.size() == 1, "귀환: 포로는 지하 감옥으로, 새벽 소식에 한 줄")
	# C-022: 혈족 · 피의 서약 꺼 둠 → 혈족 테스트는 _test_oath와 같이 뺌
	_check(run.meal_cost() == 3, "식사: 영주 피 3 (혈족 없음, C-022)")


## C-050: 영주 식사 단계별 · 적 피 분류 × 단계 · 영주 각성 · 의심 100 → 교단의 진격 · 결과
func _test_c050() -> void:
	var t := _flat()
	_check(t.lord_meal() == 3, "1단계 영주 식사 피 3")
	t.stage = 2
	_check(t.lord_meal() == t.rules.meal_lord_by_stage[1] and t.castle.meal_cost() == t.lord_meal(), "2단계 식사 %d" % t.lord_meal())
	t.stage = 3
	_check(t.lord_meal() == 10, "3단계 10")
	t.stage = 1
	var br: BattleRules = load("res://data/battle/rules.tres")
	var wolf: UnitData = load("res://data/enemies/wolf.tres")
	var bandit: UnitData = load("res://data/enemies/bandit.tres")
	var priest: UnitData = load("res://data/enemies/priest.tres")
	var sigil: UnitData = load("res://data/enemies/sigil_wolf.tres")
	var fang: UnitData = load("res://data/enemies/ash_fang.tres")
	_check(BattleOutcome.stage_blood(wolf, 1, br) == 1 and BattleOutcome.stage_blood(wolf, 3, br) == 2, "짐승 피 1 · 1 · 2")
	_check(BattleOutcome.stage_blood(bandit, 1, br) == 2 and BattleOutcome.stage_blood(bandit, 2, br) == 3 and BattleOutcome.stage_blood(bandit, 3, br) == 4, "인간 피 2 · 3 · 4")
	_check(BattleOutcome.stage_blood(priest, 3, br) == 6, "교회 피 3단계 6")
	_check(BattleOutcome.stage_blood(sigil, 1, br) == 3 and BattleOutcome.stage_blood(fang, 1, br) == 30 and BattleOutcome.stage_blood(fang, 2, br) == 50, "정예 짐승 ×3 · 보스 30 · 50")
	_check(BattleOutcome.stage_blood(wolf, 0, br) == wolf.reward_blood, "단계 0 = 데이터 값 (테스트 전투)")
	var knight: UnitData = load("res://data/enemies/hunter_knight.tres")
	_check(knight != null and knight.tier == BattleTypes.Tier.ELITE and load("res://data/enemies/vigilante.tres") != null and load("res://data/enemies/crossbowman.tres") != null, "새 적 3: 자경단 · 석궁병 · 사냥꾼 기사(정예)")
	# 나그네 피는 단계별 (15 / 25 / 40)
	var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 9)
	night.stage = 2
	night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("w_t1")
	NightMapLogic.blood_override = 1.0  # 비율 전 값 (C-321: 게임은 1/3)
	night.site_work.act("choice:0")
	NightMapLogic.blood_override = null
	_check(int(night.loot.get("blood", 0)) == 14, "2단계 나그네 피 +14")
	_check(night.suspicion == 10, "소각로가 없으면 내일 의심 +10")
	for want: Array in [[3, 0, 7], [4, 0, 6], [5, 0, 5], [5, 1, 2]]:  # 소각로 1 · 2 · 3레벨 · 「조금만」은 그대로 (C-201)
		night.suspicion = 0
		night.traveler_cut = want[0]
		night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
		night.site_work.act("choice:%d" % want[1])
		_check(night.suspicion == want[2], "소각로 −%d · 선택 %d → 내일 의심 +%d (%d)" % [want[0], want[1], want[2], night.suspicion])

	# 영주 각성
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.prologue = false
	var lord: UnitData = load("res://data/units/lord.tres")
	var base_hp: int = run.party_member(run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST), 0).max_hp
	var costs: PackedInt32Array = run.territory.rules.awaken_costs
	run.territory.blood = costs[0] - 1
	_check(run.awaken_block_reason() != "" and run.awaken() != "" and run.awakening == 0, "피가 모자라면 각성 못 함")
	run.territory.blood = costs[0]
	_check(run.awaken_block_reason().contains("피의 제단") and run.awaken().contains("피의 제단") and run.awakening == 0, "피의 제단이 없으면 각성 못 함 (C-201)")
	run.territory.research.done["blood_altar"] = true
	run.awaken()
	var hp1: int = run.party_member(run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST), 0).max_hp
	_check(run.awakening == 1 and run.territory.blood == 0 and hp1 == roundi(base_hp * 1.2), "각성 1: 피 −%d · 최대 HP +20%% (%d → %d)" % [costs[0], base_hp, hp1])
	run.territory.blood = costs[1]
	var slots: int = run.training.lord_equip_slots()
	_check(run.awaken_block_reason().contains("붉은 제단") and run.awaken() != "" and run.awakening == 1, "1레벨 제단은 각성 1단계까지")
	run.territory.research.done["blood_altar_2"] = true
	run.awaken()
	_check(run.awakening == 2 and run.territory.blood == 0 and run.awaken_block_reason() != "", "각성 2: 피 −%d · 그다음은 막힘 (%s)" % [costs[1], run.awaken_block_reason()])
	run.awakening = 3  # 셋째는 2막 몫 (1막은 둘까지)
	_check( run.training.lord_equip_slots() == slots + 1 and is_equal_approx(run.awakening_thirst_ease(), 0.1), "각성 2 · 3: 스킬 칸 +1, 갈증 게이지 −10%")
	var logic := run.battle_of(run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST))
	_check(logic.blood_stage == 1 and is_equal_approx(logic.thirst_max(), logic.dark.thirst_full * 0.9), "전투: 피 단계 · 본모습 게이지 −10%% 가 넘어감")
	_check(lord != null and run.awaken_cost() == 0, "3번 뒤엔 더 없음")

	# 의심 100: 8일부터 교단의 진격
	var s := _flat()
	s.day = 8
	s.suspicion = 98
	s.secret.add(5)
	_check(not s.secret.hunters_tonight and s.secret.crusade_day == 9 and s.suspicion == 100 and not s.secret.open_secret, "8일 의심 100 → 「내일 밤 도착」 예고 (공공연한 비밀 회의 없음, C-057)")
	s.secret.add(-30)
	_check(s.suspicion == 100 and s.secret.crusade_minutes_left() > 0, "예고 뒤엔 100에서 멈춤 · 도착까지 남은 시간")
	s.day = 9
	var dawn: Array[String] = []
	s.secret.morning(dawn)
	_check(s.secret.hunters_tonight and dawn.any(func(l: String) -> bool: return l.contains("오늘 밤")), "다음 날 새벽: 오늘 밤 교단의 진격")
	var r: TerritoryRules = s.rules
	var plain: Array[Dictionary] = HuntersLogic.waves(r, 2, 0, {})
	_check(plain[0].enemies.size() == 3 and plain[1].enemies.has("priest") and plain[2].enemies.count("hunter_knight") == r.hunters_knight_max and plain[2].enemies.count("crossbowman") == 2, "교단의 진격: 자경단 3 / 수도사 2 + 사제 / 심판관 최대 + 석궁병 2")
	_check(int(plain[0].level) == r.hunters_level and r.hunters_level == 14, "C-119: 적 레벨 14 (핵심부 12 + 2) — 거의 못 이김")
	var prepped: Array[Dictionary] = HuntersLogic.waves(r, 3, 1, {"barrier": true, "donation": true})
	_check(prepped[0].enemies.size() == 2 and not prepped[1].enemies.has("priest") and prepped[2].enemies.count("hunter_knight") == 3, "결계 −1 · 헌금 사제 없음")
	_check(HuntersLogic.waves(r, 1, 0, {"gate": true})[0].enemies.size() == 2 and HuntersLogic.waves(r, 1, 0, {"informant": true})[0].enemies.size() == 4, "바리케이드 1웨이브 −1 · 밀고자 +1 (C-057)")
	var f := _flat()
	f.book.add_new(3, "migrant")
	var grumpy: Dictionary = f.book.people[0]
	f.book.add_memory_text(grumpy, "test_sad", "시험", -80, 3)
	_check(not f.secret.informant_at_gate(), "공포의 길이 아니면 밀고자 없음")
	f.rule_scale = -60
	_check(f.secret.scale_stage() == -2 and f.book.attitude(grumpy) == "grudge" and f.secret.informant_at_gate(), "공포의 길 + 태도 「원망」 영지민 → 밀고자가 문을 엶 (저울 %d · 기분 %d, C-158)" % [f.rule_scale, f.book.mood(grumpy)])
	_check(HuntersLogic.leave_count(40, 0, r, false) == 4 and HuntersLogic.leave_count(40, 1, r, false) == 3 and HuntersLogic.leave_count(40, 2, r, false) == 2 and HuntersLogic.leave_count(40, 0, r, true) == 2 and HuntersLogic.leave_count(40, 3, r, false) == 0,
		"떠나는 사람: 0웨이브 10%% · 1웨이브 5%% (최소 3) · 2웨이브 2명 · 숨기면 절반 · 이기면 0")

	# 0웨이브 결과: 가까운 비싼 건물 2채 전소 · 영지민 10% · 공포 · 의심 60 · 3일 쉼
	var near_big: Dictionary = _put_building(s, "dormitory", Vector2i(26, 14))
	var near_small: Dictionary = _put_building(s, "hovel", Vector2i(26, 24))
	var far: Dictionary = _put_building(s, "hovel", Vector2i(2, 2))
	var pop: int = s.book.population()
	var fear_before: int = s.rule_scale
	var res: Dictionary = HuntersLogic.apply_result(s, 0, {})
	_check(String(near_big.get("damaged", "")) == "burned" and int(near_big.days_left) == 1 and not (near_big.cost as Dictionary).is_empty(), "영주 집 가까운 건물 전소 → 재료 50%%로 다시 짓는 공사")
	_check(String(near_small.get("damaged", "")) == "burned" and String(far.get("damaged", "")) == "burned", "못 막은 웨이브마다 1채: 0웨이브 = 가까운 순 3채 (시설 없음, C-057)")
	_check(s.book.population() <= pop - 1 and s.rule_scale == maxi(fear_before - r.hunters_scale[0], -100) and s.suspicion == 60 and int(res.lord_hp_penalty) == r.hunters_zero_lord_hp_pct, "영지민이 떠남 · 저울 −10 · 의심 60 · 다음 밤 영주 HP −30%%")
	_check(not s.secret.hunters_tonight and s.secret.hunters_rest_until == s.day + 3, "진 뒤 3일은 안 옴")
	s.suspicion = 98
	s.secret.add(5)
	_check(s.suspicion == 99 and not s.secret.hunters_tonight, "쉬는 동안엔 99에서 멈춤")
	# 승리: 의심 40 · 피 · 은 조각
	var w := _flat()
	w.day = 9
	w.stage = 2
	w.blood = 0
	w.secret.hunters_tonight = true
	var won: Dictionary = HuntersLogic.apply_result(w, 3, {})
	_check(w.suspicion == 40 and w.blood == 30 and int(w.items.get("silver_shard", 0)) == 3 and int(won.blood) == 30 and w.secret.hunters_rest_until == 0 and w.secret.hunters_count == 1, "3웨이브 승리: 의심 40 · 피 30 · 은 조각 3")
	# 2웨이브 (C-057): 방어선 안 시설이 먼저 부서짐 → 정비 공사 30%, 다 고치면 다시 셈
	var h := _flat()
	h.day = 9
	var house: Dictionary = _put_building(h, "dormitory", Vector2i(26, 14))
	house.level = 2
	var gate: Dictionary = _put_building(h, "castle_gate", Vector2i(24, 24))
	_check(int(h.defense_counts().get("gate", 0)) == 1, "방어선 안 바리케이드 1")
	var h_lines: Array = HuntersLogic.apply_result(h, 2, {}).lines
	_check(String(gate.get("damaged", "")) == "broken" and int(gate.days_left) == 1 and String(house.get("damaged", "")) == "" and int(house.level) == 2 and h.defense_counts().is_empty()
		and h_lines.any(func(l: String) -> bool: return l.begins_with("정비가 필요한 건물")), "2웨이브: 바리케이드가 대신 부서짐 (집은 무사) · 「정비가 필요한 건물 1」")
	HuntersLogic.apply_result(h, 2, {})
	_check(String(house.get("damaged", "")) == "half" and int(house.days_left) == 1 and not (house.cost as Dictionary).is_empty(), "시설이 없으면 가까운 건물 반파 → 재료 30%% 정비 공사")

	# 런 흐름: 해 질 녘 사냥꾼 → 성을 지킨다 → 3웨이브 → 새벽
	run.territory.day = 9
	run.territory.secret.hunters_tonight = true
	_check(run.defense.hunters_due(), "해 질 녘: 교단의 진격")
	run.territory.blood = 30
	run.defense.start_hunters({"barrier": true, "donation": true})
	_check(run.territory.blood <= 10 and bool(run.defense.hunters.prep.get("barrier", false)) and not run.defense.hunters.prep.has("donation"), "결계 피 20 (식사 포함) · 금화 없으면 헌금 안 됨")
	var enc: EncounterData = run.defense.hunters_encounter()
	_check(enc.enemies.size() == 2, "1웨이브: 자경단 2 (결계)")
	_check(run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY) and run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY) and not run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY), "3웨이브까지")
	var lines: Array[String] = run.defense.finish_hunters()
	_check(run.night_done and run.spoils.picks_left == 0 and bool(run.last_night.get("hunters", false)) and not lines.is_empty() and run.territory.suspicion == 40, "끝: 새벽으로 · 귀환 보상 없음 · 의심 40")
	_check(run.act_over == "", "3웨이브를 다 막으면 1막은 이어짐")
	# [사냥을 나간다] → 0웨이브 결과 = 「들킨 영주」 (C-119: 날짜로 오는 강제 판은 없음)
	run.territory.day = 28
	_check(not run.defense.hunters_due(), "28일이어도 의심이 100이 아니면 교단은 안 옴")
	run.territory.secret.hunters_tonight = true
	_check(run.defense.hunters_due(), "의심 100 다음 날 밤: 교단의 진격")
	run.defense.skip_hunters()
	_check(not run.defense.hunters_due(), "사냥을 나가면 해 질 녘 창은 안 뜸")
	var away := run.make_night_map()
	var count_before: int = run.territory.secret.hunters_count
	run.end_night_map(away)
	_check(run.territory.secret.hunters_count == count_before + 1 and run.act_over == "exposed" and run.is_finished() and Array(run.last_night.notes).any(func(l: String) -> bool: return l.contains("사냥꾼")), "귀환하면 0웨이브 결과 → 「들킨 영주」로 1막 끝")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.awakening == 3 and copy.act_over == "exposed", "저장: 각성 · 1막 끝")
	# 승급 의식 (buildings.md 3장): 어른 영지민 20 · 피 40 · 판자 · 벽돌 30 · 경계 강적 → 2단계 (식사 5 · 피 상한 200)
	var g := _flat()
	g.blood = 100
	_check(BuildingLevels.stage_up_block_reason(g).contains("강적 0 / 1") and BuildingLevels.stage_up_block_reason(g).contains("영지민"), "모자라면 이유: 영지민 · 경계 강적")
	while g.book.people.size() < 20:
		g.book.add_new(1, "rescued")
	g.strong_kills = 1
	g.logistics.remove("plank", g.logistics.stock("plank"))
	_check(BuildingLevels.stage_up_block_reason(g).contains("판자 0 / 15"), "재료 (판자 · 벽돌 15)도 있어야 (C-202)")
	g.gain("plank", 200)
	g.gain("brick", 200)
	_check(BuildingLevels.stage_up_block_reason(g) == "", "조건을 채우면 가능")
	var planks: int = g.amount_of("plank")
	BuildingLevels.stage_up(g)
	_check(g.amount_of("plank") == planks - 15 and g.research.level == 1, "승급: 판자 15를 냄 · 지하실 벽은 그대로")
	# 경계 강적은 밤 깃발에서 (C-202): 잿빛 송곳니는 안 셈
	run.field_flags = {"slain:w_t5": true}
	run.count_strong_kills()
	_check(run.territory.strong_kills == 0 and run.territory.gate_kills == 0, "서장 잿빛 송곳니는 경계 강적으로 안 셈")
	run.field_flags = {"slain:w_t5": true, "slain:e_t5": true, "slain:e_t17": true, "gate:east": true}
	run.territory.stage = 2
	run.territory.research.level = 1
	var again := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(again.territory.strong_kills == 1 and again.territory.gate_kills == 1 and again.territory.research.level == 1, "저장을 열면 깃발에서 다시 셈 · 안 치운 벽은 그대로")
	_check(g.stage == 2 and g.blood == 76 and g.blood_cap() == 200 and g.lord_meal() == g.rules.meal_lord_by_stage[1], "2단계: 피 −24 · 피 상한 200 · 영주 식사 %d" % g.lord_meal())
	_check(BuildingLevels.stage_up_block_reason(g) != "", "1막은 2단계까지")


## 숨은 자리 여는 값 (C-176): 출발 때 영지 등불 · 강철 수 → 밤에 쓴 만큼 새벽에 영지에서 뺌. 칙령이 건 밤 길이도 중단 저장에 (칙령 효과는 test_edicts)
func _test_night_stock() -> void:
	var run := _field_run()
	run.spoils.edict_set.wear(["outside_dawn", "night_atlas"])
	run.territory.items["mana_lantern"] = 2
	var night: NightMapLogic = run.make_night_map()
	_check(int(night.stock_have.get("mana_lantern", 0)) == 2 and int(night.stock_have.get("steel", -1)) == run.territory.amount_of("steel"), "숨은 자리: 밤에 영지 등불 · 강철 수를 앎")
	var loaded: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(loaded.night_length == night.night_length and loaded.sun_grace == night.sun_grace, "중단 저장에도 밤 길이 · 칙령 값")
	night.stock_spent = {"mana_lantern": 1}
	run.end_night_map(night)
	_check(int(run.territory.items.get("mana_lantern", 0)) == 1, "숨은 자리에 쓴 마석 등불 1개가 영지에서 빠짐")
