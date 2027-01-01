extends "res://tests/support/town_test.gd"
## 동료 · 파티 · 장비 · 영입 · 의뢰


func _tests() -> void:
	_switch_on(["board_news"])
	_run("장비: 장착·능력치", _test_gear_equip)
	_run("장비: 대장간 제작·강화·속성", _test_gear_smithy)
	_run("C-056: 동료 방향 · 완성 보너스 · 특기 · 영주 카드 다듬기 · 장신구", _test_growth_paths)
	_run("모험가 (C-099): 길드 칸 · 집 · 낮 일 · 부상 · 대련장", _test_hunters)
	_run("C-168: 밤 파티 고르기 (party_pick) · 저절로 넣기 · 옛 저장", _test_party_pick)
	_run("영입 쪽지 (C-123): 단계 · 손님방 · 쉬운 길 / 어려운 길 특성 · ★4 자리 전투 · 아침 합류 · ★4 1~2명", _test_rescues)
	_run("모험가는 밤에 구해서만 (C-277): 어둠의 상인 · 게시판은 관리인만", _test_no_hunter_sources)
	_run("★5 (C-099 6 · 7장 · C-123): 그 건물만 · ★5 효과 · 명인 계약서 (문지기 뒤) · 전설 모험가", _test_star5)
	_run("의뢰 게시판 (C-114): 쪽지 · 받기 · 넘기기 · 자동 완료 · 포기 · 지킬 조건 · 기한 없음", _test_quest_board)
	_run("C-230: 이름 있는 동료 도트 · 낮의 영지 돌아다니기", _test_town_hunters)
	_run("C-294: 대련장에서 대련하는 모습", _test_sparring)
	_run("C-232: 동료 카드 초상 · 특성 하나는 가운데", _test_companion_portraits)


func _test_gear_equip() -> void:
	var run := _field_run()
	var blade := run.gear_rack.add_gear("iron_blade")
	var bow := run.gear_rack.add_gear("iron_bow")
	var plate := run.gear_rack.add_gear("iron_plate")
	var _leather := run.gear_rack.add_gear("leather_armor")
	_check(run.gear_rack.equip_block_reason("lord", blade) == "" and run.gear_rack.equip_block_reason("hunter", blade) == "무기군이 다름", "철 칼: 영주는 됨, 리라(궁수)는 무기군이 다름")
	_check(run.gear_rack.equip_block_reason("hunter", bow) == "" and run.gear_rack.equip_block_reason("lord", plate).begins_with("갑옷 없음"), "리라: 활은 됨 · 갑옷은 아무도 못 낌 (C-056)")
	var ring: Dictionary = run.gear_rack.add_gear("skull_ring")
	_check(run.gear_rack.equip("lord", blade.uid) and not run.gear_rack.equip("lord", plate.uid) and run.gear_rack.equip("lord", ring.uid), "영주 칼 + 장신구 (해골 반지)")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = load("res://data/units/lord.tres")
	_check(lord.attack == base.attack + 3 and lord.max_hp == base.max_hp and lord.gear_options.has("survive_once"), "영주: 철 칼 공격 +3 · 해골 반지 효과")
	run.gear_rack.equip("blacksmith", ring.uid)
	_check(run.gear_rack.equipped_gear("lord", "accessory").is_empty() and run.gear_rack.equipped_gear("blacksmith", "accessory").uid == ring.uid, "다른 사람이 끼면 원래 주인에게서 벗겨짐")
	_check(run.gear_rack.add_trinket("skull_ring").contains("+1") and int(ring.plus) == 1, "같은 장신구를 또 얻으면 「+」 (C-056)")
	blade.plus = 3
	blade.element = "fire"
	lord = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	_check(lord.attack == base.attack + 6 and lord.basic_attack.element == BattleTypes.Element.FIRE, "+3 화염 칼: 공격 +6, 기본 공격 화염")
	blade.element = "silver"
	_check(run.gear_rack.equip_block_reason("lord", blade) == "은 무기는 영주가 못 쥠", "은 무기는 영주 불가 (C-056)")


func _test_gear_smithy() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	for p in t.book.people:  # 게임은 처음에 일 없음 (2026-12-09) → 재료를 나를 건축 영지민
		t.book.set_job(p, "build")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(SmithyWork.craft_block_reason(t, blade) == "대장간이 필요", "대장간이 없으면 제작 불가")
	t.gold += 200
	t.steel = 4
	t.ore = 4
	t.buildings.append({"uid": t.next_uid, "id": "smithy", "pos": Vector2i(24, 14), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	# 주인 칸이 비어도 만들기 · 도구가 됨 (2026-12-29). 앉히면 효율만큼 덤
	var forge: Dictionary = SmithyWork.smithy(t)
	_check(not t.has_owner(forge) and SmithyWork.smithy_block(t) == "" and SmithyWork.craft_block_reason(t, blade) == "" and SmithyWork.max_orders(t) == 1, "빈자리여도 만들 수 있음 (하루 1개)")
	run.sync_companions_to_territory()
	Foremen.assign(t, "blacksmith", forge.uid)
	_check(String(forge.assigned) == "blacksmith" and SmithyWork.craft_grade(t) >= BattleTypes.Grade.UNCOMMON, "볼크가 감독이면 고급")
	Foremen.unassign(t, "blacksmith")
	var smith: Dictionary = t.book.people[0]
	t.book.seat(smith, forge.uid)
	_check(SmithyWork.smithy_block(t) == "" and SmithyWork.craft_block_reason(t, blade) == "", "주인을 앉히면 됨")
	var was: int = t.minute
	_check(SmithyWork.order_progress(t) == -1.0, "주문이 없으면 제작 진행 없음 (C-273)")
	t.minute = 120
	_check(SmithyWork.order_craft(t, blade) and t.steel == 4 and t.ore == 2 and t.gold == t.rules.start_gold + 200 - 40,
		"철 칼 주문: 금화 40 · 철광석 2를 바로 냄 (강철은 그대로, C-280)")
	var steps: Array[float] = []
	for m: int in [120, 300, 480]:
		t.minute = m
		steps.append(SmithyWork.order_progress(t))
	_check(steps[0] == 0.0 and steps[1] == 0.5 and steps[2] == 1.0, "제작 진행: 주문한 시각 0 → 3시간 절반 → 6시간 가득 %s" % [steps])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	_check(int(TerritoryLogic.from_dict(t.map, t.rules, saved).orders[0].at) == 120, "저장 · 불러오기 뒤에도 주문한 시각 그대로")
	saved.orders[0].erase("at")
	_check(int(TerritoryLogic.from_dict(t.map, t.rules, saved).orders[0].at) == 0, "옛 저장 (시각 없음) = 06:00에 주문한 것으로")
	t.minute = was
	_check(SmithyWork.craft_block_reason(t, load("res://data/equipment/iron_plate.tres")).begins_with("한 번에 1개"), "한 번에 1개 (효율 150% 미만)")
	t.book.unseat(smith)
	t.minute = 300
	_check(not t.has_owner(forge) and SmithyWork.order_progress(t) == 0.5, "주문한 뒤 주인을 빼도 진행은 계속 (C-281)")
	t.minute = was
	t.rules = t.rules.duplicate()
	t.rules.critical_per_efficiency = 0.0
	run.run_day()
	_check(run.gear_rack.gear.size() == 1 and run.gear_rack.gear[0].id == "iron_blade" and run.gear_rack.gear[0].grade == BattleTypes.Grade.COMMON, "낮이 지나면 일반 철 칼 완성 (주인을 뺐어도)")
	_check(t.orders.is_empty() and SmithyWork.order_progress(t) == -1.0, "완성되면 주문 · 진행이 비워짐")
	t.steel = 4
	t.plank = 4
	t.book.seat(smith, forge.uid)
	_check(SmithyWork.order_tool(t) and t.orders[-1].id == "tool", "도구 주문: 강철 2 · 판자 1 (C-052)")
	run.run_day()
	_check(int(t.items.get("tool", 0)) == 1 and run.gear_rack.gear.size() == 1, "낮이 지나면 도구 1개 (장비 목록엔 안 들어감)")
	var quarry: Dictionary = {"uid": t.next_uid, "id": "quarry", "pos": Vector2i(4, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	t.buildings.append(quarry)
	t.next_uid += 1
	var digger: Dictionary = t.book.people[1]
	t.book.seat(digger, quarry.uid)
	_check(SmithyWork.has_tool(t, digger) and not SmithyWork.has_tool(t, t.book.people[2]), "채집 칸에 앉은 사람만 도구 (앞에서부터 도구 수만큼)")
	_check(SmithyWork.tool_users(t).size() == 1, "도구 쓰는 사람 목록 = 1명 (C-341)")
	var bare: float = float(t.daily_yield(quarry).stone)
	_check(is_equal_approx(float(t.daily_yield(quarry, true).stone), bare * 1.5) and bare > 0.0, "하루 약 n개: 도구 몫 ×1.5, 기본값은 도구 빼고 (계약 수량용)")
	var had: Dictionary = digger.skills
	digger.skills = {"stone": 3}
	var star: float = t.book.star_speed(digger, "stone", quarry)
	_check(star > 1.0 and is_equal_approx(float(t.daily_yield(quarry, false, true).stone), bare * star) and is_equal_approx(float(t.daily_yield(quarry).stone), bare), "하루 약 n개: 솜씨 ★ 몫까지 (×%.1f), 기본값은 ★ 빼고 (계약 수량용)" % star)
	digger.skills = had
	run.sync_companions_to_territory()
	Foremen.assign(t, "blacksmith", SmithyWork.smithy(t).uid)
	_check(SmithyWork.craft_grade(t) == BattleTypes.Grade.UNCOMMON, "볼크 배치: 고급 제작")
	t.companions.blacksmith.level = 8
	var forge_town: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	forge_town.companions = t.companions.duplicate(true)  # 관리인은 런이 채움
	_six_hours(forge_town)
	_check(SmithyWork.craft_grade(t) == BattleTypes.Grade.RARE, "볼크 8레벨: 희귀 제작")

	var g: Dictionary = run.gear_rack.gear[0]
	_check(run.gear_rack.enhance_block_reason(g) == "연구 「담금질」 필요" and run.gear_rack.enhance(g.uid) == "연구 「담금질」 필요" and g.plus == 0, "담금질 전엔 강화 막힘 (강화석보다 먼저, C-280)")
	t.research.done["temper"] = true
	_check(run.gear_rack.enhance_block_reason(g) == "강화석 부족", "강화석이 있어야 강화")
	t.items["temper_stone"] = 10
	t.companions.blacksmith.fatigue = 0
	t.book.seat(t.book.people[0], SmithyWork.smithy(t).uid)  # 대장장이 칸 (C-052: 동료는 감독 칸이라 주인 대신 못 함)
	var eff: float = SmithyWork.smithy_efficiency(t)
	_check(eff >= 1.5 and is_equal_approx(run.gear_rack.enhance_chance(g), 1.0), "볼크(영지 S) 감독 효율 %d%% → 강화 확률 95%% + 10%%p" % roundi(eff * 100))
	run.gear_rack.unequip("x", "")
	Foremen.unassign(t, "blacksmith")
	run.gear_rack.enhance(g.uid)
	_check(g.plus == 1 and t.items.temper_stone == 9, "+0 → +1 (강화석 1, 금화 0)")
	run.gear_rack.enhance(g.uid)
	run.gear_rack.enhance(g.uid)
	_check(g.plus == 3 and is_equal_approx(run.gear_rack.enhance_chance(g), 0.0), "+1 → +3 실패 없음 (C-056)")
	_check(run.gear_rack.enhance_block_reason(g) == "최대 +3", "최대 +3")
	_check(run.gear_rack.element_block_reason(g, "dark") == "연구 「속성 새김」 필요" and run.gear_rack.element_block_reason({"uid": 0, "id": "iron_blade", "plus": 2}, "dark") == "+3부터", "+3이어도 속성 새김 전엔 막힘 (「+3부터」가 먼저)")
	t.research.done["rune_etch"] = true
	_check(run.gear_rack.element_block_reason(g, "dark") == "피 30 필요", "어둠 속성: 피 30 필요 (피 %d)" % t.blood)
	t.blood = 50
	_check(run.gear_rack.element_block_reason(g, "dark") == "" and run.gear_rack.add_element(g.uid, "dark") and g.element == "dark", "+3 이상: 어둠 속성 (피 30)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.gear_rack.gear[0].plus == 3 and copy.gear_rack.gear[0].element == "dark", "저장 → 불러오기: 장비")
	# 강철 무기 (C-280): 제련소 + 연구 「강철 단조」
	var steel_blade: EquipmentData = load("res://data/equipment/steel_blade.tres")
	t.orders.clear()
	t.gold = 200
	t.steel = 8
	var smelter: Dictionary = {"uid": t.next_uid, "id": "smelter", "pos": Vector2i(-150, -150), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	t.next_uid += 1
	t.buildings.append(smelter)
	_check(SmithyWork.craft_block_reason(t, steel_blade).begins_with("연구 「") and not SmithyWork.order_craft(t, steel_blade), "제련소만 있으면 아직 막힘 (%s)" % SmithyWork.craft_block_reason(t, steel_blade))
	t.buildings.erase(smelter)
	t.research.done["steel_forge"] = true
	_check(SmithyWork.craft_block_reason(t, steel_blade) == "제련소가 필요", "연구만 끝나면 「제련소가 필요」")
	t.buildings.append(smelter)
	# 옛 저장 (C-280 전): 하던 것은 끝난 연구로, 새 저장은 그대로
	const NEW_THREE: Array[String] = ["temper", "steel_forge", "rune_etch"]
	var reload: Callable = func(old_save: bool) -> Array:
		var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
		if old_save:
			d.territory.research.erase("smithy_research")
		var loaded: ResearchLogic = RunState.from_dict(run.plan, d).territory.research
		return NEW_THREE.filter(func(id: String) -> bool: return loaded.done.has(id))
	for id: String in NEW_THREE:
		t.research.done.erase(id)
	_check(reload.call(false).is_empty() and reload.call(true) == NEW_THREE, "옛 저장만 세 연구가 끝난 것으로 · 새 저장은 공짜로 안 끝남")
	g.element = ""
	t.buildings.erase(smelter)
	_check(reload.call(true) == ["temper"], "옛 저장: 강화한 장비만 → 담금질만")
	g.plus = 0
	_check(reload.call(true).is_empty(), "옛 저장: 해 둔 것이 없으면 없음")
	t.buildings.append(smelter)
	_check(reload.call(true) == ["steel_forge"], "옛 저장: 다 지은 제련소 → 강철 단조만")


func _test_growth_paths() -> void:
	var run := _field_run()
	var pick: Dictionary
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	# 영주 레벨업 = 강화 (C-308)
	run.levels["lord"] = 2
	pick = run.training.next_skill_pick()
	_check(pick.get("unit_id", "") == "lord" and int(pick.level) == 2 and pick.ids.all(func(id: String) -> bool: return id.begins_with("refine_")), "영주 2레벨: 강화 고르기 (%s)" % [pick.get("ids", [])])
	var lord: UnitData = load("res://data/units/lord.tres")
	var card_id: String = String(DarkRules.kept().lord_skill_ids[0])
	run.training.learn("lord", card_id)
	run.training.lord_refines[card_id] = {"cd": 0, "pow": 1}
	var plain: SkillData = RunState.load_card(card_id)
	_check(is_equal_approx(run.training.refined(lord, plain).power, plain.power * 1.2), "다듬은 카드: 효과(배율) +20%")
	_check(run.training.choose_skill(String(pick.ids[0])) and run.training.next_skill_pick().is_empty(), "하나 고르면 끝")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(copy.training.lord_refines[card_id].pow) >= 1, "다듬기 저장")
	# 장신구 효과 (C-056)
	var plug: Dictionary = run.gear_rack.add_gear("dwarf_earplug")
	run.gear_rack.equip("lord", int(plug.uid))
	var logic := run.battle_of(encounter)
	var _lord_unit: BattleUnit = logic.get_lord()
	_check(run.gear_rack.random_trinket("boss") != "" and run.spoils.spoil_info("trinket:skull_ring").text.contains("HP 1로 버팀"), "장신구 무작위 · 전리품 글")


func _test_hunters() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return b.id != "hospital" and b.id != "herb_hut")
	var a: String = run.add_hunter(1)
	var b: String = run.add_hunter(5, "archer")
	_check(run.tonight_party_ids() == ["lord", a, b] and run.party_capacity() == 2, "길드가 없어도 영주 집이 두 칸 (C-308)")
	var guild := _hut(t, "hunters_guild", Vector2i(0, 0))
	_check(run.tonight_party_ids() == ["lord", a, b], "길드 1레벨 → 세 칸 (동료 2명뿐, %s)" % [run.tonight_party_ids()])
	guild.level = 2
	_check(run.party_capacity() == 4, "길드 2레벨 → 4칸")
	_check(Units.of(b).max_hp >= roundi((load("res://data/units/hunter.tres") as UnitData).max_hp * 1.25) and Units.of(b).display_name == run.hunter(b).name, "★5 궁수: 궁수 틀 × 1.25 · 이름")
	_check(Array(run.hunter(b).traits).size() == 3 and Array(run.hunter(a).traits).size() == 1, "특성 수: ★5 = 3개 · ★1 = 1개")
	guild.level = 1
	_check(run.hunter_cap() == 3 and run.hunter_slots() == 3 and run.hunter_room(), "길드 1레벨: 둘 수 있는 모험가 3 · 밤에 3")
	guild.level = 3
	_check(run.hunter_cap() == 6 and run.hunter_slots() == 5 and TerritoryLogic.building_data("hunters_guild").max_level == 3 and TerritoryLogic.building_data("hunters_guild").display_name == "길드", "길드 3레벨: 둘 수 있는 모험가 6 · 밤에 4 (영주 포함 5)")
	guild.level = 2
	var beast: String = run.add_hunter(2, "beast")
	var healer: String = run.add_hunter(2, "healer")
	_check(Units.template_of(beast) == "wolf_child" and Units.of(beast).max_hp == roundi(110 * 0.9) and is_equal_approx(Units.of(beast).beat, 1.6) and Units.template_of(healer) == "alchemist" and Units.of(healer).attack == roundi(9 * 0.9)
		and Units.of(healer).skills.size() >= 1 and (load("res://data/units/alchemist.tres") as UnitData).levelup_skills.size() == 6, "C-121: 수인 (HP 110 · 박자 1.6) · 힐러 (공격 9) 직업 틀 · 레벨업 스킬 6")
	run.hunter(beast).traits = ["h_vampiric", "h_undying"]
	run.refresh_hunter_units()
	_check(Units.of(beast).gear_options.has("h_vampiric") and Units.of(beast).gear_options.has("h_undying"), "동료 특성이 전투 유닛에 실림")
	run.hunter(healer).traits = ["h_glutton"]
	t.food = 0
	var meal_notes: Array = []
	run.fatigue[healer] = 0
	run._glutton_meal(meal_notes)
	_check(int(run.fatigue[healer]) == t.rules.hunter_glutton_fatigue and meal_notes.size() == 1, "먹보: 먹을 게 없으면 피로 +10")
	t.food = 5
	var food_before: int = t.food
	run._glutton_meal(meal_notes)
	_check(t.food == food_before - 1 and meal_notes.size() == 1, "먹보: 하루 음식 1인분을 더 먹음")
	run.hunter_list.resize(2)
	run.sync_party()
	for id: String in t.rules.hunter_traits:
		_check(not String(t.rules.hunter_traits[id].text).contains("아직"), "특성 %s: 효과 있음" % String(t.rules.hunter_traits[id].name))
	run.hunter(a).traits = []
	t.stage = 2
	run.beds.knock(a)
	run.carry_injuries()
	_check(not run.tonight_party_ids().has(a) and run.tonight_party_ids().has(b), "쓰러진 모험가는 출정 못 함")
	var report: Array[String] = []
	run._hunter_daytime(report)
	t.day += 3
	run._hunter_daytime(report)
	_check(run.beds.pct(a) == 0, "하루를 닫을 때는 넘어간 밤 시간을 아직 안 더함")
	report.append_array(run.beds.dawn())
	_check(not run.beds.is_hurt(a) and not run.injured.has(a) and report.any(func(l: String) -> bool: return l.contains("다 나았습니다")), "사흘 지나면 다 나음")
	_hut(t, "training_yard", Vector2i(32, 0))
	run.hunter(b).duty = "train"
	run.fatigue[b] = 0
	run.levels["lord"] = 3
	run.night_exp = 100
	run._hunter_daytime(report)
	_check(int(run.exp.get(b, 0)) == 60 and int(run.fatigue[b]) == 15, "대련장 (C-122): 지난밤 파티가 받은 경험 100의 60% · 피로 +15")
	run.night_exp = 0
	run.fatigue[b] = 0
	run._hunter_daytime(report)
	_check(int(run.exp.get(b, 0)) == 60 and int(run.fatigue[b]) == 15, "아무도 안 나간 밤 뒤엔 경험 0 (피로는 그대로 +15)")
	run.night_exp = 1000
	run._hunter_daytime(report)
	_check(int(run.levels[b]) == 2 and int(run.exp.get(b, 0)) == 0 and report.any(func(l: String) -> bool: return l.contains("대련으로 레벨 2")), "영주 레벨 −1 (2레벨)에서 멈춤")
	run._hunter_daytime(report)
	_check(int(run.levels[b]) == 2 and int(run.exp.get(b, 0)) == 0, "상한에 닿으면 더 안 오름")
	run.night_exp = 0
	run.levels["lord"] = 1
	run.fatigue[a] = 70
	run._hunter_daytime(report)
	_check(int(run.fatigue[a]) == 10, "길드가 있으면 쉬는 날 −60")
	_test_hunter_days(run, a, b)
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.hunter_list.size() == run.hunter_list.size() and copy.hunter(b).job == "archer" and int(copy.hunter(b).star) == 5 and Units.exists(b), "모험가 저장 · 불러오기")


## C-168: 영주 메뉴 「파티」 창의 규칙 (RunState.party_pick)
func _test_party_pick() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var a: String = run.add_hunter(1)
	var joined: Array[String] = run.take_party_notes()
	_check(run.party_pick == [a] and joined.any(func(l: String) -> bool: return l.contains("밤의 서약")), "합류하면 서약 알림 · 빈 칸에 저절로 (C-308: 길드가 없어도 두 칸)")
	var b: String = run.add_hunter(2, "archer")
	_check(run.party_pick == [a, b] and String(run.take_party_notes()[-1]).contains("파티에 들어갔습니다"), "새 동료: 빈 칸이 있으면 저절로 파티에")
	var c: String = run.add_hunter(3, "beast")
	_check(run.party_pick == [a, b] and String(run.take_party_notes()[-1]).contains("파티 칸이 찼습니다"), "칸이 차 있으면 밖 + 「파티 칸이 찼습니다」")
	_check(run.party_toggle(c).contains("칸이 찼습니다") and run.party_pick == [a, b], "꽉 찬 칸에 넣기 → 거절")
	_check(run.party_toggle(a) == "out" and run.party_pick == [b], "파티 동료를 누르면 빠짐")
	_check(run.party_toggle(c) == "in" and run.party_pick == [b, c] and run.tonight_party_ids() == ["lord", b, c], "밖의 동료를 누르면 빈 칸 (뒤)으로 · 고른 순서 = 칸 순서")
	run.party_slots_known = 2
	_hut(t, "hunters_guild", Vector2i(0, 0))
	run.sync_party()
	_check(run.take_party_notes().has(RunState.OATH_GUILD_LINE) and run.party_pick == [b, c] and run.party_free() == 1, "길드 완공: 세바스 길드 규칙 첫 줄 · 칸이 늘어도 플레이어가 뺀 동료는 다시 안 넣음")
	run.beds.hurt[b] = 40.0
	run.beds.down[b] = 100
	run.injured.append(b)
	_check(run.party_pick.has(b) and run.tonight_party_ids() == ["lord", c] and run.party_block_reason(b).begins_with("부상 40%"), "다친 동료: 파티에 남되 그 밤엔 안 나감 (칸이 붉게)")
	_check(run.party_toggle(a) == "in" and run.tonight_party_ids() == ["lord", c, a], "빈 자리는 플레이어가 메움")
	var rows: Dictionary = run.party_rows(run.tonight_party())
	_check(rows.get("lord", "") != "" and rows.size() == 3, "앞줄 / 뒷줄 미리 보기 (%s)" % [rows])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(loaded.party_pick == run.party_pick and loaded.party_out == run.party_out and loaded.tonight_party_ids() == run.tonight_party_ids(), "저장 · 불러오기: 고른 순서 그대로")
	saved.erase("party_pick")
	saved.erase("party_out")
	for h: Dictionary in saved.hunter_list:
		h["out"] = String(h.id) != a  # 옛 저장의 「출정 ✗」
	var old: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(old.party_pick.has(c) and not old.party_pick.has(a), "옛 저장: 출정 표시 · 안 다친 사람 (%s)" % [old.party_pick])


func _test_rescues() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var board: QuestBoard = t.quest_board
	run.recruited.clear()
	run.rescue_log.rescue_done.clear()
	run.sync_companions_to_territory()
	var notes: Array[QuestData] = QuestBoard.all().filter(func(q: QuestData) -> bool: return q.kind == "recruit")
	var named: Array = notes.filter(func(q: QuestData) -> bool: return q.recruit.begins_with("named:") and int(QuestBoard.recruit_info(q).star) <= 4)
	_check(notes.size() >= 24 and named.size() >= 9 and notes.all(func(q: QuestData) -> bool: return q.easy != "" and q.hard != "" and not QuestBoard.recruit_info(q).is_empty()), "영입 쪽지: 후보 ★2~3 · 이름 있는 ★4 12 · ★5 (%d장)" % notes.size())
	_check(["abel_silver", "niel_core", "finch_valuable", "wolf_quiet", "bandit_toll"].all(func(id: String) -> bool: return QuestBoard.data(id) == null), "이상한 의뢰 다섯은 없음 (C-336)")
	# 단계
	_check(run.rescue_log.recruit_stage() == 0, "단계 0: 송곳니 전")
	run.field_flags["slain:w_t5"] = true
	_check(run.rescue_log.recruit_stage() == 1, "단계 1: 잿빛 송곳니를 잡음")
	for i in range(1, 4):
		run.field_flags["clue:north:%d" % i] = true
	_check(run.rescue_log.recruit_stage() == 2, "단계 2: 어느 영지든 흔적 3")
	run.field_flags["slain:n_t17"] = true
	_check(run.rescue_log.recruit_stage() == 3, "단계 3: 문지기를 잡음")
	for key: String in ["slain:w_t5", "clue:north:1", "clue:north:2", "clue:north:3", "slain:n_t17"]:
		run.field_flags.erase(key)
	# 게시판 → ★2 쪽지
	board.built_before = true  # 영주 집에 붙은 게시판 (C-336)
	t.day = 4
	board.fill_recruit(t.rng)
	_check(not board.recruit_offer.is_empty() and int(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.id))).star) == 2 and board.offers.all(func(o: Dictionary) -> bool: return QuestBoard.data(String(o.id)).kind != "recruit"), "게시판을 지으면 영입 쪽지 1장 (★2, 일반 쪽지와 따로)")
	var _qd: QuestData = QuestBoard.data("rc_debt_archer")
	board.recruit_offer = {"uid": 900, "id": "rc_debt_archer", "name": "토마스"}
	_check(board.recruit_accept_block().contains("길드"), "동료 쪽지: 길드가 있어야 받음 (%s)" % board.recruit_accept_block())
	_hut(t, "hunters_guild", Vector2i(8, 0)).level = 2
	_check(board.recruit_accept_block() == "" and board.accept_recruit("hard") and board.recruit_offer.is_empty() and String(board.recruit_active.path) == "hard", "어려운 길로 받기 → 손님방")
	var food: int = t.food
	board.start_day([], t.rng)
	_check(t.food == maxi(food - QuestBoard.GUEST_FOOD, 0) and board.recruit_offer.is_empty(), "손님방은 식량 1 · 머무는 동안 새 영입 쪽지 없음")
	var lines: Array[String] = board.on_night({"bandit": 2, "bandit_archer": 1}, 3, 0, 0, 0)
	_check(bool(board.recruit_active.ready) and lines.any(func(l: String) -> bool: return l.contains("토마스")), "어려운 길: 도적 3 처치 → 끝")
	run.night_index = 5
	var level: int = run.join_level()
	var dawn: Array[String] = []
	run.rescue_log.recruit_dawn(dawn)
	var h: Dictionary = run.hunter_list.filter(func(x: Dictionary) -> bool: return x.name == "토마스")[0] if run.hunter_list.any(func(x: Dictionary) -> bool: return x.name == "토마스") else {}
	_check(not h.is_empty() and int(h.star) == 2 and h.job == "archer" and Array(h.traits) == ["h_vital"] and int(run.levels[String(h.id)]) == level and board.recruit_active.is_empty() and board.recruit_gone.has("rc_debt_archer") and dawn[0].contains("토마스"),
		"아침에 합류: ★2 궁수 · 어려운 길 특성 (급소) · 영주 −2레벨 · 새벽 소식")
	board.fill_recruit(t.rng)
	_check(not board.recruit_offer.is_empty() and String(board.recruit_offer.id) != "rc_debt_archer", "끝낸 쪽지는 다시 안 나옴 · 새 쪽지")
	# 쉬운 길 · 건네기 · 포기
	board.recruit_offer = {"uid": 901, "id": "rc_maid", "name": "안나"}
	board.accept_recruit("easy")
	t.gold = 10
	_check(board.recruit_turn_in_block().contains("금화"), "건네기: 금화가 모자라면 못 함")
	t.gold = 100
	_check(board.recruit_turn_in() != "" and t.gold == 60 and bool(board.recruit_active.ready), "쉬운 길: 금화 40 건네기 → 내일 아침 합류")
	dawn.clear()
	run.rescue_log.recruit_dawn(dawn)
	_check(run.hunter_list.any(func(x: Dictionary) -> bool: return x.name == "안나" and Array(x.traits) == ["h_quick_heal"]), "쉬운 길 특성 (회복 빠름)")
	board.recruit_offer = {"uid": 902, "id": "rc_sword", "name": "카를"}
	board.accept_recruit("easy")
	_check(board.give_up_recruit().contains("떠났") and board.recruit_active.is_empty() and board.recruit_gone.has("rc_sword"), "포기하면 떠남 (그 판엔 다시 안 나옴)")
	# 관리인 쪽지 · 조건 길
	board.recruit_offer = {"uid": 903, "id": "rc_carpenter", "name": "술꾼 목수"}
	_check(board.recruit_accept_block() == "", "관리인 쪽지: 받을 수 있음 (%s)" % board.recruit_accept_block())
	_check(board.accept_recruit("easy"), "관리인 쪽지 받기")
	t.book.add_new(3, "migrant")
	dawn.clear()
	run.rescue_log.recruit_dawn(dawn)
	var mood_ok: bool = t.book.average_mood() >= 55
	_check(mood_ok == run.sup_list.any(func(s: Dictionary) -> bool: return s.name == "술꾼 목수"), "조건 길 (영지민 기분 55): 맞으면 아침에 관리인으로 (기분 %d)" % t.book.average_mood())
	if not mood_ok:
		board.recruit_mark_ready()
		run.rescue_log.recruit_dawn(dawn)
	var bern: Dictionary = run.sup_list.filter(func(s: Dictionary) -> bool: return s.name == "술꾼 목수")[0]
	_check(t.companions.has(String(bern.id)) and dawn.any(func(l: String) -> bool: return l.contains("술꾼 목수") and not l.contains("숙소")), "합류 · 새벽 소식 (%s)" % [dawn])
	_check(Array(bern.fit) == ["carpenter"] and Array(bern.traits) == ["kind"] and int(bern.star) == 2, "관리인 ★2 건축소 · 쉬운 길 특성 (친절함)")
	# ★4: 단계 2 · ★4 자리 전투 · 아침 합류 · 1명 뒤엔 단계 3까지 안 나옴
	for i in range(1, 4):
		run.field_flags["clue:west:%d" % i] = true
	board.recruit_offer = {}
	board.recruit_gone.clear()
	var seen4: bool = false
	for s in 30:
		board.recruit_offer = {}
		board.fill_recruit(t.rng)
		var star: int = int(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.get("id", "rc_debt_archer")))).star)
		if not star in [3, 4]:
			_check(false, "단계 2 쪽지는 ★3 · ★4 (%d)" % star)
		seen4 = seen4 or star == 4
	_check(seen4, "단계 2: 가끔 이름 있는 ★4 쪽지")
	# 이름 있는 관리인 (볼크): 조건 길
	board.recruit_offer = {"uid": 905, "id": "rc_blacksmith", "name": "볼크"}
	_check(QuestBoard.recruit_paths(QuestBoard.data("rc_blacksmith")) == ["hard"] and not board.accept_recruit("easy"), "★4 쪽지는 쉬운 길이 없음")
	board.accept_recruit("hard")
	board.recruit_active.path = "easy"  # 쉬운 길로 받아 둔 옛 저장은 그대로 끝낼 수 있음
	dawn.clear()
	run.rescue_log.recruit_dawn(dawn)
	_check(not run.recruited.has("blacksmith"), "볼크 쉬운 길: 대장간 2레벨 전엔 아직")
	var smithy := _hut(t, "smithy", Vector2i(24, 0))
	smithy.level = 2
	run.rescue_log.recruit_dawn(dawn)
	_check(run.recruited.has("blacksmith") and t.companions.has("blacksmith") and not run.tonight_party_ids().has("blacksmith"), "대장간 2레벨 → 아침에 볼크 (관리인)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.quest_board.named_joined == 1 and copy.territory.quest_board.recruit_gone.has("rc_blacksmith") and copy.rescue_log.rescue_done.has("blacksmith") and copy.territory.quest_board.stage_of.is_valid(), "저장: 영입 기록 · 불러오면 단계 연결 (%s · %s · %s · %s)" % [copy.territory.quest_board.named_joined, copy.territory.quest_board.recruit_gone, copy.rescue_log.rescue_done, copy.territory.quest_board.stage_of.is_valid()])


## C-277: 모험가는 밤에 구해서만. 어둠의 상인의 사람 칸 · 게시판 영입 쪽지는 관리인만 (새 전투 스위치가 켜진 런)
func _test_no_hunter_sources() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var dm: DarkMerchantLogic = t.dark_merchant
	var ids: Dictionary = {}
	for i in 60:
		t.rng.seed = i + 1
		dm.fill(9 + i % 12, t.rng)
		for e: Dictionary in dm.buy_entries():
			if e.kind == "person":
				ids[String(e.id)] = int(ids.get(String(e.id), 0)) + 1
	_check(ids.size() == 1 and int(ids.get("sup", 0)) == 60, "사람 칸은 늘 관리인 (%s)" % [ids])
	t.gold = 500
	t.blood = 50
	t.hunter_room_free = 0
	var person: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	_check(dm.buy_block(person) == "" and dm.entry_name(person).begins_with(SupNames.title(t.rules, int(person.star), String(person.fit))), "길드가 없어도 살 수 있음 (%s)" % dm.entry_name(person))
	dm.buy(person)
	var sups: int = run.sup_list.size()
	var hunters: int = run.hunter_list.size()
	var report: Array[String] = []
	run.take_arrivals(report)
	_check(run.sup_list.size() == sups + 1 and run.hunter_list.size() == hunters and int(run.sup_list[-1].star) == int(person.star) and run.sup_list[-1].name == person.name and Array(run.sup_list[-1].fit) == [person.fit] and run.sup_why[run.sup_list[-1].id] == "어둠의 상인", "산 다음 새벽에 관리인이 옴 (%s)" % [report])
	# 저장에 진열된 모험가 칸
	var d: Dictionary = dm.to_dict()
	for e: Dictionary in d.stock:
		if e.kind == "person":
			e.id = "hunter"
			e.erase("name")
			e.erase("fit")
			e.star = 3
			e.price = 150
			e.left = 1
	dm.load_dict(JSON.parse_string(JSON.stringify(d)))
	var old: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	_check(dm.entry_name(old) == "관리인 후보 ★★★" and dm.price_of(old) == 150 and int(old.left) == 1, "옛 저장의 모험가 칸 → 관리인 후보, 값 · ★ · 남은 수 그대로 (%s)" % dm.entry_name(old))
	# 게시판 (새 이야기): 단계 0 ~ 3 모두 관리인만
	_hut(t, "hunters_guild", Vector2i(8, 16))
	t.day = 12
	var board: QuestBoard = t.quest_board
	for stage in 4:
		board.stage_of = func() -> int: return stage
		var kinds: Dictionary = {}
		for i in 40:
			t.rng.seed = i + 1
			board.recruit_offer = {}
			board.fill_recruit(t.rng)
			if not board.recruit_offer.is_empty():
				var kind: String = String(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.id))).kind)
				kinds[kind] = int(kinds.get(kind, 0)) + 1
		_check(kinds.keys() == ["sup"], "게시판 단계 %d: 영입 쪽지는 관리인만 (%s)" % [stage, kinds])


func _test_star5() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var masters: Array = RescueData.all().filter(func(r: RescueData) -> bool: return r.fit != "")
	_check(masters.size() == 21 and masters.filter(func(r: RescueData) -> bool: return r.source == "contract").size() == 9, "★5 감독 21 (밤 핀 12 · 명인 계약서 9) + 드워프 호감 2")
	_check(run.rescue_log.rescue_pins(15).is_empty(), "밤 핀으로 오는 ★5는 없음 (영입 쪽지 · 계약서로만, C-123)")
	run.recruit("m_lodge")
	var sid: String = String(run.sup_list[-1].id)
	var lodge := _hut(t, "hunting_lodge", Vector2i(0, 0))
	var smithy := _hut(t, "smithy", Vector2i(8, 0))
	_check(Foremen.sup_star(t, sid) == 5 and Foremen.companion_name(t, sid) == "짐승 무덤지기" and Foremen.assign_block_reason(t, sid, lodge.uid) == "" and Foremen.assign_block_reason(t, sid, smithy.uid) != "",
		"★5 짐승 무덤지기: 사냥막만 감독")
	_check(Foremen.sup_effect_text(t, sid).contains("적 1마리"), "★5 효과 글")
	run.recruit("m_mill")
	var mid: String = String(run.sup_list[-1].id)
	var mill := _hut(t, "mill", Vector2i(16, 0))
	t.companions[mid].effect_kind = ""
	var base: float = Foremen.sup_bonus(t, mid, mill)
	run.sync_companions_to_territory()
	_check(is_equal_approx(Foremen.sup_bonus(t, mid, mill) - base, 1.0), "★5 풍차 주인: 방앗간 효율 +100%%p 더 (%.2f → %.2f)" % [base, Foremen.sup_bonus(t, mid, mill)])
	run.recruit("m_training")
	var tid: String = String(run.sup_list[-1].id)
	var yard := _hut(t, "training_yard", Vector2i(24, 0))
	Foremen.assign(t, tid, yard.uid)
	_check(is_equal_approx(run._training_mult(), t.rules.spar_ratio[0] * 2.0), "★5 뼈 교관: 대련 경험 ×2 (60% → 120%)")
	run.dwarf_favor = 40
	run.recruit("m_smith")
	_check(run.dwarf_favor == 10, "드워프 공방장을 끌고 오면 호감 −30")
	# 명인 계약서
	t.rules.dark_contract_chance = 1.0
	t.dark_merchant.fill(15, t.rng)
	_check(not t.dark_merchant.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "contract"), "문지기를 잡기 전엔 명인 계약서 없음")
	t.dark_merchant.contract_open = true
	t.dark_merchant.fill(15, t.rng)
	var contract: Array = t.dark_merchant.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "contract")
	_check(contract.size() == 1 and RescueData.of(String(contract[0].id)).source == "contract", "문지기를 잡은 뒤 (단계 3) 어둠의 상인에 명인 계약서")
	t.gold = 999
	t.blood = 99
	t.dark_merchant.buy(contract[0])
	var notes: Array[String] = []
	run.take_arrivals(notes)
	_check(int(run.sup_list[-1].star) == 5 and String(run.sup_list[-1].master) == String(contract[0].id) and t.blood == 39 and notes[0].contains("계약서"), "계약서 → 새벽에 ★5 (금화 300 · 피 60)")
	t.dark_merchant.fill(16, t.rng)
	_check(not t.dark_merchant.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "contract" and e.id == contract[0].id), "이미 있는 ★5는 계약서에 안 나옴")
	# 전설 모험가
	_hut(t, "hunters_guild", Vector2i(32, 0)).level = 3
	run.recruit("h_nia")
	_check(run.hunter_list.any(func(h: Dictionary) -> bool: return h.named == "h_nia" and int(h.star) == 5 and h.job == "archer"), "구하면 ★5 궁수 니아")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	copy.sync_companions_to_territory()
	_check(Foremen.sup_effect_text(copy.territory, tid).contains("대련") and Foremen.sup_star(copy.territory, mid) == 5, "★5 감독 저장")


## 의뢰 게시판 (C-114): 4일부터 · 쪽지 3장 · 받기 2개 · 넘기기 · 자동 완료 · 포기 벌칙 · 지킬 조건 · 기한 없음
func _test_quest_board() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var qb: QuestBoard = t.quest_board
	t.unlocks.open_all()
	t.day = 4
	_check(TerritoryLogic.build_hidden("quest_board") and not TerritoryLogic.buildable_list(3).any(func(d: BuildingData) -> bool: return d.id == "quest_board")
		and not TerritoryTabs.CHIPS.any(func(chip: Array) -> bool: return (chip[2] as Array).has("quest_board")) and not BuildUnlocks.REALM_BUILDINGS.has("quest_board"), "짓지 않음: 건설 창 · 마을 칩에 없음 (C-336)")
	_check(not qb.is_up() and qb.level() == 0 and qb.offer_slots() == 0 and HouseBuildFx.art(1, qb.is_up()) == "manor", "7일까지는 안 붙음 · 그림도 그대로")
	_check(HouseBuildFx.art(1, true) == "manor_board" and HouseBuildFx.art(2, true) == "castle_board" and HouseBuildFx.art(3, true) == "castle_3_board", "그림 이름 「_board」")
	var art_ok: bool = true
	for id: String in ["manor", "castle", "castle_3"]:
		var with: Texture2D = PixelArt.td_building(id + "_board")
		if with == null or with.get_size() != PixelArt.td_building(id).get_size() or not Rect2(Vector2.ZERO, with.get_size()).encloses(HouseBuildFx.BOARD_BOX[id + "_board"]):
			art_ok = false
	_check(art_ok, "게시판 그림 셋: 크기는 그대로 · 게시판 네모가 그림 안")
	t.day = t.wages.realm_day() - 1
	_check(not qb.is_up(), "새 이야기: 7일까지는 안 붙음")
	t.day = t.wages.realm_day()
	var morning: Array[String] = []
	qb.start_day(morning, t.rng)
	_check(qb.is_up() and qb.first_filled and not qb.offers.is_empty() and morning.has(QuestBoard.NEW_LINE) and qb.fresh, "8일 아침에 붙고 첫 쪽지가 바로 (%d장 · %s)" % [qb.offers.size(), morning])
	qb.offers.clear()
	t.stage = 2
	var two: Array[int] = [qb.level(), qb.offer_slots(), qb.active_slots()]
	t.stage = 3
	var three: Array[int] = [qb.level(), qb.offer_slots(), qb.active_slots()]
	t.stage = 1
	_check(two == ([2, 4, 2] as Array[int]) and three == ([3, 4, 3] as Array[int]) and qb.offer_slots() == 3 and qb.active_slots() == 2, "단계 = 영주 집 단계: 쪽지 3 / 4 / 4 · 받기 2 / 2 / 3")
	qb.fill(t.rng)
	_check(qb.offers.size() >= 1 and qb.offers.size() <= 3, "쪽지는 3장까지 (조건이 맞는 것만, %d)" % qb.offers.size())
	# 가져오기: 가죽 5 → 넘기기 → 보상
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("lodge_hide"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("wolf_pack"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("lost_family"), t.rng))
	var hide_uid: int = int(qb.offers[0].uid)
	var wolf_uid: int = int(qb.offers[1].uid)
	var lost_uid: int = int(qb.offers[2].uid)
	var regular: Dictionary = t.book.by_id(int(qb.offers[0].who_id))
	_check(String(qb.offers[0].who) == "resident" and not regular.is_empty() and String(qb.offers[0].who_name) == "사냥막 단골 %s" % regular.name, "사냥막 의뢰한 사람 = 기분이 바뀌는 그 영지민 (%s)" % qb.offers[0].who_name)
	_check(qb.accept(hide_uid) and qb.accept(wolf_uid) and not qb.accept(lost_uid) and qb.accept_block(lost_uid).contains("가득"), "받기 2개까지, 3개째는 못 받음")
	t.items["hide"] = 3
	_check(qb.turn_in_block(hide_uid).contains("모자람") and qb.progress_text(QuestBoard.find(qb.active, hide_uid)).contains("3 / 5"), "가죽 3 / 5 → 아직 못 넘김")
	t.items["hide"] = 6
	var gold: int = t.gold
	var said: String = qb.turn_in(hide_uid)
	_check(said.begins_with("의뢰 끝") and t.items.hide == 1 and t.gold == gold + QuestRewards.row(1).gold and int(qb.discounts.get("hunting_lodge", 0)) == 30, "넘기기 → 가죽 −5 · 💀1 기본 금화 · 사냥막 할인 (C-141, %s)" % said)
	# 처치: 늑대 3 → 다음 새벽 자동 완료 → 보상 받기
	var lines: Array[String] = qb.on_night({"wolf": 2, "wolf_alpha": 1}, 0, 0, 0, 0)
	var wolf: Dictionary = QuestBoard.find(qb.active, wolf_uid)
	_check(bool(wolf.ready) and lines.size() == 1 and lines[0].contains("영주 집에서 보상을 받으세요") and qb.any_ready(), "늑대 3 처치 → 자동 완료 (%s)" % [lines])
	_check(qb.claim(wolf_uid).begins_with("의뢰 끝") and qb.active.is_empty(), "보상 받기")
	# 지킬 조건: 「인간은 죽이지 말 것」 중 인간을 죽이면 실패 · 의심 +5 (쓰는 의뢰가 없어 테스트용 의뢰로, C-336)
	var quiet := QuestData.new()
	quiet.id = "t_quiet"
	quiet.title = "테스트: 조용히"
	quiet.kind = "kill"
	quiet.requester = "resident"
	quiet.need = {"wolf": 2}
	quiet.keep = "no_human"
	quiet.suspicion = true
	QuestBoard.all().append(quiet)
	qb.offers.append(qb._make(quiet, t.rng))
	var quiet_uid: int = int(qb.offers[-1].uid)
	qb.accept(quiet_uid)
	var before: int = t.suspicion
	lines = qb.on_night({"bandit": 1}, 1, 0, 0, 0)
	_check(lines.size() == 1 and lines[0].contains("약속을 어겼") and qb.active.is_empty() and t.suspicion > before, "인간을 죽이면 실패 · 의심 %d → %d (%s)" % [before, t.suspicion, lines])
	QuestBoard.all().erase(quiet)
	qb.history.erase("t_quiet")
	# 포기: 의뢰한 사람 기분 −5 · 👁 의심 +3
	var lost: Dictionary = QuestBoard.find(qb.offers, lost_uid)
	lost.who = "resident"
	lost.who_id = int(t.book.people[0].id)
	qb.accept(lost_uid)
	var p: Dictionary = t.book.people[0]
	said = qb.give_up(lost_uid)
	_check(said.contains("기분 -5") and said.contains("의심 +3") and p.memories.any(func(m: Dictionary) -> bool: return m.key == "quest_failed" and int(m.value) == -5), "포기 → 기분 −5 · 👁 의심 +3 (%s)" % said)
	# 기한 없음: 며칠이 지나도 그대로, 빈 자리만 채움
	qb.offers.clear()
	qb.fill(t.rng)
	var keep: Array = qb.offers.map(func(q: Dictionary) -> int: return int(q.uid))
	qb.accept(int(qb.offers[0].uid))
	for i in 5:
		var out: Array[String] = []
		qb.start_day(out, t.rng)
	_check(qb.active.size() == 1 and int(qb.active[0].uid) == keep[0] and qb.offers.size() <= 3 and qb.offers.any(func(q: Dictionary) -> bool: return int(q.uid) == keep[1]), "받은 의뢰 · 걸린 쪽지는 며칠 지나도 그대로 · 빈 자리만 새로")
	_check(qb.offers.all(func(q: Dictionary) -> bool: return not qb.history.has(String(q.id))), "끝낸 · 포기한 쪽지는 다시 안 붙음 (C-141)")
	# 영지 일: 빵집이 되면 자동 완료
	qb.active.clear()
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("bakery_build"), t.rng))
	qb.accept(int(qb.offers[0].uid))
	var bakery: Dictionary = {}
	t.stage = 2  # 빵집은 2단계부터
	_rich(t)
	t.blood += 999
	for y in range(8, 40):
		for x in range(8, 40):
			if bakery.is_empty() and t.place_block_reason("bakery", Vector2i(x, y)) == "" and t.place("bakery", Vector2i(x, y)):
				bakery = t.buildings[-1]
	bakery.days_left = 0
	lines.clear()
	qb.check_build(lines)
	_check(not bakery.is_empty() and bool(qb.active[0].ready), "빵집을 지으면 「빵집을 지어 주세요」 완료")
	# 저장
	var copy := QuestBoard.new(t)
	copy.load_dict(qb.to_dict())
	_check(copy.active.size() == 1 and copy.offers.size() == qb.offers.size() and copy.seq == qb.seq, "저장 · 불러오기")


## C-230: 시트 칸 크기 · 동료 그림 · 쉬면 산책 (안 먹음) · 부상 · 낮 일이면 그 자리 · 영지민 1번과 안 섞임
func _test_town_hunters() -> void:
	_check_foremen()
	_check(PixelArt.walk_cell(PixelArt.walk_sheet(PixelArt.character("residents/farmer"))) == Vector2(18, 29), "영지민 시트 칸 = 18×29")
	_check(PixelArt.walk_cell(PixelArt.walk_sheet(PixelArt.character("lord"))) == Vector2(40, 40), "미라벨 시트 칸 = 40×40")
	var all_art: bool = true
	for named: String in ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]:
		var tex: Texture2D = PixelArt.hunter({"id": "h1", "named": named})
		all_art = all_art and tex != null and PixelArt.walk_cell(PixelArt.walk_sheet(tex)) == Vector2(40, 40)
	_check(all_art, "다섯 명 모두 PixelArt.hunter가 그림 (시트 칸 40×40)")
	_check(PixelArt.hunter({"id": "h9", "named": ""}) == null, "이름 없는 모험가는 null")
	var sup_art: bool = true  # 관리인 여섯 (C-274)
	for id: String in ["blacksmith", "hunter", "tax_officer", "cook", "wolf_child", "alchemist"]:
		var tex: Texture2D = PixelArt.overseer(id)
		var file: String = String(PixelArt.COMPANION_FILES[id])
		sup_art = sup_art and tex != null and tex.get_size() == Vector2(40, 40) and PixelArt.walk_cell(PixelArt.walk_sheet(tex)) == Vector2(40, 40) \
			and tex.resource_path.get_file() == file + ".png" and PixelArt.walk_sheet(tex).resource_path.get_file() == file + ".png" \
			and PixelArt.overseer_face(id).get_size() == PixelArt.OVERSEER_FACE.size
	_check(sup_art, "관리인 여섯: 앞모습 40×40 · 같은 이름의 걷기 시트 (칸 40×40) · 얼굴은 몸만 잘라서")
	_check(PixelArt.overseer("s1") != null and PixelArt.overseer("s1") == PixelArt.servant(absi(hash("s1"))), "이름 없는 관리인 = 영지민 그림 (id마다 늘 같은 것)")
	var t := _flat()
	_rich(t)
	t.food = 999
	t.residents = 3
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var p: Dictionary = t.book.people[0]
	for q in t.book.people:
		q.fatigue = 0
		t.book.unseat(q)
	var hid: String = "h%d" % int(p.id)  # int("h1") = 1이라 영지민과 번호가 같은 동료
	var hk: String = "h:" + hid
	var pk: String = "p:%d" % int(p.id)
	var h: Dictionary = {"id": hid, "name": "하겐", "job": "archer", "star": 2, "named": "h_bram", "doing": "rest", "duty": "rest", "home": 0, "post": 0}
	t.hunters = [h, {"id": "hx", "name": "누군가", "job": "archer", "star": 1, "named": "", "doing": "rest"}]
	var lg: Logistics = t.logistics
	var seen: Dictionary = {}
	for i in 240:
		lg.tick()
		seen[lg.agents[hk].cell] = true
	_check(lg.agents[hk].kind == "stroll" and seen.size() >= 10, "쉬는 동료는 영지를 돌아다님 (4시간에 %d칸)" % seen.size())
	_check(not lg.agents.has("h:hx"), "이름 없는 모험가는 영지에 안 나옴")
	_check(lg.agents.has(pk) and lg.agents[pk].who == p, "동료 %s가 있어도 영지민 %d번은 그대로" % [hid, int(p.id)])
	p.satiety = 0
	for i in 120:
		lg.tick()
		if int(p.satiety) > 0:
			break
	_check(int(p.satiety) > 0 and String(lg.agents[hk].task.get("type", "")) != "eat", "영지민은 먹으러 가고, 동료는 먹으러 가지 않음")
	h.doing = "guard"
	var from: Vector2i = lg.agents[hk].cell
	lg._sync_agents()
	var spot: Vector2i = lg.hunter_spot(h)
	_check(lg.agents[hk].kind == "post" and lg.agents[hk].task.at == spot and spot.distance_to(lg.portal_door()) <= 3.0 and (lg.agents[hk].cell == from),
		"경비로 바꾸면 서 있던 자리에서 갈림길로 걸어감")
	var beat: Dictionary = {}  # C-290: 갈림길 ↔ 건물 앞 순찰
	var back: int = 0
	for i in 600:
		lg.tick()
		beat[lg.agents[hk].cell] = true
		if lg.agents[hk].cell == spot and lg.agents[hk].path.is_empty():
			back += 1
	_check(back > 0 and beat.size() >= 10 and lg.agents[hk].kind == "post", "경비는 갈림길과 건물 앞을 오감 (10시간에 %d칸 · 갈림길에 선 %d분)" % [beat.size(), back])
	from = lg.agents[hk].cell
	h.doing = "rest"
	lg._sync_agents()
	_check(lg.agents[hk].kind == "stroll" and lg.agents[hk].cell == from, "다시 쉬기 → 그 자리에서 산책 시작")
	t.hunter_injury = {hid: 2}
	lg._sync_agents()
	_check(lg.agents[hk].kind == "post" and lg.hunter_spot(h) == lg.rest_door(h), "부상이면 길드 앞 (길드가 없으면 영주 집 앞)에 섬")
	for i in 300:
		lg.tick()
	var far: float = 0.0
	beat.clear()
	for i in 300:
		lg.tick()
		beat[lg.agents[hk].cell] = true
		far = maxf(far, (lg.agents[hk].cell as Vector2i).distance_to(lg.rest_door(h)))
	_check(beat.size() >= 2 and far <= 8.0, "다친 동료는 길드 앞에서만 천천히 (5시간에 %d칸 · 가장 멀리 %.1f칸)" % [beat.size(), far])
	t.companions["s9"] = {"name": "감독", "loyalty": 50}
	beat.clear()
	for i in 240:
		lg.tick()
		beat[lg.agents["c:s9"].cell] = true
	_check(lg.agents["c:s9"].kind == "stroll" and beat.size() >= 10, "맡은 건물이 없는 관리인도 돌아다님 (4시간에 %d칸)" % beat.size())
	yard.assigned = "s9"
	beat.clear()
	for i in 600:
		lg.tick()
		if i >= 200:
			beat[lg.agents["c:s9"].cell] = true
	_check(lg.agents["c:s9"].kind == "super" and beat.size() >= 3 and Foremen.assigned_building(t, "s9") == yard, "감독 중이면 건물 둘레를 순시 (%d칸)" % beat.size())
	h.doing = "guard"  # 저장 → 이어하기: 순찰 · 순시 도중 그대로 (C-242)
	t.hunter_injury = {}
	lg._sync_agents()
	for i in 400:
		lg.tick()
		if not lg.agents[hk].path.is_empty() and bool(lg.agents["c:s9"].task.get("round", false)):
			break
	var saved: Array = [hk, "c:s9"].map(func(k: String) -> Dictionary: return lg._agent_save(lg.agents[k]))
	var same: bool = true
	for e: Dictionary in saved:
		var got: Dictionary = lg._agent_back(t, JSON.parse_string(JSON.stringify(e)))
		same = same and not got.is_empty() and JSON.stringify(lg._agent_save(got)) == JSON.stringify(e)
		lg.agents[e.key] = got
	var cells: Array = [lg.agents[hk].cell, lg.agents[hk].path.duplicate(), lg.agents["c:s9"].cell]
	lg._sync_agents()
	_check(same and bool(lg.agents["c:s9"].task.get("round", false)) and [lg.agents[hk].cell, lg.agents[hk].path, lg.agents["c:s9"].cell] == cells, "이어하기: 가던 길 · 순시가 그대로 이어짐")
	from = lg.agents["c:s9"].cell
	yard.assigned = ""
	lg._sync_agents()
	_check(lg.agents["c:s9"].kind == "stroll" and lg.agents["c:s9"].cell == from and from != lg.door(Logistics.CASTLE), "감독을 풀면 서 있던 자리에서 산책 시작")
	t.companions.erase("s9")
	lg._sync_agents()
	_check(not lg.agents.has("c:s9"), "떠난 관리인은 지도에서 빠짐")
	t.hunter_injury = {}
	lg.end_day()
	for i in 300:
		lg.walk_tick()
	_check(lg.agents.is_empty(), "근무가 끝나면 동료도 집으로")


## 대련장에서 대련 (C-294): 대련장까지 와서 머묾 · 짝 짓기 · 넓어진 대련장의 옛 저장
func _test_sparring() -> void:
	_check(TerritoryLogic.building_data("training_yard").size == Vector2i(8, 6), "대련장 = 8×6칸")
	for count in range(1, 5):
		var solo: int = 0
		var spots: Dictionary = {}
		for i in count:
			var s: Dictionary = SparMotion.place(i, count, 600)
			spots[s.at] = true
			solo += 1 if int(s.pair) < 0 else 0
			_check(Rect2(0.6, 2.0, 6.8, 3.4).has_point(s.at), "%d명 중 %d번째 자리가 대련장 안 (%s)" % [count, i, s.at])
		_check(spots.size() == count and solo == count % 2, "%d명: 자리가 안 겹치고 허수아비는 %d명" % [count, count % 2])
	var resting: Dictionary = {}
	for h in 3:
		for i in 3:
			if int(SparMotion.place(i, 3, 600 + h * SparMotion.SWAP_MIN).pair) < 0:
				resting[i] = true
	_check(resting.size() == 3, "셋이면 한 시간마다 허수아비 치는 사람이 바뀜")
	var clash: bool = false
	var both: bool = false
	for i in 400:
		var a: Dictionary = SparMotion.pose(0, 0, i * 0.05)
		var b: Dictionary = SparMotion.pose(0, 1, i * 0.05)
		clash = clash or a.clash >= 0.0 or b.clash >= 0.0
		both = both or (a.stage in ["strike", "hit"] and b.stage in ["strike", "hit"])
	_check(clash and not both, "한 사람이 치면 다른 사람은 막거나 피함 (같이 치지 않음)")
	var t := _flat()
	_rich(t)
	var yard: Dictionary = _put_building(t, "training_yard", Vector2i(8, 8))
	t.hunters = [{"id": "h1", "name": "하겐", "job": "archer", "star": 2, "named": "h_bram", "doing": "train", "duty": "train", "home": 0, "post": 0},
		{"id": "h2", "name": "브란", "job": "warrior", "star": 1, "named": "h_brann", "doing": "train", "duty": "train", "home": 0, "post": 0}]
	var lg: Logistics = t.logistics
	lg._sync_agents()
	for i in 240:
		lg.tick()
	_check(lg.sparring() == (["h:h1", "h:h2"] as Array[String]) and lg.agents["h:h1"].cell == lg.door(int(yard.uid)), "대련하는 둘이 대련장에 와 머묾 (둘레를 안 돌아다님)")
	t.hunters[1].doing = "rest"
	lg._sync_agents()
	_check(lg.sparring() == (["h:h1"] as Array[String]), "쉬기로 바꾸면 대련에서 빠짐")


## C-232: 이름 있는 동료 다섯은 그린 초상 (336×360, 부드럽게 줄임), 나머지는 조합 얼굴 24×24 · 카드 칩이 하나면 가운데
func _test_companion_portraits() -> void:
	var drawn: bool = true
	for named: String in ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]:
		var tex: Texture2D = PortraitArt.hunter("h1", named, "archer")
		drawn = drawn and tex != null and Vector2i(tex.get_size()) == Vector2i(336, 360) and PortraitArt.filter_for(tex) == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_check(drawn, "다섯 명은 PortraitArt.hunter가 336×360 초상 · 부드럽게 줄임")
	var odo: Texture2D = PortraitArt.hunter("h2", "h_odo", "warrior")
	var mixed: Texture2D = PortraitArt.hunter("h3", "", "archer")
	_check(Vector2i(odo.get_size()) == Vector2i(24, 24) and Vector2i(mixed.get_size()) == Vector2i(24, 24) and PortraitArt.filter_for(mixed) == CanvasItem.TEXTURE_FILTER_NEAREST,
		"그림 없는 이름 있는 동료 · 무작위 동료는 조합 얼굴 24×24 (도트는 또렷하게)")
	var one: Control = CardTile.create().setup({"id": "a", "star": 2, "name": "하겐", "chips": [{"text": "회복 빠름", "color": Color.GRAY}], "art": PortraitArt.hunter("h1", "h_bram", "archer")})
	var two: Control = CardTile.create().setup({"id": "b", "star": 2, "name": "누구", "chips": [{"text": "가", "color": Color.GRAY}, {"text": "나", "color": Color.GRAY}]})
	var c1: HFlowContainer = one.find_child("Chips", true, false)
	var c2: HFlowContainer = two.find_child("Chips", true, false)
	_check(c1 != null and c1.alignment == FlowContainer.ALIGNMENT_CENTER and c2 != null and c2.alignment == FlowContainer.ALIGNMENT_BEGIN, "특성 칩이 하나면 가운데, 둘이면 왼쪽부터")
	var fit: AspectRatioContainer = one.find_child("ArtFit", true, false)
	_check(fit != null and fit.alignment_vertical == AspectRatioContainer.ALIGNMENT_END and (fit.get_child(0) as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"카드의 큰 초상은 바닥에 붙이고 부드럽게 줄임")
	one.free()
	two.free()


## 무기는 6시간: 낮에 바로 완성, 등급은 만드는 동안 볼크가 있던 시간으로
func _six_hours(t: TerritoryLogic) -> void:
	print("[6시간]")
	t.day_started = true
	t.minute = 60
	t.orders.assign([{"id": "iron_blade", "grade": 0, "at": 60}])
	t.finished_gear.clear()
	t.work_until(419)
	_check(t.finished_gear.is_empty() and t.orders.size() == 1, "5시간 59분: 아직")
	t.work_until(420)
	_check(t.orders.is_empty() and t.finished_gear.size() == 1 and int(t.finished_gear[0].grade) == BattleTypes.Grade.RARE, "6시간: 낮에 바로 완성 · 볼크가 내내 있었으면 희귀")
	t.finished_gear.clear()
	Foremen.unassign(t, "blacksmith")
	t.orders.assign([{"id": "iron_blade", "grade": 0, "at": 420}])
	t.work_until(700)
	Foremen.assign(t, "blacksmith", SmithyWork.smithy(t).uid)
	t.work_until(780)
	_check(t.finished_gear.size() == 1 and int(t.finished_gear[0].grade) == BattleTypes.Grade.COMMON, "끝날 때만 볼크를 앉히면 일반")
	t.finished_gear.clear()
	t.orders.assign([{"id": "tool", "grade": 0, "at": 0}])
	_check(SmithyWork.order_due(t.orders[0]) == TerritoryLogic.NIGHT_END and SmithyWork.order_due({"id": "iron_blade", "at": 1300}) == TerritoryLogic.NIGHT_END, "도구 · 늦은 주문은 새벽")
	t.orders.clear()
