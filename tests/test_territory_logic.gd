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
	_check(t.residents == 14 and t.housing() == 20 and t.workers() == 1, "시작: 주민 14, 수용 20(성), 일꾼 1")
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
	_check(t.place_block_reason("hunting_lodge", Vector2i(3, 0)) == "일꾼 부족 (1명)", "일꾼 1명: 하루에 하나만 지음")
	_check(t.place_block_reason("house", Vector2i(1, 1)) == "빈 땅이 아님", "다른 건물과 겹치면 안 됨")
	var report: Array[String] = t.advance_day()
	_check(report.has("완공: 주거지") and t.housing() == 30, "다음 낮에 완공, 수용 +10")
	t.gold = 999
	t.material = 999
	t.place("smithy", Vector2i(0, 4))
	t.advance_day()
	_check(t.by_uid(2).days_left == 1, "대장간은 2일 걸림")
	t.demolish(2)
	_check(t.by_uid(2).is_empty(), "철거")
	t.residents = 30
	_check(t.workers() == 3, "주민 30 → 일꾼 3")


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
