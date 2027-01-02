extends "res://tests/support/town_test.gd"
## 열림 사슬 · 연구 · 단계 · 집 · 장인


func _tests() -> void:
	var whole: TerritoryRules = load("res://data/territory/rules.tres")  # 2막 칸까지 나무 전체를 봄 (1막에서 숨기는 것은 test_day_flow)
	whole.act1_hidden_research = PackedStringArray()
	whole.act1_last_stage = 3
	_run("C-148: 재료를 따라 건물이 열림 (열림 사슬 · 옛 저장 · 서장 안전장치)", _test_unlock_chain)
	_run("연구를 승급마다: 칸 수 · 잠긴 까닭 · 효율 · 묘지 · 훈제 고기 구이", _test_ranks)
	_run("C-154: 지하 연구실 (시작 조건 · 재료 · 시간 · 밤 한꺼번에 · 열림 · 모이는 칸 · 벽 · 효과 · 저장 · 옛 저장)", _test_research)
	_run("C-191: 낚시터 7×7 · 일 배정 걷기 · 모든 건물 3레벨 · 창고 연구", _test_levels_all)
	_run("C-188: 집 4종 × 3단계 (연구로 순서대로 · 기분 · 유지비 · 자는 사람 · 옛 저장 · 연구실 2일)", _test_home_tiers)
	_run("업그레이드·생산 증가", _test_upgrade)
	_run("1막 비용을 다 낼 수 있음", _test_costs_payable)
	_run("C-054: 영지민 성장 · 장인 · 명품 · 설계도", _test_artisans)
	_run("동료 배치·효율", _test_efficiency)
	_run("관리인 특성 「철인」", _test_ironman)
	_run("C-052: 감독 칸 · 특수 효과", _test_supervise)
	_run("C-065: 칸 「+」 목록 · 능률순 · 옮기기 · 감독 목록", _test_pick_list)


## C-148 열림 사슬 (buildings.md 1장): 새 게임 4종 → 처음 얻은 것마다 2~4종 · 한 번 열리면 안 잠김 · 「다음 고리」 · 강철 업그레이드 · 저장 · 옛 저장 · 서장 안전장치
func _test_unlock_chain() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	var u: BuildUnlocks = t.unlocks
	var start: Array = u.opened.keys()
	start.sort()
	_check(start == ["canteen", "hovel", "lumber_yard", "quarry"], "새 게임: 움막 · 벌목장 · 채석장 · 식당만 (농장은 연구 「농사」 뒤, %s)" % [start])
	_check(t.build_lock("carpenter") == "" and t.build_lock("house") == "지하 연구실: 「주거 확장 I」 연구 뒤에 열립니다" and t.build_lock("well") == "돌을 처음 얻으면 열립니다",
		"건축소는 늘 열림 · 잠긴 칸은 조건 한 줄 (%s · %s)" % [t.build_lock("house"), t.build_lock("well")])
	_check(u.is_next(TerritoryLogic.building_data("flowerbed"), t) and not u.is_next(TerritoryLogic.building_data("house"), t) and not u.is_next(TerritoryLogic.building_data("brick_kiln")) and not u.is_next(TerritoryLogic.building_data("mana_grinder")),
		"회색 칸은 다음 고리만: 화단은 보이고 오두막 (연구, C-188) · 벽돌 가마 · 마석 연마소는 아직 안 보임")
	_check(u.is_next(TerritoryLogic.building_data("plaza")) and t.build_lock("plaza") == "승급 의식 뒤에 열립니다", "승급 것은 늘 회색으로 보임")
	_check(run.sync_unlocks().is_empty(), "시작 짐 (나무 35 · 돌 20)은 처음 얻은 것이 아님")
	# 서장 안전장치: 지금 단계가 지으라는 건물은 엶 (1장 p_hut … 움막은 이미 열림)
	run.opening.done.assign(["p_road", "p_carpenter", "p_hut", "p_lumber", "p_canteen", "p_depart", "p_wolves", "p_alpha", "p_rescue", "p_rest", "p_fang", "p_return1", "p_spoils"])
	var forced: Array[String] = run.sync_unlocks()
	_check(forced.has("storehouse") and u.is_open("storehouse"), "서장 안전장치: 창고 단계가 되면 나무 전에도 창고가 열림 (%s)" % [forced])
	_check(not u.is_open("house"), "안전장치는 그 단계 건물만 (오두막은 그대로 잠김)")
	run.opening.skip()
	u.announce.clear()
	# 처음 얻은 것
	t.logistics.produce("wood", 1)
	var fresh: Array[String] = run.sync_unlocks()
	fresh.sort()
	_check(fresh == ["flowerbed"] and u.fresh.has("flowerbed"), "첫 나무 → 화단 (창고는 이미) · 「새로」 점 (%s)" % [fresh])
	_check(u.announce.size() == 1 and String(u.announce[0].sebas).contains("나무가 들어왔습니다"), "알림 한 묶음 + 세바스 한 줄")
	t.logistics.remove("wood", t.logistics.stock("wood"))
	run.sync_unlocks()
	_check(u.is_open("flowerbed"), "자원을 다 써도 다시 잠기지 않음")
	t.gain("stone", 1)
	_check(run.sync_unlocks().size() == 2, "첫 돌 (어디서든 같은 기록) → 우물 · 조각상")
	u.note("first_cook")
	_check(run.sync_unlocks().is_empty() and not u.is_open("forager_hut"), "식당 첫 요리로는 안 열림 (C-177)")
	_check(not u.is_next(TerritoryLogic.building_data("fishing_hut"), t) and t.build_lock("fishing_hut").begins_with("지하 연구실: 「낚시」"), "낚시터 · 사냥막 · 채집꾼 오두막: 지하 연구 「먹거리 · 사냥」 뒤 (지하실 전엔 회색 칸도 없음, C-180: %s)" % t.build_lock("fishing_hut"))
	while t.book.population() < 8:
		t.book.add(t.book.make("native"))
	_check(run.sync_unlocks().is_empty(), "영지민 8명으로는 안 열림 (C-180)")
	for id: String in ["forage", "fishing", "trapping"]:
		t.research.done[id] = true
	var food: Array[String] = run.sync_unlocks()
	food.sort()
	_check(food == ["fishing_hut", "forager_hut", "hunting_lodge"] and u.fresh.has("fishing_hut"), "연구 채집 · 낚시 · 덫 사냥 → 채집꾼 오두막 · 낚시터 · 사냥막 「새로」 (%s)" % [food])
	_check(u.announce.any(func(a: Dictionary) -> bool: return String(a.key) == "research:forage" and String(a.sebas).contains("인간은 많이 먹으니까요")), "세바스 한 줄은 채집 연구 때")
	for id: String in ["forage", "fishing", "trapping"]:
		t.research.done.erase(id)
	u.announce.clear()
	_check(not u.is_open("hunters_guild"), "사냥 건물은 첫 귀환 전엔 잠김")
	u.note("night_return")
	_check(run.sync_unlocks().size() == 1 and u.is_open("hunters_guild") and not u.is_open("farm") and not u.is_open("sawmill"), "첫 밤 귀환 → 길드만. 농장 · 제재소는 연구로")
	_check(t.build_lock("farm") == "지하 연구실: 「농사」 연구 뒤에 열립니다" and t.build_lock("smithy") == "지하 연구실: 「대장간 불 피우기」 연구 뒤에 열립니다", "농장 · 대장간이 잠긴 까닭 = 그 연구")
	t.research.done["farming"] = true
	_check(run.sync_unlocks() == (["farm"] as Array[String]) and ResearchLogic.finish_line("farming") == "연구 끝: 농사 — 새 건물: 농장", "「농사」 끝 → 농장이 열림")
	t.research.done.erase("farming")
	t.buildings.append({"uid": 9001, "id": "storehouse", "pos": Vector2i(-100, -100), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	# ② · ③ 재료 고리는 없어짐 (C-154): 창고 완공 · 첫 판자 · 마석 원석 · 철광석 10 · 강철 · 동료 2 · 송곳니로는 안 열림 → 지하 연구
	t.logistics.produce("plank", 1)
	t.items["mana_ore"] = 1
	t.logistics.produce("ore", 10)
	t.logistics.produce("steel", 1)
	run.hunter_list.append({"id": "x1"})
	run.hunter_list.append({"id": "x2"})
	run.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	run.sync_unlocks()
	var lab_ids: Array[String] = ["smithy", "sawmill", "brick_kiln", "tax_office", "streetlamp", "mine", "smelter", "mana_grinder", "training_yard", "stable"]
	_check(not lab_ids.any(func(id: String) -> bool: return u.is_open(id)), "재료 · 사건으로는 ② · ③ 건물이 안 열림 (연구로, C-154)")
	_check(["hovel", "lumber_yard", "quarry", "canteen", "storehouse", "farm", "hunters_guild"].all(func(id: String) -> bool: return u.is_open(id)) and not u.is_open("smithy"), "송곳니를 잡아도 대장간은 연구 「대장간 불 피우기」로")
	_check(t.build_lock("brick_kiln") == "지하 연구실: 「벽돌 굽기」 연구 뒤에 열립니다", "잠긴 까닭 = 그 연구 (%s)" % t.build_lock("brick_kiln"))
	_check(not u.is_next(TerritoryLogic.building_data("brick_kiln"), t), "지하실이 열리기 전엔 회색 칸도 안 보임")
	t.research.open_cellar(t)
	_check(not u.is_next(TerritoryLogic.building_data("brick_kiln"), t), "앞 연구 (목공)가 안 끝난 가마는 아직 안 보임")
	t.research.done["woodwork"] = true
	_check(u.is_next(TerritoryLogic.building_data("brick_kiln"), t) and run.sync_unlocks() == (["sawmill"] as Array[String]), "「목공」 끝 → 제재소가 열리고 벽돌 가마가 회색 칸으로 (C-326)")
	t.research.done["kiln"] = true
	_check(run.sync_unlocks() == (["brick_kiln"] as Array[String]), "연구 「벽돌 굽기」 끝 → 벽돌 가마")
	_check(u.announce.any(func(a: Dictionary) -> bool: return String(a.key) == "research:kiln"), "알림은 연구 키로 (화면은 「연구 끝」 줄이 대신)")
	# 강철 업그레이드 (C-154: 연구 「강철 녹이기」 뒤)
	t.buildings.append({"uid": 9005, "id": "storehouse", "pos": Vector2i(-100, -100), "days_left": 0, "level": 2, "assigned": "", "ruin": ""})
	var store: Dictionary = t.buildings[-1]
	_check(BuildingLevels.upgrade_cost(t, store).get("steel", 0) == 2, "창고 3레벨 강철 2")
	_rich(t)
	t.stage = 2
	var forge: Dictionary = _put_building(t, "smithy", Vector2i(-120, -120))
	_check(BuildingLevels.upgrade_block_reason(t, int(forge.uid)) == "지하 연구실: 「강철 녹이기」 연구 뒤에 열립니다", "강철 녹이기 전엔 강철 업그레이드 (대장간 2레벨)를 못 함 (%s)" % BuildingLevels.upgrade_block_reason(t, int(forge.uid)))
	t.research.done["smelting"] = true
	_check(not BuildingLevels.upgrade_block_reason(t, int(forge.uid)).contains("강철 녹이기"), "강철 녹이기 뒤엔 다음 조건으로 (%s)" % BuildingLevels.upgrade_block_reason(t, int(forge.uid)))
	t.buildings.erase(forge)
	t.research.done["store_big"] = true  # 대형 창고 연구 (C-191)
	_check(BuildingLevels.upgrade_block_reason(t, int(store.uid)).begins_with("영지민 30명"), "대형 창고 연구 뒤엔 다음 조건 「영지민 30」 (C-184 · C-191) (%s)" % BuildingLevels.upgrade_block_reason(t, int(store.uid)))
	var lifted: Array[String] = run.sync_unlocks()
	_check(lifted.has("smelter") and not lifted.has("big_house") and lifted.has("plaza") and lifted.has("lord_statue"), "제련 → 제련소 · 승급 (2단계) → 광장 · 영주의 동상 (대저택은 연구로, %s)" % [lifted])
	t.stage = 1
	t.buildings.append({"uid": 9002, "id": "herb_hut", "pos": Vector2i(-120, -120), "days_left": 0, "level": 2, "assigned": "", "ruin": ""})
	_check(not run.sync_unlocks().has("bathhouse") and t.build_lock("bathhouse").contains("목욕물 데우기"), "치료소 2레벨 (병원)로는 목욕탕이 안 열림")
	t.research.done["hot_water"] = true
	_check(run.sync_unlocks().has("bathhouse") and u.announce.any(func(a: Dictionary) -> bool: return String(a.key) == "research:hot_water" and String(a.sebas) != ""), "연구 「목욕물 데우기」 끝 → 목욕탕 + 알림")
	t.research.done.erase("hot_water")  # 열린 채 연구 기록이 없는 옛 저장
	var old_bath := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(old_bath.unlocks.is_open("bathhouse") and old_bath.research.done.has("hot_water"), "옛 저장: 목욕탕이 열려 있으면 「목욕물 데우기」는 끝난 것으로")
	_check(not u.stage_line, "승급 진행 줄은 대장간 전엔 없음")
	t.buildings.append({"uid": 9003, "id": "smithy", "pos": Vector2i(-140, -140), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	run.sync_unlocks()
	_check(u.stage_line, "대장간 첫 완공 → 승급 진행 줄")
	# 저장
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(back.unlocks.opened.size() == u.opened.size() and back.unlocks.got.has("plank") and int(back.unlocks.peak.get("ore", 0)) >= 10 and back.unlocks.stage_line, "저장: 열린 건물 · 처음 얻은 것 · 최대치")
	_check(BuildUnlocks.josa("돌", "을", "를") == "돌을" and BuildUnlocks.josa("나무", "을", "를") == "나무를", "조사: 돌을 · 나무를")


## 연구를 승급마다 열기: 25 · 13 · 10 · 6칸, 1승급 칸은 승급 + 벽, 2 · 3승급 칸은 보이기만, 풍작 · 가공은 만드는 양 +%
func _test_ranks() -> void:
	var shared: TerritoryRules = load("res://data/territory/rules.tres")
	var was: Array = [shared.act1_hidden_research, shared.act1_last_stage]
	shared.act1_hidden_research = TerritoryRules.new().act1_hidden_research  # 1막 그대로 (이 파일은 다 열고 돌림)
	shared.act1_last_stage = TerritoryRules.new().act1_last_stage
	var t := _flat()
	var r: ResearchLogic = t.research
	r.open_cellar(t)
	_rich(t)
	var cells: Dictionary = {}
	var hours: Dictionary = {}
	var spots: Dictionary = {}
	for id: String in ResearchLogic.order().filter(r.shown):
		var d: ResearchData = ResearchLogic.data(id)
		cells[d.need_stage] = int(cells.get(d.need_stage, 0)) + 1
		hours[d.need_stage] = int(hours.get(d.need_stage, 0)) + d.hours
		spots["%s:%d:%d" % [d.lane, d.lane_row, d.step]] = true
	_check(cells == {1: 25, 2: 13, 3: 10, 4: 6} and hours[1] == 163 and hours[2] == 126 and spots.size() == 54, "승급 전 25칸 163시간 · 1승급 13칸 126시간 · 2승급 10칸 · 3승급 6칸 · 겹치는 자리 없음 (%s · %s)" % [cells, hours])
	for id: String in ["forage", "store_mid", "fishing"]:
		r.done[id] = true
	var ones: Array[String] = ["fishing", "trapping", "store_big"]
	r.done.erase("fishing")
	t.stage = 1
	_check(ones.all(func(id: String) -> bool: return not r.available(id) and r.lock_text(id) == "1승급 뒤"), "승급 전: 낚시 · 덫 사냥 · 대형 창고는 「1승급 뒤」")
	_check(BuildingLevels.clear_cellar_wall(t) and r.level == 2 and not r.available("fishing"), "승급 전에도 벽을 치울 수 있음 · 벽만으로는 연구 못 함")
	t.stage = 2
	_check(r.available("fishing") and r.available("store_big") and r.lock_text("trapping") == "앞 연구", "승급 + 벽 → 연구 가능")
	t.stage = 3
	for id: String in ResearchLogic.order():
		if ResearchLogic.data(id).need_stage >= 3:
			for p: String in ResearchLogic.data(id).parents:
				r.done[p] = true
	_check(not ResearchLogic.order().any(func(id: String) -> bool: return ResearchLogic.data(id).need_stage >= 3 and (r.available(id) or r.start(t, id))), "2 · 3승급 칸은 눌러도 연구 못 함")
	t.stage = 1
	r.done.clear()
	# 효율: 하루 예상 · 실제로 만든 수
	var farm := _built(t, "farm", Vector2i(0, 0))
	t.book.seat(t.book.people[0], int(farm.uid))
	var before: float = float(t.daily_yield(farm).grain)
	r.done["harvest_1"] = true
	_check(before > 0.0 and is_equal_approx(float(t.daily_yield(farm).grain), before * 1.1), "풍작 1단계 → 농장 +10%")
	r.done["harvest_2"] = true
	_check(is_equal_approx(float(t.daily_yield(farm).grain), before * 1.25), "풍작 2단계 → 합쳐서 +25%")
	t.logistics.remove("grain", t.logistics.stock("grain"))
	var made: int = 0
	for i in 400:
		t.logistics.produce_one(farm, "day")
		made += t.logistics.stock("grain")
		t.logistics.remove("grain", t.logistics.stock("grain"))
	_check(made > 460 and made < 540, "400번 거두면 500개쯤 (%d)" % made)
	r.done["refine_1"] = true
	_check(is_equal_approx(t.study_bonus("sawmill"), 0.1) and is_equal_approx(t.study_bonus("brick_kiln"), 0.1) and t.study_bonus("smelter") == 0.0, "가공 1단계 → 제재소 · 벽돌 가마 +10%")
	# 묘지 · 훈제막
	t.unlocks.start_new()
	_check(t.build_lock("graveyard").contains("묘지 마련") and t.build_lock("smokehouse").contains("고기 훈제"), "묘지 · 훈제막은 연구 뒤")
	r.done["repose"] = true
	r.done["smoking"] = true
	t.unlocks.check(t)
	_check(t.build_lock("graveyard") == "" and t.build_lock("smokehouse") == "", "안식 → 묘지 · 훈제 → 훈제막")
	var mood: Callable = func() -> int:
		return t.book.place_reasons(t.book.people[0]).filter(func(e: Dictionary) -> bool: return String(e.text) == "묘지").reduce(func(n: int, e: Dictionary) -> int: return n + int(e.value), 0)
	_check(mood.call() == 0, "묘지가 없으면 기분도 없음")
	_built(t, "graveyard", Vector2i(10, 0))
	_check(mood.call() == 3 and TerritoryLogic.building_data("graveyard").max_count == 1, "묘지 → 영지 전체 기분 +3 · 1채만")
	var hall := _built(t, "canteen", Vector2i(20, 0))
	for res: String in Kitchen.INGREDIENTS:
		t.logistics.remove(res, t.logistics.stock(res))
	t.logistics.add("smoked", 3)
	_check(String(t.kitchen.choose_recipe(hall).get("id", "")) == "smoked_roast" and t.kitchen.makeable() == 3, "훈제 고기만 있으면 식당이 훈제 고기 구이 (3인분)")
	shared.act1_hidden_research = was[0]
	shared.act1_last_stage = was[1]


## C-154 지하 연구실 (territory.md 지하실 지도 · research.csv): 세바스 혼자 · 한 번에 하나 · 앞 칸 하나 · 재료는 시작 때 · 영지 시계 그대로
func _test_research() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	var t: TerritoryLogic = run.territory
	var r: ResearchLogic = t.research
	var hours: int = 0
	for id: String in ResearchLogic.order():
		hours += ResearchLogic.data(id).hours
	_check(ResearchLogic.all().size() == 56 and ResearchLogic.order()[0] == "woodwork" and ResearchLogic.data(ResearchLogic.order()[-1]).row == 7 and hours == 502, "연구 56칸 (나무에서 뺀 강철 무기 만들기 · 귀족의 품격까지) · %d시간" % hours)
	var lv1_ok: bool = ResearchLogic.order().all(func(id: String) -> bool: var d: ResearchData = ResearchLogic.data(id); return d.need_stage != 1 or id == "farming" or (d.hours >= 4 and d.hours <= 10))
	var no_shorter: bool = ResearchLogic.order().all(func(id: String) -> bool: return ResearchLogic.data(id).need_stage >= 3 or id in ["repose", "hot_water"] or ResearchLogic.data(id).parents.is_empty() or Array(ResearchLogic.data(id).parents).any(func(p: String) -> bool: return ResearchLogic.data(p).hours <= ResearchLogic.data(id).hours))
	_check(ResearchLogic.data("farming").hours == 2 and lv1_ok and no_shorter, "연구 시간 (C-320): 농사 2시간 · 승급 전 칸 4 ~ 10시간 · 앞 칸보다 짧은 칸은 묘지 마련 · 더운물뿐")
	var first_ok: bool = ResearchLogic.order().all(func(id: String) -> bool: var d: ResearchData = ResearchLogic.data(id); return d.hours > 6 or not (d.cost.has("faded_scripture") or d.cost.has("ore_husk") or d.cost.has("realm_mark")))
	_check(first_ok and ["mine_shaft", "care", "trade"].all(func(id: String) -> bool: return int(ResearchLogic.data(id).cost.get("realm_mark", 0)) == 1), "1단계 연구는 서 · 동 재료만 · 광산 파기 · 아픈 사람 돌보기 · 장사는 경계의 표식 1")
	_swap(t, r)
	_check(ResearchLogic.data("forage").lane == "food" and ResearchLogic.data("farming").parents.is_empty() and Array(ResearchLogic.data("farming").opens_building) == ["farm"] and ResearchLogic.data("forage").parents.has("farming") and ResearchLogic.data("trapping").opens_building[0] == "hunting_lodge" and ResearchLogic.data("horses").parents.has("trapping"),
		"먹거리 갈래: 농사 (농장) → 채집 → 낚시 → 덫 사냥 (사냥막) → 말 다루기 (C-180)")
	_check(not TerritoryLogic.buildable_list(9).any(func(d: BuildingData) -> bool: return d.id == "mana_plant") and TerritoryLogic.building_data("mana_plant") != null, "마력 발전소: 짓기 목록에 없음 (데이터는 남음, 지은 건물은 그대로)")
	_check(ResearchLogic.opens_text("temper") == "장비 강화 +1 ~ +3" and ResearchLogic.finish_line("temper") == "연구 끝: 장비 강화 — 대장간: 장비 강화 +1 ~ +3" and Array(ResearchLogic.data("steel_forge").parents) == ["smelting"] and Array(ResearchLogic.data("rune_etch").parents) == ["temper"],
		"대장간 연구 셋: 여는 것 · 끝 알림 · 앞 칸 (C-280)")
	var old_r := ResearchLogic.new()
	old_r.load_dict({"open": true, "level": 2, "done": ["mana_cut", "alchemy", "mana"], "current": "mana", "left_min": 100.0})
	_check(old_r.current == "mana" and old_r.done.has("mana") and not ResearchLogic.order().any(func(id: String) -> bool: return old_r.available(id) and ResearchLogic.data(id).parents.has("mana_cut") and ResearchLogic.data(id).parents.has("alchemy")), "옛 저장: 끝낸 것 · 하던 것이 그대로")
	_check(not r.open and not r.available("woodwork"), "지하실이 열리기 전엔 연구 없음")
	r.open_cellar(t)
	_check(r.available("woodwork") and not r.available("kiln"), "처음 칸만 「연구 가능」")
	t.wood = 0
	t.logistics.remove("wood", t.logistics.stock("wood"))
	_check(not r.can_start(t, "woodwork") and not r.start(t, "woodwork"), "재료 (나무 10)가 모자라면 회색 · 안 눌림")
	t.gain("wood", 15)
	_check(r.can_start(t, "woodwork") and r.start(t, "woodwork") and t.amount_of("wood") == 5 and r.current == "woodwork", "「연구하기」 → 재료를 한꺼번에 냄 (나무 15 → 5)")
	r.done["kiln"] = false
	r.done.erase("kiln")
	_check(not r.can_start(t, "woodwork"), "한 번에 하나 (지금 연구 중)")
	var m0: int = t.minute
	t.work_until(m0 + 239)
	_check(r.current == "woodwork" and r.progress() > 0.99, "4시간에서 1분 모자라면 아직 (%.3f)" % r.progress())
	t.take_events()
	t.work_until(m0 + 240)
	_check(r.done.has("woodwork") and r.current == "" and t.take_events().has("연구 끝: 목공 — 새 건물: 제재소"), "4시간 → 연구 끝 · 사건 기록")
	_check(r.effect("yield_sawmill") == 0 and ResearchLogic.opens_text("woodwork") == "제재소" and r.announce == (["woodwork"] as Array[String]), "목공은 제재소를 엶 · 화면 알림 하나")
	_check(r.available("kiln") and r.available("trade") and r.available("millstone") and not r.available("care"), "목공 끝 → 벽돌 굽기 · 장사 · 밀가루 빻기 「연구 가능」 (아픈 사람 돌보기는 아직)")
	r.done["kiln"] = true
	_check(r.available("care") and not r.available("tavern"), "모이는 칸: 앞 칸 하나만 끝나도 (벽돌 굽기 ✓ → 아픈 사람 돌보기 ○ · 선술집 열기는 장사 · 밀가루 빻기 중 하나가 있어야)")
	r.done["mine_shaft"] = true
	r.done["bellows"] = true
	_check(ResearchLogic.data("bellows").parents.is_empty() and r.available("temper"), "「대장간 불 피우기」는 처음 칸 · 끝나면 「장비 강화」")
	_check(not r.available("smelting") and ResearchLogic.data("smelting").lab_level == 2, "1승급 칸 (강철 녹이기)은 무너진 벽을 치워야")
	_rich(t)
	var opens: Dictionary = {}
	for line: Array in BuildingLevels.stage_opens(t):
		opens[line[0]] = line[1]
	_check(["광장", "영주의 동상"].all(func(n: String) -> bool: return String(opens["새 건물"]).contains(n)) and not String(opens["새 건물"]).contains("교리당"), "2단계에 열리는 것: 건물 (%s)" % opens["새 건물"])
	_check(not opens.has("지하 연구") and opens["영주 식사"] == "하루 피 3 → 5", "2단계에 열리는 것: 식사 (%s) · 벽 줄은 없음" % opens["영주 식사"])
	t.stage = 2
	_check(BuildingLevels.stage_opens(t).is_empty(), "2단계부터는 목록 없음 (3단계 몫은 안 정함)")
	var old_wall := ResearchLogic.new()
	old_wall.load_dict({"open": true, "level": 2, "done": ["mine_shaft"]})
	t.stage = 1
	_check(old_wall.level == 2 and old_wall.lock_text("smelting") == "1승급 뒤", "옛 저장: 이미 치운 벽은 그대로 · 강철 녹이기는 승급 뒤")
	t.stage = 2
	_check(r.level == 1 and not r.available("smelting") and r.lock_text("smelting") == "무너진 벽", "승급해도 벽은 그대로 · 「무너진 벽」")
	var stone: int = t.amount_of("stone")
	t.logistics.remove("stone", stone)
	_check(not BuildingLevels.clear_cellar_wall(t) and r.level == 1, "돌이 모자라면 못 치움")
	t.gain("stone", 45)
	var logs: int = t.amount_of("wood")
	_check(BuildingLevels.clear_cellar_wall(t) and r.level == 2 and r.available("smelting") and t.amount_of("stone") == 0 and t.amount_of("wood") == logs - 30 and not BuildingLevels.clear_cellar_wall(t), "나무 30 · 돌 45 → 벽이 치워짐 (한 번) · 강철 녹이기 「연구 가능」")
	t.gain("stone", stone)
	# 밤 (사냥 · 잠) 동안은 영지 시계대로 한꺼번에 · 두 번 세지 않음
	t.items["beast_sinew"] = 0
	t.gain("beast_sinew", 4)
	t.work_until(1100)
	_check(r.start(t, "millstone"), "저녁에 「밀가루 빻기」 (5시간) 시작")
	r.left_min = 720.0  # 밤을 넘기게
	t.advance_day()
	t.start_day()
	_check(r.current == "millstone" and absf(r.left_min - (720.0 - (1440 - 1100))) < 0.5, "밤새 06:00까지 340분만 (남은 %.0f분)" % r.left_min)
	t.night_work()
	t.start_day()
	_check(absf(r.left_min - 380.0) < 0.5, "night_work · start_day를 또 불러도 두 번 안 셈")
	# 효과
	var clinic: Dictionary = {"uid": 9301, "id": "herb_hut", "pos": Vector2i(-160, -160), "days_left": 0, "level": 1, "assigned": "", "ruin": ""}
	t.buildings.append(clinic)
	_check(BuildingLevels.upgrade_block_reason(t, 9301) == "지하 연구실: 「치유의 기도」 연구 뒤에 열립니다", "치료소 2레벨은 「치유의 기도」 뒤 (%s)" % BuildingLevels.upgrade_block_reason(t, 9301))
	# 지하실 시설 (C-201)
	var cap0: int = t.blood_cap()
	_check(t.stage == 2 and r.stage == 2 and r.facility_level("jar") == 0 and r.available("blood_jar") and not r.available("blood_altar") and not r.available("ash_furnace"), "피 항아리는 처음 칸 · 제단 · 소각로는 그 뒤")
	r.done["blood_jar"] = true
	_check(t.blood_cap() == cap0 + 50 and r.available("blood_altar") and r.available("blood_jar_2") and r.available("ash_furnace"), "피 항아리 → 피 상한 +50 · 다음 칸이 열림")
	r.done["blood_jar_2"] = true
	_check(t.blood_cap() == cap0 + 100 and r.facility_level("jar") == 2 and not r.available("blood_jar_3"), "큰 피 항아리 +100 · 저수조는 3승급 뒤")
	t.stage = 3
	_check(not r.available("blood_jar_3") and r.lock_text("blood_jar_3") == "3승급 뒤", "영지 3단계에도 피의 저수조는 「3승급 뒤」")
	r.done["blood_jar_3"] = true
	_check(t.blood_cap() == cap0 + 100 + 150, "피의 저수조 +150 (3단계 상한 300 + 150)")
	t.stage = 2
	r.level = 1
	_check(not r.available("ash_furnace"), "벽을 치우기 전엔 소각로 연구 못 함")
	r.level = 2
	_check(ResearchLogic.finish_line("blood_altar") == "연구 끝: 피의 제단 — 지하실: 영주 각성 1단계까지", "연구 끝 줄: 지하실 시설")
	r.done["moon_hunt"] = true
	_check(r.effect("night_party_max_hp_pct") == 10, "달밤 사냥 → 밤 파티 최대 HP +10%")
	# 저장
	r.left_min = 200.0
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.research.stage == 2 and copy.research.facility_level("jar") == 3 and copy.blood_cap() == t.blood_cap(), "저장: 시설 · 피 상한 · 연구실의 영지 단계")
	_check(copy.research.open and copy.research.level == 2 and copy.research.done.has("woodwork") and copy.research.current == "millstone" and absf(copy.research.left_min - r.left_min) < 0.01, "저장: 열림 · 레벨 · 끝난 칸 · 지금 연구 · 남은 분")


## C-191: 낚시터 7×7 (옛 저장은 빈자리로) · 일 배정은 지금 자리에서 걷기 · 장식을 뺀 건물 3레벨 (이름 · 효과) · 중형 · 대형 창고 연구
func _test_levels_all() -> void:
	var t := _flat()
	# 일 배정: 지금 서 있는 자리에서
	t.book.people.clear()
	var p: Dictionary = t.book.make("migrant", "human", {"gender": "m"})
	t.book.next_id += 1
	t.book.people.append(p)
	_plain(t)
	var a: Dictionary = _put_building(t, "lumber_yard", Vector2i(2, 2))
	var b: Dictionary = _put_building(t, "quarry", Vector2i(32, 2))
	t.book.set_job(p, "gather", a.uid)
	for i in 80:
		t.logistics.tick()
	var key: String = "p:%d" % int(p.id)
	var at: Vector2i = t.logistics.agents[key].cell
	_check(at == t.logistics.door(int(a.uid)), "벌목장 앞에서 일하는 중 (%s)" % at)
	t.book.set_job(p, "gather", b.uid)
	t.logistics.tick()
	var now: Vector2i = t.logistics.agents[key].cell
	_check(int(t.logistics.agents[key].home) == int(b.uid) and Vector2(now - at).length() <= 4.0, "채석장으로 옮기면 영주 집이 아니라 서 있던 자리에서 출발 (%s → %s)" % [at, now])
	for i in 6:
		t.logistics.tick()
	at = t.logistics.agents[key].cell
	t.book.set_job(p, "", 0)
	t.logistics.tick()
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "home" and Vector2(t.logistics.agents[key].cell - at).length() <= 4.0, "일을 빼면 서 있던 자리에서 걸어 돌아감")
	at = t.logistics.agents[key].cell
	t.book.set_job(p, "gather", a.uid)
	t.logistics.tick()
	_check(t.logistics.agents[key].kind == "seat" and Vector2(t.logistics.agents[key].cell - at).length() <= 4.0, "돌아가던 길에 다시 일을 주면 그 자리에서 (%s)" % t.logistics.agents[key].cell)
	# 모든 건물 3레벨 · 장식은 레벨 없음
	var bad: Array[String] = []
	for file in DirAccess.get_files_at("res://data/buildings/"):
		var data: BuildingData = load("res://data/buildings/" + file.trim_suffix(".remap"))
		if data.proto and not data.castle_part and not data.ruin_only:
			var names: Array = t.rules.level_names.get(data.id, [])
			if data.category == "decor" or data.id in ["donor_fountain", "portal", "graveyard"]:
				if data.max_level != 1:
					bad.append(data.id)
			elif data.max_level != 3 or (data.beds == 0 and (names.size() != 3 or names[0] != data.display_name)):
				bad.append(data.id)
	_check(bad.is_empty(), "장식 · 피의 분수 · 포탈 · 묘지 = 레벨 없음, 나머지는 3레벨 + 단계 이름 3개 (%s)" % [bad])
	_check(t.home_name({"id": "farm", "level": 3}) == "대농장" and BuildingLevels.level_rows(t, {"id": "tax_office"}, 3)[-1].value == "×1.5" and BuildingLevels.level_rows(t, {"id": "castle_gate"}, 2)[0].value == "2웨이브까지" and BuildingLevels.level_rows(t, {"id": "portal"}, 3)[0].value == "제한 없음", "단계 이름 · 효과 한 줄")
	_check(BuildingLevels.upgrade_block_reason(t, int(_put_building(t, "plaza", Vector2i(2, 28)).uid)) == "업그레이드 없음", "광장(장식)은 업그레이드 없음")
	# 효과
	var minutes: float = t.logistics.produce_minutes(a)
	a.level = 3
	_check(is_equal_approx(t.logistics.produce_minutes(a), minutes / 1.4), "벌목장 3레벨: 한 사람 생산 ×1.4 (C-194)")
	# 일하는 칸 (C-194): 2 · 3 · 4 (1명짜리 생산 건물은 1 · 2 · 2, 주인 건물은 늘 1)
	var seats: Callable = func(id: String) -> Array:
		var bd: BuildingData = TerritoryLogic.building_data(id)
		return [bd.slots(bd.slot_kind(), 1), bd.slots(bd.slot_kind(), 2), bd.slots(bd.slot_kind(), 3)]
	for id: String in ["canteen", "farm", "lumber_yard", "quarry", "mine", "forager_hut", "smelter", "mana_grinder", "alchemy_lab", "bakery", "carpenter"]:
		_check(seats.call(id) == [2, 3, 4], "%s 칸 2 · 3 · 4 (%s)" % [id, seats.call(id)])
	for id: String in ["fishing_hut", "mill", "smokehouse", "sawmill", "brick_kiln"]:
		_check(seats.call(id) == [1, 2, 2], "%s 칸 1 · 2 · 2 (%s)" % [id, seats.call(id)])
	_check(seats.call("smithy") == [1, 1, 1] and is_equal_approx(t.level_step("smithy"), 0.5) and is_equal_approx(t.level_step("farm"), 0.2), "주인 건물은 칸 1 그대로 · 배율도 그대로")
	var tax: Dictionary = _put_building(t, "tax_office", Vector2i(10, 2))
	t.book.set_job(p, "tax", tax.uid)
	var one: float = float(t.daily_yield(tax).get("gold", 0.0))
	tax.level = 3
	_check(one > 0.0 and is_equal_approx(float(t.daily_yield(tax).gold), one * 1.5), "징세소 3레벨: 세금 ×1.5 (%.2f → %.2f)" % [one, float(t.daily_yield(tax).gold)])
	var mood: int = t.book.mood(p)
	_put_building(t, "well", Vector2i(16, 2)).level = 3
	_check(t.book.mood(p) == mood + 4, "우물 3레벨: 기분 +4 (%d → %d)" % [mood, t.book.mood(p)])
	var gate: Dictionary = _put_building(t, "castle_gate", Vector2i(14, 18))
	_check(not t.defense_counts().has("gate_lv"), "1레벨 바리케이드는 레벨 표시 없음")
	gate.level = 3
	_check(int(t.defense_counts().get("gate_lv", 0)) == 3, "방어선은 가장 높은 레벨을 넘김")
	var count: Callable = func(prep: Dictionary) -> Array: return HuntersLogic.waves(t.rules, 1, 0, prep).map(func(w: Dictionary) -> int: return w.enemies.size())
	var base: Array = count.call({})
	_check(count.call({"gate": 1}) == [base[0] - 1, base[1], base[2]] and count.call({"gate": 3}) == [base[0] - 1, base[1] - 1, base[2] - 1], "바리케이드 1 · 3레벨: 1웨이브 · 세 웨이브 적 −1")
	# 창고 연구
	var u := _flat()
	_rich(u)
	u.stage = 2
	var store: Dictionary = _put_building(u, "storehouse", Vector2i(2, 2))
	_check(BuildingLevels.upgrade_block_reason(u, int(store.uid)) == "지하 연구실: 「중형 창고」 연구 뒤에 열립니다", "중형 창고는 연구 뒤 (%s)" % BuildingLevels.upgrade_block_reason(u, int(store.uid)))
	u.research.done["store_mid"] = true
	_check(BuildingLevels.upgrade_block_reason(u, int(store.uid)) == "", "연구 「중형 창고」 뒤 올릴 수 있음")
	store.level = 2
	_check(BuildingLevels.upgrade_block_reason(u, int(store.uid)).contains("대형 창고"), "대형 창고도 연구 뒤 (%s)" % BuildingLevels.upgrade_block_reason(u, int(store.uid)))


## C-188 집 4종 × 3단계 (buildings.md 2-1장): 주거 연구를 순서대로 · 단계 값 · 숙련공 · 같이 사는 집 · 유지비 · 효율 · 의심 · 자는 사람 · 옛 저장
func _test_home_tiers() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	var r: ResearchLogic = t.research
	# 연구실은 2일 06:00 (서장 중이어도)
	_check(run.opening.active() and not run.cellar_due(), "1일: 연구실 닫힘")
	t.day = 2
	_check(run.cellar_due() and run.cellar_scene_due(), "2일 06:00: 서장 중이어도 연구실이 열림 (「관과 책상」)")
	r.open_cellar(t)
	# 순서대로: 앞 칸이 끝나야 다음 칸
	_check(r.available("home_expand_1") and not ["home_improve_1", "mass_housing", "home_improve_2", "inn_1", "masonry"].any(func(id: String) -> bool: return r.available(id)), "주거 갈래는 주거 확장 I부터")
	var chain: Array[Array] = [["home_expand_1", "home_improve_1"], ["home_improve_1", "home_improve_2"], ["home_improve_2", "masonry"], ["masonry", "fine_home"],
		["home_expand_1", "mass_housing"], ["mass_housing", "inn_1"], ["inn_1", "inn_2"], ["inn_2", "banquet"], ["banquet", "luxury"], ["luxury", "noble"]]
	_check(chain.all(func(c: Array) -> bool: return ResearchLogic.data(String(c[1])).parents == PackedStringArray([String(c[0])])), "앞 칸은 하나씩, 한 줄로 이어짐")
	_check(t.build_lock("house") != "" and t.build_lock("dormitory") != "" and t.build_lock("big_house") != "" and t.build_lock("hovel") == "", "처음엔 움막만")
	r.done["home_expand_1"] = true
	run.sync_unlocks()
	_check(t.build_lock("house") == "" and t.build_lock("dormitory") != "", "주거 확장 I → 오두막만")
	_check(ResearchLogic.finish_line("home_improve_1") == "연구 끝: 주거 개선 I — 집 올리기: 움막 → 판자집", "올리기 연구는 무엇이 오르는지 알림")
	t.unlocks.open_all()
	_rich(t)
	var homes: Dictionary = {}
	var n: int = 0
	for id: String in ["hovel", "house", "dormitory", "big_house"]:
		homes[id] = {"uid": 9101 + n, "id": id, "pos": Vector2i(-80 - 20 * n, -80), "days_left": 0, "level": 1, "assigned": "", "ruin": ""}
		t.buildings.append(homes[id])
		n += 1
	t.stage = 3
	var needs: Dictionary = {"hovel": ["home_improve_1", "masonry"], "house": ["home_improve_2", "fine_home"], "dormitory": ["inn_1", "inn_2"], "big_house": ["noble", ""]}
	for id: String in needs:
		var b: Dictionary = homes[id]
		for lv in [1, 2]:
			b.level = lv
			var need: String = needs[id][lv - 1]
			if need != "":
				_check(BuildingLevels.upgrade_block_reason(t, int(b.uid)).contains("「%s」" % ResearchLogic.data(need).display_name), "%s은 「%s」 연구 뒤 (%s)" % [t.home_tier(b, lv + 1).name, ResearchLogic.data(need).display_name, BuildingLevels.upgrade_block_reason(t, int(b.uid))])
				r.done[need] = true
			_check(BuildingLevels.upgrade_block_reason(t, int(b.uid)) == "", "→ %s 올릴 수 있음 (%s)" % [t.home_tier(b, lv + 1).name, BuildingLevels.upgrade_block_reason(t, int(b.uid))])
		b.level = 3
		_check(BuildingLevels.upgrade_block_reason(t, int(b.uid)) == "최고 레벨", "3단계가 끝")
	t.stage = 2
	homes.big_house.level = 2
	_check(BuildingLevels.upgrade_block_reason(t, 9104).begins_with("영지 3단계") and BuildingLevels.upgrade_conditions(t, homes.big_house).size() == 1, "밤의 장원은 영지 3단계 (%s)" % BuildingLevels.upgrade_block_reason(t, 9104))
	# 단계 값
	var names: Array[String] = []
	var beds: Array[int] = []
	for id: String in needs:
		for lv in [1, 2, 3]:
			homes[id].level = lv
			names.append(t.home_name(homes[id]))
			beds.append(t.home_beds(homes[id]))
			_check(lv == 1 or t.home_sleep(homes[id]) > int(t.home_tier(homes[id], lv - 1).sleep), "%s: 앞 단계보다 잘 쉼" % names[-1])
	_check(names == ["움막", "판자집", "석조 주택", "오두막", "연립 주택", "이층 저택", "여관", "중형 여관", "대형 여관", "대저택", "귀족의 관저", "밤의 장원"], "이름 %s" % [names])
	_check(beds == [1, 1, 1, 2, 2, 2, 4, 6, 8, 4, 4, 4], "정원 %s" % [beds])
	_check(["hovel", "house", "dormitory", "big_house"].all(func(id: String) -> bool:
		var d: BuildingData = TerritoryLogic.building_data(id)
		var first: Dictionary = t.rules.home_tiers[id][0]
		return d.display_name == first.name and d.beds == int(first.beds) and d.upkeep_gold == int(first.upkeep)), "buildings.csv 1단계 = rules.home_tiers 1단계")
	# 올리는 동안 · 뒤에도 사는 사람 그대로, 여관은 빈자리만 늘어남
	while t.book.people.size() < 5:
		t.book.add_new(1, "migrant")
	var p: Dictionary = t.book.people[0]
	var q: Dictionary = t.book.people[1]
	for x in t.book.people:
		x.home = 0
		x.traits = []
	homes.dormitory.level = 1
	for i in 4:
		t.book.set_home(t.book.people[i], 9103)
	_check(not t.book.home_options(t.book.people[4]).has(9103), "여관 4명이 차면 못 들어감")
	_check(BuildingLevels.upgrade(t, 9103) and t.book.residents_of(9103).size() == 4 and t.home_beds(homes.dormitory) == 4, "올리는 동안 사는 사람 그대로")
	homes.dormitory.level = 2
	homes.dormitory.upgrading = false
	_check(t.book.residents_of(9103).size() == 4 and t.book.home_options(t.book.people[4]).has(9103), "중형 여관: 넷 그대로 + 빈자리")
	# 기분: 같이 사는 집 · 숙련공
	var has := func(who: Dictionary, text: String, value: int) -> bool:
		return t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return x.text == text and int(x.value) == value)
	homes.house.level = 2
	t.book.set_home(p, 9102)
	_check(has.call(p, "연립 주택", 5) and not has.call(p, "둘만의 집", 20), "연립 주택 +5, 혼자면 「둘만의 집」 없음")
	t.book.set_home(q, 9102)
	_check(not has.call(p, "둘만의 집", 20) and not has.call(q, "둘만의 집", 20), "♥ 아닌 둘이 살면 없음")
	t.life.crushes = [[int(p.id), int(q.id)]]
	_check(not has.call(p, "둘만의 집", 20), "서로 좋아함만으로는 없음")
	t.life.crushes = []
	t.life.couples = [[int(p.id), int(q.id)]]
	_check(has.call(p, "둘만의 집", 20) and has.call(q, "둘만의 집", 20), "연인이 오두막 갈래에 같이 살면 둘 다 「둘만의 집 +20」")
	t.book.set_home(q, 9103 if t.book.home_options(q).has(9103) else 0)
	_check(not has.call(p, "둘만의 집", 20), "한 명이 나가면 없음")
	t.book.set_home(q, 9102)
	t.life.crushes = []
	t.life.couples = []
	homes.hovel.level = 2
	t.book.set_home(p, 9101)
	var p_skills: Dictionary = p.skills.duplicate()
	t.rules.solo_percent = 0  # 취향은 test_town_homes에서
	p.skills = {"wood": 2, "cook": 1}
	_check(not t.book.place_reasons(p).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집")) and t.book.rank_label(p) == "★2" and not t.book.rank_tip(p).contains("싫어함") and t.book.grade_text(p) == "★2", "★2는 판자집도 괜찮음 · 이름 옆 「★2」 · 툴팁은 품삯만 (%s)" % t.book.rank_tip(p))
	p.skills = {}
	_check(t.book.rank_label(p) == "" and t.book.grade_text(p) == "보통", "솜씨가 없으면 별 없음 · 등급 「보통」")
	for star: int in [3, 4, 5]:
		p.skills = {"wood": 1, "cook": star}
		_check(has.call(p, "★%d에겐 초라한 집" % star, -5) and t.book.rank_label(p) == "★%d" % star and not bool(p.get("paid", false)),
			"★%d: 품삯이 없어도 판자집 −5 (C-258)" % star)
	homes.hovel.level = 1
	_check(has.call(p, "★5에겐 초라한 집", -5), "움막도 −5")
	homes.hovel.level = 3
	_check(not t.book.place_reasons(p).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집")) and has.call(p, "석조 주택", 7), "석조 주택이면 면제")
	p.skills = p_skills
	t.rules.solo_percent = 30
	# 유지비
	for x: Array in [["hovel", 1], ["house", 1], ["dormitory", 1], ["big_house", 1]]:
		homes[x[0]].level = x[1]
	_check(t.wages.upkeep_of(homes.hovel) == 0 and t.wages.upkeep_of(homes.house) == 0 and t.wages.upkeep_of(homes.dormitory) == 1 and t.wages.upkeep_of(homes.big_house) == 4, "유지비: 움막 · 오두막 0 · 여관 1 · 대저택 4")
	homes.hovel.level = 3
	t.gold = 0
	t.wages.pending = true
	var lines: Array[String] = t.wages.settle("debt")
	_check(lines.any(func(l: String) -> bool: return l.contains("집 기분 보너스가 없습니다")) and not has.call(p, "석조 주택", 7) and int(p.home) == 9101 and t.is_on(homes.hovel), "유지비를 못 내면 그날 집 기분만 없음, 쫓겨나지 않음 (%s)" % [lines])
	t.day += 1
	_check(has.call(p, "석조 주택", 7), "다음 날은 다시")
	# 여관 기분 : −8 / −6 / −4 · 유지비를 못 낸 날도 − 는 그대로 · 숙련공도 「초라한 집」 없음
	t.book.set_home(q, 9103)
	q.paid = true
	homes.dormitory.level = 1
	_check(has.call(q, "여관", -8) and not t.book.place_reasons(q).any(func(x: Dictionary) -> bool: return String(x.text).contains("초라한 집")), "여관 −8 · 숙련공이어도 「초라한 집」 없음")
	homes.dormitory.level = 2
	_check(has.call(q, "중형 여관", -6), "중형 여관 −6")
	homes.dormitory.level = 3
	_check(has.call(q, "대형 여관", -4), "대형 여관 −4")
	_check(BuildingLevels.level_changes(t, homes.dormitory, 2, 3).any(func(x: Dictionary) -> bool: return String(x.name) == "기분" and String(x.now) == "−6" and String(x.next) == "−4"), "업그레이드 상자: 여관 기분 (%s)" % [BuildingLevels.level_changes(t, homes.dormitory, 2, 3)])
	homes.dormitory.level = 1
	q.paid = false
	t.gold = 0
	t.wages.pending = true
	lines = t.wages.settle("debt")
	_check(t.wages.upkeep_short(homes.dormitory) and has.call(q, "여관", -8) and not lines.any(func(l: String) -> bool: return l.contains("보너스가 없습니다") and l.contains("여관")),
		"유지비를 못 낸 날도 여관 −8은 그대로 · 「보너스 없음」 줄에 여관은 없음 (%s)" % [lines])
	t.day += 1
	var upgrade_words: Array = []
	for f: String in DirAccess.get_files_at("res://data/buildings"):
		if f.ends_with(".tres") and (load("res://data/buildings/" + f) as BuildingData).purpose.contains("올리면"):
			upgrade_words.append(f)
	_check(upgrade_words.is_empty(), "건물 용도 줄에 「올리면」 없음 (%s)" % [upgrade_words])
	# 최고급: 효율 · 의심
	homes.big_house.level = 1
	t.book.set_home(p, 9104)
	var eff: float = t.book.efficiency(p) - (t.rules.eff_mood_high if t.book.mood(p) >= t.rules.mood_high else 0.0)
	homes.big_house.level = 2
	var eff2: float = t.book.efficiency(p) - (t.rules.eff_mood_high if t.book.mood(p) >= t.rules.mood_high else 0.0)
	_check(absf(eff2 - eff - 0.1) < 0.001 and t.book.suspicion_share(p) == 1.0, "귀족의 관저: 효율 +10%% (%.2f → %.2f)" % [eff, eff2])
	homes.big_house.level = 3
	_check(t.book.suspicion_share(p) == 0.5 and t.book.suspicion_share(q) == 1.0, "밤의 장원에 살면 의심 셈 절반")
	# 자는 사람: 근무가 끝나고 집에 들어간 뒤만
	t.minute = 0
	t.logistics.agents.clear()
	p.shift = "day"
	_check(not t.book.asleep_inside(p), "낮에는 보임")
	t.minute = t.work_end()
	_check(t.book.asleep_inside(p), "근무가 끝나 집에 들어가면 안 보임")
	# 불 꺼진 집: 그 집 사람이 모두 자러 들어간 뒤
	var q_home: int = int(q.home)
	q.home = p.home
	t.logistics.agents["p:%d" % int(q.id)] = {"kind": "home"}
	_check(not t.book.dark_homes().has(int(p.home)), "한 사람이 아직 오는 중이면 집 불이 켜져 있음")
	t.logistics.agents.clear()
	_check(t.book.dark_homes().has(int(p.home)), "모두 자러 들어가면 집 불이 꺼짐")
	q.home = q_home
	t.logistics.agents["p:%d" % int(p.id)] = {"kind": "home"}
	_check(not t.book.asleep_inside(p), "집으로 걷는 중엔 보임")
	t.logistics.agents.clear()
	p.home = 0
	_check(not t.book.asleep_inside(p), "노숙은 보임")


func _test_upgrade() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	var lodge := _built(t, "hunting_lodge", Vector2i(0, 0))
	t.buildings.append({"uid": 9901, "id": "hunters_guild", "pos": Vector2i(-100, -100), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	_check(BuildingLevels.upgrade_block_reason(t, lodge.uid) == "길드 2레벨이 있어야 합니다", "업그레이드 조건 (C-184): 사냥막 2레벨은 길드 2레벨 (%s)" % BuildingLevels.upgrade_block_reason(t, lodge.uid))
	t.buildings[-1].level = 3
	t.gold = 100
	t.wood = 100
	t.stone = 100
	_check(BuildingLevels.upgrade_block_reason(t, lodge.uid).begins_with("가죽 부족"), "2레벨: 밤 재료(가죽 3) 없으면 못 올림 (%s)" % BuildingLevels.upgrade_block_reason(t, lodge.uid))
	t.items["hide"] = 3
	var cost: Dictionary = BuildingLevels.upgrade_cost(t, lodge)
	_check(cost == {"gold": 27, "plank": 15, "wood": 26, "brick": 10, "hide": 3}, "비용: 금화 15 × 1.75 · 나무 22 · 돌 8 × 2.5 → 금화 27 · 판자 15 (넘는 13은 나무 26) · 벽돌 10 (업그레이드는 가공 재료, C-021) + 가죽 3 (%s)" % cost)
	var plank: int = t.plank
	_check(BuildingLevels.upgrade(t, lodge.uid) and t.available("hide") == 0 and t.plank == plank - 15 and t.under_construction() == 1,
		"업그레이드 주문: 금화 27 · 나무 26 · 판자 15 · 벽돌 10 · 가죽 3을 바로 냄 (C-059), 현장 1곳")
	t.residents = 10
	_plain(t)
	t.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge.uid}] as Array[Dictionary]  # 사냥막은 모험가만 (C-195)
	t.food = 100
	var yield1: float = float(t.daily_yield(lodge).get("meat", 0.0))
	t.book.people[-1].fatigue = 0
	t.advance_day()
	t.book.people[-1].fatigue = 0  # 피로 단계 (C-052) 빼고 레벨 효과만 비교
	_check(lodge.level == 2, "건축공이 15분 지으면 레벨이 오름")
	var yield2: float = float(t.daily_yield(lodge).get("meat", 0.0))
	_check(yield1 > 0.0 and is_equal_approx(yield2, yield1 * 1.2), "2레벨 사냥막: 작업 시간 ÷ 1.2 → 모험가 한 사람 산출 +20%% (%.1f → %.1f)" % [yield1, yield2])
	_check(BuildingLevels.night_bonuses(t) == ["companion_heal_5"], "밤 보너스: 전투 후 동료 회복")
	t.items["hide"] = 9
	t.items["ash_fur"] = 1
	_rich(t)
	_check(BuildingLevels.upgrade_block_reason(t, lodge.uid) == "3레벨은 영지 2단계부터", "3레벨은 영지 2단계부터")
	t.stage = 2
	_check(BuildingLevels.upgrade(t, lodge.uid), "영지 2단계: 3레벨 (가죽 5 + 잿빛 털 1)")
	_deliver(t)
	t.advance_day()
	_check(BuildingLevels.night_bonuses(t) == ["companion_heal_5", "cards_ready"] and BuildingLevels.upgrade_block_reason(t, lodge.uid) == "최고 레벨", "3레벨: 보너스 둘 다, 더는 못 올림")
	var tax := _built(t, "tax_office", Vector2i(8, 0))
	_check(BuildingLevels.upgrade_cost(t, tax) == {"gold": 27, "plank": 15, "brick": 15, "wood": 40, "stone": 40, "steel": 2}, "징세소 2레벨: 건설비 × 2.5, 가공품은 15 · 원재료는 40까지 + 강철 2 (C-191, %s)" % BuildingLevels.upgrade_cost(t, tax))


## 뒤로 갈수록 비싸지되 낼 수 없는 비용은 없음: 1막 건설 · 업그레이드 · 연구가 창고 하나 (1레벨)의 상한 안
func _test_costs_payable() -> void:
	var t := _flat()
	t.stage = 1
	_built(t, "storehouse", Vector2i(0, 0))
	_real_cellar(t)  # _built 뒤에
	var bad: Array[String] = []
	for id: String in ResearchLogic.order():
		if not ResearchLogic.put_off(id) and not t.over_capacity(ResearchLogic.data(id).cost).is_empty():
			bad.append("연구 " + id)
	for data: BuildingData in TerritoryLogic.buildable_list(2):
		if not t.over_capacity(data.cost()).is_empty():
			bad.append("건설 " + data.id)
		var last: int = 0
		for level in range(1, data.max_level):
			var cost: Dictionary = BuildingLevels.upgrade_cost(t, {"id": data.id, "level": level})
			if not t.over_capacity(cost).is_empty():
				bad.append("%s %d레벨 %s" % [data.id, level + 1, cost])
			var worth: int = 0  # 원재료로 친 값
			for key: String in cost:
				worth += int(cost[key]) * int({"plank": 2, "brick": 2, "steel": 4}.get(key, 1))
			if not cost.is_empty() and worth <= last:
				bad.append("%s %d레벨이 앞 레벨보다 안 비쌈" % [data.id, level + 1])
			last = worth
	_check(bad.is_empty() and t.logistics.capacity("plank") == 70, "1막 비용은 창고 하나로 다 낼 수 있고 레벨마다 비싸짐 (판자 상한 %d · %s)" % [t.logistics.capacity("plank"), ", ".join(bad)])


func _test_artisans() -> void:
	var t := _flat()
	t.rules = t.rules.duplicate()
	t.book.add_new(3, "migrant")
	var p: Dictionary = t.book.people[0]
	p.skills = {"smith": 1}
	p.traits = []
	var smelter: Dictionary = _hut(t, "smelter", Vector2i(1, 1), [p])
	# C-330: ★은 올라가지 않음 — 30일 일해도 솜씨 그대로, 새벽 보고에 솜씨 줄 없음
	t.food = 9999
	var base2: Dictionary = t.book.people[1]  # 30일 사이 떠나는 사람이 있어도 되게 먼저 잡아 둠
	var three: Dictionary = t.book.people[2]
	var day0: int = t.day
	var grown: Array[String] = []
	for i in 30:
		grown.append_array(t.advance_day())
	t.day = day0
	_check(int(p.skills.smith) == 1 and not p.has("exp") and String(p.get("grade", "")) == "" and not grown.any(func(l: String) -> bool: return l.contains("숙련공이 됐습니다") or l.contains("달인이 됐습니다")), "칸에서 30일: 솜씨 ★1 그대로 · 경험 · 직함 · 보고 줄 없음")
	# 스승: ★1 · ★2의 일 속도 ×1.2, ★3 값 (×2)까지
	base2.skills = {"smith": 2}
	three.skills = {"smith": 3}
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.0) and is_equal_approx(t.book.star_speed(base2, "smith", smelter), 1.5), "덤 없음: ★1 ×1 · ★2 ×1.5")
	t.companions["teacher"] = {"level": 1, "fatigue": 0, "traits": ["mentor"]}
	Foremen.assign(t, "teacher", int(smelter.uid))
	_check(is_equal_approx(t.book.star_speed(base2, "smith", smelter), 1.8) and is_equal_approx(t.book.star_speed(three, "smith", smelter), 2.0), "스승: ★2 ×1.8 · ★3은 그대로 ×2")
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.2) and is_equal_approx(t.book.star_speed(p, "smith", {}), 1.2) and is_equal_approx(t.book.star_speed({"name": "세바스"}, "smith", smelter), 1.0), "스승만: ×1.2 (앉은 건물로도 셈) · 영지민이 아니면 덤 없음")
	Foremen.unassign(t, "teacher")
	t.companions.erase("teacher")
	# 포로 설득 없음. 옛 저장의 감옥에 있던 장인은 영지민으로, 보통 포로는 그대로 (탈옥 ×2는 안 읽음)
	_check(not CastleLogic.PRISONER_ACTIONS.has("persuade"), "감옥에 [설득] 없음")
	t.castle.add_prisoner("bandit")
	var old_jail: Dictionary = t.to_dict()
	old_jail.castle.prisoners[0].escape_mult = 2.0
	old_jail.castle.prisoners.append({"id": 77, "name": "낯선 손님 「?」", "enemy": "artisan", "artisan": "forge_master", "reveal_day": 1, "health": 100, "interrogations": 0, "acted_day": -1, "escape_mult": 1.0})
	var freed := TerritoryLogic.from_dict(t.map, t.rules, old_jail)
	var came: Dictionary = freed.book.people[-1]
	_check(freed.castle.prisoners.size() == 1 and not freed.castle.prisoners[0].has("escape_mult") and freed.book.people.size() == t.book.people.size() + 1
		and came.get("artisan", "") == "forge_master" and int(came.loyalty) == 40 and freed.castle.lines.size() == t.castle.lines.size() + 1, "옛 저장: 감옥의 장인 → 영지민 · 도적은 그대로")
	var again := TerritoryLogic.from_dict(t.map, t.rules, freed.to_dict())
	_check(again.book.people.size() == freed.book.people.size(), "다시 저장하고 불러와도 한 명")
	t.castle.prisoners.clear()
	t.castle.welcome_artisan("forge_master")
	var master: Dictionary = t.book.people[-1]
	_check(master.artisan == "forge_master" and int(master.skills.smith) == 5 and master.race == "dwarf" and t.book.rank_label(master) == "★5" and t.artisan_kinds().has("forge_master")
		and t.book.grade_text(master) == "★5 · 드워프 화덕장이 · 명품", "장인 영지민 (드워프 · 대장일 ★5, C-258)")
	t.book.seat(master, int(smelter.uid))
	_check(is_equal_approx(t.masterwork(smelter), 1.0) and t.book.master_of(smelter) == master, "맞는 건물(제련소)에 앉으면 명품")
	t.steel = 0
	t.logistics.produce_one(smelter, "day")
	_check(t.steel == 2, "명품 제련소: 강철 ×2 (%d)" % t.steel)
	_check(int(p.skills.smith) == 1 and t.book.grade_text(p) == "★1", "장인 밑에서 일해도 ★은 그대로 (배운 장인 없음, C-330)")
	t.book.set_job(master, "")
	_check(is_equal_approx(t.masterwork(smelter), 0.0), "장인이 자리를 비우면 명품 없음")
	# 설계도
	var silk: int = t.logistics.stock("soul_ash")
	_check(t.build_lock("donor_fountain").contains("설계도") and t.unlocks.announce.is_empty() and BuildingLevels.grant_blueprint(t, t.rng, "donor_fountain") == "donor_fountain" and t.build_lock("donor_fountain") == "", "설계도를 얻으면 그 건물이 열림 (영지에 하나)")
	_check(t.logistics.stock("soul_ash") == silk + 3 and t.last_blueprint_bonus == " + 영혼 재 3", "C-173: 피의 분수 설계도 + 영혼의 재 3 (%s)" % t.last_blueprint_bonus)
	t.blueprints.erase("donor_fountain")
	BuildingLevels.grant_blueprint(t, t.rng, "donor_fountain")
	_check(t.logistics.stock("soul_ash") == silk + 3 and BuildingLevels.blueprint_bonus_text(t, "donor_fountain") == "", "같은 설계도를 또 얻으면 재료는 안 늚")
	var rune: int = t.logistics.stock("rune_stone")
	var stone: int = t.logistics.stock("mana_stone")
	BuildingLevels.grant_blueprint(t, t.rng, "portal")
	_check(t.logistics.stock("rune_stone") == rune and t.logistics.stock("mana_stone") == stone and BuildingLevels.blueprint_bonus(t, "portal").is_empty(), "포탈 설계도는 재료 없음")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.blueprint_mats.has("donor_fountain"), "재료 받은 기록 저장")
	_check(copy.blueprints.has("donor_fountain"), "설계도 저장")
	t.book.add_new(1, "migrant")
	var kid: int = int(t.book.people[-1].id)
	var aged: Dictionary = t.to_dict()  # C-330 옛 저장: ★은 그대로 굳고 경험 · 특성 고르기 · 배운 장인 표시는 버림. 장인의 공방 · 의뢰 게시판은 거둠
	for raw: Dictionary in aged.book.people:
		if int(raw.id) == kid:
			raw.merge({"exp": {"smith": 300}, "heir": "forge_master", "trait_offer": ["handy"], "skills": {"smith": 5}}, true)
	for gone: String in ["artisan_workshop", "quest_board"]:
		aged.buildings.append({"uid": 9400 + aged.buildings.size(), "id": gone, "x": 40, "y": 40, "days_left": 0, "assigned": "", "level": 1})
	var aged_back := TerritoryLogic.from_dict(t.map, t.rules, aged)
	var ap: Dictionary = aged_back.book.by_id(kid)
	_check(int(ap.skills.smith) == 5 and not ap.has("exp") and not ap.has("heir") and not ap.has("trait_offer"), "옛 저장의 배운 장인: ★5 그대로 · 경험 · 표시는 버림")
	_check(aged_back.count_built("artisan_workshop") == 0 and aged_back.count_built("quest_board") == 0 and aged_back.quest_board.is_up(), "옛 저장의 장인의 공방 · 의뢰 게시판은 거두고, 게시판은 영주 집에 붙은 채")
	# 옛 저장: 밤에 데려온 장인 ★4 → ★5 (C-258)
	var old: Dictionary = t.to_dict()
	for raw: Dictionary in old.book.people:
		if String(raw.get("artisan", "")) != "":
			raw.skills = {"smith": 4}
	var back := TerritoryLogic.from_dict(t.map, t.rules, old)
	_check(int(back.book.by_id(int(master.id)).skills.smith) == 5 and back.book.rank_label(back.book.by_id(int(master.id))) == "★5", "옛 저장의 장인 ★4 → ★5")
	# 가장 높은 솜씨가 ★3부터인 사람 ⇔ 움막에서 −5 (모두)
	t.buildings.append({"uid": 9301, "id": "hovel", "pos": Vector2i(30, 30), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	var same: bool = true
	for who in t.book.people:
		var home_was: int = int(who.home)
		who.home = 9301
		var poor: bool = t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집") and int(x.value) == t.rules.home_paid_poor_mood)
		same = same and (poor == (t.book.rank_name(who) != "" and not t.book.likes_alone(who)))
		who.home = home_was
	_check(same, "★3부터 ⇔ 움막에서 −5, 혼자가 편한 사람은 빼고 (%d명 다)" % t.book.people.size())
	# 밤의 전리품 (C-054): 📐 설계도 · 👤 찾아온 사람
	var run := _field_run()
	run.spoils.edict_offer = PackedStringArray(["blueprint:donor_fountain", "visitor:farm", "visitor:wood:crone"])
	_check(run.spoils.spoil_info("blueprint:donor_fountain").name == "피의 분수 + 영혼 재 3" and run.spoils.spoil_info("visitor:wood:crone").name == "숲의 노파", "전리품 글: 설계도 · 찾아온 장인")
	var before: int = run.territory.book.people.size()
	run.territory.stage = 2
	_check(run.spoils.pick_spoil("blueprint:donor_fountain") and run.territory.blueprints.has("donor_fountain"), "설계도 전리품 → 그 건물 열림")
	run.spoils.edict_offer = PackedStringArray(["visitor:wood:crone"])
	_check(run.spoils.pick_spoil("visitor:wood:crone") and run.territory.book.people.size() == before + 1 and run.territory.book.people[-1].artisan == "crone" and int(run.territory.book.people[-1].skills.wood) == 5, "찾아온 장인이 바로 영지민으로 (★5, C-258)")
	var drawn: int = 0
	for i in 40:
		run.rng.seed = i
		var v: String = run.spoils._random_visitor()
		drawn += 1 if v.get_slice_count(":") > 2 else 0
	_check(drawn > 0 and drawn < 20, "찾아온 사람은 가끔 장인 (%d/40)" % drawn)


func _test_efficiency() -> void:
	var t := _flat()
	var b := _built(t, "tax_office", Vector2i(0, 0))
	t.companions = {"tax_officer": {"star": 4, "level": 1}, "blacksmith": {"star": 4, "level": 3}}
	_check(t.efficiency(b) == 0.0, "주인도 동료도 없음: 멈춤")
	t.book.set_job(t.book.people[0], "owner", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.0), "영지민 주인만: 100%")
	Foremen.assign(t, "blacksmith", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.34), "★4 볼크 (3레벨) 다른 건물: +30%% + 레벨 4%% = 134%% (%.2f)" % t.efficiency(b))
	Foremen.assign(t, "tax_officer", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.6) and b.assigned == "tax_officer", "★4 핀치 맞는 건물 ◎: +60%% = 160%% (%.2f)" % t.efficiency(b))
	t.book.seat(t.book.people[0], 0)
	_check(not t.has_owner(b) and t.efficiency(b) == 0.0, "감독 칸은 일꾼 칸과 따로: 동료만 있고 주인이 없으면 멈춤 (C-052)")
	t.book.seat(t.book.people[0], b.uid)
	t.companions.tax_officer.fatigue = 85  # 옛 저장에 남은 값
	_check(is_equal_approx(t.efficiency(b), 1.6) and Foremen.special(t, b, "tax_officer"), "관리인은 피로가 없음: 160%% 그대로 · 특수 효과도 (%.2f)" % t.efficiency(b))
	# ★ 표 (C-099 2장)
	t.companions["sup1"] = {"star": 1, "level": 1, "fit": ["tax_office"]}
	Foremen.assign(t, "sup1", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.1), "★1 맞는 건물: +10%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.fit = []
	_check(is_equal_approx(t.efficiency(b), 1.05), "★1 다른 건물: +5%% (%.2f)" % t.efficiency(b))
	t.companions["sup5"] = {"star": 5, "level": 1, "fit": ["farm"]}
	_check(Foremen.assign_block_reason(t, "sup5", b.uid) == "★5 감독은 맞는 건물만", "★5는 다른 건물 감독 못 함")
	t.companions.sup1.traits = ["workaholic"]
	_check(is_equal_approx(t.efficiency(b), 1.2), "일벌레: +15%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["diligent"]
	_check(is_equal_approx(t.efficiency(b), 1.1), "부지런함: +5%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["lazy"]
	_check(is_equal_approx(t.efficiency(b), 1.0), "게으름: −5%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["legend_hand"]
	_check(is_equal_approx(t.efficiency(b), 1.1), "전설의 손: 감독 보너스 ×2 (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["coward"]
	t.suspicion = 60
	_check(is_equal_approx(t.efficiency(b), 1.0), "겁쟁이: 의심 60↑이면 감독 안 함")
	t.suspicion = 0
	var lazy: Array[String] = Foremen.roll_sup_traits(t.rules, 4, t.rng)
	_check(lazy.size() == 2 and lazy.all(func(id: String) -> bool: return t.rules.sup_traits[id].tier == "good"), "★4 특성 = 좋은 2개 (%s)" % [lazy])
	var best: Array[String] = Foremen.roll_sup_traits(t.rules, 5, t.rng)
	_check(best.size() == 3 and t.rules.sup_traits[best[0]].tier == "best", "★5 특성 = 최상 1 + 좋은 2 (%s)" % [best])
	Foremen.assign(t, "tax_officer", b.uid)
	var house := _built(t, "house", Vector2i(10, 0))
	_check(Foremen.assign_block_reason(t, "tax_officer", house.uid) == "감독 칸이 없는 건물", "주거지엔 감독 칸 없음")
	var yard := _built(t, "sawmill", Vector2i(20, 28))
	_check(Foremen.assign_block_reason(t, "blacksmith", yard.uid) == "", "일꾼 칸이 있는 건물은 모두 감독 칸 (제재소, C-052)")


## 「철인」: 그 건물에서 일하는 사람만 1시간에 피로 +2 (보통 +3)
func _test_ironman() -> void:
	var t := _flat()
	t.food = 999
	var tired: Dictionary = {}
	for traits: Array in [[], ["ironman"]]:
		var yard := _built(t, "lumber_yard", Vector2i(0, 12 * tired.size()))
		var p: Dictionary = t.book.people[tired.size()]
		t.book.seat(p, yard.uid)
		p.fatigue = 0
		t.companions["s%d" % tired.size()] = {"star": 3, "level": 1, "traits": traits}
		Foremen.assign(t, "s%d" % tired.size(), yard.uid)
		tired[int(p.id)] = 0
	for id: int in tired:
		t.book.by_id(id).fatigue = 0
	t.book.fatigue_hour(3)
	var got: Array = tired.keys().map(func(id: int) -> int: return int(t.book.by_id(id).fatigue))
	_check(got == [t.rules.rest_work_hour, t.rules.sup_ironman_hour] and got == [3, 2], "철인: 그 건물 일꾼의 1시간 피로 +3 → +2 (%s)" % [got])


func _test_supervise() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	var info := func() -> Dictionary: return {"level": 1}
	t.companions = {"hunter": info.call(), "alchemist": info.call(), "wolf_child": info.call(), "cook": info.call()}
	var lodge: Dictionary = _hut(t, "hunting_lodge", Vector2i(0, 0))
	t.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge.uid}] as Array[Dictionary]
	_check(Foremen.assign(t, "hunter", lodge.uid) and Foremen.special(t, lodge, "hunter"), "리라 → 사냥막 감독: 맞는 건물 (특수 효과)")
	var rounds: PackedInt32Array = t.rules.inspect_wait
	t.rules.inspect_wait = [9999, 9999]  # 순시 (C-290) 시각은 무작위라 끄고 잼
	t.work_until(t.minute + 40)
	t.rules.inspect_wait = rounds
	var walker: Dictionary = t.logistics.agents.get("c:hunter", {})
	_check(not walker.is_empty() and walker.cell == t.logistics.door(lodge.uid), "관리인는 성에서 그 건물 문 앞으로 걸어감")
	t.work_until(t.minute + 300)
	var meat: int = int(t.day_got.get("b:%d:day:meat" % lodge.uid, 0))
	_check(meat >= 2 and meat % 2 == 0, "리라 감독: 사냥막 고기 ×2 (만든 고기 %d)" % meat)
	var yard: Dictionary = _hut(t, "lumber_yard", Vector2i(12, 0), [t.book.people[1]])
	_check(Foremen.assign(t, "wolf_child", yard.uid) and Foremen.special(t, yard, "wolf_child"), "루 → 벌목장 감독: 맞는 건물 (C-059 7장)")
	t.work_until(t.minute + 300)
	var wood: int = int(t.day_got.get("b:%d:day:wood" % yard.uid, 0))
	_check(wood >= 2 and wood % 2 == 0, "루 감독: 벌목장 나무 ×2 (만든 나무 %d)" % wood)
	var run := _field_run()
	run.territory.companions["hunter"] = info.call()
	var lodge2: Dictionary = _hut(run.territory, "hunting_lodge", _spot_near(run.territory, "hunting_lodge", Vector2i(0, 0)))
	Foremen.assign(run.territory, "hunter", lodge2.uid)
	_check(run.make_night_map().extra_battle_pins == 1, "리라 감독: 다음 밤 사냥 핀 +1")
	t.advance_day()
	_check(int(Foremen.assigned_building(t, "hunter").uid) == int(lodge.uid), "하루가 끝나도 감독을 그대로 함")


func _test_pick_list() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var yard := _built(t, "lumber_yard", Vector2i(0, 0))
	var mill := _built(t, "lumber_yard", Vector2i(8, 0))
	book.people.clear()  # 이 테스트의 네 사람만
	var a: Dictionary = book.add(book.make("migrant", "human", {"name": "가", "skills": {"wood": 1}}))
	var b: Dictionary = book.add(book.make("migrant", "human", {"name": "나", "skills": {"wood": 3}}))
	var c: Dictionary = book.add(book.make("migrant", "human", {"name": "다", "skills": {"wood": 5}}))
	var d: Dictionary = book.add(book.make("migrant", "human", {"name": "라", "skills": {}}))
	for p in [a, b, c, d]:
		p.fatigue = 0
	for p in [a, b, c, d]:
		book.seat(p, 0)  # 건축 칸에 저절로 간 사람도 빼서 모두 노는 사람으로
	_check(book.seat(c, mill.uid), "다 = 다른 벌목장에서 일함")
	var list: Array[Dictionary] = book.pick_list(yard)
	var names: Array = list.map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["나", "가", "라", "다"], "능률순: 노는 사람 먼저 (벌목 ★3 → ★1 → 없음), 일하는 사람은 아래 (%s)" % [names])
	b.fatigue = 50  # 지침 (−10%): ★3 ×2 × 0.9 = 1.8 > ★1
	a.fatigue = 10
	names = book.pick_list(yard, "fatigue").map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["라", "가", "나", "다"] or names == ["가", "라", "나", "다"], "피로 낮은 순 (묶음 안에서, %s)" % [names])
	names = book.pick_list(yard, "name").map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["가", "나", "라", "다"], "이름순 (%s)" % [names])
	_check(book.seat_from_list(c, yard) and int(c.work_pref) == yard.uid and book.sent_to(mill.uid).is_empty(), "다른 칸에서 일하던 사람을 고르면 옮겨 오고, 그 칸은 빔")
	_check(not book.pick_list(yard).has(c), "이미 이 칸에 앉은 사람은 목록에서 빠짐")
	d.fatigue = 85
	_check(book.pick_block_reason(d) != "" and not book.seat_from_list(d, yard) and int(d.get("work_pref", 0)) == 0, "피로 85: 못 고름 (%s)" % book.pick_block_reason(d))
	_check(book.seat_from_list(b, yard) and book.free_seats(yard) == 0 and not book.seat_from_list(a, yard), "칸이 다 차면 더 못 앉힘")
	# 앉은 사람 바꾸기 (C-282)
	var full: int = book.sent_to(yard.uid).size()
	_check(book.swap_seat(b, a, yard) and int(a.work_pref) == yard.uid and int(b.work_pref) == 0 and book.job_text(b) != "" and book.sent_to(yard.uid).size() == full and int(b.get("self_off_day", -1)) == t.day, "꽉 찬 칸에서 바꾸기: 새 사람이 앉고 옛 사람은 노는 영지민 · 앉은 수 그대로")
	_check(book.seat(b, mill.uid) and book.swap_seat(a, b, yard) and int(b.work_pref) == yard.uid and book.sent_to(mill.uid).is_empty() and book.sent_to(yard.uid).size() == full, "다른 건물 사람을 고르면 그쪽 칸이 빔")
	_check(not book.swap_seat(b, d, yard) and int(b.work_pref) == yard.uid and int(d.get("work_pref", 0)) == 0, "피로로 못 고르는 사람이면 둘 다 그대로")
	_check(not book.swap_seat(b, c, yard) and not book.swap_seat(a, d, yard) and book.sent_to(yard.uid).size() == full, "이미 이 칸에 있는 사람 · 이 칸에 없는 사람은 못 바꿈")
	a.down = true
	_check(not book.swap_seat(b, a, yard) and int(b.work_pref) == yard.uid, "쓰러진 사람으로는 못 바꿈")
	a.down = false
	# 감독 목록: 맞는 건물(루 = 벌목장) 먼저 → 이름순 (이름을 안 주면 id 순)
	t.companions["blacksmith"] = {"loyalty": 50}
	t.companions["wolf_child"] = {"loyalty": 50}
	t.companions["cook"] = {"loyalty": 50}
	var ids: Array[String] = Foremen.supervise_list(t, yard)
	_check(ids == ["wolf_child", "blacksmith", "cook"], "감독 능률순: 맞는 관리인 (루) → 이름순 (%s)" % [ids])
	_check(Foremen.supervise_list(t, yard, "fatigue") == ids, "「피로 낮은 순」을 기억하고 있어도 감독 목록은 능률순")
	t.companions["sup1"] = {"star": 2, "fit": ["lumber_yard"], "name": "한스"}
	t.companions["sup2"] = {"star": 3, "fit": ["farm"], "name": "막스"}
	ids = Foremen.supervise_list(t, yard)
	_check(ids == ["sup1", "wolf_child", "blacksmith", "cook", "sup2"], "맞는 건물이 따로 적힌 무작위 관리인도 앞으로 (%s)" % [ids])
	t.companions.erase("sup1")
	t.companions.erase("sup2")
	Foremen.assign(t, "blacksmith", mill.uid)
	_check(Foremen.supervising(t, "blacksmith").uid == mill.uid and Foremen.assign_block_reason(t, "blacksmith", yard.uid) == "", "다른 건물을 감독 중이어도 고를 수 있음")
	_check(Foremen.assign(t, "blacksmith", yard.uid) and String(yard.assigned) == "blacksmith" and String(mill.assigned) == "", "한 동료 = 한 건물: 옮기면 원래 건물 감독 칸이 빔 (C-074)")
	t.pick_sort = "fatigue"
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.pick_sort == "fatigue", "저장: 마지막 정렬 기억")
