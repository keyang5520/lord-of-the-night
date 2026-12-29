extends "res://tests/support/town_test.gd"
## 땅 · 길 · 건물 옮기기


func _tests() -> void:
	_run("본 분지·시작 상태", _test_start)
	_run("C-040: 도로", _test_roads)
	_run("C-083: 도로 종류 (흙 · 나무 · 돌)", _test_road_kinds)
	_run("C-052: 도로 위 걷기 ×1.5", _test_road_speed)
	_run("C-131: 도로 없이도 건설", _test_build_without_roads)
	_run("C-072: 건물 이동 (무료 · 바로 · 배치 그대로)", _test_move)
	_run("C-244: 건물을 옮겨도 사람은 있던 자리에, 시간이 흐르면 걸어감", _test_move_people_stay)
	_run("C-305: 숨긴 건물 · 옛 저장은 거두고 재료 전부", _test_hidden_buildings)
	_run("성벽 지도: 영주 집 가운데 · 시작 건물 3칸 띄움 (2026-12-12)", _test_walled_start)
	_run("C-063 · C-076: 새 게임 = 건축소 + 건축소 앞 토빈 · 1일 떠돌이 오는 때", _test_start_builder)
	_run("폐허: 잔해 뒤지기 → 치움 · 우물 (C-038)", _test_ruins)
	_run("C-343: 헐린 집터는 치워야 지음 · 감찰에 안 셈 · 옛 저장", _test_plots)
	_run("영주 집 앞 돌 광장은 승급해야 깔림", _test_yard)
	_run("교수대·식당 범위", _test_ranges)
	_run("저장", _test_save)
	_run("C-233: 데이터는 한 번만 읽기 (도감 적 목록)", _test_kept_data)
	_run("C-012: 영지민 걷기 보간 (칸 사이를 같은 속도로)", _test_smooth_agents)
	_run("C-138 영지를 키울 이유: 우물 옆 기침 · 큰길 봉쇄 · 유품 · 방어 권유", _test_territory_reasons)
	_run("1일: 움막 완공 → 떠돌이 받기 = 빈 침대에 바로 (「집 없이」만 노숙)", _test_wanderers_home)


func _test_start() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	_check(m != null and m.size() == Vector2i(40, 40), "본 분지 20 × 20")
	var t := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	_check(t.residents == 0, "시작 영지민 0명 — 1일 아침 갈림길에 떠돌이 3명 (2026-12-09)")
	t.gate.arrive_wanderers()  # C-076
	var cards: Array[Dictionary] = t.gate.open_today()
	_check(cards.size() == 3 and cards.all(func(a: Dictionary) -> bool: return a.kind == "wanderer"), "1일 아침 갈림길: 떠돌이 카드 3장만 (보통 지원자 · 수상한 지원자 없음)")
	var lines: Array[String] = t.gate.accept_wanderers()
	var names: Array = t.book.people.map(func(p: Dictionary) -> String: return "%s%s" % [p.name, p.gender])
	_check(t.residents == 3 and lines.size() == 3 and names == ["한스m", "그레타f", "엘시f"] and not t.gate.pending(), "모두 들어옴: 한스 · 그레타 · 엘시 (%s)" % [names])
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.skills.size() == 1 and p.skills.values()[0] == 1 and p.job_pref == "" and int(p.home) == 0), "셋 다 솜씨 ★1 하나 · 일 없음 · 노숙")
	_check(t.book.people[0].family.has(t.book.people[1].id) and t.book.people[1].family.has(t.book.people[0].id) and t.book.people[2].family.is_empty(), "한스 · 그레타는 부부 (가족)")
	var other := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	other.rng.seed = 987654
	other.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	other.gate.accept_wanderers()
	var sig := func(p: Dictionary) -> String: return "%s %s %s %s %s %s" % [p.name, p.gender, p.age, p.taste, p.traits, p.skills]
	_check(t.book.people.map(sig) == other.book.people.map(sig), "언제 시작해도 셋은 같음 (나이 · 피 맛 · 특성 · 솜씨)")
	var village: Array = t.buildings.map(func(b: Dictionary) -> String: return "%s%s" % [b.id, "" if b.days_left == 0 else "(짓는 중)"])
	_check(village == ["carpenter"] and t.map.castle_rect().size == Vector2i(6, 6), "시작 마을: 영주 집 3×3 + 건축소만, 창고 없음 (C-063) (%s)" % [village])
	_check(t.wood == 35 and t.stone == 20 and t.gold == 40 and t.logistics.capacity("wood") == 40 and t.food == t.rules.start_bread and t.kitchen.store_total(Logistics.CASTLE) == 8 and t.logistics.stock("grain") == 15,
		"시작 나무 35 · 돌 20 · 금화 40 (C-023), 나무 상한 = 영주 집 40 (C-063: 창고 없음), 세바스의 빵 8인분은 영주 집에 · 곡식 15 (C-130)")
	_check(not t.todo_met({"check": "build", "arg": "hovel"}), "시작 움막은 할 일 「짓기」에 안 셈")
	_check(t.blood_cap() == 100, "피 상한 = 영주 집 1레벨 100 (C-022)")
	_check(BuildingLevels.stage_up_text(t) == "2단계: 영지민 12 + 피 24 + 판자 15 + 벽돌 15 + 강적 1", "승급 조건 1 → 2: %s (buildings.md 3장)" % BuildingLevels.stage_up_text(t))
	t.stage = 2
	_check(BuildingLevels.stage_up_text(t) == "더 오를 단계 없음", "1막은 2단계까지")
	_check(t.blood_cap() == 200, "2단계 = 영주 집 2레벨 → 피 상한 200 (C-022)")
	t.stage = 1
	_check(TerritoryLogic.buildable_list(1).size() >= 35 and not TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return TerritoryLogic.build_hidden(d.id)), "1단계 목록 %d종 · 숨긴 건물 없음" % TerritoryLogic.buildable_list(1).size())
	var beds: Array = ["hovel", "house", "dormitory", "big_house"].map(func(id: String) -> String:
		var d: BuildingData = TerritoryLogic.building_data(id)
		return "%s %d/%d" % [d.display_name, d.beds, d.rooms])
	_check(beds == ["움막 1/1", "오두막 2/1", "여관 4/1", "대저택 4/2"] and TerritoryLogic.building_data("dormitory").cost().get("plank", 0) == 0,
		"집 4종: 정원 · 방 (C-188, 여관 1단계 판자 0, %s)" % [beds])


## C-040: 도로 — 직선 · 빈 땅만 · 다시 끌면 지움 · 한 칸 지움 · 건물을 지으면 밑 도로 없어짐 · 저장 · 무료
func _test_roads() -> void:
	var t := _flat()
	_check(ClearWork.road_line(Vector2i(2, 2), Vector2i(6, 3)) == [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)],
		"끌면 가로 · 세로 중 긴 쪽으로 곧게 (누른 칸에서 시작)")
	_check(ClearWork.road_line(Vector2i(2, 5), Vector2i(3, 2)).size() == 4 and ClearWork.road_line(Vector2i(4, 4), Vector2i(4, 4)) == [Vector2i(4, 4)], "세로 줄 · 한 칸")
	t.map.rows[2] = t.map.rows[2].substr(0, 4) + "F" + t.map.rows[2].substr(5)
	var gold: int = t.gold
	var wood: int = t.wood
	var r: Dictionary = ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.added == 4 and ClearWork.is_road(t, Vector2i(3, 2)) and not ClearWork.is_road(t, Vector2i(4, 2)), "빈 땅 4칸만 깔림 (숲 칸은 건너뜀)")
	_check(t.gold == gold and t.wood == wood and t.ground(Vector2i(3, 2)) == ".", "무료 · 땅은 그대로 빈 땅 (모양만)")
	r = ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.removed == 4 and t.roads.is_empty(), "다 깔린 줄을 다시 끌면 지움")
	ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(0, 8), Vector2i(5, 8)))
	_check(ClearWork.remove_road(t, Vector2i(1, 8)) and not ClearWork.is_road(t, Vector2i(1, 8)) and not ClearWork.remove_road(t, Vector2i(1, 8)), "한 칸 지우기")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(ClearWork.is_road(copy, Vector2i(0, 8)) and copy.roads.size() == 5, "저장되고 불러와짐")
	_rich(t)
	_check(t.place_block_reason("hovel", Vector2i(3, 8)) == TerritoryLogic.ON_ROAD and not t.place("hovel", Vector2i(3, 8)) and ClearWork.is_road(t, Vector2i(3, 8)), "도로 위에는 못 지음 (C-306)")


## C-083: 흙길 무료 · 나무길 칸마다 나무 1 · 돌길 칸마다 돌 1, 바꿔 깔면 전 종류 돌려받음 · 지우면 돌려받음 · 모자라면 앞에서부터 · 속도 같음 · 저장
func _test_road_kinds() -> void:
	var t := _flat()
	t.roads.clear()
	t.wood = 10
	t.stone = 3
	var line: Array[Vector2i] = ClearWork.road_line(Vector2i(0, 5), Vector2i(4, 5))
	var r: Dictionary = ClearWork.lay_roads(t, line, "wood")
	_check(int(r.added) == 5 and t.wood == 5 and ClearWork.road_kind(t, Vector2i(2, 5)) == "wood", "나무길 5칸 → 나무 −5 (%d)" % t.wood)
	r = ClearWork.lay_roads(t, line, "stone")
	_check(int(r.changed) == 3 and r.short == "stone" and t.stone == 0 and t.wood == 8, "돌길로 바꿔 깔기: 돌 3뿐 → 앞 3칸만, 나무 +3 (나무 %d · 돌 %d)" % [t.wood, t.stone])
	_check(ClearWork.road_kind(t, Vector2i(0, 5)) == "stone" and ClearWork.road_kind(t, Vector2i(3, 5)) == "wood", "앞에서부터 바뀜, 뒤 2칸은 나무길 그대로")
	_check(ClearWork.remove_road(t, Vector2i(4, 5)) and t.wood == 9, "나무길 한 칸 지우기 → 나무 +1")
	ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(0, 7), Vector2i(3, 7)), "dirt")
	_check(ClearWork.road_kind(t, Vector2i(1, 7)) == "dirt" and t.wood == 9 and t.stone == 0, "흙길은 무료")
	var w0: Vector2i = Vector2i(1, 5)
	_check(ClearWork.is_road(t, w0) and ClearWork.road_speed(t) == t.rules.road_speed, "어느 종류든 걷기 배율 같음 (×%.1f)" % ClearWork.road_speed(t))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var u: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	_check(ClearWork.road_kind(u, Vector2i(0, 5)) == "stone" and ClearWork.road_kind(u, Vector2i(3, 5)) == "wood" and ClearWork.road_kind(u, Vector2i(1, 7)) == "dirt", "저장 · 불러오기: 종류 그대로")
	var stone_line: Array[Vector2i] = ClearWork.road_line(Vector2i(0, 5), Vector2i(2, 5))
	r = ClearWork.lay_roads(t, stone_line, "stone")
	_check(int(r.removed) == 3 and t.stone == 3, "다 깔린 돌길 줄을 다시 끌면 지움 → 돌 +3")


## C-297: 꺼 둔 4장 말고는 끼우면 어떤 수치든 바뀜 (빈 효과가 다시 생기지 않게). 「둘 다」는 쪽마다 봄
## 칙령 하나를 끼운 새 런의 온갖 수치
func _test_road_speed() -> void:
	var t := _flat()
	t.logistics.walkable(Vector2i(1, 1))  # 길찾기 만들기
	var a: Dictionary = {"cell": Vector2i(4, 4), "path": [Vector2i(6, 4)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0), "맨땅 한 칸 1")
	ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(4, 4), Vector2i(12, 4)))
	a = {"cell": Vector2i(4, 4), "path": [Vector2i(6, 4)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0 / 1.5), "도로에서 도로로 ×1.5 (%.2f)" % a.step_cost)
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(8, 4)), 1.0 / 1.5), "길찾기도 도로 칸을 싸게")
	ClearWork.remove_road(t, Vector2i(8, 4))
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(8, 4)), 1.0), "도로를 지우면 길찾기도 원래대로")


func _test_build_without_roads() -> void:
	var t := _flat()
	_rich(t)
	_check(t.roads.is_empty(), "새 영지: 도로 0칸 (C-131: 시작 흙길 없음)")
	var why: String = t.place_block_reason("house", Vector2i(2, 2))
	_check(why == "" and t.place("house", Vector2i(2, 2)), "도로가 없어도 빈 땅이면 지음 (%s)" % why)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.erase("roads")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.roads.is_empty() and old.place_block_reason("house", Vector2i(16, 2)) == "", "도로 전 저장: 도로를 깔아 주지 않고 그대로 지음")
	ClearWork.lay_roads(t, ClearWork.road_line(Vector2i(16, 2), Vector2i(17, 2)))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.roads.size() == 2, "깔아 둔 도로는 저장 · 불러오기 그대로")


## 낮을 h시간 돌림 (영지민이 걷고 캐고 나름)
func _test_move() -> void:
	var t := _flat()
	_rich(t)
	var rows: PackedStringArray = t.map.rows
	rows[15] = "F" + rows[15].substr(1)  # (0,15) 나무 칸
	t.map.rows = rows
	t.logistics.dirty = true
	t.place("house", Vector2i(0, 0))
	var house: Dictionary = t.buildings[-1]
	t.place("forager_hut", Vector2i(8, 0))
	var lodge: Dictionary = t.buildings[-1]
	_hours(t, 6)
	_check(house.days_left == 0 and lodge.days_left == 0, "오두막 · 채집꾼 오두막 완공")
	var p: Dictionary = t.book.people[0]
	t.book.set_home(p, int(house.uid))
	var seated: bool = t.book.seat(p, int(lodge.uid))
	var hs: Vector2i = TerritoryLogic.building_data(house.id).size
	_check(t.move_block_reason(int(house.uid), Vector2i(16, 16)) == "다른 건물과 겹쳐요", "영주 집 위 = 겹침")
	_check(t.move_block_reason(int(house.uid), lodge.pos) == "다른 건물과 겹쳐요", "다른 건물 위 = 겹침")
	_check(t.move_block_reason(int(house.uid), Vector2i(0, 15 - hs.y + 1)).begins_with("나무 · 돌 · 잔해는 철거 도구로"), "나무 칸 = 철거 도구로 먼저")
	_check(t.move_block_reason(int(house.uid), Vector2i(-2, 6)) == "여기엔 놓을 수 없어요", "지도 밖 = 못 놓음")
	_check(t.move_block_reason(int(house.uid), Vector2i(1, 0)) == "", "자기 자리와 겹쳐도 됨 (한 칸 밀기: %s · 집 %s %s · 채집꾼 오두막 %s)" % [t.move_block_reason(int(house.uid), Vector2i(1, 0)), house.pos, hs, lodge.pos])
	var far := Vector2i(28, 30)
	_check(t.move_block_reason(int(house.uid), far) == "", "도로망과 떨어진 곳도 됨 (도로 조건 없음)")
	t.roads["%d,%d" % [far.x, far.y]] = true
	_check(t.move_block_reason(int(house.uid), far) == TerritoryLogic.ON_ROAD and not t.move_building(int(house.uid), far), "도로 위로는 못 옮김 (C-306)")
	ClearWork.remove_road(t, far)
	var gold: int = t.gold
	var wood: int = t.wood
	var fear: int = t.fear_applied.size()
	_check(t.move_building(int(house.uid), far) and house.pos == far and t.by_uid(int(house.uid)) == house, "옮기기: pos만 바뀜")
	_check(t.gold == gold and t.wood == wood and t.fear_applied.size() == fear, "무료 (비용 0) · 한 번 효과 그대로")
	_check(int(p.home) == int(house.uid) and (not seated or int(p.work) == int(lodge.uid)), "집 · 일터 그대로 (uid: home %s/%s work %s/%s seated %s)" % [p.home, house.uid, p.work, lodge.uid, seated])
	# 일하던 사람: 문 앞에 있었으면 새 문 앞으로 바로
	_hours(t, 1)
	var a: Dictionary = t.logistics.agents.get("p:%d" % p.id, {})
	if not a.is_empty():
		a.path = [] as Array[Vector2i]
		a.cell = t.logistics.door(int(lodge.uid))
		var was: Vector2i = a.cell
		_check(t.move_building(int(lodge.uid), Vector2i(8, 10)) and a.cell == was and t.logistics.startled == [int(p.id)] and t.logistics.action(a).is_empty() and lodge.pos == Vector2i(8, 10),
			"채집꾼 오두막을 옮기면 일하던 사람은 그 자리에서 어리둥절 (「!?」, C-188)")
		t.logistics.tick()
		_check(a.cell == was and not t.logistics.is_walking(a), "잠깐은 안 걸음")
		for i in 60:
			t.logistics.tick()
		_check(a.cell == t.logistics.door(int(lodge.uid)) and a.path.is_empty() and int(a.home) == int(lodge.uid), "그다음 새 문까지 걸어가 다시 일함")
	else:
		_check(false, "옮기기 시험: 채집꾼 오두막에 일하는 사람이 있어야 함")
	# 짓는 중 현장: 진행도 그대로
	t.place("smithy", Vector2i(0, 8))
	var site: Dictionary = t.buildings[-1]
	site.work_min = 3.0
	_check(t.move_building(int(site.uid), Vector2i(0, 18)) and site.work_min == 3.0 and site.days_left > 0 and t.is_build_site(site), "짓는 중 현장도 옮김 · 진행도 그대로")


func _test_move_people_stay() -> void:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_builder = true  # 새 게임처럼 토빈이 건축소 앞에 (C-076)
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), rules))
	var lg: Logistics = t.logistics
	var tobin: Dictionary = {}
	for p: Dictionary in t.book.people:
		if int(p.get("stand", 0)) != 0 and int(p.get("home", 0)) == 0:
			tobin = p
	_check(not tobin.is_empty(), "새 게임: 건축소 앞에 선 토빈")
	if tobin.is_empty():
		return
	var shop: Dictionary = t.by_uid(int(tobin.stand))
	var key: String = "p:%d" % int(tobin.id)
	var old_door: Vector2i = lg.door(int(shop.uid))
	_check(not lg.agents.has(key) and lg.standing_at(int(shop.uid)).has(tobin), "시계가 가기 전: 토빈은 지도를 걷지 않고 건축소 앞에 그려짐")
	var spot: Vector2i = _move_spot(t, int(shop.uid), shop.pos, 4.0, 12.0)
	var shop_was: Vector2i = shop.pos
	_check(spot.x >= 0 and t.move_building(int(shop.uid), spot), "건축소를 옮김 (%s → %s)" % [shop_was, spot])
	var a: Dictionary = lg.agents.get(key, {})
	_check(not a.is_empty() and a.cell == old_door and a.kind == "home" and not a.path.is_empty() and a.path[-1] == lg.door(int(shop.uid)),
		"옮겨도 토빈은 옛 문 자리에 그대로 · 새 문까지 갈 길만 생김")
	# 옮긴 직후 저장 → 불러오기 (C-242)
	var u := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(u.logistics.agents.has(key) and u.logistics.agents[key].cell == a.cell and u.logistics.agents[key].path == a.path, "옮긴 직후 저장 → 불러오기: 자리 · 길 그대로")
	# 걷던 사람의 길만 바뀜: 그리는 자리가 그대로
	lg.walk_tick()
	var before: Vector2 = lg.draw_pos(a, 0.0)
	var spot2: Vector2i = _move_spot(t, int(shop.uid), shop.pos, 3.0, 10.0)
	t.move_building(int(shop.uid), spot2)
	_check(lg.agents.has(key) and lg.draw_pos(a, 0.0).is_equal_approx(before) and a.path[-1] == lg.door(int(shop.uid)), "걷는 중에 또 옮겨도 그 자리에서 방향만 바꿈 (%s → %s)" % [before, lg.draw_pos(a, 0.0)])
	# 저녁 어리둥절 (daze)도 walk_tick이 줄임
	a.daze = 2
	var at: Vector2i = a.cell
	lg.walk_tick()
	lg.walk_tick()
	_check(a.cell == at and int(a.daze) == 0, "어리둥절한 동안은 저녁에도 안 걸음")
	var last: Vector2i = a.cell
	var left: int = 99  # 빠지기 바로 전에 남은 칸 (한 번에 두 칸쯤 걸음)
	for i in 300:
		if not lg.agents.has(key):
			break
		last = lg.agents[key].cell
		left = (lg.agents[key].path as Array).size() if (lg.agents[key].path as Array).is_empty() or lg.agents[key].path[-1] == lg.door(int(shop.uid)) else 99
		lg.walk_tick()
	_check(not lg.agents.has(key) and left <= 2, "새 건축소 앞까지 걸어간 뒤 지도에서 빠짐 (%s)" % last)
	# 집: 집 앞 사람은 남고, 안에서 자는 사람은 걷지 않음
	var g := _flat()  # 막힌 데 없는 평지에서 (길이 아예 없으면 바로 새 문 앞에 서는 것이 규칙)
	g.residents = 0
	g.book.people.clear()
	var hut := _hut(g, "hovel", Vector2i(4, 4))
	var home_id: int = int(hut.uid)
	var dweller: Dictionary = g.book.add_new(1, "migrant")[0]
	dweller.home = home_id
	var sleeper: Dictionary = g.book.add_new(1, "migrant")[0]
	sleeper.home = home_id
	sleeper.shift = "rest"
	var outside: Array[Dictionary] = g.logistics.standing_at(home_id)
	var door_was: Vector2i = g.logistics.door(home_id)
	_check(g.move_building(home_id, Vector2i(10, 4)) and outside.has(dweller) and not outside.has(sleeper)
		and g.logistics.agents.has("p:%d" % int(dweller.id)) and g.logistics.agents["p:%d" % int(dweller.id)].cell == door_was
		and not g.logistics.agents.has("p:%d" % int(sleeper.id)), "집을 옮김: 집 앞 사람은 옛 문에 · 안에서 자는 사람은 걷지 않음")
	# 짓는 중 현장: 건축공이 새 현장까지 걸어가는 동안 진행 없음
	var f := _flat()
	_rich(f)
	f.food = 999
	var carp := _hut(f, "carpenter", Vector2i(4, 4))
	var builder: Dictionary = f.book.people[0]
	for q in f.book.people:
		q.fatigue = 0
		f.book.unseat(q)
	f.book.seat(builder, int(carp.uid))
	f.place("smithy", Vector2i(10, 4))
	var site: Dictionary = f.buildings[-1]
	var bk: String = "p:%d" % int(builder.id)
	for i in 200:
		f.logistics.tick()
		if f.logistics.agents.has(bk) and String(f.logistics.agents[bk].task.get("type", "")) == "build" and float(site.work_min) > 0.0 and f.logistics.agents[bk].path.is_empty():
			break
	var ba: Dictionary = f.logistics.agents.get(bk, {})
	_check(not ba.is_empty() and float(site.work_min) > 0.0, "건축공이 현장에서 짓는 중 (%.1f분)" % float(site.work_min))
	var sspot: Vector2i = _move_spot(f, int(site.uid), site.pos, 8.0, 16.0)
	var progress: float = float(site.work_min)
	_check(f.move_building(int(site.uid), sspot) and not ba.path.is_empty() and f.logistics.startled.has(int(builder.id)), "현장을 옮기면 건축공도 「!?」 → 새 현장으로 걸어감")
	f.logistics.tick()
	_check(is_equal_approx(float(site.work_min), progress), "걷는 동안은 진행이 안 오름")
	var arrived: bool = false
	for i in 200:
		f.logistics.tick()
		if ba.path.is_empty():
			arrived = true
			break
		if not is_equal_approx(float(site.work_min), progress):
			break
	_check(arrived and (f.logistics._site_spots(site).has(ba.cell) or ba.cell == f.logistics.door(int(site.uid))), "새 현장 둘레에 닿음 (%s · 현장 %s)" % [ba.cell, site.pos])
	for i in 5:
		f.logistics.tick()
	_check(float(site.work_min) > progress or not f.is_build_site(site), "닿은 뒤 다시 지음 (%.1f → %.1f)" % [progress, float(site.work_min)])


## C-305: 숨긴 다섯 · 불러올 때 셋을 거두고 재료 전부 · 두 번 안 돌려줌 · 방어 시설 안내
func _test_hidden_buildings() -> void:
	_check(["veil_tower", "school", "mana_plant", "stable", "alchemy_lab"].all(func(id: String) -> bool: return TerritoryLogic.build_hidden(id)) and not ["watchtower", "fence", "torch_pillar"].any(func(id: String) -> bool: return TerritoryLogic.build_hidden(id)), "뺀 건물 · 2막 건물은 숨김, 망루 · 울타리 · 빗물통은 보임")


func _test_walled_start() -> void:
	var map: TerritoryMapData = load("res://data/territory/home_ruins.tres")
	var t := _open(TerritoryLogic.new(map, load("res://data/territory/rules.tres")))
	var home: Rect2i = map.castle_rect()
	var mid := Vector2(map.size()) / 2.0
	_check(Vector2(home.get_center()).distance_to(mid) <= 2.0, "영주 집이 지도 한가운데 (%s, 지도 %s)" % [home, map.size()])
	_check(not t.buildings.any(func(x: Dictionary) -> bool: return x.id == "storehouse"), "시작 창고 없음 (C-063)")
	for id: String in ["carpenter"]:
		var b: Dictionary = {}
		for x in t.buildings:
			if x.id == id:
				b = x
		var rect := Rect2i(b.pos, TerritoryLogic.building_data(id).size)
		var gap: int = maxi(rect.position.x - home.end.x, home.position.x - rect.end.x)
		_check(not b.is_empty() and gap >= 3, "%s가 영주 집과 %d칸 떨어짐 (3칸 이상)" % [id, gap])


## C-063: 새 게임 06:00 = 건축소 칸에 첫 건축공 토빈 한 명 (노숙 · 포만 70 · 건축 ★2), 1일 면접 떠돌이 3명 → 4명
func _test_start_builder() -> void:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_builder = true
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), rules))
	var shop: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "carpenter").front()
	_check(t.buildings.size() == 1 and t.logistics.capacity("wood") == 40 and t.logistics.capacity("stone") == 40, "건물은 건축소 하나 (영주 집은 지도) · 상한 = 영주 집 기본 40")
	_check(t.residents == 1, "06:00 영지민 1명 (%d)" % t.residents)
	var p: Dictionary = t.book.people[0]
	_check(p.name == "토빈" and p.gender == "m" and int(p.skills.get("build", 0)) == 2 and p.skills.size() == 1, "토빈 · 남 · 건축 ★2 하나 (%s %s)" % [p.name, p.skills])
	_check(int(p.get("work_pref", 0)) == 0 and t.book.sent_to(shop.uid).is_empty() and int(p.stand) == int(shop.uid), "06:00 토빈은 건축소 앞에 서 있음 (칸은 빔, C-076)")
	_check(t.life.person_cell(p) == Vector2(t.logistics.door(int(shop.uid))), "서 있는 자리 = 건축소 문 앞")
	_check(int(p.home) == 0 and int(p.satiety) == 70 and int(p.fatigue) == 0 and int(p.blood_vol) == 85 and p.taste == "thin" and String(p.get("quote", "")) != "",
		"노숙 · 포만 70 · 피로 0 · 혈액량 85 · 묽은 피 · 한마디")
	_check(t.book.seat(p, int(shop.uid)) and t.builders() == 1, "건축소 칸에 앉히면 건축공 1명")
	# C-076: 1일 떠돌이는 아침엔 안 옴 → [안내 받기] 벌목장 놓기 · [혼자 하기] 첫 완공 또는 10:00
	_check(t.gate.open_today().is_empty() and t.gate.wanderers_waiting and not t.gate.pending(), "06:00 갈림길은 비어 있음 (떠돌이는 아직)")
	t.guide_on = true
	t.minute = 300
	_check(not t.wanderers_ready(), "[안내 받기]: 10:00이 지나도 벌목장 전엔 안 옴")
	t.minute = 0
	var free: Vector2i = Vector2i.ZERO
	for y in t.map.size().y:
		for x in t.map.size().x:
			if free == Vector2i.ZERO and t.place_block_reason("lumber_yard", Vector2i(x, y)) == "":
				free = Vector2i(x, y)
	_check(t.place("lumber_yard", free), "시작 자원으로 벌목장 놓기 (%s)" % free)
	_check(t.wanderers_ready(), "[안내 받기]: 벌목장을 놓는 순간 (완공 전) 떠돌이가 올 때")
	t.guide_on = false
	_check(not t.wanderers_ready(), "[혼자 하기]: 놓기만 해선 안 옴 (첫 완공 또는 10:00)")
	t.minute = t.rules.wanderers_minute
	_check(t.wanderers_ready(), "[혼자 하기]: 10:00이면 옴")
	t.minute = 0
	for b in t.buildings:
		if b.id == "lumber_yard":
			b.days_left = 0
	_check(t.wanderers_ready(), "[혼자 하기]: 첫 건물 완공이면 10:00 전에도 옴")
	t.rules.late_applicant = true
	t.first_days = true
	t.minute = t.rules.late_applicant_minute
	var dummy: Array[String] = []
	t._first_day_scenes(dummy)
	_check(not t.late_done, "14:00 늦은 지원자: 첫 면접 전이면 기다림")
	_check(t.gate.arrive_wanderers() and not t.gate.arrive_wanderers(), "떠돌이 도착은 한 번만")
	var cards: Array[Dictionary] = t.gate.open_today()
	var names: Array = cards.map(func(a: Dictionary) -> String: return String(a.person.name))
	_check(names == ["한스", "그레타", "엘시"] and t.gate.first_interview_pending(), "1일 면접 떠돌이 3명은 그대로 (토빈은 면접에 안 나옴) (%s)" % [names])
	var copy0 := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(not copy0.gate.wanderers_waiting and copy0.gate.applicants.size() == 3, "저장 · 불러오기: 와 있는 떠돌이 그대로")
	t.gate.accept_wanderers()
	_check(t.residents == 4 and not t.gate.first_interview_pending(), "면접 뒤 영지민 4명 (%d)" % t.residents)
	t._first_day_scenes(dummy)
	_check(t.late_done and t.gate.applicants.size() == 1, "첫 면접 뒤 → 늦은 지원자 (C-076)")
	t.rules.late_applicant = false
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.people.any(func(q: Dictionary) -> bool: return q.name == "토빈" and String(q.get("quote", "")) != ""), "저장 · 불러오기 뒤에도 토빈 · 한마디")


func _plots(t: TerritoryLogic) -> Array:
	return t.map.ruins.filter(func(r: Dictionary) -> bool: return r.get("plot", false))


## 저장을 거쳐 다시 엶. old = 집터가 장식이던 때의 저장 (plots 표시 · 치운 집터 없음)
func _reopen(t: TerritoryLogic, old: bool, agent_at: Vector2i = Vector2i(-1, -1)) -> TerritoryLogic:
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	if old:
		d.erase("plots")
		d.cleared_ruins = (d.cleared_ruins as Array).filter(func(id: String) -> bool: return not id.begins_with("plot_"))
	if agent_at.x >= 0:
		for a: Dictionary in d.logistics.agents:
			a.cell = [agent_at.x, agent_at.y]
			a.path = []
	return TerritoryLogic.from_dict(load("res://data/territory/home_ruins.tres"), t.rules, d)


func _test_plots() -> void:
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), _rules2()))
	var plots: Array = _plots(t)
	_check(plots.size() == 4 and plots.all(func(r: Dictionary) -> bool: return r.name == "헐린 집터"), "새 게임: 1단계 땅에 헐린 집터 4곳")
	var solid: bool = true
	var blocked: bool = true
	var no_road: bool = true
	for r: Dictionary in plots:
		var rect: Rect2i = ClearWork.ruin_rect(t, r)
		solid = solid and rect.size == Vector2i(5, 4)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var c := Vector2i(x, y)
				solid = solid and t.ground(c) == "X" and not t.logistics.walkable(c)
				blocked = blocked and t.place_block_reason("hovel", c) != ""
				no_road = no_road and not ClearWork.can_road(t, c)
	_check(solid, "집터 5×4칸 모두 폐허 칸이고 못 지나감")
	_check(blocked and no_road, "집터 위에는 못 짓고 도로도 못 깖")
	var shop: Dictionary = t.buildings[0]
	var was: Vector2i = shop.pos
	_check(not t.move_building(int(shop.uid), Vector2i(57, 24)) and shop.pos == was, "집터 위로 건물을 못 옮김")
	# 감찰: 집터는 치우든 말든 점수가 같음
	var seen: int = int(t.audit.village_seen().minus.get("무너진 폐허", 0))
	_check(seen == t.map.ruins.size() - 4, "감찰은 진짜 잔해만 셈 (%d)" % seen)
	# 날이 지나도 안 사라짐
	t.day = 10
	_check(_plots(_reopen(t, false)).all(func(r: Dictionary) -> bool: return t.ground(Vector2i(r.x, r.y)) == "X"), "10일이 되어도 안 치운 집터는 남아 있음")
	t.day = 1
	# 치우기: 표시 → 건축공 90분 → 나무 4 · 돌 2 → 빈 땅
	t.book.set_job(t.book.people[0], "build")
	var spot := Vector2i(33, 36)
	_check(t.demolish_cell(spot + Vector2i(4, 3)) == "치울 곳으로 표시" and t.clear_jobs.size() == 1 and float(t.clear_jobs[0].min) == 90.0, "오른쪽 아래 끝 칸을 눌러도 집터 하나, 90분")
	_check(ClearWork.clear_cells(t, t.clear_jobs[0]).size() == 20, "치울 곳 테두리 = 20칸")
	var wood: int = t.wood
	var stone: int = t.stone
	t.take_events()
	for i in 600:
		if t.clear_jobs.is_empty():
			break
		t.work_until(t.minute + 1)
	_check(t.cleared_ruins.has("plot_2") and t.wood == wood + 4 and t.stone == stone + 2, "건축공이 와서 치움: 나무 +4 · 돌 +2 (%d → %d, %d → %d)" % [wood, t.wood, stone, t.stone])
	_check(t.take_events().has("헐린 집터를 치웠습니다: 나무 +4, 돌 +2"), "사건 기록: 헐린 집터를 치웠습니다")
	_check(int(t.audit.village_seen().minus.get("무너진 폐허", 0)) == seen, "집터를 치워도 감찰의 무너진 폐허 수는 그대로")
	_check(t.logistics.walkable(spot) and t.place_block_reason("hovel", spot) == "", "치운 자리는 지나가고 지을 수 있음")
	# 저장
	var now: TerritoryLogic = _reopen(t, false)
	_check(now.cleared_ruins.has("plot_2") and now.ground(spot) == "." and now.ground(Vector2i(57, 24)) == "X", "저장: 치운 집터는 치운 채, 나머지는 남은 채")
	# 옛 저장 (집터가 장식이던 때)
	_rich(t)
	_check(t.place("hovel", spot), "치운 자리에 움막 놓기")
	t.roads["56,39"] = "dirt"
	var wood_old: int = t.wood
	var old: TerritoryLogic = _reopen(t, true)
	_check(old.cleared_ruins.has("plot_2") and not old.building_at(spot).is_empty() and old.wood == wood_old, "옛 저장: 집터 위 건물은 그대로 · 그 집터만 치워짐 · 보상 없음")
	_check(old.cleared_ruins.has("plot_3") and ClearWork.is_road(old, Vector2i(56, 39)), "옛 저장: 도로가 지나던 집터도 치운 것으로")
	_check(old.cleared_ruins.has("plot_4") and not old.cleared_ruins.has("plot_1") and old.ground(Vector2i(57, 24)) == "X", "옛 저장: 안 보이던 plot_4는 없고, 보이던 plot_1은 남음")
	var fresh := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), _rules2()))
	fresh.work_until(30)
	fresh.day = 6
	var six: TerritoryLogic = _reopen(fresh, true)
	_check(six.cleared_ruins.has("plot_1") and six.cleared_ruins.has("plot_2") and not six.cleared_ruins.has("plot_3"), "6일의 옛 저장: 이미 사라진 plot_1 · plot_2는 없고 plot_3은 남음")
	# 집터 위를 걷던 사람: 불러온 뒤 갇히지 않음
	fresh.day = 1
	var walk: TerritoryLogic = _reopen(fresh, true, Vector2i(59, 26))
	var people: int = walk.logistics.agents.size()
	walk.work_until(walk.minute + 240)
	_check(people > 0 and walk.logistics.agents.values().all(func(a: Dictionary) -> bool: return not ClearWork.ruin_rect(walk, walk.map.ruin("plot_1")).has_point(a.cell)), "집터 칸에 있던 영지민 %d명이 불러온 뒤 빠져나옴" % people)


func _test_ruins() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.rng.seed = 5
	t.book.set_job(t.book.people[1], "build")  # 그레타도 건축 → 건축 2명
	t.plank = 10  # 오두막 비용 (C-021)
	_check(m.ruins.size() == 2 and m.ruin("cellar").is_empty() and m.ruins.all(func(r: Dictionary) -> bool: return r.name == "폐허"), "폐허 2곳 (이름 없이 「폐허」), 영주 집 지하실 뒤지기 없음")
	_check(t.ground(Vector2i(8, 18)) == "X" and ClearWork.ruin_at(t, Vector2i(10, 20)).id == "ruin_house_a", "폐허 칸은 X, 2×2 전체가 폐허")
	_check(TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return d.id == "well") and TerritoryLogic.building_data("castle_gate").unlock_stage == 3,
		"우물은 새로 지을 수 있음 (C-020), 바리케이드는 방어 시설 3단계 (C-057)")
	_check(t.place_block_reason("house", Vector2i(8, 18)).begins_with("빈 땅이 아님"), "폐허 위에는 새로 못 지음")
	# C-059: 잔해 철거 클릭 한 번 → 보상 + 재료가 바로 자원에, 폐허는 치워져 빈 땅
	var wood: int = t.wood
	var line: String = ClearWork.clear_cell_now(t, Vector2i(28, 28))
	_check(line.begins_with("잔해를 치웠습니다") and t.cleared_ruins.has("ruin_house_b") and t.ground(Vector2i(26, 26)) != "X" and ClearWork.ruin_at(t, Vector2i(28, 28)).is_empty(),
		"주거지 잔해 철거 → 바로 치워져 빈 땅 (%s)" % line)
	_check(t.wood >= wood + 4, "재료 나무 4 · 돌 2도 바로 자원에 (나무 %d → %d)" % [wood, t.wood])
	_check(ClearWork.searches_left(t, "ruin_house_b") == 0 and t.place_block_reason("hovel", Vector2i(26, 26)) == "", "치운 자리는 다시 못 치우고, 새로 지을 수 있음")
	var gold2: int = t.gold
	ClearWork.clear_cell_now(t, Vector2i(8, 18))
	_check(t.gold >= gold2 + 10 and t.available("steel") >= 2 and t.cleared_ruins.has("ruin_house_a"), "다른 잔해: 금화 10 · 강철 2, 치워짐 (%d → %d, 강철 %d)" % [gold2, t.gold, t.available("steel")])
	# 우물: 새로 짓기 (C-038: 폐허 수리 없음), 행복 +5 (C-109: 둘레 효과 없음)
	_rich(t)
	_check(t.place("well", Vector2i(24, 22)), "우물 새로 짓기")
	_deliver(t)
	t.advance_day()
	_check(t.count_built("well") == 1 and not t.rules.mood_values.has("well"), "우물 완공 (둘레 집 기분 규칙 없음, C-109)")
	_check(t.place("canteen", Vector2i(22, 30)), "식당 주문 (우물 옆)")
	_deliver(t)
	t.advance_day()
	var canteen: Dictionary = t.buildings[-1]
	t.book.people[0].fatigue = 0  # 시작 집이 없어 (2026-12-09) 며칠 노숙하며 지침 → 이 테스트는 우물 옆 효율만 봄
	t.book.set_job(t.book.people[0], "owner", canteen.uid)
	_check(is_equal_approx(t.efficiency(canteen), 1.0), "우물 옆 식당도 효율 100%% (C-109, %.2f)" % t.efficiency(canteen))
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.cleared_ruins.has("ruin_house_b") and t2.ground(Vector2i(26, 26)) != "X", "저장: 치운 폐허")
	# 런: 소모품은 소지품으로
	var run := _field_run()
	run.territory = _open(TerritoryLogic.new(m, t.rules))
	ClearWork.clear_cell_now(run.territory, Vector2i(28, 28))
	run.run_day()
	_check(run.inventory.get("potion_small", 0) >= 1 and not run.territory.items.has("potion_small"), "잔해에서 나온 회복약은 소지품으로")


func _test_yard() -> void:
	var t := TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), load("res://data/territory/rules.tres"))
	t.day = 10
	_check(t.stage == 1 and FallenLand.yard(t) == null, "1단계는 10일이어도 광장 없음")
	t.stage = 2
	_check(FallenLand.yard(t) != null, "2단계는 광장 있음")
	_check(FallenLand.yard_alpha({}) == 1.0 and FallenLand.yard_alpha({"from": 1, "house": 0.0}) == 0.0 and FallenLand.yard_alpha({"from": 1, "house": 0.7}) == 0.0
		and is_equal_approx(FallenLand.yard_alpha({"from": 1, "house": 0.85}), 0.5) and FallenLand.yard_alpha({"from": 1, "house": 1.0}) == 1.0 and FallenLand.yard_alpha({"from": 2, "house": 0.0}) == 1.0,
		"승급 연출: 성이 7할 지어진 뒤부터 서서히 · 2 → 3단계는 처음부터 보임")


func _test_ranges() -> void:
	var t := _flat()
	t.food = 999
	var house := _built(t, "house", Vector2i(0, 0))
	_built(t, "canteen", Vector2i(6, 0))
	t.residents = 10
	_plain(t)
	t.book.assign_homes()
	var p: Dictionary = t.book.people[0]
	_check(p.home == house.uid, "주거지가 생기면 성에서 주거지로 이사")
	_check(not t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return String(r.text).contains("식당")), "식당 옆 집도 기분 이유에 식당 줄 없음 (C-109)")
	var g := _flat()
	g.food = 999
	_built(g, "house", Vector2i(0, 0))
	g.residents = 10
	_plain(g)
	_rich(g)
	g.place("gallows", Vector2i(6, 0))
	g.advance_day()
	var q: Dictionary = g.book.people[0]
	var after_gallows: int = g.rule_scale
	_check(g.fear_applied.size() == 1 and after_gallows <= -6 and not g.book.mood_reasons(q).any(func(r: Dictionary) -> bool: return String(r.text).contains("교수대")),
		"교수대 완공: 저울 −10 (그날 새벽 이동 포함 %d), 옆 집 기분은 그대로 (C-109, C-157)" % after_gallows)
	g.advance_day()
	_check(g.rule_scale >= after_gallows and g.rule_scale <= after_gallows + 3, "저울은 한 번만 (하루 이동만 %d → %d)" % [after_gallows, g.rule_scale])
	var before_demolish: int = g.rule_scale
	g.demolish(g.buildings[-1].uid)
	_check(g.rule_scale == before_demolish + 10, "교수대 철거: 저울 +10")


func _test_save() -> void:
	var t := _flat()
	_built(t, "house", Vector2i(0, 0))
	t.cleared["3,3"] = true
	t.items["hide"] = 2
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.buildings.size() == 2 and copy.buildings[-1].pos == Vector2i(0, 0) and copy.cleared.has("3,3") and copy.items.hide == 2,
		"저장 → 불러오기 (JSON)")


## C-233: 장비 데이터는 한 번만 읽고 기억 (같은 객체)
func _test_kept_data() -> void:
	_check(GearRack.gear_data({"id": "bat_brooch"}) != null and GearRack.gear_data({"id": "bat_brooch"}) == GearRack.gear_data({"id": "bat_brooch"}), "장비 데이터도 같은 객체")


## C-012: 그림 자리는 칸 사이를 같은 속도로 미끄러지고, 분이 끝나면 로직 칸과 딱 맞음 (로직은 그대로)
func _test_smooth_agents() -> void:
	var t := _flat()
	var lg: Logistics = t.logistics
	var path: Array[Vector2i] = [Vector2i(6, 5), Vector2i(7, 6), Vector2i(8, 6), Vector2i(9, 6)]
	var a: Dictionary = {"key": "test", "cell": Vector2i(5, 5), "path": path, "carry_n": 0, "step": 0.0, "step_cost": 0.0}
	lg._next_step(a)
	var start: Vector2 = lg.draw_pos(a, 0.0)
	_check(start == Vector2(5.5, 5.5), "0분: 지금 칸 가운데 (%s)" % start)
	var half: Vector2 = lg.draw_pos(a, 0.5)
	var full: Vector2 = lg.draw_pos(a, 1.0)
	_check(half.distance_to(start) > 0.01 and half.distance_to(full) > 0.01, "반 분: 칸 사이 (%s)" % half)
	# 1분을 실제로 걸으면 그 자리가 frac=1 자리와 같음 (분이 바뀔 때 튀지 않음)
	var b: Dictionary = a.duplicate(true)
	lg._move(b)
	var after: Vector2 = lg.draw_pos(b, 0.0)
	_check(after.distance_to(full) < 0.001, "1분 뒤 로직 자리 = 보간 끝 자리 (%s · %s)" % [after, full])
	# 같은 속도: 프레임마다 움직인 거리가 고름 (대각선 칸 포함 — 1분에 3칸 넘게 가도록 빠르게)
	var walk_was: float = t.rules.walk_minutes
	t.rules.walk_minutes = 0.25
	var steps: Array[float] = []
	var prev: Vector2 = start
	for i in range(1, 101):
		var p: Vector2 = lg.draw_pos(a, i / 100.0)
		steps.append(p.distance_to(prev))
		prev = p
	_check(prev.distance_to(Vector2(8.5, 6.5)) < 0.01 or prev.x > 8.0, "빠르게 하면 대각선 칸을 지나감 (%s)" % prev)
	_check(steps.max() - steps.min() < steps.max() * 0.1, "대각선도 같은 속도 (한 조각 %.3f ~ %.3f)" % [steps.min(), steps.max()])
	t.rules.walk_minutes = walk_was


func _test_territory_reasons() -> void:
	var t := _flat()
	t.day = t.rules.reason_cough_day
	_check(not t.reasons.cough_due(t.day), "우물 옆 기침은 1막에서 쉼")
	var act: TerritoryRules = load("res://data/territory/rules.tres")  # 2막 몫: 이 검사에서만 켬
	act.act1_off = PackedStringArray()
	_check(t.reasons.cough_due(t.day) and not t.reasons.cough_due(t.day - 1), "우물 옆 기침은 6일")
	_check(t.reasons.cough_auto() == "", "치료소가 없으면 고르기")
	t.reasons.choose_cough("ignore")
	_check(not t.reasons.cough_due(t.day) and t.book.people[0].memories.any(func(mm: Dictionary) -> bool: return int(mm.value) == -t.rules.reason_cough_mood), "무시한다: 기분 −3")
	var c := _flat()
	c.reasons.choose_cough("clinic")
	c.buildings.append({"uid": 9901, "id": "herb_hut", "pos": Vector2i(80, 80), "level": 1, "days_left": 0})
	var lines: Array[String] = []
	c.reasons.check_clinic_built(lines)
	_check(c.reasons.cough == "built" and lines.size() == 1 and c.book.people[0].memories.any(func(mm: Dictionary) -> bool: return String(mm.text) == "치료소가 생겼다"), "서두른 치료소가 완공되면 기분 +3")
	var h := _flat()
	h.buildings.append({"uid": 9902, "id": "herb_hut", "pos": Vector2i(80, 80), "level": 1, "days_left": 0})
	_check(h.reasons.cough_auto().contains("다행히 치료소"), "이미 치료소가 있으면 기분 +2")
	# 큰길 봉쇄
	var mk := _flat()
	_hut(mk, "shop", _spot_near(mk, "shop", Vector2i.ZERO))
	var md: int = mk.rules.market_days[1]
	mk.day = md
	var ml: Array[String] = []
	mk.reasons.start_day(md, ml)
	_check(mk.shop.festival_today() and mk.reasons.blockade == "", "⚑ 전엔 장날 그대로")
	mk.reasons.baron_seen = true
	mk.reasons.start_day(md, ml)
	_check(mk.reasons.blockade == "on" and not mk.shop.festival_today() and ml.any(func(l: String) -> bool: return l.contains("큰길을 막았")) and mk.reasons.road_todo().contains("검문소 대장"), "⚑ 뒤 첫 장날: 봉쇄 · 할 일 「큰길 열기」")
	_check(mk.reasons.open_road(md + 3) != "" and mk.reasons.road_todo() == "", "남작군을 밀어냄 → 길 열림")
	mk.day = md + 3
	ml.clear()
	mk.reasons.start_day(mk.day, ml)
	_check(mk.shop.festival_today() and mk.reasons.blockade == "done" and ml.any(func(l: String) -> bool: return l.contains("임시 장날")), "다음 날 임시 장날")
	mk.day = mk.rules.market_days[2]
	_check(mk.shop.festival_today(), "다음 장날은 그대로")
	# 유품
	var s := _flat()
	s.reasons.on_stage(2)
	s.reasons.on_stage(2)
	s.reasons.on_stage(5)
	_check(s.reasons.relic_queue.size() == 1 and s.reasons.relic_queue[0] == 2 and ResourceLoader.exists("res://data/scenes/%s.tres" % ReasonEvents.RELICS[2]) and ResourceLoader.exists("res://data/scenes/relic_sword.tres") and ResourceLoader.exists("res://data/scenes/relic_diary_last.tres"), "영주 집 2레벨 → 어머니의 일기 (한 번)")
	s.reasons.advise_defense()
	var copy := ReasonEvents.new(s)
	copy.load_dict(JSON.parse_string(JSON.stringify(mk.reasons.to_dict())))
	_check(copy.blockade == "done" and copy.baron_seen and s.reasons.defense_advice == "due", "저장 · 방어 권유")


## 1일 [혼자 하기]: 움막이 완공되면 떠돌이 셋이 갈림길에 옴 → 받으면 움막 하나에 한 명 (C-188), 나머지는 노숙이지만 자동 대상
func _test_wanderers_home() -> void:
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	t.guide_on = false
	var hut: Dictionary = _put_building(t, "hovel", Vector2i(0, 8))  # 움막 완공
	_check(t.wanderers_ready() and t.gate.arrive_wanderers(), "움막 완공 → 떠돌이가 갈림길에 옴")
	t.gate.accept_wanderers()
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var elsie: Dictionary = t.book.people[2]
	_check(t.book.residents_of(int(hut.uid)).size() == 1 and int(hans.home) + int(greta.home) == int(hut.uid), "움막은 1인용: 한스 · 그레타 중 한 명만 바로 (%d, %d)" % [hans.home, greta.home])
	_check(int(elsie.home) == 0 and int(elsie.get("home_pref", 0)) == 0, "엘시는 빈 침대가 없어 노숙 · 「집 없이」가 아니라 자동 대상 (pref %d)" % int(elsie.get("home_pref", 0)))
	var hut2: Dictionary = _put_building(t, "hovel", Vector2i(4, 8))  # 다음 움막
	_put_building(t, "hovel", Vector2i(12, 8))
	_check(t.book.homeless().is_empty() and t.book.residents_of(int(hut2.uid)).size() == 1, "움막을 두 채 더 지으면 그날 바로 모두 들어감")
	# 1일 면접 한 명씩: 기본값(AUTO_HOME)은 빈 침대, 직접 「집 없이」(0)만 그날 자동에서 빠짐
	_put_building(t, "house", Vector2i(16, 8))
	t.gate.applicants.append(t.gate._make_normal("m"))
	t.gate.applicants.append(t.gate._make_normal("f"))
	var expect: int = t.gate.default_home(t.gate.applicants[0])
	t.gate.accept(0)
	var a: Dictionary = t.book.people[-1]
	_check(expect != 0 and int(a.home) == expect, "한 명씩 받기 기본값 → default_home 빈 침대 (%d)" % int(a.home))
	t.gate.accept(0, 0)
	var b: Dictionary = t.book.people[-1]
	t.book.assign_homes()
	_check(int(b.home) == 0 and int(b.home_pref) == -1, "직접 「집 없이」 → 빈자리가 있어도 그날은 노숙")
