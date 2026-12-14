extends SceneTree
## 화면 없이 영지 로직만 확인하는 테스트 (territory.md, buildings.md 7장, resources.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_territory_logic.gd

var _failures: int = 0
var _rules_keep: TerritoryRules  # 캐시가 풀리면 load가 새로 읽어 build_needs_road가 다시 켜짐 → 붙잡아 둠


func _init() -> void:
	RunState.hunt_on = true  # C-037: 사냥 규칙까지 확인 (꺼 둔 상태는 _test_hunt_off)
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.build_needs_road = false  # 도로 연결 규칙 (C-052)은 _test_road_network에서만
	_run("C-037: 밤 사냥 꺼 둠", _test_hunt_off)
	_run("C-039: 근무 시간", _test_work_hours)
	_run("C-040: 도로", _test_roads)
	_run("C-044: 복지 · 장식 · 기념물", _test_welfare)
	_run("영지민 혼잣말 말풍선", _test_chatter)
	_run("C-034: 빈 시간 채우기 (모닥불 그날 고름 · ♥? → 같은 집 → 아이 · 바람 · 눈빛 · 서재)", _test_life)
	_run("본 분지·시작 상태", _test_start)
	_run("개간", _test_clear)
	_run("건설·일꾼·완공", _test_build)
	_run("생산: 징세소·사냥막·병원", _test_production)
	_run("동료 배치·효율", _test_efficiency)
	_run("음식·행복·주민", _test_food_and_people)
	_run("C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고", _test_kitchen)
	_run("C-027: 1일 첫 텃밭 4시간 · 지붕 · 늦은 지원자 · 처음 빈 땅", _test_first_minutes)
	_run("C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤", _test_lord_hunger)
	_run("C-033: 면접 인원 (기본 · 빈 침대 · 포만)", _test_gate_count)
	_run("교수대·식당 범위", _test_ranges)
	_run("피로", _test_fatigue)
	_run("저장", _test_save)
	_run("런 연결: 밤 전리품 → 영지, 피로, 리라·핀치", _test_run_link)
	_run("업그레이드·생산 증가", _test_upgrade)
	_run("채집 구역·일꾼 나눔", _test_gather)
	_run("C-052: 농가 밭 · 젖은 땅", _test_fields)
	_run("C-054: 영지민 성장 · 장인 · 명품 · 설계도", _test_artisans)
	_run("밤 보너스 → 전투·런", _test_night_bonuses)
	_run("장비: 장착·능력치", _test_gear_equip)
	_run("장비: 대장간 제작·강화·속성", _test_gear_smithy)
	_run("C-056: 동료 방향 · 완성 보너스 · 특기 · 영주 카드 다듬기 · 장신구", _test_growth_paths)
	_run("폐허: 잔해 뒤지기 → 치움 · 우물 (C-038)", _test_ruins)
	_run("세바스의 할 일·지침·충성", _test_todos)
	_run("하루 흐름: 새벽 보고·쉬기", _test_day_flow)
	_run("영지민: 한 명씩·기분 이유·평균·일자리·떠남", _test_residents)
	_run("벌목장: 1단계 · 영지민 일손이 있어야 돌아감", _test_lumber_yard)
	_run("건설 시간: 10초 · 붙는 사람 수 (C-020 ③-2)", _test_build_time)
	_run("아이: 짝 · 출산 · 상한 · 7일 뒤 어른 (C-020 ⑤)", _test_children)
	_run("새 건물: 텃밭 · 낚시터 · 과일 덤불 (C-020 ⑦)", _test_new_food)
	_run("영지민 낮·밤 근무·수면", _test_shifts)
	_run("영지민: 헌혈 정책·빼기·우선", _test_donation)
	_run("지하 감옥: 포로·심문·몸값·처형·탈옥", _test_prison)
	_run("알현: 청원·답", _test_audience)
	_run("장날: 사기·팔기·노예", _test_market)
	#_run("피의 서약: 구울·혈족", _test_oath)  # C-022: 구울 · 혈족 · 피의 서약 꺼 둠
	_run("뱀파이어 식사 · 포로 잡기 (런)", _test_meal_and_capture)
	_run("낮 시계: 한 시간마다 생산·공사·수면 (R-09)", _test_hours)
	_run("C-005: 집 직접 배정 · 기분 미리보기", _test_home_pref)
	_run("C-005·C-006: 경고 묶음 · 오늘의 목표", _test_goal_hint)
	_run("C-006: 일손·일꾼 [−][+] · 산출 예상", _test_job_buttons)
	_run("C-020: 1~3일 할 일을 모두 끝낼 수 있음", _test_early_days)
	_run("C-009: 보관 칸 · 운반 · 더미 · 꽉 참 · 저장", _test_logistics)
	_run("C-009: 일손이 만들고 직접 나름 · 출고 칸", _test_hauling_hands)
	_run("C-010: 256×256 한 장 · 구역 · 철광맥 · 옛 저장", _test_big_map)
	#_run("C-011: 뱀파이어 건물 · 유지비 · 이름 바꾸기", _test_vampire_buildings)  # C-022: 뱀파이어 건물 없앰
	#_run("C-011: 관 안치소 · 준비물 · 박쥐 정찰 (런)", _test_vampire_run)  # C-022
	_run("C-012: 영지민 걷기 보간 (칸 사이를 같은 속도로)", _test_smooth_agents)
	#_run("C-014: 피의 목욕탕 · 혈족 기분", _test_blood_bath)  # C-022
	_run("C-015: 배고픔 표정", _test_hunger_faces)
	_run("C-020 ⑥: 성문 면접 (지원자 수 · 일 · 집 · ♥ · 수상한 지원자 · 동료 · 저장)", _test_gate)
	_run("C-020 ⑧: 의심 (하루 · 우물 · 사건 · 공공연한 비밀)", _test_suspicion)
	_run("C-030: 3일 예비 점검 · 7일 감찰 (장부 · 길 · 밤 · 등급 · 취향)", _test_inspection)
	_run("C-020 ⑪: 피로 · 식사 · 주인 없음 · 출산 (하루 흐름)", _test_first_day_needs)
	_run("C-050: 피 경제 · 영주 각성 · 의심 100 · 교단의 진격", _test_c050)
	_run("C-055: 칙령 효과 · 태그 보너스", _test_edict_effects)
	_run("C-052: 도로 위 걷기 ×1.5", _test_road_speed)
	_run("C-052: 도로에 이어진 칸에만 건설", _test_road_network)
	_run("C-052: 감독 칸 · 특수 효과", _test_supervise)
	_run("C-057: 의심 단계 · 내리기 · 통치", _test_suspicion_rule)
	# C-019: 낮 영주 걷기 · 햇빛 · 장막탑 · 영지 사건 전투 · 마녀의 집 꺼 둠 → 테스트도 꺼 둠 (다시 켤 때 주석 해제)
	#_run("C-017: 영주 걷기 · 낮 햇빛 · 검은 장막탑", _test_lord_sun)
	#_run("C-017: 영지 사건 전투 4종", _test_territory_battles)
	#_run("C-017: 영지 전투 파티 · 결과 (런)", _test_territory_battle_run)
	#_run("C-018: 보라 늪 · 마녀의 집 (영지)", _test_witch_swamp)
	#_run("C-018: 마녀 상점 · 의뢰는 하루 단위 (런)", _test_witch_day)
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
	var rules: TerritoryRules = _rules2()
	# 운반과 상관없는 테스트가 보관 칸(C-009)에 걸리지 않게 성 지하 창고를 크게. 운반 테스트는 _real_cellar()로 되돌림
	rules.start_village = []  # 시작 마을(C-021)은 _test_village에서만
	rules.cellar_storage = {"wood": 99999, "stone": 99999, "iron": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	var t := TerritoryLogic.new(m, rules)
	t.rng.seed = 1
	t.plank = 200  # 4일부터 여는 건물은 판자 · 벽돌 (C-021)
	t.brick = 200
	return t


## 운반·보관 테스트용 작은 보관 칸 (C-021 뒤 게임엔 성 지하 창고가 없음 — 보관 0번 칸을 시험용 창고로 씀)
func _real_cellar(t: TerritoryLogic) -> void:
	t.rules.cellar_storage = {"wood": 40, "stone": 40, "iron": 10, "plank": 40, "brick": 40, "grain": 30, "fish": 30, "meat": 30, "fruit": 30}


## 재료를 기다리는 현장에 재료를 바로 넣음 (운반과 상관없는 테스트용): 창고에서 빼고 현장을 채움
## 운반과 공사를 건너뜀: 현장 재료를 창고에서 바로 빼서 채우고, build = true면 공사(10초 …)까지 끝냄 (C-020 ③-2)
func _deliver(t: TerritoryLogic, build: bool = true) -> void:
	for site in t.logistics.sites():
		for res: String in site.need.keys():
			t.logistics.remove(res, int(site.need[res]))
		site.need.clear()
		t.logistics._site_filled(site)
	if build:
		for b in t.buildings.duplicate():
			if t.is_build_site(b):
				t.add_build_work(b, t.build_minutes(b))


## 다 지어진 건물 하나를 바로 세우고 영지민을 그 칸에 앉힘 (C-052: 일 = 건물 칸)
func _hut(t: TerritoryLogic, id: String, pos: Vector2i, who: Array = []) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	var b: Dictionary = t.buildings[-1]
	for p: Dictionary in who:
		t.book.seat(p, int(b.uid))
	return b


## near에서 가장 가까운, 이 건물을 놓을 빈 땅 (비용 · 도로는 안 봄)
func _spot_near(t: TerritoryLogic, id: String, near: Vector2i) -> Vector2i:
	var size: Vector2i = TerritoryLogic.building_data(id).size
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for y in t.map.rows.size() - size.y + 1:
		for x in t.map.rows[0].length() - size.x + 1:
			var ok: bool = true
			for dy in size.y:
				for dx in size.x:
					if t.ground(Vector2i(x + dx, y + dy)) != ".":
						ok = false
			var d: float = Vector2(x, y).distance_to(near)
			if ok and d < best_d:
				best_d = d
				best = Vector2i(x, y)
	return best


## 낮을 h시간 돌림 (영지민이 걷고 캐고 나름)
func _hours(t: TerritoryLogic, h: int) -> void:
	for i in h:
		t.work_hour()


func _test_start() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	_check(m != null and m.size() == Vector2i(20, 20), "본 분지 20 × 20")
	var t := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	_check(t.residents == 0, "시작 영지민 0명 — 1일 아침 성문에 떠돌이 3명 (2026-12-09)")
	var cards: Array[Dictionary] = t.gate.open_today()
	_check(cards.size() == 3 and cards.all(func(a: Dictionary) -> bool: return a.kind == "wanderer"), "1일 아침 성문: 떠돌이 카드 3장만 (보통 지원자 · 수상한 지원자 없음)")
	var lines: Array[String] = t.gate.accept_wanderers()
	var names: Array = t.book.people.map(func(p: Dictionary) -> String: return "%s%s" % [p.name, p.gender])
	_check(t.residents == 3 and lines.size() == 3 and names == ["한스m", "그레타f", "엘시f"] and not t.gate.pending(), "모두 들어옴: 한스 · 그레타 · 엘시 (%s)" % [names])
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.skills.size() == 1 and p.skills.values()[0] == 1 and p.job_pref == "" and int(p.home) == 0), "셋 다 솜씨 ★1 하나 · 일 없음 · 노숙")
	_check(t.book.people[0].family.has(t.book.people[1].id) and t.book.people[1].family.has(t.book.people[0].id) and t.book.people[2].family.is_empty(), "한스 · 그레타는 부부 (가족)")
	var other := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	other.rng.seed = 987654
	other.gate.open_today()
	other.gate.accept_wanderers()
	var sig := func(p: Dictionary) -> String: return "%s %s %s %s %s %s" % [p.name, p.gender, p.age, p.taste, p.traits, p.skills]
	_check(t.book.people.map(sig) == other.book.people.map(sig), "언제 시작해도 셋은 같음 (나이 · 피 맛 · 특성 · 솜씨)")
	var village: Array = t.buildings.map(func(b: Dictionary) -> String: return "%s%s" % [b.id, "" if b.days_left == 0 else "(짓는 중)"])
	_check(village == ["storehouse"] and t.map.castle_rect().size == Vector2i(3, 3), "시작 마을: 영주 집 3×3 + 창고만 (집 · 우물 없음, 2026-12-09) (%s)" % [village])
	_check(t.wood == 35 and t.stone == 20 and t.gold == 40 and t.logistics.store_amount(int(t.buildings[0].uid), "wood") == 35 and t.food == 30 and t.kitchen.store_total(int(t.buildings[0].uid)) == 30,
		"시작 나무 35 · 돌 20 · 금화 40 (C-023), 나무 · 돌 · 세바스의 빵 30인분은 창고에 (C-024)")
	_check(not t.todo_met({"check": "build", "arg": "hovel"}), "시작 움막은 할 일 「짓기」에 안 셈")
	_check(t.blood_cap() == 100, "피 상한 = 영주 집 1레벨 100 (C-022)")
	_check(t.stage_up_text() == "2단계: 영지민 20 + 피 100 + 보스", "승급 조건 1 → 2: %s (buildings.md 3장)" % t.stage_up_text())
	t.stage = 2
	_check(t.stage_up_text() == "3단계: 영지민 70 + 피 200 + 금화 300 + 보스", "승급 조건 2 → 3: 영지민 70")
	_check(t.blood_cap() == 200, "2단계 = 영주 집 2레벨 → 피 상한 200 (C-022)")
	t.stage = 1
	_check(TerritoryLogic.buildable_list(1).size() == 36, "1단계에 지을 수 있는 건물 36종 (+ C-057 울타리 · 횃불 기둥 · 석궁 망대 · C-052 빵집 · C-054 설계도 4) (C-022 · C-024 · C-030 화단 · C-044 약초방 · 선술집 · 가로등 · 조각상 · C-052 목수 작업장 · 채집꾼 · 숲지기 · 제재소 · 벽돌 가마, 실제 %d)" % TerritoryLogic.buildable_list(1).size())
	var beds: Array = ["hovel", "house", "dormitory", "big_house"].map(func(id: String) -> String:
		var d: BuildingData = TerritoryLogic.building_data(id)
		return "%s %d/%d/%d" % [d.display_name, d.beds, d.cribs, d.rooms])
	_check(beds == ["움막 2/0/1", "오두막 2/2/1", "공동 숙소 8/0/1", "큰 집 4/4/2"] and TerritoryLogic.building_data("dormitory").cost().get("plank", 0) == 0,
		"집 3종 + 큰 집: 어른 · 아이 · 방 (C-033: 움막 아이 0 · 공동 숙소 판자 0, %s)" % [beds])


func _test_clear() -> void:
	var t := _flat()
	t.rules.node_amount = {"F": [3, 3], "R": [3, 3]}  # 한 번 캐면 다 캠 (남은 양은 아래 C-025 줄에서)
	t.map.rows[0] = "FR" + t.map.rows[0].substr(2)
	_hut(t, "lumber_yard", Vector2i(3, 2), [t.book.people[0]])  # C-052: 표시한 숲 · 바위는 반경 안 벌목장 · 채석장 칸 영지민이 캠
	_hut(t, "quarry", Vector2i(3, 5), [t.book.people[1]])
	var gold: int = t.gold
	_check(t.clear(Vector2i(0, 0)) == "" and t.gold == gold and t.wood == 40 and t.clear_orders == ["0,0"], "숲 개간 주문: 금화 없음, 아직 나무 그대로 (C-009)")
	_check(t.clear(Vector2i(1, 0)) == "" and t.ground(Vector2i(1, 0)) == "R", "바위 개간 주문: 일꾼이 캘 때까지 바위")
	_check(t.clear(Vector2i(2, 0)) != "", "빈 땅은 개간 불가")
	_hours(t, 5)
	_check(t.ground(Vector2i(0, 0)) == "." and t.ground(Vector2i(1, 0)) == "." and t.clear_orders.is_empty() and t.cleared.has("0,0"),
		"일꾼이 다 캐면 영원히 빈 땅 (숲 40분 · 바위 60분)")
	_check(t.wood == 43 and t.stone == 43, "캔 나무 3 · 돌 3은 더미 → 일꾼이 성 지하 창고로 나름 (나무 %d 돌 %d)" % [t.wood, t.stone])
	_check(t.logistics.piles.all(func(p: Dictionary) -> bool: return p.res == "iron"), "땅에 남은 더미 없음 (철은 20%%라 남을 수도)")
	t.map.rows[0] = "..F" + t.map.rows[0].substr(3)
	_check(t.clear(Vector2i(2, 0)) == "" and t.clear(Vector2i(2, 0)) == "" and t.clear_orders.is_empty(), "같은 칸을 다시 누르면 개간 취소")
	# 벌목 · 채석 드래그 (C-021 ④): 네모 안의 그 종류 칸만, 이미 다 주문된 네모는 취소
	t.map.rows[1] = "FFR" + t.map.rows[1].substr(3)
	t.map.rows[2] = "FRR" + t.map.rows[2].substr(3)
	var box := Rect2i(0, 1, 3, 2)
	var got: Dictionary = t.clear_box(box, "F")
	_check(got.added == 3 and got.removed == 0 and t.clear_orders.size() == 3 and not t.clear_orders.has("2,1"), "벌목 네모: 숲 3칸만 주문 (바위는 그대로) %s" % [got])
	got = t.clear_box(box, "R")
	_check(got.added == 3 and t.clear_orders.size() == 6, "채석 네모: 바위 3칸 주문")
	t.clear_orders.erase("0,1")
	got = t.clear_box(box, "F")
	_check(got.added == 1 and t.clear_orders.size() == 6, "일부만 주문된 네모 = 빠진 칸만 더 주문")
	got = t.clear_box(box, "F")
	_check(got.removed == 3 and t.clear_orders.size() == 3, "다 주문된 네모를 다시 드래그 = 취소 (바위 주문은 남음)")
	_check(t.clear_box(Rect2i(5, 5, 2, 2), "F") == {"added": 0, "removed": 0}, "숲 없는 네모 = 아무것도 안 함")
	# 일하는 몸짓 (Logistics.action): 숲 캐는 동안 제자리 = 도끼질, 바위 = 곡괭이질, 걷는 중엔 없음
	var w := _flat()
	w.map.rows[0] = "FR" + w.map.rows[0].substr(2)
	_hut(w, "lumber_yard", Vector2i(3, 2), [w.book.people[0]])
	_hut(w, "quarry", Vector2i(3, 5), [w.book.people[1]])
	w.clear(Vector2i(0, 0))
	w.clear(Vector2i(1, 0))
	var acts: Dictionary = {}
	for m in range(1, 360):
		w.work_until(m)
		for a: Dictionary in w.logistics.agents.values():
			var act: Dictionary = w.logistics.action(a)
			if w.logistics.is_walking(a):
				if not act.is_empty():
					acts["walk_bad"] = true
			elif not act.is_empty():
				acts[act.act] = act.at
	_check(acts.get("chop") == Vector2(0.5, 0.5) and acts.get("dig") == Vector2(1.5, 0.5), "숲 = 도끼질 · 바위 = 곡괭이질, 그 칸을 봄 %s" % [acts])
	_check(not acts.has("walk_bad"), "걷는 중엔 몸짓 없음")
	# C-025: 칸마다 남은 양 (영주 집 28칸 안 숲 9 · 바위 12), 한 번 캐면 3씩, 0이면 빈 땅 → 그 자리에 지을 수 있음
	var n := _flat()
	_rich(n)
	n.map.rows[0] = "F" + n.map.rows[0].substr(1)
	var tree := Vector2i(0, 0)
	_check(n.node_amount(tree) == 9 and n.node_max(tree) == 9, "가까운 숲 칸: 나무 9/9")
	n.logistics.mine_cell("0,0", tree)
	_check(n.node_amount(tree) == 6 and n.ground(tree) == "F", "한 번 캐면 나무 3 → 6/9 남음, 아직 숲")
	n.logistics.mine_cell("0,0", tree)
	n.logistics.mine_cell("0,0", tree)
	_check(n.node_amount(tree) == 0 and n.ground(tree) == "." and n.cleared.has("0,0"), "세 번 캐면 빈 땅 (다시 안 자람)")
	_check(n.place_block_reason("hovel", tree) == "", "다 캔 자리에 움막을 지을 수 있음")
	var copy := TerritoryLogic.from_dict(n.map, n.rules, {"depleted": {"1,1": 5}})
	_check(copy.cleared.has("1,1"), "예전 저장의 「다시 자랄 칸」은 빈 땅으로")


func _test_build() -> void:
	var t := _flat()
	_check(not t.book.set_job(t.book.people[1], "build"), "칸 없는 일은 못 고름 (C-052: 일 = 건물 칸)")
	_check(t.builders() == 2, "목수가 없으면 노는 영지민 2명이 짓는 사람 (C-052)")
	_check(t.place_block_reason("house", Vector2i(9, 9)) == "빈 땅이 아님", "성 위에는 못 지음")
	_check(t.place("house", Vector2i(0, 0)) and t.wood == 40 and t.available("wood") == 34 and t.available("stone") == 38 and t.available("plank") == 198,
		"오두막 주문: 나무 6 · 돌 2 · 판자 2는 아직 창고에 (새 주문엔 못 씀, C-009 · C-021)")
	var house: Dictionary = t.buildings[-1]
	_check(house.days_left == 1 and t.housing() == 0 and t.under_construction() == 1 and t.site_progress(house) == [0, 10] and not t.is_build_site(house),
		"재료 0/10: 다 올 때까지 안 지어짐 (현장 1곳)")
	_hours(t, 2)
	_check(house.days_left == 0 and t.housing() == 2 and t.book.homeless().is_empty() and t.wood == 34 and t.stone == 38 and t.plank == 198 and t.take_events().has("완공: 오두막"),
		"노는 영지민 2명이 성에서 재료를 날라 10/10 → 붙어서 뚝딱 완공 (사건 기록에 완공)")
	_check(t.just_completed == house.uid, "방금 완공된 건물 (화면이 그 창을 엶)")
	_rich(t)
	_check(t.builders() == 2, "영지민 2명 모두 짓는 사람 (노는 영지민)")
	_check(t.place("tax_office", Vector2i(3, 0)) and t.buildings[-1].days_left == 1 and t.under_construction() == 1 and t.build_minutes(t.buildings[-1]) == 10.0, "징세소 현장: 1단계 10초")
	var vault_uid: int = t.buildings[-1].uid
	t.place("smithy", Vector2i(0, 4))
	var smithy_uid: int = t.buildings[-1].uid
	_check(t.place_block_reason("tax_office", Vector2i(6, 0)) == "", "동시 공사 수 제한 없음 (건축 영지민 수가 곧 속도, territory.md)")
	_check(t.place("hunting_lodge", Vector2i(6, 0)), "현장 셋째: 사냥막")
	_check(t.place_block_reason("house", Vector2i(1, 1)) == "빈 땅이 아님", "다른 건물과 겹치면 안 됨")
	_deliver(t, false)  # 재료 운반은 운반 테스트에서
	var report: Array[String] = t.advance_day()
	_check(report.has("완공: 오두막") and report.has("완공: 사냥막") and t.by_uid(vault_uid).days_left == 0 and t.by_uid(smithy_uid).days_left == 0,
		"재료가 다 온 현장들은 건축 영지민 2명이 하루 안에 다 지음 (보고에 완공)")
	t.demolish(smithy_uid)
	_check(t.by_uid(smithy_uid).is_empty(), "철거")
	t.residents = 30
	_check(t.builders() == 30, "새 영지민은 노는 영지민 → 목수가 없으니 다 짓는 사람 (C-052)")
	var hand: Dictionary = t.book.people[-1]
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	_check(t.book.seat(hand, lodge.uid) and hand.job == "food" and hand.work == lodge.uid and t.builders() == 29, "사냥막 칸에 앉힘 → 일은 식량 (건물이 정함), 짓는 사람 29")
	_check(not t.book.set_job(t.book.people[-2], "food", lodge.uid) and t.book.free_seats(lodge) == 0, "사냥막 식량 칸 1개: 둘째는 못 앉음")
	_check(not t.book.set_job(t.book.people[-2], "gather", lodge.uid), "사냥막에는 채집 칸이 없음")
	var shop: Dictionary = _hut(t, "carpenter", Vector2i(14, 0))
	var night: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.job == "idle")[0]
	night.shift = "night"
	t.book.seat(night, shop.uid)
	_check(night.job == "build" and t.builders() == 28 and t.book.night_workers() == 1, "밤 근무 목수는 낮에 짓는 사람에서 빠짐 (밤에만 일함, C-004 #8) → 낮엔 노는 영지민 28")
	var day_hand: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.job == "idle")[0]
	t.book.seat(day_hand, shop.uid)
	_check(day_hand.job == "build" and t.builders() == 1 and t.book.build_crew("day") == [day_hand], "낮 목수가 있으면 목수만 지음 (노는 영지민은 안 도움)")
	t.book.seat(day_hand, 0)
	var told: Dictionary = t.book.people[-3]
	t.book.seat(told, 0)
	_check(told.job == "idle" and t.book.idle_reason(told) == "none" and t.book.job_text(told) == "노는 중", "칸에서 빼면 노는 영지민")
	t.place("tax_office", Vector2i(16, 4))
	t.book.seat(told, t.buildings[-1].uid)
	_check(told.job == "idle" and t.book.idle_reason(told) == "no_seat" and told.job_pref == "tax", "아직 짓는 징세소 칸: 일은 세금으로 정해지지만 지어질 때까지 노는 영지민")


## 텃밭 · 낚시터 · 과일 덤불 (buildings.md 2장, C-020 ⑦)
func _test_new_food() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	_rich(t)
	var garden := _put_building(t, "garden", Vector2i(0, 0))
	var g: Dictionary = t.book.people[0]
	t.book.set_job(g, "food", garden.uid)
	t.book.set_job(t.book.people[1], "build")
	t.food = 0
	t.work_until(t.minute + 60)
	_check(garden.get("crop", {}).get("stage", "") == "grow", "텃밭: 씨 뿌리기 30분 → 자람 (%s)" % [garden.get("crop", {})])
	var before: float = float(garden.crop.left)
	t.book.seat(g, 0)
	t.work_until(t.minute + 60)
	_check(float(garden.crop.left) == before, "앉은 사람이 없으면 안 자람")
	t.book.set_job(g, "food", garden.uid)
	t.food = 999  # 곡식을 날로 먹지 않게 (빵이 넉넉)
	t.work_until(t.minute + 15 * 60)  # 밥 먹으러 간 동안은 안 자람
	var made: int = t.logistics.stock("grain") + t.logistics.piled("grain") + t.logistics.in_transit("grain")
	_check(made == 5, "12시간 자라고 수확 → 곡식 = 씨 뿌린 사람 1 × 5 (C-024, 지금 %d)" % made)
	# 낚시터: 강 · 호수 옆에만
	var w := _flat()
	_rich(w)
	w.map.rows[0] = "WW" + w.map.rows[0].substr(2)
	_check(w.place_block_reason("fishing_hut", Vector2i(5, 5)) == "강 · 호수 옆에만" and w.place_block_reason("fishing_hut", Vector2i(0, 1)) == "", "낚시터: 물 옆에만")
	_check(w.logistics.produce_res(_put_building(w, "fishing_hut", Vector2i(0, 1))) == "fish", "낚시터 = 생선 (재료, C-024)")
	# 과일 덤불: 채집꾼 오두막 칸 영지민이 반경 안에서 땀 (C-052)
	var b := _flat()
	b.map.rows[2] = "..Y" + b.map.rows[2].substr(3)
	b._bushes.clear()
	b.food = 999
	var forager: Dictionary = b.book.people[0]
	var hut: Dictionary = _hut(b, "forager_hut", Vector2i(4, 2), [forager])
	_check(forager.job == "gather" and forager.work == hut.uid and b.fruit_bushes() == ["2,2"] and b.logistics.range_targets(hut) == ["2,2"], "채집꾼 오두막 칸 → 반경 안 과일 덤불 (C-052)")
	b.work_until(b.minute + 50)
	_check(b.logistics.stock("fruit") + b.logistics.piled("fruit") + b.logistics.in_transit("fruit") == 3 and b.ripe_bushes().is_empty() and int(b.bush_ripe_day["2,2"]) == b.day + 2,
		"덤불을 따면 과일 3 (C-024), 2일 뒤 다시 열림")
	b.work_until(b.minute + 120)
	_check(b.logistics.range_idle(hut.uid) and b.idle_people().has(forager), "딸 것이 떨어지면 채집꾼은 노는 영지민 (C-052)")
	var none := _flat()
	_check(not none.book.set_job(none.book.people[0], "food") and none.book.idle_reason(none.book.people[0]) == "none", "칸 없는 식량 일은 없음 → 노는 영지민 (C-052)")


## 아이 (residents.md 8장, C-020 ⑤)
func _test_children() -> void:
	var t := _flat()
	_plain(t)
	t.rules.migrate_per_day = 0
	t.day = 0  # 0일 낮 → 1일 새벽에 첫 밤 결과
	t.food = 99
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var cottage := _put_building(t, "house", Vector2i(0, 0))
	t.book.assign_homes()
	_check(hans.home == cottage.uid and greta.home == cottage.uid and t.book.pairs_in(cottage) == 1, "오두막에 한스(남) · 그레타(여) → ♥ 짝")
	t.advance_day()
	var lines: Array[String] = t.start_day()
	_check(t.book.children.size() == 1 and lines.any(func(l: String) -> bool: return l.contains("아기 울음소리")) and t.book.population() == 3,
		"첫 밤: 한스 · 그레타의 첫 아이는 100%% → 영지민 3 (아이 %d · 영지민 %d)" % [t.book.children.size(), t.book.population()])
	_check(t.residents == 2 and t.book.mood_reasons(hans).any(func(r: Dictionary) -> bool: return r.text.begins_with("아이가 태어남") and r.value == 10),
		"아이는 영지민 수(승급 조건)에 안 셈 · 부모 기분 +10")
	_check(is_equal_approx(t.food_need_exact(), 4.8), "하루 음식 (대충): 어른 2 + 아이 1 → 3 × 1.6 = 4.8인분 (C-024)")
	t.rules.birth_chance = 1.0
	for i in t.rules.birth_rest_nights:
		t.advance_day()
		t.start_day()
	_check(t.book.children.size() == 1, "출산 쉼: 아이가 태어난 방은 %d밤 동안 안 생김 (C-033)" % t.rules.birth_rest_nights)
	t.advance_day()
	t.start_day()
	_check(t.book.children.size() == 2 and t.book.kids_in(cottage) == 2, "쉼이 끝나면 둘째 (오두막 아이 상한 2)")
	var rest: int = t.rules.birth_rest_nights
	t.rules.birth_rest_nights = 0
	t.advance_day()
	t.start_day()
	t.rules.birth_rest_nights = rest
	_check(t.book.children.size() == 2, "아이 상한이 차면 더 안 생김")
	# 모닥불 밤 (C-033 · C-034): 아이 확률 95%

	# 공동 숙소 · 노숙 · 배고픔 · 피로는 안 생김
	var d := _flat()
	d.rules.birth_chance = 1.0
	d.food = 99
	d.day = 0
	var dorm := _put_building(d, "dormitory", Vector2i(0, 0))
	d.book.assign_homes()
	d.advance_day()
	d.start_day()
	_check(d.book.children.is_empty() and d.book.pairs_in(dorm) == 1, "공동 숙소: 짝이 맞아도 아이 상한 0 → 안 생김")
	var r := _flat()
	r.rules.birth_chance = 1.0
	r.food = 99
	r.day = 0
	_put_building(r, "house", Vector2i(0, 0))
	r.book.assign_homes()
	r.book.people[1].satiety = 20
	r.advance_day()
	r.book.people[1].satiety = 20
	r.start_day()
	_check(r.book.children.is_empty(), "포만감 50 아래면 안 생김")
	var h := _flat()
	h.rules.birth_chance = 1.0
	h.food = 99
	h.day = 0
	_put_building(h, "hovel", Vector2i(0, 0))
	h.book.assign_homes()
	h.book.people[0].origin = "native"  # 한스 · 그레타 첫 아기(100%)가 아닌 짝
	h.advance_day()
	h.start_day()
	_check(h.book.children.is_empty() and TerritoryLogic.building_data("hovel").cribs == 0, "움막: 아이 안 생김 (C-033, 비가 새서)")
	var b := _flat()
	b.rules.birth_chance = 0.0
	b.rules.birth_chance_bonfire = 1.0
	b.food = 99
	b.day = 0
	_put_building(b, "house", Vector2i(0, 0))
	b.book.assign_homes()
	b.book.people[0].origin = "native"
	b.bonfire_night_day = 0
	b.advance_day()
	b.start_day()
	_check(b.book.children.size() == 1, "모닥불을 피운 밤엔 아이 확률이 따로 (95%)")
	# 7일 뒤 어른
	var c: Dictionary = t.book.children[0]
	for i in t.rules.child_days:
		t.advance_day()
		t.start_day()
	_check(t.book.by_id(int(c.id)).get("name", "") == c.name and t.residents == 4 and t.book.by_id(int(c.id)).job_pref == "" and t.book.by_id(int(c.id)).family.has(hans.id),
		"7일 뒤 어른: 두 아이 모두 영지민 명단으로 (일은 아직 없음, 가족 = 부모, 영지민 %d)" % t.residents)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.children.size() == t.book.children.size() and copy.book.population() == t.book.population(), "저장: 아이")


## 건설 시간 (buildings.md 2-0, C-020 ③-2): 재료가 다 오면 1명 10초 · 2명 ×0.7 · 3명 ×0.5, 업그레이드 ×1.5
func _test_build_time() -> void:
	var took: Array[int] = []
	for n in [1, 2, 3]:
		var t := _flat()
		t.residents = 3
		var shop: Dictionary = _hut(t, "carpenter", Vector2i(14, 14))
		if n < 3:  # 목수 n명 (목수 칸은 2) — 목수가 있으면 노는 영지민은 안 도움
			for i in n:
				t.book.seat(t.book.people[i], shop.uid)
		# n == 3: 목수 없이 노는 영지민 3명이 지음 (C-052)
		_rich(t)
		t.place("house", Vector2i(0, 0))
		var b: Dictionary = t.buildings[-1]
		_deliver(t, false)
		var start: int = -1
		var guard: int = 0
		while b.days_left > 0 and guard < 300:
			t.work_until(t.minute + 1)
			guard += 1
			if start < 0 and t.logistics.crew_on(b.uid, false) > 0:
				start = t.minute - 1
		took.append(t.minute - start)
	_check(took[0] >= 10 and took[0] <= 11 and took[1] >= 7 and took[1] <= 9 and took[2] >= 5 and took[2] <= 8 and took[2] < took[0],
		"오두막 10초: 1명 %d · 2명 %d · 3명 %d (×1 · ×0.7 · ×0.5, 도착이 엇갈리면 조금 더)" % took)
	var u := _flat()
	_rich(u)
	var lodge := _built(u, "hunting_lodge", Vector2i(0, 0))
	u.items["hide"] = 3
	u.upgrade(lodge.uid)
	_check(u.build_minutes(lodge) == 15.0 and u.upgrade_block_reason(lodge.uid) == "올리는 중", "업그레이드 2레벨: 10초 × 1.5 = 15초")
	_deliver(u)
	_check(lodge.level == 2 and not lodge.get("upgrading", false), "재료 + 공사가 끝나면 바로 레벨이 오름 (낮이 끝날 때까지 안 기다림)")


func _built(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	_rich(t)
	t.blood += 999
	t.residents = maxi(t.residents, 50)
	t.place(id, pos)
	var b: Dictionary = t.buildings[-1]
	b.need = {}
	b.days_left = 0
	t.logistics.dirty = true
	return b


func _test_production() -> void:
	var t := _flat()
	t.rng.seed = 99
	t.residents = 20
	var tax := _built(t, "tax_office", Vector2i(0, 0))
	t.residents = 20
	_plain(t)
	t.gold = 0
	t.food = 999
	t.rules.critical_per_efficiency = 0.0
	_check(t.efficiency(tax) == 0.0 and t.work_status().any(func(x: Dictionary) -> bool: return x.id == "no_owner" and x.red) and t.empty_chair(tax) == "red",
		"주인 없는 징세소: 멈춤 (효율 0) · 「일 현황」 주인 없음 (빨강) · 지도 빨간 빈 의자")
	_check(t.book.set_job(t.book.people[0], "owner", tax.uid) and t.has_owner(tax) and t.efficiency(tax) == 1.0, "주인 칸에 영지민 → 돌아감")
	var work_hour: int = t.rules.rest_work_hour
	t.rules.rest_work_hour = 0  # 피로 30↑ 효율 −10% (C-052)를 빼고 세금만 셈
	t.advance_day()
	t.rules.rest_work_hour = work_hour
	_check(t.gold == 20, "징세소: 영지민 20 × 1 (공포 0, C-022: 영주 집 근처 공포 없음) = 금화 20 (06:00~22:00에 나눠 걷음, 실제 %d)" % t.gold)
	for p in t.book.people:
		p.fear = 70  # 공포의 길 (60↑): 세금 +10% (C-057, 공포 1당 보너스는 없음)
		p.fatigue = 0  # 저녁에 피로 50을 넘으면 징세소 일하는 영지민 효율 −20% (C-020)
	t.gold = 0
	t.advance_day()
	_check(t.secret.fear_path() and t.gold >= 18 and t.gold <= 24, "공포의 길 → 세금 +10%%: 22 안팎 (주인 기분에 따라 조금 덜, 실제 %d)" % t.gold)

	var lodge := _flat()
	lodge.rules.critical_per_efficiency = 0.0
	var lodge_b := _built(lodge, "hunting_lodge", Vector2i(0, 0))
	lodge.residents = 10  # _built이 50명으로 늘림
	_plain(lodge)
	lodge.book.set_job(lodge.book.people[0], "food", lodge_b.uid)
	lodge.food = 100  # 고기를 날로 먹지 않게 (빵이 넉넉)
	var report: Array[String] = lodge.advance_day()
	var made: int = lodge.logistics.stock("meat") + int(lodge_b.get("output", {}).get("meat", 0)) + lodge.logistics.piled("meat")
	_check(lodge.book.seated(lodge_b.uid).size() == 1 and made >= 6 and made <= 10,
		"사냥막 식량 칸 1명: 100분마다 고기 1 × 16시간 (밥 먹으러 가는 시간 빼고) → 하루 6~10 (C-024, 만든 것 %d)" % made)
	_check(lodge.logistics.stock("meat") >= 4, "칸에 앉은 영지민이 4개씩 성으로 직접 나름 (들어온 것 %d · 출고 %s · 더미 %d)" % [lodge.logistics.stock("meat"), lodge_b.get("output", {}), lodge.logistics.piled("meat")])
	_check(report.any(func(l: String) -> bool: return l.begins_with("사냥막: 고기 +")), "보고: 사냥막 만든 양")

	var vault := _flat()
	vault.rules.critical_per_efficiency = 0.0
	vault.stage = 2  # 병원은 2단계 (C-022: 헌혈은 병원)
	var vault_b := _built(vault, "hospital", Vector2i(0, 0))
	vault.residents = 30
	_plain(vault)
	vault.book.set_job(vault.book.people[-1], "owner", vault_b.uid)
	vault.blood = 0
	vault.food = 999
	_check(vault.blood_cap() == 200, "피 상한 = 영주 집 2레벨 200 (C-022)")
	vault.advance_day()
	var donors: Array = vault.book.people.filter(func(p: Dictionary) -> bool: return p.donations == 1)
	_check(vault.blood == 5 and donors.size() == 5, "헌혈: 자리 5명 × 피 1 × 1.05 → 피 5 (실제 %d, %d명)" % [vault.blood, donors.size()])
	_check(donors.all(func(p: Dictionary) -> bool: return p.blood_vol == 80 and p.memories.any(func(m: Dictionary) -> bool: return m.key == "donated")),
		"헌혈한 영지민: 혈액량 100 → 70 → 하루 회복 +10 = 80, \"어제 헌혈함\" 기억")


func _test_efficiency() -> void:
	var t := _flat()
	var b := _built(t, "tax_office", Vector2i(0, 0))
	t.companions = {"tax_officer": {"aptitude": "S", "level": 1, "fatigue": 0}, "blacksmith": {"aptitude": "S", "level": 3, "fatigue": 0}}
	_check(t.efficiency(b) == 0.0, "주인도 동료도 없음: 멈춤")
	t.book.set_job(t.book.people[0], "owner", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.0), "영지민 주인만: 100%")
	t.assign("blacksmith", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.24), "아무나(볼크 3레벨): +20%% + 레벨 4%% = 124%% (%.2f)" % t.efficiency(b))
	t.assign("tax_officer", b.uid)
	_check(is_equal_approx(t.efficiency(b), 2.1) and b.assigned == "tax_officer", "맞는 동료 핀치(영지 S): +50% + 60% = 210%")
	t.book.seat(t.book.people[0], 0)
	_check(not t.has_owner(b) and t.efficiency(b) == 0.0, "감독 칸은 일꾼 칸과 따로: 동료만 있고 주인이 없으면 멈춤 (C-052)")
	t.book.seat(t.book.people[0], b.uid)
	t.companions.tax_officer.fatigue = 40
	_check(is_equal_approx(t.efficiency(b), 1.77), "피로 40: 더한 몫 × 70%% → 177%% (%.2f)" % t.efficiency(b))
	t.companions.tax_officer.fatigue = 85
	var house := _built(t, "house", Vector2i(5, 0))
	_check(t.assign_block_reason("tax_officer", house.uid) == "감독 칸이 없는 건물", "주거지엔 감독 칸 없음")
	_check(t.assign_block_reason("tax_officer", b.uid).begins_with("쓰러지기 직전"), "피로 80↑ 감독 불가")
	_check(not t.special(b, "tax_officer"), "피로 80↑이면 특수 효과도 꺼짐")
	var yard := _built(t, "sawmill", Vector2i(10, 14))
	_check(t.assign_block_reason("blacksmith", yard.uid) == "", "일꾼 칸이 있는 건물은 모두 감독 칸 (제재소, C-052)")


func _test_food_and_people() -> void:
	var t := _flat()
	var hall := _built(t, "canteen", Vector2i(0, 0))
	t.residents = 14
	for x in [4, 12]:  # 공동 숙소 2채 = 정원 16
		_put_building(t, "dormitory", Vector2i(x, 0))
	_plain(t)
	_check(not t.canteen_serving(), "주인 없는 식당은 조리를 안 함")
	t.book.set_job(t.book.people[-1], "owner", hall.uid)
	_check(t.canteen_serving(), "주인 칸에 영지민 → 식당이 돌아감")
	t.food = 100
	var report: Array[String] = t.advance_day()
	var eaten: int = 100 - t.food
	_check(eaten >= 14 and eaten <= 40 and t.hunger_days == 0, "배고프면 (포만감 50↓) 알아서 먹음: 14명이 하루 %d인분 (07:00 · 18:00 끼니 없음, C-024)" % eaten)
	_check(report.any(func(l: String) -> bool: return l.begins_with("음식 −")), "보고: 음식 −n인분")
	_check(t.book.people.all(func(p: Dictionary) -> bool: return int(p.satiety) >= 25), "다들 포만감 25↑로 하루를 마침")
	_check(t.residents == 14 and t.happiness >= 40, "행복(기분 평균) %d · 이주민이 저절로 안 옴 (사람은 성문 면접으로만, C-020 ⑥)" % t.happiness)
	t.food = 0
	report = t.advance_day()
	_check(t.hunger_days == 1 and report.any(func(l: String) -> bool: return l.contains("끼니를 걸렀습니다")), "음식 · 재료가 없음: 끼니를 거름")
	t.advance_day()
	t.advance_day()
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.satiety == 0), "사흘 굶으면 포만감 0")
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text == "굶주림" and r.value == -15), "상태창 이유에 「굶주림 −15」")
	_check(t.residents < 16 + 2, "3일 연속 굶으면 영지민이 떠남 (%d)" % t.residents)
	var full := _flat()
	full.residents = 20
	full.food = 100
	full.advance_day()
	_check(full.residents == 20, "수용량(20)이 차면 더 안 옴")


## C-033: 면접 인원 = 기본 2 · 3 · 4 + 빈 어른 침대 2개당 +1 (최대 +2) + 어제 포만 60↑ +1
func _test_gate_count() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_check(t.free_adult_beds() == 0 and t.gate.applicant_count(1) == 2, "1일 기본 2명 (빈 침대 없음)")
	for x in [0, 4]:
		_put_building(t, "house", Vector2i(x, 0))
	_check(t.free_adult_beds() == 2 and t.gate.applicant_count(1) == 3, "집을 지어 두면 빈 침대 2개당 +1")
	t.book.people.clear()
	_put_building(t, "dormitory", Vector2i(8, 0))
	_check(t.gate.applicant_count(2) == 3 + 2, "빈 침대 보너스는 최대 +2 (2일 기본 3)")
	t.yesterday_satiety = 60
	_check(t.gate.applicant_count(3) == 4 + 2 + 1, "어제 포만 평균 60↑ +1 (3일 기본 4)")


## C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고
func _test_kitchen() -> void:
	var r: TerritoryRules = _rules2()
	var t := _flat()
	t.residents = 4
	_plain(t)
	var k: Kitchen = t.kitchen
	_check(t.book.add_new(1, "rescued")[0].satiety == t.rules.new_arrival_satiety, "새로 온 사람은 포만감 %d로 옴 (먼 길을 왔음)" % t.rules.new_arrival_satiety)
	# 날것: 음식이 없으면 과일 먼저 (탈 없음), 그다음 날생선 (배탈)
	t.food = 0
	t.logistics.add("fruit", 2)
	t.logistics.add("fish", 20)
	t.rules.raw_food = {"fruit": {"satiety": 15}, "fish": {"satiety": 20, "sick": 1.0}, "grain": {"satiety": 5}, "meat": {"satiety": 20, "sick": 1.0}}
	for p in t.book.people:
		p.satiety = 40
	t.work_until(t.minute + 60)
	_check(t.logistics.stock("fruit") == 0 and k.raw_eaten > 0 and k.sick_today > 0, "음식이 없으면 과일 → 날생선 (과일 %d · 날것 %d번 · 배탈 %d명)" % [t.logistics.stock("fruit"), k.raw_eaten, k.sick_today])
	var sick: Array = t.book.people.filter(func(p: Dictionary) -> bool: return t.book.is_sick(p))
	_check(not sick.is_empty() and not t.book.works_in(sick[0], "day") and sick[0].memories.any(func(m: Dictionary) -> bool: return m.text == "배탈" and m.value == -5),
		"배탈: 4시간 일 못 함 · 기분 −5 「배탈」")
	t.work_until(t.minute + t.rules.sick_minutes + 10)
	_check(not t.book.is_sick(sick[0]), "4시간 지나면 다시 일함")
	# 조리: 식당 + 요리사 → 생선을 가져와 구운 생선
	var c := _flat()
	var hall := _built(c, "canteen", Vector2i(0, 0))
	c.residents = 4  # _built이 50명으로 늘림 → 4명으로
	_plain(c)
	c.food = 0
	var cook: Dictionary = c.book.people[0]
	c.book.set_job(cook, "owner", hall.uid)
	for q in c.book.people:
		q.satiety = 95  # 날생선을 먹지 않게 (요리가 먼저)
	c.logistics.add("fish", 10)
	c.work_until(c.minute + 150)
	_check(c.kitchen.made_ever.has("grilled_fish") and c.logistics.stock("fish") < 10 and c.kitchen.store_total(int(hall.uid)) >= 1, "요리사가 창고에서 생선을 가져와 구운 생선을 만듦 (생선 %d 남음, 음식 %s)" % [c.logistics.stock("fish"), c.kitchen.dishes_text()])
	# 고르기: 2레벨이면 생선 스튜 (포만감 35)가 먼저, 한 음식이 절반을 넘으면 다음 것, 넉넉하면 쉼
	hall.level = 2
	c.kitchen.dishes.clear()
	c.logistics.add("grain", 10)
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) == "fish_stew", "2레벨: 만들 수 있는 것 중 포만감이 가장 큰 생선 스튜")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 4}
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) != "fish_stew", "한 음식이 절반을 넘으면 다음 음식")
	c.kitchen.dishes[int(hall.uid)] = {"porridge": c.kitchen.cook_target()}
	_check(c.kitchen.choose_recipe(hall).is_empty(), "음식이 (어른 + 아이) × 1.5인분이면 요리사가 쉼")
	_check(c.kitchen.canteen_lines(hall)[-1].contains("훈제 고기 요리 (훈제 고기 없음)") and not c.kitchen.canteen_lines(hall)[-1].contains("빵"), "식당 창: 못 만드는 레시피는 이유 · 빵은 빵집 것 (%s)" % c.kitchen.canteen_lines(hall)[-1])
	var oven: Dictionary = {"uid": c.next_uid, "id": "bakery", "pos": Vector2i(2, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	c.next_uid += 1
	c.buildings.append(oven)
	c.logistics.add("flour", 4)
	c.kitchen.dishes.clear()
	_check(c.kitchen.unlocked(oven).size() == 1 and String(c.kitchen.choose_recipe(oven).get("id", "")) == "bread", "빵집: 빵만 (밀가루 1 → 빵 3인분, C-052)")
	c.buildings.erase(oven)
	# 같은 음식 3번 연속 → 「또 귀리죽이야」
	var p: Dictionary = c.book.people[1]
	c.kitchen.dishes[int(hall.uid)] = {"porridge": 10}
	for i in 3:
		p.satiety = 10
		c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "또 귀리죽이야" and m.value == -2), "같은 음식 3번 연속 → 「또 귀리죽이야 −2」")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 1}
	c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "따뜻한 스튜" and m.value == 3), "생선 스튜 → 기분 +3 「따뜻한 스튜」 (하루)")
	# 상함: 창고 · 땅의 생선은 하루 지나면 상함, 식재창고는 안 상함
	var s := _flat()
	s.food = 999
	s.logistics.add("fish", 5)
	var pantry := _put_building(s, "pantry", Vector2i(0, 0))
	s.logistics._put(int(pantry.uid), "fish", 5)
	_check(s.kitchen.spoil_check().is_empty(), "새벽에 장부에 올림 (어제 들어온 것), 아직 안 상함")
	s.day += 1
	var lines: Array[String] = s.kitchen.spoil_check()
	_check(s.logistics.store_amount(0, "fish") == 0 and s.logistics.store_amount(int(pantry.uid), "fish") == 5 and not lines.is_empty() and lines[0].contains("상했습니다"),
		"창고의 생선 5는 상하고 식재창고의 5는 그대로 (%s)" % [lines])
	# 저장 · 불러오기
	c.kitchen.dishes[int(hall.uid)] = {"roast": 3}
	hall.cooking = {"dish": "porridge", "left": 12.0}
	var copy := TerritoryLogic.from_dict(c.map, c.rules, JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(copy.kitchen.store_total(int(hall.uid)) == 3 and copy.by_uid(hall.uid).get("cooking", {}).get("dish", "") == "porridge" and copy.kitchen.made_ever.has("grilled_fish"),
		"저장: 음식 · 조리 중 · 만든 적 있는 음식")
	r = r


## C-027: 1일 첫 텃밭 4시간 · 10:00 「지붕」 · 14:00 늦은 지원자 · 처음 빈 땅
func _test_first_minutes() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.rules.migrate_per_day = 0
	_rich(t)
	t.food = 999
	var garden := _put_building(t, "garden", Vector2i(0, 0))
	t.book.set_job(t.book.people[0], "food", garden.uid)
	t.work_until(60)
	_check(String(garden.crop.stage) == "grow" and float(garden.crop.left) <= float(t.rules.garden_first_grow) and t.first_garden_done, "1일 첫 텃밭: 싹 튼 씨앗 → 4시간만 자람 (%s)" % [garden.crop])
	var garden2 := _put_building(t, "garden", Vector2i(4, 0))
	t.book.set_job(t.book.people[1], "food", garden2.uid)
	# 10:00 노숙자 「지붕」 (_flat은 집이 없어 모두 노숙)
	var lines: Array[String] = t.work_until(t.rules.roof_minute + 10)
	_check(t.roof_wish > 0 and lines.any(func(l: String) -> bool: return l.contains("지붕 밑에서 자고 싶어요")), "10:00 노숙자 한 명이 「지붕 밑에서 자고 싶어요」")
	var who: Dictionary = t.book.by_id(t.roof_wish)
	var hut := _put_building(t, "hovel", Vector2i(8, 0))
	t.book.set_home(who, hut.uid)
	t.work_until(t.minute + 20)
	_check(t.roof_wish == -1 and who.memories.any(func(m: Dictionary) -> bool: return m.text == "지붕이 생김" and m.value == t.rules.roof_mood), "집이 생기면 「고맙습니다」 · 기분 +5 「지붕이 생김」")
	_check(float(garden2.get("crop", {}).get("left", 0)) > float(t.rules.garden_first_grow) or String(garden2.get("crop", {}).get("stage", "sow")) == "sow", "두 번째 텃밭은 12시간 그대로")
	# 14:00 늦은 지원자: 어른이 더 많은 성별의 반대 · 벌목 솜씨
	var men: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "m").size()
	t.work_until(t.rules.late_applicant_minute + 10)
	var late: Dictionary = t.gate.applicants[-1] if not t.gate.applicants.is_empty() else {}
	_check(t.late_done and not late.is_empty() and late.person.gender == ("f" if men * 2 > t.book.people.size() else "m") and late.person.skills.has("wood"),
		"14:00 늦게 도착한 지원자 (성별 %s · 벌목 솜씨)" % [late.get("person", {}).get("gender", "?")])
	# 처음 빈 땅: 세바스 한 줄
	t.map.rows[5] = "F" + t.map.rows[5].substr(1)
	var got: Array[String] = []
	while t.ground(Vector2i(0, 5)) == "F":
		t.logistics.mine_cell("0,5", Vector2i(0, 5))
	got.append_array(t.logistics.lines)
	_check(t.first_clear_done and t.first_clear_cell == Vector2i(0, 5) and got.any(func(l: String) -> bool: return l.contains("땅이 생겼습니다")), "처음 빈 땅이 된 칸 → 반짝임 + 「땅이 생겼습니다」")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.late_done and copy.first_garden_done and copy.first_clear_done and copy.roof_wish == -1, "저장: 1일 장면 끝난 표시")


## C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤
func _test_lord_hunger() -> void:
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	_check(real.start_blood == 9, "시작 피(와인) 9: 하루 3 → 3일 18:00 마지막 3을 먹고 0")
	var t := _flat()
	t.blood = 0
	_check(t.lord_meal_result(false) == 15 and t.lord_hunger_days == 1, "1일째 굶음: 그 밤 −15%")
	_check(t.lord_meal_result(false) == 30 and t.lord_thirsty(), "이틀 연속: −30% · 목마른 영주")
	_check(t.lord_meal_result(true) == 0 and t.lord_hunger_days == 0, "먹으면 0일로")
	t.lord_hunger_days = 2
	t.minute = t.rules.hunger_event_minute
	var lines: Array[String] = []
	t._hunger_check(lines)
	_check(t.hunger_pending() and not lines.is_empty(), "사흘째 굶을 날 14:00: 「참지 못한 밤」 (%s)" % [lines])
	var sus: int = t.suspicion
	t.answer_hunger("resist")
	_check(t.suspicion == sus + 5 and t.lord_meal_result(false) == 45, "참는다: 의심 +5 · 그 밤 −45%")
	var b := _flat()
	b.blood = 0
	b.lord_hunger_days = 2
	b.minute = b.rules.hunger_event_minute
	b._hunger_check(lines)
	var victim: Dictionary = b.book.by_id(int(b.hunger_event.person))
	var fat: int = int(victim.fatigue)
	b.answer_hunger("bite")
	_check(b.blood == 10 and b.suspicion == 20 and int(victim.fatigue) == mini(fat + 40, 100) and victim.memories.any(func(m: Dictionary) -> bool: return m.text == "영주님이…" and m.value == -15),
		"문다: 피 +10 · 의심 +20 · 그 사람 피로 +40 · 기분 −15 「영주님이…」")
	_check(not b.hunger_pending() and b.answer_hunger("bite") == "", "하루 한 번")
	var copy := TerritoryLogic.from_dict(b.map, b.rules, JSON.parse_string(JSON.stringify(b.to_dict())))
	_check(copy.lord_hunger_days == 2 and String(copy.hunger_event.choice) == "bite", "저장: 굶은 날 · 오늘 사건")


func _test_ranges() -> void:
	var t := _flat()
	t.food = 999
	var house := _built(t, "house", Vector2i(0, 0))
	_built(t, "canteen", Vector2i(3, 0))
	t.residents = 10
	_plain(t)
	t.book.assign_homes()
	var p: Dictionary = t.book.people[0]
	_check(p.home == house.uid, "주거지가 생기면 성에서 주거지로 이사")
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "식당이 가까움" and r.value == 5), "식당 반경 8칸 안의 집: 기분 +5")
	_check(not t.book.near_castle(p) and t.book.fear_of(p) == 0, "성에서 먼 집: 뱀파이어 이웃 아님, 공포 0")
	var g := _flat()
	g.food = 999
	_built(g, "house", Vector2i(0, 0))
	g.residents = 10
	_plain(g)
	_rich(g)
	g.place("gallows", Vector2i(3, 0))
	g.advance_day()
	var q: Dictionary = g.book.people[0]
	_check(q.fear == 10 and g.book.mood_reasons(q).any(func(r: Dictionary) -> bool: return r.text == "교수대가 보임" and r.value == -5),
		"교수대 완공: 영지민 공포 +10 (한 번), 반경 6칸 집 기분 −5")
	g.advance_day()
	_check(q.fear == 10, "공포는 한 번만")
	g.demolish(g.buildings[-1].uid)
	_check(q.fear == 0, "교수대 철거: 공포 −10")


func _test_fatigue() -> void:
	var t := _flat()
	t.food = 999
	var b := _built(t, "tax_office", Vector2i(0, 0))
	_built(t, "barracks_rest", Vector2i(4, 0))
	t.companions = {"tax_officer": {"aptitude": "S", "level": 1, "fatigue": 50}, "hunter": {"aptitude": "B", "level": 1, "fatigue": 50}}
	t.assign("tax_officer", b.uid)
	t.advance_day()
	_check(t.companions.tax_officer.fatigue == 65 and t.companions.hunter.fatigue == 0, "감독하면 피로 +15, 숙소에서 쉬면 −60 (C-052)")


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
	t.gate.open_today()
	t.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	_check(t != null and t.residents == 3 and not run.roster().has("blacksmith") and run.prologue and run.territory_day() == 1 and t.day == 1 and t.first_days and run.next_night_day() == 3,
		"필드 런은 1일 낮(영지)부터, 떠돌이 3명·동료 없음 → 첫 사냥은 3일 밤 (C-020)")
	run.leave_territory()
	_check(not run.prologue and run.current_day() == 3, "출발 → 3일 밤")
	run.depart()
	run.depart()
	_check(run.tonight_party_ids() == ["lord"] and run.fatigue.is_empty(), "면접에서 안 받았으면 첫 밤은 영주 혼자 (볼크 · 마르타는 성문 면접으로, C-020 ⑥)")
	var field := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 3)
	field.recruit_points = run.recruit_points()
	_check(field.recruit_points.is_empty(), "필드 모닥불에 숨은 동료 없음 (볼크는 2일 성문 면접)")
	t.gate.offers = run.plan.interview_offers()
	t.day = 2
	var list: Array[Dictionary] = t.gate.open_today()
	var volk: int = list.find_custom(func(a: Dictionary) -> bool: return a.kind == "hidden" and a.unit == "blacksmith")
	_check(volk >= 0 and list[volk].person.name == "볼크" and int(list[volk].person.skills.get("smith", 0)) == 3 and t.gate.recommended_job(list[volk]) == "build",
		"2일 면접에 볼크 — 보통 지원자 모양 (C-026: 대장일 ★3 → 추천 건축)")
	t.gate.accept(volk, "build", 0)
	_check(t.gate.take_joined().is_empty() and t.residents == 4 and String(t.book.people[-1].get("companion_id", "")) == "blacksmith" and not run.roster().has("blacksmith"),
		"받으면 영지민 (영지민 4명 · 감찰에 셈, 아직 동료 아님)")
	var hall := _put_building(t, "canteen", Vector2i(130, 120))
	var marta: Dictionary = t.book.add(t.book.make("migrant", "human", {"name": "마르타", "gender": "f", "skills": {"cook": 3}}))
	marta.companion_id = "cook"
	t.book.set_job(marta, "owner", hall.uid)
	var shown: Array[String] = run._reveal_companions()
	_check(run.roster().has("blacksmith") and run.roster().has("cook") and t.residents == 3 and t.companions_revealed and shown.size() == 3,
		"3일 22:00 포탈이 열리면 둘이 동료로 드러남 (영지민 5 → 3, %s)" % [shown])
	_check(hall.assigned == "cook" and shown.any(func(l: String) -> bool: return l.contains("식당 주인은 그대로")), "마르타는 식당 주인 그대로 (동료로 앉음)")
	_check(shown.any(func(l: String) -> bool: return l.begins_with("볼크") and l.contains("하던 일 자리가 비었습니다")), "볼크가 하던 건축 자리는 빔")
	t.day = 1
	_check(run.tonight_party_ids() == ["lord", "blacksmith", "cook"] or run.tonight_party_ids().has("blacksmith"), "이 밤 파티에 볼크 (%s)" % [run.tonight_party_ids()])
	field.party_ids = run.tonight_party_ids()
	var joined_copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(joined_copy.recruited == ["blacksmith", "cook"] and joined_copy.territory.companions_revealed, "저장: 합류한 동료 · 드러남 표시")
	var lonely := RunState.new(load("res://data/run/stage1_field.tres"))
	lonely.start()
	lonely.leave_territory()
	lonely.rest_night()
	_check(not lonely.roster().has("blacksmith") and lonely.last_night.joined.is_empty(), "면접에서 안 받으면 볼크는 새벽에 찾아오지 않음")
	field.loot = {"blood": 100, "gold": 30, "wood": 8, "stone": 2, "meat": 2, "hide": 1, "residents": 3, "potion_small": 1}
	run.end_field_night(field)
	_check(t.blood == 100 and t.gold == t.rules.start_gold + 30 and t.wood == t.rules.start_wood + 8 and t.stone == t.rules.start_stone + 2 and t.food == 30 and t.logistics.stock("meat") == 6, "피(상한 100까지, C-022)·금화는 바로, 나무·돌은 창고 (60칸), 식량은 급식소가 없어 땅 더미 (피 %d 금화 %d 나무 %d 돌 %d 식량 %d, C-021)" % [t.blood, t.gold, t.wood, t.stone, t.food])
	var portal: Vector2i = t.logistics.portal_door()
	_check(t.logistics.piled("meat") == 0 and t.kitchen.store_total(int(t.buildings[0].uid)) == 30, "고기 2 → 고기 재료 6은 창고에, 세바스의 빵 30인분 그대로 (C-024, 포탈 %s)" % portal)
	_check(t.residents == 6 and t.items.get("hide") == 1 and run.inventory.potion_small == 4, "길 잃은 사람 → 영지민 +3 (3 → 6), 가죽 → 영지 재료, 포션 → 소지품")

	run.night_index = 3
	run.sync_companions_to_territory()
	t.day = 7  # 감찰 뒤 (처음 3일 잠금이 풀림)
	_rich(t)
	t.residents = 40
	t.buildings.clear()
	var o: Vector2i = t.map.legacy_offset  # 256 지도: 옛 본 분지가 가운데 (C-010)
	_check(t.place("tax_office", o + Vector2i(12, 7)) and t.place("hunting_lodge", o + Vector2i(12, 10)), "성 옆 빈 땅에 징세소·사냥막")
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
	_check(run.fatigue.tax_officer == 65, "낮에 감독하면 피로 +15가 런에 반영")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.buildings.size() == 2 and copy.territory.buildings[0].assigned == "tax_officer" and copy.fatigue.tax_officer == 65, "저장 → 불러오기: 영지·배치·피로")


func _test_upgrade() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	var lodge := _built(t, "hunting_lodge", Vector2i(0, 0))
	t.gold = 100
	t.wood = 100
	t.stone = 100
	_check(t.upgrade_block_reason(lodge.uid).begins_with("가죽 부족"), "2레벨: 밤 재료(가죽 3) 없으면 못 올림 (%s)" % t.upgrade_block_reason(lodge.uid))
	t.items["hide"] = 3
	var cost: Dictionary = t.upgrade_cost(lodge)
	_check(cost == {"plank": 12, "hide": 3}, "비용: 나무 15 × 1.5 = 23 → 판자 12 (업그레이드는 가공 재료, C-021) + 가죽 3 (%s)" % cost)
	_check(t.upgrade(lodge.uid) and t.available("hide") == 0 and lodge.need == {"plank": 12, "hide": 3} and t.under_construction() == 1,
		"업그레이드 주문: 재료는 건축 영지민이 사냥막으로 날라 옴 (C-009), 건축 1명")
	t.residents = 10
	_plain(t)
	t.book.set_job(t.book.people[-1], "food", lodge.uid)
	t.food = 100
	var yield1: float = float(t.daily_yield(lodge).get("meat", 0.0))
	t.book.people[-1].fatigue = 0
	t.advance_day()
	t.book.people[-1].fatigue = 0  # 피로 단계 (C-052) 빼고 레벨 효과만 비교
	_check(lodge.level == 2 and lodge.need.is_empty(), "재료가 다 오고 건축 영지민이 15초 지으면 레벨이 오름")
	var yield2: float = float(t.daily_yield(lodge).get("meat", 0.0))
	_check(yield1 > 0.0 and is_equal_approx(yield2, yield1 * 1.5), "2레벨 사냥막: 작업 시간 ÷ 1.5 → 산출 +50%% (%.1f → %.1f)" % [yield1, yield2])
	_check(t.night_bonuses() == ["sight_minus_10"], "밤 보너스: 적 시야 -10%")
	t.items["hide"] = 9
	t.items["ash_fur"] = 1
	_rich(t)
	_check(t.upgrade_block_reason(lodge.uid) == "3레벨은 영지 2단계부터", "3레벨은 영지 2단계부터")
	t.stage = 2
	_check(t.upgrade(lodge.uid), "영지 2단계: 3레벨 (가죽 5 + 잿빛 털 1)")
	_deliver(t)
	t.advance_day()
	_check(t.night_bonuses() == ["sight_minus_10", "cards_ready"] and t.upgrade_block_reason(lodge.uid) == "최고 레벨", "3레벨: 보너스 둘 다, 더는 못 올림")
	var tax := _built(t, "tax_office", Vector2i(4, 0))
	_check(t.upgrade_block_reason(tax.uid) == "업그레이드 없음", "징세소는 업그레이드 없음 (주요 건물 12개만)")


func _test_artisans() -> void:
	var t := _flat()
	t.rules = t.rules.duplicate()
	t.book.add_new(3, "migrant")
	var p: Dictionary = t.book.people[0]
	p.skills = {"smith": 1}
	p.traits = []
	var smelter: Dictionary = _hut(t, "smelter", Vector2i(1, 1), [p])
	var report: Array[String] = []
	for i in 3:
		t.book.daily_growth(report)
	_check(int(p.skills.smith) == 2 and int(p.exp.smith) == 30, "칸에서 3일: 경험 30 → ★2")
	for i in 5:
		t.book.daily_growth(report)
	_check(int(p.skills.smith) == 3 and p.grade == "skilled" and (p.trait_offer as Array).size() == 2 and String(p.title).begins_with("제련공"), "8일: ★3 숙련 · 특성 2개 제안 · 직함 「%s」" % p.get("title", ""))
	var pick: String = p.trait_offer[0]
	_check(t.book.choose_trait(p, pick) and p.traits.has(pick) and (p.trait_offer as Array).is_empty(), "특성 하나 고름")
	for i in 30:
		t.book.daily_growth(report)
	_check(int(p.skills.smith) == 4 and int(p.exp.smith) >= 300, "★4에서 멈춤: ★5는 장인 밑에서만 (경험 %d)" % int(p.exp.smith))
	# 장인 포로: 「?」 → 다음 날 공개 → 설득 → 영지민 장인
	t.castle.add_artisan_prisoner("forge_master")
	var q: Dictionary = t.castle.prisoners[-1]
	_check(String(q.name).ends_with("「?」") and t.artisan_kinds().has("forge_master"), "장인 포로는 「?」, 한 종류 한 명 (이미 있음으로 셈)")
	t.day += 1
	t.castle.reveal_artisans()
	_check(String(q.name) == "드워프 화덕장이", "하루 지나면 정체 공개")
	t.rules.persuade_base = 1.0
	t.castle.prisoner_action(int(q.id), "persuade")
	var master: Dictionary = t.book.people[-1]
	_check(t.castle.prisoners.is_empty() and master.artisan == "forge_master" and int(master.skills.smith) == 4 and master.race == "dwarf", "설득 → 영지민 장인 (드워프 · 대장일 ★4)")
	t.book.seat(master, int(smelter.uid))
	_check(is_equal_approx(t.masterwork(smelter), 1.0) and t.book.master_of(smelter) == master, "맞는 건물(제련소)에 앉으면 명품")
	smelter.input = {"ore": 5}
	t.logistics._produce_one(smelter, "day")
	_check(int(smelter.output.get("iron", 0)) == 2, "명품 제련소: 철 ×2")
	t.book.daily_growth(report)
	_check(int(p.skills.smith) == 5 and p.heir == "forge_master", "장인 밑에서 ★5 → 후계자")
	t.book.set_job(master, "")
	_check(is_equal_approx(t.masterwork(smelter), 0.5), "장인이 없어도 후계자가 있으면 명품 절반")
	# 설계도
	_check(t.build_lock("bat_nest").contains("설계도") and t.grant_blueprint(t.rng, "bat_nest") == "bat_nest" and t.build_lock("bat_nest") == "", "설계도를 얻으면 그 건물이 열림 (영지에 하나)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	var cp: Dictionary = copy.book.by_id(int(p.id))
	_check(int(cp.exp.smith) == int(p.exp.smith) and cp.heir == "forge_master" and copy.blueprints.has("bat_nest"), "경험 · 후계자 · 설계도 저장")
	# 밤의 전리품 (C-054): 📐 설계도 · 👤 찾아온 사람
	var run := _field_run()
	run.edict_offer = PackedStringArray(["blueprint:lord_hall", "visitor:farm", "visitor:wood:crone"])
	_check(run.spoil_info("blueprint:lord_hall").name == "영주의 연회장" and run.spoil_info("visitor:wood:crone").name == "숲의 노파", "전리품 글: 설계도 · 찾아온 장인")
	var before: int = run.territory.book.people.size()
	_check(run.pick_spoil("blueprint:lord_hall") and run.territory.blueprints.has("lord_hall"), "설계도 전리품 → 그 건물 열림")
	run.edict_offer = PackedStringArray(["visitor:wood:crone"])
	_check(run.pick_spoil("visitor:wood:crone") and run.territory.book.people.size() == before + 1 and run.territory.book.people[-1].artisan == "crone", "찾아온 장인이 바로 영지민으로")
	var drawn: int = 0
	for i in 40:
		run.rng.seed = i
		var v: String = run._random_visitor()
		drawn += 1 if v.get_slice_count(":") > 2 else 0
	_check(drawn > 0 and drawn < 20, "찾아온 사람은 가끔 장인 (%d/40)" % drawn)


func _test_fields() -> void:  # C-052: 농가 반경 · 밭 구역 드래그 · 젖은 땅 · 씨 뿌림 → 다음 날 익음 → 거둠
	var m := TerritoryMapData.new()
	m.rows = PackedStringArray(["WWWWWWWWWWWW", "............", "............", "............", "............", "............", "............", "............", "............", "...CC.......", "...CC.......", "............"])
	var t := TerritoryLogic.new(m, _rules2())
	t.rng.seed = 5
	_real_cellar(t)
	t.logistics.piles.clear()
	t.food = 999
	t.rules.migrate_per_day = 0
	var farmer: Dictionary = t.book.people[0]
	_check(t.field_block_reason(Vector2i(2, 2)) == "농가 반경 밖", "농가가 없으면 밭 못 둠")
	var farm: Dictionary = _hut(t, "farm", Vector2i(7, 3), [farmer])
	_check(t.is_wet(Vector2i(2, 2)) and not t.is_wet(Vector2i(8, 8)), "젖은 땅: 물에서 3칸 안 (2,2) 젖음 · (8,8) 마름")
	var f: Dictionary = t.field_box(Rect2i(5, 1, 3, 2))
	_check(int(f.added) == 6 and t.fields.size() == 6, "밭 구역 드래그: 농가 반경 · 젖은 땅 6칸 (%s)" % f)
	var dry: Dictionary = t.field_box(Rect2i(6, 7, 1, 1))
	_check(int(dry.added) == 0 and int(dry.dry) == 1, "마른 땅은 밭이 안 됨")
	_check(t.logistics.range_targets(farm).size() == 6, "농부 할 일: 빈 밭 6칸")
	t.advance_day()
	var growing: int = t.fields.values().filter(func(x: Dictionary) -> bool: return x.stage == "growing").size()
	_check(growing >= 3, "농부가 씨를 뿌림 (자라는 밭 %d)" % growing)
	t.start_day()
	var ripe: int = t.fields.values().filter(func(x: Dictionary) -> bool: return x.stage == "ripe").size()
	_check(ripe == growing, "다음 날 아침 익음 (%d)" % ripe)
	var grain: int = t.logistics.stock("grain") + t.logistics.piled("grain")
	t.advance_day()
	_check(t.logistics.stock("grain") + t.logistics.piled("grain") >= grain + t.rules.field_yield, "익은 밭을 거둠 → 곡식 (%d → %d)" % [grain, t.logistics.stock("grain") + t.logistics.piled("grain")])
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.fields == t.fields, "밭 저장")
	_check(int(t.field_box(Rect2i(5, 1, 3, 2)).removed) == 6 and t.fields.is_empty(), "밭만 다시 드래그 = 지움")


func _test_gather() -> void:  # C-052: 채집소는 반경 안만 (벌목장 · 채석장 = 표시한 숲 · 바위, 채집꾼 = 약초 · 버섯, 숲지기 = 묘목)
	var m := TerritoryMapData.new()
	m.rows = PackedStringArray(["FRHM....", "........", "........", "...CC...", "...CC...", "........", "........", "........"])
	var t := TerritoryLogic.new(m, _rules2())
	t.rng.seed = 3
	_real_cellar(t)  # 이 작은 지도엔 시작 창고가 안 들어감 → 시험용 보관 칸
	t.logistics.piles.clear()  # 창고가 없어 땅에 쌓인 시작 자원
	t.wood = 0  # 보관 칸(나무 40 · 돌 40)을 비워 캔 것이 들어갈 자리
	t.stone = 0
	t.food = 999  # 열흘 넘게 굶지 않게 (C-024: 사람이 떠나면 캘 사람이 없음)
	t.rules.migrate_per_day = 0
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var yard: Dictionary = _hut(t, "lumber_yard", Vector2i(0, 5), [hans])
	var pit: Dictionary = _hut(t, "quarry", Vector2i(5, 5), [greta])
	_check(t.logistics.range_targets(yard).is_empty() and t.logistics.range_idle(yard.uid) and t.idle_people().size() == 2, "표시가 없으면 벌목장 · 채석장 칸 영지민도 노는 영지민")
	t.clear_box(Rect2i(0, 0, 1, 1), "F")
	t.clear_box(Rect2i(1, 0, 1, 1), "R")
	_check(t.logistics.range_targets(yard) == ["0,0"] and t.logistics.range_targets(pit) == ["1,0"] and t.idle_people().is_empty(), "반경 안 표시한 숲 · 바위 → 할 일 (노는 영지민 0)")
	var wood: int = t.wood
	var stone: int = t.stone
	t.advance_day()
	_check(t.wood >= wood + 3 and t.stone >= stone + 3, "숲 40분 → 나무 3 · 바위 60분 → 돌 3, 칸 영지민이 창고로 나름 (나무 +%d 돌 +%d)" % [t.wood - wood, t.stone - stone])
	_check(t.node_amount(Vector2i(0, 0)) < t.node_max(Vector2i(0, 0)), "표시한 숲도 남은 양이 줄어듦 (C-025, %d/%d)" % [t.node_amount(Vector2i(0, 0)), t.node_max(Vector2i(0, 0))])
	t.residents = 4
	var elsie: Dictionary = t.book.people[2]
	_hut(t, "forager_hut", Vector2i(5, 1), [elsie])
	t.advance_day()
	_check(int(t.items.get("herb", 0)) >= 1 and int(t.items.get("mushroom", 0)) >= 1, "채집꾼: 반경 안 약초밭 · 버섯은 표시 없이 줄지 않고 계속 캠 (약초 %d 버섯 %d)" % [t.items.get("herb", 0), t.items.get("mushroom", 0)])
	for i in 10:
		t.advance_day()
	_check(t.ground(Vector2i(0, 0)) == "." and not t.clear_orders.has("0,0"), "다 벤 숲은 빈 땅 · 표시에서 빠짐 (C-025)")
	_check(t.idle_people().has(hans), "벌목장 반경에 숲이 떨어지면 나무꾼은 노는 영지민")
	var keeper: Dictionary = t.book.people[3]
	var forester: Dictionary = _hut(t, "forester", Vector2i(0, 1), [keeper])
	_check(t.logistics.range_targets(forester) == ["0,0"], "숲지기: 반경 안 베어 낸 숲 자리 = 심을 칸")
	t.advance_day()
	_check(t.saplings.has("0,0") and t.ground(Vector2i(0, 0)) == ".", "숲지기가 묘목을 심음 (아직 빈 땅)")
	for i in t.rules.sapling_days:
		t.advance_day()
		t.start_day()
	_check(t.ground(Vector2i(0, 0)) == "F" and t.node_amount(Vector2i(0, 0)) == t.node_max(Vector2i(0, 0)) and not t.saplings.has("0,0"), "%d일 뒤 묘목 → 숲 (나무 가득)" % t.rules.sapling_days)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.saplings == t.saplings, "묘목 저장")
	for p in t.book.people:
		p.fear = 70
	var blood: int = t.blood
	t.advance_day()
	_check(t.blood == mini(blood + 2, t.blood_cap()), "버섯 동굴: 공포 60↑ 하루 처음 캔 버섯에 피버섯 피 +2")
	# 반경 밖 표시는 아무도 안 캠 → 경고
	var f := _flat()
	f.map.rows[19] = f.map.rows[19].substr(0, 19) + "F"
	var far_yard: Dictionary = _hut(f, "lumber_yard", Vector2i(0, 0), [f.book.people[0]])
	f.clear(Vector2i(19, 19))
	_check(f.logistics.range_targets(far_yard).is_empty() and f.warnings().any(func(w: Dictionary) -> bool: return w.id == "far_orders"), "벌목장 반경 밖의 표시 → 「반경 밖」 경고")


func _test_night_bonuses() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.recruit("blacksmith")
	run.prologue = false
	var t: TerritoryLogic = run.territory
	t.stage = 2
	for id in ["smithy", "hospital", "canteen", "hunting_lodge", "barracks_rest", "gallows"]:  # C-022: 혈창고 → 병원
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
	logic.start()
	_check(lord.cooldowns.is_empty(), "사냥막 3레벨: 전투 시작 때 영주 카드가 모두 차 있음")
	_check(logic.units.all(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER or u.has_status(BattleTypes.Status.WEAKEN)), "교수대 3레벨: 적 전원 약화")
	run.depart()
	_check(run.fatigue.blacksmith == 0, "출정 피로 0 (C-052, 숙소 2레벨 보너스도 0)")
	_check(is_equal_approx(run.enemy_sight_scale(), 0.9), "사냥막 2레벨: 적 시야 ×0.9")


func _field_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.territory.gate.open_today()
	run.territory.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	run.recruit("blacksmith")
	run.prologue = false
	run.territory.rng.seed = 5
	run.rng.seed = 5
	run.recruit("blacksmith")  # 1일 밤 숲길 끝에서 찾았다고 침
	return run


## C-055: 칙령 효과 · 태그 보너스 (cards.md 5장, card-list.md)
func _test_edict_effects() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.edicts.append("iron_curfew")
	_check(t.has_edict("iron_curfew"), "영지도 같은 칙령을 봄")
	run.edicts.clear()
	var fear0: int = t.fear
	run.edicts.assign(["iron_curfew"])
	_check(t.book.people.is_empty() or t.fear == mini(fear0 + 10, 100), "철의 통금 공포 +10 (%d → %d)" % [fear0, t.fear])
	# 피 태그 2장: 피 +15%
	run.edicts.assign(["sharp_fangs", "lord_of_thirst"])
	t.blood = 0
	run._deposit("blood", 20)
	_check(t.edict_blood(20) == 23 and t.blood == mini(23, t.blood_cap()), "피 태그 2장: 피 획득 +15%")
	# 전투: 송곳니 · 공포의 기운 · 차가운 눈빛 · 불사의 관 (밤에 한 번)
	run.edicts.clear()
	var plain: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var atk_plain: int = BattleLogic.from_encounter(plain, run).get_lord().data.attack
	run.edicts.assign(["sharp_fangs", "dread_aura", "undying_coffin"])
	var enc: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(is_equal_approx(float(enc.edicts.get("sharp_fangs", 0)), 10.0) and enc.edicts.has("dread_aura") and enc.edicts.has("undying_coffin") and int(enc.edicts.tag_blood) == 2, "전투에 칙령 수치 · 태그 단계")
	var logic := BattleLogic.from_encounter(enc, run)
	logic.start()
	var enemies: Array = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	_check(enemies.all(func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.WEAKEN)), "공포의 기운: 전투 시작 적 전원 약화")
	var lord: BattleUnit = logic.get_lord()
	lord.take_damage(lord.hp + 50)
	logic._undying_coffin(lord)
	_check(lord.hp == maxi(floori(lord.data.max_hp * 0.3), 1) and logic.coffin_used, "불사의 관: 쓰러지면 HP 30%%로 (%d)" % lord.hp)
	run.record_battle(logic, enc)
	_check(run.has_edict("undying_coffin") and not run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST).edicts.has("undying_coffin"), "불사의 관은 부서지지 않고 그 밤엔 다시 안 걸림")
	run._reset_night_edicts()
	_check(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST).edicts.has("undying_coffin"), "다음 밤엔 다시")
	# 갈증의 군주: 영지 피 50마다 +3%
	run.edicts.assign(["lord_of_thirst"])
	t.blood = 100
	var atk: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	_check(atk == roundi(atk_plain * 1.06), "갈증의 군주: 피 100 → 영주 공격력 +6%% (%d → %d)" % [atk_plain, atk])
	# 굶주린 밤: 그날 밤 첫 전투만 +20%
	run.edicts.assign(["hungry_night"])
	t.blood = 0
	run.battles_tonight = 0
	var hungry: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	run.battles_tonight = 1
	var later: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	_check(hungry == roundi(atk_plain * 1.2) and later == atk_plain, "굶주린 밤: 첫 전투만 +20%% (%d · %d)" % [hungry, later])
	# 핏빛 계약: 영주 최대 HP −20% · 카드 재사용 −30%
	run.edicts.clear()
	var hp_plain: int = BattleLogic.from_encounter(plain, run).get_lord().data.max_hp
	run.edicts.assign(["blood_pact"])
	var pact_logic := BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run)
	_check(pact_logic.get_lord().data.max_hp < hp_plain and is_equal_approx(pact_logic.edict_cooldown_cut(), 0.3), "핏빛 계약: 최대 HP ↓ · 재사용 −30%")
	# 밤 지도: 박쥐 떼 · 그림자 군주 · 새벽 지각생 · 피 냄새 맡는 개 · 관 밖의 새벽 · 그림자 4장
	run.edicts.clear()
	var base_night: NightMapLogic = run.make_night_map()
	run.edicts.assign(["bat_swarm", "shadow_lord", "late_return", "blood_hound"])
	var night: NightMapLogic = run.make_night_map()
	_check(night.bat_left == base_night.bat_left + 1, "박쥐 떼: 박쥐 변신 +1")
	_check(night.night_length == base_night.night_length + 60 and night.no_fog and night.pins.values().all(func(p: Dictionary) -> bool: return not p.fog), "그림자 군주: 밤 +1시간 · 안개 없음")
	_check(night.sun_grace == 30 and night.scent_free, "새벽 지각생 30분 · 피 냄새 비용 0")
	run.edicts.assign(["outside_dawn", "bat_swarm", "sebas_wit", "night_atlas"])
	night = run.make_night_map()
	_check(night.night_length == base_night.night_length + 120 + 60, "관 밖의 새벽 +2시간 · 그림자 4장 +1시간")
	var loaded: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(loaded.night_length == night.night_length and loaded.sun_grace == night.sun_grace, "중단 저장에도 밤 길이 · 칙령 값")
	# 밤의 지도책: 새로 밝힌 자리마다 이동 −1% (다음 밤부터)
	night.revealed = 5
	run.end_night_map(night)
	_check(is_equal_approx(run.edict_value("night_atlas"), 5.0) and is_equal_approx(run.make_night_map().move_mult, 0.95), "밤의 지도책: 5곳 → 이동 −5%")
	# 그림자 2장 · 세바스의 입담: 의심 사건 +10 → 절반 5 → −20% = 4
	run.edicts.assign(["sebas_wit", "night_atlas"])
	t.suspicion = 0
	t.secret.add(10)
	_check(t.suspicion == 8, "그림자 2장: 의심 +10 → +8")
	run.edicts.assign(["night_atlas"])
	var plain_chance: float = t.secret.excuse_chance()
	run.edicts.assign(["sebas_wit", "night_atlas"])
	_check(is_equal_approx(t.secret.excuse_chance(), minf(plain_chance + 0.2, 1.0)), "세바스의 입담: [둘러댐] 성공 +20%%p (C-057)")
	# 영지: 생산 배율 · 건설 시간 · 헌혈 · 창고
	run.edicts.assign(["night_workshop", "busy_hands", "golden_ledger"])
	t.gold = 250
	_check(is_equal_approx(t.edict_production_mult(), 1.0 + (15 + 10 + 2 * 2) / 100.0), "번영 2장 +10%% · 밤샘 공방 +15%% · 황금 장부 금화 200 → +4%% (%.2f)" % t.edict_production_mult())
	_check(is_equal_approx(t.edict_build_mult(), 0.8), "부지런한 망치: 건설 −20%")
	run.edicts.assign(["tithe_box", "benevolent_lord"])
	_check(is_equal_approx(t.edict_donation_mult(), 1.4), "헌금함 +20% · 자애로운 영주 +20% 헌혈")


func _test_road_speed() -> void:
	var t := _flat()
	t.logistics.walkable(Vector2i(1, 1))  # 길찾기 만들기
	var a: Dictionary = {"cell": Vector2i(2, 2), "path": [Vector2i(3, 2)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0), "맨땅 한 칸 1")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	a = {"cell": Vector2i(2, 2), "path": [Vector2i(3, 2)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0 / 1.5), "도로에서 도로로 ×1.5 (%.2f)" % a.step_cost)
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(4, 2)), 1.0 / 1.5), "길찾기도 도로 칸을 싸게")
	t.edict_set.equipped.assign(["stone_roads"])
	_check(is_equal_approx(t.road_speed(), 1.75), "칙령 「돌길 장려」 ×1.75")
	t.edict_set.equipped.clear()
	t.remove_road(Vector2i(4, 2))
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(4, 2)), 1.0), "도로를 지우면 길찾기도 원래대로")


func _test_supervise() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	var info := func() -> Dictionary: return {"fatigue": 0, "level": 1, "aptitude": "B"}
	t.companions = {"hunter": info.call(), "alchemist": info.call(), "wolf_child": info.call(), "cook": info.call()}
	var lodge: Dictionary = _hut(t, "hunting_lodge", Vector2i(0, 0), [t.book.people[0]])
	_check(t.assign("hunter", lodge.uid) and t.special(lodge, "hunter"), "리라 → 사냥막 감독: 맞는 건물 (특수 효과)")
	t.work_until(t.minute + 40)
	var walker: Dictionary = t.logistics.agents.get("c:hunter", {})
	_check(not walker.is_empty() and walker.cell == t.logistics.door(lodge.uid), "감독 동료는 성에서 그 건물 문 앞으로 걸어감")
	t.work_until(t.minute + 300)
	var meat: int = t.logistics.stock("meat") + t.logistics.piled("meat") + t.logistics.in_transit("meat") + int(lodge.get("output", {}).get("meat", 0))
	_check(meat >= 2 and meat % 2 == 0, "리라 감독: 사냥막 고기 ×2 (만든 고기 %d)" % meat)
	var run := _field_run()
	run.territory.companions["hunter"] = info.call()
	var lodge2: Dictionary = _hut(run.territory, "hunting_lodge", _spot_near(run.territory, "hunting_lodge", Vector2i(0, 0)), [run.territory.book.people[0]])
	run.territory.assign("hunter", lodge2.uid)
	_check(run.make_night_map().extra_battle_pins == 1, "리라 감독: 다음 밤 사냥 핀 +1")
	# 루: 반경 안 묘목 자람 ×2
	var keeper: Dictionary = _hut(t, "forester", Vector2i(14, 0), [t.book.people[1]])
	t.map.rows[1] = t.map.rows[1].substr(0, 15) + "F" + t.map.rows[1].substr(16)
	t.cleared["15,1"] = true
	t.plant_sapling(Vector2i(15, 1))
	_check(int(t.saplings["15,1"]) == t.day + t.rules.sapling_days, "루 없이: 묘목 %d일" % t.rules.sapling_days)
	t.saplings.clear()
	t.assign("wolf_child", keeper.uid)
	t.plant_sapling(Vector2i(15, 1))
	_check(int(t.saplings["15,1"]) == t.day + ceili(t.rules.sapling_days * 0.5), "루 감독: 묘목 자람 ×2")
	# 피로 80↑: 하루가 끝나면 감독을 그만둠
	t.companions.hunter.fatigue = 75
	var report: Array[String] = t.advance_day()
	_check(t.assigned_building("hunter").is_empty() and report.any(func(l: String) -> bool: return l.contains("감독을 그만두고")), "피로 80↑ → 감독 해제 · 보고 한 줄")


func _test_suspicion_rule() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.day = 9
	t.first_days = false
	t.residents = 40
	t.food = 999
	var sec: SecretLogic = t.secret
	for pair: Array in [[0, "평온"], [30, "소문"], [60, "감시"], [80, "수배"], [100, "발각"]]:
		t.suspicion = int(pair[0])
		_check(sec.stage_name() == pair[1], "의심 %d → %s" % pair)
	# 성장: 영지민 ÷ 20
	t.suspicion = 20
	sec.ledger.clear()
	var report: Array[String] = []
	for p in t.book.people:
		t.book.set_home(p, 0)
	sec.daily(report)
	_check(report.any(func(l: String) -> bool: return l.contains("성장 +2") and l.contains("하루 -5")), "성장: 영지민 40 ÷ 20 = +2, 새벽 내역 한 줄 (%s)" % [report])
	# 장날 · 면접
	t.suspicion = 40
	_check(t.castle.price_of({"price": 100}) == 110, "소문: 장날 +10%%")
	# 교회 헌금: 단계별 금화, 하루 1번
	t.gold = 500
	_check(sec.tithe_cost() == 80 and sec.pay_tithe() != "" and t.suspicion == 30 and t.gold == 420 and sec.tithe_block_reason() == "오늘은 이미 냄", "교회 헌금: 소문 금화 80 → −10, 하루 1번")
	# 마녀 재판: 60↑ 처음 된 다음 날 제안 → 18:00 재판
	t.suspicion = 55
	sec.add(10)
	_check(not sec.trial_open(), "60↑가 된 날엔 아직 재판 제안 없음")
	t.day = 10
	var dawn: Array[String] = []
	sec.morning(dawn)
	_check(sec.trial_open() and dawn.any(func(l: String) -> bool: return l.contains("마녀 재판")), "다음 날 새벽: 세바스가 마녀 재판 제안")
	var accused: Dictionary = t.book.people[3]
	var n0: int = t.book.people.size()
	_check(sec.schedule_trial(int(accused.id)) != "" and not sec.trial_open(), "영지민을 고름 → 오늘 18:00")
	t.minute = t.rules.trial_minute
	var before: int = t.suspicion
	var judged: Array[String] = sec.run_trial()
	var expect: int = t.rules.trial_value_gossip if t.book.has_trait(accused, "gossip") or t.book.has_trait(accused, "pious") else t.rules.trial_value
	_check(not judged.is_empty() and t.suspicion == maxi(before - expect, 0) and t.book.people.size() < n0 and t.book.by_id(int(accused.id)).is_empty(), "18:00 재판: 의심 −%d · 그 사람 떠남" % expect)
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text.begins_with("마녀 재판")), "모두 기분 −5 (3일)")
	t.day = 12
	_check(not sec.trial_open(), "7일에 1번")
	# 가짜 뱀파이어 사냥: 50↑, 다음 날 −20
	t.suspicion = 70
	_check(sec.fake_hunt() and not sec.fake_hunt_open(), "밤 1번")
	t.day = 13
	dawn.clear()
	sec.morning(dawn)
	_check(t.suspicion == 50 and dawn.any(func(l: String) -> bool: return l.contains("뱀파이어의 시체")), "다음 날 새벽 −20")
	_check(sec.fake_hunt(), "7일에 2번까지")
	t.day = 14
	_check(not sec.fake_hunt_open(), "세 번째는 안 됨")
	# 공포의 길 · 자애의 길
	for p in t.book.people:
		p.fear = 80
	t.suspicion = 0
	sec.add(10)
	_check(sec.fear_path() and sec.path_name() == "공포의 길" and t.suspicion == 7, "공포의 길: 의심 오름 −30%% (10 → 7)")
	for p in t.book.people:
		p.fear = 0
		t.book.add_memory_text(p, "test_joy", "기쁨", 40, 3)
	_check(sec.kind_path(), "자애의 길: 기분 평균 70↑ (%d)" % t.book.average_mood())
	t.suspicion = 30
	sec.ledger.clear()
	report.clear()
	sec.daily(report)
	_check(t.suspicion == 30 + t.book.people.size() / 20 - 8, "자애의 길: 하루 감소 −8 (%d)" % t.suspicion)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.fake_hunt_days.size() == 2 and copy.secret.trials_done == 1 and copy.secret.tithe_day == sec.tithe_day, "저장: 헌금 · 재판 · 가짜 사냥")


func _test_road_network() -> void:
	var t := _flat()
	_rich(t)
	t.rules.build_needs_road = true
	_check(t.place_block_reason("house", Vector2i(2, 2)).begins_with("도로에 이어진"), "도로가 없으면 못 지음")
	t.lay_start_roads()
	_check(t.is_road(Vector2i(7, 7)) and t.is_road(Vector2i(12, 10)) and not t.is_road(Vector2i(9, 9)), "새 게임: 영주 집 둘레 도로 한 바퀴")
	_check(t.place_block_reason("house", Vector2i(13, 9)) == "", "도로 옆은 지을 수 있음 (%s)" % t.place_block_reason("house", Vector2i(13, 9)))
	_check(t.place_block_reason("house", Vector2i(2, 2)) != "", "멀리 떨어진 곳은 아직 못 지음")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(6, 7), Vector2i(2, 7)))
	t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 6), Vector2i(2, 4)))
	_check(t.place_block_reason("house", Vector2i(3, 4)) == "", "도로를 이어 깔면 거기까지 지을 수 있음")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(16, 2), Vector2i(17, 2)))
	_check(t.place_block_reason("house", Vector2i(16, 3)) != "", "영주 집과 안 이어진 도로 옆은 안 됨")
	t.rules.build_needs_road = false


func _test_growth_paths() -> void:
	var run := _field_run()
	run.levels["blacksmith"] = 3
	var pick: Dictionary = run.next_skill_pick()
	_check(pick.get("unit_id", "") == "blacksmith" and Array(pick.ids) == ["brace", "shield_bash"], "볼크 3레벨: ① 수호 탱커 vs ② 반격 전사 두 장 (%s)" % [pick.get("ids", [])])
	_check(String(run.pick_text("blacksmith", "brace").path).begins_with("① 수호 탱커"), "고를 때 방향 이름이 보임")
	run.choose_skill("brace")
	run.levels["blacksmith"] = 5
	pick = run.next_skill_pick()
	_check(Array(pick.ids).size() == 2 and String(pick.ids[0]).begins_with("perk:"), "5레벨: 특기 2장 중 1장")
	run.choose_skill(String(pick.ids[0]))
	_check(Array(run.perks.blacksmith).size() == 1, "특기를 고름")
	for lv in [6, 9]:
		run.levels["blacksmith"] = lv
		pick = run.next_skill_pick()
		var first: String = String(pick.ids[0])
		_check(run.choose_skill(first, run.cards_of("blacksmith")[0]) or run.choose_skill(first), "%d레벨: ① 고름" % lv)
	_check(run.path_complete("blacksmith") == 0, "같은 방향 세 번 → 완성 보너스 ①")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var base: UnitData = load("res://data/units/blacksmith.tres")
	var volk: UnitData = run.party_member(encounter, encounter.party.find(base))
	_check(volk.max_hp >= roundi(base.at_level(9).max_hp * 1.2), "완성 보너스 ①: 최대 HP +20%% (%d)" % volk.max_hp)
	# 영주: 다 배우면 카드 다듬기
	var lord: UnitData = load("res://data/units/lord.tres")
	for sid in lord.levelup_skills:
		run.learn("lord", sid)
	run.levels["lord"] = 2
	run.skill_done["lord"] = 1
	pick = run.next_skill_pick()
	_check(pick.get("unit_id", "") == "lord" and String(pick.ids[0]).begins_with("refine_cd:") and String(pick.ids[1]).begins_with("refine_pow:"), "영주가 다 배우면 카드 다듬기: 재사용 −15% / 효과 +20%")
	var card_id: String = String(pick.ids[1]).get_slice(":", 1)
	run.choose_skill(String(pick.ids[1]))
	var plain: SkillData = RunState.load_card(card_id)
	_check(is_equal_approx(run._refined(lord, plain).power, plain.power * 1.2), "다듬은 카드: 효과(배율) +20%")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.path_complete("blacksmith") == 0 and Array(copy.perks.blacksmith).size() == 1 and int(copy.lord_refines[card_id].pow) == 1, "방향 · 특기 · 다듬기 저장")
	# 장신구 효과 (C-056)
	var plug: Dictionary = run.add_gear("dwarf_earplug")
	run.equip("lord", int(plug.uid))
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord_unit: BattleUnit = logic.get_lord()
	_check(logic.is_immune(lord_unit, BattleTypes.Status.STUN), "드워프 귀마개: 기절 면역")
	_check(run.random_trinket("boss") != "" and run.spoil_info("trinket:iron_ring").text.contains("방어력 +3"), "장신구 무작위 · 전리품 글")


func _test_gear_equip() -> void:
	var run := _field_run()
	var blade := run.add_gear("iron_blade")
	var bow := run.add_gear("iron_bow")
	var plate := run.add_gear("iron_plate")
	var leather := run.add_gear("leather_armor")
	_check(run.equip_block_reason("lord", blade) == "" and run.equip_block_reason("hunter", blade) == "무기군이 다름", "철 칼: 영주는 됨, 리라(궁수)는 무기군이 다름")
	_check(run.equip_block_reason("hunter", bow) == "" and run.equip_block_reason("lord", plate).begins_with("갑옷 없음"), "리라: 활은 됨 · 갑옷은 아무도 못 낌 (C-056)")
	var ring: Dictionary = run.add_gear("iron_ring")
	_check(run.equip("lord", blade.uid) and not run.equip("lord", plate.uid) and run.equip("lord", ring.uid), "영주 칼 + 장신구 (쇠 반지)")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = load("res://data/units/lord.tres")
	_check(lord.attack == base.attack + 3 and lord.max_hp == base.max_hp and lord.defense == base.defense + 3, "영주: 철 칼 공격 +3 · 쇠 반지 방어 +3")
	run.equip("blacksmith", ring.uid)
	_check(run.equipped_gear("lord", "accessory").is_empty() and run.equipped_gear("blacksmith", "accessory").uid == ring.uid, "다른 사람이 끼면 원래 주인에게서 벗겨짐")
	_check(run.add_trinket("iron_ring").contains("+1") and int(ring.plus) == 1, "같은 장신구를 또 얻으면 「+」 (C-056)")
	blade.plus = 3
	blade.element = "fire"
	lord = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	_check(lord.attack == base.attack + 6 and lord.basic_attack.element == BattleTypes.Element.FIRE, "+3 화염 칼: 공격 +6, 기본 공격 화염")
	blade.element = "silver"
	_check(run.equip_block_reason("lord", blade) == "은 무기는 영주가 못 쥠", "은 무기는 영주 불가 (C-056)")
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord_unit: BattleUnit = logic.get_lord()
	logic.start()
	for unit in logic.units:
		unit.beat_timer = 9999.0
	logic.step()
	_check(lord_unit.hp == lord_unit.data.max_hp - floori(lord_unit.data.max_hp * 0.02), "전투: 영주는 6초마다 은이 손을 태움")
	logic.run_for(6.0)
	_check(lord_unit.hp == lord_unit.data.max_hp - floori(lord_unit.data.max_hp * 0.02) * 2, "6초 뒤 또")


func _test_gear_smithy() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	for p in t.book.people:  # 게임은 처음에 일 없음 (2026-12-09) → 재료를 나를 건축 영지민
		t.book.set_job(p, "build")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(t.craft_block_reason(blade) == "대장간이 필요", "대장간이 없으면 제작 불가")
	t.gold += 200
	t.iron = 4
	t.buildings.append({"uid": t.next_uid, "id": "smithy", "pos": Vector2i(12, 7), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	_check(t.items.get("iron_ore", 0) == 0 and t.craft_recipes().size() == 3, "1단계 제작 목록: 철 무기 3 (갑옷 없음, C-056)")
	_put_building(t, "smelter", Vector2i(2, 12))
	_check(t.craft_recipes().size() == 6 and not t.material_open(3), "제련소가 있으면 강철 무기 · 드워프강은 화덕장이 · 용광로가 있어야")
	t.buildings.pop_back()
	_check(t.order_craft(blade) and t.iron == 4 and t.available("iron") == 2 and t.orders[0].need == {"iron": 2} and t.gold == t.rules.start_gold + 200 - 40,
		"철 칼 주문: 금화 40은 바로, 철 2는 일꾼이 대장간으로 날라 옴 (C-009)")
	_check(t.craft_block_reason(load("res://data/equipment/iron_plate.tres")).begins_with("오늘 주문은 1개"), "하루 주문 1개 (효율 150% 미만)")
	t.rules = t.rules.duplicate()
	t.rules.critical_per_efficiency = 0.0
	run.run_day()
	_check(run.gear.size() == 1 and run.gear[0].id == "iron_blade" and run.gear[0].grade == BattleTypes.Grade.COMMON, "낮이 지나면 일반 철 칼 완성")
	t.iron = 4
	t.plank = 4
	_check(t.order_tool() and t.orders[-1].id == "tool", "도구 주문: 철 2 · 판자 1 (C-052)")
	run.run_day()
	_check(int(t.items.get("tool", 0)) == 1 and run.gear.size() == 1, "낮이 지나면 도구 1개 (장비 목록엔 안 들어감)")
	var quarry: Dictionary = {"uid": t.next_uid, "id": "quarry", "pos": Vector2i(2, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	t.buildings.append(quarry)
	t.next_uid += 1
	var digger: Dictionary = t.book.people[1]
	t.book.seat(digger, quarry.uid)
	_check(t.has_tool(digger) and not t.has_tool(t.book.people[2]), "채집 칸에 앉은 사람만 도구 (앞에서부터 도구 수만큼)")
	run.sync_companions_to_territory()
	t.assign("blacksmith", t.smithy().uid)
	_check(t.craft_grade() == BattleTypes.Grade.UNCOMMON, "볼크 배치: 고급 제작")
	t.companions.blacksmith.level = 8
	_check(t.craft_grade() == BattleTypes.Grade.RARE, "볼크 8레벨: 희귀 제작")

	var g: Dictionary = run.gear[0]
	_check(run.enhance_block_reason(g) == "강화석 부족", "강화석이 있어야 강화")
	t.items["temper_stone"] = 10
	t.companions.blacksmith.fatigue = 0
	t.book.seat(t.book.people[0], t.smithy().uid)  # 대장장이 칸 (C-052: 동료는 감독 칸이라 주인 대신 못 함)
	var eff: float = t.smithy_efficiency()
	_check(eff >= 1.5 and is_equal_approx(run.enhance_chance(g), 1.0), "볼크(영지 S) 감독 효율 %d%% → 강화 확률 95%% + 10%%p" % roundi(eff * 100))
	var plus0: int = int(g.plus)
	var said: String = run.enhance(int(g.uid))
	_check(int(g.plus) == mini(plus0 + 2, t.rules.enhance_max) and said.contains("걸작"), "볼크 감독 걸작: 강화 성공에 +1 더 (%s)" % said)
	if int(g.plus) < t.rules.enhance_max:
		var plus1: int = int(g.plus)
		run.enhance(int(g.uid))
		_check(int(g.plus) <= plus1 + 1, "걸작은 하루 1번")
	g.plus = plus0
	g.fails = 0
	t.items["temper_stone"] = 10
	t.gold = maxi(t.gold, 999)
	run.unequip("x", "")
	t.unassign("blacksmith")
	run.enhance(g.uid)
	_check(g.plus == 1 and t.items.temper_stone == 9, "+0 → +1 (강화석 1, 금화 0)")
	run.enhance(g.uid)
	run.enhance(g.uid)
	_check(g.plus == 3 and is_equal_approx(run.enhance_chance(g), 0.0), "+1 → +3 실패 없음 (C-056)")
	_check(run.enhance_block_reason(g) == "최대 +3", "최대 +3")
	_check(run.element_block_reason(g, "dark") == "피 30 필요", "어둠 속성: 피 30 필요 (피 %d)" % t.blood)
	t.blood = 50
	_check(run.element_block_reason(g, "dark") == "" and run.add_element(g.uid, "dark") and g.element == "dark", "+3 이상: 어둠 속성 (피 30)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.gear[0].plus == 3 and copy.gear[0].element == "dark", "저장 → 불러오기: 장비")


func _test_ruins() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.rng.seed = 5
	t.book.set_job(t.book.people[1], "build")  # 그레타도 건축 → 건축 2명
	t.plank = 10  # 오두막 비용 (C-021)
	_check(m.ruins.size() == 2 and m.ruin("cellar").is_empty() and m.ruins.all(func(r: Dictionary) -> bool: return r.name == "폐허"), "폐허 2곳 (이름 없이 「폐허」), 영주 집 지하실 뒤지기 없음")
	_check(t.ground(Vector2i(4, 9)) == "X" and t.ruin_at(Vector2i(5, 10)).id == "ruin_house_a", "폐허 칸은 X, 2×2 전체가 폐허")
	_check(TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return d.id == "well") and TerritoryLogic.building_data("castle_gate").unlock_stage == 3,
		"우물은 새로 지을 수 있음 (C-020), 성문은 방어 시설 3단계 (C-057)")
	_check(t.place_block_reason("house", Vector2i(4, 9)) == "빈 땅이 아님", "폐허 위에는 새로 못 지음")
	_check(t.order_search("ruin_house_b") and t.search_block_reason("ruin_house_a") == "" and t.under_construction() == 1, "건축 2명: 하나 뒤지는 중에도 다른 폐허를 더 맡길 수 있음")
	var wood: int = t.logistics.piled("wood")
	var report: Array[String] = t.advance_day()
	_check(t.search_orders.is_empty() and report.any(func(l: String) -> bool: return l.begins_with("잔해 뒤지기")), "뒤지기는 건축 영지민이 가서 5분 → 그날 안에 끝나고 주문이 비워짐")
	# C-038: 지도 폐허는 1번 뒤지면 치워짐 → 빈 땅 + 그 자리 재료 더미
	_check(t.cleared_ruins.has("ruin_house_b") and t.ground(Vector2i(13, 13)) != "X" and t.ruin_at(Vector2i(14, 14)).is_empty()
		and report.any(func(l: String) -> bool: return l.contains("자리를 치웠습니다")), "주거지 잔해를 다 뒤짐 → 폐허가 치워져 빈 땅")
	_check(t.logistics.piled("wood") >= wood + 4 or t.logistics.stock("wood") > 0, "그 자리에 나무 4 · 돌 2 더미 (영지민이 날라 감)")
	_check(t.search_block_reason("ruin_house_b") == "더 나올 게 없음" and t.place_block_reason("hovel", Vector2i(13, 13)) == "", "치운 자리는 다시 못 뒤지고, 새로 지을 수 있음")
	t.order_search("ruin_house_a")
	var gold2: int = t.gold
	t.work_until(t.minute + 120)
	_check(t.cleared_ruins.has("ruin_house_a") and t.search_orders.is_empty() and t.take_events().any(func(l: String) -> bool: return l.begins_with("잔해 뒤지기")), "뒤지기는 하루를 기다리지 않음: 2시간 안에 끝나고 보상 문장이 바로 사건 기록에")
	t.advance_day()
	_check(t.gold >= gold2 + 10 and t.available("iron") >= 2 and t.cleared_ruins.has("ruin_house_a"), "다른 폐허 뒤지기: 금화 10 · 철 2, 치워짐 (%d → %d, 철 %d)" % [gold2, t.gold, t.available("iron")])
	# 우물: 새로 짓기 (C-038: 폐허 수리 없음), 행복 +5, 반경 6칸 식당 +10%
	_rich(t)
	_check(t.place("well", Vector2i(12, 11)), "우물 새로 짓기")
	_deliver(t)
	t.advance_day()
	_check(not t.nearest_built("well", Vector2(11, 12), t.rules.well_radius).is_empty() and t.rules.mood_values.well == 3, "우물: 반경 6칸 안의 집 기분 +3 (residents.md 4장)")
	_check(t.place("canteen", Vector2i(11, 15)), "식당 주문 (우물 옆)")
	_deliver(t)
	t.advance_day()
	var canteen: Dictionary = t.buildings[-1]
	t.book.people[0].fatigue = 0  # 시작 집이 없어 (2026-12-09) 며칠 노숙하며 지침 → 이 테스트는 우물 보너스만 봄
	t.book.set_job(t.book.people[0], "owner", canteen.uid)
	_check(is_equal_approx(t.efficiency(canteen), 1.1), "우물 근처 식당 효율 110%% (%.2f)" % t.efficiency(canteen))
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.cleared_ruins.has("ruin_house_b") and t2.ruin_searches.get("ruin_house_b") == 1 and t2.ground(Vector2i(13, 13)) != "X", "저장: 치운 폐허·뒤진 횟수")
	# 런: 소모품은 소지품으로
	var run := _field_run()
	run.territory = TerritoryLogic.new(m, t.rules)
	run.territory.order_search("ruin_house_b")
	run.run_day()
	_check(run.inventory.get("potion_small", 0) >= 1 and not run.territory.items.has("potion_small"), "뒤져서 나온 회복약은 소지품으로")


func _test_todos() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var rules: TerritoryRules = _rules2()
	rules.cellar_storage = {"wood": 99999, "stone": 99999, "iron": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}  # 비용은 넉넉히 (보관 칸 테스트가 아님)
	var t := TerritoryLogic.new(m, rules)
	t.book.set_job(t.book.people[1], "build")  # 건축 2명
	for d in range(1, 6):
		t.day = d
		var want: int = 2 if d == 4 else 3  # 4일은 2개 (지하실 뒤지기 없앰)
		_check(t.todos_today().size() == want, "%d일 할 일 %d개 (day-play.md 9-2)" % [d, want])
	t.day = 6
	_check(t.todos_today().is_empty(), "6일부터는 할 일 없음 (의뢰 게시판)")
	t.day = 1
	_check(t.goal_today().contains("7일 18:00 감찰관 오토"), "1일 목표: %s" % t.goal_today())
	_check(t.check_todos().is_empty(), "아무것도 안 하면 완료 없음")
	_rich(t)
	t.place("garden", _spot(t, "garden"))
	_check(t.check_todos().is_empty(), "텃밭은 1일 할 일이 아님 (2026-12-09: 움막부터)")
	t.place("hovel", _spot(t, "hovel"))
	var done: Array[String] = t.check_todos()
	_check(done.size() == 1 and t.todos_done.has("d1_first") and not t.todos_done.has("d1_houses"), "1일 첫 일: 움막 짓기 → 완료, 「하나 더」는 아직 (2채)")
	t.place("house", _spot(t, "house"))
	t.check_todos()
	_check(t.todos_done.has("d1_houses"), "움막 + 오두막 2채 짓기 → 완료 (C-038)")
	var hall: Dictionary = {}
	t.place("canteen", _spot(t, "canteen"))
	hall = t.buildings[-1]
	_deliver(t)
	t.check_todos()
	_check(not t.todos_done.has("d1_canteen"), "급식소만 지으면 아직 (주인 정하기)")
	t.book.set_job(t.book.people[0], "owner", hall.uid)
	t.check_todos()
	_check(t.todos_done.has("d1_canteen"), "급식소 주인 → 완료")
	t.day = 2
	t.place("hovel", _spot(t, "hovel"))
	t.check_todos()
	_check(not t.todos_done.has("d2_homes"), "1일 2채 + 움막 1채 → 아직 (모두 4채)")
	t.place("house", _spot(t, "house"))
	t.check_todos()
	_check(t.todos_done.has("d2_homes"), "1일 2채 + 2채 더 = 4채 → 완료")
	t.day = 3
	t.kitchen.made_ever = {"porridge": true, "roast": true}
	t.check_todos()
	_check(t.todos_done.has("d3_diet"), "음식 2가지를 만들어 봄 → 완료 (C-024)")
	t.check_todos()
	_check(not t.todos_done.has("d3_craft") or t.plank >= 10, "판자 · 벽돌이 모자라면 아직")
	t.plank = 10
	t.brick = 5
	t.check_todos()
	_check(t.todos_done.has("d3_craft"), "판자 10 · 벽돌 5 → 완료 (감찰 「가공 시작」, C-021)")
	# 5일: 교수대 고르기 (짓지 않는다 → 행복 +3)
	t.day = 5
	var happy: int = t.happiness
	_check(t.choose_todo("d5_gallows") != "" and t.happiness == happy + 3, "「교수대를 짓지 않는다」 → 행복 +3")
	_check(t.choose_todo("d5_tax") == "", "선택 버튼이 없는 할 일은 고를 수 없음")
	# 4일: 볼크 충성 (런 동료)
	var run := _field_run()
	run.prologue = false
	run.sync_companions_to_territory()
	run.territory.day = 4
	run.territory.choose_todo("d4_volk")
	run.run_day()
	_check(run.loyalty.get("blacksmith", 0) == 53, "볼크 쉬게 하기 → 충성 50 → 53 (런에 남음)")
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.todos_done.has("d1_houses") and t2.todos_done.has("d3_craft"), "저장: 끝낸 할 일")
	# 처음 3일 잠금 (C-020): 필드 런 새 게임만
	var lock := TerritoryLogic.new(m, t.rules)
	lock.first_days = true
	lock.day = 1
	_rich(lock)
	_check(lock.place_block_reason("tax_office", Vector2i(13, 7)).begins_with("감찰관이 다녀간 뒤에") and lock.place_block_reason("garden", _spot(lock, "garden")) == "",
		"1~3일: 징세소는 잠김, 텃밭은 됨")
	_check(lock.feature_lock() != "", "1~3일: 밤 근무 · 지침 잠김")
	lock.day = 4
	_check(lock.place_block_reason("tax_office", Vector2i(13, 7)) == "" and lock.build_lock("smithy") == "5일부터" and lock.feature_lock() == "", "4일: 열림 (대장간 · 교수대는 5일)")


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


## 자원을 넉넉히 (건설 테스트용)
func _rich(t: TerritoryLogic) -> void:
	# 창고 없이도 담기게 시험용 보관 칸을 크게 (규칙은 복사해서 — 다른 테스트에 안 번지게)
	t.rules = t.rules.duplicate()
	t.rules.cellar_storage = {"wood": 99999, "stone": 99999, "iron": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	t.gold += 999
	t.wood += 999
	t.stone += 999
	t.iron += 999
	t.plank += 999  # C-021
	t.brick += 999


## 영지민 특성·기억·공포를 비워 계산을 예측할 수 있게 (테스트용)
func _plain(t: TerritoryLogic) -> void:
	for p in t.book.people:
		p.traits = []
		p.skills = {"wood": 1}
		p.taste = "normal"
		p.memories = []
		p.fear = 0
		p.family = []
		p.friends = []
		p.rivals = []


func _test_chatter() -> void:
	var t := TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres"))
	t.gate.open_today()
	t.gate.accept_wanderers()
	var chat := ChatterLogic.new(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p: Dictionary = t.book.people[0]
	var keys: Array = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("homeless") and keys.has("idle"), "집 없음 · 일 없음 → 「지붕 밑에서 자고 싶어」 같은 말 (%s)" % [keys])
	_check(keys.has("family"), "부부는 서로 이름을 부름 (%s)" % [keys])
	t.suspicion = 85
	keys = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("sus3") and not keys.has("sus1"), "의심 85 → 가장 센 의심 말만 (%s)" % [keys])
	var lines_ok: bool = true
	for k: String in ["homeless", "sus1", "sus2", "sus3", "mood_good", "mood_mid", "mood_bad", "crush", "family", "bonfire", "building", "hungry", "starving", "tired", "anemic", "idle"]:
		lines_ok = lines_ok and not (chat.table.lines.get(k, []) as Array).is_empty()
	_check(lines_ok, "대사 표에 열쇠가 다 있음")
	var said: Dictionary = chat.pick(rng)
	_check(not said.is_empty() and String(said.text) != "" and not String(said.text).contains("%s"), "한 명이 한마디 (%s)" % [said])
	var who: int = int(said.get("pid", -1))
	_check(not chat.ready(who), "말한 사람은 2시간 조용")
	t.minute += ChatterLogic.COOLDOWN_MIN
	_check(chat.ready(who), "2시간 뒤 다시 말함")
	var all_busy: Array = t.book.people.map(func(q: Dictionary) -> int: return int(q.id))
	_check(chat.pick(rng, all_busy).is_empty(), "모두 말풍선이 떠 있으면 아무도 안 함")


func _test_residents() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var start := TerritoryLogic.new(m, load("res://data/territory/rules.tres"))
	start.gate.open_today()
	start.gate.accept_wanderers()
	var first: Array[Dictionary] = start.book.people
	_check(first.all(func(p: Dictionary) -> bool: return p.job_pref == "" and p.job == "idle"), "떠돌이 3명은 일 없음 — 영주가 정해야 일함 (2026-12-09)")
	_check(first.size() == 3 and first[0].name == "한스" and first[1].name == "그레타" and first[2].name == "엘시", "1일 떠돌이: 한스 · 그레타 · 엘시")
	_check(is_equal_approx(start.book.star_speed({"skills": {"cook": 1}}, "cook"), 1.0) and is_equal_approx(start.book.star_speed({"skills": {"cook": 2}}, "cook"), 1.5) and is_equal_approx(start.book.star_speed({"skills": {"cook": 5}}, "cook"), 3.0) and is_equal_approx(start.book.star_speed({"skills": {"wood": 3}}, "cook"), 1.0),
		"솜씨 ★ 속도: ★1 ×1 · ★2 ×1.5 · ★5 ×3, 안 맞는 솜씨 ×1")
	_check(TerritoryLogic.building_data("canteen").slots("cook") == 3 and TerritoryLogic.building_data("canteen").slots("owner") == 0 and TerritoryLogic.building_data("tax_office").slot_kind() == "tax" and TerritoryLogic.building_data("smithy").slot_kind() == "owner", "식당 요리 칸 3 · 징세소 = 세금 · 대장간은 주인 (2026-12-09)")
	_check(ResidentBook.SKILL_FOR.get("tax_office") == "int" and start.gate.recommended_job({"kind": "normal", "person": {"skills": {"int": 2}}}) in ["tax", "food"], "징세소 솜씨 = 지능, 지능 지원자는 세금 추천 (징세소가 없으면 식량)")
	_check(book_names_ok(start.book), "이름은 성별에 맞게 (남자 목록 / 여자 목록)")
	var rules: TerritoryRules = _rules2()
	rules.start_residents = 14  # 아래는 영지민이 많을 때를 봄
	rules.start_village = []  # 집 없는 경우를 봄 (시작 움막은 _test_start)
	var t := TerritoryLogic.new(m, rules)
	t.rng.seed = 11
	var book: ResidentBook = t.book
	_check(book.people.all(func(p: Dictionary) -> bool: return p.traits.size() == 2 and not p.skills.is_empty() and p.origin in ["native", "prisoner"]),
		"영지민마다 특성 2개·솜씨·출신")
	_check(book.people.all(func(p: Dictionary) -> bool: return not book.table.conflicts(p.traits[0], p.traits[1])), "같이 못 가지는 특성은 안 겹침 (부지런함·게으름 …)")
	_check(book.people.any(func(p: Dictionary) -> bool: return not p.family.is_empty()), "가족이 있는 영지민이 있음")
	var total: int = 0
	for p in book.people:
		total += book.mood(p)
	_check(t.happiness == roundi(float(total) / 14), "영지 행복 = 영지민 기분 평균 (%d)" % t.happiness)
	_check(book.people.all(func(p: Dictionary) -> bool: return p.home == 0 and book.fear_of(p) == p.fear + book.aura_fear(p)), "집이 없어 영주 집 근처에 있어도 공포 그대로 (C-022: 뱀파이어 이웃 없앰)")
	_check(t.fear == book.average_fear(), "영지 공포 = 영지민 공포 평균")
	book.assign_jobs()
	_check(book.people.all(func(p: Dictionary) -> bool: return p.job == p.job_pref or (p.job == "idle" and p.work == 0)), "자동 배정 없음: 고른 일 그대로, 앉을 칸이 없으면 쉼 (C-020)")
	# 떠남: 기분 15↓가 3일
	var sad: Dictionary = book.people[5]
	sad.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	sad.fear = 0
	var report: Array[String] = []
	for i in 3:
		book.end_of_day(report)
	_check(book.by_id(sad.id).is_empty() and report.any(func(l: String) -> bool: return l.contains("떠났습니다")), "기분 15↓ 3일 연속 → 그 영지민이 떠남")
	var scared: Dictionary = book.people[6]
	scared.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	scared.fear = 70
	for i in 4:
		book.end_of_day(report)
	_check(not book.by_id(scared.id).is_empty(), "공포 60↑이면 못 떠남 (야반도주 후보)")
	# 이사·저장
	t.buildings.append({"uid": t.next_uid, "id": "house", "pos": Vector2i(1, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	for p in book.people:
		p.home = 0
	var mover: Dictionary = book.people[0]
	var moved_to: int = book.move_home(mover)
	_check(moved_to == t.buildings[-1].uid and String(mover.log[-1]).contains("새 집"), "집 옮기기: 성 → 새 주거지, 일지에 기록")
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	var again: Dictionary = copy.book.by_id(mover.id)
	_check(copy.residents == t.residents and again.name == mover.name and again.home == mover.home and again.traits == mover.traits,
		"저장 → 불러오기: 영지민 한 명씩 (이름·집·특성)")
	var old := TerritoryLogic.from_dict(m, t.rules, {"residents": 9})
	_check(old.residents == 9, "예전 저장 (영지민 수만) → 그 수만큼 새로 만듦")


func _test_donation() -> void:
	var t := _flat()
	t.residents = 10
	_plain(t)
	var book: ResidentBook = t.book
	book.people[0].donate = "priority"
	book.people[0].blood_vol = 55
	book.people[1].donate = "exclude"
	book.people[2].taste = "rare"
	book.people[2].fear = 45
	book.policy = "light"
	for i in range(3, 10):
		book.people[i].blood_vol = 70
	var result: Dictionary = book.donate(5)
	_check(book.people[0].donations == 1, "「우선」 영지민은 기준 아래여도 먼저")
	_check(book.people[1].donations == 0, "「빼기」 영지민은 안 뽑음")
	_check(result.count == 2 and book.people[2].donations == 1, "가볍게 (혈액량 80↑): 70인 영지민은 안 뽑음 → 2명")
	_check(result.blood == 2 or result.blood == 3, "피 = 1 × 피 맛(귀한 피 1.5) × (1 + 공포%%) … (%d)" % result.blood)
	book.policy = "squeeze"
	var fear: int = book.people[3].fear
	book.donate(5)
	_check(book.people[3].donations == 1 and book.people[3].fear == fear + 2, "짜내기 (40↑): 공포 +2")
	var worshipper: Dictionary = book.people[9]
	worshipper.traits = ["worshipper"]
	worshipper.blood_vol = 100
	book.donate(10)
	_check(worshipper.memories.any(func(m: Dictionary) -> bool: return m.key == "worship_donated" and m.value > 0), "뱀파이어 숭배자는 헌혈하면 기분 +")
	var p: Dictionary = book.people[4]
	p.blood_vol = 20
	_check(book.efficiency(p) == 0.0 and book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "심한 빈혈"), "혈액량 25↓ 심한 빈혈: 일 못 함, 기분 −12")


func _test_prison() -> void:
	var t := _flat()
	t.rng.seed = 2
	var castle: CastleLogic = t.castle
	_check(castle.prison_cells() == 3, "감옥 3칸 (1단계)")
	for i in 3:
		castle.add_prisoner("bandit")
	var blood: int = t.blood
	var text: String = castle.add_prisoner("priest")
	_check(castle.prisoners.size() == 3 and t.blood == blood + 5 and text.contains("꽉 차서"), "꽉 차면 그 자리에서 피를 마심 (+5)")
	var a: int = castle.prisoners[0].id
	castle.prisoner_action(a, "interrogate")
	_check(castle.intel == 1 and castle.prisoner_block_reason(a, "donate") == "오늘은 이미 함", "심문: 다음 밤 정보 +1, 포로 1명당 하루 1개")
	var gold: int = t.gold
	castle.prisoner_action(castle.prisoners[1].id, "ransom")
	_check(t.gold == gold + 20 and castle.prisoners.size() == 2, "몸값: 도적 금화 20")
	var c: int = castle.prisoners[1].id
	_check(castle.prisoner_block_reason(c, "sell") == "장날만", "팔기는 장날만")
	t.residents = 10
	_plain(t)
	blood = t.blood
	castle.prisoner_action(c, "execute")
	_check(t.blood == blood + 10 and t.book.people[0].fear == 3 and castle.faith_loyalty_change == -3, "처형: 피 +10, 영지민 공포 +3, 신앙형 동료 충성 −3")
	t.day += 1
	castle.prisoner_action(a, "donate")
	_check(castle.prisoner_by_id(a).health == 80, "헌혈: 피 2, 건강 −20")
	_check(t.food_need() == 17, "포로도 하루 1인분 (영지민 10 × 1.6 + 포로 1 → 17, C-024)")
	t.rules.escape_chance = 1.0
	var report: Array[String] = []
	castle.daily(true, report)
	_check(castle.prisoners.is_empty() and castle.rival_tension == 5, "탈옥: 라이벌 긴장도 +5")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.castle.intel == 1 and copy.castle.rival_tension == 5, "저장: 감옥 정보")


func _test_audience() -> void:
	var t := _flat()
	t.rng.seed = 4
	t.residents = 6
	_plain(t)
	t.day = 3
	var book: ResidentBook = t.book
	var pious: Dictionary = book.people[0]
	pious.traits = ["pious"]
	pious.memories.append({"key": "test", "text": "시험", "value": -20, "days": 5})
	var list: Array[Dictionary] = t.castle.make_petitions()
	_check(not list.is_empty() and list[0].resident == pious.id and list[0].petition == "pious", "기분 낮은 영지민이 먼저, 조건에 맞는 청원 (신앙심 → 마늘)")
	var text: String = t.castle.answer_petition(0, "a")
	_check(pious.memories.any(func(m: Dictionary) -> bool: return m.key == "petition_yes" and m.value == 10) and text != "", "받아들임: 기분 +10 (마늘)")
	_check(pious.petition_day == 3, "같은 영지민은 5일에 한 번")
	t.day = 4
	_check(not t.castle.make_petitions().any(func(e: Dictionary) -> bool: return e.resident == pious.id), "다음 날엔 다시 안 옴")
	var anemic: Dictionary = book.people[1]
	anemic.blood_vol = 20
	anemic.traits = ["stubborn"]
	t.castle.petitions = [{"petition": "anemic", "resident": anemic.id}]
	t.castle.answer_petition(0, "b")
	_check(anemic.memories.any(func(m: Dictionary) -> bool: return m.key == "stubborn_no" and m.value == -10) and anemic.fear >= 3, "거절: 고집쟁이 기분 −10, 공포 +3")
	var lines: Array[String] = t.castle.take_lines()
	_check(lines.size() == 2 and lines[0].begins_with("알현:"), "결과는 집사 보고에 한 줄씩")
	_check(t.castle.summon(book.people[2].id, true).contains("칭찬") and t.castle.summon(book.people[3].id, false) == "오늘은 이미 불렀습니다.", "알현에 부르기: 하루 1명")


func _test_market() -> void:
	var t := _flat()
	t.rng.seed = 8
	t.day = 3
	_check(t.castle.open_market().is_empty(), "장날이 아니면 상인 없음")
	t.day = 4
	var market: Array[Dictionary] = t.castle.open_market()
	_check(market.filter(func(e: Dictionary) -> bool: return e.kind == "gear").size() == 2 and market.any(func(e: Dictionary) -> bool: return e.kind == "slave"),
		"4일 장날: 장비 2 · 재료 묶음 · 밤 재료 · 노예")
	_check(market.filter(func(e: Dictionary) -> bool: return e.kind == "slave").all(func(e: Dictionary) -> bool: return e.id == "human"), "1단계 노예는 인간만")
	t.gold = 500
	var wood: int = t.wood
	var index: int = market.find(market.filter(func(e: Dictionary) -> bool: return e.kind == "bundle" and e.id == "wood")[0])
	t.castle.buy(index)
	_check(t.wood == wood + 20 and t.gold == 470, "나무 20 묶음: 금화 30")
	_check(t.castle.buy(index) == "이미 팔렸습니다.", "같은 칸은 한 번만")
	var residents: int = t.residents
	t.castle.buy(market.find(market.filter(func(e: Dictionary) -> bool: return e.kind == "slave")[0]))
	var slave: Dictionary = t.book.people[-1]
	_check(t.residents == residents + 1 and slave.origin == "slave" and slave.fear >= 60 and slave.ghoul_candidate, "노예 → 영지민 (공포 60, 구울 후보)")
	t.castle.buy(market.find(market.filter(func(e: Dictionary) -> bool: return e.kind == "gear")[0]))
	_check(t.castle.bought_gear.size() == 1, "장비는 런이 가져감")
	t.items["gold_ring"] = 1
	var gold: int = t.gold
	t.castle.sell_item("gold_ring")
	_check(t.gold == gold + 48 and not t.items.has("gold_ring"), "귀중품 팔기: 정가 40 × 1.2 = 48")
	t.companions = {"tax_officer": {}}
	_check(t.castle.price_of({"price": 100}) == 100, "핀치가 영지에 있기만 하면 그대로 (C-052)")
	t.companions = {"tax_officer": {"fatigue": 0, "level": 1, "aptitude": "C"}}
	var office := _hut(t, "tax_office", _spot_near(t, "tax_office", Vector2i.ZERO))
	t.assign("tax_officer", office.uid)
	_check(t.castle.price_of({"price": 100}) == 80, "핀치가 징세소를 감독하면 장날 −20% (C-052)")
	t.unassign("tax_officer")


func _test_oath() -> void:
	var t := _flat()
	t.rng.seed = 6
	t.residents = 10
	_plain(t)
	t.day = 7
	_check(t.castle.ghoul_block_reason() == "보름 새벽에만", "보름 새벽에만")
	t.day = 8
	t.blood = 100
	t.castle.add_prisoner("bandit")
	var loyal: Dictionary = t.book.people[0]
	loyal.loyalty = 70
	var friend: Dictionary = t.book.people[1]
	friend.friends.append(loyal.id)
	loyal.friends.append(friend.id)
	var candidates: Array[Dictionary] = t.castle.ghoul_candidates()
	_check(candidates.any(func(c: Dictionary) -> bool: return c.kind == "prisoner") and candidates.any(func(c: Dictionary) -> bool: return c.id == loyal.id),
		"구울 후보: 포로 + 충성 60↑ 영지민")
	t.book.set_job(loyal, "")
	var workers: int = t.builders()
	t.castle.make_ghoul("prisoner", t.castle.prisoners[0].id)
	t.castle.make_ghoul("resident", loyal.id)
	_check(t.book.ghouls.size() == 2 and t.blood == 60 and t.builders() == workers + 2, "구울 2명: 피 20씩, 짓는 사람 +2")
	_check(t.residents == 9 and friend.memories.any(func(m: Dictionary) -> bool: return m.key == "family_ghoul") and friend.fear == 2,
		"영지민이 구울이 되면 명단에서 빠지고, 친구 기분 −10, 영지민 공포 +2")
	t.castle.make_ghoul("resident", t.book.people[2].id)
	_check(t.castle.ghoul_block_reason().begins_with("한 번에 구울 3명"), "한 의식에 구울 3명까지")
	# 구울 식사: 피가 없으면 굶고, 3일이면 날뜀
	t.blood = 0
	for i in 3:
		t.castle.vampire_meal(0)
	_check(t.book.ghouls.size() == 3 and t.book.ghouls.all(func(g: Dictionary) -> bool: return g.get("rampage", false)) and t.castle.lines.any(func(l: String) -> bool: return l.contains("눈이 뒤집혔습니다")),
		"굶주린 구울 3일 → 눈이 뒤집힘 (다음 날 전투 사건 「날뛰는 구울」, C-017)")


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
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = (load("res://data/units/lord.tres") as UnitData).at_level(lord.level)
	_check(t.blood == 2 and run.lord_hp_penalty == 15 and lord.max_hp == roundi(base.max_hp * 0.85), "피가 모자라면 영주 굶주림: 이 밤 최대 HP −15%")
	# 포로 잡기: 제압한 도적 → 귀환하면 감옥
	var battle_encounter: EncounterData = run.make_field_encounter(["bandit", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var battle := BattleLogic.from_encounter(battle_encounter, run)
	for u in battle.units:
		if u.team == BattleUnit.Team.ENEMY:
			if u.data.id == "bandit":
				u.subdued = true
			else:
				u.hp = 0
	run.record_battle(battle, battle_encounter)
	_check(run.captives == ["bandit"], "제압한 도적 = 포로 (전리품 없음)")
	var field := FieldLogic.new(load(run.plan.field_map), load("res://data/field/rules.tres"), run.current_day())
	run.end_field_night(field)
	_check(t.castle.prisoners.size() == 1 and run.last_night.prisoners.size() == 1, "귀환: 포로는 지하 감옥으로, 새벽 보고에 한 줄")
	# C-022: 혈족 · 피의 서약 꺼 둠 → 혈족 테스트는 _test_oath와 같이 뺌
	_check(run.meal_cost() == 3, "식사: 영주 피 3 (혈족 없음, C-022)")


func _test_lumber_yard() -> void:  # C-052: 가공(나무 2 → 판자 1)은 제재소로 (벌목장은 반경 벌목, _test_gather)
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0  # 이주민이 오면 결과가 흔들림
	t.food = 99
	var spot: Vector2i = _spot(t, "sawmill")
	_check(spot.x >= 0 and TerritoryLogic.building_data("sawmill").unlock_stage == 1, "제재소는 1단계 (자리 %s)" % spot)
	t.wood = 10  # 창고에 원료가 있게
	var wood: int = t.wood
	t.place("sawmill", spot)
	_check(t.available("wood") == wood - 5, "제재소 비용: 금화 10 · 나무 5 · 돌 5 (나무·돌은 짓는 사람이 날라 옴)")
	var yard: Dictionary = t.buildings[-1]
	_deliver(t)
	var hans: Dictionary = t.book.people[0]
	t.book.seat(hans, yard.uid)
	wood = t.wood
	var report: Array[String] = t.advance_day()
	_check(hans.job == "gather" and hans.work == yard.uid, "0일: 짓는 동안 한스를 칸에 보내 두면 완공된 날부터 앉아 일함")
	_check(t.plank > 0 and t.wood < wood and report.any(func(l: String) -> bool: return l.begins_with("제재소: 판자 +")),
		"한스가 창고에서 나무를 가져와 2개 → 판자 1 (C-021: 나무 %d → %d, 판자 %d)" % [wood, t.wood, t.plank])
	t.book.seat(hans, 0)
	wood = t.wood
	report = t.advance_day()
	_check(t.book.seated(yard.uid).is_empty() and report.any(func(l: String) -> bool: return l.contains("제재소: 칸에 앉은 영지민이 없어")), "칸이 비면 멈춤")


func _test_shifts() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var shift_rules: TerritoryRules = _rules2()
	shift_rules.start_village = []  # 노숙 계산 그대로 (시작 움막은 _test_start)
	var t := TerritoryLogic.new(m, shift_rules)
	_real_cellar(t)
	t.logistics.piles.clear()  # 창고가 없어 땅에 쌓인 시작 자원
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 99
	t.day = 0  # 0일 낮부터 (아직 밤이 없었음)
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(15, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	t.book.set_job(hans, "gather", yard.uid)
	hans.shift = "night"
	hans.fatigue = 50
	t.wood = 0
	var wood: int = t.wood
	var report: Array[String] = t.advance_day()
	_check(t.wood == wood and not report.any(func(l: String) -> bool: return l.contains("제재소")), "밤 근무 한스: 낮엔 제재소 산출 없음 (멈춤 경고도 없음)")
	_check(hans.fatigue == 26, "밤 근무 한스는 06:00~14:00 낮잠 (집 없이 노숙 −3 × 8 → 피로 50 → 26, 실제 %d)" % hans.fatigue)
	t.wood = 20  # 밤 가공 원료 (C-021)
	wood = t.wood
	var night: Array[String] = t.night_work()
	var made: int = int(yard.get("output", {}).get("plank", 0)) + t.logistics.piled("plank")
	_check(made >= 3 and t.wood == wood - made * 2 and night.any(func(l: String) -> bool: return l.begins_with("밤 근무 제재소: 판자 +")),
		"밤 근무: 제재소 가공 절반 × 효율 −10%% → 창고 나무 2개씩 써서 판자 (출고 칸, %d개, %s)" % [made, ", ".join(night)])
	_check(hans.fatigue == 50, "밤새 일함 (22:00~06:00): 피로 +3 × 8 → 50 (실제 %d)" % hans.fatigue)
	_check(t.night_work().is_empty(), "같은 밤은 한 번만")
	# 연속 근무: 낮 +48 · 밤 +24 → 다음 날 80에서 멈춤
	greta.shift = "both"
	greta.fatigue = 0
	t.advance_day()  # 이미 밤을 했으니 바로 낮
	_check(greta.fatigue == 48, "연속 근무 낮 (06:00~22:00): 피로 0 → 48 (실제 %d)" % greta.fatigue)
	t.night_work()
	_check(greta.fatigue == 72, "연속 근무 밤: 48 → 72 (실제 %d)" % greta.fatigue)
	t.advance_day()
	_check(greta.fatigue == 81 and t.book.efficiency(greta) == 0.0 and not t.book.works_in(greta, "day"), "피로 80↑: 일 안 함 (81에서 멈춤, 실제 %d)" % greta.fatigue)
	_check(t.book.mood_reasons(greta).any(func(r: Dictionary) -> bool: return r.text == "너무 지침" and r.value == -8), "피로 80↑: 기분 −8 「너무 지침」")
	t.night_work()
	_check(greta.fatigue == 57, "너무 지친 영지민은 밤 근무 대신 잠 (노숙 −3 × 8 → 57, 실제 %d)" % greta.fatigue)
	greta.fatigue = 60
	var tired_eff: float = t.book.efficiency(greta)
	greta.fatigue = 0
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.3), "피로 60↑ 녹초: 효율 −30%")
	greta.fatigue = 35
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.2), "피로 30↑ 지침: 효율 −10%")
	greta.fatigue = 0
	# 밤 근무로 피로 100 → 쓰러짐, 다음 날 오전 일 못 함
	greta.shift = "night"
	greta.fatigue = 79
	t.advance_day()
	greta.fatigue = 79  # 낮잠 회복은 빼고
	var down_lines: Array[String] = t.night_work()
	_check(greta.fatigue == 100 and int(greta.late_day) == t.day and not t.book.can_rest_work(greta, "day") and down_lines.any(func(l: String) -> bool: return l.contains("쓰러져")),
		"밤 근무로 피로 100: 쓰러져 다음 날 오전 일 못 함")
	greta.shift = "day"
	greta.fatigue = 0
	greta.late_day = -1
	# 밤 근무 일꾼: 짓는 건물 반나절씩
	t.book.seat(hans, _hut(t, "carpenter", _spot_near(t, "carpenter", Vector2i(2, 15))).uid)  # 밤 근무 목수 (C-052)
	hans.fatigue = 0
	_rich(t)
	t.place("tax_office", Vector2i(12, 7))
	var house: Dictionary = t.buildings[-1]
	t.slept_day = -1
	_check(t.night_work().all(func(l: String) -> bool: return not l.contains("공사를 마쳤습니다")), "재료가 아직 안 온 현장은 밤 근무로도 못 지음 (C-009)")
	_deliver(t, false)
	t.book.assign_jobs()
	t.slept_day = -1
	var lines: Array[String] = t.night_work()
	_check(house.days_left == 0 and lines.any(func(l: String) -> bool: return l.contains("공사를 마쳤습니다")), "밤 근무 목수: 밤새 현장 하나를 다 지음 (공사 10초 ≪ 8시간)")
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(hans.id).shift == "night" and copy.slept_day == t.slept_day, "저장: 근무·밤 처리한 날")


func _test_hours() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 99
	t.day = 0
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(15, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	t.book.set_job(hans, "gather", yard.uid)
	hans.fatigue = 0
	var wood: int = t.wood  # 시작 창고 나무 40 (C-021: 제재소은 나무 → 판자)
	var plank: int = t.plank
	for i in 6:
		t.work_hour()
	var half: int = t.plank - plank
	_check(t.hour == 6 and t.minute == 360 and half >= 3 and half <= 12 and t.wood < wood, "6시간 (12:00): 한스가 만든 판자를 창고로 날라 옴 (+%d, 나무 %d → %d)" % [half, wood, t.wood])
	_check(hans.fatigue == 18, "일하는 한스 6시간: 피로 +3 × 6 = 18 (실제 %d)" % hans.fatigue)
	var report: Array[String] = t.advance_day()
	var line: String = ""
	for l in report:
		if l.begins_with("제재소: 판자 +"):
			line = l
	_check(t.hour == 0 and t.day == 1, "18:00 보고: 남은 6시간을 빨리 감고 다음 날로")
	var made: int = int(line.get_slice("+", 1).get_slice(" ", 0))
	_check(made >= t.plank - plank and made >= 10, "보고 줄은 하루에 만든 판자 합 (%s, 창고에 들어온 판자 +%d)" % [line, t.plank - plank])
	_check(hans.fatigue == 48, "16시간 근무 (06:00~22:00): 피로 +48 (실제 %d)" % hans.fatigue)
	# 공사: 1단계 10초 (게임 10분) — 저장해도 진행이 남음
	_rich(t)
	# 그레타는 노는 영지민 → 목수가 없으니 지음 (C-052)
	t.place("tax_office", Vector2i(12, 7))
	var house: Dictionary = t.buildings[-1]
	_deliver(t, false)
	var before: int = t.build_minutes_left(house)
	var guard: int = 0
	while t.logistics.crew_on(house.uid, false) == 0 and guard < 120:
		t.work_until(t.minute + 1)
		guard += 1
	t.work_until(t.minute + 4)
	var left: int = t.build_minutes_left(house)
	_check(before == 10 and left >= 5 and left <= 7, "공사: 짓는 사람이 붙어 4분 → 남은 시간 %d → %d초" % [before, left])
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.minute == t.minute and copy.build_minutes_left(copy.buildings[-1]) == left, "저장: 낮 시각 · 공사 진행")
	t.work_until(t.minute + 10)
	_check(house.days_left == 0, "10초가 차면 완공")
	# 06:00 정리는 하루 한 번 (화면이 들어오자마자 부름)
	var g := TerritoryLogic.new(m, t.rules)
	g.day = 0
	var forest := Vector2i(-1, -1)
	for y in m.rows.size():
		var x: int = m.rows[y].find("F")
		if x >= 0:
			forest = Vector2i(x, y)
			break
	g.clear(forest)  # 벌목 표시 + 반경 안 벌목장 칸 (C-052)
	_hut(g, "lumber_yard", _spot_near(g, "lumber_yard", forest), [g.book.people[0]])
	g.wood = 0  # 캔 나무가 들어갈 자리
	g.start_day()
	_check(g.day_started and g.start_day().is_empty(), "06:00 정리는 한 번만 (두 번째는 빈 배열)")
	_check(g.change_since_yesterday("wood") == 0, "0일: 어제 기록이 없으면 ▲▼ 0")
	# 낮 도중 저장 → 불러와도 채집·보고가 이어짐
	var wood0: int = g.wood
	for i in 6:
		g.work_hour()
	var g2 := TerritoryLogic.from_dict(m, g.rules, JSON.parse_string(JSON.stringify(g.to_dict())))
	var gather_line: String = ""
	for l in g2.advance_day():
		if l.begins_with("캐기"):
			gather_line = l
	var got: int = g2.wood - wood0
	_check(got >= 3 and gather_line.contains("나무 +%d" % got),
		"낮 도중 저장 → 불러오기: 캔 숲 한 칸 나무 3이 성으로, 보고는 하루 합 (나무 +%d, %s)" % [got, gather_line])
	# 어제 이맘때와 비교: 다음 날 06:00은 어제 06:00, 3시간 뒤는 어제 09:00과
	g2.start_day()
	_check(g2.change_since_yesterday("wood") == g2.wood - wood0, "다음 날 06:00: 어제 06:00보다 %+d" % g2.change_since_yesterday("wood"))
	for i in 3:
		g2.work_hour()
	var yesterday_9: int = int(g2.yesterday_snaps[3].wood)
	_check(g2.change_since_yesterday("wood") == g2.wood - yesterday_9, "09:00: 어제 09:00 나무(%d)와 비교" % yesterday_9)


func _test_home_pref() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.residents = 3  # 오두막 2채 = 정원 4 → 빈자리 하나
	_plain(t)
	_rich(t)
	_house_at(t, true)  # 성 가까이 (C-038: 폐허 수리 대신 새로)
	_house_at(t, false)
	_deliver(t)
	var near: int = t.buildings[0].uid
	var far: int = t.buildings[1].uid
	var p: Dictionary = t.book.people[0]
	var preview: Dictionary = t.book.home_mood_preview(p, far)
	_check(preview.has("mood") and preview.reasons is Array, "미리보기: 기분·공포 변화와 이유 (%s)" % [preview])
	_check(t.book.set_home(p, far) and p.home == far and p.home_pref == far, "집 직접 고르기")
	t.book.assign_homes()
	t.advance_day()
	_check(p.home == far, "새벽 자동 배정이 직접 고른 집을 덮어쓰지 않음")
	var q: Dictionary = t.book.people[1]
	_check(t.book.set_home(q, 0) and q.home == 0 and q.home_pref == -1, "내보내기 → 집 없음 (노숙)")
	t.book.assign_homes()
	_check(q.home == 0, "내보낸 영지민은 빈 집이 있어도 노숙 그대로")
	_check(t.book.place_text(near) != "", "자리 효과 한 줄: %s" % t.book.place_text(near))
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(p.id).home_pref == far, "저장: 직접 고른 집")
	t.demolish(far)
	t.book.assign_homes()
	_check(p.home_pref == 0 and p.home != far, "고른 집이 없어지면 다시 자동")


func _test_goal_hint() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.day = 3
	_check(t.goal_today().contains("예비 점검"), "3일 목표: %s" % t.goal_today())
	t.day = 6
	_check(t.goal_today() == "", "6일부터는 목표 없음 (의뢰 게시판)")
	# 노는 영지민 (C-052: 칸에 앉지 않은 사람)
	_check(t.work_status()[0].id == "idle" and t.work_status()[0].count == 2, "칸에 앉지 않은 2명 → 「일 현황」 맨 위 노는 영지민 2")
	# 재료 부족 (C-005 ①)
	t.day = 3
	t.stone = 0
	var cost: Array = t.warnings().filter(func(x: Dictionary) -> bool: return x.id == "short_cost")
	_check(not cost.is_empty() and cost[0].text.begins_with("재료 부족: 공동 숙소: 돌 6") and cost[0].text.contains("바위 채석") and cost[0].targets[0].tool == "mine",
		"재료 부족: %s" % (cost[0].text if not cost.is_empty() else "없음"))
	# 「일 현황」 (screens.md ⑧-1, C-052): 재료 기다리는 현장 · 짓는 사람이 없으면 빨강 + 「짓는 사람이 없음」
	t.day = 1
	t.stone = 40
	t.wood += 20
	_check(t.place("hovel", _spot(t, "hovel")), "움막 주문 (재료는 아직 창고에)")
	var greta: Dictionary = t.book.people[1]
	for p in t.book.people:
		p.fatigue = 85  # 둘 다 지쳐 목수 · 노는 영지민 · 쉬는 영지민 모두 없음
	t.book.assign_jobs()
	var waiting: Array = t.work_status().filter(func(x: Dictionary) -> bool: return x.id == "waiting")
	_check(t.builders() == 0 and not waiting.is_empty() and waiting[0].red and t.work_status().any(func(x: Dictionary) -> bool: return x.id == "no_builder" and x.red),
		"재료 기다리는 현장 + 짓는 사람 0 → 「재료 기다림」 빨강 · 「짓는 사람이 없음」")
	for p in t.book.people:
		p.fatigue = 0
	t.book.assign_jobs()
	_check(t.builders() == 2 and t.work_status().all(func(x: Dictionary) -> bool: return x.id != "no_builder"), "다시 쌩쌩 → 노는 영지민 2명이 지음")
	_deliver(t)
	t.day = 5
	# 쓰러진 영지민 · 성 옆 영지민
	greta.fatigue = 85
	t.book.assign_jobs()
	_check(t.book.idle_reason(greta) == "rest" and t.warnings().any(func(x: Dictionary) -> bool: return x.id == "tired" and x.count == 1), "너무 지친 영지민 (1) → 쉬는 중")
	greta.fatigue = 0
	_rich(t)
	_house_at(t, true)  # 성 6칸 안
	var far := Vector2i(-1, -1)
	for y in m.rows.size():
		for x in m.rows[y].length():
			var pos := Vector2i(x, y)
			if far.x < 0 and t.place_block_reason("house", pos) == "" and (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center()) > 8.0:
				far = pos
	_deliver(t)
	t.book.set_home(t.book.people[0], t.buildings[0].uid)
	t.place("house", far)
	_deliver(t)
	_check(not t.warnings().any(func(x: Dictionary) -> bool: return x.id == "castle_neighbor"), "C-022: 「성 옆에서 잠 못 자는 영지민」 경고 없음")
	# 피 보관이 거의 참 (C-022: 영주 집)
	t.buildings.append({"uid": t.next_uid, "id": "tax_office", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.book.set_job(t.book.people[0], "owner", t.buildings[-1].uid)  # 징세소 주인 (주인 없는 건물 경고가 안 뜨게)
	t.blood = t.blood_cap()
	_check(t.warnings().size() <= 5, "경고는 최대 5개")
	var full: Array = t.warnings().filter(func(x: Dictionary) -> bool: return x.id == "blood_full")
	_check(not full.is_empty() and full[0].targets.is_empty(), "영주 집 피 보관이 거의 참 (C-022: 승급하면 늘어남)")
	t.blood = 0
	var far_uid: int = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house")[-1].uid
	t.book.set_home(t.book.people[0], far_uid)
	t.book.set_home(greta, far_uid)
	t.logistics.piles.clear()  # _rich가 성 지하 창고를 넘쳐 쌓은 더미
	_check(t.warnings().is_empty(), "막힌 곳이 없으면 경고 없음 (숨김): %s" % [t.warnings().map(func(x: Dictionary) -> String: return x.id)])


## 건물 칸 [−][+] · 건축 [−][+] (residents.md 7-1, C-020)
func _test_job_buttons() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.residents = 6
	_plain(t)
	_rich(t)
	t.place("sawmill", Vector2i(15, 1))
	var yard: Dictionary = t.buildings[-1]
	_deliver(t)
	var book: ResidentBook = t.book
	_check(book.sent_to(yard.uid).is_empty() and book.free_seats(yard) == 2, "새 제재소: 칸 0/2 (자동으로 안 채움)")
	_check(t.work_status().any(func(x: Dictionary) -> bool: return x.id == "empty_gather" and x.count == 2) and t.empty_chair(yard) == "yellow", "「일 현황」 채집 칸 빔 (2) · 지도 노란 빈 의자")
	_check(book.seat_best(yard) and book.sent_to(yard.uid).size() == 1 and book.sent_to(yard.uid)[0].job == "gather", "[+] → 노는 영지민이 칸에 (일은 건물이 정함: 채집)")
	var free_ones: Callable = func() -> Array: return book.people.filter(func(p: Dictionary) -> bool: return int(p.work_pref) == 0)
	_check(book.seat(free_ones.call()[0], yard.uid) and book.free_seats(yard) == 0, "상태창 「일터」에서 제재소 고르기 → 2/2")
	_check(not book.seat_best(yard) and not book.seat(free_ones.call()[0], yard.uid), "꽉 찬 칸은 못 고름")
	var y: Dictionary = t.daily_yield(yard)
	_check(y.has("plank") and y.plank > 0.0, "산출 예상: 판자 %.1f/일 (C-021)" % y.get("plank", 0.0))
	var out: Dictionary = book.unseat_last(yard.uid)
	_check(not out.is_empty() and out.job == "idle" and out.work == 0 and book.free_seats(yard) == 1, "[−] → 칸에서 빼면 노는 영지민")
	book.unseat_last(yard.uid)
	_check(float(t.daily_yield(yard).get("plank", 0.0)) == 0.0, "제재소 칸 0 → 산출 0")
	book.set_job(book.people[1], "gather", yard.uid)
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(book.people[1].id).work_pref == yard.uid and copy.book.by_id(book.people[1].id).job == "gather", "저장: 고른 일 · 칸")
	# 예전 저장 (일꾼 · 일손 · 자동) → 일 4종
	var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var people: Array = old.book.people
	people[0].job_pref = "worker"
	people[1].job_pref = "hand"
	people[1].work_pref = yard.uid
	people[2].job_pref = ""
	people[2].job = "hand"
	people[2].work = yard.uid
	people[3].job_pref = "idle"
	people[4].job_pref = ""
	people[4].job = "worker"
	var up := TerritoryLogic.from_dict(m, t.rules, old)
	var jobs: Array = up.book.people.slice(0, 5).map(func(p: Dictionary) -> String: return "%s:%d" % [p.job_pref, 1 if p.work_pref == yard.uid else 0])
	_check(jobs == [":0", "gather:1", "gather:1", ":0", ":0"], "예전 저장: 일꾼 → 노는 영지민 (C-052), 일손 → 그 건물 칸의 일, 놀게 함 → 노는 영지민 (%s)" % [jobs])
	old = JSON.parse_string(JSON.stringify(t.to_dict()))
	old.book.people[0].job_pref = "build"
	old.book.people[0].work_pref = 0
	old.book.people[1].job_pref = "gather"
	old.book.people[1].work_pref = 0
	up = TerritoryLogic.from_dict(m, t.rules, old)
	_check(up.book.people[0].job_pref == "" and up.book.people[1].job_pref == "", "C-052 전 저장: 칸 없는 건축 · 채집 → 노는 영지민")


## C-009: 보관 칸 · 운반 · 더미 · 현장 재료 · 꽉 참 · 저장
func _test_logistics() -> void:
	var t := _flat()
	_real_cellar(t)
	# 한스 · 그레타 = 노는 영지민 → 목수가 없으니 둘이 짓고 나름 (C-052)
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	var lg: Logistics = t.logistics
	_check(t.wood == 40 and t.stone == 40 and t.food == 30 and lg.capacity("wood") == 40 and lg.capacity("grain") == 30,
		"성 지하 창고: 나무 40 · 돌 40 · 철 10 · 곡식 30 (시작 자원이 딱 들어감)")
	t.wood += 5
	_check(t.wood == 40 and lg.piled("wood") == 5 and lg.piles[0].pos == lg.portal_door(), "칸이 모자라면 남는 건 포탈 앞 더미")
	# 창고 (C-021: 목재 야적장 · 석재 창고를 합침): 성보다 가까우면 그쪽으로
	t.gold = 999
	_check(t.place("storehouse", Vector2i(0, 0)) and t.buildings[-1].need == {"wood": 15, "stone": 5}, "창고: 나무 15 · 돌 5 (건축 영지민이 날라 옴)")
	var yard: Dictionary = t.buildings[-1]
	_hours(t, 5)  # 재료 20개 (C-021 창고)
	_check(yard.days_left == 0 and lg.capacity("wood") == 100 and lg.capacity("plank") == 70, "창고 완공 → 나무 칸 40 + 60 · 판자 40 + 30 (남은 공사 %d · 재료 %s · 나무칸 %d · 판자칸 %d)" % [yard.days_left, yard.need, lg.capacity("wood"), lg.capacity("plank")])
	_check(lg.piled("wood") == 0 and t.wood == 30, "포탈 앞 더미 나무 5는 일꾼이 보관 칸으로 (나무 %d, 더미 %d)" % [t.wood, lg.piled("wood")])
	lg.add_pile(Vector2i(1, 3), "wood", 4)
	_hours(t, 1)
	_check(lg.store_amount(yard.uid, "wood") >= 4, "창고 바로 앞 더미는 성이 아니라 가장 가까운 창고로 (%d)" % lg.store_amount(yard.uid, "wood"))
	_check(lg.deposits.any(func(d: Dictionary) -> bool: return d.res == "wood"), "입고 알림 (자원 바 \"+2 나무\")")
	# 이 창고는 받지 않음
	yard.refuse = true
	var in_yard: int = lg.store_amount(yard.uid, "wood")
	var in_castle: int = lg.store_amount(CASTLE_ID, "wood")
	lg.add_pile(Vector2i(1, 3), "wood", 2)
	_hours(t, 1)
	_check(lg.store_amount(yard.uid, "wood") == in_yard and lg.store_amount(CASTLE_ID, "wood") == in_castle + 2, "「받지 않음」 창고는 건너뜀 → 성으로")
	yard.refuse = false
	# 꽉 참: 돌 칸이 다 차 있으면 캔 돌은 땅에 + 경고
	t.stone = lg.capacity("stone")
	t.map.rows[5] = "R" + t.map.rows[5].substr(1)
	_hut(t, "quarry", Vector2i(2, 6), [t.book.people[1]])  # 그레타가 채석장 칸에서 캠 (C-052)
	t.clear(Vector2i(0, 5))
	var lines: Array[String] = []
	for i in 4:
		lines.append_array(t.work_hour())
	_check(t.stone == lg.capacity("stone") and lg.piled("stone") >= 5, "돌 칸이 꽉 차서 캔 돌 5는 땅에 그대로 (더미 %d)" % lg.piled("stone"))
	_check(t.warnings().any(func(w: Dictionary) -> bool: return w.id == "full_stone" and w.targets[0].id == "storehouse"), "경고: 돌 보관 칸이 꽉 참 → 창고 짓기")
	# 식재창고 (C-024): 식량 재료 80씩, 재료 더미는 식재창고로 먼저
	var canteen := _put_building(t, "pantry", Vector2i(3, 14))
	_check(lg.store_cap(canteen.uid, "fish") == 80 and lg.capacity("fish") >= 110, "식재창고 생선 칸 80 (+ 성 30 · 창고)")
	canteen.level = 2
	_check(lg.store_cap(canteen.uid, "fish") == 160, "식재창고 2레벨 160")
	canteen.level = 1
	lg.add_pile(Vector2i(3, 13), "fish", 8)
	_hours(t, 1)
	_check(lg.store_amount(canteen.uid, "fish") == 8 and lg.store_amount(0, "fish") == 0, "생선 더미 → 식재창고 먼저 (영주 집 칸이 비어 있어도)")
	# 철거: 창고 안의 것은 그 자리 더미
	var inside: int = lg.store_amount(yard.uid, "wood")
	var piled: int = lg.piled("wood")
	t.demolish(yard.uid)
	_check(lg.piled("wood") >= piled + inside + 7 and lg.capacity("wood") == 40, "창고 철거: 든 나무 %d + 환불 7은 그 자리 더미" % inside)
	# 저장: 보관 칸 · 더미 · 현장
	t.place("house", Vector2i(14, 0))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.wood == t.wood and copy.logistics.piled("wood") == lg.piled("wood") + lg.carried("wood") and copy.buildings[-1].need == t.buildings[-1].need
		and copy.logistics.store_amount(canteen.uid, "fish") == lg.store_amount(canteen.uid, "fish"), "저장 → 불러오기: 보관 칸 · 더미 (들고 있던 짐도) · 현장 재료")
	# 옛 저장 (보관 칸 없음): 합계를 성부터 채우고 넘치면 포탈 앞
	var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	old.erase("logistics")
	old.wood = 70
	var migrated := TerritoryLogic.from_dict(t.map, t.rules, old)
	_check(migrated.wood == 40 and migrated.logistics.piled("wood") == 30, "옛 저장: 나무 70 → 성 40 + 포탈 앞 30")


const CASTLE_ID: int = 0


## 다 지은 건물 하나를 그냥 놓음 (자원을 안 건드림, 운반 테스트용)
func _put_building(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.logistics.dirty = true
	t.book.assign_homes()
	t.book.assign_jobs()
	return t.buildings[-1]


## C-009: 칸에 앉은 영지민이 만들고 출고 칸 → 직접 나름, 출고 칸이 차면 멈춤
func _test_hauling_hands() -> void:
	var t := _flat()
	_real_cellar(t)
	t.rules.migrate_per_day = 0
	t.wood = 0
	var lg: Logistics = t.logistics
	var yard := _put_building(t, "sawmill", Vector2i(0, 0))
	t.residents = 3
	_plain(t)
	t.wood = 0
	t.plank = 0
	t.wood = 30  # 가공 원료 (C-021)
	t.book.set_job(t.book.people[0], "gather", yard.uid)
	var hand: Dictionary = t.book.seated(yard.uid)[0]
	_hours(t, 3)
	var agent: Dictionary = lg.agents.get("p:%d" % hand.id, {})
	_check(not agent.is_empty() and agent.kind == "seat" and t.plank >= 2 and t.wood < 30, "채집 칸: 창고에서 나무를 가져와 30분마다 판자 1 → 2개 차면 창고로 나름 (판자 %d · 나무 %d)" % [t.plank, t.wood])
	_check(int(yard.get("output", {}).get("plank", 0)) <= t.rules.output_slots, "출고 칸은 10칸까지")
	# 판자 칸이 꽉 차면 출고 칸에 쌓다가 10이면 멈춤
	t.rules.cellar_storage = {"wood": 40, "stone": 40, "iron": 10, "grain": 30, "plank": 0}
	lg.stores[0].erase("plank")
	for i in 11:
		t.work_hour()
	_check(lg.output_total(yard) == t.rules.output_slots or lg.piled("plank") > 0, "보관 칸이 없으면 출고 칸 10이 차고 멈춤 (출고 %d, 더미 %d)" % [lg.output_total(yard), lg.piled("plank")])


## C-043: 광산 — 철광맥을 덮어야 지음 · 칸 한 명 240분 → 철 1 · 120 다 캐면 고갈
func _test_mine(t: TerritoryLogic, vein: Vector2i) -> void:
	t.wood = 999
	t.plank = 999
	t.stage = 1
	_check(t.place_block_reason("mine", vein).begins_with("영지 2단계"), "광산은 2단계부터")
	t.stage = 2
	var spot: Vector2i = Vector2i(-1, -1)
	for dy in range(-1, 1):  # 철광맥을 덮는 2×2 자리 (나머지 칸은 빈 땅)
		for dx in range(-1, 1):
			if spot.x < 0 and t.place_block_reason("mine", vein + Vector2i(dx, dy)) == "":
				spot = vein + Vector2i(dx, dy)
	_check(spot.x >= 0, "철광맥을 덮는 자리에 광산을 지을 수 있음")
	var empty: Vector2i = Vector2i(140, 120)  # 빈 땅 2×2 찾기
	while not [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)].all(func(d: Vector2i) -> bool: return t.ground(empty + d) == "."):
		empty.x += 1
	_check(t.place_block_reason("mine", empty) == "철광맥 위에만", "빈 땅만이면 「철광맥 위에만」 (%s)" % t.place_block_reason("mine", empty))
	_check(t.place("mine", spot) and t.base_ground(spot + Vector2i(1, 1) if t.base_ground(spot) == "I" else spot) == ".", "광산 짓기 (덮은 바위는 치움)")
	var b: Dictionary = t.buildings[-1]
	_check(int(b.vein_left) == 120 and t.logistics.produce_res(b) == "ore" and int(t.rules.produce_minutes.mine) == 240
		and ResidentBook.SKILL_FOR.get("mine", "") == "stone" and TerritoryLogic.building_data("mine").slots_gather == 2, "광산: 광석 120 · 240분 → 광석 1 · 솜씨 돌 · 채집 칸 2")
	_check(t.rules.produce_res.get("smelter", "") == "iron" and (t.rules.produce_input.get("smelter", {}) as Dictionary).get("ore", 0) == 1 and Logistics.STORED.has("ore"), "제련소: 광석 1 → 철 1 (C-052 생산 사슬 ③)")
	t.logistics._produce_one(b, "day")
	_check(int(b.vein_left) == 119 and int(b.output.get("ore", 0)) == 1, "한 번 캐면 광석 1 · 남은 광석 119")
	b.vein_left = 1
	t.logistics._produce_one(b, "day")
	_check(t.logistics.vein_empty(b), "다 캐면 고갈")
	t.buildings.erase(b)
	t.logistics._rebuild()  # 지었다 치운 건물: 길찾기 다시 (뒤 테스트용)


## C-010: 256×256 한 장 · 구역 · 철광맥 · 옛 저장 옮기기
func _test_big_map() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_256.tres")
	var t := TerritoryLogic.new(m, _rules2())
	var o: Vector2i = m.legacy_offset
	_check(m.size() == Vector2i(256, 256) and m.castle_rect() == Rect2i(126, 126, 3, 3) and t.castle_center() == Vector2(127.5, 127.5), "256×256, 영주 집이 가운데 (126~128, C-021)")
	_check(o == Vector2i(118, 118) and m.portal_rect().position == o + Vector2i(6, 9) and m.ruin("ruin_house_a").x == 118, "옛 본 분지가 가운데에 그대로 (포탈 자리 + 118, 폐허는 C-038로 넓게)")
	_check(m.tile(Vector2i(2, 128)) == "#" and m.tile(Vector2i(128, 2)) == "#" and m.tile(Vector2i(-1, 0)) == "#", "가장자리 5칸 = 절벽")
	var counts: Dictionary = {}
	for y in 256:
		for x in 256:
			counts[m.rows[y][x]] = int(counts.get(m.rows[y][x], 0)) + 1
	_check(int(counts.get("W", 0)) > 500 and int(counts.get("=", 0)) > 0 and int(counts.get("I", 0)) >= 4 and int(counts.get("M", 0)) >= 3, "강·호수 · 다리 · 철광맥 4곳 이상 · 버섯 동굴 3곳 이상 (%s)" % counts)
	_check(m.zone_at(Vector2i(128, 128)).id == "main" and m.zone_at(Vector2i(40, 128)).id == "rock" and m.zone_at(Vector2i(220, 128)).id == "river", "구역: 가운데 본 분지 · 서쪽 바위 · 동쪽 강가")
	# 물·다리·절벽에는 못 지음, 서쪽 바위 지대 채석장 효율 +30%
	t.gold = 999
	t.stage = 3
	var water := _first(m, "W")
	var bridge := _first(m, "=")
	_check(t.place_block_reason("house", water) != "" and t.place_block_reason("house", bridge) != "", "물·다리에는 못 지음")
	var quarry := {"uid": 99, "id": "quarry", "pos": Vector2i(40, 128), "days_left": 0, "assigned": "", "level": 1}
	var smithy := {"uid": 98, "id": "storehouse", "pos": Vector2i(140, 140), "days_left": 0, "assigned": "", "level": 1}
	_check(is_equal_approx(t.efficiency(quarry), 1.3) and is_equal_approx(t.efficiency(smithy), 1.0) and t.zone_name(quarry.pos) == "바위 지대", "바위 지대 채석장 효율 130% · 본 분지 창고 100%")
	# 길: 물은 못 지나가고 다리로 건넘, 서쪽 철광맥까지 걸어감
	var lg: Logistics = t.logistics
	_check(not lg.walkable(water) and lg.walkable(bridge), "물은 못 지나감 · 다리는 지나감")
	var vein := _first(m, "I")
	var walker: Dictionary = {"cell": lg.door(Logistics.CASTLE), "path": [], "step": 0.0, "step_cost": 0.0, "carry_n": 0}
	_check(lg._go(walker, lg.mine_spot(vein)) and walker.path.size() > 40, "성 → 철광맥까지 길 (%d칸)" % walker.path.size())
	var east := Vector2i(230, 128)
	_check(lg._go(walker, lg.nearest_walkable(east)), "성 → 강 건너 동쪽 (다리로)")
	# 철광맥: 사람이 직접 못 캠 · 광산 자리로만 (C-043)
	_check(t.clear(vein) != "" and not t.rules.mine_minutes.has("I"), "철광맥은 표시해 캘 수 없음 (광산 자리)")
	_test_mine(t, vein)
	# 캐서 빈 땅 → 그 칸만 길찾기·그림 갱신
	var tree := m.legacy_offset + Vector2i(0, 0)
	while m.tile(tree) != "F":
		tree.x += 1
	t.ground_rebuild = false
	while t.ground(tree) == "F":
		lg.mine_cell("%d,%d" % [tree.x, tree.y], tree)
	_check(t.ground(tree) == "." and t.ground_changes.has(tree) and not lg.dirty, "숲을 다 캐면 그 칸만 고침 (길찾기 전체를 다시 안 만듦)")
	# 옛 20×20 저장 → 가운데로 옮김
	var old_map: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var old := TerritoryLogic.new(old_map, t.rules)
	old.gold = 999
	old.wood = 30
	old.plank = 5  # 오두막 판자 2 (C-021)
	old.place("house", Vector2i(12, 7))
	old.cleared["0,0"] = true
	old.clear_orders.append("1,0")
	old.logistics.add_pile(Vector2i(5, 5), "stone", 3)
	var save: Dictionary = JSON.parse_string(JSON.stringify(old.to_dict()))
	save.erase("map_id")  # 옛 저장에는 없음
	var moved := TerritoryLogic.from_dict(m, t.rules, save)
	_check(moved.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house" and not b.get("start", false))[0].pos == o + Vector2i(12, 7) and moved.cleared.has("%d,%d" % [o.x, o.y]) and moved.clear_orders[0] == "%d,%d" % [o.x + 1, o.y]
		and moved.logistics.piles.filter(func(p: Dictionary) -> bool: return p.res == "stone")[0].pos == o + Vector2i(5, 5), "옛 저장: 건물·개간·표시·더미가 가운데로 (+118)")
	var again := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(moved.to_dict())))
	_check(again.buildings[0].pos == moved.buildings[0].pos, "새 저장(map_id 있음)은 안 옮김")


func _first(m: TerritoryMapData, ch: String) -> Vector2i:
	for y in m.rows.size():
		var x: int = m.rows[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## 이 건물을 지을 수 있는 첫 빈 자리 (없으면 (-1, -1))
func _spot(t: TerritoryLogic, id: String) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			if t.place_block_reason(id, Vector2i(x, y)) == "":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## 오두막 하나 주문: near면 영주 집 가운데에서 6칸 안, 아니면 8칸 밖 (C-038: 폐허 수리 대신)
func _house_at(t: TerritoryLogic, near: bool) -> void:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			var pos := Vector2i(x, y)
			var d: float = (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center())
			if (d <= 5.0 if near else d > 8.0) and t.place_block_reason("house", pos) == "":
				t.place("house", pos)
				return

## 숲 옆 벌목장 자리
func _yard_spot(t: TerritoryLogic) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			var pos := Vector2i(x, y)
			if t.place_block_reason("lumber_yard", pos) == "" and t.map.tile(pos + Vector2i(2, 0)) == "F":
				return pos
	return _spot(t, "lumber_yard")


## 1~3일 할 일 (day-play.md 9-2, C-020)을 실제 자원 · 운반으로 다 끝낼 수 있나 (본 분지, 성 지하 창고 40칸)
func _test_early_days() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var r: TerritoryRules = _rules2()
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	r.start_gold = real.start_gold  # 게임 시작 자원 그대로 (C-023: 금화 40 · 나무 35 · 돌 20)
	r.start_wood = real.start_wood
	r.start_stone = real.start_stone
	var t := TerritoryLogic.new(m, r)
	t.rng.seed = 7
	t.day = 1
	t.rules.migrate_per_day = 0
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	# 1일: 첫 결정 제재소 (한스 칸) · 움막 2채 · 식당 + 주인. 목수가 없으니 노는 영지민이 지음 (C-052)
	_check(t.place("sawmill", _spot(t, "sawmill")), "1일: 제재소 주문 (재료 나무 5 · 돌 5를 노는 영지민이 날라 옴)")
	var yard: Dictionary = t.buildings[-1]
	t.book.seat(hans, yard.uid)
	_check(t.builders() == 2 and t.book.sent_to(yard.uid) == [hans] and greta.job == "idle", "한스를 아직 짓는 제재소 칸에 보내도 서기 전엔 노는 영지민 → 둘이 지음")
	var took: int = 0
	while yard.days_left > 0 and took < 6:
		t.work_hour()
		took += 1
	_check(yard.days_left == 0 and hans.job == "gather" and hans.work == yard.uid, "재료 10개를 날라 10초 공사 → %d시간 만에 완공, 한스가 제재소 칸에" % took)
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "1일: 움막 2채 (C-038)")
	t.wood += maxi(20 - t.available("wood"), 0)  # 제재소가 나무를 판자로 바꿔 쓴 만큼 숲에서 베어 옴 (벌목 자체는 _test_clear)
	_check(t.place("canteen", _spot(t, "canteen")), "1일: 식당 (돌 %d · 나무 %d)" % [t.available("stone"), t.available("wood")])
	var hall: Dictionary = t.buildings[-1]
	t.residents = 4  # 1일 면접 (⑥ 전까지는 직접)
	t.book.set_job(t.book.people[2], "owner", hall.uid)
	_hours(t, 6)
	t.check_todos()
	_check(["d1_first", "d1_houses", "d1_canteen"].all(func(id: String) -> bool: return t.todos_done.has(id)), "1일 할 일 3개 끝 (%s)" % [t.todos_done.keys()])
	t.advance_day()
	# 2일: 집 2채 더 (움막 2) · 채석장 · 우물
	t.residents = 6
	t.start_day()
	t.wood += 30  # 1일 동안 한스가 제재소에서 나무를 판자로 바꿔 씀 (C-021) — 숲 나무는 따로 캐 와야 함
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "2일: 움막 2채 (나무 %d)" % t.available("wood"))
	_check(t.place("brick_kiln", _spot(t, "brick_kiln")) and t.place("pantry", _spot(t, "pantry")), "2일: 벽돌 가마 · 식재창고 (C-024 · C-052)")
	t.check_todos()
	_check(["d2_homes", "d2_quarry", "d2_pantry"].all(func(id: String) -> bool: return t.todos_done.has(id)), "2일 할 일 끝")
	t.advance_day()
	# 3일: 판자 10 · 벽돌 5 (C-021) · 공동 숙소 · 식단 2종 (사냥꾼 오두막 → 고기). 돌이 모자라면 바위 개간
	t.residents = 8
	t.start_day()
	t.wood += 30  # 제재소가 또 판자로 바꿔 씀 (C-021)
	var pit: Dictionary = _hut(t, "quarry", _spot_near(t, "quarry", _first_rock(t)), [t.book.people[-1]])  # 바위를 캘 채석장 칸 (C-052)
	var cleared: int = 0
	while t.available("stone") < 6 and cleared < 5:
		var short: Array = t.warnings().filter(func(x: Dictionary) -> bool: return x.id == "short_cost")
		_check(not short.is_empty() and short[0].text.contains("바위 채석"), "3일: 돌 %d → 경고 「%s」" % [t.stone, short[0].text if not short.is_empty() else "없음"])
		var rock := Vector2i(-1, -1)
		for c: Vector2i in t.logistics._cells_in_range(pit):
			if rock.x < 0 and t.ground(c) == "R" and not t.clear_orders.has("%d,%d" % [c.x, c.y]):
				rock = c
		t.clear(rock)
		_hours(t, 3)  # 채석장 칸 영지민이 반경 안 바위를 캐서 돌을 창고로 나름
		cleared += 1
	_check(t.place("dormitory", _spot(t, "dormitory")), "3일: 공동 숙소 (바위 개간 %d칸 · 나무 %d 판자 %d 돌 %d)" % [cleared, t.available("wood"), t.available("plank"), t.available("stone")])
	t.wood += 10  # C-023: 시작 나무가 35로 줄어 3일엔 숲을 더 베어 옴 (벌목 자체는 _test_clear)
	t.wood += 15
	_check(t.place("hunting_lodge", _spot(t, "hunting_lodge")), "3일: 사냥막")
	_deliver(t)
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	t.book.set_job(t.book.people[-2], "food", lodge.uid)
	_hours(t, 4)
	t.plank = maxi(t.plank, 10)  # 가공 자체는 _test_lumber · _test_hours에서
	t.kitchen.made_ever["porridge"] = true  # 조리 자체는 _test_kitchen에서 (C-024: 3일 「음식 2가지 이상 만들기」)
	t.kitchen.made_ever["roast"] = true
	t.brick = maxi(t.brick, 5)
	t.check_todos()
	_check(["d3_craft", "d3_dorm", "d3_diet"].all(func(id: String) -> bool: return t.todos_done.has(id)), "3일 할 일 끝 (만든 음식 %s)" % [t.kitchen.made_ever.keys()])


func _first_rock(t: TerritoryLogic) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			if t.ground(Vector2i(x, y)) == "R" and not t.clear_orders.has("%d,%d" % [x, y]):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


# ── C-011 뱀파이어 건물 ───────────────────────────────

func _test_vampire_buildings() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := TerritoryLogic.new(m, _rules2())
	t.stage = 3
	var all: Array[BuildingData] = TerritoryLogic.buildable_list(3)
	_check(all.all(func(d: BuildingData) -> bool: return not d.tooltip.is_empty()) and not all.any(func(d: BuildingData) -> bool: return d.castle_part),
		"짓기 목록 건물 모두 툴팁 · 심문실(성 안)은 목록에 없음")
	_check(TerritoryLogic.building_data("canteen").display_name == "식당" and TerritoryLogic.building_data("hospital").display_name == "병원"
		and TerritoryLogic.building_data("school").display_name == "교리당", "이름: 식당 · 병원 · 교리당")
	_check(t.place_block_reason("interrogation_room", Vector2i(2, 2)) != "", "심문실은 지도에 못 놓음")
	# 유지비: 피 2를 못 내면 그날 꺼짐
	var garden: Dictionary = _put_building(t, "blood_rose_garden", Vector2i(1, 1))
	t.blood = 1
	t.start_day()
	_check(not t.is_on(garden) and t.efficiency(garden) == 0.0 and t.blood == 1, "장미 정원: 유지비 피 2를 못 내면 그날 꺼짐")
	t.advance_day()
	_check(int(t.items.get("black_rose", 0)) == 0, "꺼진 날은 검은 장미 없음")
	t.blood = 10
	t.start_day()
	_check(t.is_on(garden) and t.blood == 8, "피가 있으면 06:00에 유지비 2를 내고 켜짐 (%d)" % t.blood)
	t.advance_day()
	_check(int(t.items.get("black_rose", 0)) == 1, "검은 장미 1/일")
	t.items["black_rose"] = 2
	t.blood = 10
	_check(t.make_rose_potion() and int(t.items.get("rose_potion", 0)) == 1 and t.blood == 5 and int(t.items.get("black_rose", 0)) == 0, "장미 물약: 검은 장미 2 + 피 5")
	_check(t.rose_potion_block_reason() != "", "장미가 없으면 못 만듦")
	# 반경: 피의 분수 (성 가운데에 겹쳐 놓아 성에 사는 영지민이 반경 안)
	var p: Dictionary = t.book.people[0]
	var fear_before: int = t.book.fear_of(p)
	var fountain: Dictionary = _put_building(t, "blood_fountain", Vector2i(t.castle_center()) - Vector2i.ONE)
	_check(t.book.fear_of(p) == mini(fear_before + 8, 100), "피의 분수 반경 8칸: 공포 +8 (%d → %d)" % [fear_before, t.book.fear_of(p)])
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "피의 분수" and r.value == -3), "피의 분수: 기분 −3")
	p.traits.append("worshipper")
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "피의 분수 (숭배자)" and r.value == 10), "숭배자는 기분 +10")
	p.traits.erase("worshipper")
	t.buildings.erase(fountain)
	# 안개 제단: 영지 전체 기분 −2 · 농장 −10%
	var mist: Dictionary = _put_building(t, "mist_altar", Vector2i(14, 1))
	var farm: Dictionary = _put_building(t, "farm", Vector2i(14, 4))
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "축축함" and r.value == -2) and is_equal_approx(t.efficiency(farm), 0.9),
		"안개 제단: 영지민 전체 기분 −2, 농장 효율 90%")
	t.buildings.erase(mist)
	t.buildings.erase(farm)
	# 구울 우리: 상한 +5, 식사 0.5 (올림)
	var cap: int = t.castle.ghoul_cap()
	_check(t.castle.ghoul_meal(3) == 3, "구울 3명 식사 피 3")
	_put_building(t, "ghoul_pen", Vector2i(1, 14))
	_check(t.castle.ghoul_cap() == cap + 5 and t.castle.ghoul_meal(3) == 2, "구울 우리: 상한 +5, 구울 3명 식사 피 2 (0.5씩 올림)")
	# 피 증류소: 주인 1명, 피 10 → 진한 피 3
	var still: Dictionary = _put_building(t, "blood_distillery", Vector2i(5, 14))
	_check(TerritoryLogic.building_data("blood_distillery").slots_owner == 1 and t.book.free_seats(still) == 1, "증류소 주인 칸 1")
	t.book.set_job(t.book.people[0], "")
	_check(t.book.seat_best(still) and t.book.sent_to(still.uid).size() == 1 and not t.book.seat_best(still), "주인은 1명까지")
	t.blood = 30
	t.advance_day()
	_check(int(t.items.get("thick_blood", 0)) == 3, "하루 피 10 → 진한 피 3 (%s)" % t.items)
	# 심문실 (성 안): 비용은 바로, 다음 날부터
	t.gold = 100
	t.gain("iron", 5)
	t.brick = 8  # C-021: 돌 15 → 벽돌 8
	_check(t.castle.part_block_reason("interrogation_room") == "", "심문실 지을 수 있음")
	t.castle.build_part("interrogation_room")
	_check(not t.castle.has_part("interrogation_room") and t.gold == 50, "심문실: 금화 50 바로, 오늘은 아직")
	t.day += 1
	_check(t.castle.has_part("interrogation_room"), "다음 날 심문실 문을 엶")
	_check(t.book.fear_of(p) >= 2 and t.aura_sources().any(func(s: Dictionary) -> bool: return s.id == "interrogation_room" and s.global), "심문실: 영지민 전체 공포 +2 (밤마다 비명)")
	t.castle.add_prisoner("bandit")
	var prisoner: Dictionary = t.castle.prisoners[-1]
	var intel: int = t.castle.intel
	t.castle.prisoner_action(prisoner.id, "interrogate")
	_check(t.castle.intel == intel + 2, "심문 1번에 정보 2")
	_check(is_equal_approx(t.castle.persuade_chance(prisoner), minf(t.rules.persuade_base + t.fear * t.rules.persuade_per_fear + 0.2, 1.0)), "심문실: 설득 +20%")
	# 핏빛 예배당: 숭배자 2명 · 공포 → 충성 · 아벨 충성 −5
	while t.book.people.size() < 4:
		t.book.add(t.book.make("migrant"))
	for person in t.book.people:
		person.traits.erase("worshipper")
		person.traits.erase("pious")
		person.fear = 50
		person.loyalty = 30
	t.companions["priest"] = {"loyalty": 50}
	_put_building(t, "blood_chapel", Vector2i(9, 14))
	var report: Array[String] = []
	t._chapel_mass(report)
	var worshippers: int = t.book.people.filter(func(q: Dictionary) -> bool: return q.traits.has("worshipper")).size()
	_check(worshippers == 2 and t.book.people[0].fear == 45 and t.book.people[0].loyalty == 35 and int(t.companions.priest.loyalty) == 45,
		"밤의 미사: 숭배자 2명, 공포 50 → 45 · 충성 +5, 아벨 충성 −5")
	# 가면 무도회장: 연회 7일에 1번
	_put_building(t, "masquerade_hall", Vector2i(14, 14))
	t.blood = 40
	t.gold = 200
	t.castle.rival_tension = 15
	t.hold_banquet()
	_check(t.castle.rival_tension == 5 and t.blood == 10 and t.gold == 100 and int(t.companions.priest.loyalty) == 48, "연회: 피 30 · 금화 100 → 긴장도 −10, 동료 충성 +3")
	_check(t.banquet_block_reason() != "", "연회는 7일에 1번")
	# 저장
	var copy := TerritoryLogic.from_dict(m, t.rules, t.to_dict())
	_check(copy.castle.has_part("interrogation_room") and copy.last_banquet == t.last_banquet, "저장: 심문실 · 마지막 연회")


func _test_vampire_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	var t: TerritoryLogic = run.territory
	var o: Vector2i = t.map.legacy_offset
	_put_building(t, "coffin_crypt", o + Vector2i(1, 1))
	_put_building(t, "bat_roost", o + Vector2i(1, 4))
	_check(t.kin_cap_bonus() == 1 and run.night_bonuses().has("lord_max_hp_10") and run.night_bonuses().has("bat_scout"), "관 안치소: 혈족 상한 +1 · 밤 보너스, 박쥐 둥지 정찰")
	_check(t.upkeep_total() == 1, "유지비 합: 관 안치소 피 1")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord_base: UnitData = load("res://data/units/lord.tres")
	var lord: BattleUnit = BattleLogic.from_encounter(encounter, run).get_lord()
	_check(lord.data.max_hp == roundi(lord_base.max_hp * 1.1), "관 안치소: 영주 최대 HP +10%% (%d)" % lord.data.max_hp)
	t.items["thick_blood"] = 1
	t.items["rose_potion"] = 2
	run.leave_territory()
	run.depart()
	_check(run.night_bonuses().has("hp_cost_minus_2") and run.night_bonuses().has("drain_plus_15") and not t.items.has("thick_blood") and int(t.items.rose_potion) == 1,
		"출발 때 진한 피 · 장미 물약을 하나씩 마심 → 이 밤 보너스")
	var field := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 1)
	t.castle.intel = 0
	_check(run.reveal_intel(field) == 1, "박쥐 정찰: 정보가 없어도 숨은 곳 1곳 표시")
	_check(run.card_slots("blacksmith") == run.plan.companion_learned_slots, "혈족 회랑이 없으면 스킬 칸 그대로")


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
	# 짐을 지면 느림 (규칙 그대로)
	var c: Dictionary = a.duplicate(true)
	c.carry_n = 1
	_check(lg.draw_pos(c, 1.0).distance_to(start) < full.distance_to(start), "짐을 지면 1분에 덜 감")


## C-014: 피의 목욕탕 (2단계, 영지에 1채) — 새벽 06:00에 쿨타임이 끝난 혈족만 알아서 목욕 → 기분 +10 (24시간), 쿨타임 24시간
func _test_blood_bath() -> void:
	var t := _flat()
	t.gold = 9999
	t.wood = 999
	t.stone = 999
	t.iron = 99
	t.blood = 999
	_check(t.place_block_reason("blood_bath", Vector2i(0, 0)) == "영지 2단계부터", "2단계부터")
	t.stage = 2
	_put_building(t, "blood_bath", Vector2i(1, 14))
	_check(t.place_block_reason("blood_bath", Vector2i(0, 0)) == "영지에 1채만", "영지에 1채만")
	var b: Dictionary = t.buildings[-1]
	_check(BuildingTip.bath_text(t) == "혈족이 없습니다", "혈족이 없으면 툴팁 '혈족이 없습니다'")
	t.companions = {"hunter": {"kin": true}, "cook": {"kin": false}}
	t.day = 3
	t.minute = 0
	t.day_started = false
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base, "혈족 기분 기본 %d" % t.rules.kin_mood_base)
	var lines: Array[String] = t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base + t.rules.bath_mood and t.kin_mood_reasons("hunter")[0].text == "피의 목욕",
		"06:00 자동 목욕: 기분 %d ('피의 목욕' +%d)" % [t.kin_mood("hunter"), t.rules.bath_mood])
	_check(lines.any(func(l: String) -> bool: return l.contains("피의 목욕탕")) and t.bathed_this_morning() == ["hunter"], "집사 보고 + 지도: 오늘 새벽 목욕한 혈족")
	_check(not t.kin_state.has("cook"), "인간 동료는 안 씀")
	t.minute = 600  # 16:00
	_check(t.bath_cooldown_left("hunter") == 1440 - 600 and BuildingTip.bath_text(t).contains("다시 목욕까지 14:00"), "툴팁: %s" % BuildingTip.bath_text(t))
	_check(BuildingTip.for_building(t, b).contains("다시 목욕까지"), "지도 툴팁 '지금:' 줄에 혈족별 쿨타임")
	# 저장하고 불러와도 그대로
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	copy.companions = t.companions
	copy.minute = 600
	_check(copy.bath_cooldown_left("hunter") == t.bath_cooldown_left("hunter") and copy.kin_mood("hunter") == t.kin_mood("hunter"), "저장·불러오기: 쿨타임·기분 그대로")
	# 다음 새벽: 쿨타임이 딱 끝나 다시 목욕 → 끊기지 않음
	t.day = 4
	t.minute = 0
	t.day_started = false
	t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base + t.rules.bath_mood and t.kin_mood_reasons("hunter").size() == 1, "다음 새벽에도 다시 목욕 (기분 이유는 하나)")
	# 목욕탕이 없으면 24시간 뒤 효과가 끝남
	t.buildings.erase(b)
	t.day = 5
	t.minute = 0
	t.day_started = false
	t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base, "목욕탕이 없으면 목욕 안 함 → 24시간 뒤 기분 %d" % t.rules.kin_mood_base)
	_check(t.book.people.all(func(p: Dictionary) -> bool: return not p.memories.any(func(m: Dictionary) -> bool: return m.key == "blood_bath")), "영지민 기분에는 변화 없음")


## C-015: 배고픔 단계 — 인간은 포만감 30/10 + 식량 예고, 혈족은 오늘 먹음 / 피 모자람 / 어제 굶음
func _test_hunger_faces() -> void:
	var t := _flat()
	var p: Dictionary = t.book.people[0]
	t.food = 9999
	p.satiety = 75
	_check(t.hunger_stage(p) == 0, "포만감 75 · 식량 넉넉: 괜찮음")
	t.food = 0
	_check(t.hunger_stage(p) == 1 and t.hunger_tip(p).begins_with("배고픔"), "식량이 저녁 끼니에 모자람 → 배고픔 (%s)" % t.hunger_tip(p))
	t.food = 9999
	p.satiety = 20
	_check(t.hunger_stage(p) == 1, "포만감 20: 배고픔")
	p.satiety = 0
	_check(t.hunger_stage(p) == 2 and t.hunger_tip(p).begins_with("굶주림"), "포만감 0: 굶주림")
	_check(t.resident_warnings().hungry == 1 and t.resident_matches(p, "hungry"), "경고 묶음·목록 거르기: 굶주림 1")
	# 인간 동료: 급식소 규칙 그대로
	t.companions = {"hunter": {"kin": false}, "cook": {"kin": true}}
	t.hunger_days = 0
	_check(t.companion_hunger_stage("hunter") == 0, "인간 동료: 식량 넉넉하면 괜찮음")
	t.food = 0
	_check(t.companion_hunger_stage("hunter") == 1, "인간 동료: 식량 예고가 모자라면 배고픔")
	t.hunger_days = 1
	_check(t.companion_hunger_stage("hunter") == 2, "인간 동료: 어제 식량이 모자랐으면 굶주림")
	# 혈족
	t.blood = 999
	_check(t.kin_thirst_stage("cook") == 0, "혈족: 피 넉넉 → 괜찮음")
	t.blood = 0
	t.items.erase("thick_blood")
	_check(t.kin_thirst_stage("cook") == 1 and t.kin_thirst_tip("cook").begins_with("목마름"), "혈족: 피가 해 질 녘 식사에 모자람 → 목마름")
	t.items["thick_blood"] = 5
	_check(t.kin_thirst_stage("cook") == 0, "진한 피가 있으면 목마르지 않음")
	t.kin_unfed.assign(["cook"])
	_check(t.kin_thirst_stage("cook") == 2 and t.companion_hunger_stage("cook") == 2, "어제 못 마심 → 갈증")
	_check(t.warnings().any(func(w: Dictionary) -> bool: return w.id == "kin_thirst" and w.count == 1), "경고 묶음: 갈증 혈족 1")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.kin_unfed == t.kin_unfed, "저장·불러오기: 갈증 혈족 그대로")
	# 그림이 만들어지는지 (표정 3 × 인간/혈족, 아이콘)
	var ok: bool = true
	for kin: bool in [false, true]:
		for s in 3:
			ok = ok and HungerFace.face(s, kin).get_width() == 12
		ok = ok and HungerFace.icon(0, kin) == null and HungerFace.icon(2, kin).get_width() == 8
	_check(ok, "표정 12×12 · 아이콘 8×8")


func _test_lord_sun() -> void:
	var t := _flat()
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	_check(t.lord_at() == gate, "영주는 처음 성문 앞 %s" % gate)
	_check(t.in_shade(Vector2(gate) + Vector2(0.5, 0.5)), "성 둘레는 그늘")
	var far := Vector2(19.5, 19.5)
	_check(not t.in_shade(far), "성에서 %d칸 넘으면 햇빛" % roundi(t.rules.castle_shade_radius))
	_check(t.sun_step(9, far) == 0 and t.sun_step(1, far) == 1, "그늘 밖 10분마다 1번")
	t.sun_step(5, far)
	_check(t.sun_step(3, Vector2(gate)) == 0 and t.sun_carry == 0, "그늘에 들면 처음부터")
	var path: Array[Vector2i] = t.logistics.path_for_lord(gate, Vector2i(19, 19))
	_check(not path.is_empty() and path[-1] == Vector2i(19, 19) and path.all(func(c: Vector2i) -> bool: return t.logistics.walkable(c)), "오른쪽 클릭 길찾기: %d칸" % path.size())
	_check(t.logistics.path_for_lord(gate, Vector2i(9, 9)).size() > 0 and not t.castle_center().is_zero_approx(), "막힌 칸(성)을 누르면 그 옆까지")
	# 검은 장막탑: 첫 채 무료, 반경 10 그늘
	_check(t.build_cost("veil_tower").is_empty(), "첫 검은 장막탑은 무료")
	t.gold = 0
	t.wood = 0
	_check(t.place("veil_tower", Vector2i(17, 17)), "돈이 없어도 지음")
	var tower: Dictionary = t.buildings[-1]
	_deliver(t)
	_check(tower.days_left == 0, "재료가 없으니 바로 완공")
	_check(t.in_shade(far) and t.nearest_shade(far).distance_to(t.center_of(tower)) < 0.1, "반경 10칸 그늘 + 화살표는 가까운 탑 쪽")
	_check(not t.build_cost("veil_tower").is_empty() and t.veil_freebie_used, "두 번째부터는 돈")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.veil_freebie_used and copy.lord_at() == t.lord_at(), "저장: 무료 쓴 것 · 영주 자리")
	# 안개 제단이 있으면 영지 전체 그늘
	var t2 := _flat()
	t2.buildings.append({"uid": 99, "id": "mist_altar", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1})
	_check(t2.count_on("mist_altar") == 0 or t2.in_shade(far), "안개 제단 = 영지 전체 그늘")


## 숲(F)이 왼쪽 줄에 있는 빈 분지
func _forest_flat() -> TerritoryLogic:
	var t := _flat()
	var rows: PackedStringArray = t.map.rows.duplicate()
	for y in rows.size():
		rows[y] = "F" + rows[y].substr(1)
	t.map.rows = rows
	t.logistics.dirty = true
	return t


func _test_territory_battles() -> void:
	var t := _flat()
	t.gold = 9999
	t.day_started = true
	t.minute = 0
	_check(t.battle_kinds_possible().is_empty(), "포로·첩자·늑대 조건이 없으면 사건 후보 없음")
	# 날뛰는 구울: 굶어 눈이 뒤집힌 구울이 있으면 다음 날 꼭
	t.book.ghouls.append({"id": 900, "name": "구울 갑", "rampage": true, "hungry_days": 3, "fed": true})
	t.day = 4
	t.plan_battle_event([])
	_check(t.battle_plan.get("kind", "") == "rampage" and int(t.battle_plan.at) >= t.rules.battle_event_from, "날뛰는 구울: 그날 꼭 (%s)" % t.battle_plan)
	t.battle_plan.at = 5
	var lines: Array[String] = t.work_until(6)
	_check(t.battle_event.get("kind", "") == "rampage" and t.battle_event.enemies == ["starving_ghoul"] and lines.any(func(l: String) -> bool: return l.contains("영주님이 가셔야")), "정한 시각에 나타남 + 알림")
	_check(t.logistics.walkable(t.battle_event_cell()), "사건 자리는 걸어갈 수 있는 칸")
	var fear: int = t.book.people[0].fear
	lines = t.win_battle_event()
	_check(t.battle_event.is_empty() and not t.book.ghouls[0].rampage and t.book.people[0].fear == fear + t.rules.rampage_win_fear, "이김: 구울 진정 · 영지민 공포 +%d" % t.rules.rampage_win_fear)
	t.book.ghouls[0].rampage = true
	t.start_battle_event("rampage")
	var deadline: int = int(t.battle_event.deadline)
	_check(deadline == t.minute + t.rules.battle_event_deadline, "기한 2시간")
	fear = t.book.people[0].fear
	lines = t.work_until(deadline)
	_check(t.battle_event.is_empty() and t.book.people[0].fear >= fear + t.rules.rampage_fail_fear,
		"기한 지남: 영지민 공포 +%d" % t.rules.rampage_fail_fear)
	# 탈옥
	t.castle.add_prisoner("bandit")
	_check(t.battle_kinds_possible() == ["jailbreak"], "포로가 있으면 탈옥 후보")
	t.rules = t.rules.duplicate()
	t.rules.jailbreak_helper_chance = 1.0
	t.start_battle_event("jailbreak")
	_check(t.battle_event.enemies == ["bandit", "bandit"] and t.battle_event.has("helper"), "포로 + 도운 영지민 (충성 가장 낮은)")
	var helper: int = int(t.battle_event.helper)
	var people: int = t.residents
	t.win_battle_event()
	_check(t.castle.prisoners.size() == 2 and t.residents == people - 1 and t.book.by_id(helper).is_empty(), "이김: 포로 그대로 + 도운 영지민도 감옥")
	var tension: int = t.castle.rival_tension
	t.start_battle_event("jailbreak")
	t.fail_battle_event()
	_check(t.castle.prisoners.size() == 1 and t.castle.rival_tension == tension + t.rules.jailbreak_fail_tension, "놓침: 포로 도망 · 긴장도 +%d" % t.rules.jailbreak_fail_tension)
	# 사냥꾼 첩자: 2단계 · 긴장도 50
	t.castle.rival_tension = 60
	_check(not t.battle_kinds_possible().has("spy"), "1단계엔 첩자 없음")
	t.stage = 2
	_check(t.battle_kinds_possible().has("spy"), "2단계 · 긴장도 60 → 첩자 후보")
	t.start_battle_event("spy")
	_check(t.battle_event.enemies == ["empire_scout", "bandit"] and t.battle_level() == 3, "첩자 + 도적, 레벨 3")
	t.win_battle_event()
	_check(t.castle.intel == 1, "이김: 정보 +1")
	t.start_battle_event("spy")
	t.fail_battle_event()
	_check(t.raid_bonus_pct == t.rules.spy_fail_raid_pct, "놓침: 다음 보복 +%d%% (기록만)" % t.rules.spy_fail_raid_pct)
	# 늑대 떼: 숲 3칸 안 농장
	var w := _forest_flat()
	w.gold = 9999
	w.wood = 999
	w.stone = 999
	_put_building(w, "farm", Vector2i(13, 2))
	_check(w.battle_kinds_possible().is_empty(), "숲에서 먼 농장은 늑대 없음")
	_put_building(w, "farm", Vector2i(2, 14))
	var farm: Dictionary = w.buildings[-1]
	_check(w.battle_kinds_possible() == ["wolves"], "숲 3칸 안 농장 → 늑대 후보")
	w.start_battle_event("wolves")
	_check(int(w.battle_event.farm) == int(farm.uid) and w.battle_event.enemies.size() in [2, 3] and w.battle_event.enemies.all(func(e: String) -> bool: return e == "wolf"), "늑대 2~3")
	var eff: float = w.efficiency(farm)
	w.fail_battle_event()
	_check(is_equal_approx(w.efficiency(farm), eff * w.rules.wolves_fail_output), "놓침: 그날 농장 산출 −50%")
	w.day += 1
	_check(is_equal_approx(w.efficiency(farm), eff), "다음 날은 그대로")
	# 저장
	t.start_battle_event("spy")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.battle_event == t.battle_event and copy.raid_bonus_pct == t.raid_bonus_pct and copy.battle_event_cell() == t.battle_event_cell(), "저장·불러오기: 사건 그대로")
	# 하루 1번, 확률
	var count: int = 0
	var r := _forest_flat()
	_put_building(r, "farm", Vector2i(2, 14))
	for d in 300:
		r.day = d
		r.plan_battle_event([])
		if not r.battle_plan.is_empty():
			count += 1
	_check(count > 60 and count < 140, "1단계: 3일에 1번꼴 (300일 중 %d)" % count)


func _test_territory_battle_run() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.leave_territory()
	run.kin.append("blacksmith")
	var choices: Array[Dictionary] = run.territory_battle_choices(true)
	var smith: Dictionary = choices.filter(func(c: Dictionary) -> bool: return c.id == "blacksmith")[0]
	_check(smith.reason.begins_with("혈족"), "낮엔 혈족 못 나옴 (%s)" % smith.reason)
	_check(not choices.any(func(c: Dictionary) -> bool: return c.id == "lord"), "영주는 고르는 칸이 아니라 늘 나감")
	var free: Array = choices.filter(func(c: Dictionary) -> bool: return c.reason == "").map(func(c: Dictionary) -> String: return c.id)
	t.start_battle_event("spy")
	var encounter: EncounterData = run.make_territory_encounter(free)
	_check(encounter.party[0].is_lord and encounter.party.size() == 1 + mini(free.size(), 4) and encounter.enemies.size() == 2, "파티: 영주 + 고른 %d명 · 적 2" % free.size())
	_check(encounter.title.contains("사냥꾼 첩자"), "제목: %s" % encounter.title)
	# 햇빛 피해는 그 밤까지 이어짐, 0이면 죽음
	run.hp.clear()
	_check(run.apply_sun_damage(3, 10) and absf(run.lord_hp_ratio() - 0.7) < 0.02, "햇빛 3번 → HP 70%")
	_check(not run.apply_sun_damage(7, 10), "HP 0 → 영주 사망")
	run.hp.clear()
	run.depart()


func _test_witch_swamp() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_256.tres")
	var t := TerritoryLogic.new(m, _rules2())
	var hut: Rect2i = m.witch_rect()
	var door: Vector2i = m.witch_door()
	var dist: float = m.swamp_center().distance_to(t.castle_center())
	_check(hut.size == Vector2i(3, 3) and hut.position.x < 100 and hut.position.y < 100 and dist > 50.0 and dist < 70.0, "마녀의 집 3×3, 성에서 북서쪽 %d칸 (%s)" % [roundi(dist), hut])
	_check(m.swamp_radius == 12.0 and m.tile(door) == "K", "늪 반경 12 · 문 앞은 오솔길")
	var kinds: Dictionary = {}
	for y in range(hut.position.y - 14, hut.end.y + 14):
		for x in range(hut.position.x - 14, hut.end.x + 14):
			var ch: String = m.tile(Vector2i(x, y))
			if TerritoryMapData.SWAMP.contains(ch):
				kinds[ch] = int(kinds.get(ch, 0)) + 1
	_check(kinds.size() == 6 and int(kinds.V) > 50 and int(kinds.U) > 100, "늪 칸 6종 (%s)" % kinds)
	# 영지민은 늪에 안 들어감 · 짓기·개간 안 됨
	var mud := Vector2i(-1, -1)
	for y in range(hut.position.y - 6, hut.end.y + 6):
		for x in range(hut.position.x - 6, hut.end.x + 6):
			if m.tile(Vector2i(x, y)) == "U" and mud.x < 0:
				mud = Vector2i(x, y)
	_check(not t.logistics.walkable(door) and not t.logistics.walkable(mud), "영지민 길: 늪 칸 못 지나감")
	t.gold = 999
	t.wood = 999
	_check(t.place_block_reason("house", mud) != "" and t.clear(mud) != "", "늪은 짓기·개간 안 됨 (%s)" % t.place_block_reason("house", mud))
	# 영주: 3일 06:00 전엔 못 들어감
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	t.day = 2
	_check(not t.swamp_open() and t.logistics.path_for_lord(gate, door).is_empty() and not t.near_witch(door), "2일: 늪이 짙은 안개 (영주도 못 감)")
	t.day = 3
	var path: Array[Vector2i] = t.logistics.path_for_lord(gate, door)
	_check(t.swamp_open() and not path.is_empty() and path[-1] == door and path.any(func(c: Vector2i) -> bool: return m.tile(c) == "K"), "3일: 성문 → 판자 길 → 문 앞 (%d칸)" % path.size())
	_check(t.logistics.lord_walkable(mud) and not t.logistics.lord_walkable(hut.position) and t.near_witch(door), "영주는 진흙을 걷고, 집·늪물은 못 지나감")
	var water := Vector2i(-1, -1)
	for y in range(hut.position.y - 10, hut.end.y + 10):
		for x in range(hut.position.x - 10, hut.end.x + 10):
			if m.tile(Vector2i(x, y)) == "V" and water.x < 0:
				water = Vector2i(x, y)
	_check(not t.logistics.lord_walkable(water), "늪물은 영주도 못 지나감")
	_check(is_equal_approx(t.logistics._lord_grid().get_point_weight_scale(mud), Logistics.MUD_SLOW), "진흙은 1.5배 느림 (길찾기 무게)")
	# 그늘: 늪 안은 햇빛 없음
	_check(t.in_shade(m.swamp_center() + Vector2(0, 8)) and not t.in_shade(m.swamp_center() + Vector2(0, 30)), "늪 안 = 그늘, 늪 밖(성에서 먼 곳) = 햇빛")
	# 늪 냄새: 늪 경계 + 4칸
	_check(t.smells_swamp(m.swamp_center() + Vector2(0, 15)) and not t.smells_swamp(m.swamp_center() + Vector2(0, 17)), "늪 냄새: 경계 + 4칸까지")
	# 3일 새벽 보고
	t.day = 2
	t.day_started = false
	t.minute = 0
	t.companions = {"hunter": {}}
	t.day = 3
	var lines: Array[String] = t.start_day()
	_check(lines.any(func(l: String) -> bool: return l.contains("북서쪽 늪의 안개")) and lines.any(func(l: String) -> bool: return l.contains("리라")), "3일 새벽: 안개가 옅어짐 + 리라 한 줄")


func _test_witch_day() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	t.day = 3
	t.gold = 200
	t.blood = 100
	run.witch_open()
	var shop: Array[Dictionary] = run.witch.visible_stock()
	_check(run.witch.stock_day == 3 and shop.size() == 4 and shop[0].item == "witch_heal", "3일 상점: 고정 2 + 무작위 2")
	run.witch_buy(0, false)
	run.witch_buy(0, true)
	_check(t.gold == 180 and t.blood == 90 and run.inventory.get("witch_heal", 0) == 2 and run.witch_buy_block(shop[0], false) == "다 팔림", "치유 물약 금화 20 · 피 10, 하루 한 칸 2개")
	run.witch_open()  # 같은 날 다시 들어가도 그대로
	_check(run.witch_buy_block(run.witch.visible_stock()[0], false) == "다 팔림", "같은 날 다시 와도 다 팔림")
	t.day = 4
	run.witch_open()
	_check(run.witch.stock_day == 4 and int(run.witch.visible_stock()[0].left) == 2, "다음 날 06:00: 상점이 바뀜")
	# 재료 팔기 · 모아 오기: 창고 + 소지품
	t.items["herb"] = 2
	run.inventory["herb"] = 1
	_check(run.witch_holding("herb") == 3, "가진 약초: 창고 2 + 소지품 1")
	run.witch_sell("herb")
	_check(t.gold == 180 + 3 * run.witch_sell_price("herb") and run.witch_holding("herb") == 0, "약초 3개 팔기")
	run.witch.offer = run.witch.rules.quests[0].duplicate(true)
	run.witch_accept()
	_check(int(run.witch.quest.deadline) == 7, "모아 오기: 받은 날 + 3일 낮까지")
	t.items["herb"] = 5
	var gold: int = t.gold
	var text: String = run.witch_turn_in(1)
	_check(t.gold == gold + 40 and run.witch.friendship == 10 and not t.items.has("herb"), "약초 5 넘김 → 금화 40 + 친분 10 (%s)" % text)
	_check(run.witch._make_offer(4, t.rng).is_empty() and not run.witch._make_offer(5, t.rng).is_empty(), "새 의뢰는 다음 날")
	# 사냥 의뢰: 받은 뒤 첫 사냥 밤 → 그 새벽(다음 날)까지 넘김, 그다음 날이면 실패
	t.day = 5
	run.witch.offer = run.witch.rules.quests[3].duplicate(true)
	run.witch_accept()
	_check(int(run.witch.quest.deadline) == 6 and run.witch.quest.text.contains("다음 사냥 밤"), "사냥: 5일 낮에 받아 6일 밤 사냥 → 6일 낮까지")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.witch.friendship == 10 and copy.witch.quest.id == "hunt_wolves" and copy.witch.stock_day == 4, "저장·불러오기: 친분 · 받은 의뢰 · 상점 그대로")
	t.day = 6
	run.witch_open()
	_check(not run.witch.quest.is_empty(), "6일 낮: 아직 기한 안")
	t.day = 7
	run.witch_open()
	_check(run.witch.quest.is_empty() and run.witch.friendship == 5, "7일: 기한이 지나 실패 (친분 −5)")
	# 단골 · 밤의 벗
	run.witch.friendship = 30
	_check(run.witch.visible_stock().size() == 6 and run.witch.tier_name() == "단골", "단골: 흡혈 강화 약 · 희귀 재료 칸")
	run.witch.quest = {"id": "x", "kind": "gather", "item": "herb", "need": 1, "rewards": [{"gold": 40}], "text": "x"}
	_check(run.witch.reward_options()[0].gold == 60, "단골: 의뢰 보상 ×1.5")
	run.witch.quest = {}
	run.witch.friendship = 70
	var last: Dictionary = run.witch.visible_stock()[-1]
	_check(last.name == "저주 장신구" and run.witch_buy_block(last, false) == "구현 전", "밤의 벗: 저주 장신구 칸 (구현 전)")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(Array(encounter.items).any(func(i: ItemData) -> bool: return i.id == "witch_heal"), "산 물약은 다음 전투 아이템에")


## C-020 ⑥: 성문 면접 (residents.md 9장)
func _test_gate() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.rules.gate_applicants = PackedInt32Array([4, 6, 8])  # 면접 흐름은 예전 인원으로 봄 (C-033 공식은 _test_gate_count)
	t.rules.gate_bed_max = 0
	t.rules.gate_fed_bonus = 0
	t.rules.gate_couple_every = 0  # 부부 카드는 _test_life에서
	var list: Array[Dictionary] = t.gate.open_today()
	_check(list.size() == 4 and list.all(func(a: Dictionary) -> bool: return a.kind == "normal"), "1일 지원자 4명 (동료 · 수상한 지원자 없음)")
	_check(list.filter(func(a: Dictionary) -> bool: return a.person.gender == "m").size() == 2, "1일은 남 2 · 여 2")
	_check(t.gate.pending() and t.residents == 2, "받기 전엔 영지민 그대로 (지원자는 명단 밖)")
	_check(t.gate.open_today() == list, "같은 날 다시 열면 남은 지원자 그대로")
	var lumber := _put_building(t, "lumber_yard", Vector2i(0, 0))
	var a: Dictionary = list[0]
	a.person.skills = {"wood": 2}
	_check(t.gate.recommended_job(a) == "gather" and t.gate.seat_for("gather") == lumber.uid, "벌목 솜씨 → 채집 추천, 빈 벌목장 칸에 앉음")
	_check(t.gate.home_choices(a).is_empty() and t.gate.default_home(a) == 0, "빈 집이 없으면 노숙")
	var hut := _put_building(t, "hovel", Vector2i(0, 4))
	_check(t.book.residents_of(hut.uid).size() == 2, "움막 (2명) 에 한스 · 그레타가 먼저 들어감")
	var cottage := _put_building(t, "house", Vector2i(4, 0))
	var p: Dictionary = a.person
	_check(t.gate.accept(0, "gather", cottage.uid).contains("받았습니다") and t.residents == 3 and p.home == cottage.uid and p.job_pref == "gather"
		and int(p.work_pref) == lumber.uid, "받기: 영지민 +1 · 고른 집 · 고른 일(빈 칸)")
	var b: Dictionary = list[0]
	if b.person.gender == p.gender:
		b.person.gender = "f" if p.gender == "m" else "m"
	var choices: Array[Dictionary] = t.gate.home_choices(b)
	_check(not choices.is_empty() and choices[0].uid == cottage.uid and choices[0].heart and t.gate.default_home(b) == cottage.uid,
		"반대 성별이 혼자 사는 오두막은 ♥ (맨 앞 · 기본)")
	var left: int = list.size()
	_check(t.gate.reject(0).contains("돌려보냈습니다") and list.size() == left - 1 and t.residents == 3, "돌려보내기: 사라짐")
	t.gate.accept(0, "", 0)
	_check(t.book.people[-1].home == 0 and int(t.book.people[-1].home_pref) == -1, "빈자리가 있어도 「집 없이」 → 노숙 (그대로)")
	t.gate.reject_rest()
	_check(not t.gate.pending() and t.gate.accepted_today == 2, "다 끝남: 오늘 2명")
	# 2일: 6명 + 볼크 — 출정이 열린 뒤에 오면 바로 동료 카드 (C-026: 그 전에는 보통 지원자 모양, _test_run_link)
	t.companions_revealed = true
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	t.rules.suspicious_chance = 0.0
	t.day = 2
	list = t.gate.open_today()
	var volk: int = list.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(list.size() == 1 and volk >= 0 and list[volk].unit == "blacksmith", "2일 아침: 볼크만 (보통 지원자는 낮에 확률로, 2026-12-09)")
	_check(t.gate.companion_due("cook") == false, "마르타는 3일 · 식당이 있어야 옴")
	# 저장: 남은 지원자 (영지민 사전은 int로)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.gate.applicants.size() == 1 and copy.gate.gate_day == 2 and copy.gate.offered == ["blacksmith"]
		and copy.gate.applicants.all(func(x: Dictionary) -> bool: return x.person.is_empty() or typeof(x.person.id) == TYPE_INT), "저장 → 불러오기: 남은 지원자 그대로")
	_check(t.gate.accept(volk, "", 0).contains("동료로 합류") and t.gate.take_joined() == ["blacksmith"] and t.gate.take_joined().is_empty(), "볼크를 받음 → 런에 넘길 동료")
	# 볼크를 돌려보내면 4일 면접에 다시 옴
	var g := _flat()
	g.gate.offers = {"blacksmith": 2}
	g.day = 2
	var gl: Array[Dictionary] = g.gate.open_today()
	var vi: int = gl.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(g.gate.reject(vi).contains("4일"), "볼크를 돌려보냄 → 4일 면접에 다시 옴")
	g.day = 3
	var back3: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	g.day = 4
	var back4: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(not back3 and back4, "3일엔 없고 4일에 다시")
	# 3일: 8명 + 마르타 + 수상한 지원자 (마늘 목걸이)
	_put_building(t, "canteen", Vector2i(13, 0))
	t.rules.suspicious_chance = 1.0
	t.gate.table = t.gate.table.duplicate()
	t.gate.table.suspicious = [t.gate.table.suspicious[0]]
	t.day = 3
	list = t.gate.open_today()
	_check(list.size() == 1 and list[0].unit == "cook", "3일 아침: 마르타만 (식당이 있음)")
	t.gate.applicants.clear()
	t.rules.gate_visit_chance = 1.0
	t.rules.gate_visit_min = 2
	t.rules.gate_visit_max = 2
	var came: String = t.gate.visit_hour()
	list = t.gate.applicants
	var sus: int = list.find_custom(func(x: Dictionary) -> bool: return x.kind == "suspicious")
	_check(came.contains("나그네가 3명") and list.size() == 3 and sus >= 0 and t.book.has_trait(list[sus].person, "pious") and list[sus].person.skills.values().max() >= 2,
		"한 시간마다 확률로 나그네 2명 + 수상한 지원자 (신앙심 깊음 · 솜씨 ★2) — %s" % came)
	_check(t.gate.visit_hour() == "", "면접이 밀려 있으면 더 안 옴")
	t.suspicion = 0
	t.gate.accept(sus, "build", 0)
	_check(t.suspicion == 5, "수상한 지원자를 받음 → 의심 +5")
	t.gate.applicants.clear()
	t.rules.gate_visit_chance = 0.0
	_check(t.gate.visit_hour() == "" and not t.gate.pending(), "확률이 안 맞으면 아무도 안 옴")
	var day1 := _flat()
	day1.day = 1
	day1.rules.gate_visit_chance = 1.0
	_check(day1.gate.visit_hour() == "" or day1.gate.applicants.size() > 0, "1일은 아침 면접 · 14:00 늦은 지원자만")
	# 4일부터 2~4명 (+ 감찰 통과 뒤 7일 +2)
	t.day = 4
	t.rules.suspicious_chance = 0.0
	t.gate.offers = {}
	var n: int = t.gate.applicant_count(4)
	_check(n >= 2 and n <= 5, "4일부터 2~4명 (기분 60↑ +1) — %d" % n)
	t.audit.result = {"done": true, "day": 3, "grade": "A", "dine": ""}  # 감찰 결과는 audit (C-030)
	_check(t.secret.applicant_change(10) == t.rules.gate_pass_bonus and t.secret.applicant_change(11) == 0, "감찰 통과 뒤 7일 +2, 그 뒤엔 없음")


## C-020 ⑧: 의심 (residents.md 10장, day-events.md 8장)
func _test_suspicion() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	var near := _put_building(t, "dormitory", Vector2i(13, 7))  # 성(8~11) 바로 옆
	t.book.assign_homes()
	_check(t.secret.near_castle_count() == 2, "성 반경 6칸 안 집에 사는 영지민 2명")
	t.suspicion = 20
	var report: Array[String] = []
	t.secret.daily(report)
	_check(t.suspicion == 17 and report.any(func(l: String) -> bool: return l.begins_with("의심 20 → 17") and l.contains("성 이웃 +2") and l.contains("하루 -5")) and report.any(func(l: String) -> bool: return l.begins_with("영지민들 사이 소문")),
		"하루 끝: 성 이웃 +2 · 하루 −5 = 17, 새벽 내역 한 줄 「의심 20 → 17」 · 소문 한 줄 (C-057)")
	var rumor0: Array = Array(t.secret.table.rumors[0])
	_check(t.book.people.any(func(p: Dictionary) -> bool: return p.log.any(func(l: String) -> bool: return rumor0.any(func(r: String) -> bool: return l.contains(r)))), "의심 0~29 소문이 일지에")
	for p in t.book.people:
		t.book.set_home(p, 0)
	report.clear()
	t.secret.daily(report)
	_check(t.suspicion == 12, "노숙은 성 이웃으로 안 셈 → −5만")
	var well := _put_building(t, "well", Vector2i(0, 0))
	t.secret.on_built(well, report)
	t.secret.on_built(_put_building(t, "well", Vector2i(2, 0)), report)
	_check(t.suspicion == 7 and t.secret.well_done, "우물 처음 −5 (두 번째는 없음)")
	t.secret.on_built(_put_building(t, "gallows", Vector2i(4, 0)), report)
	_check(t.suspicion == 12, "교수대 +5")
	# 사건: 2일은 창문의 그림자
	t.day = 2
	var lines: Array[String] = []
	t.secret.morning(lines)
	_check(t.secret.event.get("id", "") == "window" and t.secret.due_event().is_empty(), "2일: 창문의 그림자 (정한 시각 전엔 안 뜸)")
	t.minute = int(t.secret.event.minute)
	var due: Dictionary = t.secret.due_event()
	_check(due.get("id", "") == "window", "시각이 되면 뜸")
	t.secret.answer_event("ignore")
	_check(t.suspicion == 20 and t.secret.due_event().is_empty(), "[못 본 척] → 원래 값 +8, 한 번만 (C-057)")
	t.rules.excuse_success = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	t.secret.event = {"id": "mirror", "minute": 0, "person": 0, "done": false}
	_check(t.secret.choice_block_reason("hush") != "", "[입막음]은 사람이 있어야")
	t.secret.answer_event("excuse")
	_check(t.suspicion == 15, "[둘러댐] 성공 → −5")
	t.rules.excuse_success = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	t.secret.event = {"id": "noise", "minute": 0, "person": 0, "done": false}
	t.secret.answer_event("excuse")
	_check(t.suspicion == 21, "[둘러댐] 실패 → 원래 4 × 1.5 = +6")
	var hushed: Dictionary = t.book.people[0]
	var fear0: int = int(hushed.fear)
	t.secret.event = {"id": "wine", "minute": 0, "person": int(hushed.id), "done": false}
	t.secret.answer_event("hush")
	_check(t.suspicion == 21 and int(hushed.fear) > fear0 and t.book.mood_reasons(hushed).any(func(r: Dictionary) -> bool: return r.text.begins_with("입막음")), "[입막음] → 의심 그대로, 그 사람 공포 +5 · 기분 −10")
	t.suspicion = 17
	_check(t.secret.possible_events().has("window") and not t.secret.possible_events().has("mirror"), "거울 사건은 영지민 15명부터")
	# 100 → (8일 전 처음) 공공연한 비밀 → 60 · 이름 「소문」 (C-050)
	t.suspicion = 98
	t.secret.add(5)
	_check(t.secret.open_secret and t.suspicion == t.rules.open_secret_reset and t.book.people[0].log[-1].contains("밤형 인간") and t.secret.gauge_name() == "소문", "100 → 공공연한 비밀 → 60 · 「소문」 (일지가 바뀜)")
	t.secret.add(50)
	_check(t.suspicion == 99 and not t.secret.hunters_tonight, "8일 전 두 번째 100: 99에서 멈춤 (사냥꾼 안 옴)")
	t.secret.add(-50)
	_check(t.suspicion == 49, "게이지는 계속 움직임")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.open_secret and copy.secret.well_done and copy.secret.counted.size() == 1, "저장 → 불러오기")


## C-020 ⑩: 감찰 (day-play.md 12장)
func _test_inspection() -> void:
	# 3일 16:00 견습 서기 루카의 예비 점검 (C-030): 5칸 · ✔ 보상 · ✖ 주의 항목
	var t := _flat()
	t.plank = 0  # 가공 시작 ✖ (C-021)
	t.brick = 0
	t.first_days = true
	t.day = 3
	t.book.add_new(18, "migrant")
	t.audit.taste = "clean"
	var rows: Array[Dictionary] = t.secret.checklist()
	var ok: Dictionary = {}
	for r in rows:
		ok[r.id] = r.ok
	_check(rows.size() == 5 and not ok.has("population") and not ok.housed and not ok.craft and ok.suspicion and ok.fatigue and ok.satiety,
		"예비 점검 5칸 (영지민 수 없음): 집 ✖ · 가공 시작 ✖ · 의심 ✔ · 피로 ✔ · 포만 ✔")
	_check(t.secret.checklist_shown() and not t.secret.inspection_due(), "3일 16:00 전: 점검표만")
	t.minute = t.rules.review_minute
	_check(t.secret.inspection_due(), "3일 16:00: 루카 도착")
	var gold: int = t.gold
	var food: int = t.food
	var result: Dictionary = t.secret.inspect()
	_check(result.score == 3 and result.watch == ["housed", "craft"] and not t.secret.inspection_due() and not t.secret.checklist_shown(), "3칸 ✔ · 주의 항목 2개 (집 · 가공)")
	_check(t.gold == gold + 20 and t.food == food + 10 and t.secret.applicant_change(4) == 1 and t.secret.applicant_change(5) == 0, "✔ 보상: 의심 금화 +20 · 포만 빵 +10 · 피로 → 내일 면접 +1")
	# 7일 감찰: 장부 (주의 항목 ×2) · 길 · 밤 · 등급
	t.day = 4
	_check(t.audit.days_left() == 3, "4일: 감찰 D-3")
	var ledger: Array[Dictionary] = t.audit.ledger()
	var housed: Dictionary = ledger.filter(func(r: Dictionary) -> bool: return r.id == "housed")[0]
	_check(ledger.size() == 5 and int(housed.mult) == 2, "장부 5칸, 주의 항목 「집」은 ×2")
	var people: int = t.book.population()
	var tax: int = people * t.rules.audit_tax_per_resident * (2 if t.audit.taste == "tax" else 1)
	_check(t.audit.tax_amount() == tax and tax > 0, "C-035 세금 = 영지민 %d × 2 (「세금」 취향이면 × 4) = %d" % [people, tax])
	t.gold = tax - 1
	_check(t.audit.pay_tax().contains("모자랍니다") and not t.audit.tax_paid, "세금: 금화가 모자라면 못 냄")
	t.gold = tax + 50
	_check(t.audit.pay_tax().contains("냈습니다") and t.audit.tax_paid and t.gold == 50, "세금 금화 %d 납부" % tax)
	t.book.add(t.book.make("native"))
	_check(not t.audit.tax_paid and t.audit.tax_due() == t.rules.audit_tax_per_resident * (2 if t.audit.taste == "tax" else 1), "낸 뒤 영지민이 늘면 모자란 만큼 더 내야 함 (%d)" % t.audit.tax_due())
	_check(t.audit.pay_tax().contains("더 냈습니다") and t.audit.tax_paid, "모자란 만큼 더 냄")
	t.day = t.rules.audit_day
	t.minute = t.rules.audit_minute
	_check(t.audit.due(), "7일 18:00: 감찰관 오토 도착")
	_put_building(t, "flowerbed", Vector2i(t.map.castle_rect().position) + Vector2i(2, 5))
	var res: Dictionary = t.audit.start()
	_check(not t.audit.due() and int(res.walk.plus.get("화단", 0)) == 1, "길 옆 화단 → 가점 (%s)" % [res.walk])
	_check(int(res.walk_score) == clampi(20 - 4 * _sum(res.walk.minus) + 8 * _sum(res.walk.plus), 0, 40), "취향 깔끔함: 가점 ×2 (길 %d)" % res.walk_score)
	t.rng.seed = 1
	t.rules.audit_sneak_caught = 1.0
	var sus: int = t.suspicion
	t.audit.choose_night("sneak")
	_check(bool(t.audit.result.caught) and int(t.audit.result.night_score) == 0 and t.suspicion == sus + 20, "몰래 사냥 → 들킴: 밤 0점 · 의심 +20")
	t.day = t.rules.audit_day + 1
	var lines: Array[String] = t.audit.finish()
	var total: int = int(res.ledger_score) + int(res.walk_score)
	var grade: String = "S" if total >= 90 else ("A" if total >= 70 else ("B" if total >= 50 else "C"))
	_check(String(t.audit.result.grade) == grade and lines[0].contains("%s등급" % grade), "8일 06:00 등급 %s (%d점)" % [grade, total])
	_check(t.audit.finish().is_empty(), "등급은 한 번만")
	if grade == "C":
		_check(t.audit.breakfast(true) != "" and t.audit.applicant_change(t.day + 1) == -2, "C → 아침 식사 예: 면접 −2")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.audit.taste == "clean" and copy.audit.tax_paid and String(copy.audit.result.grade) == grade and copy.secret.inspection.watch == ["housed", "craft"], "저장: 취향 · 세금 · 등급 · 주의 항목")
	# 등급 경계 · 저녁 식사 점수
	var g := _flat()
	g.first_days = true
	g.audit.result = {"day": 7, "ledger": {"population": true, "housed": true, "fed_rest": false, "suspicion": true, "tax": true}, "ledger_score": 40, "walk_score": 40, "night": "", "night_score": 0, "done": false, "grade": "", "dine": ""}
	g.audit.choose_night("dine")
	_check(int(g.audit.result.night_score) == mini(g.audit.questions().filter(func(q: Dictionary) -> bool: return q.ok).size() * 7, 20), "저녁 식사: 좋은 답 하나 +7 (최대 20)")
	g.day = 8
	g.audit.finish()
	_check(String(g.audit.result.grade) == ("S" if int(g.audit.result.total) >= 90 else "A") and g.audit.applicant_change(9) == 2, "S · A → 7일 동안 면접 +2 (%d점 %s)" % [g.audit.result.total, g.audit.result.grade])
	# 3일 아침 30명 → 금화 +50
	var c := _flat()
	c.first_days = true
	c.day = 3
	c.book.add_new(28, "migrant")
	gold = c.gold
	var morning: Array[String] = []
	c.secret.morning(morning)
	c.secret.morning(morning)
	_check(c.gold == gold + 50 and morning.size() == 1, "3일 아침 영지민 30명↑: 금화 +50 (한 번)")


func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += int(d[k])
	return n


## C-020 ⑪: 하루 흐름 — 피로 · 식사 · 주인 없음 · 출산이 감찰 체크리스트에 그대로
func _test_first_day_needs() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.slept_day = 1  # 새 게임 1일 06:00 (전날 밤 없음)
	t.food = 99
	var cottage := _put_building(t, "house", Vector2i(0, 0))
	var hall := _put_building(t, "canteen", Vector2i(13, 0))
	t.book.assign_homes()
	_check(not t.has_owner(hall) and t.work_status().any(func(w: Dictionary) -> bool: return w.id == "no_owner") and not t.canteen_serving(),
		"주인 없는 식당: 「주인 없음」 · 밥을 안 줌 (찬 음식)")
	t.work_until(t.rules.work_end_minute)
	var hans: Dictionary = t.book.people[0]
	_check(hans.fatigue >= 28 and hans.fatigue <= 40, "1 · 2일은 18:00에 일이 끝나고 모닥불 (C-031) → 피로 약 +36 (%d)" % hans.fatigue)
	_check(t.secret.checklist().filter(func(r: Dictionary) -> bool: return r.id == "satiety")[0].ok, "찬 음식 두 끼로도 포만감 평균 50↑")
	t.advance_day()
	var lines: Array[String] = t.start_day()
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.fatigue == 0) and t.book.children.size() == 1 and lines.any(func(l: String) -> bool: return l.contains("아기")),
		"오두막에서 자면 피로 0 · 한스와 그레타의 아이 (영지민 %d)" % t.book.population())
	_check(t.secret.housed_count() == 3, "아이는 부모 집 = 집 있음 (3/3)")
	t.book.set_job(hans, "owner", hall.uid)
	_check(t.canteen_serving(), "주인을 앉히면 밥을 줌")


## 예전 테스트용 규칙: 시작 영지민 2명 (한스 · 그레타). C-022부터 게임은 5명 — _test_start에서 따로 확인
func _rules2() -> TerritoryRules:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_residents = 2
	rules.audience_on = true  # 알현 규칙은 그대로 봄 (게임은 꺼 둠, 2026-12-09)
	rules.start_wanderers = 0  # 규칙 테스트는 예전 1일 면접 (떠돌이 3명은 _test_wanderers)
	rules.late_applicant = true
	# 규칙 테스트는 예전 시작 자원(금화 60 · 나무 40 · 돌 40)을 기준으로 씀. 게임 시작값(C-023)은 _test_start가 봄
	rules.start_gold = 60
	rules.start_wood = 40
	rules.start_stone = 40
	return rules


## C-037: 밤 사냥 꺼 둠 — 3일이 지나도 조용한 날 (22:00 취침 → 다음 날), 동료 안 드러남, 피를 못 먹어도 굶주림 없음
func _test_hunt_off() -> void:
	RunState.hunt_on = false
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	for i in 5:
		_check(run.is_quiet_day() and run.manual_bedtime(), "%d일: 조용한 날 · 근무가 끝나면 잠" % run.territory_day())
		run.run_day()
		run.end_quiet_day()
	_check(run.prologue and run.territory_day() == 6 and not run.territory.companions_revealed, "6일 낮까지 사냥 없이 이어짐 · 동료 안 드러남")
	run.territory.blood = 0
	_check(run.territory.lord_meal_result(false) == 0 and run.territory.lord_hunger_days == 0, "피를 못 먹어도 굶주림 없음")
	RunState.hunt_on = true


## C-034: 모닥불은 그날 고름 (영주가 있으면 18:00에 멈춰 물어봄 · 없으면 지난번 선택) · ♥? → 같은 집 → 아이 · 바람 · 창가의 눈빛 · 일기
func _test_life() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.food = 999
	t.book.people.clear()
	for g: String in ["m", "f", "m", "f", "m", "f", "m", "f"]:
		t.book.add(t.book.make("native", "human", {"gender": g}))
	var life: VillageLife = t.life
	# ① 영주가 있는 날: 18:00에서 멈춤 → 안 피움 → 근무 끝까지 일함
	life.ask_bonfire = true
	t.work_until(900)
	_check(t.minute == t.rules.bonfire_minute and life.waiting_answer(), "18:00에서 멈추고 세바스 질문을 기다림")
	life.decide_bonfire(false)
	t.work_until(900)
	_check(t.minute == 900 and not life.evening() and life.crushes.is_empty() and t.bonfire_night_day != 1, "안 피우면 계속 일함 · ♥? 없음 · 아이 확률 그대로")
	_check(t.book.people.all(func(p: Dictionary) -> bool: return not p.memories.any(func(m: Dictionary) -> bool: return m.key == "bonfire")), "안 피우면 「모닥불 밤」 기분 없음")
	t.advance_day()
	t.start_day()
	# 영주가 없는 날: 지난번 선택(끔)을 따름 → 켜 두면 18:00에 알아서 피움
	_check(not life.bonfire_plan, "다음 선택 = 지난번 선택 (끔)")
	life.bonfire_plan = true
	life.ask_bonfire = false
	t.work_until(t.rules.bonfire_minute + 200)
	_check(life.bonfire_lit_day == t.day and life.evening() and t.bonfire_night_day == t.day, "켜 두면 18:00에 알아서 피움 · 그 밤 아이 확률 95%")
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.memories.any(func(m: Dictionary) -> bool: return m.key == "bonfire" and int(m.value) == t.rules.bonfire_mood)), "모인 사람 기분 +%d 「모닥불 밤」" % t.rules.bonfire_mood)
	_check(life.crushes.size() == 2 and life.crushes_tonight == 2, "짝 없는 어른 8명 → ♥? 2쌍 (%d)" % life.crushes.size())
	# ♥? → 같은 집 → 다음 날 아침 아이 (모닥불 밤 확률 100%로 고정해 확인)
	_put_building(t, "house", Vector2i(0, 0))
	for p in t.book.people:
		p.home = 0
	var pair: Array = life.crushes[0]
	var said: String = life.place_together(0)
	_check(said.contains("♥") and int(t.book.by_id(int(pair[0])).home) == int(t.book.by_id(int(pair[1])).home) and life.crushes.size() == 1, "♥? 한 쌍을 같은 집에 → ♥")
	t.rules.birth_chance = 0.0
	t.rules.birth_chance_bonfire = 1.0
	var report: Array[String] = t.advance_day()
	_check(report.any(func(l: String) -> bool: return l.contains("♥? 2쌍")), "영주가 없던 모닥불 밤의 ♥?는 아침 보고에 몰아서")
	t.start_day()
	_check(t.book.children.size() == 1, "모닥불 밤에 같은 집 → 아이")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.life.bonfire_plan and copy.life.bonfire_lit_day == t.life.bonfire_lit_day and copy.life.crushes.size() == 1, "모닥불 선택 · ♥? 저장")
	# ② 바람: 들어주면 기분 +5 · 무시해도 하루 끝에 그냥 사라짐
	var tired: Dictionary = t.book.people[2]
	tired.fatigue = 80
	life.wish = {"person": int(tired.id), "kind": "tired", "day": t.day}
	tired.fatigue = 10
	var lines: Array[String] = []
	life.tick(lines)
	_check(life.wish.is_empty() and tired.memories.any(func(m: Dictionary) -> bool: return m.key == "wish" and int(m.value) == t.rules.wish_mood), "바람을 들어주면 기분 +%d" % t.rules.wish_mood)
	life.wish = {"person": int(tired.id), "kind": "flowers", "day": t.day}
	t.advance_day()
	t.start_day()
	_check(life.wish.is_empty(), "못 들어준 바람은 하루 끝에 사라짐 (불이익 없음)")
	# ⑥ 창가의 눈빛: 하루 3번 · 의심 +3 · 목마른 영주면 ×2
	var lucky: Dictionary = t.book.people[5]
	for i in [4, 5, 6, 7]:
		t.book.people[i].home = 0  # 영주 집 문 앞 = 창가 반경 안
	t.suspicion = 0
	t.lord_hunger_days = 0
	life.gaze(lucky)
	_check(life.charmed(lucky) and t.suspicion == t.rules.gaze_suspicion, "눈빛: 매혹 · 의심 +%d" % t.rules.gaze_suspicion)
	t.lord_hunger_days = 2
	life.gaze(t.book.people[6])
	_check(t.suspicion == t.rules.gaze_suspicion * 3, "목마른 영주면 눈빛 의심 ×2 (%d)" % t.suspicion)
	life.gaze(t.book.people[7])
	_check(life.gaze_left() == 0 and life.gaze_block(t.book.people[4]) != "", "하루 3번까지")
	# ⑧ 일기: 하루 끝마다 한 장 · 새 쪽 표시
	life.unread = false
	var pages_before: int = life.diary.size()
	t.advance_day()
	_check(life.diary.size() == pages_before + 1 and life.unread, "하루 끝에 영주의 일기 한 장 · 안 읽음 표시")


## C-039: 근무 시간 2~20시간 (기본 16 = 22:00), 오늘부터 바로 · 지금보다 짧게는 못 줄임 · 짧게 일하면 오래 자서 피로가 더 풀림 · 저장
func _test_work_hours() -> void:
	var t := _flat()
	_check(t.work_hours == 16 and t.work_end() == 960, "기본 16시간 = 22:00까지")
	_check(not t.set_work_hours(1) and not t.set_work_hours(21) and t.set_work_hours(20) and t.work_end() == 1200, "2~20시간만 (20 = 02:00)")
	t.set_work_hours(16)
	t.work_until(300)  # 11:00
	_check(not t.set_work_hours(5) and t.set_work_hours(6) and t.work_hours == 6, "지금(11:00)보다 짧게는 못 줄임, 12:00까지는 됨")
	t.work_until(2000)
	_check(t.minute == 360, "근무 끝(12:00)이 지나면 시계가 더 안 돎 (모두 잠)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.work_hours == 6, "근무 시간은 저장되고 다음 날로 이어짐")
	# 짧은 하루 = 오래 잠 = 피로가 더 풀림
	var long := _flat()
	var short := _flat()
	short.set_work_hours(2)
	for x: TerritoryLogic in [long, short]:
		for p in x.book.people:
			p.fatigue = 60
		x.advance_day()
	var avg := func(x: TerritoryLogic) -> float:
		return x.book.people.reduce(func(s: float, p: Dictionary) -> float: return s + float(p.fatigue), 0.0) / x.book.people.size()
	_check(avg.call(short) < avg.call(long), "2시간 근무가 16시간보다 피로가 더 풀림 (%.1f < %.1f)" % [avg.call(short), avg.call(long)])
	_check(short.bed_minute == 120 and long.bed_minute == 960, "잔 시각 = 근무 끝 (08:00 · 22:00)")


## C-040: 도로 — 직선 · 빈 땅만 · 다시 끌면 지움 · 한 칸 지움 · 건물을 지으면 밑 도로 없어짐 · 저장 · 무료
func _test_roads() -> void:
	var t := _flat()
	_check(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 3)) == [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)],
		"끌면 가로 · 세로 중 긴 쪽으로 곧게 (누른 칸에서 시작)")
	_check(TerritoryLogic.road_line(Vector2i(2, 5), Vector2i(3, 2)).size() == 4 and TerritoryLogic.road_line(Vector2i(4, 4), Vector2i(4, 4)) == [Vector2i(4, 4)], "세로 줄 · 한 칸")
	t.map.rows[2] = t.map.rows[2].substr(0, 4) + "F" + t.map.rows[2].substr(5)
	var gold: int = t.gold
	var wood: int = t.wood
	var r: Dictionary = t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.added == 4 and t.is_road(Vector2i(3, 2)) and not t.is_road(Vector2i(4, 2)), "빈 땅 4칸만 깔림 (숲 칸은 건너뜀)")
	_check(t.gold == gold and t.wood == wood and t.ground(Vector2i(3, 2)) == ".", "무료 · 땅은 그대로 빈 땅 (모양만)")
	r = t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.removed == 4 and t.roads.is_empty(), "다 깔린 줄을 다시 끌면 지움")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(0, 8), Vector2i(5, 8)))
	_check(t.remove_road(Vector2i(1, 8)) and not t.is_road(Vector2i(1, 8)) and not t.remove_road(Vector2i(1, 8)), "한 칸 지우기")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.is_road(Vector2i(0, 8)) and copy.roads.size() == 5, "저장되고 불러와짐")
	_rich(t)
	_check(t.place("hovel", Vector2i(3, 8)) and not t.is_road(Vector2i(3, 8)) and t.is_road(Vector2i(5, 8)), "도로 위에 지을 수 있고, 지으면 그 밑 도로만 없어짐")


## C-044: 건설 칩 · 장식 겹침 +6 · 영주의 동상 · 약초방 · 목욕탕 · 선술집
func _test_welfare() -> void:
	var ids: Array = TerritoryTabs.CHIPS.map(func(c: Array) -> String: return String(c[0]))
	_check(ids.has("welfare") and ids.has("decor") and ids.has("monument") and (TerritoryTabs.CHIPS[2][2] as Array).has("mine"), "건설 칩: 복지 · 장식 · 기념물 (재료에 광산)")
	_check(TerritoryLogic.building_data("hospital").category == "welfare" and TerritoryLogic.building_data("flowerbed").category == "decor" and TerritoryLogic.building_data("plaza").category == "decor", "병원 → 복지 · 화단 · 광장 → 장식")
	var t := _flat()
	_rich(t)
	_plain(t)
	var home: Dictionary = _put_building(t, "dormitory", Vector2i(1, 1))
	var p: Dictionary = t.book.people.filter(func(x: Dictionary) -> bool: return int(x.home) == int(home.uid))[0]
	var base: int = t.book.mood(p)
	_put_building(t, "streetlamp", Vector2i(4, 1))
	_put_building(t, "statue", Vector2i(4, 2))
	_check(t.book.mood(p) == base + 4, "가로등 +1 · 조각상 +3 (%d → %d)" % [base, t.book.mood(p)])
	_put_building(t, "statue", Vector2i(4, 3))
	_put_building(t, "flowerbed", Vector2i(5, 1))
	var decor: Array = t.book.mood_reasons(p).filter(func(r: Dictionary) -> bool: return String(r.text).contains("조각상이 보임"))
	_check(decor.size() == 1 and int(decor[0].value) == 6 and t.book.mood(p) == base + 6, "장식은 겹치면 더하되 최대 +6 (1 + 3 + 3 + 2 → 6)")
	t.secret.add(30)
	var sus: int = t.suspicion
	var statue: Dictionary = _put_building(t, "lord_statue", Vector2i(14, 14))
	var report: Array[String] = []
	t.secret.on_built(statue, report)
	t.secret.on_built(statue, report)
	_check(t.suspicion == sus - 10 and report.size() == 1 and t.book.mood(p) == base + 14, "영주의 동상: 의심 −10 (한 번만) · 영지 전체 기분 +8")
	t.stage = 2
	_check(t.place_block_reason("lord_statue", Vector2i(14, 1)).contains("1채만"), "동상은 1채만")
	# 약초방: 주인이 있어야
	var herb: Dictionary = _put_building(t, "herb_hut", Vector2i(1, 14))
	_check(not t.herb_staffed() and t.book.seat_best(herb) and t.herb_staffed(), "약초방은 주인(약초사)이 앉아야 배탈 반")
	# 목욕탕: 피로 높은 순 · 피로 −15 · 그날 헌혈 표시
	for x in t.book.people:
		x.fatigue = 50
	_put_building(t, "bathhouse", Vector2i(14, 1))
	var lines: Array[String] = []
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return int(x.fatigue) == 35 and int(x.get("bath_day", -1)) == t.day) and lines.size() == 1, "목욕탕: 근무가 끝나면 피로 −15 · 오늘 헌혈 +10%")
	# 선술집: 주인이 없으면 안 열림 → 주인이 있으면 기분 +4
	var bar: Dictionary = _put_building(t, "tavern", Vector2i(1, 4))
	lines.clear()
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.all(func(m: Dictionary) -> bool: return m.key != "tavern")), "선술집: 주인이 없으면 손님 없음")
	t.book.seat_best(bar)
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.any(func(m: Dictionary) -> bool: return m.key == "tavern" and int(m.value) == 4 and int(m.days) == 2)), "선술집: 주인이 있으면 들른 사람 기분 +4 (다음 날까지)")


func book_names_ok(book: ResidentBook) -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 40:
		if not book.table.names.has(book.table.pick_name("m", rng)) or not book.table.names_f.has(book.table.pick_name("f", rng)):
			return false
	return true


## C-050: 영주 식사 단계별 · 적 피 분류 × 단계 · 영주 각성 · 의심 100 → 교단의 진격 · 결과
func _test_c050() -> void:
	var t := _flat()
	_check(t.lord_meal() == 3, "1단계 영주 식사 피 3")
	t.stage = 2
	_check(t.lord_meal() == 5 and t.castle.meal_cost(0) >= 5, "2단계 5")
	t.stage = 3
	_check(t.lord_meal() == 10, "3단계 10")
	t.stage = 1
	var br: BattleRules = load("res://data/battle/rules.tres")
	var wolf: UnitData = load("res://data/enemies/wolf.tres")
	var bandit: UnitData = load("res://data/enemies/bandit.tres")
	var priest: UnitData = load("res://data/enemies/priest.tres")
	var sigil: UnitData = load("res://data/enemies/sigil_wolf.tres")
	var fang: UnitData = load("res://data/enemies/ash_fang.tres")
	_check(BattleLogic.stage_blood(wolf, 1, br) == 1 and BattleLogic.stage_blood(wolf, 3, br) == 2, "짐승 피 1 · 1 · 2")
	_check(BattleLogic.stage_blood(bandit, 1, br) == 2 and BattleLogic.stage_blood(bandit, 2, br) == 3 and BattleLogic.stage_blood(bandit, 3, br) == 4, "인간 피 2 · 3 · 4")
	_check(BattleLogic.stage_blood(priest, 3, br) == 6, "교회 피 3단계 6")
	_check(BattleLogic.stage_blood(sigil, 1, br) == 3 and BattleLogic.stage_blood(fang, 1, br) == 30 and BattleLogic.stage_blood(fang, 2, br) == 50, "정예 짐승 ×3 · 보스 30 · 50")
	_check(BattleLogic.stage_blood(wolf, 0, br) == wolf.reward_blood, "단계 0 = 데이터 값 (테스트 전투)")
	var knight: UnitData = load("res://data/enemies/hunter_knight.tres")
	_check(knight != null and knight.tier == BattleTypes.Tier.ELITE and load("res://data/enemies/vigilante.tres") != null and load("res://data/enemies/crossbowman.tres") != null, "새 적 3: 자경단 · 석궁병 · 사냥꾼 기사(정예)")
	# 나그네 피는 단계별 (15 / 25 / 40)
	var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 9)
	night.stage = 2
	night.pins = {"path_a": {"kind": "traveler", "site": "path_a", "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("path_a")
	night.act("choice:0")
	_check(int(night.loot.get("blood", 0)) == 25, "2단계 나그네 피 +25")

	# 영주 각성
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.prologue = false
	var lord: UnitData = load("res://data/units/lord.tres")
	var base_hp: int = run.party_member(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), 0).max_hp
	run.territory.blood = 50
	_check(run.awaken_block_reason() != "" and run.awaken() != "" and run.awakening == 0, "피 60이 없으면 각성 못 함")
	run.territory.blood = 60
	run.awaken()
	var hp1: int = run.party_member(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), 0).max_hp
	_check(run.awakening == 1 and run.territory.blood == 0 and hp1 == roundi(base_hp * 1.2), "각성 1: 피 −60 · 최대 HP +20%% (%d → %d)" % [base_hp, hp1])
	run.territory.blood = 250
	var slots: int = run.lord_equip_slots()
	run.awaken()
	run.awaken()
	_check(run.awakening == 3 and run.territory.blood == 0 and run.lord_equip_slots() == slots + 1 and is_equal_approx(run.awakening_thirst_shift(), 0.1), "각성 2 · 3: 피 100 · 150, 스킬 칸 +1, 갈증 구간 +10%p")
	var logic := BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run)
	_check(logic.blood_stage == 1 and is_equal_approx(logic.thirst_shift, 0.1), "전투: 피 단계 · 갈증 이동이 넘어감")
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
	var plain: Array[Dictionary] = HuntersLogic.waves(r, 2, 0, false, {})
	_check(plain[0].enemies.size() == 3 and plain[1].enemies.has("priest") and plain[2].enemies.count("hunter_knight") == 1 and plain[2].enemies.count("crossbowman") == 2, "2단계 첫 판: 자경단 3 / 수도사 2 + 사제 / 기사 1 + 석궁병 2")
	var prepped: Array[Dictionary] = HuntersLogic.waves(r, 3, 1, false, {"barrier": true, "donation": true})
	_check(prepped[0].enemies.size() == 2 and not prepped[1].enemies.has("priest") and prepped[2].enemies.count("hunter_knight") == 3, "결계 −1 · 헌금 사제 없음 · 3단계 두 번째 판 기사 3")
	_check(HuntersLogic.waves(r, 1, 0, true, {})[2].enemies.count("hunter_knight") == r.hunters_knight_max, "강제 판은 기사 최대")
	_check(HuntersLogic.waves(r, 1, 0, false, {"gate": true})[0].enemies.size() == 2 and HuntersLogic.waves(r, 1, 0, false, {"informant": true})[0].enemies.size() == 4, "성문 1웨이브 −1 · 밀고자 +1 (C-057)")
	var f := _flat()
	f.book.add_new(3, "migrant")
	var grumpy: Dictionary = f.book.people[0]
	f.book.add_memory_text(grumpy, "test_sad", "시험", -80, 3)
	_check(not f.secret.informant_at_gate(), "공포의 길이 아니면 밀고자 없음")
	f.book.add_fear_all(100)
	_check(f.secret.fear_path() and f.book.mood(grumpy) <= r.informant_mood and f.secret.informant_at_gate(), "공포의 길 + 기분 30↓ 영지민 → 밀고자가 문을 엶 (공포 %d · 기분 %d)" % [f.fear, f.book.mood(grumpy)])
	_check(HuntersLogic.leave_count(40, 0, r, false) == 4 and HuntersLogic.leave_count(40, 1, r, false) == 3 and HuntersLogic.leave_count(40, 2, r, false) == 2 and HuntersLogic.leave_count(40, 0, r, true) == 2 and HuntersLogic.leave_count(40, 3, r, false) == 0,
		"떠나는 사람: 0웨이브 10%% · 1웨이브 5%% (최소 3) · 2웨이브 2명 · 숨기면 절반 · 이기면 0")

	# 0웨이브 결과: 가까운 비싼 건물 2채 전소 · 영지민 10% · 공포 · 의심 60 · 3일 쉼
	var near_big: Dictionary = _put_building(s, "dormitory", Vector2i(13, 7))
	var near_small: Dictionary = _put_building(s, "garden", Vector2i(13, 12))
	var far: Dictionary = _put_building(s, "garden", Vector2i(1, 1))
	var pop: int = s.book.population()
	var fear_before: int = s.fear
	var res: Dictionary = HuntersLogic.apply_result(s, 0, {})
	_check(String(near_big.get("damaged", "")) == "burned" and int(near_big.days_left) == 1 and not (near_big.need as Dictionary).is_empty(), "영주 집 가까운 건물 전소 → 재료 50%%로 다시 짓는 공사")
	_check(String(near_small.get("damaged", "")) == "burned" and String(far.get("damaged", "")) == "burned", "못 막은 웨이브마다 1채: 0웨이브 = 가까운 순 3채 (울타리 없음, C-057)")
	_check(s.book.population() <= pop - 1 and s.fear >= fear_before and s.suspicion == 60 and int(res.lord_hp_penalty) == r.hunters_zero_lord_hp_pct, "영지민이 떠남 · 공포 · 의심 60 · 다음 밤 영주 HP −30%%")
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
	var house: Dictionary = _put_building(h, "dormitory", Vector2i(13, 7))
	house.level = 2
	var fence: Dictionary = _put_building(h, "fence", Vector2i(12, 12))
	_check(int(h.defense_counts().get("fence", 0)) == 1, "방어선 안 울타리 1")
	var h_lines: Array = HuntersLogic.apply_result(h, 2, {}).lines
	_check(String(fence.get("damaged", "")) == "broken" and int(fence.days_left) == 1 and String(house.get("damaged", "")) == "" and int(house.level) == 2 and h.defense_counts().is_empty()
		and h_lines.any(func(l: String) -> bool: return l.begins_with("정비가 필요한 건물")), "2웨이브: 울타리가 대신 부서짐 (집은 무사) · 「정비가 필요한 건물 1」")
	HuntersLogic.apply_result(h, 2, {})
	_check(String(house.get("damaged", "")) == "half" and int(house.days_left) == 1 and not (house.need as Dictionary).is_empty(), "시설이 없으면 가까운 건물 반파 → 재료 30%% 정비 공사")

	# 런 흐름: 해 질 녘 사냥꾼 → 성을 지킨다 → 3웨이브 → 새벽
	run.territory.day = 9
	run.territory.secret.hunters_tonight = true
	_check(run.hunters_due(), "해 질 녘: 교단의 진격")
	run.territory.blood = 30
	run.start_hunters({"barrier": true, "donation": true})
	_check(run.territory.blood <= 10 and bool(run.hunters.prep.get("barrier", false)) and not run.hunters.prep.has("donation"), "결계 피 20 (식사 포함) · 금화 없으면 헌금 안 됨")
	var enc: EncounterData = run.hunters_encounter()
	_check(enc.enemies.size() == 2, "1웨이브: 자경단 2 (결계)")
	_check(run.hunters_battle_done(BattleLogic.Result.VICTORY) and run.hunters_battle_done(BattleLogic.Result.VICTORY) and not run.hunters_battle_done(BattleLogic.Result.VICTORY), "3웨이브까지")
	var lines: Array[String] = run.finish_hunters()
	_check(run.night_done and run.picks_left == 0 and bool(run.last_night.get("hunters", false)) and not lines.is_empty() and run.territory.suspicion == 40, "끝: 새벽으로 · 귀환 보상 없음 · 의심 40")
	# 강제 판 (28일) · [사냥을 나간다] → 0웨이브 결과
	run.territory.day = 28
	_check(run.hunters_forced() and run.hunters_due(), "28일: 의심과 상관없이 강제 교단의 진격")
	run.skip_hunters()
	_check(not run.hunters_due(), "사냥을 나가면 해 질 녘 창은 안 뜸")
	var away := run.make_night_map()
	var count_before: int = run.territory.secret.hunters_count
	run.end_night_map(away)
	_check(run.territory.secret.hunters_count == count_before + 1 and not run.hunters_forced() and Array(run.last_night.notes).any(func(l: String) -> bool: return l.contains("사냥꾼")), "귀환하면 0웨이브 결과 · 강제 판은 한 번만")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.awakening == 3 and Array(copy.hunters.get("done_days", [])).has(28), "저장: 각성 · 치른 강제 판")
	# 승급 의식 (buildings.md 3장): 어른 영지민 20 · 피 100 · 보스 → 2단계 (식사 5 · 피 상한 200)
	var g := _flat()
	g.blood = 100
	_check(g.stage_up_block_reason().contains("보스") and g.stage_up_block_reason().contains("어른 영지민"), "모자라면 이유: 영지민 · 보스")
	while g.book.people.size() < 20:
		g.book.add_new(1, "rescued")
	g.boss_stage = 1
	_check(g.stage_up_block_reason() == "", "조건을 채우면 가능")
	g.stage_up()
	_check(g.stage == 2 and g.blood == 0 and g.blood_cap() == 200 and g.lord_meal() == 5, "2단계: 피 −100 · 피 상한 200 · 영주 식사 5")
	_check(g.stage_up_block_reason().contains("보스"), "3단계엔 2단계 보스가 또 필요")
