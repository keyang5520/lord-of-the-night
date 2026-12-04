extends SceneTree
## 화면 없이 영지 로직만 확인하는 테스트 (territory.md, buildings.md 7장, resources.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_territory_logic.gd

var _failures: int = 0


func _init() -> void:
	_run("본 분지·시작 상태", _test_start)
	_run("개간", _test_clear)
	_run("건설·일꾼·완공", _test_build)
	_run("생산: 징세소·사냥막·혈창고", _test_production)
	_run("동료 배치·효율", _test_efficiency)
	_run("식량·행복·주민", _test_food_and_people)
	_run("교수대·식당 범위", _test_ranges)
	_run("피로", _test_fatigue)
	_run("저장", _test_save)
	_run("런 연결: 밤 전리품 → 영지, 피로, 리라·핀치", _test_run_link)
	_run("업그레이드·생산 증가", _test_upgrade)
	_run("채집 구역·일꾼 나눔", _test_gather)
	_run("밤 보너스 → 전투·런", _test_night_bonuses)
	_run("장비: 장착·능력치", _test_gear_equip)
	_run("장비: 대장간 제작·강화·속성", _test_gear_smithy)
	_run("폐허: 수리·잔해 뒤지기·우물", _test_ruins)
	_run("세바스의 할 일·지침·충성", _test_todos)
	_run("하루 흐름: 새벽 보고·쉬기", _test_day_flow)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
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


## 숲·바위 없는 빈 분지 (가운데 성)
func _flat() -> TerritoryLogic:
	var m := TerritoryMapData.new()
	var rows: PackedStringArray = []
	for y in 20:
		var row: String = ""
		for x in 20:
			row += "C" if x >= 8 and x < 12 and y >= 8 and y < 12 else "."
		rows.append(row)
	m.rows = rows
	var t := TerritoryLogic.new(m, (load("res://data/territory/rules.tres") as TerritoryRules).duplicate())
	t.rng.seed = 1
	return t


func _test_start() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	_check(m != null and m.size() == Vector2i(20, 20), "본 분지 20 × 20")
	var t := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	_check(t.residents == 14 and t.housing() == 20 and t.workers() == 2, "시작: 주민 14, 수용 20(성), 일꾼 2 (최소)")
	_check(t.blood_cap() == 50, "피 상한 50 (혈창고 없음)")
	_check(TerritoryLogic.buildable_list(1).size() == 8, "1단계에 지을 수 있는 건물 8종")


func _test_clear() -> void:
	var t := _flat()
	t.map.rows[0] = "FR" + t.map.rows[0].substr(2)
	var gold: int = t.gold
	_check(t.clear(Vector2i(0, 0)) == "" and t.gold == gold - 5 and t.material == 43, "숲 개간: 금화 5, 자재 +3")
	_check(t.clear(Vector2i(1, 0)) == "" and t.gold == gold - 15 and t.material == 48, "바위 개간: 금화 10, 자재 +5")
	_check(t.ground(Vector2i(0, 0)) == "." and t.clear(Vector2i(2, 0)) != "", "개간한 칸은 빈 땅, 빈 땅은 개간 불가")


func _test_build() -> void:
	var t := _flat()
	_check(t.place_block_reason("house", Vector2i(9, 9)) == "빈 땅이 아님", "성 위에는 못 지음")
	_check(t.place("house", Vector2i(0, 0)) and t.material == 30, "주거지 주문: 자재 10")
	_check(t.place("hunting_lodge", Vector2i(3, 0)) and t.place_block_reason("house", Vector2i(6, 0)) == "일꾼 부족 (2명)", "일꾼 2명: 하루에 둘까지")
	_check(t.place_block_reason("house", Vector2i(1, 1)) == "빈 땅이 아님", "다른 건물과 겹치면 안 됨")
	var report: Array[String] = t.advance_day()
	_check(report.has("완공: 주거지") and t.housing() == 30, "다음 낮에 완공, 수용 +10")
	t.gold = 999
	t.material = 999
	t.place("smithy", Vector2i(0, 4))
	var smithy_uid: int = t.buildings[-1].uid
	t.advance_day()
	_check(t.by_uid(smithy_uid).days_left == 1, "대장간은 2일 걸림")
	t.demolish(smithy_uid)
	_check(t.by_uid(smithy_uid).is_empty(), "철거")
	t.residents = 30
	_check(t.workers() == 6, "주민 30 → 일꾼 6 (5명당 1, day-play.md 9-3)")


func _built(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	t.gold += 999
	t.material += 999
	t.blood += 999
	t.residents = maxi(t.residents, 50)
	t.place(id, pos)
	var b: Dictionary = t.buildings[-1]
	b.days_left = 0
	return b


func _test_production() -> void:
	var t := _flat()
	t.rng.seed = 99
	t.residents = 20
	_built(t, "tax_office", Vector2i(0, 0))
	t.residents = 20
	t.gold = 0
	t.rules.critical_per_efficiency = 0.0
	t.advance_day()
	_check(t.gold == 20, "징세소: 주민 20 → 금화 20 (실제 %d)" % t.gold)
	t.fear = 50
	t.gold = 0
	t.residents = 20
	t.advance_day()
	_check(t.gold == 30, "공포 50 → 세금 +50%%: 30 (실제 %d)" % t.gold)

	var lodge := _flat()
	lodge.rules.critical_per_efficiency = 0.0
	_built(lodge, "hunting_lodge", Vector2i(0, 0))
	lodge.residents = 10
	lodge.food = 100
	var before: int = lodge.food
	var need: int = lodge.food_need()
	lodge.advance_day()
	_check(lodge.items.get("hide") == 1 and lodge.food == before + 10 - need, "사냥막: 식량 +10, 가죽 +1 (식량 %d → %d)" % [before, lodge.food])

	var vault := _flat()
	vault.rules.critical_per_efficiency = 0.0
	_built(vault, "blood_vault", Vector2i(0, 0))
	vault.residents = 30
	vault.blood = 0
	_check(vault.blood_cap() == 150, "혈창고: 피 상한 150")
	vault.advance_day()
	_check(vault.blood == 6, "헌혈: 주민 30 → 피 6 (실제 %d)" % vault.blood)


func _test_efficiency() -> void:
	var t := _flat()
	var b := _built(t, "tax_office", Vector2i(0, 0))
	t.companions = {"tax_officer": {"aptitude": "S", "level": 1, "fatigue": 0}, "blacksmith": {"aptitude": "S", "level": 3, "fatigue": 0}}
	_check(is_equal_approx(t.efficiency(b), 1.0), "배치 없음 100%")
	t.assign("blacksmith", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.24), "아무나(볼크 3레벨): +20%% + 레벨 4%% = 124%% (%.2f)" % t.efficiency(b))
	t.assign("tax_officer", b.uid)
	_check(is_equal_approx(t.efficiency(b), 2.1) and b.assigned == "tax_officer", "맞는 동료 핀치(영지 S): +50% + 60% = 210%")
	t.companions.tax_officer.fatigue = 40
	_check(is_equal_approx(t.efficiency(b), 1.77), "피로 40: 더한 몫 × 70%% → 177%% (%.2f)" % t.efficiency(b))
	t.companions.tax_officer.fatigue = 85
	var house := _built(t, "house", Vector2i(5, 0))
	_check(t.assign_block_reason("tax_officer", house.uid) == "배치 칸이 없는 건물", "주거지엔 배치 칸 없음")
	_check(t.assign_block_reason("tax_officer", b.uid).begins_with("탈진"), "피로 80↑ 배치 불가")


func _test_food_and_people() -> void:
	var t := _flat()
	t.companions = {"blacksmith": {}, "hunter": {}}
	t.residents = 14
	_check(t.food_need() == 9, "식량: 주민 14 × 0.5 + 동료 2 = 9")
	t.food = 100
	t.happiness = 50
	t.advance_day()
	_check(t.residents == 16, "행복 50 → 주민 +2")
	t.food = 0
	var happy: int = t.happiness
	t.advance_day()
	_check(t.happiness == happy - 10 and t.hunger_days == 1, "식량 부족: 행복 -10")
	t.advance_day()
	t.advance_day()
	_check(t.residents < 16 + 2, "3일 연속 굶으면 주민이 떠남 (%d)" % t.residents)
	var full := _flat()
	full.residents = 20
	full.food = 100
	full.advance_day()
	_check(full.residents == 20, "수용량(20)이 차면 더 안 옴")


func _test_ranges() -> void:
	var t := _flat()
	t.food = 999
	_built(t, "house", Vector2i(0, 0))
	_built(t, "canteen", Vector2i(3, 0))
	_check(t._happiness_bonus() == 5, "식당 반경 8칸 안 주거지: 행복 +5")
	t.happiness = 50
	t.residents = 10
	t.advance_day()
	_check(t.happiness == 55, "행복이 목표(55)로 다가감 (%d)" % t.happiness)
	var g := _flat()
	g.food = 999
	_built(g, "house", Vector2i(0, 0))
	g.place("gallows", Vector2i(3, 0))
	g.advance_day()
	_check(g.fear == 10 and g._happiness_bonus() == -5, "교수대 완공: 공포 +10 (한 번), 반경 6칸 주거지 행복 -5")
	g.advance_day()
	_check(g.fear == 10, "공포는 한 번만")


func _test_fatigue() -> void:
	var t := _flat()
	t.food = 999
	var b := _built(t, "tax_office", Vector2i(0, 0))
	_built(t, "barracks_rest", Vector2i(4, 0))
	t.companions = {"tax_officer": {"aptitude": "S", "level": 1, "fatigue": 50}, "hunter": {"aptitude": "B", "level": 1, "fatigue": 50}}
	t.assign("tax_officer", b.uid)
	t.advance_day()
	_check(t.companions.tax_officer.fatigue == 40 and t.companions.hunter.fatigue == 20, "일하면 피로 -10, 숙소에서 쉬면 -30")


func _test_save() -> void:
	var t := _flat()
	_built(t, "house", Vector2i(0, 0))
	t.cleared["3,3"] = true
	t.items["hide"] = 2
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.buildings.size() == 1 and copy.buildings[0].pos == Vector2i(0, 0) and copy.cleared.has("3,3") and copy.items.hide == 2,
		"저장 → 불러오기 (JSON)")


func _test_run_link() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	_check(t != null and t.residents == 14 and run.prologue and run.territory_day() == 0 and run.next_night_day() == 1, "필드 런은 0일 낮(영지)부터 시작 → 1일 밤")
	run.leave_territory()
	_check(not run.prologue and run.current_day() == 1, "0일 출발 → 1일 밤")
	run.depart()
	run.depart()
	_check(run.fatigue.get("blacksmith") == 20 and not run.fatigue.has("lord"), "출정: 동료 피로 +20 (한 밤에 한 번, 영주는 없음)")
	var field := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 1)
	field.loot = {"blood": 100, "gold": 30, "material": 8, "meat": 2, "hide": 1, "residents": 3, "potion_small": 1}
	run.end_field_night(field)
	_check(t.blood == 50 and t.gold == 90 and t.material == 48 and t.food == 36, "피(상한 50까지)·금화·자재·고기→식량 3 (피 %d 금화 %d 자재 %d 식량 %d)" % [t.blood, t.gold, t.material, t.food])
	_check(t.residents == 17 and t.items.get("hide") == 1 and run.inventory.potion_small == 4, "길 잃은 사람 → 주민, 가죽 → 영지 재료, 포션 → 소지품")

	run.night_index = 3
	run.sync_companions_to_territory()
	t.gold += 999
	t.material += 999
	t.residents = 40
	t.buildings.clear()
	_check(t.place("tax_office", Vector2i(12, 7)) and t.place("hunting_lodge", Vector2i(12, 10)), "성 옆 빈 땅에 징세소·사냥막")
	for b in t.buildings:
		b.days_left = 0
	t.assign("tax_officer", t.buildings[0].uid)
	t.assign("hunter", t.buildings[1].uid)
	_check(run.enemy_sight_penalty() == 1, "리라가 사냥막에: 다음 밤 적 시야 -1칸")
	var gold: int = t.gold
	var night := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 4)
	night.loot = {"gold": 100}
	run.end_field_night(night)
	_check(t.gold == gold + 110, "핀치가 징세소에: 밤에 얻은 금화 +10%")
	run.fatigue["tax_officer"] = 50
	run.run_day()
	_check(run.fatigue.tax_officer == 40, "낮에 일하면 피로 -10이 런에 반영")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.buildings.size() == 2 and copy.territory.buildings[0].assigned == "tax_officer" and copy.fatigue.tax_officer == 40, "저장 → 불러오기: 영지·배치·피로")


func _test_upgrade() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	var lodge := _built(t, "hunting_lodge", Vector2i(0, 0))
	t.gold = 100
	t.material = 100
	_check(t.upgrade_block_reason(lodge.uid).begins_with("재료 부족"), "2레벨: 밤 재료(가죽 3) 없으면 못 올림 (%s)" % t.upgrade_block_reason(lodge.uid))
	t.items["hide"] = 3
	var cost: Dictionary = t.upgrade_cost(lodge)
	_check(cost.material == 23 and cost["items"] == {"hide": 3}, "비용: 자재 15 × 1.5 = 23 + 가죽 3")
	_check(t.upgrade(lodge.uid) and t.items.hide == 0 and t.under_construction() == 1, "업그레이드 주문: 재료를 쓰고 일꾼 1명")
	t.residents = 10
	t.food = 100
	var before: int = t.food
	var need: int = t.food_need()
	t.advance_day()
	_check(lodge.level == 2 and t.food == before + 10 - need, "오늘 낮엔 원래 레벨로 일하고 (식량 +10) 레벨이 오름")
	before = t.food
	need = t.food_need()
	t.advance_day()
	_check(t.food == before + 15 - need, "2레벨 사냥막: 산출 +50%% → 식량 +15 (%d)" % (t.food - before + need))
	_check(t.night_bonuses() == ["sight_minus_10"], "밤 보너스: 적 시야 -10%")
	t.items["hide"] = 9
	t.items["ash_fur"] = 1
	t.gold = 999
	t.material = 999
	_check(t.upgrade_block_reason(lodge.uid) == "3레벨은 영지 2단계부터", "3레벨은 영지 2단계부터")
	t.stage = 2
	_check(t.upgrade(lodge.uid), "영지 2단계: 3레벨 (가죽 5 + 잿빛 털 1)")
	t.advance_day()
	_check(t.night_bonuses() == ["sight_minus_10", "first_turn_ap_1"] and t.upgrade_block_reason(lodge.uid) == "최고 레벨", "3레벨: 보너스 둘 다, 더는 못 올림")
	var tax := _built(t, "tax_office", Vector2i(4, 0))
	_check(t.upgrade_block_reason(tax.uid) == "업그레이드 없음", "징세소는 업그레이드 없음 (주요 건물 12개만)")


func _test_gather() -> void:
	var m := TerritoryMapData.new()
	m.rows = PackedStringArray(["FRHM.", ".....", ".....", ".....", "....."])
	var t := TerritoryLogic.new(m, (load("res://data/territory/rules.tres") as TerritoryRules).duplicate())
	t.rng.seed = 3
	t.food = 999
	_check(t.toggle_gather_zone(Vector2i(4, 0)) != "", "빈 땅은 채집 구역이 아님")
	for x in 4:
		t.toggle_gather_zone(Vector2i(x, 0))
	_check(t.gather_zones.size() == 4 and t.gather_workers() == 2, "채집 구역 4곳, 일꾼 2명 (공사 없음)")
	var material: int = t.material
	t.advance_day()
	_check(t.material >= material + 3, "숲 자재 +2, 바위 자재 +1 (앞의 두 곳에 일꾼)")
	t.residents = 20
	t.gold = 999
	t.material = 999
	t.place("house", Vector2i(0, 2))
	_check(t.gather_workers() == 3, "일꾼 4명 - 공사 1 = 채집 3명")
	t.advance_day()
	_check(t.items.get("herb", 0) == 1, "약초밭: 약초 +1")
	t.fear = 70
	t.gather_zones.clear()
	t.gather_zones.append("3,0")
	var blood: int = t.blood
	t.advance_day()
	_check(t.items.get("mushroom") == 1 and t.blood == blood + 2, "버섯 동굴: 버섯 +1, 공포 60↑ 피버섯 피 +2")
	t.toggle_gather_zone(Vector2i(3, 0))
	_check(t.gather_zones.is_empty(), "다시 누르면 채집 구역 해제")


func _test_night_bonuses() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	var t: TerritoryLogic = run.territory
	t.stage = 2
	for id in ["smithy", "blood_vault", "canteen", "hunting_lodge", "barracks_rest", "gallows"]:
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 3, "upgrading": false})
		t.next_uid += 1
	t.residents = 14
	var list: Array[String] = run.night_bonuses()
	_check(list.size() == 12, "1단계 건물 6개 × 3레벨 = 밤 보너스 12개 (%d)" % list.size())
	var encounter: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord_base: UnitData = load("res://data/units/lord.tres")
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord: BattleUnit = logic.get_lord()
	_check(lord.data.attack == lord_base.attack + 1 and lord.data.max_hp == roundi(lord_base.max_hp * 1.1), "대장간 공격력 +1, 식당 최대 HP +10%")
	_check(logic.hp_cost(lord, load("res://data/skills/blood_armor.tres")) == floori(lord.data.max_hp * 4 / 100.0), "혈창고 3레벨: 피의 갑옷 HP 5% → 4%")
	logic.next_side()
	_check(lord.ap == 4, "사냥막 3레벨: 선제 첫 턴 행동력 +1")
	_check(logic.units.all(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER or u.has_status(BattleTypes.Status.WEAKEN)), "교수대 3레벨: 적 전원 약화")
	run.depart()
	_check(run.fatigue.blacksmith == 15, "숙소 2레벨: 출정 피로 15")
	_check(is_equal_approx(run.enemy_sight_scale(), 0.9), "사냥막 2레벨: 적 시야 ×0.9")


func _field_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	run.territory.rng.seed = 5
	run.rng.seed = 5
	return run


func _test_gear_equip() -> void:
	var run := _field_run()
	var blade := run.add_gear("iron_blade")
	var bow := run.add_gear("iron_bow")
	var plate := run.add_gear("iron_plate")
	var leather := run.add_gear("leather_armor")
	_check(run.equip_block_reason("lord", blade) == "" and run.equip_block_reason("hunter", blade) == "무기군이 다름", "철 칼: 영주는 됨, 리라(궁수)는 무기군이 다름")
	_check(run.equip_block_reason("hunter", bow) == "" and run.equip_block_reason("hunter", plate) != "", "리라: 활은 됨, 무거운 갑옷은 안 됨")
	_check(run.equip("lord", blade.uid) and run.equip("lord", plate.uid) and run.equip("blacksmith", leather.uid), "영주 칼·판갑, 볼크 가죽 갑옷")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = load("res://data/units/lord.tres")
	_check(lord.attack == base.attack + 3 and lord.max_hp == base.max_hp + 10 and lord.defense == base.defense + 2, "영주: 공격 +3, HP +10, 방어 +2")
	run.equip("blacksmith", plate.uid)
	_check(run.equipped_gear("lord", "armor").is_empty() and run.equipped_gear("blacksmith", "armor").uid == plate.uid, "다른 사람이 끼면 원래 주인에게서 벗겨짐")
	blade.plus = 3
	blade.element = "silver"
	lord = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	_check(lord.attack == base.attack + 6 and lord.basic_attack.element == BattleTypes.Element.SILVER and lord.self_damage_pct == 2, "+3 은 칼: 공격 +6, 기본 공격 은 속성, 영주는 매 턴 HP 2%")
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord_unit: BattleUnit = logic.get_lord()
	logic.next_side()
	_check(lord_unit.hp == lord_unit.data.max_hp - floori(lord_unit.data.max_hp * 0.02), "전투: 영주 턴 시작마다 은이 손을 태움")


func _test_gear_smithy() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(t.craft_block_reason(blade) == "대장간이 필요", "대장간이 없으면 제작 불가")
	t.gold += 200
	t.material += 100
	t.buildings.append({"uid": t.next_uid, "id": "smithy", "pos": Vector2i(12, 7), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	_check(t.items.get("iron_ore") == 4 and t.craft_recipes().size() == 5, "볼크의 고철 = 철광석 4, 1단계 제작 목록 5종 (철 무기 3·갑옷 2)")
	_check(t.order_craft(blade) and t.items.iron_ore == 2 and t.gold == 260 - 40, "철 칼 주문: 금화 40 + 철광석 2")
	_check(t.craft_block_reason(load("res://data/equipment/iron_plate.tres")).begins_with("오늘 주문은 1개"), "하루 주문 1개 (효율 150% 미만)")
	t.rules = t.rules.duplicate()
	t.rules.critical_per_efficiency = 0.0
	run.run_day()
	_check(run.gear.size() == 1 and run.gear[0].id == "iron_blade" and run.gear[0].grade == BattleTypes.Grade.COMMON, "낮이 지나면 일반 철 칼 완성")
	run.sync_companions_to_territory()
	t.assign("blacksmith", t.smithy().uid)
	_check(t.craft_grade() == BattleTypes.Grade.UNCOMMON, "볼크 배치: 고급 제작")
	t.companions.blacksmith.level = 8
	_check(t.craft_grade() == BattleTypes.Grade.RARE, "볼크 8레벨: 희귀 제작")

	var g: Dictionary = run.gear[0]
	_check(run.enhance_block_reason(g) == "강화석 부족", "강화석이 있어야 강화")
	t.items["temper_stone"] = 10
	t.companions.blacksmith.fatigue = 0
	var eff: float = t.smithy_efficiency()
	_check(eff >= 1.5 and is_equal_approx(run.enhance_chance(g), 1.0), "볼크(영지 S) 배치 효율 %d%% → 강화 확률 95%% + 10%%p" % roundi(eff * 100))
	run.unequip("x", "")
	t.unassign("blacksmith")
	run.enhance(g.uid)
	_check(g.plus == 1 and t.items.temper_stone == 9, "+0 → +1 (강화석 1, 금화 0)")
	g.plus = 4
	var fails: int = 0
	for i in 8:
		var result: String = run.enhance(g.uid)
		if result.begins_with("강화 실패"):
			fails += 1
		if g.plus == 5:
			break
	_check(g.plus == 5, "+4 → +5 (55%%, 실패 보정으로 결국 성공, 실패 %d번)" % fails)
	_check(run.enhance_block_reason(g) == "최대 +5", "최대 +5")
	_check(run.element_block_reason(g, "dark") == "피 30 필요", "어둠 속성: 피 30 필요 (피 %d)" % t.blood)
	t.blood = 50
	_check(run.element_block_reason(g, "dark") == "" and run.add_element(g.uid, "dark") and g.element == "dark", "+3 이상: 어둠 속성 (피 30)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.gear[0].plus == 5 and copy.gear[0].element == "dark", "저장 → 불러오기: 장비")


func _test_ruins() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, (load("res://data/territory/rules.tres") as TerritoryRules).duplicate())
	t.rng.seed = 5
	_check(m.ruins.size() == 6 and not m.ruin("cellar").is_empty(), "본 분지 폐허 5곳 + 성 지하 창고")
	_check(t.ground(Vector2i(4, 9)) == "X" and t.ruin_at(Vector2i(5, 10)).id == "ruin_house_a", "폐허 칸은 X, 2×2 전체가 폐허")
	_check(not TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return d.id == "well"), "우물은 건설 목록에 없음")
	_check(t.place_block_reason("house", Vector2i(4, 9)) == "빈 땅이 아님", "폐허 위에는 새로 못 지음")
	var material: int = t.material
	_check(t.repair("ruin_house_a") and t.material == material - 4 and t.ground(Vector2i(4, 9)) == "B", "주거지 수리: 자재 4, 그 자리에 주거지")
	_check(t.order_search("cellar") and t.under_construction() == 2, "성 지하 창고 뒤지기도 일꾼 1명")
	_check(t.search_block_reason("ruin_house_b") == "일꾼 부족 (2명)" and t.repair_block_reason("ruin_well").begins_with("일꾼 부족"), "일꾼 2명이면 두 가지까지")
	_check(t.search_block_reason("ruin_house_a") == "더 나올 게 없음", "고친 폐허는 못 뒤짐")
	var gold: int = t.gold
	var report: Array[String] = t.advance_day()
	_check(t.count_built("house") == 1 and t.housing() == 30, "수리는 그날 낮에 끝남")
	_check(t.items.get("blood_pouch", 0) == 1 and t.gold >= gold + 30 and report.any(func(l: String) -> bool: return l.begins_with("잔해 뒤지기(성 지하 창고)")), "창고 1번째: 피 주머니 + 금화 30")
	_check(t.search_orders.is_empty() and t.searches_left("cellar") == 1, "창고는 한 번 더 뒤질 수 있음")
	t.order_search("cellar")
	t.order_search("ruin_lodge")
	var food: int = t.food
	t.advance_day()
	_check(t.items.get("old_map_piece", 0) == 1 and t.search_block_reason("cellar") == "더 나올 게 없음", "창고 2번째: 옛 왕국 지도 조각, 끝")
	_check(t.items.get("hide", 0) == 2 and t.food > food - t.food_need() , "오두막 뒤지기: 가죽 2 + 고기 2 (식량으로)")
	# 대장간 폐허: 3×3, 큰 건물인데도 1일
	t.gold = 999
	t.material = 999
	t.repair("ruin_smithy")
	t.repair("ruin_well")
	t.advance_day()
	_check(t.count_built("smithy") == 1 and t.count_built("well") == 1, "대장간·우물 수리도 하루")
	var smithy: Dictionary = t.smithy()
	material = t.material
	t.demolish(smithy.uid)
	_check(t.material == material + 10, "고친 폐허 철거는 수리비의 50%")
	# 우물: 행복 +5, 반경 6칸 식당 +10%
	_check(t._happiness_bonus() >= 5, "우물: 행복 목표 +5")
	_check(t.place("canteen", Vector2i(11, 15)), "식당 주문 (우물 옆)")
	t.advance_day()
	var canteen: Dictionary = t.buildings[-1]
	_check(is_equal_approx(t.efficiency(canteen), 1.1), "우물 근처 식당 효율 110%")
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.repaired_ruins.has("ruin_well") and t2.ruin_searches.get("cellar") == 2 and t2.ground(Vector2i(4, 9)) == "B", "저장: 고친 폐허·뒤진 횟수")
	# 런: 소모품은 소지품으로
	var run := _field_run()
	run.territory = TerritoryLogic.new(m, t.rules)
	run.territory.order_search("ruin_house_b")
	run.run_day()
	_check(run.inventory.get("potion_small", 0) >= 1 and not run.territory.items.has("potion_small"), "뒤져서 나온 회복약은 소지품으로")


func _test_todos() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, (load("res://data/territory/rules.tres") as TerritoryRules).duplicate())
	t.day = 0
	for d in 5:
		t.day = d
		_check(t.todos_today().size() == 3, "%d일 할 일 3개" % d)
	t.day = 5
	_check(t.todos_today().is_empty(), "5일부터는 할 일 없음 (의뢰 게시판)")
	t.day = 0
	_check(t.check_todos().is_empty(), "아무것도 안 하면 완료 없음")
	var material: int = t.material
	t.repair("ruin_house_a")
	var done: Array[String] = t.check_todos()
	_check(done.size() == 1 and t.material == material - 4 + 5, "주거지 수리 → 완료, 자재 +5")
	_check(t.check_todos().is_empty(), "한 번만 보상")
	var gold: int = t.gold
	t.set_directive("strict")
	t.check_todos()
	_check(t.directive == "strict" and t.gold == gold + 10, "지침 고르기 → 금화 +10")
	t.place("blood_vault", Vector2i(13, 7))
	var blood: int = t.blood
	t.check_todos()
	_check(t.blood == blood + 10 and t.todos_done.size() == 3, "혈창고 주문만 해도 완료, 피 +10")
	# 3일: 교수대 고르기 (짓지 않는다 → 행복 +3)
	t.day = 3
	var happy: int = t.happiness
	_check(t.choose_todo("d3_gallows") != "" and t.happiness == happy + 3, "「교수대를 짓지 않는다」 → 행복 +3")
	_check(t.choose_todo("d3_well") == "", "선택 버튼이 없는 할 일은 고를 수 없음")
	# 1일: 볼크 충성 (런 동료)
	var run := _field_run()
	run.prologue = false
	run.sync_companions_to_territory()
	run.territory.day = 1
	run.territory.choose_todo("d1_volk")
	run.run_day()
	_check(run.loyalty.get("blacksmith", 0) == 53, "볼크 쉬게 하기 → 충성 50 → 53 (런에 남음)")
	# 4일: 개간 3칸
	t.day = 4
	t.gold = 999
	var cleared: int = 0
	for y in 20:
		for x in 20:
			if cleared < 3 and t.ground(Vector2i(x, y)) == "F":
				t.clear(Vector2i(x, y))
				cleared += 1
	t.check_todos()
	_check(t.todos_done.has("d4_clear"), "4일 오늘 개간 3칸 → 완료")
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.directive == "strict" and t2.todos_done.has("d0_house"), "저장: 지침·끝낸 할 일")


func _test_day_flow() -> void:
	var run := _field_run()
	run.fatigue["blacksmith"] = 45
	run.rest_night()
	_check(run.night_done and run.fatigue["blacksmith"] == 0 and run.picks_left == 0, "쉬기: 밤 끝, 피로 0, 귀환 보상 없음")
	_check(run.dawn_pending and run.last_night.rested, "쉬기 뒤 새벽 보고 대기")
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded := RunState.from_dict(run.plan, d)
	_check(loaded.dawn_pending and loaded.night_done and loaded.last_night.get("rested", false), "저장: 새벽 보고·쉬기 상태")
	var day: int = run.current_day()
	run.leave_territory()
	_check(run.current_day() == day + 1 and not run.night_done, "쉬어도 하루가 지나 다음 밤으로")
	var field := FieldLogic.new(load(run.plan.field_map), load("res://data/field/rules.tres"), run.current_day())
	field.loot = {"gold": 10}
	run.end_field_night(field)
	_check(run.last_night.gained.get("gold", 0) == 10 and not run.last_night.rested and run.dawn_pending, "귀환: 어젯밤 얻은 것 기록")
