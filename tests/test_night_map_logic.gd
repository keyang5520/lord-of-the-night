extends SceneTree
## 화면 없이 밤 지도 로직만 확인하는 테스트 (C-049 · C-117, field-play.md · field.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_night_map_logic.gd

const MAP: String = "res://data/field/maps/frontier.tres"
const REALMS: Array[String] = ["west", "east", "south", "north"]
## 종족 마을 = 영지의 첫 포탈 거점 (7칸)
const DWARF: String = "n_t7"
const WOLF: String = "w_t7"
const GOBLIN: String = "e_t7"
const ABBEY: String = "s_t7"

var _failures: int = 0


func _init() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	NightMapLogic.abilities_override = true  # 옛 지도 능력 검사는 스위치를 켠 채 그대로 (C-205: 기본은 꺼 둠 → _test_abilities_off)
	_run("지도 능력을 꺼 둠 (C-205, 기본값): 안 보이고 안 걸림 · 켜면 예전 그대로", _test_abilities_off)
	_run("밤 피 1/3 (C-321, 기본값): 전투 · 나그네 · 글 이벤트의 피 · 밤 전체로 반올림 · 내는 피는 영지 피에서", _test_night_blood_third)
	NightMapLogic.blood_override = 1.0  # 아래 옛 피 검사는 다 받는 비율로 그대로
	_run("밤의 땅 (C-117 · C-175): 영지 4곳 · 줄기 · 가지 · 잔가지 · 띠 4 · 거점 16 · 닿는 곳 8", _test_map)
	_run("시계: 행동할 때만 · 첫 밤 22:00", _test_clock)
	_run("한 칸 이동 · 문지기가 막는 길 · 가장 빠른 길", _test_route)
	_run("C-139 서장 1밤: 서쪽만 · 흔적 셋 · 몰린 사냥꾼 (브람)", _test_tutorial_night1)
	_run("강한 몹 · 흔적 (C-119): 늘 지도에 · 잠김/열림 · 흔적 3 → 문지기 · 발자국 · 할 일", _test_strong)
	_run("영지 분노 (C-119): 전투 +3 · 안 간 밤 −15 · 30 순찰대 · 60 포위 · 사신 · 100 반격", _test_realm_rage)
	_run("C-133 메인퀘스트 줄 · 금니의 장부", _test_main_quest)
	_run("C-134 남작군 ⚑: 나타남 · 다가옴 · 밀어내기 · 포위 · 반격 · 멈춤", _test_baron_march)
	_run("C-135 영향력 → 서 · 남 · 북 분노 바닥", _test_influence_floor)
	_run("C-137 6일 밤 남작의 덫 「수상한 상자」", _test_trap_box)
	_run("C-138 큰길 열기 · 방어 권유 (새벽)", _test_road_open)
	_run("핵심부 결전 (C-119): 확인 · 연속 전투 3 · 준비 효과 · 승리 = 1막 끝 · 패배 → 반격 → 게임 오버", _test_finale)
	_run("밤의 전리품 맞추기 (C-129): 금색 보장 · 7승 / 1~3승 · 문지기 두 번 · 6번째 칸", _test_spoils_fit)
	_run("사냥 연쇄 (C-118): 이동 0분 · 최대 3 · 끊김", _test_chain)
	_run("털기 위험 (C-118): 레벨 누적 · 정예 · 보상 배율 · 지면 다 잃음", _test_loot_more)
	_run("C-139 서장 2밤: 기습 · 잿빛 송곳니 (브람이 있어야)", _test_tutorial_night2)
	_run("C-146 서장 옛 저장: 흔적 ①만 없음 → 서 2칸 우두머리 → 브람", _test_tutorial_old_save)
	_run("C-147 자리 간격 0.014 · 길 안 엇갈림", _test_site_spacing)
	_run("C-139 낙인 찍힌 말 (서장 뒤 동쪽 첫 방문)", _test_tutorial_night3)
	_run("C-117 핀 놓기: 자리 종류마다 비율 · 줄 · 글 이벤트 한 번 · 나그네", _test_random_pins)
	_run("자리마다 자주 나오는 종류", _test_favored)
	_run("보스 핀 · 리라 감독", _test_boss_pin)
	_run("C-117 잔가지 끝: 등급 고정 핀 · 좋은 보상은 1막에 한 번 · 숨은 자리 소문", _test_twig_ends)
	_run("C-176 숨은 자리 6: 띠마다 고정 · 단서 · 여는 조건 · 일지", _test_hidden_sites)
	_run("C-174 자동 이동 · 확보한 길 · 보이는 되찾기", _test_auto_route)
	_run("C-117 포탈 거점: 마을 일 → 열림 → 출전 · 쉬기 · 밤 끝", _test_bases)
	_run("C-110 빈 칸 작은 일 · [지나간다]", _test_small_events)
	_run("C-323 이긴 사냥터도 1막 내내 끝 (예외 핀 · 옛 저장)", _test_won_hunts)
	_run("C-306 보상을 받은 칸은 1막 내내 끝 (회색 · 새 핀 · 작은 일 없음 · 지나갈 수는 있음)", _test_spent_sites)
	_run("C-112 ②: 마법 재료를 밤에 얻는 곳", _test_magic_loot)
	_run("C-154: 연구 재료 (영지마다 하나 · 잔가지 · 강한 몹 · 갱도 · 교차 마을 없음)", _test_research_loot)
	_run("C-318: 재료를 얻는 칸 (연구 창에서 연 지도)", _test_material_sites)
	_run("C-112 ③: 마구간 → 마차 두 칸", _test_wagon)
	_run("C-112 ⑤: 종족 마을 (적대 · 점령 · 공물)", _test_village)
	_run("C-112 ⑥: 마을 3곳 (늑대인간 · 고블린 · 망령)", _test_villages_more)
	_run("C-322 ①: 마을 틀 (칸 지도 · 길 · 이름)", _test_village_maps)
	_run("C-322 ②: 늑대인간 부락 (냄새 쫓기 · 맞바꿈 · 달맞이 · 길잡이)", _test_wolf_village)
	_run("C-322 ②: 부탁 「은독에 미친 식구들」", _test_wolf_task)
	_run("C-322 ③: 고블린 (세 컵 · 흥정 · 떨이 · 무거운 짐)", _test_goblin_village)
	_run("C-322 ④: 망령 (이름 · 이야기 · 미사 · 반지)", _test_wraith_village)
	_run("C-322 ⑤: 드워프 (모루 · 주문판 · 맥주 · 새김돌 · 갱도)", _test_dwarf_village)
	_run("C-322 ⑥ ⑦: 작은 마을 여덟", _test_small_villages)
	_run("위험도 · 해골 0도 전투", _test_danger)
	_run("글 이벤트 · 나그네", _test_events)
	_run("영주 지도 능력", _test_abilities)
	_run("새벽 · 햇빛 · 범위 🌅", _test_dawn_reach)
	_run("안개: 처음부터 보이는 아이콘 · 1막 동안 · 그림자 군주", _test_fog)
	_run("C-053: 특별 핀 · 드워프 침투 · 분노 · 포위", _test_frontier_pins)
	_run("런: 지도 만들기 · 귀환 정산 · 의심 · 새벽 한 줄", _test_run)
	_run("중단 저장: to_dict → from_dict · 옛 저장", _test_suspend)
	_run("C-320 곁가지 줄이기: 꼭 있어야 할 자리 · 없어진 자리의 옛 저장", _test_gone_sites)
	_run("C-139 서장: 런 · 첫 밤 · 저장", _test_tutorial_slide)
	_run("글 이벤트 데이터 (CSV → tres)", _test_event_data)
	_run("C-097: 영지마다 다른 규칙 (짙은 숲 · 눈에 띔 · 아래로 · 경보)", _test_faces)
	_run("C-098: 늑대 뒷줄 노림 · 늑대 우두머리", _test_back_bite)
	_run("C-099: 드워프 호감 (선물 · 강철 사기 · 약탈 −30 · 분노 60↑ 멈춤 · 의뢰 · 60/100 보상)", _test_dwarf_favor)
	_run("C-141: 메인 하위 단계 · 서브 퀘스트 · 일지 · 퀘스트 보상", _test_quests)
	_run("C-163 익숙해진 땅: 띠 · 열쇠 · [자동] 잠금", _test_familiar_land)
	_run("C-163 즉결: 조건 · [싸운다] / [즉결] · 같은 시드 자동 전투와 같음", _test_instant)
	_run("C-160 저울 밤 전투 기본 효과: 실시간 · 영주 차례 멈춤 · 즉결 모두 같은 전투 시작", _test_scale_battle_paths)
	_run("C-161: 의심 10구간 → 밤 지도 (끄나풀 · 현상금 사냥꾼 · 수도원 +1레벨 · 종 · 늑대 거래)", _test_suspicion_bands)
	_run("C-169: 재료 길잡이 (방향 글자 · 핀 창 마법 재료)", _test_material_hints)
	_run("C-172: 출처 없는 재료 4개 (잔불의 핵 · 화약 · 금니 조각 · 강화석)", _test_missing_drops)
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


func _night(day: int, party: Array[String] = ["lord"], start: int = -1) -> NightMapLogic:
	var night := NightMapLogic.new(load(MAP), load("res://data/field/rules.tres"), day, start)
	night.rules = night.rules.duplicate() as FieldRules  # 테스트마다 규칙을 바꿔도 다른 테스트에 안 번짐
	night.rules.small_chance = ""  # 빈 칸 작은 일은 _test_small_events에서만 (C-110)
	night.rng.seed = 42
	night.party_ids = party
	night.party_level = 1.0
	night.blood_pool = 100
	return night


func _pin(kind: String, at: String, battles: Array = [], level: int = 1, event: String = "") -> Dictionary:
	return {"kind": kind, "site": at, "battles": battles, "level": level, "enemy_first": [], "index": 0, "event": event, "done": false}


## 그 자리에 서 있게 함 (걸어가지 않고)
func _stand(night: NightMapLogic, at: String) -> void:
	night.site = at
	night.flags["seen:" + at] = true


## 튜토리얼 밤의 고정 핀만 남김 (C-110: 나머지 칸은 채워짐 → 길을 정해 걷는 테스트용)
func _fixed_only(night: NightMapLogic) -> void:
	var step: int = night.tutorial_step if night.tutorial_step > 0 else night.day
	var fixed: Array = (night.map.tutorial.get(step, []) as Array).map(func(e: Dictionary) -> String: return String(e.site))
	for at: String in night.pins.keys():
		if not fixed.has(at):
			night.pins.erase(at)


## 보통 자리 (역할 없음 · 잔가지 끝 아님)에 핀이 다 있나. 드워프 장소처럼 채울 종류가 없는 칸은 비어도 됨
func _all_filled(night: NightMapLogic) -> bool:
	for s in night.map.sites:
		var at: String = String(s.id)
		if String(s.get("role", "")) != "" or bool(s.get("twig_end", false)) or night.pins.has(at):
			continue
		for cat: String in ["battle", "gather"]:
			for kind: String in NightMapLogic.FILL_KINDS[cat]:
				if night.map.pin_kinds(at).has(kind):
					return false
	return true


func _degree(map: NightMapData, at: String) -> int:
	return map.roads.filter(func(r: Dictionary) -> bool: return r.a == at or r.b == at).size()


func _test_map() -> void:
	var map: NightMapData = load(MAP)
	var counts: Dictionary = {}
	for s in map.sites:
		var key: String = "%s/%s" % [s.realm, s.kind]
		counts[key] = int(counts.get(key, 0)) + 1
	_check(map.sites.size() == 340 and map.roads.size() == 351, "자리 340 · 길 351 (C-320) (%d · %d)" % [map.sites.size(), map.roads.size()])
	for realm in REALMS:
		_check(int(counts.get(realm + "/trunk", 0)) == 23 and int(counts.get(realm + "/branch", 0)) >= 22 and int(counts.get(realm + "/twig", 0)) >= 28, "%s: 줄기 23 · 가지 %d · 잔가지 %d" % [NightMapData.REALMS[realm].name, int(counts.get(realm + "/branch", 0)), int(counts.get(realm + "/twig", 0))])
	_check(int(counts.get("/cross", 0)) == 4 and int(counts.get("/castle", 0)) == 1 and map.sites.filter(func(s: Dictionary) -> bool: return s.kind == "hidden").size() == 6, "대각선 포탈 4 · 성 1 · 숨은 칸 6")
	# 띠 (C-175): 줄기 칸 1~7 · 8~14 · 15~17 · 18~23, 띠 원은 안쪽부터 커짐 · 줄기 n칸은 성에서 n × 한 눈금
	var band_ok: bool = true
	for s in map.sites:
		if s.kind == "trunk":
			var k: int = int(s.trunk_k)
			band_ok = band_ok and int(s.band) == (1 if k <= 7 else (2 if k <= 14 else (3 if k <= 17 else 4)))
	var rings: PackedFloat32Array = map.band_rings()
	_check(band_ok and rings.size() == 4 and rings[0] < rings[1] and rings[1] < rings[2] and rings[2] < rings[3] and rings[3] < 0.5, "띠 4개: 줄기 1~7 · 8~14 · 15~17 · 18~23, 원 반지름 %s" % str(rings))
	var gap: float = Vector2(map.site("w_t7").pos).distance_to(Vector2(0.5, 0.5)) - rings[0]
	_check(gap < 0 and Vector2(map.site("w_t8").pos).distance_to(Vector2(0.5, 0.5)) > rings[0], "1띠 원 = 7칸과 8칸 사이")
	_check(map.land_realm(map.site("w_t12").pos) == "west" and map.land_realm(map.site("n_t20").pos) == "north", "영지 땅 = 가장 가까운 줄기 쪽")
	var castle: Dictionary = map.site_by_role("castle")
	_check(castle.id == "castle" and castle.pos == Vector2(0.5, 0.5), "성은 가운데")
	_check(map.site("w_t5").pos.x < 0.5 and map.site("e_t5").pos.x > 0.5 and map.site("s_t5").pos.y > 0.5 and map.site("n_t5").pos.y < 0.5, "서 · 동 · 남 · 북 방향 (화면: 왼 · 오른 · 아래 · 위)")
	# 모든 자리가 성에서 이어짐
	var seen: Dictionary = {"castle": true}
	var queue: Array[String] = ["castle"]
	while not queue.is_empty():
		var cur: String = queue.pop_back()
		for r in map.roads:
			var other: String = r.b if r.a == cur else (r.a if r.b == cur else "")
			if other != "" and not seen.has(other):
				seen[other] = true
				queue.append(other)
	_check(seen.size() == map.sites.size(), "모든 자리가 성에서 길로 이어짐 (%d/%d)" % [seen.size(), map.sites.size()])
	for r in map.roads:
		if map.site(r.a).is_empty() or map.site(r.b).is_empty() or int(r.minutes) != 30 or not String(r.kind) in ["trunk", "branch", "twig", "cross_path", "cross_link", "cross_portal", "hidden"]:
			_check(false, "길 %s—%s: 양 끝 자리 · 30분 · 종류" % [r.a, r.b])
	# 잔가지는 막다른 길
	var ends: Array = map.sites.filter(func(s: Dictionary) -> bool: return bool(s.twig_end))
	_check(ends.size() >= 4 * 14 and ends.all(func(s: Dictionary) -> bool: return s.kind == "twig"), "잔가지 끝 %d곳" % ends.size())
	_check(map.sites.filter(func(s: Dictionary) -> bool: return s.kind == "twig").all(func(s: Dictionary) -> bool: return int(s.twig_depth) >= 1 and int(s.twig_depth) <= 3), "잔가지 길이 1~3칸")
	_check(int(map.site("s_c3a_3").depth) == 3 and int(map.site("s_c3b_2").depth) == 2 and int(map.site("s_c3c_3").depth) == 3, "남 3띠 지하 묘소 잔가지 +3 (3층 · 2층 · 3층)")
	# 포탈 거점 16 · 거점 사이 줄기 7칸 이하
	_check(map.sites_by_role("base").size() == 16, "포탈 거점 16곳")
	for realm in REALMS:
		var ks: Array = map.sites_by_role("base", realm).map(func(id: String) -> int: return int(map.site(id).trunk_k))
		ks.sort()
		_check(ks == [7, 14, 20], "%s 거점: 줄기 7 · 14 · 20칸 (성 → 7 → 14 → 20 → 23, 사이 7칸 이하)" % realm)
		_check(String(map.sites_by_role("elite", realm)[0]).ends_with("_t5") and int(map.site(map.sites_by_role("gate", realm)[0]).trunk_k) == 17 and int(map.site(map.sites_by_role("core", realm)[0]).trunk_k) == 23, "%s: 경계 강적 5칸 · 문지기 17칸 · 핵심부 23칸" % realm)
		_check(map.sites_by_role("clue1", realm).size() == 1 and map.sites_by_role("clue2", realm).size() == 1 and map.sites_by_role("clue3", realm).size() == 1 and map.sites_by_role("star4", realm).size() == 1, "%s: 흔적 자리 3 · ★4 자리 1" % realm)
	# 영지끼리 닿는 곳 8 (C-320): 닿는 길 4 + 포탈 길 4 (가운데 · 끝에 포탈 거점) + 성 옆 오솔길 4. 4띠끼리는 안 이음
	var kinds: Dictionary = {}
	for r in map.roads:
		kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
	_check(int(kinds.get("cross_link", 0)) == 4 and int(kinds.get("cross_path", 0)) == 4 and int(kinds.get("cross_portal", 0)) == 5 and int(kinds.get("hidden", 0)) == 6, "닿는 길 4 · 오솔길 4 · 포탈 길 4곳 (가운데 거점이면 둘로) · 숨은 길 6 (%s)" % str(kinds))
	_check(map.sites.filter(func(s: Dictionary) -> bool: return s.kind == "cross").all(func(s: Dictionary) -> bool: return s.role == "base" and int(s.band) == 2 and int(s.enemy_level) == 7), "대각선 포탈 4 = 2띠 포탈 거점 (적 Lv7)")
	_check(map.roads.filter(func(r: Dictionary) -> bool: return String(r.kind).begins_with("cross")).all(func(r: Dictionary) -> bool: return int(map.site(r.a).get("band", 0)) <= 3 and int(map.site(r.b).get("band", 0)) <= 3), "닿는 길은 4띠에 안 닿음 (문지기를 돌아갈 수 없음)")
	var moved: Dictionary = NightMapLogic.migrate_site_flags({"base_open:x_ne": true, "seen:x_sw": true, "seen:w_t1": true, "base_closed:x_es": 4})
	_check(moved.has("base_open:p_ne") and moved.has("seen:p_sw") and moved.has("seen:w_t1") and int(moved.get("base_closed:p_es", 0)) == 4 and NightMapLogic.renamed_site("x_wn") == "p_wn", "옛 저장: 교차 포탈 자리 깃발 x_* → p_*")
	# 적 레벨 · 꼬리표 · 이름
	_check(int(map.site("w_t1").enemy_level) == 1 and int(map.site("w_t5").enemy_level) == 4 and int(map.site("n_t17").enemy_level) == 10 and int(map.site("e_t23").enemy_level) == 12, "적 레벨 = 줄기 칸 표 (1칸 Lv1 · 5칸 Lv4 · 17칸 Lv10 · 23칸 Lv12)")
	_check(int(map.site("w_tw8_1").enemy_level) == int(map.site("w_t8").enemy_level) + 1 and int(map.site("n_b0_1").enemy_level) == int(map.site("n_t3").enemy_level), "가지 = 붙은 줄기 칸 레벨 · 잔가지 +1")
	_check(bool(map.site("e_t3").get("road", false)) and not map.site("e_b0_1").has("road") and int(map.site("s_tw8_3").depth) == 3 and bool(map.site("n_t9").get("dwarf", false)) and not map.site("n_t3").has("dwarf") and bool(map.site("n_tw8_1").get("ore", false)), "꼬리표: 동 줄기 = 큰길 · 남 잔가지 = 지하 층 · 북 8칸부터 드워프 칸 · 북 잔가지 = 갱도")
	_check(String(map.site("n_t7").name) == "드워프 교역 마을" and String(map.site("n_t23").name) == "강철수염 브론" and String(map.site("n_tw8_1").name).contains("갱도"), "이름: 거점 · 강한 몹은 표의 이름, 나머지는 「구역 · 종류」 (%s)" % map.site("n_tw8_1").name)
	_check(map.zones.size() == 20 and not map.zone("north_keep").is_empty() and String(map.site("w_t9").zone) == "west_outer", "구역 = 영지 4 × (들머리 · 경계 · 바깥 · 깊은 곳 · 내성)")
	for z in map.zones:
		for group: String in String(z.encounters).split(";", false):
			for e: String in group.split("|", false):
				if not ResourceLoader.exists("res://data/enemies/%s.tres" % e):
					_check(false, "%s: 적 %s 데이터 없음" % [z.id, e])
	_check(map.pin_kinds("w_t5").is_empty() and map.pin_kinds("w_tw8_3").is_empty() and not map.pin_kinds("w_t1").is_empty(), "역할 자리 · 잔가지 끝엔 무작위 핀이 없음")
	_check(map.tutorial.has(1) and not map.tutorial.has(2), "서장 튜토리얼 밤 1만 고정 핀 (C-143)")
	for n: int in map.tutorial:
		for e: Dictionary in map.tutorial[n]:
			_check(not map.site(String(e.site)).is_empty(), "튜토리얼 밤 %d: 자리 %s" % [n, e.site])


func _test_clock() -> void:
	var night: NightMapLogic = _night(6)
	_check(night.clock_text() == "18:00" and night.night_length == 720, "보통 밤 18:00 ~ 06:00 (12시간)")
	var first: NightMapLogic = _night(1, ["lord"], 22 * 60)
	_check(first.clock_text() == "22:00" and first.night_length == 480, "출발 시각을 따로 주면 (22:00) 8시간")
	night.place_pins()
	_check(night.minutes == 0, "핀을 놓고 보는 동안 시계는 멈춤")
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("w_t1")
	_check(night.minutes == 30 and night.clock_text() == "18:30", "성 → 서 1칸 30분")


## 한 칸씩 (길 이웃만) · 문지기 (17칸)가 안쪽 길을 막음
func _test_route() -> void:
	var night: NightMapLogic = _night(6)
	night.flags["seen:w_t1"] = true
	_check(night.site_visible("w_t2") and not night.can_move("w_t2") and night.move_block_reason("w_t2").begins_with("먼 자리"), "이웃이 아닌 자리는 보여도 한 번에 못 감 → 자동 이동 미리보기 (%s)" % night.move_block_reason("w_t2"))
	var way: Dictionary = night.first_way("e_t2")
	_check(night.site_visible("e_t2") and int(night.auto_route("e_t2").minutes) < 0 and String(way.get("next", "")) == "e_t1" and int(way.get("steps", 0)) == 2 and int(way.get("minutes", 0)) == 60, "가 본 길이 없는 먼 자리 = 처음 가는 길: 먼저 누를 옆 칸 · 칸 수 · 시간 (%s)" % str(way))
	_check("\n".join(night.hover_lines("e_t2")).contains("처음 가는 길 — 빛나는 옆 칸부터 한 칸씩 (2칸 · ") and night.pin_tooltip("e_t2").contains("처음 가는 길") and not night.pin_tooltip("e_t2").contains("미리보기"), "처음 가는 길은 마우스 글 · 살펴보기 글이 같은 말 (%s)" % "\n".join(night.hover_lines("e_t2")))
	_check(night.first_way("w_t2").is_empty() and night.first_way("e_t1").is_empty() and night.first_way("n_t14").is_empty(), "가 본 길이 있는 먼 자리 · 옆 칸 · 안개 너머는 처음 가는 길이 아님")
	_check(night.movable_neighbors().size() == 4 and night.can_move("n_t1") and night.can_move("e_t1") and night.can_move("s_t1"), "성 이웃 4곳 (네 방향 줄기 1칸)")
	_check(not night.can_move("castle"), "성에 있으면 성으로는 이동 없음")
	_check(night.route("castle", "w_t5").minutes == 150 and night.route("castle", "n_t7").minutes == 210, "가장 빠른 길: 성 → 서 5칸 2시간 30분 · 북 거점 ① 3시간 30분 (모두 30분씩)")
	_check(night.route("w_t2", "n_t2").minutes == 30 and night.route("w_t3", "n_t3").minutes == 90, "영지 사이 오솔길: 줄기 2칸끼리 한 칸")
	_check(not night.site_visible("n_t14") and night.move_block_reason("n_t14").contains("안개"), "먼 자리는 안개 (아이콘은 보여도 길은 모름)")
	_check(night.route("castle", "w_t18").minutes == -1 and not night.gate_cleared("west") and not night.road_open({"a": "w_t18", "b": "n_t18", "kind": "cross_link"}) and night.road_open({"a": "n_b1_2_br01", "b": "e_b0_2", "kind": "cross_link"}), "문지기를 쓰러뜨리기 전엔 17칸 너머로 가는 길이 없음 (다른 영지에서 4띠로 가는 길도 막힘)")
	_stand(night, "w_t17")
	night.night_length = 99999
	_check(not night.can_move("w_t18") and night.move_block_reason("w_t18").contains("문지기") and night.can_move("w_t16"), "문지기 자리에서 안쪽 (18칸)으로 못 감 · 되돌아가기는 됨 (%s)" % night.move_block_reason("w_t18"))
	night._clear_gate("west")
	_check(night.can_move("w_t18") and night.route("castle", "w_t23").minutes == 23 * 30 and night.route("castle", "e_t18").minutes == -1, "문지기를 쓰러뜨리면 그 영지 안쪽만 열림 (성 → 핵심부 11시간 30분)")
	var boss: NightMapLogic = _night(21)
	for i in range(1, 4):  # 흔적 3 → 문지기 열림 (C-119)
		boss.flags["clue:north:%d" % i] = true
	boss.place_pins()
	boss.night_length = 99999
	_stand(boss, "n_t16")
	boss.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	boss.move_to("n_t17")
	boss.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(boss.gate_cleared("north") and boss.can_move("n_t18") and boss.flags.has("slain:n_t17"), "문지기를 이기면 안쪽 길이 열림 (다시 안 나옴)")


## C-139 · C-146 서장 1밤: 서 줄기 한 줄 (성 · 서 1~5칸만, 앞 칸을 끝내야 다음 칸). 서 1칸 늑대 2 → 2칸 우두머리 (흔적 ①) → 3칸 큰 발자국 (흔적 ②, 전투 없음) → 4칸 몰린 사냥꾼 (도착하면 바로 전투 + 전투 앞 연출 C-167, 브람이 함께 · 흔적 ③)
func _test_tutorial_night1() -> void:
	var night: NightMapLogic = _night(1, ["lord"], 22 * 60)
	night.west_only = true
	night.night_length = 99999
	night.place_pins()
	var line: Array[String] = ["w_t1", "w_t2", "w_t3", "w_t4", "w_t5"]
	_check(night.pins.keys().all(func(at: String) -> bool: return at == "castle" or line.has(at)), "서장: 핀은 성 · 서 줄기 1~5칸에만 (무작위 핀 없음) %s" % [night.pins.keys()])
	_fixed_only(night)
	_check(night.pins.size() == 4 and night.pins.w_t1.battles == ["wolf|wolf"] and night.pins.w_t2.battles == ["wolf_alpha"] and not night.pins.w_t2.has("trinket") and night.pins.w_t3.kind == "clue" and String(night.pins.w_t4.get("guest", "")) == "h_bram",
		"고정 핀 4개: 서 1칸 늑대 2 · 2칸 줄기 우두머리 (장신구 없음) · 3칸 큰 발자국 · 4칸 몰린 사냥꾼")
	_stand(night, "castle")
	_check(night.move_block_reason("e_t1") == NightMapLogic.WEST_ONLY_LINE and night.move_block_reason("w_t1") == "", "동 · 남 · 북 들머리는 안개 장벽 (세바스 한 줄)")
	_check(night.move_block_reason("w_t2") == NightMapLogic.PROLOGUE_LOCK_LINE, "서 1칸을 끝내기 전엔 서 2칸이 잠김 (「앞의 일부터」)")
	_check(not night.site_visible("w_b0_2") and not night.site_visible("w_t6") and night.move_block_reason("w_t6") == NightMapLogic.PROLOGUE_SIDE_LINE, "서장: 6칸 너머 · 가지는 안 보이고 못 감")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("w_t1")
	_check(requests.size() == 1 and int(requests[0].lesson) == 1 and requests[0].initiative == EncounterData.Initiative.PLAYER_FIRST, "서 1칸: 바로 전투 (늑대 2 · 전투 1)")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.flags.has("opening:p_wolves"), "이기면 서장 「숲의 굶주림」 깃발")
	_check(float(requests[0].get("back_bite", 1.0)) == 0.0 and bool(requests[0].get("no_enrage", false)) and float(requests[0].get("enemy_hp_mult", 1.0)) < 1.0 and float(requests[0].get("enemy_atk_mult", 1.0)) < 1.0,
		"서장 전투: 뒷줄 물기 없음 · 장기전 공격력 누적 없음 · 적 배율 (%s / %s)" % [requests[0].get("enemy_hp_mult"), requests[0].get("enemy_atk_mult")])
	_check(night.move_block_reason("w_t2") == "" and night.move_block_reason("w_t3") == NightMapLogic.PROLOGUE_LOCK_LINE, "서 1칸을 이기면 서 2칸 열림 · 서 3칸은 우두머리 전엔 잠김")
	_check(night.site_visible("w_t2") and not night.site_visible("w_tw2_1") and not night.site_visible("w_b1_1"), "서 1칸에서도 옆길 (잔가지 · 가지)은 안 보임")
	night.move_to("w_t2")
	_check(requests.size() == 2 and requests[1].enemies == ["wolf_alpha"] and requests[1].initiative == EncounterData.Initiative.ENEMY_FIRST and int(requests[1].lesson) == 2, "서 2칸 줄기에서 우두머리 (정예라 적 선제 · 전투 2)")
	_check(night.move_block_reason("w_tw2_1") == NightMapLogic.PROLOGUE_SIDE_LINE, "서 2칸 옆 잔가지로는 못 감")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.tutorial_clue_count() == 1 and not night.specials.any(func(sp: Dictionary) -> bool: return String(sp.get("id", "")) == "wolf_tooth"), "흔적 ① 잿빛 털 · 우두머리 장신구 없음")
	var back: int = night.minutes
	night.move_to("w_t1")
	_check(night.site == "w_t1" and requests.size() == 2 and night.minutes - back == 15, "끝낸 칸 (서 1칸)으로 돌아가면 전투 없이 15분")
	night.move_to("w_t2")
	night.move_to("w_t3")
	_check(requests.size() == 2 and night.pin_options()[0].id == "search", "서 3칸 큰 발자국: 전투 없이 [살핀다]")
	night.act("search")
	_check(night.tutorial_clue_count() == 2, "흔적 ② 큰 발자국")
	var t3: int = night.minutes
	night.move_to("w_t4")
	_check(requests.size() == 3 and night.minutes - t3 == 30 and not night.pins.w_t4.has("fight_label") and not night.pins.w_t4.has("story"), "서 4칸: 도착하면 바로 전투 (핀 창 · 버튼 없음, 이동 30분, C-167)")
	_check(night.move_block_reason("w_t5") != "", "송곳니 굴은 아직 (흔적 2/3)")
	_check(String(requests[2].guest) == "h_bram" and bool(requests[2].retreat) and int(requests[2].lesson) == 3, "전투 3: 브람이 함께 (손님 아군) · 져도 물러남")
	_check(String(requests[2].get("intro", "")) == "bram_rescue" and night.flags.has("seen:bram_rescue"), "전투 요청에 전투 앞 연출 bram_rescue · 런에 한 번 깃발")
	var again: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	var again_req: Array[Dictionary] = []
	again.battle_requested.connect(func(r: Dictionary) -> void: again_req.append(r))
	again._battle = {}
	again.act("fight")
	_check(again_req.size() == 1 and String(again_req[0].get("intro", "")) == "", "같은 런에서 다시 그 핀: 연출 없이 바로 전투")
	var save: Dictionary = night.to_dict()
	var said3: Array[String] = []
	night.message.connect(func(m: String) -> void: said3.append(m))
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	var oath_at: int = said3.reduce(func(acc: int, m: String) -> int: return m.find("밤의 서약") if acc < 0 else acc, -1)
	_check(said3.filter(func(m: String) -> bool: return m.contains("밤의 서약")).size() == 1 and oath_at >= 0 and oath_at < String(said3.filter(func(m: String) -> bool: return m.contains("밤의 서약"))[0]).find("따라가겠소"),
		"C-166: 전투 3 뒤 브람 서약 장면 한 번 → 흔적 ③ 대사로 이어짐")
	_check(night.tutorial_clue_count() == 3 and night.strong_state("w_t5") == "open" and night.rage_now("west") == 0, "흔적 ③ 브람의 증언 → 굴이 열림 (서장엔 분노 없음)")
	var lost: NightMapLogic = NightMapLogic.from_dict(save, night.rules)
	lost.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(lost.returned and lost.site == "castle" and lost.tutorial_clue_count() == 2 and lost.west_only, "지면 성으로 물러나 그 밤 끝 (저장에 서장 표시)")
	# C-143: 구출 뒤 브람 동행 (런이 넣음) → 숨 고르기 한 번 → 서 5칸 송곳니 (전투 4)
	_check(not night.pin_options().any(func(o: Dictionary) -> bool: return String(o.id) == "breath"), "브람이 파티에 들기 전엔 숨 고르기 없음")
	night.bram_id = "h1"
	night.party_ids.append("h1")
	var breath: Array = night.pin_options().filter(func(o: Dictionary) -> bool: return String(o.id) == "breath")
	_check(breath.size() == 1, "구출에 이긴 자리: [숨 고르기] (%s)" % (breath[0].label if not breath.is_empty() else "없음"))
	var before: int = night.minutes
	night.act("breath")
	_check(night.minutes == before + NightMapLogic.BREATH_MINUTES and night.party_floor_pct == NightMapLogic.BREATH_PCT and night.flags.has("opening:p_rest"), "숨 고르기: +10분 · 파티 HP 50%까지 · 서장 깃발")
	_check(not night.breath_ready() and NightMapLogic.from_dict(night.to_dict(), night.rules).breath_used, "숨 고르기는 한 번 (중단 저장에도)")
	night._place_strong(night.load_events())  # _fixed_only가 지운 강한 몹 핀을 되돌림
	night.move_to("w_t5")
	_check(requests.size() == 4 and int(requests[3].lesson) == 4 and bool(requests[3].retreat), "1밤 그대로 서 5칸 송곳니 (전투 4 · 져도 물러남)")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.flags.has("slain:w_t5") and night.specials.any(func(sp: Dictionary) -> bool: return String(sp.get("id", "")) == "ashen_fang_tooth") and night.specials.any(func(sp: Dictionary) -> bool: return String(sp.get("id", "")) == "bat_nest"), "송곳니: 잿빛 송곳니의 이빨 · 박쥐 둥지 설계도")


## C-143 송곳니에게 진 다음 밤: 1밤 흔적이 모자라면 그 핀부터 다시, 다 모았으면 서 4칸 숨 고르기 자리 (한 번 더) · 서 5칸 송곳니. 고정 2밤 핀은 없음
func _test_tutorial_night2() -> void:
	var redo: NightMapLogic = _night(2, ["lord"])
	redo.west_only = true
	redo.flags["clue:west_tutorial:1"] = true
	redo.place_pins()
	_check(redo.pins.has("w_t3") and String(redo.pins.w_t4.get("guest", "")) == "h_bram" and String(redo.pins.get("w_t1", {}).get("ostep", "")) == "", "1밤 흔적이 모자라면: 큰 발자국 · 몰린 사냥꾼부터 다시")
	var night: NightMapLogic = _night(2, ["lord"])
	night.west_only = true
	night.bram_id = "h1"
	night.night_length = 99999
	for i in range(1, 4):
		night.flags["clue:west_tutorial:%d" % i] = true
	night.place_pins()
	_check(String(night.pins.w_t4.kind) == "breath" and not night.pins.w_t4.has("ostep") and night.pins.w_t5.kind == "boss" and night.pins.w_t5.lessons == [4], "서 4칸 숨 고르기 자리 · 5칸 송곳니 (전투 4), 기습 핀 없음")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	_stand(night, "w_t3")
	night.move_to("w_t4")
	_check(night.move_block_reason("w_t5").contains("브람 없이는") and night.pin_options().size() == 1, "브람이 파티에 없으면 굴에 못 들어감 · 숨 고르기도 없음")
	night.party_ids.append("h1")
	_check(night.move_block_reason("w_t5") == "", "브람이 있으면 들어감")
	_check(requests.is_empty() and night.pin_options()[0].id == "breath", "숨 고르기 자리: 전투 없이 [숨 고르기] · [지나간다]")
	night.act("breath")
	_check(night.breath_used and bool(night.pins.w_t4.get("done", false)), "숨 고르기 (다음 밤에 한 번 더)")
	var wild: NightMapLogic = _night(3, ["lord"])
	wild.flags["slain:w_t5"] = true
	wild.place_pins()
	_check(not wild.pins.values().any(func(p: Dictionary) -> bool: return String(p.kind) == "breath"), "송곳니를 잡은 뒤 (서쪽만 아님)엔 숨 고르기 자리 없음")


## C-147 · C-175: 어느 두 자리든 0.010 이상 · 길끼리 (영지끼리 닿는 길 빼고) 안 엇갈림. 검사기가 나쁜 지도를 잡는지도
func _test_site_spacing() -> void:
	var map: NightMapData = load(MAP)
	var problems: Array[String] = map.layout_problems()
	_check(problems.is_empty(), "밤 지도: 간격 · 엇갈림 문제 0개 %s" % [problems.slice(0, 5)])
	# C-309: 화면엔 성 둘레를 바깥으로 벌려 (NightMapArt.spread) 그리므로, 벌린 뒤의 간격도 봄 (벌리기 전 좌표만 보면 성 둘레 겹침을 못 잡음)
	var castle: Vector2 = map.site("castle").pos
	var spots: Array[Vector2] = []
	var ids: Array[String] = []
	for s in map.sites:
		if String(s.get("role", "")) != "castle":
			spots.append(NightMapArt.spread(s.pos, castle) * NightMapArt.ART_SIZE)
			ids.append(String(s.id))
	var tight: float = INF
	var pair: String = ""
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			var d: float = spots[i].distance_to(spots[j])
			if d < tight:
				tight = d
				pair = "%s · %s" % [ids[i], ids[j]]
	_check(tight >= 20.0, "벌린 뒤 가장 좁은 자리 간격 20px 이상 (배율 1 기준 %.1fpx, %s)" % [tight, pair])
	var bad := NightMapData.new()
	bad.sites = [{"id": "a", "pos": Vector2(0.1, 0.1)}, {"id": "b", "pos": Vector2(0.105, 0.1)}, {"id": "c", "pos": Vector2(0.3, 0.1)},
		{"id": "d", "pos": Vector2(0.2, 0.0)}, {"id": "e", "pos": Vector2(0.2, 0.2)}]
	bad.roads = [{"a": "a", "b": "c", "kind": "trunk"}, {"a": "d", "b": "e", "kind": "twig"}]
	var found: Array[String] = bad.layout_problems()
	_check(found.size() == 2 and found.any(func(l: String) -> bool: return l.contains("a · b")) and found.any(func(l: String) -> bool: return l.begins_with("엇갈린 길")), "검사기: 좁은 두 자리 · 엇갈린 길을 잡음 %s" % [found])
	bad.roads[1].kind = "cross_link"
	_check(bad.layout_problems().size() == 1, "영지끼리 닿는 길 (cross_*)의 엇갈림은 셈하지 않음")
	var line: Array[String] = ["castle", "w_t1", "w_t2", "w_t3", "w_t4", "w_t5"]
	_check(line.all(func(id: String) -> bool: return map.site(id).get("kind", "") in ["castle", "trunk"]), "서장 자리 (성 · 서 1~5칸)는 줄기라 안 움직임")


## C-146 옛 저장 (흔적 ② ③은 있고 ①만 없음, 우두머리를 잔가지 끝에서 지나친 저장): 서 2칸 줄기에 우두머리가 다시 · 서 3칸은 잠김 → 이기면 서장 10 · 11 · 12 한꺼번에 · 브람 합류
func _test_tutorial_old_save() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var op: OpeningQuest = run.opening
	for id: String in ["p_road", "p_carpenter", "p_hut", "p_lumber", "p_interview", "p_worker", "p_canteen", "p_depart", "p_wolves"]:
		op.done.append(id)
	for key: String in ["opening:p_wolves", "clue:west_tutorial:2", "clue:west_tutorial:3"]:
		run.field_flags[key] = true
	var night: NightMapLogic = run.make_night_map()
	_check(night.west_only and (night.pins.get("w_t2", {}) as Dictionary).get("battles", []) == ["wolf_alpha"] and not night.pins.has("w_t1") and not night.pins.has("w_t3") and not night.pins.has("w_tw2_1"),
		"옛 저장: 서 2칸 줄기에 우두머리 (서 1 · 3칸은 끝낸 칸) %s" % [night.pins.keys()])
	_check(night.move_block_reason("w_t1") == "" and not night.prologue_locked("w_t2") and night.prologue_locked("w_t3"), "서 1 · 2칸은 열림 · 서 3칸은 우두머리 전엔 잠김")
	night.flags["clue:west_tutorial:1"] = true  # 우두머리를 이김
	op.tick({"night": night})
	var bram: String = op.bram_id()
	_check(op.is_done("p_alpha") and op.is_done("p_tracks") and op.is_done("p_rescue") and bram != "" and run.hunter_party_ids().has(bram), "이기면 서장 10 · 11 · 12 완료 · 브람 합류")
	_check(not night.prologue_locked("w_t3") and not night.prologue_locked("w_t4"), "우두머리 뒤: 서 3 · 4칸 열림")


## C-139 7장: 서장 뒤 동쪽 들머리 1칸을 처음 밟으면 글 장면 「낙인 찍힌 말」 (전투 전), 한 번만
func _test_tutorial_night3() -> void:
	var night: NightMapLogic = _night(5, ["lord"])
	night.place_pins()
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	_stand(night, "castle")
	night.move_to("e_t1")
	var story: StoryScript = load(NightMapLogic.BRANDED_HORSE)
	_check(night.story_pending == NightMapLogic.BRANDED_HORSE and requests.is_empty() and JSON.stringify(story.pages).contains("핀치"), "동 1칸 처음: 「낙인 찍힌 말」 먼저 (전투는 핀 창에서) · 도적단 장부 (핀치)")
	night.story_pending = ""
	night.move_to("castle")
	night.move_to("e_t1")
	_check(night.story_pending == "", "두 번째는 장면 없음")
	var west: NightMapLogic = _night(1, ["lord"])
	west.west_only = true
	west.place_pins()
	_stand(west, "castle")
	_check(west.move_block_reason("e_t1") != "", "서장 동안엔 동쪽에 못 감")
func _test_random_pins() -> void:
	var cats: Dictionary = {"trunk": {}, "branch": {}, "twig": {}}
	var long_runs: int = 0
	var placed: int = 0
	for seed in [1, 2, 3, 4, 5, 6]:
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		_check(_all_filled(night), "씨앗 %d: 보통 자리 전부에 핀 (%d곳)" % [seed, night.pins.size()])
		var used_events: Array[String] = []
		var bad: Array[String] = []
		for at: String in night.pins.keys():
			var pin: Dictionary = night.pins[at]
			var s: Dictionary = night.map.site(at)
			var kind: String = String(pin.kind)
			var cat: String = night._pin_category(kind)
			if cat != "special" and String(s.role) == "" and not bool(s.twig_end) and night.FILL_KINDS[cat].has(kind):
				if not night.map.pin_kinds(at).has(kind):
					bad.append("%s에 %s" % [at, kind])
				var by: Dictionary = cats[String(s.kind)]
				by[cat] = int(by.get(cat, 0)) + 1
				placed += 1
				night.pins.erase(at)  # 자기를 빼고 다시 재면 = 이 칸을 놓을 때의 줄 길이
				if not night._run_ok(at, cat):
					long_runs += 1
				night.pins[at] = pin
			if kind == "event":
				used_events.append(String(pin.event))
		var per_event: Dictionary = {}
		for ev_id in used_events:
			per_event[ev_id] = int(per_event.get(ev_id, 0)) + 1
		_check(bad.is_empty() and per_event.size() >= 5 and int(per_event.values().max()) - int(per_event.values().min()) <= 2, "씨앗 %d: 자리가 받는 종류만 · 글 이벤트는 고르게 돌아가며 %s %s" % [seed, bad.slice(0, 3), per_event.values()])
		_check(night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "traveler").size() <= 1, "씨앗 %d: 나그네는 밤에 한 명까지" % seed)
	for kind: String in cats:
		var probe: NightMapLogic = _night(6)
		var ratio: Dictionary = probe.fill_ratio(kind)
		var total: int = 0
		for n: int in (cats[kind] as Dictionary).values():
			total += n
		var parts: PackedStringArray = []
		var ok: bool = true
		for cat: String in ratio:
			var got: float = 100.0 * int((cats[kind] as Dictionary).get(cat, 0)) / maxi(total, 1)
			parts.append("%s %.0f%% (표 %d)" % [cat, got, int(ratio[cat])])
			ok = ok and absf(got - float(ratio[cat])) <= 5.0
		_check(ok, "%s 비율이 표와 ±5%%p: %s" % [kind, ", ".join(parts)])
	_check(not (cats.twig as Dictionary).has("treasure") and not (cats.twig as Dictionary).has("elite") and not (cats.branch as Dictionary).has("elite"), "잔가지 가운데엔 보물 · 강적 없음, 강적은 줄기에만")
	_check(long_runs * 100 <= placed * 3, "같은 묶음이 길로 2칸 (전투는 3칸) 넘게 이어지지 않음 (어긋난 칸 %d / %d)" % [long_runs, placed])
	var travelers: int = 0
	for seed in range(20):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		travelers += 1 if night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler") else 0
	_check(travelers > 4 and travelers <= 20, "나그네: 글 이벤트 몫 안에서 (%d/20)" % travelers)
	var early: NightMapLogic = _night(3)
	early.place_pins()
	_check(not early.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler" and not early.map.tutorial.get(3, []).any(func(e: Dictionary) -> bool: return String(e.site) == String(p.site))), "나그네는 4일부터 (3일 밤엔 고정 핀의 나그네만)")


func _test_favored() -> void:
	var on_first: int = 0
	var total: int = 0
	var first_sites: int = 0
	var gather_sites: int = 0
	for seed in range(8):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		for at: String in night.pins:
			if night.pins[at].kind == "gather":
				total += 1
				on_first += 1 if night.map.pin_kinds(at)[0] == "gather" else 0
	for s in (load(MAP) as NightMapData).sites:
		var kinds: PackedStringArray = String(s.pins).split("|", false)
		if kinds.has("gather"):
			gather_sites += 1
			first_sites += 1 if kinds[0] == "gather" else 0
	_check(float(on_first) / maxi(total, 1) > float(first_sites) / gather_sites + 0.15, "채집 핀은 채집이 첫 종류인 자리에 더 자주 (%d/%d, 그런 자리는 %d/%d)" % [on_first, total, first_sites, gather_sites])


func _test_boss_pin() -> void:
	var full: NightMapLogic = _night(10)
	full.place_pins()
	_check(full.pins.has("w_t5") and full.pins.w_t5.kind == "boss" and full.pins.w_t5.battles == ["ash_fang"], "강한 몹은 밤마다 (C-119): 서 경계 강적 자리 (5칸)에 잿빛 송곳니")
	_check(_all_filled(full) and full.danger(full.pins.w_t5) >= 1, "보스 + 나머지 자리 전부, 보스는 해골 1 이상 (C-265)")
	var base: Dictionary = _night(9).fill_ratio("trunk")
	var lira: NightMapLogic = _night(9)
	lira.extra_battle_pins = 1
	_check(lira.fill_ratio("trunk").battle == base.battle + lira.rules.hunter_battle_bonus and base.battle == 60.0 and _night(9).fill_ratio("twig").gather == 40.0, "비율 표: 줄기 사냥 60 · 잔가지 채집 40 · 감독 리라 전투 +%d%%p" % lira.rules.hunter_battle_bonus)


## C-117 잔가지 끝: 1칸 작은 보상 / 2칸 좋은 보상 50% · 지키는 적 50% / 3칸 좋은 보상 확정 · 희귀 20% · 지키는 강적. 좋은 보상은 1막에 한 번
func _test_twig_ends() -> void:
	var night: NightMapLogic = _night(6)
	night.place_pins()
	var wrong: Array[String] = []
	for s in night.map.sites:
		if bool(s.twig_end) and not String(s.role).begins_with("clue") and String(night.pins.get(String(s.id), {}).get("kind", "")) != NightMapLogic.TWIG_KINDS[int(s.twig_depth) - 1]:
			wrong.append(String(s.id))
	_check(wrong.is_empty(), "잔가지 끝마다 길이에 맞는 등급 핀 (1칸 작은 · 2칸 좋은 · 3칸 아주 좋은) %s" % [wrong.slice(0, 3)])
	var guarded: int = 0
	var good: int = 0
	var twos: int = 0
	var great_ok: bool = true
	for seed in range(12):
		var n: NightMapLogic = _night(6)
		n.rng.seed = seed
		n.place_pins()
		for pin: Dictionary in n.pins.values():
			if pin.kind == "twig_good":
				twos += 1
				guarded += 1 if not (pin.battles as Array).is_empty() else 0
				good += 1 if bool(pin.good) else 0
			elif pin.kind == "twig_great":
				great_ok = great_ok and bool(pin.good) and (pin.battles as Array).size() == 1 and int(pin.level) == n.site_level(String(pin.site)) + n.rules.elite_level_up
	_check(great_ok, "3칸 끝 = 좋은 보상 확정 · 지키는 강적 (레벨 +1)")
	_check(absf(float(guarded) / twos - 0.5) < 0.1 and absf(float(good) / twos - 0.5) < 0.1, "2칸 끝: 지키는 적 약 50%% (%d/%d) · 좋은 보상 약 50%% (%d/%d)" % [guarded, twos, good, twos])
	# 1칸 끝: 도착하면 바로 작은 보상
	var small: NightMapLogic = _night(6)
	small.place_pins()
	_stand(small, "w_t2")
	small.move_to("w_tw2_1")
	_check(small.pin_at("w_tw2_1").is_empty() and not small.loot.is_empty() and small.flags.has("used:w_tw2_1") and small.minutes == 30, "1칸 끝: 도착하면 바로 작은 보상 (%s) · 한 번 받으면 끝 (C-306)" % [small.loot])
	var small_next: NightMapLogic = _night(7)
	small_next.flags = small.flags.duplicate()
	small_next.place_pins()
	_check(not small_next.pins.has("w_tw2_1") and small_next.spent_site("w_tw2_1"), "작은 보상을 받은 끝: 다음 밤 핀 없음")
	# 3칸 끝: 지키는 강적 → 좋은 보상 → 끝. 옛 저장 (twig_taken만)은 작은 보상을 한 번 더
	var great: NightMapLogic = _night(6)
	great.rules.twig_rare_chance = 0.0
	great.place_pins()
	great.night_length = 99999
	_stand(great, "w_tw8_2")
	var asked: Array[Dictionary] = []
	great.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	_check(great.is_battle_pin(great.pins.w_tw8_3) and great.pin_tooltip("w_tw8_3").contains("좋은 보상 확정"), "3칸 끝은 전투 핀 (지키는 적) · 살펴보기에 보상 등급")
	great.move_to("w_tw8_3")
	_check(asked.size() == 1 and great.is_waiting_battle(), "3칸 끝 도착 → 지키는 강적과 바로 전투")
	great.resolve_battle(BattleOutcome.Result.VICTORY)
	var got_trinket: bool = great.specials.any(func(sp: Dictionary) -> bool: return sp.type == "trinket")
	_check(great.flags.has("used:w_tw8_3") and int(great.loot.get("gold", 0)) >= great.rules.twig_great_gold and (got_trinket or great.loot.size() >= 2) and great.pin_at("w_tw8_3").is_empty(), "이기면 좋은 보상 + 금화, 「받음」 깃발 (%s)" % [great.loot])
	var again: NightMapLogic = _night(7)
	again.flags = great.flags.duplicate()
	again.place_pins()
	_check(not again.pins.has("w_tw8_3"), "두 번째 밤: 그 끝엔 핀 없음 (C-306)")
	var old_save: NightMapLogic = _night(7)
	old_save.flags = {"twig_taken:w_tw8_3": true}
	old_save.place_pins()
	_check(String(old_save.pins.get("w_tw8_3", {}).get("kind", "")) == "twig_small" and (old_save.pins.w_tw8_3.battles as Array).is_empty(), "옛 저장 (좋은 보상만 받은 끝): 작은 보상 한 번 더 (지키는 적 없음)")
	# 2칸 끝: 좋은 보상이 아니면 작은 보상 둘 · 받았으니 끝
	var two: NightMapLogic = _night(6)
	_stand(two, "w_tw11_1")
	var plain: Dictionary = _pin("twig_good", "w_tw11_2")
	plain.good = false
	two.pins = {"w_tw11_2": plain}
	two.move_to("w_tw11_2")
	_check(two.flags.has("used:w_tw11_2") and not two.loot.is_empty() and two.pin_here().is_empty(), "2칸 끝 (좋은 보상 아님): 작은 보상 둘 · 등급과 상관없이 끝")
	# 희귀: 숨은 자리 소문 (C-176)
	var rolls: Dictionary = {}
	for seed in range(40):
		var r: NightMapLogic = _night(6)
		r.rng.seed = seed
		var text: String = r._rare_reward("w_tw8_3")
		rolls["hidden" if text.begins_with("숨은") else ("blueprint" if text == "설계도" else "recruit")] = true
	_check(rolls.size() == 3, "희귀 보상 3가지: 설계도 · 동료 단서 · 숨은 자리 소문")
	var all_known: NightMapLogic = _night(6)
	for id: String in NightMapLogic.HIDDEN:
		all_known.flags["heard:" + id] = true
	var kinds_left: Dictionary = {}
	for seed in range(30):
		all_known.rng.seed = seed
		kinds_left[all_known._rare_reward("w_tw8_3").begins_with("숨은")] = true
	_check(not kinds_left.has(true), "숨은 자리가 다 드러났으면 희귀 보상은 설계도 · 동료 단서만")


## C-176 숨은 자리 6: 띠마다 고정 숨은 칸 · 단서 · 여는 조건 · 안 닫힘 · 일지
func _test_hidden_sites() -> void:
	var night: NightMapLogic = _night(6)
	night.no_fog = true
	night.night_length = 99999
	night.place_pins()
	for id: String in NightMapLogic.HIDDEN:
		var at: String = String(NightMapLogic.HIDDEN[id].site)
		_check(night.map.site(at).kind == "hidden" and night.hidden_id_of(at) == id and int(night.map.site(at).band) == int(NightMapLogic.HIDDEN[id].band), "%s: 숨은 칸 %s (%d띠)" % [id, at, int(NightMapLogic.HIDDEN[id].band)])
	var bands: Dictionary = {}
	for id: String in NightMapLogic.HIDDEN:
		bands[int(NightMapLogic.HIDDEN[id].band)] = true
	_check(bands.size() == 4, "띠마다 하나 이상")
	var den: String = "h_goblin_den"
	_stand(night, "e_b0_2_w3")
	_check(not night.site_visible(den) and not night.can_move(den) and not night.pins.has(den), "단서 없이: 숨은 칸이 안 보이고 (그림자 군주 「안개 없음」이어도) 못 감 · 핀 없음")
	_check(not night.road_open({"a": "e_b0_2_w3", "b": den, "kind": "hidden"}), "단서 없이: 숨은 길 닫힘")
	_check(night.reveal_hidden("goblin_den", "") and night.site_visible(den) and night.can_move(den) and night.pins.has(den) and not night.reveal_hidden("goblin_den"), "단서 하나 → 숨은 칸 · 길이 드러나고 지키는 무리 핀 (다시 얻어도 그대로)")
	_check(int(night.pins[den].level) == night.site_level(den) + NightMapLogic.HIDDEN_LEVEL_UP, "지키는 무리 = 자리 레벨 +2")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to(den)
	_check(asks.size() == 1, "여는 조건 없음 (고블린 굴): 도착하면 바로 전투")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.flags.has("cleared:goblin_den") and int(night.loot.get("gold", 0)) >= 150, "이기면 보상 · cleared")
	var next: NightMapLogic = _night(7)
	next.flags = night.flags.duplicate()
	next.place_pins()
	_check(next.hidden_shown(den) and not next.pins.has(den), "깬 뒤: 다음 밤 다시 안 나옴 (회색으로 보임)")
	# 안 닫힘: 단서만 얻고 안 싸운 곳은 다음 밤에도 핀
	var keep: NightMapLogic = _night(7)
	keep.flags["heard:moon_gate"] = true
	keep.place_pins()
	_check(keep.pins.has("h_moon_gate"), "안 닫힘: 단서를 얻은 곳은 다음 밤에도 지키는 무리")
	# 여는 조건
	var gate: NightMapLogic = _night(6)
	gate.night_length = 99999
	gate.flags["heard:moon_gate"] = true
	gate.flags["heard:fairy_ring"] = true
	gate.flags["heard:saint_tomb"] = true
	gate.flags["heard:forgotten_forge"] = true
	gate.place_pins()
	gate.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_stand(gate, "w_b2_2_w2")
	gate.minutes = 60  # 19:00
	gate.move_to("h_moon_gate")
	_check(gate.site == "h_moon_gate" and not gate.is_waiting_battle() and gate.pin_options()[0].id == "locked" and String(gate.pin_options()[0].label).contains("자정"), "달의 문: 자정 전엔 핀 창 한 줄 (%s)" % gate.pin_options()[0].label)
	gate.minutes = 6 * 60 + 30  # 00:30
	_check(gate.hidden_lock_reason("moon_gate") == "" and gate.pin_options()[0].id == "fight", "달의 문: 0~2시엔 열림")
	gate.party_ids = ["lord", "h1"]
	_check(gate.hidden_lock_reason("fairy_ring") != "", "요정 고리: 동료가 있으면 닫힘")
	gate.party_ids = ["lord"]
	_check(gate.hidden_lock_reason("fairy_ring") == "", "요정 고리: 영주 혼자면 열림")
	_check(gate.hidden_lock_reason("saint_tomb").contains("등불"), "성자의 묘: 마석 등불 없으면 닫힘")
	gate.stock_have = {"mana_lantern": 1, "steel": 4}
	_check(gate.hidden_lock_reason("saint_tomb") == "" and gate.hidden_lock_reason("forgotten_forge").contains("볼크"), "성자의 묘: 등불 1개면 열림 · 대장간은 볼크 · 강철 10 없으면 닫힘")
	gate.party_ids = ["lord", NightMapLogic.VOLK]
	_check(gate.hidden_lock_reason("forgotten_forge") == "" and gate._pay_hidden("forgotten_forge") == "", "대장간: 볼크가 있으면 열림 (강철 안 씀)")
	gate.party_ids = ["lord"]
	gate.stock_have.steel = 12
	_check(gate.hidden_lock_reason("forgotten_forge") == "", "대장간: 강철 10이면 열림")
	_stand(gate, "s_b5_4_w1")
	gate.pins.erase("s_b5_4_w1")
	gate.move_to("h_saint_tomb")
	_check(int(gate.stock_spent.get("mana_lantern", 0)) == 1 and gate.hidden_lock_reason("saint_tomb") != "", "성자의 묘에 들어가면 등불 1개를 씀")
	# 단서 연결
	var clues: NightMapLogic = _night(6)
	clues.night_length = 99999
	clues.blood_pool = 100
	_stand(clues, "w_b3_4_w1")
	clues.use_scout()
	_check(clues.hidden_known("fairy_ring") and not clues.hidden_known("moon_gate"), "박쥐 정찰: 요정 고리 둘레를 비추면 단서")
	clues.party_ids = ["lord", NightMapLogic.HIDDEN_GUIDE]
	clues.pins.clear()
	_stand(clues, "w_b2_2_w1")
	clues.move_to("w_b2_2_w2")
	_check(clues.hidden_known("moon_gate"), "그레이 길잡이: 숨은 칸 바로 옆에 들어서면 단서 없이 드러남")
	_check(clues._side_miner(true) != "" and clues.hidden_known("forgotten_forge"), "광부의 지도 → 잊힌 대장간 단서")
	var abbey := VillageLogic.new(clues, clues.village_data("s_t7"))
	abbey.act("confession", "rumor")
	_check(clues.hidden_known("saint_tomb") and not clues.hidden_known("vampire_keep"), "망령 수도원 고해소 소문 ① → 성자의 묘")
	clues.day += 1
	var abbey2 := VillageLogic.new(clues, clues.village_data("s_t7"))
	abbey2.act("confession", "rumor")
	_check(clues.hidden_known("vampire_keep"), "다음 밤 소문 ② → 옛 뱀파이어 성터 (남과 서 사이)")
	# 저장
	var saved: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(gate.to_dict())), gate.rules)
	_check(saved.hidden_known("moon_gate") and int(saved.stock_spent.get("mana_lantern", 0)) == 1 and int(saved.stock_have.get("steel", 0)) == 12, "중단 저장: 단서 · 쓴 등불 · 가진 수")
	# 일지
	var rows: Array[Dictionary] = NightMapLogic.hidden_rows({"heard:moon_gate": true, "cleared:goblin_den": true})
	var states: Dictionary = {}
	for row: Dictionary in rows:
		states[row.id] = row.state
	_check(rows.size() == 6 and states.goblin_den == "cleared" and states.moon_gate == "known" and states.fairy_ring == "unknown", "일지 「숨은 자리」 칸 6: ? · 단서 · 깸")


## C-174 자동 이동: 가 본 칸을 따라 먼 칸까지 (한 칸씩 간 것과 같은 시간) · 멈추는 칸 · 🌅 · 확보한 길 · 되찾기
func _test_auto_route() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.pins.clear()
	for k in range(1, 5):
		night.flags["seen:w_t%d" % k] = true
	var far: Dictionary = night.auto_route("w_t4")
	_check(int(far.minutes) == 120 and far.path == ["castle", "w_t1", "w_t2", "w_t3", "w_t4"] and (far.stops as Array).is_empty(), "성 → 서 4칸: 4칸 · 2시간 (%d분 · %s)" % [int(far.minutes), str(far.path)])
	_check(not night.can_move("w_t4") and night.move_block_reason("w_t4").begins_with("먼 자리"), "먼 칸은 한 번에 못 감 → 미리보기 (못 가는 이유 문구)")
	_check(int(night.auto_route("w_t6").minutes) == -1, "안 가 본 칸을 지나야 하면 길 없음 (마지막 칸만 처음 가는 칸)")
	var start: int = night.minutes
	for i in range(1, far.path.size()):
		_check(night.auto_stop_before(String(far.path[i]), i == far.path.size() - 1) == "", "멈출 이유 없음: %s" % far.path[i])
		night.auto_step(String(far.path[i]), i == far.path.size() - 1)
	_check(night.site == "w_t4" and night.minutes - start == 120, "자동 이동 시간 = 한 칸씩 간 합 (%d분)" % (night.minutes - start))
	var back: Dictionary = night.auto_route("w_t1")
	_check(int(back.minutes) == 45, "이 밤 지나온 길은 절반 (3칸 45분, %d)" % int(back.minutes))
	# 멈추는 칸 · 지나치는 보물
	var stop: NightMapLogic = _night(6)
	stop.night_length = 99999
	stop.pins.clear()
	for k in range(1, 5):
		stop.flags["seen:w_t%d" % k] = true
	stop.pins["w_t2"] = _pin("beast", "w_t2", ["wolf|wolf"])
	stop.pins["w_t3"] = _pin("treasure", "w_t3")
	var r: Dictionary = stop.auto_route("w_t4")
	_check(r.stops == ["w_t2"] and r.passes == ["w_t3"], "미리보기: 싸울 무리 ⚠ · 지나칠 보물 표시 (%s · %s)" % [str(r.stops), str(r.passes)])
	stop.auto_step("w_t1", false)
	_check(stop.auto_stop_before("w_t2", false) != "", "가운데 칸의 싸우는 핀 앞에서 멈춤")
	stop.pins.erase("w_t2")
	stop.auto_step("w_t2", false)
	stop.auto_step("w_t3", false)
	_check(stop.passed_treasure == 1 and not stop.pin_at("w_t3").is_empty(), "가운데 보물은 안 열고 지나침 (핀은 남음)")
	stop.minutes = stop.night_length - 10
	_check(stop.auto_stop_before("w_t4", true) == "" and stop.late_home_at("w_t4") > stop.night_length, "🌅: 돌아올 시간이 모자라도 안 멈춤, 늦는 시각만 알림 (C-306)")
	var late: NightMapLogic = _night(6)
	late.pins.clear()
	for k in range(1, 5):
		late.flags["seen:w_t%d" % k] = true
	late.minutes = late.night_length - 60
	_check(bool(late.auto_route("w_t4").late), "🌅: 가고 돌아올 시간이 밤을 넘기면 미리보기 붉게 (C-306: 막지는 않음)")
	_check(int(late.auto_route("h_fairy_ring").minutes) == -1, "숨은 칸 (단서 전)은 길 찾기에 안 나옴")
	# 확보한 길
	var hold: NightMapLogic = _night(6)
	hold.night_length = 99999
	hold.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	hold.pins.clear()
	hold.pins["w_t1"] = _pin("beast", "w_t1", ["wolf|wolf"])
	hold.pins["w_t2"] = _pin("patrol", "w_t2", ["wolf|wolf"])
	hold.move_to("w_t1")
	hold.resolve_battle(BattleOutcome.Result.VICTORY)
	hold.move_to("w_t2")
	hold.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(String(hold.flags.get("held:w_t1", "")) == "beast" and String(hold.flags.get("held:w_t2", "")) == "road" and hold.held("castle"), "이긴 자리 = 확보 (사냥터는 종류를 적음) · 성은 처음부터")
	# 털 수 있는 자리 (C-263): 첫 전투만 이기고 떠나도 차지 → 다음 밤에 또 안 막음. 그 밤의 「더 털기」는 제값
	var loot_asks: Array = []
	hold.battle_requested.connect(func(r: Dictionary) -> void: loot_asks.append(r))
	hold.pins["w_t3"] = _pin("bandit", "w_t3", ["bandit|bandit", "bandit|bandit", "bandit|bandit"])
	hold.move_to("w_t3")
	hold.resolve_battle(BattleOutcome.Result.VICTORY)
	var loot_pin: Dictionary = hold.pins["w_t3"]
	_check(String(hold.flags.get("held:w_t3", "")) == "bandit" and not bool(loot_pin.get("done", false)), "도적 소굴: 첫 전투를 이기면 차지 · 「더 털기」는 남음")
	loot_asks.clear()
	hold._request_pin_battle(loot_pin)
	_check(loot_asks.size() == 1 and is_equal_approx(float(loot_asks[0].gold_mult), hold.rules.loot_more_reward_mult), "「더 털기」는 그 밤 그 자리에서 제값")
	hold._battle = {}
	hold.flags.erase("held:w_t3")
	var next: NightMapLogic = _night(7)
	next.flags = hold.flags.duplicate()
	next.place_pins()
	_check(next.pin_at("w_t1").is_empty() and next.pin_at("w_t2").is_empty(), "다음 밤: 이긴 사냥터도 길 자리도 핀 없음 (C-323)")
	next.night_length = 99999
	next.pins.erase("castle")
	for k in range(1, 4):
		next.flags["seen:w_t%d" % k] = true
	if next.pins.has("w_t3"):
		next.pins.erase("w_t3")
	var through: Dictionary = next.auto_route("w_t3")
	_check((through.stops as Array).is_empty(), "이긴 칸은 자동 이동에서 멈추지 않음")
	var asked: Array = []
	next.battle_requested.connect(func(r2: Dictionary) -> void: asked.append(r2))
	next.auto_step("w_t1", false)
	_check(asked.is_empty() and next.site == "w_t1", "이긴 칸은 안 싸움")
	var rc_pin: Dictionary = _pin("reclaim", "w_t1", ["wolf|wolf"])
	next.pins["w_t1"] = rc_pin
	_check(next._fights_on_arrival(rc_pin), "되찾으러 온 무리는 도착하면 싸움")
	next.pins.erase("w_t1")
	next.rules.small_chance = "ambush:1"
	next.day = 9
	var said: Array = []
	next.message.connect(func(t: String) -> void: said.append(t))
	next.auto_step("w_t2", false)
	_check(asked.is_empty() and said.size() == 1, "확보한 길 칸: 작은 일 · 기습 없음")
	var counts: Dictionary = NightMapLogic.held_counts(hold.map, hold.flags)
	_check(int(counts.west[0]) == 2 and int(counts.west[1]) >= 50 and int(counts.west[1]) <= 87, "일지: 영지별 확보 n / 전체 (서 %d / %d)" % [int(counts.west[0]), int(counts.west[1])])
	# 보이는 되찾기
	var rc: NightMapLogic = _night(6)
	for k in range(1, 13):
		rc.flags["held:w_t%d" % k] = "road"
	rc.rage["west"] = 35
	rc.place_pins()
	var reclaims: Array = rc.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "reclaim")
	var rc_at: String = String(reclaims[0].site) if reclaims.size() == 1 else ""
	_check(rc_at != "" and int(rc.map.site(rc_at).near_k) >= 10 and String(rc.flags.get("held:" + rc_at, "")) == "road" and rc.flags.has("shown:" + rc_at) and rc.site_visible(rc_at), "분노 30 → 되찾기 1곳 (가장 바깥 확보 칸 · 성난 순찰대가 먼저 앉은 칸은 빼고, 안개와 상관없이 보임: %s)" % rc_at)
	_check(rc_at != "" and int(reclaims[0].level) == rc.site_level(rc_at) + rc.rules.reclaim_level_bonus, "되찾기 무리 = 자리 레벨 +1")
	rc.rage["west"] = 65
	rc.place_pins()
	_check(rc.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "reclaim").size() == 2, "분노 60 → 2곳")
	var lost: Array[String] = rc.settle_reclaims()
	_check(lost.size() == 2 and not rc.flags.has("held:w_t12") and rc.flags.has("held:w_t10"), "안 치우면 그 핀 자리만 확보가 풀림 (%s)" % str(lost))
	var early: NightMapLogic = _night(3)
	early.flags = rc.flags.duplicate()
	early.rage["west"] = 65
	early.place_pins()
	_check(early.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "reclaim").is_empty(), "1~3일엔 되찾기 없음")
	var won: NightMapLogic = _night(6)
	won.night_length = 99999
	won.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	won.pins.clear()
	won.flags["held:w_t1"] = "road"
	won.pins["w_t1"] = won._make_pin("reclaim", "w_t1", [])
	won.move_to("w_t1")
	var gold_before: int = int(won.loot.get("gold", 0))
	won.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(int(won.loot.get("gold", 0)) >= gold_before + won.rules.reclaim_gold and int(won.rage.get("west", 0)) + int(won.rage_gains.get("west", 0)) == 0 and won.settle_reclaims().is_empty(), "치우면 금화 · 분노 안 오름 · 확보 그대로")


## C-117 포탈 거점: 걸어서 닿아 마을 일 (선물 · 의뢰 · 짧은 전투)을 풀면 열림 → 다음 밤 출전 위치 · 쉬기 · 거기서 밤 끝
func _test_bases() -> void:
	var night: NightMapLogic = _night(6)
	night.place_pins()
	night.night_length = 99999
	var bases: Array[String] = night.map.sites_by_role("base")
	_check(bases.all(func(at: String) -> bool: return night.pins.has(at) and String(night.pins[at].kind) == ("abduct" if night.village_id(at) != "" else "base")), "거점 16곳에 늘 핀 (종족 마을 거점은 마을 핀)")
	_check(night.home_targets() == ["castle"] and not night.base_open("w_t14"), "처음엔 성에서만 출전 · 밤 끝")
	# 의뢰 (예전 규칙 그대로인 자리로)
	night.map = night.map.duplicate(true)
	night.map.site("w_t14")["task"] = "quest"
	_stand(night, "w_t14")
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids == ["base_quest", "pass"] and night.pin_title().contains("닫힘"), "닫힌 거점 (14칸): 의뢰 / 지나간다")
	var before: int = night.minutes
	var said: String = night.act("base_quest")
	var quests: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "base_quest")
	_check(quests.size() == 1 and String(quests[0].base) == "w_t14" and night.minutes == before + night.rules.base_quest_minutes and night.sites_within("w_t14", 2).has(String(quests[0].site)) and night.site_visible(String(quests[0].site)), "의뢰를 받으면 두 칸 안에 의뢰 핀 (%s) · +10분" % said)
	_check(not night.pin_options()[0].enabled, "의뢰는 한 번만 받음")
	var target: String = String(quests[0].site)
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	var path: Array = night.route("w_t14", target).path
	for i in range(1, path.size()):
		if String(path[i]) != target:
			night.pins.erase(String(path[i]))
		night.move_to(String(path[i]))
	_check(night.site == target and night.is_waiting_battle(), "의뢰 자리 도착 → 전투")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.base_open("w_t14") and night.flags.has("base_open:w_t14") and night.home_targets().has("w_t14"), "의뢰를 이기면 거점의 포탈이 열림")
	# 열린 거점: 쉬기 · 회복약 · 밤 끝
	_stand(night, "w_t14")
	night.loot["gold"] = 100
	ids = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids == ["rest", "perk", "base_buy", "end_night", "pass"], "열린 거점: 쉬기 · 회복약 · 밤 끝 · 지나간다 (%s)" % [ids])
	night.act("rest")
	_check(night.party_heal_pct == night.rules.base_rest_heal_pct and night.base_rested and not night.pin_options()[0].enabled, "쉬기: 파티 HP +25% · 밤에 한 번")
	night.act("base_buy")
	_check(int(night.loot.get("potion_small", 0)) == 1 and not night.pin_here().is_empty(), "회복약을 사도 거점 핀은 그대로")
	night.act("pass")
	_check(not night.pin_here().is_empty(), "[지나간다]: 거점 핀은 늘 있음")
	_stand(night, "w_t16")
	night.walked.clear()  # 의뢰 자리까지 걸은 길 (절반)이 섞이지 않게
	_check(night.nearest_home("w_t16") == "w_t14" and night.home_minutes() == 60, "밤 끝은 가장 가까운 성 · 열린 거점 (16칸에서 거점 ②까지 1시간)")
	night.go_home()
	_check(night.returned and night.site == "w_t14", "[귀환] → 가까운 거점에서 밤 끝 (포탈로 성에)")
	# 선물 · 짧은 전투 (20칸)
	var gift: NightMapLogic = _night(6)
	gift.map = gift.map.duplicate(true)
	gift.place_pins()
	gift.map.site("p_ne")["task"] = "gift"
	_stand(gift, "p_ne")
	var g: Dictionary = gift.pin_options()[0]
	_check(g.id == "base_gift" and not g.enabled, "선물: 오늘 밤 모은 금화가 모자라면 못 고름")
	gift.loot["gold"] = 50
	gift.act("base_gift")
	_check(gift.base_open("p_ne") and int(gift.loot.gold) == 50 - gift.rules.base_gift_gold, "선물 (금화 30) → 포탈 열림")
	gift.act("end_night")
	_check(gift.returned, "열린 거점에서 [여기서 밤을 끝낸다]")
	var fight: NightMapLogic = _night(6)
	fight.place_pins()
	_stand(fight, "n_t20")
	fight.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_check(fight.pin_options()[0].id == "base_fight", "진지 (20칸): 짧은 전투")
	fight.act("base_fight")
	_check(fight.is_waiting_battle() and not fight.base_open("n_t20"), "진지를 치면 전투")
	fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(fight.base_open("n_t20") and fight.pin_here().kind == "base", "이기면 포탈 열림 · 거점 핀은 남음")
	# 런: 출전 위치 = 성 + 열린 거점
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	_check(run.deploy_options().size() == 1, "런: 처음엔 성만")
	run.field_flags["base_open:n_t7"] = true
	run.set_deploy("n_t7")
	_check(run.deploy_options().size() == 2 and run.deploy_site == "n_t7" and String(run.deploy_options()[1].name).contains("드워프 교역 마을"), "출전 위치: 성 / 드워프 교역 마을")
	var from: NightMapLogic = run.make_night_map()
	_check(from.site == "n_t7" and from.home_site == "n_t7" and from.minutes == 0 and from.home_minutes() == 0 and not from.is_waiting_battle() and not from.pin_here().is_empty(), "거점에서 출발: 이동 0분 · 전투 없음 · 거점 핀 그대로")
	run.set_deploy("n_t14")
	_check(run.deploy_site == "castle", "안 열린 곳은 못 고름 → 성")
	_check(from.portal_hops_max == 0 and not from.pin_options().any(func(o: Dictionary) -> bool: return o.id == "portal_hop"), "포탈 건물이 없으면 [포탈로 건너간다] 없음 (C-171)")
	run.territory.buildings.append({"id": "portal", "uid": 99001, "days_left": 0, "level": 1, "pos": Vector2i(-50, -50)})
	_check(run.make_night_map().portal_hops_max == 0, "포탈 1레벨은 출전 위치만, 건너가기 없음 (C-320)")
	run.territory.buildings[-1].level = 2
	run.set_deploy("n_t7")
	var hop_to: String = String(from.map.sites_by_role("base", "east").filter(func(id: String) -> bool: return int(from.map.site(id).get("trunk_k", 0)) == 14 or String(id).begins_with("e_"))[0])
	run.field_flags["base_open:" + hop_to] = true
	var hop: NightMapLogic = run.make_night_map()
	var hop_opt: Array = hop.pin_options().filter(func(o: Dictionary) -> bool: return o.id == "portal_hop")
	_check(hop.portal_hops_max == 3 and hop.portal_hops_left == 3 and hop_opt.size() == 1 and bool(hop_opt[0].enabled) and hop.portal_hop_targets() == [hop_to], "포탈 2레벨: 한 밤 3번 · 거점 핀 창에 [포탈로 건너간다] (C-171, %s)" % [hop.portal_hop_targets()])
	var at_min: int = hop.minutes
	_check(hop.portal_hop(hop_to) != "" and hop.site == hop_to and hop.minutes == at_min and not hop.is_waiting_battle() and hop.portal_hops_left == 2, "건너가기: 0분 · 전투 없음 → %s" % hop_to)
	hop.portal_hops_left = 0
	var used: Array = hop.pin_options().filter(func(o: Dictionary) -> bool: return o.id == "portal_hop")
	_check(used.size() == 1 and not bool(used[0].enabled) and String(used[0].reason).contains("포탈 0/3") and hop.portal_hop("n_t7") == "", "다 쓰면 회색 「포탈 0/3」")
	var hop_load: NightMapLogic = NightMapLogic.from_dict(hop.to_dict(), hop.rules)
	_check(hop_load.portal_hops_left == 0 and hop_load.portal_hops_max == 3, "밤 중 저장에 남은 횟수")
	var hop2: NightMapLogic = run.make_night_map()
	_check(hop2.portal_hops_max == 3 and hop2.portal_hops_left == 3, "포탈 2레벨: 한 밤 3번")
	hop2.siege_site = hop_to
	hop2.pins[hop_to] = {"kind": "siege", "site": hop_to, "battles": ["wolf"], "index": 0, "done": false}
	_check(not hop2.portal_hop_targets().has(hop_to) and not hop2.can_portal_hop(), "포위된 거점은 목록에 없음")
	run.field_flags["hostile:dwarf_village"] = true
	_check(not run.deploy_options().any(func(o: Dictionary) -> bool: return o.id == "n_t7"), "적대가 된 마을 거점은 닫힘")


func _test_small_events() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.pins.erase("w_t1")
	night.pins.erase("w_t2")
	night.rules.small_chance = "gather:1"
	var before: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	night.move_to("w_t1")
	var gained: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0) - before
	_check(gained >= 1 and gained <= 2 and (night.loot.has("herb") or night.loot.has("wood")) and night.minutes == 30, "작은 채집: 서쪽 약초 · 나무 +1~2, 시간 안 듦 (이동 30분만)")
	night.rules.small_chance = "chatter:1"
	var said: Array[String] = []
	night.message.connect(func(t: String) -> void: said.append(t))
	night.move_to("castle")
	_check(night.pin_here().is_empty() and not said.any(func(t: String) -> bool: return t.contains("「")), "성에선 작은 일 없음")
	night.move_to("w_t1")
	_check(said.any(func(t: String) -> bool: return t.begins_with(night._unit_name("blacksmith") + ": 「")), "혼잣말: 파티 동료 한 줄 (%s)" % [said.back() if not said.is_empty() else ""])
	night.rules.small_chance = "trace:1"
	var hidden: int = night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size()
	var text: String = night.small_event()
	_check(text.begins_with("흔적") and night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size() == hidden - 1, "흔적: 안 보이던 핀 칸 하나가 드러남 (%s)" % text)
	night.rules.small_chance = "ambush:1"
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.small_event()
	_check(requests.size() == 1 and requests[0].initiative == EncounterData.Initiative.ENEMY_FIRST and (requests[0].enemies as Array).size() <= 2, "기습: 그 구역 약한 적 1~2마리, 적 선제")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_here().is_empty() and not night.is_waiting_battle(), "기습을 이기면 다시 빈 칸")
	var early: NightMapLogic = _night(3)
	early.rules.small_chance = "ambush:1"
	early.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	early.small_event()
	_check(requests.size() == 1, "1~3일엔 기습 없음")
	# [지나간다]: 글 이벤트 · 채집
	var gather: NightMapLogic = _night(6)
	gather.pins = {"w_t1": _pin("gather", "w_t1")}
	gather.move_to("w_t1")
	_check(gather.pin_options().any(func(o: Dictionary) -> bool: return o.id == "pass" and o.label == "지나간다"), "채집 창에 [지나간다]")
	var by_side: Array = ["w_t1", "e_t1", "s_t1", "n_t1"].map(func(at: String) -> Array:
		gather.site = at
		return Array(gather.gather_list()).map(func(e: String) -> String: return e.get_slice(":", 0)))
	gather.site = "w_t1"
	_check(by_side == [["herb", "meat", "moon_herb"], ["grain", "gold", "alch_oil"], ["stone", "faded_scripture", "soul_ash"], ["ore", "ore_husk", "rune_stone"]], "채집은 방향마다 다름 (C-320) %s" % [by_side])
	var m: int = gather.minutes
	gather.act("pass")
	_check(gather.minutes == m and gather.pin_here().is_empty(), "[지나간다]: 시간 안 듦 · 핀 끝")
	var ev: NightMapLogic = _night(6)
	ev.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	ev.move_to("w_t1")
	_check(ev.pin_options().back().id == "pass", "글 이벤트 창에 [지나간다] (선택지에 없을 때)")
	_test_must_choose()


## C-310: 교회 순찰대는 [지나간다]가 없고, 하나를 고를 때까지 못 떠남
func _test_must_choose() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	night.move_to("w_t1")
	var options: Array = night.pin_options()
	_check(options.size() == 3 and not options.any(func(o: Dictionary) -> bool: return o.id == "pass" or o.id == "leave"), "C-310 순찰대 창: 선택지 셋뿐 · [지나간다] 없음 (%s)" % [options.map(func(o: Dictionary) -> String: return o.label)])
	night.blood_pool = 0
	_check(night.pin_options().filter(func(o: Dictionary) -> bool: return o.enabled).size() == 2, "피 0에서도 고를 수 있는 것이 둘 (숨는다 · 싸운다)")
	var m: int = night.minutes
	_check(night.act("pass") == "" and night.minutes == m and not night.pin_here().is_empty(), "act(pass): 시간도 핀도 그대로")
	_check(night.choice_asking() and night.movable_neighbors().is_empty() and night.move_block_reason("castle") == NightMapLogic.CHOICE_ASK_LINE, "고르기 전: 옆 칸으로 못 감 + 안내 한 줄")
	_check(night.go_home() == "" and not night.returned and night.site == "w_t1", "고르기 전: 귀환 못 함")
	_check(night.auto_stop_before("castle", true) == NightMapLogic.CHOICE_ASK_LINE, "고르기 전: [계속 가기]도 멈춤")
	night.act("choice:0")
	_check(night.minutes == m + 60 and night.pin_here().is_empty() and not night.choice_asking() and not night.movable_neighbors().is_empty() and not night.flags.has("used:w_t1"), "숨는다 → 60분 · 핀 끝 · 다시 이동됨 · 끝난 칸은 아님")
	# 새벽 직전: 숨었다 돌아가면 해가 뜬다고 미리 알림
	var late: NightMapLogic = _night(6)
	late.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	late.move_to("w_t1")
	_check(String(late.pin_options()[0].get("note", "")) == "", "밤이 넉넉하면 알림 없음")
	late.minutes = late.night_length - 60
	_check(String(late.pin_options()[0].get("note", "")) == NightMapLogic.CHOICE_DAWN_NOTE and String(late.pin_options()[1].get("note", "")) == "", "새벽 직전 「숨는다」 아래 알림 (싸운다엔 없음)")
	# 자동 이동: 가운데 칸이 순찰대면 그 칸에서 멈춤
	var auto: NightMapLogic = _night(6)
	auto.pins = {"w_t1": _pin("event", "w_t1", [], 1, "church_patrol")}
	_check(auto.auto_stop_before("w_t1", false) == "", "자동 이동: 가 보기 전엔 안 멈춤 (어떤 글 이벤트인지 모름)")
	var stop: String = auto.auto_step("w_t1", false)
	_check(auto.site == "w_t1" and stop == "교회 순찰대와 마주쳤다" and auto.choice_asking(), "자동 이동 가운데 칸이 순찰대 → 그 칸에서 멈춤 (%s)" % stop)
	# 다른 이벤트는 그대로
	for other: String in ["traveler", "grave_robber"]:
		var free: NightMapLogic = _night(6)
		free.pins = {"w_t1": _pin("traveler" if other == "traveler" else "event", "w_t1", [], 1, other)}
		free.move_to("w_t1")
		_check(free.pin_options().any(func(o: Dictionary) -> bool: return o.id == "pass" or String(o.label).contains("지나간다")) and not free.choice_asking() and not free.movable_neighbors().is_empty(), "%s: [지나간다]가 있고 안 고르고도 떠날 수 있음" % other)


## C-323: 사냥터 넷 (짐승 · 도적 · 유적 · 교회)도 한 번 이기면 1막 내내 끝
func _test_won_hunts() -> void:
	for kind: String in NightMapLogic.HELD_HUNT_KINDS:
		var win: NightMapLogic = _night(6)
		win.night_length = 99999
		win.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		var fights: Array = ["wolf"] if kind != "bandit" else ["wolf", "wolf", "wolf"]
		win.pins = {"w_t1": _pin(kind, "w_t1", fights)}
		win.move_to("w_t1")
		win.resolve_battle(BattleOutcome.Result.VICTORY)
		var more: bool = win.pin_options().any(func(o: Dictionary) -> bool: return String(o.label).begins_with("더 털기"))
		_check(win.spent_site("w_t1") and more == (kind == "bandit"), "%s: 이기면 끝난 칸%s" % [kind, " · 그 밤 「더 털기」는 됨" if more else ""])
		var back: int = 0
		for seed in range(20):
			var next: NightMapLogic = _night(7)
			next.flags = win.flags.duplicate()
			next.rng.seed = seed
			next.suspicion_stage = 3  # 감시 · 수배: 교회 핀도 끝난 칸엔 안 놓임
			next.place_pins()
			back += 1 if next.pins.has("w_t1") else 0
		_check(back == 0, "%s: 다음 밤 (시드 20) 핀 없음 (%d)" % [kind, back])
		var lose: NightMapLogic = _night(6)
		lose.night_length = 99999
		lose.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		lose.pins = {"w_t1": _pin(kind, "w_t1", fights)}
		lose.move_to("w_t1")
		lose.resolve_battle(BattleOutcome.Result.DEFEAT)
		_check(not lose.spent_site("w_t1"), "%s: 지면 안 끝남" % kind)
	# 끝난 사냥터에 놓인 이야기 · 군대 핀: 자동 이동이 그냥 지나치지 않고, 들어가면 싸움
	for kind: String in ["baron", "siege", "reclaim", "beast"]:
		var night: NightMapLogic = _night(7)
		night.night_length = 99999
		night.flags = {"held:w_t1": "beast", "held:w_t2": "beast", "seen:w_t1": true, "seen:w_t2": true, "seen:w_t3": true}
		var pin: Dictionary = _pin(kind, "w_t2", ["wolf"])
		if kind == "beast":  # 동료 구출
			pin.title = "구하기"
			pin.oath_rescue = "h_brann"
		night.pins = {"w_t2": pin}
		var stops: Array = night.auto_route("w_t3").stops
		_check(stops.size() == 1 and night._auto_stop_site("w_t2"), "끝난 사냥터의 %s 핀: 자동 이동이 멈출 칸으로 셈 %s" % [kind, stops])
		night.auto_step("w_t1", false)
		var why: String = night.auto_step("w_t2", false)
		_check(night.site == "w_t2" and why == "전투", "%s: 들어가면 싸움 (약한 무리면 즉결 창)" % kind)
	# 옛 저장
	var old: NightMapLogic = _night(7)
	old.flags = {"held:w_t1": "beast", "held:w_t2": "bandit", "held:w_t3": "beast", "held:w_t4": "ruin"}
	old.pins = {"w_t1": _pin("beast", "w_t1", ["wolf"]), "w_t2": _pin("bandit", "w_t2", ["bandit", "bandit", "bandit"]), "w_t3": _pin("reclaim", "w_t3", ["wolf"]), "w_t4": _pin("ruin", "w_t4", ["wolf"])}
	old.pins.w_t2.index = 1
	old.pins.w_t4.event_battle = true
	var load_back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())), load("res://data/field/rules.tres"))
	_check(load_back.pin_at("w_t1").is_empty() and load_back.spent_site("w_t1") and load_back.pin_tooltip("w_t1").contains(NightMapLogic.SPENT_LINE), "밤 중간 저장의 반복 사냥 핀은 사라지고 회색 ✓")
	_check(load_back.pins.has("w_t2") and load_back.pins.has("w_t3") and load_back.pins.has("w_t4"), "「더 털기」 중 · 되찾기 · 글에서 난 전투 핀은 남음")


## C-154: 연구 재료 — 그 영지 자리에서 이긴 전투마다 그 영지 재료 (서 힘줄 · 동 쪽지 · 남 경전 · 북 껍질)
## C-306: 보상을 한 번 받은 이벤트 칸 · 잔가지 끝은 1막 내내 끝 (flags "used:<자리>")
func _test_spent_sites() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.rules.small_chance = "gather:1"
	night.pins = {"w_t1": _pin("gather", "w_t1"), "w_t2": _pin("beast", "w_t2", ["wolf"])}
	night.move_to("w_t1")
	var picks: Array[Dictionary] = night.pin_options().filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("gather:"))
	night.act(String(picks[0].id))
	_check(night.flags.has("used:w_t1") and night.spent_site("w_t1"), "채집 하나를 캠 → 끝난 칸 (used)")
	_check(night.hover_lines("w_t1")[0].contains(NightMapLogic.SPENT_LINE) and night.pin_tooltip("w_t1").contains(NightMapLogic.SPENT_LINE), "올리면 「%s」" % NightMapLogic.SPENT_LINE)
	night.move_to("w_t2")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.held_hunt("w_t2") == "beast" and night.spent_site("w_t2"), "이긴 사냥터도 끝난 칸 (C-323)")
	var loot: Dictionary = night.loot.duplicate()
	var m: int = night.minutes
	night.move_to("w_t1")
	_check(night.site == "w_t1" and night.loot == loot and not night.is_waiting_battle() and night.minutes - m == 15, "끝난 칸에 다시 도착: 작은 일 없음 · 시계만 (지나온 길 15분)")
	night.move_to("w_t2")
	_check(night.site == "w_t2", "끝난 칸을 지나 그 너머로")
	# 다음 밤: 그 자리에 새 핀 없음 · 이긴 사냥터도 · 자동 이동으로 지나감
	var hunts: int = 0
	var filled: int = 0
	for seed in range(20):
		var next: NightMapLogic = _night(7)
		next.flags = night.flags.duplicate()
		next.rng.seed = seed
		next.place_pins()
		filled += 1 if next.pins.has("w_t1") else 0
		hunts += 1 if next.pins.has("w_t2") else 0
	_check(filled == 0, "다음 밤 (시드 20): 끝난 칸에 새 핀 없음 (%d)" % filled)
	_check(hunts == 0, "다음 밤 (시드 20): 이긴 사냥터에 다시 놓인 핀 없음 (%d)" % hunts)
	var auto: NightMapLogic = _night(7)
	auto.night_length = 99999
	auto.rules.small_chance = "gather:1"
	auto.flags = night.flags.duplicate()
	auto.pins.clear()
	for k in range(1, 4):
		auto.flags["seen:w_t%d" % k] = true
	var route: Dictionary = auto.auto_route("w_t2")
	_check(route.path == ["castle", "w_t1", "w_t2"] and (route.stops as Array).is_empty(), "자동 이동: 끝난 칸을 지나는 길 (%s)" % str(route.path))
	auto.auto_step("w_t1", false)
	_check(auto.loot.is_empty(), "자동 이동으로 지나가도 작은 일 없음")
	auto.auto_step("w_t2", true)
	_check(auto.site == "w_t2", "자동 이동으로 그 너머 칸에 도착")
	# 중단 저장 → 이어하기
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(back.spent_site("w_t1") and back.spent_site("w_t2"), "중단 저장 뒤에도 끝난 칸")
	# 보상을 안 받고 떠남: 안 끝남
	var skip: NightMapLogic = _night(6)
	skip.pins = {"w_t1": _pin("gather", "w_t1")}
	skip.move_to("w_t1")
	skip.act("pass")
	_check(not skip.flags.has("used:w_t1") and not skip.spent_site("w_t1"), "[지나간다]: 안 끝남")
	var refill: int = 0
	for seed in range(20):
		var next: NightMapLogic = _night(7)
		next.flags = skip.flags.duplicate()
		next.rng.seed = seed
		next.place_pins()
		refill += 1 if next.pins.has("w_t1") else 0
	_check(refill > 0, "[지나간다]를 누른 칸은 다음 밤 새 핀이 놓일 수 있음 (%d/20)" % refill)
	var spring: NightMapLogic = _night(6)
	spring.pins = {"w_t1": _pin("spring", "w_t1")}
	spring.move_to("w_t1")
	spring.act("leave")
	_check(not spring.flags.has("used:w_t1"), "[떠나기]: 안 끝남")
	var drink: NightMapLogic = _night(6)
	drink.pins = {"w_t1": _pin("spring", "w_t1")}
	drink.move_to("w_t1")
	drink.act("spring")
	_check(drink.flags.has("used:w_t1"), "샘물을 마심: 끝")
	# 글 이벤트: 피 · 금화 · 영지민 · 포로를 준 선택만
	var sip: NightMapLogic = _night(6)
	sip.pins = {"w_t1": _pin("traveler", "w_t1", [], 1, "traveler")}
	sip.move_to("w_t1")
	sip.act("choice:1")
	_check(sip.flags.has("used:w_t1"), "나그네 「조금만」: 끝")
	var free: NightMapLogic = _night(6)
	free.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	free.move_to("w_t1")
	free.act("choice:2")
	_check(not free.flags.has("used:w_t1") and free.pin_here().is_empty(), "부상당한 도적 「놓아준다」: 안 끝남 (그 밤만 끝낸 핀)")
	var jail: NightMapLogic = _night(6)
	jail.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	jail.move_to("w_t1")
	jail.act("choice:0")
	_check(jail.flags.has("used:w_t1") and jail.captives.size() == 1, "부상당한 도적 「포로로」: 끝")
	# 성 · 다른 역할 자리 · 잔가지 끝 (길 끝 보상이 아닌 핀)은 안 적음
	var guard: NightMapLogic = _night(6)
	guard._use_up("castle")
	guard._use_up("w_tw2_1")
	_check(not guard.flags.has("used:castle") and not guard.flags.has("used:w_tw2_1"), "성 · 잔가지 끝의 다른 핀은 끝난 칸으로 안 적음")


func _test_research_loot() -> void:
	var night: NightMapLogic = _night(6)
	night.site = "w_t2"
	night.pins = {}
	night.add_magic_loot(["wolf"])
	_check(int(night.loot.get("beast_sinew", 0)) == 1, "서 줄기 칸 전투 → 짐승 힘줄 1")
	night.site = "w_tw8_1"
	night.add_magic_loot(["wolf"])
	_check(int(night.loot.get("beast_sinew", 0)) == 3, "서 잔가지 칸 → +2 (기본 1 + 잔가지 1)")
	night.site = "w_t5"
	night.pins = {"w_t5": _pin("boss", "w_t5")}
	night.add_magic_loot(["ash_fang"])
	_check(int(night.loot.get("beast_sinew", 0)) == 6, "강한 몹 → 3")
	night.pins = {}
	night.site = "n_tw8_1"
	night.add_magic_loot(["ore_beast"])
	_check(int(night.loot.get("ore_husk", 0)) >= 2, "북 갱도 칸 → 광물 껍질 +1 (%d)" % int(night.loot.get("ore_husk", 0)))
	night.site = "s_tw8_3"
	night.add_magic_loot(["ghoul"])
	_check(int(night.loot.get("faded_scripture", 0)) >= 2, "남 지하 묘소 층 → 빛바랜 경전 +1")
	night.site = "e_t2"
	night.add_magic_loot(["bandit"])
	_check(int(night.loot.get("ledger_scrap", 0)) == 1, "동 → 장부 쪽지")
	var crosses: Array = night.map.sites.filter(func(s: Dictionary) -> bool: return String(s.get("kind", "")) == "cross")
	var before: int = night.loot.size()
	if not crosses.is_empty():
		night.site = String(crosses[0].id)
		var total: int = 0
		for k in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			total += int(night.loot.get(k, 0))
		night.add_magic_loot(["wolf"])
		var after: int = 0
		for k in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			after += int(night.loot.get(k, 0))
		_check(after == total, "교차 마을 · 영지 사이 길은 연구 재료 없음")
	_check(before > 0 and TerritoryLogic.resource_name("beast_sinew") == "짐승 힘줄" and Logistics.STORED.has("ore_husk"), "이름 · 상한 있는 재고 자원")


## C-318: 재료 12가지의 얻는 칸 — 안개 · 끝난 칸은 없고, 영지가 맞고, 이긴 사냥터는 없고, 강한 몹은 「잘 나오는 칸」, 주사위 · 핀은 그대로
func _test_material_sites() -> void:
	var dirs: Dictionary = (load("res://scripts/territory/territory_rules.gd").new()).material_dir
	var realms: Dictionary = {"서": "west", "동": "east", "남": "south", "북": "north"}
	var night: NightMapLogic = _night(6)
	for at: String in ["w_t1", "w_t2", "w_t3", "w_t4", "w_t5", "e_t1", "e_t2", "s_t1", "s_t2", "n_t1", "n_t2"]:
		night.flags["seen:" + at] = true
	night.flags["held:w_t1"] = "beast"
	night.flags["held:w_t2"] = "road"
	night.flags["used:w_t3"] = true
	night.flags["held:e_t1"] = "bandit"
	night.place_known_pins()
	var pins: String = JSON.stringify(night.pins)
	var dice: int = night.rng.state
	var fog: int = 0
	var spent: int = 0
	var astray: Array[String] = []
	var stable: bool = true
	for mat: String in dirs:
		var found: Dictionary = night.material_sites(mat)
		stable = stable and found == night.material_sites(mat)
		for at: String in found:
			fog += 0 if night.site_visible(at) else 1
			spent += 1 if night.spent_site(at) else 0
			if mat in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "soul_ash", "mana_ore", "rune_stone"] and night.site_realm(at) != realms[dirs[mat]]:
				astray.append("%s:%s" % [mat, at])
			if night.material_amount(mat, at) <= 0 or night.material_note(mat, at) == "":
				astray.append("%s:%s 수 없음" % [mat, at])
	_check(dirs.size() == 12 and fog == 0 and spent == 0, "재료 %d가지: 안개 속 칸 %d · 끝난 칸 %d" % [dirs.size(), fog, spent])
	_check(astray.is_empty(), "영지가 맞고 수가 있음 %s" % [astray])
	_check(stable and night.rng.state == dice and JSON.stringify(night.pins) == pins, "두 번 불러도 같고 주사위 · 핀 그대로")
	var sinew: Dictionary = night.material_sites("beast_sinew")
	_check(not sinew.has("w_t1") and not sinew.has("w_t2") and not sinew.has("w_t3") and sinew.get("w_t4", "") == "maybe", "짐승 힘줄: 이긴 사냥터 · 확보한 길 · 끝난 칸은 없음 · 빈 칸 = 나올 수 있음")
	_check(sinew.get("w_t5", "") == "sure" and night.material_amount("beast_sinew", "w_t5") == 3, "열린 강한 몹 = 잘 나오는 칸 3")
	_check(not night.material_sites("alch_oil").has("e_t1"), "연금 기름: 이긴 도적 야영지엔 없음")
	# 강한 몹을 다 잡아 「잘 나오는 칸」이 없는 날: 점선 고리 (나올 수 있는 칸)는 남음 (C-323)
	var weak: NightMapLogic = _night(6)
	weak.flags = night.flags.duplicate()
	weak.flags["slain:w_t5"] = true
	weak.place_known_pins()
	var dotted: Dictionary = weak.material_sites("beast_sinew")
	_check(not dotted.is_empty() and dotted.values().all(func(g: String) -> bool: return g == "maybe"), "잘 나오는 칸이 없어도 나올 수 있는 칸은 나옴 (%d칸)" % dotted.size())
	_check(night.material_note("moon_herb", "w_t4") == "채집이 나오면 2", "월광초: 서쪽 채집 칸 (%s)" % night.material_note("moon_herb", "w_t4"))
	_check(night.material_sites("votive_wax").get("s_t5", "") == "" and not night.material_sites("votive_wax").is_empty(), "안개 속 강한 몹은 아이콘이 보여도 뺌 · 봉헌 촛농은 순례길 어귀 (사제)")
	# 서쪽 줄기 5칸만 밝힌 때: 깊은 재료는 아직 없음 → 화살표 자리
	var early: NightMapLogic = _night(3)
	for i in range(1, 6):
		early.flags["seen:w_t%d" % i] = true
	early.place_known_pins()
	for mat: String in ["moon_fang", "mana_ore"]:  # 영혼 재 · 룬 돌은 이제 남 · 북 첫 칸 채집에서도 (C-320)
		_check(early.material_sites(mat).is_empty(), "서 5칸까지: %s는 보이는 칸에 없음 %s" % [TerritoryLogic.resource_name(mat), early.material_sites(mat)])
	for mat: String in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
		_check(not early.material_sites(mat).is_empty(), "서 5칸까지: %s %d칸" % [TerritoryLogic.resource_name(mat), early.material_sites(mat).size()])
	_check(early.farthest_trunk("west") == "w_t6", "가장 멀리 밝힌 서쪽 줄기 칸 (%s)" % early.farthest_trunk("west"))
	# 다 밝히면 재료마다 하나는 있고, 정해진 적이 있는 강한 몹은 그 수만큼
	var all: NightMapLogic = _night(20)
	all.no_fog = true
	for realm: String in realms.values():
		for i in 3:
			all.flags["clue:%s:%d" % [realm, i + 1]] = true
	all.place_known_pins()
	for mat: String in dirs:
		var found: Dictionary = all.material_sites(mat)
		_check(not found.is_empty(), "다 밝힌 지도: %s — 잘 %d · 나올 수 %d" % [TerritoryLogic.resource_name(mat), found.values().count("sure"), found.values().count("maybe")])
	_check(all.material_sites("moon_fang").get("w_t17", "") == "sure" and all.material_amount("votive_wax", "s_t5") == 2, "달의 늑대 곁 정찰병 = 달의 송곳니 · 은도끼 수도사 둘 = 봉헌 촛농 2")
	# 마우스 상자 숫자 = 실제로 이겼을 때 얻는 수
	var won: NightMapLogic = _night(6)
	won.flags = all.flags
	won.no_fog = true
	var wrong: Array[String] = []
	for mat: String in ["beast_sinew", "faded_scripture", "ore_husk", "soul_ash", "rune_stone"]:
		for at: String in won.material_sites(mat):
			if won._site_fight(at).get("grade", "") == "" or not won.material_note(mat, at).contains("싸"):
				continue
			won.site = at
			won.loot = {}
			won.pins = {at: _pin("boss", at)} if won.site_role(at) in ["elite", "gate", "core"] else {}
			won.add_magic_loot([])
			won._magic_site_bonus(at)  # 핀을 끝내면 붙는 잔가지 몫
			var real: int = int(won.loot.get(mat, 0))
			won.pins = {}
			if real != won.material_amount(mat, at):
				wrong.append("%s:%s %d≠%d" % [mat, at, won.material_amount(mat, at), real])
	_check(wrong.is_empty(), "마우스 상자 수 = 실제 전리품 %s" % [wrong.slice(0, 5)])


## C-112 ②: 마법 재료를 밤에 얻는 곳
func _test_magic_loot() -> void:
	var night: NightMapLogic = _night(6)
	night.site = "w_t2"
	_check(night.gather_list().has("moon_herb:2") and not night.gather_list().has("mana_ore:2"), "서쪽 채집: 월광초 선택지")
	_check(night.gather_amount("moon_herb", 2) == 2, "월광초는 늘 같은 양 (C-118: 달 주기 없음)")
	night.site = "n_tw8_1"
	_check(night.gather_list().has("mana_ore:2") and night.gather_amount("mana_ore", 2) == 4, "갱도 채집: 마석 원석 (갱도 ×2)")
	var crystal: Array = night.map.sites.filter(func(s: Dictionary) -> bool: return bool(s.get("crystal", false)))
	night.site = String(crystal[0].id)
	_check(not crystal.is_empty() and night.gather_amount("mana_ore", 2) == 6 and String(crystal[0].name).contains("수정 동굴"), "수정 동굴 (북 3칸 잔가지 끝): 마석 원석 ×3")
	night.site = "w_t9"
	night.add_magic_loot(["spider", "spider", "wolf"])
	_check(int(night.loot.get("shadow_silk", 0)) == 2, "거미 2마리 → 그림자 비단 2")
	night.site = "s_tw8_3"
	night.add_magic_loot(["ghoul"])
	_check(int(night.loot.get("soul_ash", 0)) == 5, "지하 묘소 3층 전투 → 영혼 재 2 × 2.25 = 5 (%d)" % int(night.loot.get("soul_ash", 0)))
	night.site = "n_t9"
	night.add_magic_loot(["dwarf_shield"])
	_check(int(night.loot.get("rune_stone", 0)) == 1, "드워프 칸 전투 → 룬 돌 1")
	var silk: int = int(night.loot.get("shadow_silk", 0))
	night._magic_site_bonus("w_tw8_1")
	night._magic_site_bonus("w_t9")
	_check(int(night.loot.get("shadow_silk", 0)) == silk + 2, "짙은 숲 잔가지 칸의 핀을 끝내면 그림자 비단 +2 (줄기 칸은 아님)")
	night.rules.small_chance = "gather:100"
	night.rules.small_magic_chance = 100
	night.site = "w_t3"
	var before: int = int(night.loot.get("moon_herb", 0))
	night._small_gather()
	_check(int(night.loot.get("moon_herb", 0)) > before, "작은 채집에 그 영지 마법 재료가 섞임 (서 = 월광초)")


## C-112 ③: 마구간 → 마차 두 칸 (가운데 칸은 그냥 지나감 · 시간은 두 길 합 · 지하 묘소는 안 됨)
func _test_wagon() -> void:
	var night: NightMapLogic = _night(6, ["lord"], 22 * 60)
	night.place_pins()
	night.flags["seen:w_t1"] = true
	_check(not night.can_move("w_t2") and night.two_step_mid("w_t2") == "", "마차가 없으면 두 칸은 못 감")
	night.wagon = true
	_check(night.two_step_mid("w_t2") == "w_t1" and night.two_step_minutes("w_t2") == 60 and night.can_move("w_t2"), "마차: 성 → (서 1칸) → 서 2칸 1시간")
	_check(night.wagon_targets().has("w_t2") and not night.wagon_targets().has("w_t1"), "두 칸 자리가 밝게 (이웃은 한 칸 그대로)")
	var middle: Dictionary = _pin("beast", "w_t1", ["wolf|wolf"], 2)
	night.pins["w_t1"] = middle
	var asked: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.pins.erase("w_t2")
	night.move_to("w_t2")
	_check(night.site == "w_t2" and night.minutes == 60 and asked.is_empty() and not bool(middle.done) and night.site_seen("w_t1"), "가운데 칸 핀은 안 일어나고 두 칸째 도착 (60분)")
	_check(NightMapLogic.from_dict(night.to_dict(), night.rules).wagon, "중단 저장에도 마차")
	var south: NightMapLogic = _night(10)
	south.wagon = true
	_stand(south, "s_t7")
	south.flags["seen:s_t8"] = true
	_check(south.two_step_mid("s_tw8_1") == "" and south.two_step_mid("s_t9") == "s_t8", "지하 묘소 (남 잔가지)는 두 칸으로 못 감 (층 차례)")


## C-112 ⑤: 마을 빼 오기 → 적대 (가게 닫힘 · 습격 · 점령) → 점령 3전 → 내 마을 (값 ×1.5 · 다 열림 · 공물 · 포탈 거점)
func _test_village() -> void:
	var night: NightMapLogic = _night(16)
	night.dwarf_favor = 40
	night.pins[DWARF] = night._make_pin("abduct", DWARF, [])
	night.site = DWARF
	night.loot = {"gold": 100}
	_check(night.village_id(DWARF) == "dwarf_village" and night.village_site("dwarf_village") == DWARF and night.village_id("w_t14") == "", "드워프 교역 마을 = 북 거점 ① (7칸) 자리")
	var v := VillageLogic.new(night, night.village_data(DWARF))
	_check(v.is_open(v.data.building("market")) and not v.is_open(v.data.building("smith")), "호감 40: 시장 열림 · 대장장이 (50) 닫힘")
	var opened: Array[String] = []
	night.village_opened.connect(func(at: String) -> void: opened.append(at))
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids.has("base_info") and not ids.has("rest") and not night.base_open(DWARF), "마을 거점: 포탈은 닫힘 (마을 안에서 선물 · 의뢰)")
	night.act("enter_village")
	_check(opened == [DWARF], "[마을로 들어간다] → 마을 화면")
	v.act("elder_hall", "gift:gold")
	ids = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(night.base_open(DWARF) and ids.has("rest") and ids.has("end_night"), "장로 회관에 선물 → 거점 포탈 열림 (쉬기 · 밤 끝)")
	v.act("tavern", "rumor")
	_check(night.minutes == night.rules.village_rumor_minutes and not v.options("tavern")[0].enabled, "주점 소문 +10분 · 밤마다 하나")
	night.act("charm")
	ids = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(v.hostile() and ids.has("occupy") and ids.has("raid") and not ids.has("enter_village") and not night.base_open(DWARF), "빼 오기 → 적대: 핀은 습격 · 점령 · 지나간다 · 포탈 닫힘")
	_check(not v.is_open(v.data.building("elder_hall")) and not v.is_open(v.data.building("market")), "적대: 가게 · 대화 전부 닫힘")
	var raid: Dictionary = night.pin_options().filter(func(o: Dictionary) -> bool: return o.id == "raid")[0]
	_check(not raid.enabled, "같은 밤엔 다시 습격 못 함 (3일마다)")
	var asked: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	var rage_before: int = night.rage_gain
	night.act("occupy")
	for i in 3:
		if i > 0:
			night.act("fight")
		night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(asked.size() == 3 and v.occupied() and not v.hostile() and night.rage_gain - rage_before == night.rules.rage_occupy, "점령 전투 3번 이기면 내 마을 · 분노 +40 (전투 %d번)" % asked.size())
	_check(v.is_open(v.data.building("rune_room")) and night.pin_options().any(func(o: Dictionary) -> bool: return o.id == "enter_village") and night.base_open(DWARF), "내 마을: 건물이 다 열림 · 다시 들어갈 수 있음 · 포탈 열림")
	var steel: Array = v.options("market").filter(func(o: Dictionary) -> bool: return o.id == "buy:steel")
	_check(not steel.is_empty() and String(steel[0].label).contains("금화 12"), "내 마을 값 ×1.5 (강철 8 → 12)")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.field_flags["occupied:dwarf_village"] = true
	var steel_before: int = run.territory.available("steel")
	var notes: Array[String] = []
	run._village_tribute(notes)
	_check(run.territory.available("steel") == steel_before + 5 and notes.size() == 1, "새벽 공물: 강철 5 · 마석 원석 2 (%s)" % [notes])
	_check(run.deploy_options().any(func(o: Dictionary) -> bool: return o.id == DWARF), "점령한 마을 = 출전 위치")


## C-112 ⑥: 늑대인간 부락 · 고블린 땅굴 시장 · 망령 수도원 — 지도 자리 · 호감 · 가게 · 의뢰 · 의식 · 도박 · 종 · 습격
func _test_villages_more() -> void:
	var night: NightMapLogic = _night(16)
	for id: String in ["wolf_village", "goblin_market", "wraith_abbey"]:
		var data: VillageData = night.village_data(id)
		_check(night.village_site(id) != "" and data != null and data.buildings.size() >= 4 and data.occupy_battles.size() == 3 and not night.map.site(String(data.quest.site)).is_empty(), "%s: 거점 자리 · 데이터 · 건물 · 점령 전투 3 · 의뢰 자리" % id)
		var ok_enemies: bool = true
		for group: String in data.occupy_battles + [data.raid_battle]:
			for e: String in group.split("|"):
				if not ResourceLoader.exists("res://data/enemies/%s.tres" % e):
					ok_enemies = false
		_check(ok_enemies, "%s: 전투 적이 다 있음" % id)
	night.site = WOLF
	night.loot = {"meat": 3, "gold": 100}
	night.pins[WOLF] = night._make_pin("abduct", WOLF, [])
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids.has("enter_village") and ids.has("force") and not ids.has("charm") and night.rage_of(night.pins[WOLF]) == 0, "늑대인간 부락 핀: 들어가기 · 습격 (매혹 없음 · 드워프 분노 없음)")
	var wolf := VillageLogic.new(night, night.village_data(WOLF))
	_check(wolf.favor() == 20 and not wolf.is_open(wolf.data.building("trade_fire")), "호감 20에서 시작 · 교역 모닥불 (30) 닫힘")
	wolf.act("chief_tent", "gift:meat")
	_check(wolf.favor() == 30 and wolf.is_open(wolf.data.building("trade_fire")) and int(night.loot.get("meat", 0)) == 0 and night.base_open(WOLF), "고기 3 선물 → 호감 30 · 모닥불 열림 · 거점 포탈 열림")
	wolf.act("shaman_hut", "rumor")
	_check(night.flags.has("heard:moon_gate") and night.site_visible("h_moon_gate") == night.site_visible("w_b2_2_w2") and night.pins.has("h_moon_gate"), "주술사 소문 → 달의 문 단서 (숨은 칸이 드러남 · 지키는 무리)")
	var quest: Array = wolf.options("chief_tent").filter(func(o: Dictionary) -> bool: return o.id == "quest")
	_check(not quest.is_empty() and quest[0].enabled, "호감 30: 사냥 의뢰")
	wolf.act("chief_tent", "quest")
	var qsite: String = String(wolf.data.quest.site)
	_check(night.pins.has(qsite) and night.pins[qsite].has("village_quest") and night.pins[qsite].kind == "village_task", "부탁 → 그 자리에 부탁 핀")
	night.flags["favor:wolf_village"] = 70
	night.blood_pool = 50
	wolf.act("moon_rite", "moon_rite")
	_check(int(night.flags.get("wolf_peace_until", -1)) == 16 + night.rules.moon_rite_days, "달 의식 (아무 밤): 피 20 → 7일 동안 늑대 무리 없음")
	night._place_wolfpack([])
	_check(not night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "의식 뒤엔 늑대 무리가 안 나옴")

	var gob: NightMapLogic = _night(16)
	gob.site = GOBLIN
	gob.loot = {"gold": 200, "moon_fang": 1}
	gob.flags["favor:goblin_market"] = 50
	var g := VillageLogic.new(gob, gob.village_data(GOBLIN))
	_check(g.junk.size() == 3 and g.options("junk_stall").size() == 6, "잡동사니 노점: 물건 3개 (사기 · 깎기)")
	g.act("junk_stall", "junk:0")
	_check(not g.options("junk_stall")[0].enabled, "산 물건은 「팔렸다」")
	var fang: Array = g.options("fence").filter(func(o: Dictionary) -> bool: return o.id == "fence:moon_fang")
	_check(not fang.is_empty() and g.fence_price("moon_fang") > 0, "장물아비: 달의 송곳니를 상점보다 비싸게 (%d)" % g.fence_price("moon_fang"))
	g.act("map_seller", "buy_map")
	_check(gob.flags.has("map:goblin_den"), "지도 장수: 금화 100 → 고블린 비밀 굴 지도")

	var ab: NightMapLogic = _night(16)
	ab.site = ABBEY
	ab.flags["favor:wraith_abbey"] = 70
	var w := VillageLogic.new(ab, ab.village_data(ABBEY))
	w.act("bell_tower", "bell")
	_check(ab.suspicion_cut == ab.rules.bell_suspicion and not w.options("bell_tower")[0].enabled, "망령의 종: 내일 의심 −3 · 하룻밤 1번")
	w.act("abbot_room", "abbot")
	_check(ab.specials.any(func(s: Dictionary) -> bool: return s.get("id", "") == "portal"), "옛 부원장의 방: 불안정한 포탈 설계도")
	ab._village_quest_done("wraith_abbey")
	_check(ab.flags.has("heard:saint_tomb") and ab.village_favor("wraith_abbey") == 90 and ab.base_open(ABBEY), "죽은 자의 소원을 마침 → 호감 +20 · 성자의 묘 단서 · 거점 포탈 열림")
	ab.site = "s_t9"
	ab._village_fight_favor({"kind": "church"})
	_check(ab.village_favor(ABBEY) == 92 and ab.village_favor("wraith_abbey") == 92, "교회와 싸우면 망령 호감 +2 (자리 · 마을 id 어느 쪽으로 물어도)")

	var raid: NightMapLogic = _night(16)
	raid.site = GOBLIN
	raid.pins[GOBLIN] = raid._make_pin("abduct", GOBLIN, [])
	raid.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	raid.act("force")
	raid.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(raid.village_hostile(GOBLIN) and raid.flags.has("hostile:goblin_market") and int(raid.loot.get("gold", 0)) >= 60 and raid.specials.all(func(s: Dictionary) -> bool: return s.type != "dwarf_residents") and not raid.pin_here().is_empty(), "고블린 시장 습격: 적대 · 금화 · 연금 기름 (드워프 영지민 아님) · 마을 핀은 남음")


## C-322 ①: 네 마을 모두 입구 → 모든 문까지 길이 이어짐 · 건물이 안 겹침 · 걷는 칸에 안 걸침 · 이름이 한 가지
func _test_village_maps() -> void:
	var night: NightMapLogic = _night(16)
	for id: String in NightMapLogic.VILLAGES:
		var data: VillageData = night.village_data(id)
		var shape: bool = data.rows.size() == data.size.y and data.rows.all(func(row: String) -> bool: return row.length() == data.size.x)
		var overlap: bool = false
		for i in data.buildings.size():
			for j in i:
				overlap = overlap or Rect2i(data.buildings[i].cell, data.buildings[i].size).intersects(Rect2i(data.buildings[j].cell, data.buildings[j].size))
		_check(shape and not overlap, "%s: 칸 지도 %s · 건물이 안 겹침" % [data.display_name, data.size])
		var cut: PackedStringArray = []
		for result: String in [""] + (data.quest.get("choices", []) + data.quest.get("after", []) + data.quest.get("dawn", [])).map(func(c: Dictionary) -> String: return String(c.id)):  # 마을에 남는 것이 길을 막지 않나
			var grid: AStarGrid2D = data.grid(VillageData.prop_cells(data.props_for(result)))
			var spots: Array = data.buildings.duplicate()
			if not data.fire_spot().is_empty():
				spots.append(data.fire_spot())
			for b: Dictionary in spots:
				if grid.is_point_solid(data.door(b)) or grid.get_id_path(data.entry, data.door(b)).is_empty():
					cut.append("%s %s" % [result, b.name])
		_check(cut.is_empty(), "%s: 입구에서 모든 문까지 길이 이어짐 %s" % [data.display_name, cut])
		_check(String(night.map.site(night.village_site(id)).name) == data.display_name, "지도 이름 = 마을 이름 (%s)" % data.display_name)
		_check(data.stage_names.size() == 4 and data.stage_name(29) == data.stage_names[0] and data.stage_name(30) == data.stage_names[1] and data.stage_name(70) == data.stage_names[3] and data.first_text != "" and data.first_sebas != "", "호감 이름 넷 · 처음 글")
		for b in data.buildings:
			if not ResourceLoader.exists("res://assets/pixel/village/%s.png" % b.id):
				_check(false, "그림 없음: %s" % b.id)


## C-322 ②: 냄새 쫓기 (답이 꼭 하나 · 밤에 한 번 · 이기면 포탈 · 내 마을 · 적대) · 맞바꿈 · 달맞이 시각 · 길잡이 늑대 · 저장
func _test_wolf_village() -> void:
	var rng := RandomNumberGenerator.new()
	var data: VillageData = load(NightMapLogic.VILLAGES.wolf_village)
	var bad: int = 0
	for i in 1000:
		rng.seed = i
		var beast: Dictionary = data.play_data.beasts[i % 4]
		var forks: Array[Dictionary] = VillageTrail.trail_forks(beast, rng)
		for f in forks.size():
			var same: int = 0
			for p: Dictionary in forks[f].prints:
				same += 1 if VillageTrail.look_same(p, beast, VillageTrail.TRAIL_SEEN[f]) else 0
			if same != 1 or forks[f].prints.size() != 3 or not VillageTrail.look_same(forks[f].prints[int(forks[f].answer)], beast, VillageTrail.TRAIL_SEEN[2]):
				bad += 1
	_check(bad == 0, "냄새 쫓기: 씨앗 1,000개에서 갈림마다 답이 꼭 하나 (어긋남 %d)" % bad)
	for hits in 4:
		var n: NightMapLogic = _wolf_night({})
		var v := VillageLogic.new(n, n.village_data(WOLF))
		var play := VillagePlay.make(v)
		play.begin()
		for i in 3:
			var answer: int = int(play.forks[i].answer)
			play.pick(answer if i < hits else (answer + 1) % 3)
		_check(play.over and play.hits == hits and n.minutes == 20 and v.favor() == 20 + [0, 0, 5, 10][hits] and int(n.loot.get("meat", 0)) == [0, 2, 4, 6][hits] and int(n.loot.get("hide", 0)) == [0, 0, 1, 3][hits] and n.base_open(WOLF) == (hits >= 2), "%d번 맞힘: 고기 · 가죽 · 호감 · 포탈 (2번부터 이긴 것)" % hits)
		_check(not VillagePlay.make(v).begin() and not v.options("trail_head")[0].enabled, "밤에 한 번")
	var quit: NightMapLogic = _wolf_night({})
	var qp := VillagePlay.make(VillageLogic.new(quit, quit.village_data(WOLF)))
	qp.begin()
	qp.pick(int(qp.forks[0].answer))
	qp.quit()
	_check(not bool(qp.result.won) and quit.loot.is_empty() and not quit.base_open(WOLF) and quit.flags.has("played:wolf_village:16"), "그만두면 진 것")
	var mine: NightMapLogic = _wolf_night({"meat": 12})
	mine.flags["occupied:wolf_village"] = true
	var mv := VillageLogic.new(mine, mine.village_data(WOLF))
	var mp := VillagePlay.make(mv)
	mp.begin()
	for i in 3:
		mp.pick(int(mp.forks[i].answer))
	_check(mv.favor() == 20 and int(mine.loot.meat) == 18, "내 마을: 얻는 것은 같고 호감은 그대로")
	mv.act("trade_fire", "barter:0")
	_check(int(mine.loot.meat) == 12 and int(mine.loot.moon_herb) == 1, "내 마을 맞바꿈: 내는 수 ×1.5 (4 → 6)")
	var foe: NightMapLogic = _wolf_night({})
	foe.flags["hostile:wolf_village"] = true
	var fv := VillageLogic.new(foe, foe.village_data(WOLF))
	_check(not VillagePlay.make(fv).begin() and fv.options("trail_head")[0].id == "closed", "적대면 놀이도 닫힘")

	var night: NightMapLogic = _wolf_night({"meat": 40, "gold": 500})
	night.flags["favor:wolf_village"] = 50
	var v := VillageLogic.new(night, night.village_data(WOLF))
	_check(v.options("trade_fire").all(func(o: Dictionary) -> bool: return String(o.id).begins_with("barter:")), "교역 모닥불: 금화로 사고팔기 없음")
	for i in 4:
		v.act("trade_fire", "barter:0")
	_check(int(night.loot.moon_herb) == 3 and int(night.loot.meat) == 28 and int(night.loot.gold) == 500, "고기 4 → 월광초 1, 밤마다 3번")
	for c: Array in [[23 * 60 + 59, false], [24 * 60, true], [26 * 60 - 1, true], [26 * 60, false]]:
		night.minutes = int(c[0]) - night.start_clock
		_check(bool(v.options("bonfire")[0].enabled) == bool(c[1]), "달맞이 %02d:%02d %s" % [int(c[0]) / 60 % 24, int(c[0]) % 60, "열림" if c[1] else "닫힘"])
	night.minutes = 24 * 60 - night.start_clock
	var heal: int = night.party_heal_pct
	var howl: String = v.act("bonfire", "howl")
	_check(night.party_heal_pct == heal + 20 and howl.contains("아우") and not v.options("bonfire")[0].enabled, "함께 운다: 파티 HP +20% · 밤에 한 번")
	var low: NightMapLogic = _wolf_night({})
	low.minutes = 24 * 60 - low.start_clock
	_check(not VillageLogic.new(low, low.village_data(WOLF)).options("bonfire")[0].enabled, "달맞이는 호감 30부터")

	var before: int = night.visible_sites().size()
	night.pins["w_t9"] = night._make_pin("wolfpack", "w_t9", [])
	v.act("hunter_tent", "guide_wolf")
	_check(night.sight_of("w_t8") == 2 and night.visible_sites().size() > before and int(night.loot.meat) == 25 and not night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "길잡이 늑대: 고기 3 · 서쪽 2칸 · 늑대 무리가 물러남")
	night.sus.wolf = "sight"
	_check(night.sight_of("w_t8") == 2 and night.sight_of("e_t8") == night.rules.sight_steps, "늑대 거래 시야와 겹쳐도 2칸 · 다른 영지는 그대로")
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), night.rules)
	var bv := VillageLogic.new(back, back.village_data(WOLF))
	_check(back.guide_wolf and not bv.options("trade_fire")[0].enabled and not bv.options("bonfire")[0].enabled, "저장하고 불러와도: 길잡이 · 맞바꾼 수 · 달맞이")


func _wolf_night(loot: Dictionary) -> NightMapLogic:
	var night: NightMapLogic = _night(16)
	night.site = WOLF
	night.loot = loot
	night.pins[WOLF] = night._make_pin("abduct", WOLF, [])
	return night


func _in_village(at: String, loot: Dictionary, favor: int = 30) -> VillageLogic:
	var night: NightMapLogic = _night(16)
	night.site = at
	night.loot = loot
	night.pins[at] = night._make_pin("abduct", at, [])
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	var v := VillageLogic.new(night, night.village_data(at))
	if at == DWARF:
		night.dwarf_favor = favor
		night.favor_quest_open = true
	else:
		night.flags["favor:" + v.data.id] = favor
	return v


func _ids(list: Array) -> Array:
	return list.map(func(o: Dictionary) -> String: return String(o.id))


func _reload(n: NightMapLogic) -> NightMapLogic:
	return NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())), n.rules)


## 부탁을 받아 그 자리에 서고, 전투가 있으면 이김
func _take_quest(v: VillageLogic, room: String, start: String) -> NightMapLogic:
	v.act(room, "quest")
	v.night.site = String(v.data.quest.site)
	if start != "":
		v.night.act(start)
		v.night.resolve_battle(BattleOutcome.Result.VICTORY)
	return v.night


func _test_goblin_village() -> void:
	# 세 컵: 금화 자리를 눈으로 쫓은 것과 답이 같음 (속임수 포함)
	var bad: int = 0
	for seed_n in 200:
		var v: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
		v.night.rng.seed = seed_n
		var play: VillageCups = VillagePlay.make(v)
		play.begin()
		for step in 3:
			var at: int = play.start
			for pair in play.swaps:
				at = pair.y if at == pair.x else (pair.x if at == pair.y else at)
			if play.swaps.size() != [5, 7, 9][step] or play.swaps.any(func(q: Vector2i) -> bool: return q.x == q.y):
				bad += 1
			if at != play.coin:
				bad += 1
			var moved: int = play.trick()
			if (moved >= 0) != (step == 2) or (step == 2 and (absi(moved - at) != 1 or play.coin != moved)):
				bad += 1
			play.pick(play.coin)
			if step < 2:
				play.again()
		if not play.over or int(v.night.loot.gold) != 145 or v.favor() != 0:
			bad += 1
	_check(bad == 0, "세 컵: 씨앗 200개에서 금화 자리 = 섞은 대로 · 셋째 판만 옆 컵으로 옮김 · 다 맞히면 +45 (어긋남 %d)" % bad)
	var g: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
	var cups: VillageCups = VillagePlay.make(g)
	cups.begin()
	_check(int(g.night.loot.gold) == 80 and g.night.minutes == 10 and not cups.catch_hand(), "판돈 20 · +10분 · 속임수 전엔 손목을 못 잡음")
	cups.pick(cups.coin)
	cups.take()
	_check(int(g.night.loot.gold) == 110 and g.night.base_open(GOBLIN) and not g.options("gamble_den")[0].enabled, "첫 판에서 멈추면 +10 · 거점 포탈 · 밤에 한 번")
	var lose: VillageLogic = _in_village(GOBLIN, {"gold": 100}, 0)
	var lp: VillageCups = VillagePlay.make(lose)
	lp.begin()
	lp.pick(lp.coin)
	lp.again()
	lp.pick((lp.coin + 1) % 3)
	_check(lp.over and int(lose.night.loot.gold) == 80 and not lose.night.base_open(GOBLIN), "둘째 판에서 틀리면 판돈까지 잃음")
	var grab: VillageLogic = _in_village(GOBLIN, {"gold": 20}, 0)
	var gp: VillageCups = VillagePlay.make(grab)
	gp.begin()
	for i in 2:
		gp.pick(gp.coin)
		gp.again()
	gp.trick()
	_check(gp.catch_hand() and int(grab.night.loot.gold) == 65 and grab.favor() == 10 and grab.night.base_open(GOBLIN), "손목을 잡음 → +45 · 호감 +10")
	_check(not VillagePlay.make(_in_village(GOBLIN, {"gold": 19}, 0)).begin(), "판돈이 모자라면 못 함")
	# 흥정
	var h: VillageLogic = _in_village(GOBLIN, {"gold": 500}, 30)
	var full: int = int(h.junk[0].price)
	_check(h.anger_pct(0) == 15 and h.junk_price(0) == full, "처음 값 · 화낼 확률 15%")
	h.junk[0].asks = 2
	_check(h.junk_price(0) == roundi(full * 0.6) and h.anger_pct(0) == 60, "두 번 깎음: 처음 값의 60% · 다음은 60%")
	h.night.flags["favor:goblin_market"] = 50
	_check(h.anger_pct(0) == 50, "단골은 −10%p")
	h.junk[0].asks = 3
	_check(not _ids(h.options("junk_stall")).has("haggle:0"), "세 번까지만")
	h.junk[1].angry = true
	var kept: Array[Dictionary] = h.junk.duplicate(true)
	var again := VillageLogic.new(_reload(h.night), h.data)
	_check(again.junk.size() == 3 and range(3).all(func(i: int) -> bool: return again.junk[i].res == kept[i].res and int(again.junk[i].price) == int(kept[i].price) and int(again.junk[i].asks) == int(kept[i].asks)) and bool(again.junk[1].angry) and not again.options("junk_stall").filter(func(o: Dictionary) -> bool: return o.id == "junk:1")[0].enabled, "나갔다 들어와도 · 저장해도 물건 · 값 · 화가 그대로")
	var counts: Array[int] = [0, 0]
	for i in 400:
		h.junk[2].angry = false
		h.junk[2].asks = 0
		h.act("junk_stall", "haggle:2")
		counts[0] += 1 if bool(h.junk[2].angry) else 0
	_check(counts[0] > 5 and counts[0] < 60, "단골 첫 흥정: 화는 5%%쯤 (400번 가운데 %d)" % counts[0])
	h.junk[2].angry = false
	h.junk[2].asks = 0
	for c: Array in [[26 * 60 - 1, false], [26 * 60, true]]:
		h.night.minutes = int(c[0]) - h.night.start_clock
		_check((h.sale_index() >= 0) == bool(c[1]), "떨이 %02d:%02d %s" % [int(c[0]) / 60 % 24, int(c[0]) % 60, "있음" if c[1] else "없음"])
	var sale: int = h.sale_index()
	var gold: int = int(h.night.loot.gold)
	var price: int = maxi(roundi(int(h.junk[sale].price) * 0.5), 1)
	_check(sale != 1 and h.junk_price(sale) == price and not _ids(h.options("junk_stall")).has("haggle:%d" % sale) and VillageLogic.new(_reload(h.night), h.data).sale_index() == sale, "떨이: 화 안 난 물건 하나 반값 · 흥정 안 됨 · 저장해도 그 물건")
	h.act("junk_stall", "junk:%d" % sale)
	_check(int(h.night.loot.gold) == gold - price and h.sale_index() == sale and bool(h.junk[sale].sold), "떨이는 하나뿐")
	# 무거운 짐
	var swap: VillageLogic = _in_village(GOBLIN, {})
	var n: NightMapLogic = _take_quest(swap, "boss_den", "")
	_check(_ids(n.pin_options()) == ["task:raid", "task:swap", "pass"] and not n.is_waiting_battle(), "상단 수레 앞: 덮친다 / 바꿔치기 / 지나감 (%s)" % [_ids(n.pin_options())])
	var at: int = n.minutes
	n.act("task:swap")
	_check(n.minutes == at + 40 and int(n.loot.get("alch_oil", 0)) == 2 and swap.favor() == 50 and n.wins == 0 and n.base_open(GOBLIN) and swap.quest_result() == "swap", "바꿔치기: +40분 · 연금 기름 2 · 호감 +20 · 포탈")
	for c: Array in [["share", 40, 1, 50], ["all", 90, 2, 20]]:
		var v: VillageLogic = _in_village(GOBLIN, {})
		var m: NightMapLogic = _take_quest(v, "boss_den", "task:raid")
		m = _reload(m)
		_check(m.choice_asking() and _ids(m.pin_options()) == ["after:share", "after:all"] and not m.flags.has("vq:goblin_market"), "이긴 뒤 꼭 고름 (저장해도)")
		_check(m.act("pass") == "" and m.choice_asking(), "고르기 전엔 못 지나감")
		var had: Array[int] = [int(m.loot.get("gold", 0)), int(m.loot.get("alch_oil", 0))]
		m.act("after:" + String(c[0]))
		_check(int(m.loot.gold) == had[0] + int(c[1]) and int(m.loot.alch_oil) == had[1] + int(c[2]) and m.village_favor(GOBLIN) == int(c[3]) and m.base_open(GOBLIN) and m.flags.get("vq:goblin_market") == c[0] and not m.choice_asking(), "%s: 금화 %d · 기름 %d · 호감 %d · 포탈" % c)


func _test_wraith_village() -> void:
	var v: VillageLogic = _in_village(ABBEY, {}, 0)
	var n: NightMapLogic = v.night
	_check(v.data.play_data.ghosts.size() == 5 and v.data.play_data.ghosts.all(func(g: Dictionary) -> bool: return g.stones.size() == 3), "망령 다섯 · 묘비 셋씩")
	var miss: VillageNames = VillagePlay.make(v)
	miss.begin()
	miss.pick(miss.order.find(1))
	_check(not bool(miss.result.won) and VillageNames.found(n) == 0 and n.loot.is_empty() and not VillagePlay.make(v).begin(), "틀리면 못 찾음 · 밤에 한 번")
	n.day += 1
	var same: VillageNames = VillagePlay.make(v)
	same.begin()
	_check(same.ghost == miss.ghost, "다음 밤에 같은 망령")
	same.quit()
	for i in 5:
		n.day += 1
		var play: VillageNames = VillagePlay.make(v)
		play.begin()
		play.pick(play.order.find(0))
		if i == 0:
			_check(int(n.loot.soul_ash) == 2 and v.favor() == 10 and n.base_open(ABBEY) and n.suspicion_cut == 0, "맞힘: 영혼 재 2 · 호감 +10 · 포탈")
	n.day += 1
	_check(VillageNames.found(n) == 5 and int(n.loot.soul_ash) == 10 and int(n.loot.votive_wax) == 4 and n.suspicion_cut == 5 and not VillagePlay.make(v).begin() and v.play_why() != "", "다섯을 다 찾음: 촛농 4 · 내일 의심 −5 · 놀이 닫힘")
	# 이야기 값
	var s: VillageLogic = _in_village(ABBEY, {"gold": 50}, 70)
	_check(_ids(s.options("ossuary_market")) == ["story:soul_ash", "story:votive_wax"], "납골당: 금화 매매 없음 (%s)" % [_ids(s.options("ossuary_market"))])
	var told: Dictionary = {}
	for i in 4:
		told[s.act("ossuary_market", "story:" + ("soul_ash" if i < 3 else "votive_wax")).get_slice("(", 0)] = true
	_check(told.size() == 4 and int(s.night.loot.soul_ash) == 3 and int(s.night.loot.votive_wax) == 1 and int(s.night.loot.gold) == 50 and s.night.minutes == 40 and not s.options("ossuary_market")[0].enabled, "이야기 넷 · +10분씩 · 합쳐 4번")
	for c: Array in [[24 * 60 - 1, 3], [24 * 60, 5], [25 * 60 - 1, 5], [25 * 60, 3]]:
		s.night.minutes = int(c[0]) - s.night.start_clock
		_check(s.bell_cut() == int(c[1]), "종 %02d:%02d 의심 −%d" % [int(c[0]) / 60 % 24, int(c[0]) % 60, c[1]])
	# 반지
	for c: Array in [["ring_given", 60], ["ring_melted", 40]]:
		var q: VillageLogic = _in_village(ABBEY, {})
		var m: NightMapLogic = q.night
		q.act("confession", "quest")
		m.site = "s_t9"
		if not m.is_waiting_battle():
			m.act("fight")
		m.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(q.favor() == 50 and m.flags.has("heard:saint_tomb") and m.flags.has("ring:pending") and m.base_open(ABBEY) and not m.choice_asking(), "반지를 되찾음: 호감 +20 · 성자의 묘 · 포탈")
		var run := RunState.new(load("res://data/run/stage1_field.tres"))
		run.start()
		run.opening.skip()
		run.field_flags.merge(JSON.parse_string(JSON.stringify(m.flags)), true)
		run.field_flags["entered:wraith_abbey"] = 16
		var lines: Array[String] = []
		run.quests._update_villages(lines)
		_check(run.ring_quest().get("dawn", []).size() == 2, "다음 낮: 갈림길의 노파")
		run.territory.suspicion = 10
		var text: String = run.choose_ring(String(c[0]))
		_check(int(run.field_flags["favor:wraith_abbey"]) == int(c[1]) and run.field_flags["vq:wraith_abbey"] == c[0] and run.ring_quest().is_empty() and run.choose_ring(String(c[0])) == "", "%s → 호감 %d · 한 번만: %s" % [c[0], c[1], text])
		_check(int(run.territory.items.get("silver_shard", 0)) == (3 if c[0] == "ring_melted" else 0) and run.territory.suspicion == (10 if c[0] == "ring_melted" else 8), "전하면 의심 −2 · 녹이면 은 조각 3")
		var side: Dictionary = run.quests.sides.get(QuestLog.VILLAGE_SIDES.wraith_abbey, {})
		_check(String(side.get("note", "")) == String(q.data.quest_choice(String(c[0])).note), "일지 한 줄: %s" % side.get("note", ""))


func _test_dwarf_village() -> void:
	var v: VillageLogic = _in_village(DWARF, {}, 0)
	var play: VillageAnvil = VillagePlay.make(v)
	play.begin()
	var z: float = play.zones[0]
	_check(play.score_at(z + 0.04, z) == 2 and play.score_at(z + 0.041, z) == 1 and play.score_at(z - 0.12, z) == 1 and play.score_at(z - 0.121, z) == 0, "모루 구간 끝: 금빛 8% · 붉은 24%")
	_check(is_equal_approx(play.marker(1.1), 1.0) and is_equal_approx(play.marker(0.55), 0.5) and is_equal_approx(play.marker(1.65), 0.5), "표시는 1.1초에 끝까지 갔다 돌아옴")
	var bad: int = 0
	for seed_n in 500:
		var w: VillageLogic = _in_village(DWARF, {}, 0)
		w.night.rng.seed = seed_n
		var p: VillageAnvil = VillagePlay.make(w)
		p.begin()
		bad += p.zones.filter(func(q: float) -> bool: return q - 0.12 < 0.15 - 0.0001 or q + 0.12 > 0.85 + 0.0001).size()
	_check(bad == 0, "구간은 양 끝 15% 안쪽")
	for points in 7:
		var w: VillageLogic = _in_village(DWARF, {}, 0)
		var p: VillageAnvil = VillagePlay.make(w)
		p.begin()
		var left: int = points
		for i in 3:
			var want: int = mini(left, 2)
			left -= want
			p.strike(p.zones[i] + [0.3, 0.08, 0.0][want] * (1.0 if p.zones[i] < 0.5 else -1.0) if want > 0 else -1.0)
		var step: int = 2 if points >= 5 else (1 if points >= 3 else 0)
		_check(p.over and p.total() == points and int(w.night.loot.get("steel", 0)) == [0, 1, 3][step] and w.favor() == [0, 5, 10][step] and w.night.base_open(DWARF) == (step > 0), "%d점: 강철 %d · 호감 +%d" % [points, [0, 1, 3][step], [0, 5, 10][step]])
	# 주문판: 되팔이로 금화가 안 늘어남
	for day in 4:
		var o: VillageLogic = _in_village(DWARF, {"gold": 100}, 100)
		o.night.day = 16 + day
		var res: String = String(o.order_today().res)
		o.night.loot[res] = 9
		for i in 7:
			o.act("market", "order")
		var gold: int = int(o.night.loot.gold)
		_check(res == ["mana_ore", "rune_stone", "hide", "moon_herb"][(16 + day) % 4] and int(o.night.loot[res]) == 4 and gold == 100 + 5 * int(o.order_today().gold), "주문판 %s: 5개까지 정찰제로" % res)
		var buy: Array = o.options("market").filter(func(q: Dictionary) -> bool: return String(q.id) == "buy:" + res)
		if not buy.is_empty():
			o.night.flags.erase(o.tonight("order"))
			var had: int = int(o.night.loot.gold)
			o.act("market", "buy:" + res)
			_check(had - int(o.night.loot.gold) >= int(o.order_today().gold), "사서 되팔아도 안 남음 (%s: 사는 값 %d · 주문 %d)" % [res, had - int(o.night.loot.gold), int(o.order_today().gold)])
	# 교대 맥주 · 새김돌
	var b: VillageLogic = _in_village(DWARF, {"gold": 100, "rune_stone": 4}, 70)
	var beer: Callable = func() -> Dictionary: return b.options("tavern").filter(func(q: Dictionary) -> bool: return q.id == "beer")[0]
	for c: Array in [[22 * 60 - 1, false], [22 * 60, true], [23 * 60 - 1, true], [23 * 60, false]]:
		b.night.minutes = int(c[0]) - b.night.start_clock
		_check(bool(beer.call().enabled) == bool(c[1]), "교대 맥주 %02d:%02d %s" % [int(c[0]) / 60, int(c[0]) % 60, "열림" if c[1] else "닫힘"])
	b.night.minutes = 22 * 60 - b.night.start_clock
	var clock: int = b.night.minutes
	var said: String = b.act("tavern", "beer")
	_check(int(b.night.loot.gold) == 90 and b.favor() == 75 and b.night.minutes == clock and said.contains("쓰다") and not bool(beer.call().enabled), "맥주: 금화 10 · 호감 +5 · 밤에 한 번 (%s)" % said)
	b.act("rune_room", "carve")
	_check(int(b.night.loot.get("temper_stone", 0)) == 1 and int(b.night.loot.rune_stone) == 2 and int(b.night.loot.gold) == 70 and not b.options("rune_room").filter(func(q: Dictionary) -> bool: return q.id == "carve")[0].enabled, "새김돌: 룬 돌 2 + 금화 20 → 강화석 1 · 밤에 한 번")
	# 무너진 갱도
	for c: Array in [["people", 30, 60, 0], ["ore", 10, 35, 4]]:
		var q: VillageLogic = _in_village(DWARF, {})
		var m: NightMapLogic = _take_quest(q, "elder_hall", "fight")
		_check(m.choice_asking() and _ids(m.pin_options()) == ["after:people", "after:ore"] and m.pin_title().contains("두드리는"), "갱도: 이긴 자리에서 고름")
		m = _reload(m)
		var at: int = m.minutes
		var ore: int = int(m.loot.get("mana_ore", 0))
		m.act("after:" + String(c[0]))
		_check(m.minutes == at + int(c[1]) and m.favor_now() == int(c[2]) and int(m.loot.get("mana_ore", 0)) == ore + int(c[3]) and m.favor_quest_done and m.base_open(DWARF) and m.flags.get("vq:dwarf_village") == c[0], "%s: +%d분 · 호감 %d · 마석 원석 +%d · 포탈" % c)
		var first: String = VillageLogic.new(m, m.village_data(DWARF)).act("elder_hall", "talk")
		_check(first == String(q.data.quest_choice(String(c[0])).talk), "장로의 첫마디")


func _test_small_villages() -> void:
	var at_town: Callable = func(at: String, loot: Dictionary) -> NightMapLogic:
		var n: NightMapLogic = _night(16)
		n.place_pins()
		n.night_length = 99999
		n.site = at
		n.loot = loot
		n.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		return n
	var opt: Callable = func(n: NightMapLogic, id: String) -> Dictionary:
		var found: Array = n.pin_options().filter(func(o: Dictionary) -> bool: return o.id == id)
		return found[0] if not found.is_empty() else {}
	for w: Array in [["w_t14", "way:guard"], ["w_t14", "way:burn"], ["e_t14", "way:cart"], ["e_t14", "way:pay"], ["s_t14", "way:bury"], ["s_t14", "way:beat"], ["n_t14", "way:sneak"], ["n_t14", "way:patrol"]]:
		var n: NightMapLogic = at_town.call(w[0], {"gold": 40})
		if w[1] == "way:patrol":
			_check(opt.call(n, "way:patrol").is_empty(), "경보가 없으면 순찰도 없음")
			n.alarm = 1
			_check(opt.call(n, "way:sneak").is_empty(), "경보가 있으면 소리 없이 못 들어감")
		_check(n.pin_title().contains(String(SmallVillageData.of(w[0]).text)), "%s 마을 글" % w[0])
		var at: int = n.minutes
		n.act(w[1])
		if w[1] in ["way:burn", "way:bury"]:
			_check(n.minutes == at + 40, "일: +40분")
		if w[1] == "way:pay":
			_check(int(n.loot.get("gold", 0)) == 0, "금화 40")
		if w[1] == "way:cart":
			var quests: Array = n.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "base_quest")
			_check(quests.size() == 1 and quests[0].battles == ["road_patrol|road_patrol|crossbowman"] and not opt.call(n, "way:cart").enabled, "세곡 수레 의뢰 핀 · 한 번만")
			n.site = String(quests[0].site)
			n.pin_here().erase("quest_taken")
			n._request_pin_battle(n.pin_here())
		if n.is_waiting_battle():
			n.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(n.base_open(w[0]), "%s → 포탈이 열림" % w[1])
	_check(not opt.call(at_town.call("e_t14", {}), "way:pay").enabled, "금화가 없으면 [대신 낸다] 막힘")
	for at: String in ["p_ne", "p_es", "p_sw", "p_wn"]:
		var n: NightMapLogic = at_town.call(at, {})
		_check(n.act("base_quest").contains(String(SmallVillageData.of(at).ask)), "%s 의뢰 글" % at)
	# 열린 뒤 하나: 하룻밤 한 번 · 다음 밤 다시
	for at: String in ["w_t14", "e_t14", "s_t14", "n_t14", "p_ne", "p_es", "p_wn"]:
		var n: NightMapLogic = at_town.call(at, {"gold": 25, "hide": 3})
		n._open_base(at)
		if at == "n_t14":
			_check(not opt.call(n, "perk").enabled, "경보 0이면 망치를 못 빌림")
			n.alarm = 2
		var minutes: int = n.minutes
		var cut: int = n.suspicion_cut
		var seen: int = n.pins.values().size() + n.flags.size()
		var said: String = n.act("perk")
		var got: bool = false
		match at:
			"w_t14":
				got = n.smoke_ready
			"e_t14":
				got = int(n.loot.get("flour", 0)) == 3
			"s_t14":
				var foe: Dictionary = n._make_pin("beast", "s_t14", [])
				foe.level = 9
				got = n.crypt_lamp and n.pin_level(foe) == 9 - maxi(int(n.map.site("s_t14").get("depth", 1)) - 1, 0)
			"n_t14":
				got = n.alarm == 1
			"p_ne":
				got = int(n.loot.gold) == 0 and int(n.loot.get("rune_stone", 0)) == 1
			"p_es":
				got = n.minutes == minutes + 20 and n.suspicion_cut == cut + 2
			"p_wn":
				got = int(n.loot.get("hide", 0)) == 0 and n.flags.size() + n.pins.size() > seen
		_check(got and said != "" and not opt.call(n, "perk").enabled, "%s: %s" % [at, said])
		var saved: NightMapLogic = _reload(n)
		_check(not opt.call(saved, "perk").enabled and saved.smoke_ready == n.smoke_ready and saved.crypt_lamp == n.crypt_lamp, "저장해도 오늘 밤 한 번")
		n.day += 1
		n.loot = {"gold": 25, "hide": 3}
		n.alarm = 1
		_check(opt.call(n, "perk").enabled, "다음 밤엔 다시")
	var well: NightMapLogic = at_town.call("p_sw", {})
	well._open_base("p_sw")
	well.act("rest")
	_check(well.party_heal_pct == 40, "은 우물: 쉬기 HP +40%")


## C-322 ②: 재우기 · 끝내기 · 지면 다시 고르기 · 저장 · 일지 · 옛 핀
func _test_wolf_task() -> void:
	const TASK: String = "w_b2_1"
	var ids: Callable = func(n: NightMapLogic) -> Array: return n.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var make: Callable = func(herbs: int) -> NightMapLogic:
		var n: NightMapLogic = _wolf_night({"moon_herb": herbs} if herbs > 0 else {})
		n.flags["favor:wolf_village"] = 30
		VillageLogic.new(n, n.village_data(WOLF)).act("chief_tent", "quest")
		n.site = TASK
		return n
	var calm: NightMapLogic = make.call(1)
	_check(ids.call(calm) == ["task:kill", "task:calm", "pass"] and not calm.pin_options()[1].enabled and String(calm.pin_options()[1].reason).contains("3 필요 · 지금 1") and not calm.is_waiting_battle(), "부탁 핀: 바로 안 싸우고 고름 · 모자란 재료는 까닭 (%s)" % calm.pin_options()[1].reason)
	calm.act("pass")
	_check(not ids.call(calm).is_empty(), "지나가도 핀은 그 밤 남음")
	calm = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(calm.to_dict())), calm.rules)
	calm.loot = {"moon_herb": 3}
	var minutes: int = calm.minutes
	calm.act("task:calm")
	_check(calm.village_favor(WOLF) == 60 and calm.minutes == minutes + 30 and int(calm.loot.get("moon_herb", 0)) == 0 and calm.flags.get("vq:wolf_village") == "calm" and calm.base_open(WOLF) and calm.wins == 0, "재운다: 월광초 3 · +30분 · 호감 +30 · 포탈 · 전투 없음")
	var after := VillageLogic.new(calm, calm.village_data(WOLF))
	var first: String = after.act("chief_tent", "talk")
	_check(first.contains("빚") and not after.act("chief_tent", "talk").contains("빚") and not after.options("chief_tent").any(func(o: Dictionary) -> bool: return o.id == "quest"), "족장의 첫마디 한 번 · 부탁은 한 번뿐")

	var kill: NightMapLogic = make.call(0)
	var asked: Array[Dictionary] = []
	kill.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	kill.act("task:kill")
	_check(asked.size() == 1 and asked[0].enemies == ["wolf_alpha", "wolf", "wolf"] and String(asked[0].get("pin_kind", "beast")) == "beast", "끝내 준다: 지금 전투 (짐승 무리)")
	kill.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(kill.village_favor(WOLF) == 50 and kill.flags.get("vq:wolf_village") == "kill", "이기면 호감 +20")
	var lost: NightMapLogic = make.call(0)
	lost.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	lost.act("task:kill")
	lost.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(String(lost.pins[TASK].kind) == "village_task" and not lost.flags.has("vq:wolf_village") and not lost.flags.has("quest_done:wolf_village"), "지면 부탁 핀이 그대로 (다시 고름)")
	var old: NightMapLogic = _wolf_night({})
	var pin: Dictionary = old._make_pin("beast", TASK, [])
	pin.battles = ["wolf_alpha|wolf|wolf"]
	pin.village_quest = "wolf_village"
	old.pins[TASK] = pin
	_check(old._fights_on_arrival(pin), "옛 저장의 의뢰 핀은 옛 방식대로 도착하면 전투")

	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	for f: String in ["entered:wolf_village", "quest_day:wolf_village", "quest_done:wolf_village"]:
		run.field_flags[f] = 16
	run.field_flags["vq:wolf_village"] = "calm"
	run.field_flags["favor:wolf_village"] = 60
	var lines: Array[String] = []
	run.quests._update_villages(lines)
	_check(String(run.quests.sides["sq_v_wolf"].status) == "done" and String(run.quests.info("sq_v_wolf").note).contains("재워"), "일지 ✦: 끝 + 고른 결과 한 줄")


## 위험도 해골 (C-051 10장) · 해골 0도 전투 화면 (C-085: 쓸어버리기 없음)
func _test_danger() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.party_level = 7.0
	night.pins = {"w_t1": {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	_check(night.danger(night.pins.w_t1) == 0, "파티 7레벨 vs 늑대 1레벨: 해골 0 (아주 쉬움)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("w_t1")
	_check(requests.is_empty() and night.instant_asking(), "해골 0 늑대: 도착하면 싸울지 · 싸우지 않고 이길지 고름 (C-266)")
	night.act("fight")
	_check(requests.size() == 1 and night.is_waiting_battle(), "[싸운다] → 전투 화면")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_at("w_t1").is_empty() and night.minutes == 60, "전투 시간 그대로 (+30분)")
	var hard: NightMapLogic = _night(6)
	var den: Dictionary = {"kind": "beast", "site": "w_t5", "battles": ["wolf|sigil_wolf"], "level": 6, "index": 0}
	_check(hard.danger(den) >= 3, "파티 1레벨 vs 굴 6레벨 + 정예: 해골 3 이상")
	var pack: Dictionary = {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf|wolf"], "level": 3, "index": 0}
	var weak_party: NightMapLogic = _night(6, ["lord"])
	var strong_party: NightMapLogic = _night(6, ["lord", "blacksmith", "cook", "hunter"])
	strong_party.party_level = 5.0
	_check(weak_party.danger(pack) > strong_party.danger(pack), "영주 혼자면 늑대 셋이 더 위험 (해골 %d > %d)" % [weak_party.danger(pack), strong_party.danger(pack)])
	strong_party.party_power = 1.0
	_check(strong_party.danger(pack) == NightMapLogic.DANGER_LEVEL, "RunState가 넣은 파티 전투력을 씀 (아주 약하면 위험)")


func _test_night_blood_third() -> void:
	_check(is_equal_approx(NightMapLogic.blood_share(), 1.0 / 3.0), "기본값: 1/3")
	var event_pin := func(kind: String, event: String) -> Dictionary:
		return {"w_t1": {"kind": kind, "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": event, "done": false}}
	# 반올림은 밤 전체로: 늑대의 피 1도 세 번이면 1
	var steps: Array[int] = []
	var sum: NightMapLogic = _night(6)
	for i in 6:
		var step: int = BattleOutcome.blood_step(sum.blood_full, 1, NightMapLogic.blood_share())
		sum._add_loot("blood", step, 1)
		steps.append(step)
	_check(steps == [0, 1, 0, 0, 1, 0] and int(sum.loot.blood) == 2 and sum.blood_full == 6.0, "피 1씩 여섯 번 = 2 %s" % str(steps))
	var copy: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(sum.to_dict())), sum.rules)
	_check(copy.blood_full == 6.0 and copy.blood_gain(2) == 1, "누적이 중단 저장에 들어감")
	# 전투: 전투가 아는 값 = 전리품에 들어가는 값
	var fight: NightMapLogic = _night(6)
	fight.pins = {"w_t1": _pin("beast", "w_t1", ["wolf|wolf"])}
	fight.blood_full = 2.0
	var asks: Array[Dictionary] = []
	fight.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_check(fight.pin_blood(fight.pins.w_t1) == 0 and fight.pin_tooltip("w_t1").contains("보상: 피 조금 · 고기"), "핀 미리보기에 피가 다시 보임")
	fight.move_to("w_t1")
	_check(asks.size() == 1 and is_equal_approx(float(asks[0].blood_share), 1.0 / 3.0) and is_equal_approx(float(asks[0].blood_base), 2.0) and is_equal_approx(float(asks[0].blood_mult), 1.0), "전투 요청에 비율 · 모은 피")
	# 나그네
	var night: NightMapLogic = _night(6)
	night.pins = event_pin.call("traveler", "traveler")
	night.move_to("w_t1")
	night.act("choice:0")
	_check(int(night.loot.get("blood", 0)) == 10 and night.suspicion == 10 and night.drank_traveler and night.pin_at("w_t1").is_empty(), "나그네를 마시면 피 +10을 다 받음 (밤 비율 없음) · 의심 +10 · 칸은 끝")
	# 한 번에 받는 선택은 적어도 1
	var small: NightMapLogic = _night(6)
	_check(small.blood_gain(1) == 1 and small._gain_blood(1) == 1 and int(small.loot.blood) == 1, "한 번에 받는 피는 최소 1")
	# 털다가 지면 누적도 되돌림
	var greedy: NightMapLogic = _night(6)
	greedy.site = "w_t1"
	greedy.pins = {"w_t1": _pin("bandit", "w_t1", ["bandit", "bandit"])}
	greedy._add_loot("blood", 1, 4)
	_check(int(greedy.pins.w_t1.gained_blood) == 4 and int(greedy.pins.w_t1.gained.blood) == 1, "털기: 이 자리에서 얻은 피를 따로 적음")
	# 교회 순찰대: 매혹 값은 영지 피에서
	var patrol: NightMapLogic = _night(6)
	patrol.pins = event_pin.call("event", "church_patrol")
	patrol.blood_pool = 4
	patrol.move_to("w_t1")
	_check(not patrol.pin_options()[2].enabled and String(patrol.pin_options()[2].reason) == "영지 피 5 필요", "영지 피 4: 매혹으로 못 돌려보냄")
	patrol.blood_pool = 5
	_check(patrol.pin_options()[2].enabled, "영지 피 5: 고를 수 있음")
	patrol.act("choice:2")
	_check(patrol.blood_left() == 0 and patrol.blood_spent == 5 and not patrol.loot.has("blood"), "매혹: 영지 피 5를 냄")
	# 비율 0 · 1
	for want: Array in [[0.0, 0], [1.0, 10]]:
		NightMapLogic.blood_override = want[0]
		var other: NightMapLogic = _night(6)
		other.pins = event_pin.call("traveler", "traveler")
		other.move_to("w_t1")
		other.act("choice:0")
		_check(int(other.loot.get("blood", 0)) == want[1], "비율 %s: 나그네 피 %d" % want)
	NightMapLogic.blood_override = null


func _test_events() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("w_t1")
	var options: Array[Dictionary] = night.pin_options()
	_check(options.size() == 3, "나그네: 마신다 / 조금만 / 지나간다")
	night.act("choice:0")
	_check(night.loot.blood == 10 and night.suspicion == 10 and night.notes.size() == 1 and night.minutes == 40, "마신다: 피 +10 · 내일 의심 +10 · 새벽 세바스 한 줄 · +10분")
	var sip: NightMapLogic = _night(6)
	sip.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	sip.move_to("w_t1")
	sip.act("choice:1")
	_check(sip.loot.blood == 3 and sip.suspicion == 2 and sip.lord_hp_cost_pct == 5, "조금만: 피 +3 · 의심 +2 · 영주 HP −5%")
	var patrol: NightMapLogic = _night(6)
	patrol.pins = {"w_t1": {"kind": "event", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "church_patrol", "done": false}}
	var requests: Array[Dictionary] = []
	patrol.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	patrol.blood_pool = 0
	patrol.move_to("w_t1")
	_check(not patrol.pin_options()[2].enabled, "매혹으로 돌려보내기 (피 −5): 영지 피가 모자라면 못 고름")
	patrol.act("choice:1")
	_check(requests.size() == 1 and requests[0].enemies == ["silver_monk", "priest"] and requests[0].enemy_level == 1 and patrol.suspicion == 3, "싸운다: 교회 전투 (자리 레벨) + 의심 +3")
	patrol.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(patrol.pin_at("w_t1").is_empty() and patrol.suspicion == 3, "전투가 끝나면 이벤트 핀 끝 (의심은 한 번만)")
	var wagon_battles: Array[int] = [0]
	for seed in range(20):
		var w: NightMapLogic = _night(6)
		w.rng.seed = seed
		w.pins = {"w_t1": {"kind": "event", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "abandoned_wagon", "done": false}}
		w.battle_requested.connect(func(_r: Dictionary) -> void: wagon_battles[0] += 1)
		w.move_to("w_t1")
		w.act("choice:0")
		_check(w.is_waiting_battle() != (w.loot.get("gold", 0) == 40), "씨앗 %d: 마차 — 금화 또는 매복 (둘 중 하나)" % seed)
	_check(wagon_battles[0] > 3 and wagon_battles[0] < 17, "마차 매복 약 50%% (%d/20)" % wagon_battles[0])


func _test_abilities() -> void:
	var night: NightMapLogic = _night(10)
	night.place_pins()
	night.use_shadow()
	_check(night.shadow_ready and night.shadow_left == 1 and night.lord_hp_cost_pct == 0 and night.blood_spent == 5, "그림자 걸음: 켤 때 영지 피 5 (HP 아님, C-053)")
	night.use_shadow()
	_check(not night.shadow_ready and night.shadow_left == 2 and night.blood_spent == 0, "다시 누르면 취소 (피 · 횟수 돌려받음)")
	night.use_shadow()
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.pins["w_t1"] = _pin("beast", "w_t1", ["wolf"])
	night.move_to("w_t1")
	_check(int(requests[0].initiative) == EncounterData.Initiative.AMBUSH and not night.shadow_ready, "그림자 걸음 → 다음 전투 칸은 선제로 시작 (한 번 쓰면 꺼짐)")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not night.site_visible("w_t3") and not night.site_visible("w_tw2_1"), "피 냄새 전: 두 칸 너머는 안 보임 (서 · 짙은 숲은 한 칸)")
	var before: int = night.minutes
	night.use_scent()
	_check(night.site_visible("w_t3") and night.site_visible("w_tw2_1") and night.flags.has("shown:w_t3") and not night.site_visible("w_b0_2"), "피 냄새: 지금 자리에서 두 칸 안의 자리를 드러냄 (세 칸은 아님)")
	var near: Array = night.sites_within("w_t1", 2).filter(func(at: String) -> bool: return night.pins.has(at) and not night.pins[at].done)
	_check(near.all(func(at: String) -> bool: return bool(night.pins[at].get("scented", false))), "두 칸 안의 핀마다 피 양 (%d곳)" % near.size())
	_check(night.minutes == before + 10 and night.scent_left == 0 and night.blood_spent == 8, "+10분 · 밤에 1번 · 영지 피 3")
	_check(night.use_scent().contains("더 못"), "피 냄새 두 번째: 못 씀")
	# 그림자 걸음 · 지나치기
	night.pins["w_t2"] = _pin("beast", "w_t2", ["wolf"])
	night.pins["w_t3"] = _pin("beast", "w_t3", ["wolf|wolf"])
	night.use_shadow()
	before = night.minutes
	night.move_to("w_t2", "sneak")
	_check(requests.size() == 1 and night.site == "w_t2" and not night.pin_here().is_empty() and not night.shadow_ready and night.shadow_left == 0 and night.minutes == before + 30 and night.chain == 0,
		"그림자 걸음 · 지나치기: 전투 없이 그 칸으로 · 핀은 남음 · 사냥 연쇄는 아님 (30분)")
	_check(night.pin_options().any(func(o: Dictionary) -> bool: return o.id == "fight"), "지나친 칸의 핀은 그대로 (마음이 바뀌면 싸울 수 있음)")
	# 박쥐 정찰
	_check(not night.site_visible("w_t4") and not night.pin_tooltip("w_t3").contains("박쥐 정찰"), "박쥐 정찰 전: 두 칸 너머는 안 보이고 적 구성도 모름")
	before = night.minutes
	night.use_scout()
	_check(night.site_visible("w_t4") and night.flags.has("shown:w_t4") and night.scout_left == 1 and night.minutes == before + 10 and night.blood_spent == 16, "박쥐 정찰: 두 칸 안의 안개를 걷음 · +10분 · 영지 피 3 · 밤에 2번")
	_check(bool(night.pins.w_t3.get("scouted", false)) and night.pin_tooltip("w_t3").contains("적 (박쥐 정찰): "), "박쥐 정찰: 핀 속 (적 구성)이 보임 (%s)" % night.pin_tooltip("w_t3"))
	var poor: NightMapLogic = _night(6)
	poor.blood_pool = 2
	_check(poor.use_scout().contains("모자란") and poor.scout_left == 2 and poor.use_shadow().contains("모자란") and not poor.shadow_ready and poor.use_blood_return().contains("모자란") and not poor.returned, "영지 피가 모자라면 못 씀")
	var bloody: Dictionary = {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf"], "level": 1, "index": 0, "scented": true}
	_check(night.pin_blood(bloody) > 0 and night.pin_tooltip("w_t1").contains("줄기 1칸"), "피 양 = 남은 전투 적의 피 합 (%d) · 살펴보기에 자리 종류" % night.pin_blood(bloody))
	# 피의 귀환
	var far: NightMapLogic = _night(6)
	far.pins = {}
	for at: String in ["w_t1", "w_t2", "w_t3"]:
		far.move_to(at)
	far.loot = {"gold": 12}
	far.use_blood_return()
	_check(far.returned and far.site == "castle" and far.minutes == 90 and far.blood_spent == 10 and int(far.loot.gold) == 12 and far.blood_return_left == 0, "피의 귀환: 어디서든 바로 성 (시간 0 · 영지 피 10 · 얻은 것은 가져감 · 밤에 1번)")
	var copy: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(copy.scout_left == 1 and copy.shadow_left == 0 and copy.blood_return_left == 1 and copy.walked.size() == night.walked.size(), "중단 저장: 능력 횟수 · 지나온 길")


## C-118 사냥 연쇄: 전투를 이긴 바로 다음 이동이 옆 칸 전투 핀이면 이동 0분 · 연쇄 +1 (최대 3). 다른 일을 하면 끊김
func _test_chain() -> void:
	var night: NightMapLogic = _night(10)
	night.night_length = 99999
	night.pins = {}
	for at: String in ["w_t1", "w_t2", "w_t3", "w_t4", "w_t5"]:
		night.pins[at] = _pin("beast", at, ["wolf"])
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("w_t1")
	_check(night.minutes == 30 and night.chain == 0 and not night.chain_hot, "첫 전투로 가는 길은 30분 · 연쇄 0")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.chain_hot and night.chain_target("w_t2") and night.step_minutes("w_t2") == 0 and night.pin_tooltip("w_t2").contains("사냥 연쇄"), "이긴 뒤 옆 칸 전투 핀: 이동 0분 (살펴보기에 사냥 연쇄)")
	night.move_to("w_t2")
	_check(night.minutes == 60 and night.chain == 1 and night.is_waiting_battle(), "연쇄 1: 이동 0분 (전투 30분만 흐름)")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	night.move_to("w_t3")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	night.move_to("w_t4")
	_check(night.chain == 3 and night.minutes == 120, "연쇄 3까지 이동 0분")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not night.chain_target("w_t5") and night.step_minutes("w_t5") == 30, "최대 3연쇄: 그다음 칸은 30분")
	night.move_to("w_t5")
	_check(night.chain == 0 and night.minutes == 180, "연쇄가 끝나면 0으로")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	# 끊김: 채집 · 다른 이동
	var cut: NightMapLogic = _night(10)
	cut.night_length = 99999
	cut.pins = {"w_t1": _pin("beast", "w_t1", ["wolf"]), "w_t2": _pin("gather", "w_t2"), "w_t3": _pin("beast", "w_t3", ["wolf"])}
	cut.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	cut.move_to("w_t1")
	cut.resolve_battle(BattleOutcome.Result.VICTORY)
	cut.move_to("w_t2")
	_check(not cut.chain_hot and cut.chain == 0 and cut.step_minutes("w_t3") == 30, "전투가 아닌 칸으로 가면 연쇄 끊김")
	cut.move_to("w_t3")
	cut.resolve_battle(BattleOutcome.Result.VICTORY)
	cut.pins["w_t3"] = _pin("gather", "w_t3")
	cut.pins["w_t4"] = _pin("beast", "w_t4", ["wolf"])
	cut.act("gather:herb")
	_check(not cut.chain_hot and cut.step_minutes("w_t4") == 30, "이긴 뒤 채집을 하면 연쇄 끊김")
	var copy: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(copy.chain == night.chain and copy.chain_hot == night.chain_hot, "중단 저장: 연쇄")


func _test_dawn_reach() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.pins = {}
	night.move_to("w_t1")
	night.move_to("w_t2")
	_check(night.home_minutes() == 30 and night.step_minutes("w_t1") == 15 and night.step_minutes("w_t3") == 30 and night.pin_tooltip("w_t1").contains("지나온 길"), "돌아오기 절반 (C-118): 서 2칸에서 성까지 30분 · 지나온 길 한 칸 15분 · 처음 가는 길은 30분")
	_check(night.reachable("w_t3") and night.home_after("w_t3") == 45, "🌅 범위도 절반 기준: 3칸까지 가면 돌아오는 데 45분")
	night.minutes = night.night_length - 20
	_check(night.home_late() and night.is_warning(), "05:40에 성까지 30분 → 빨강 (06:00 넘김)")
	_check(night.site_visible("w_t3") and night.can_move("w_t3") and night.late_home_at("w_t3") == night.night_length + 55 and night.pin_tooltip("w_t3").contains("🌅"), "해 뜨기 전 돌아올 수 없는 이웃도 갈 수 있고 툴팁이 벌을 알림 (C-306)")
	night.oath_story = true
	_check(is_equal_approx(night.dawn_loss(night.night_length - 1), 0.0) and is_equal_approx(night.dawn_loss(night.night_length + 10), 0.3) and is_equal_approx(night.dawn_loss(night.night_length + 55), 0.4) and is_equal_approx(night.dawn_loss(night.night_length + 600), 0.6), "늦을수록 더 잃음: 30 · 40 … 60%에서 멈춤 (C-306)")
	night.oath_story = false
	night.go_home()
	_check(night.returned and night.is_dawn() and night.sun_hits == 2, "06:10 도착: 햇빛 2번 (06:00부터 10분마다) · 새벽 손실 (%d)" % night.sun_hits)
	var walk: NightMapLogic = _night(6)
	walk.pins = {}
	walk.move_to("w_t1")
	walk.minutes = walk.night_length - 5
	walk.go_home()
	_check(walk.sun_hits == 2, "06:00을 넘겨 15분 귀환: 햇빛 2번 (06:00 · 06:10) (%d)" % walk.sun_hits)
	var seven: NightMapLogic = _night(6)
	seven.pins = {}
	seven.flags["no_small"] = true
	for k in range(1, 8):
		seven.move_to("n_t%d" % k)
	_check(seven.site == "n_t7" and seven.minutes == 210 and seven.home_minutes() == 105 and seven.home_path("n_t7").size() == 8, "북쪽도 한 칸 30분 · 7칸 나갔다가 [귀환]하면 1시간 45분 (%d · %d)" % [seven.minutes, seven.home_minutes()])
	seven.go_home()
	_check(seven.returned and seven.site == "castle" and seven.minutes == 315, "[귀환]: 지나온 길로 성까지 한 번에")
	var far: NightMapLogic = _night(6)
	far.flags["base_open:w_t7"] = true
	_stand(far, "w_t6")
	far.minutes = far.night_length - 60
	_check(far.reachable("w_t7") and far.can_move("w_t7") and not far.home_late(), "열린 거점이 가까우면 해 뜨기 전에 거기로 (성까지 3시간이어도 🌅 아님)")


## 안개 (C-085 · C-117): 가 본 자리 + 2칸 (서 1칸) · 거점 · 강한 몹 · 핵심부는 처음부터 아이콘 · 1막 동안 남음
func _test_fog() -> void:
	var night: NightMapLogic = _night(16, ["lord", "blacksmith"])
	_check(night.site_visible("w_t1") and night.site_visible("n_t1") and night.site_visible("n_t2") and not night.site_visible("w_t2") and not night.site_visible("n_t3"), "처음엔 성 둘레만 (서는 1칸 · 다른 영지는 2칸)")
	var marked: Array = night.map.sites.filter(func(s: Dictionary) -> bool: return night.site_marked(String(s.id)))
	_check(marked.size() == 16 + 12 and night.site_marked("n_t7") and night.site_marked("w_t5") and night.site_marked("s_t17") and night.site_marked("e_t23") and not night.site_visible("e_t23") and not night.site_marked("w_tw8_3"), "처음부터 보이는 아이콘: 거점 16 · 강적 4 · 문지기 4 · 핵심부 4 (자리 자체는 안개)")
	_check(night.role_note("n_t7").contains("닫힘") and night.role_note("w_t17").contains("문지기") and night.role_note("e_t23").contains("핵심부") and night.pin_tooltip("n_t14").contains("포탈 거점"), "아이콘을 살펴보면 무엇인지 · 어떻게 열리는지")
	night.move_to("w_t1")
	_check(night.site_visible("w_t2") and not night.site_visible("w_t3") and night.flags.has("seen:w_t1"), "한 칸 가면 그 자리의 이웃이 드러남, 두 칸 너머는 안 보임")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.recruit("blacksmith")
	run.recruit("cook")
	run.prologue = false
	var first: NightMapLogic = run.make_night_map()
	_check(first.day == 1 and not first.site_visible("w_t2"), "1일 밤: 서 2칸은 아직 안 보임")
	first.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	first.move_to("w_t1")
	first.resolve_battle(BattleOutcome.Result.VICTORY)
	first.go_home()
	run.end_night_map(first)
	run.finish_return()
	var next: NightMapLogic = run.make_night_map()
	_check(next.day == 2 and next.site_visible("w_t2") and next.site_visible("e_t1") and not next.site_visible("w_t4"), "2일 밤: 어젯밤 드러난 자리가 그대로 (1막 동안)")
	var shadow: NightMapLogic = _night(1)
	shadow.no_fog = true
	_check(shadow.site_visible("n_t23") and shadow.site_visible("s_tw8_3") and shadow.site_visible("p_sw") and not shadow.site_visible("h_moon_gate"), "칙령 「그림자 군주」: 안개 없음 (1일에도 모든 자리가 보임, 숨은 칸만 빼고)")


func _test_frontier_pins() -> void:
	var events: Array[NightEventData] = []
	var spring: NightMapLogic = _night(9, ["lord", "alchemist", "tax_officer"])
	spring.pins = {"w_t1": spring._make_pin("spring", "w_t1", events)}
	spring.move_to("w_t1")
	_check(spring.pin_options().map(func(o: Dictionary) -> String: return o.id) == ["spring", "leave"], "피의 샘: 도착하면 [마신다] / [떠나기] (값을 치르는 선택이라 버튼)")
	spring.act("spring")
	_check(spring.party_heal_pct == spring.rules.spring_heal_pct and spring.minutes == 30 + spring.rules.spring_minutes, "피의 샘: 파티 HP 40% · +1시간")
	_check(spring.can_camp() and spring.camp() != "" and not spring.can_camp() and spring.party_heal_pct == 40 + spring.rules.camp_heal_pct, "오스릭 야영: HP 25% · 밤에 1번")
	var convoy: NightMapLogic = _night(9, ["lord", "tax_officer"])
	convoy.pins = {"w_t1": convoy._make_pin("convoy", "w_t1", events)}
	convoy.loot["gold"] = 40
	convoy.move_to("w_t1", "bribe")
	_check(not convoy.is_waiting_battle() and convoy.pin_options().map(func(o: Dictionary) -> String: return o.id) == ["free", "drink"] and int(convoy.loot.gold) == 10, "핀치의 뇌물로 이동: 경비 통과 → 풀어 준다 / 피를 마신다")
	convoy.rules.artisan_chance_high = 1.0
	convoy.act("free")
	_check(int(convoy.loot.get("residents", 0)) == convoy.rules.convoy_residents and convoy.pin_at("w_t1").is_empty(), "풀어 주면 내일 영지민 +2")
	_check(convoy.specials.any(func(sp: Dictionary) -> bool: return sp.type == "artisan" and sp.kind in ["builder", "nun"]), "호송대에서 장인 (건축가 · 수녀, C-054)")
	var poor: NightMapLogic = _night(9, ["lord", "tax_officer"])
	poor.pins = {"w_t1": poor._make_pin("convoy", "w_t1", events)}
	poor.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	poor.move_to("w_t1", "bribe")
	_check(poor.is_waiting_battle() and int(poor.loot.get("gold", 0)) == 0, "금화가 모자라면 뇌물 없이 바로 전투")
	var owned: NightMapLogic = _night(9)
	owned.artisans_owned = ["miller"]
	owned._maybe_artisan("miller", 1.0)
	_check(owned.specials.is_empty(), "이미 있는 종류의 장인은 안 나옴")
	# 강적 무리 (C-117): 레벨 +1 · 이기면 보물상자
	var elite: NightMapLogic = _night(9)
	elite.pins = {"w_t1": elite._make_pin("elite", "w_t1", events)}
	elite.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_check(int(elite.pins.w_t1.level) == elite.site_level("w_t1") + 1 and NightMapLogic.PIN_GROUPS["elite"] == "elite", "강적 무리: 그 구역 무리 · 적 레벨 +1 · ☠ 묶음")
	elite.move_to("w_t1")
	elite.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(int(elite.loot.get("gold", 0)) > 0 and elite.pin_at("w_t1").is_empty(), "강적을 이기면 보물상자")
	# 현상수배 (자리마다)
	var wanted: NightMapLogic = _night(9)
	_check(wanted._wanted_site("grave_digger") == "" and not NightMapLogic.WANTED.any(func(w: Dictionary) -> bool: return String(w.id) == "grave_digger"), "남쪽 현상수배는 없음 (C-129: 남쪽 문지기 뼈 수도원장과 겹쳐 뺌)")
	_check(String(wanted._next_wanted().get("id", "")) == "black_powder" and wanted.site_realm(wanted._pick_site("wanted", true)) == "east", "첫 현상수배: 동쪽의 검은 화약")
	# 드워프 장소 (북 가지 고정 자리): 정찰 · 보급 창고 · 공방
	var dw: NightMapLogic = _night(18, ["lord"])
	dw.dwarf_rage = 50
	dw.place_pins()
	var depot: String = ""
	var scout: String = ""
	for at: String in dw.pins:
		if dw.pins[at].kind == "depot":
			depot = at
		elif dw.pins[at].kind == "scout":
			scout = at
	_check(depot != "" and scout != "" and dw.site_realm(depot) == "north" and dw.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "workshop"), "북쪽 가지: 정찰 · 보급 창고 · 공방 핀 (%s · %s)" % [scout, depot])
	_check(dw.rage_of(dw.pins[depot]) == 15, "분노 미리 알림: 창고 +15")
	var before_depot: String = dw.route("castle", depot).path[-2]
	_stand(dw, before_depot)
	dw.night_length = 99999
	dw.rng.seed = 1
	_check(dw.pin_tooltip(depot).contains("분노 50 → 65"), "살펴보기에 분노 50 → 65")
	dw.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	dw.move_to(depot)
	_check(dw.is_waiting_battle() and dw.rage_gain == 15 and dw.flags.has("looted:" + depot), "도착하면 바로 전투 · 분노 +15 · 털린 날 기록")
	dw.resolve_battle(BattleOutcome.Result.VICTORY)
	var rage_before: int = dw.rage_gain
	_check(dw.pin_options()[0].label.contains("적 Lv+1") and dw.pin_options()[0].label.contains("지면") and dw.loot_more_left(dw.pins[depot]) == 2, "핀 창 [더 털기] 미리 보기 (%s)" % dw.pin_options()[0].label)
	dw.act("fight")
	dw.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(int(dw.loot.get("plank", 0)) == dw.rules.depot_plank and not dw.pin_at(depot).is_empty() and dw.rage_gain == rage_before + dw.rules.loot_more_rage + dw.rules.rage_battle, "첫 털기: 판자 · 철 · 고기 · 분노 +5 (+ 영지 안 전투 +3), 한 번 더 털 수 있음")
	dw.act("fight")
	dw.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(dw.pin_at(depot).is_empty() and dw.rage_gain == rage_before + (dw.rules.loot_more_rage + dw.rules.rage_battle) * 2, "두 번째 털기까지 이기면 핀 끝")
	_check(not dw.dwarf_site_ready(depot, "depot"), "보급 창고는 3일 뒤 다시")
	# 정찰: 가까운 안 보이는 자리 3곳
	var sc: NightMapLogic = _night(18, ["lord"])
	sc.rules.scout_caught = 0.0
	_stand(sc, scout)
	sc.pins = {scout: sc._make_pin("scout", scout, events)}
	var hidden_before: int = sc.map.sites.filter(func(s: Dictionary) -> bool: return not sc.site_visible(String(s.id))).size()
	sc.act("scout")
	var hidden_after: int = sc.map.sites.filter(func(s: Dictionary) -> bool: return not sc.site_visible(String(s.id))).size()
	_check(hidden_before - hidden_after == 3, "드워프 국경 정찰: 안 보이는 자리 3곳 드러냄 (%d → %d)" % [hidden_before, hidden_after])
	# 런: 분노 60↑ → 북쪽에서 가장 깊이 연 거점 포위 예고 → 못 막으면 그 포탈이 닫힘
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.field_flags["base_open:n_t14"] = true
	run.dwarf_rage = 55
	var n: NightMapLogic = run.make_night_map()
	n.rage_gain = 20
	n.realms_visited = ["north"]
	n.blood_spent = 5
	var blood_before: int = run.territory.blood
	run.end_night_map(n)
	_check(run.dwarf_rage == 75 and int(run.realm_rage.north) == 75 and run.siege.get("site", "") == "n_t14" and int(run.siege.day) == n.day + 1, "북 영지 분노 55 + 20 = 75 (간 영지는 안 식음) → 다음 밤 가장 깊이 연 거점 포위 예고")
	_check(run.territory.blood == maxi(blood_before - 5, 0) and run.last_night.notes.any(func(l: String) -> bool: return l.contains("오늘 밤")) and run.envoys == ["north"] and run.last_night.notes.any(func(l: String) -> bool: return l.contains("사신")), "지도 능력에 쓴 영지 피를 뺌 · 새벽 소식 예고 · 사신 (분노 60↑에서 한 번)")
	var sieged: NightMapLogic = _night(10)
	run.siege["day"] = 10
	sieged.flags = run.field_flags.duplicate()
	sieged.siege_site = "n_t14"
	sieged.place_pins()
	_check(sieged.pins.n_t14.kind == "siege" and (sieged.pins.n_t14.battles as Array).size() == 2, "포위된 밤: 그 거점에 포위 핀 (2웨이브)")
	var notes: Array[String] = []
	run._dwarf_dawn(sieged, notes)
	var after: NightMapLogic = _night(12)
	after.flags = run.field_flags.duplicate()
	var later: NightMapLogic = _night(13)
	later.flags = run.field_flags.duplicate()
	_check(int(run.field_flags.get("base_closed:n_t14", 0)) == 12 and not after.base_open("n_t14") and later.base_open("n_t14") and run.siege.is_empty() and notes.any(func(l: String) -> bool: return l.contains("포탈이 2일")), "못 막으면 그 거점의 포탈이 2일 닫힘 (10일 밤 포위 → 11 · 12일 밤 닫힘, 13일 밤 다시)")


func _test_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.recruit("blacksmith")
	run.recruit("cook")
	run.prologue = false
	var night: NightMapLogic = run.make_night_map()
	_check(night.day == 1 and night.clock_text() == "18:00" and night.night_length == 720 and night.pins.w_t1.battles == ["wolf|wolf"] and night.pins.w_t2.battles == ["wolf_alpha"], "1일 첫 밤: 18:00 (12시간), 고정 핀 2개 그대로 (C-064 · C-110)")
	_check(night.party_ids == ["lord"], "파티: 1일 밤은 영주 혼자 (C-099, 사냥 길드 없음)")
	var bn := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 14)
	bn.place_pins()
	_check(bn.pins.has("e_t17") and String(bn.pins.e_t17.kind) == "boss" and bn.pins.e_t17.battles == ["powder_bandit|gold_tooth_varg|bandit_raider"],
		"C-119: 보스 밤 · 28일 마감 없음 — 강한 몹은 늘 지도에 (동 문지기 자리의 금니 바르그)")
	var long: RunState = RunState.new(load("res://data/run/stage1_field.tres"))
	long.start()
	long.opening.skip()
	long.prologue = false
	long.night_index = 40
	_check(long.current_day() == 41 and long.next_night_day() == 42 and not long.is_finished() and long.has_next_night(), "밤 지도 런은 날짜 끝이 없음 (41일 밤도 있음) — 결전을 이겨야 1막 끝")
	night.loot = {"blood": 20, "gold": 10, "herb": 4, "residents": 2}
	night.suspicion = 8
	night.notes = ["세바스: 어젯밤 여행자 한 분이 길을 잃으셨다고 합니다."]
	night.minutes = night.night_length + 1
	night.wins = 2  # 이긴 전투가 있어야 칙령 보상 (rewards.md 3장)
	var blood_before: int = run.territory.blood
	var suspicion_before: int = run.territory.suspicion
	var gained: Dictionary = run.end_night_map(night)
	_check(gained.blood == 14 and gained.gold == 7 and gained.residents == 2, "06:00 이후 귀환: 30% 손실 (영지민은 그대로)")
	_check(run.territory.blood == mini(blood_before + 14, run.territory.blood_cap()), "피는 영지로")
	_check(run.territory.suspicion == suspicion_before + roundi(8 * 0.9), "다음 날 의심 +8 (통치 저울 보통 −10% → +7, C-157)")
	var notes: Array = run.last_night.get("notes", [])
	var plain_notes: Array = notes.filter(func(n: String) -> bool: return not n.begins_with("✦") and not n.begins_with("★"))  # 퀘스트 줄 (C-141)은 빼고
	_check(plain_notes.size() == 2 and String(plain_notes[0]).contains("여행자"), "새벽 소식: 세바스 한 줄 + 수군거림")
	_check(run.night_done and run.picks_left == 1 and run.night_wins == 2, "밤 끝 → 칙령 보상 1번 (이긴 전투 2)")
	run.finish_return()
	_check(run.current_day() == 2, "2일 밤")
	var day2: NightMapLogic = run.make_night_map()
	_check(day2.recruit_points.is_empty() and day2.pins.has("e_t1") and day2.pins.e_t1.kind == "bandit", "2일 밤 지도: 동 1칸 도적 야영지 (튜토리얼 밤 구출은 없음, C-099)")
	# 구출 · 드워프 의뢰 데이터의 자리가 지도에 있음
	for file_name in DirAccess.get_files_at("res://data/rescues/"):
		var res: Resource = load("res://data/rescues/" + file_name.trim_suffix(".remap"))
		var at: String = String(res.get("site")) if res != null else ""
		if at != "" and day2.map.site(at).is_empty():
			_check(false, "구출 %s: 자리 %s가 지도에 없음" % [file_name, at])
	_check(not day2.map.site(day2.rules.favor_quest_site).is_empty() and day2.site_realm(day2.rules.favor_quest_site) == "north", "드워프 의뢰 자리가 북쪽에 있음")


## C-320: 곁가지를 줄여도 있어야 할 자리 · 없어진 자리에 있던 밤 중단 저장
func _test_gone_sites() -> void:
	var night: NightMapLogic = _night(6)
	var map: NightMapData = night.map
	var need: Array[String] = [night.rules.favor_quest_site]
	for r: RescueData in RunState.rescues():
		if r.site != "":
			need.append(r.site)
	need.append_array(NightMapLogic.SIDE_PATH.keys())
	var missing: Array = need.filter(func(id: String) -> bool: return map.site(id).is_empty())
	_check(missing.is_empty(), "구출 · 드워프 의뢰 · 2일 밤 옆길 자리 %d곳이 모두 있음 %s" % [need.size(), str(missing)])
	for kind: String in ["scout", "depot", "workshop", "altar"]:
		_check(map.sites.any(func(s: Dictionary) -> bool: return map.pin_kinds(String(s.id)).has(kind)), "%s 자리가 있음" % kind)
	_check(night._wanted_site("black_powder") == "e_b4_1" and night._wanted_site("iron_howl") == "w_b5_1", "현상수배 자리 2 (동 검은 화약 · 서 쇠울음)")
	_check(map.sites.any(func(s: Dictionary) -> bool: return bool(s.get("crystal", false))), "수정 동굴이 있음")
	var gone: Dictionary = NightMapLogic.gone_sites()
	_check(gone.size() == 283 and gone.keys().all(func(id: String) -> bool: return map.site(id).is_empty() and not map.site(String(gone[id])).is_empty()), "없어진 자리 283: 지도에 없고 대신 설 자리는 있음")
	# 없어진 자리에 서 있던 저장
	var at: String = "n_tw2_1"
	var stand: String = String(gone[at])
	night.west_only = false
	night.site = at
	night.home_site = "w_t7"
	night.flags = {"seen:" + at: true, "held:e_tw2_1": "road", "used:e_tw2_1": true, "twig_taken:s_tw2_1": true, "shown:s_tw2_1": true, "seen:w_t1": true}
	night.visited.assign(["n_t1", at])
	night.walked = {"n_t1|n_t2": true, "n_t2|n_tw2_1": true}
	night.recruit_points = {at: "x", "w_t2": "y"}
	night.rescue_pins = {at: {"id": "x"}}
	night.pins = {"w_t2": {"kind": "beast", "site": "w_t2", "battles": ["wolf"], "index": 0, "level": 1, "done": false}}
	var gone_ids: Array = gone.keys()
	night.pins[at] = {"kind": "beast", "site": at, "battles": ["wolf"], "index": 0, "level": 1, "done": false}
	night.pins[gone_ids[1]] = {"kind": "base_quest", "site": gone_ids[1], "battles": ["wolf"], "index": 0, "level": 5, "done": false, "base": "w_t7", "title": "의뢰"}
	night.pins[gone_ids[2]] = {"kind": "side_fight", "site": gone_ids[2], "battles": ["ore_beast"], "index": 0, "level": 5, "done": false, "side": NightMapLogic.SIDE_MINER, "sstep": 1}
	night.pins[gone_ids[3]] = {"kind": "side", "site": gone_ids[3], "battles": [], "index": 0, "level": 5, "done": false, "side": NightMapLogic.SIDE_OUTRIDER, "sstep": 0, "side_clue": "south"}
	night.pins[gone_ids[4]] = {"kind": "base_quest", "site": gone_ids[4], "battles": ["wolf"], "index": 1, "level": 5, "done": true, "base": "e_t7"}
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(back.site == stand and back.home_site == "w_t7" and back.site_seen(stand) and back.visited == (["n_t1", stand] as Array[String]), "대신 설 자리에 서 있음 (%s → %s)" % [at, back.site])
	_check(not back.movable_neighbors().is_empty() and back.home_from(back.site) >= 0, "거기서 옮겨 갈 수 있고 돌아갈 수 있음")
	var ids: Array = back.pins.keys() + back.recruit_points.keys() + back.rescue_pins.keys()
	for key: String in back.walked:
		ids.append_array(Array(key.split("|")))
	for key: String in back.flags:
		ids.append(key.get_slice(":", 1))
	_check(not ids.any(func(id: String) -> bool: return gone.has(id)), "없어진 자리의 핀 · 깃발 · 지나온 길 · 구출이 없음")
	_check(back.pins.has("w_t2") and back.recruit_points.has("w_t2") and back.walked.size() == 1 and back.flags.has("seen:w_t1"), "남은 자리의 것은 그대로")
	_check(not back.flags.has("held:e_t2") and not back.flags.has("used:e_t2") and not back.flags.has("twig_taken:s_t2"), "없어진 자리의 깃발을 대신 설 자리로 옮기지 않음")
	var kinds: Dictionary = {}
	for id: String in back.pins:
		var pin: Dictionary = back.pins[id]
		_check(String(pin.site) == id, "핀 자리 = 키 (%s)" % id)
		kinds["clue" if pin.has("side_clue") else String(pin.kind)] = map.site(id)
	_check(back.pins.size() == 4 and kinds.has("base_quest") and night.sites_within("w_t7", 2).has(String(kinds.base_quest.id)), "거점 의뢰는 그 거점 2칸 안의 남은 자리로, 끝난 의뢰는 버림")
	_check(kinds.has("side_fight") and kinds.side_fight.realm == "north" and bool(kinds.side_fight.twig_end) and kinds.has("clue") and kinds.clue.realm == "south" and bool(kinds.clue.twig_end), "진행 중 서브 퀘스트는 같은 조건의 잔가지 끝으로")
	# 런: 없어진 자리의 깃발이 있어도 옛 지도 저장으로 보고 다 지우면 안 됨
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.field_flags = {"seen:" + at: true, "used:" + at: true, "base_open:w_t7": true, "slain:w_t5": true}
	saved.deploy_site = "w_t7"
	var copy: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(copy.field_flags.has("base_open:w_t7") and copy.field_flags.has("slain:w_t5") and copy.deploy_site == "w_t7" and not copy.field_flags.has("seen:" + at) and not copy.field_flags.has("used:" + at), "런 깃발: 없어진 자리 것만 버리고 거점 · 강한 몹 · 출전 위치는 그대로")


func _test_suspend() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.pins.erase("w_t1")
	night.move_to("w_t1")
	night.loot = {"blood": 7}
	night.suspicion = 2
	night.base_rested = true
	night.flags = {"base_open:n_t7": true, "looted:n_b4_2": 12, "gate:west": true, "twig_taken:w_tw8_3": true}
	var text: String = JSON.stringify(night.to_dict())
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(text), load("res://data/field/rules.tres"))
	_check(back.site == "w_t1" and back.minutes == 30 and back.pins.size() == night.pins.size(), "자리 · 시계 · 핀 그대로")
	_check(back.loot.blood == 7 and back.suspicion == 2 and back.base_open("n_t7") and back.gate_cleared("west") and back.blood_pool == 100 and back.base_rested, "전리품 · 의심 · 열린 거점 · 문지기 · 영지 피 · 쉬었나")
	_check(back.clock_text() == night.clock_text() and back.night_length == night.night_length, "시각 · 밤 길이")
	# 옛 지도 (C-117 전)의 저장: 밤 지도 깃발을 비우고 읽음
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.field_flags = {"seen:forest_path": true, "outpost:bat_tower": true, "wanted:grave_digger": true}
	saved.deploy_site = "bat_tower"
	var old := RunState.from_dict(run.plan, saved)
	_check(old.field_flags.is_empty() and old.deploy_site == "castle", "옛 저장: 지금 지도에 없는 자리의 깃발이 있으면 밤 지도 깃발 · 출전 위치를 비움")
	run.field_flags = {"seen:w_t1": true, "base_open:n_t7": true}
	var fresh := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(fresh.field_flags.size() == 2, "새 지도의 저장은 그대로")


func _test_event_data() -> void:
	var night: NightMapLogic = _night(6)
	var events: Array[NightEventData] = night.load_events()
	var normal: int = events.filter(func(e: NightEventData) -> bool: return e.stage == 1 and e.condition == "").size()
	_check(normal == 5, "1단계 글 이벤트 5개 (C-049 답: 먼저 5개)")
	_check(events.any(func(e: NightEventData) -> bool: return e.id == "traveler" and e.choices.size() == 3), "나그네 선택지 3개")
	for e in events:
		_check(not e.choices.is_empty() and e.text != "", "%s: 글 · 선택지" % e.id)


## C-064: 쉰 밤만큼 튜토리얼 밤이 다음에 나가는 밤으로 밀림
func _test_tutorial_slide() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	_check(run.opening.active() and run.main_quest_stage() == 1 and run.main_quest_line().begins_with("서장 1/20"), "새 게임: 서장 1/20 (메인 퀘스트 줄)")
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	_check(night.west_only and night.pins.has("w_t1") and night.pins.w_t2.battles == ["wolf_alpha"], "서장 밤: 서쪽만 · 1밤 고정 핀")
	night.returned = true
	run.end_night_map(night)
	_check(run.picks_left == 0, "서장 1밤은 전리품 없음 (송곳니를 잡은 밤에만)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.opening.active() and copy.opening.done == run.opening.done, "저장: 서장 진행")
	var old: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	old.erase("opening")
	_check(not RunState.from_dict(run.plan, old).opening.active(), "옛 저장 (서장 없음)은 건너뜀")
## C-097 · C-117: 서 짙은 숲 시야 1 · 늑대 무리가 다가옴 / 동 큰길 의심 +1 · 금화 ×1.5 / 남 지하 1 → 2 → 3층 (적 +1 · 피 ×1.5) / 북 경보 3 → 남은 북쪽 +1 · 순찰대 · 갱도 철광석 ×2
func _test_faces() -> void:
	var map: NightMapData = load(MAP)
	var no_events: Array[NightEventData] = []
	for realm in REALMS:
		var info: Dictionary = NightMapData.REALMS[realm]
		_check(String(info.name) != "" and String(info.rule) != "" and String(info.motto) != "" and info.color is Color, "%s 규칙 한 줄: %s" % [info.name, info.rule])
	# 짙은 숲 시야
	var fog: NightMapLogic = _night(9)
	_check(fog.sight_of("w_t2") == 1 and fog.sight_of("e_t2") == 2 and fog.site_visible("e_t2") and not fog.site_visible("w_t2") and fog.site_rule_note("w_t2").contains("짙은 숲"), "안개: 서는 바로 옆 칸만, 다른 영지는 2칸")
	# 늑대 무리가 다가옴
	var wolves: NightMapLogic = _night(6)
	wolves.place_pins()
	var packs: Array = wolves.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "wolfpack" and bool(p.get("moving", false)))
	_check(packs.size() == 1 and wolves.site_realm(String(packs[0].site)) == "west" and int(map.site(String(packs[0].site)).near_k) >= 5, "4일부터 서쪽 (경계 5칸부터)에 움직이는 늑대 무리 하나")
	var tut: NightMapLogic = _night(1, ["lord"], 22 * 60)
	tut.place_pins()
	_check(not tut.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "튜토리얼 밤 (1~3일)엔 늑대 무리 없음")
	var hunt: NightMapLogic = _night(9)
	var pack: Dictionary = hunt._make_pin("wolfpack", "w_t4", no_events)
	pack.moving = true
	hunt.pins = {"w_t4": pack}
	var requests: Array[Dictionary] = []
	hunt.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	hunt.move_to("w_t1")
	_check(hunt.pins.has("w_t3") and hunt.pins.w_t3.kind == "wolfpack" and requests.is_empty(), "영주가 서쪽에서 움직이면 늑대 무리가 한 칸 다가옴 (4칸 → 3칸)")
	hunt.move_to("w_t2")
	_check(requests.size() == 1 and requests[0].initiative == EncounterData.Initiative.ENEMY_FIRST and hunt.pins.has("w_t2") and hunt.pins.w_t2.kind == "wolfpack", "영주 자리로 들어오면 덮침 (적 선제)")
	hunt.resolve_battle(BattleOutcome.Result.VICTORY)
	var calm: NightMapLogic = _night(6)
	var pack2: Dictionary = calm._make_pin("wolfpack", "w_t4", no_events)
	pack2.moving = true
	calm.pins = {"w_t4": pack2}
	calm.move_to("e_t1")
	_check(calm.pins.has("w_t4"), "영주가 서쪽이 아니면 늑대 무리는 그 자리")
	# 동 · 눈에 띔
	var road: NightMapLogic = _night(6)
	road.night_length = 99999
	_stand(road, "e_t2")
	road.pins = {"e_t3": _pin("patrol", "e_t3", ["road_patrol|road_patrol"]), "e_b0_1": _pin("beast", "e_b0_1", ["bandit"])}
	var asks: Array[Dictionary] = []
	road.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	road.move_to("e_t3")
	_check(asks.size() == 1 and is_equal_approx(float(asks[0].gold_mult), 1.5) and is_equal_approx(float(asks[0].blood_mult), 1.0), "큰길 (동 줄기) 전투: 금화 ×1.5")
	road.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(road.suspicion == 1, "큰길에서 싸우면 내일 의심 +1")
	road.move_to("e_b0_1")
	road.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(asks.size() == 2 and is_equal_approx(float(asks[1].gold_mult), 1.0) and road.suspicion == 1, "가지 칸은 의심 없음 · 금화 그대로")
	# 남 · 아래로
	var deep: NightMapLogic = _night(9)
	deep.night_length = 99999
	_stand(deep, "s_tw8_2")
	deep.pins = {"s_tw8_3": _pin("ruin", "s_tw8_3", ["ghoul"], deep.site_level("s_tw8_3"))}
	var down: Array[Dictionary] = []
	deep.battle_requested.connect(func(r: Dictionary) -> void: down.append(r))
	_check(not deep.can_move("s_t8") and deep.can_move("s_tw8_3") and deep.step_minutes("s_tw8_3") == 30 and int(map.site("s_tw8_1").enemy_level) + 2 == int(map.site("s_tw8_3").enemy_level), "지하는 한 층씩 (2층에서 줄기로 바로 못 감) · 3층은 1층보다 적 +2레벨")
	deep.move_to("s_tw8_3")
	_check(down.size() == 1 and is_equal_approx(float(down[0].blood_mult), 2.25) and deep.site_rule_note("s_tw8_3").contains("지하 3층"), "지하 3층: 피 ×2.25")
	# 전투 보상 배율 (EncounterData → BattleLogic)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	var enc: EncounterData = run.make_field_encounter(["bandit", "bandit"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var plain: DarkBattleLogic = DarkBattleLogic.from_encounter(enc, run)
	enc.gold_mult = 1.5
	enc.blood_mult = 2.25
	var rich: DarkBattleLogic = DarkBattleLogic.from_encounter(enc, run)
	for logic: DarkBattleLogic in [plain, rich]:
		for unit in logic.units:
			if unit.team == BattleUnit.Team.ENEMY:
				unit.hp = 0
	_check(rich.get_reward_gold() == roundi(plain.get_reward_gold() * 1.5) and rich.get_reward_blood() == roundi(plain.get_reward_blood() * 2.25) and plain.get_reward_gold() > 0, "보상 배율: 금화 %d → %d · 피 %d → %d" % [plain.get_reward_gold(), rich.get_reward_gold(), plain.get_reward_blood(), rich.get_reward_blood()])
	# 북 · 경보
	var bell: NightMapLogic = _night(18)
	bell.night_length = 99999
	_stand(bell, "n_t8")
	bell.pins = {"n_t9": _pin("patrol", "n_t9", ["dwarf_shield"]), "n_t10": _pin("patrol", "n_t10", ["dwarf_shield"]), "n_t11": _pin("patrol", "n_t11", ["dwarf_shield"]),
		"n_t12": bell._make_pin("beast", "n_t12", no_events), "n_t3": bell._make_pin("beast", "n_t3", no_events)}
	var far_level: int = int(bell.pins.n_t12.level)
	bell.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	bell.move_to("n_t9")
	_check(bell.alarm == 1, "드워프 칸에서 싸우면 경보 +1")
	bell.resolve_battle(BattleOutcome.Result.VICTORY)
	bell.move_to("n_t10")
	bell.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(bell.alarm == 2 and int(bell.pins.n_t12.level) == far_level, "경보 2 · 아직 레벨 그대로")
	bell.move_to("n_t11")
	bell.resolve_battle(BattleOutcome.Result.VICTORY)
	var patrols: Array = bell.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "patrol" and p.has("title"))
	_check(bell.alarm == 3 and int(bell.pins.n_t12.level) == far_level + 1 and patrols.size() == 1 and int(patrols[0].level) == bell.site_level(String(patrols[0].site)) + 1, "경보 3: 남은 북쪽 핀 적 +1레벨 · 드워프 순찰대 핀 (%s)" % (patrols[0].site if not patrols.is_empty() else "없음"))
	_check(bell.pin_tooltip("n_t12").contains("경보") and NightMapLogic.from_dict(bell.to_dict(), bell.rules).alarm == 3, "살펴보기에 경보 · 중단 저장에도")
	var ore: NightMapLogic = _night(6)
	_stand(ore, "n_tw8_1")
	ore.pins = {"n_tw8_1": ore._make_pin("gather", "n_tw8_1", no_events)}
	ore.act("gather:steel")
	_check(int(ore.loot.get("steel", 0)) == 4 and ore.alarm == 0 and ore.site_rule_note("n_tw8_1").contains("갱도"), "갱도 채집: 강철 2 × 2 · 경보 없음")


## C-098: 1~3일 늑대는 대상을 고를 때 30% 확률로 앞줄을 뛰어넘어 뒷줄을 문다. 4일부터는 안 함
func _test_back_bite() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.night_index = 2
	_give_hunters(run, ["warrior", "assassin", "archer"])  # C-099: 뒷줄 궁수가 있는 파티
	var counts: Array[int] = []
	for chance: float in [0.0, 0.3]:
		var back: int = 0
		var all: int = 0
		for seed_value in 30:
			var enc: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
			enc.back_bite_chance = chance
			enc.back_bite_enemies = PackedStringArray(["wolf", "wolf_alpha"])
			var logic := DarkBattleLogic.from_encounter(enc)
			logic.rng.seed = seed_value
			var wolf: BattleUnit = null
			for unit in logic.units:
				if unit.team == BattleUnit.Team.ENEMY:
					wolf = unit
			for i in 20:
				var target: BattleUnit = logic._ai_pick_target(wolf, wolf.data.ai, logic.get_skill_targets(wolf, wolf.data.basic_attack), wolf.data.basic_attack)
				all += 1
				if target != null and not target.is_front():
					back += 1
		counts.append(back * 100 / maxi(all, 1))
	_check(counts[0] == 0 and counts[1] >= 20 and counts[1] <= 40, "늑대 뒷줄 노림: 끄면 0%% · 30%%로 켜면 %d%% (근접인데 뒷줄)" % counts[1])
	var rules: FieldRules = load("res://data/field/rules.tres")
	var day3: NightMapLogic = _night(3, ["lord"], 22 * 60)
	var day4: NightMapLogic = _night(4)
	var asks: Array[Dictionary] = []
	for n: NightMapLogic in [day3, day4]:
		n.pins = {"w_t1": {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf"], "level": 2, "enemy_first": [], "index": 0, "event": "", "done": false}}
		n.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
		n.move_to("w_t1")
	_check(asks.size() == 2 and is_equal_approx(float(asks[0].back_bite), rules.back_bite_chance) and float(asks[1].back_bite) == 0.0, "3일까지만 (4일부터는 0)")
	var alpha: UnitData = load("res://data/enemies/wolf_alpha.tres")
	var wolf_data: UnitData = load("res://data/enemies/wolf.tres")
	_check(alpha.tier == BattleTypes.Tier.ELITE and alpha.skills.any(func(s: SkillData) -> bool: return s.id == "alpha_bite" and s.weight >= 2 and s.has_effect(BattleTypes.Effect.BLEED)) and alpha.max_hp > wolf_data.max_hp * 1.5, "늑대 우두머리: 정예 · 「물어뜯기」 무게 2 (예고 바) · 출혈 · HP 늑대 ×1.75")


## 사냥 길드 + 모험가 (C-099): 밤 파티 = 영주 + 모험가 (칸 = 길드 레벨). 새 모험가 id
func _give_hunters(run: RunState, jobs: Array, level: int = 0) -> Array[String]:
	var t: TerritoryLogic = run.territory
	t.buildings.append({"uid": t.next_uid, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": level if level > 0 else jobs.size(), "upgrading": false})
	t.next_uid += 1
	var ids: Array[String] = []
	for job: String in jobs:
		ids.append(run.add_hunter(3, job))
	return ids


func _test_dwarf_favor() -> void:
	var night: NightMapLogic = _night(16)
	night.dwarf_favor = 20
	night.pins[DWARF] = night._make_pin("abduct", DWARF, [])
	night.site = DWARF
	night.loot = {"gold": 60}
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var v := VillageLogic.new(night, night.village_data(DWARF))
	var elder: Array[Dictionary] = v.options("elder_hall")
	var steel_gift: Dictionary = elder.filter(func(o: Dictionary) -> bool: return o.id == "gift:steel")[0]
	_check(ids.has("enter_village") and ids.has("charm") and not ids.has("gift:gold") and not steel_gift.enabled and not v.is_open(v.data.building("market")), "드워프 교역 마을 (C-112): 핀은 들어가기 · 빼 오기, 선물은 장로 회관 (강철이 없으면 잠김) · 호감 30 전엔 시장 닫힘")
	v.act("elder_hall", "gift:gold")
	_check(night.favor_now() == 30 and int(night.loot.gold) == 10, "선물 금화 50 → 호감 20 → 30")
	_check(not v.options("elder_hall").any(func(o: Dictionary) -> bool: return o.id == "gift:gold") and v.options("market").any(func(o: Dictionary) -> bool: return o.id == "buy:steel"), "선물은 밤마다 1번 · 호감 30이면 강철 사기 (시장)")
	v.act("market", "buy:steel")
	_check(int(night.loot.get("steel", 0)) == 1 and int(night.loot.gold) == 2 and night.steel_bought == 1, "강철 1 = 금화 8")
	night.act("charm")
	_check(night.favor_now() == 0 and night.rage_gain > 0, "마을 빼 오기 = 약탈: 호감 −30")
	var angry: NightMapLogic = _night(16)
	angry.dwarf_rage = 60
	angry._add_favor(10, "테스트")
	_check(angry.favor_now() == 20, "분노 60↑인 동안 호감이 오르지 않음")
	var quest: NightMapLogic = _night(16)
	quest.favor_quest_open = true
	quest.place_pins()
	var qsite: String = quest.rules.favor_quest_site
	_check(not quest.pins.has(qsite) or quest.pins[qsite].kind != "dwarf_quest", "의뢰 핀은 저절로 안 생김 (C-112: 장로 회관에서 받음)")
	var qv := VillageLogic.new(quest, quest.village_data(DWARF))
	qv.act("elder_hall", "quest")
	_check(quest.pins.has(qsite) and quest.pins[qsite].kind == "dwarf_quest" and quest.is_battle_pin(quest.pins[qsite]) and quest.minutes == quest.rules.village_quest_minutes, "장로 회관 [의뢰를 받는다] (+10분) → 북쪽 가지에 드워프 의뢰 핀 (정예 광물 짐승)")
	_stand(quest, qsite)
	quest.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	quest.act("fight")
	quest.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not quest.favor_quest_done and quest.choice_asking(), "이긴 자리에서 꼭 고름")
	quest.act("after:people")
	_check(quest.favor_quest_done and quest.base_open(DWARF), "드워프 의뢰를 마치면 호감 + · 드워프 교역 마을의 포탈이 열림")
	# 런: 호감 60 → ★5 드워프 갱도장 (광산만)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	_check(run.dwarf_favor == 20, "호감 20에서 시작")
	run.dwarf_favor = 55
	var done: NightMapLogic = _night(16)
	done.favor_gain = 5
	done.favor_quest_done = true
	var notes: Array[String] = []
	run._dwarf_dawn(done, notes)
	var sup: Dictionary = run.sup_list[-1] if not run.sup_list.is_empty() else {}
	_check(run.dwarf_favor == 60 and int(sup.get("star", 0)) == 5 and Array(sup.get("fit", [])) == ["mine"] and notes.any(func(l: String) -> bool: return l.contains("드워프 갱도장")), "호감 60 → ★5 드워프 갱도장 (%s)" % [notes])
	_check(run.favor_quest_day == 16, "의뢰를 마친 날 → 3일 뒤 다시")
	run._dwarf_dawn(done, notes)
	_check(run.sup_list.size() == 1, "보상은 한 번만")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.dwarf_favor == run.dwarf_favor and copy.favor_rewards == [60], "호감 저장")


## C-118 털기 위험: 털 때마다 적 +1레벨 · 보상 ×1.5 누적 · 2번째 털기부터 정예 · 지면 그 자리에서 얻은 것을 다 잃음
func _test_loot_more() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.night_length = 99999
	night.rules.loot_more_elite_chance = 1.0
	night.rules.loot_more_good_chance = 1.0
	var camp: Dictionary = night._make_pin("bandit", "e_b0_1", [])
	_check(camp.battles.size() == 1 + night.rules.loot_more_max, "도적 야영지: 첫 전투 + 더 털기 %d번" % night.rules.loot_more_max)
	camp.level = 3
	night.pins = {"e_b0_1": camp}
	_stand(night, "e_t3")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("e_b0_1")
	_check(asks.size() == 1 and int(asks[0].enemy_level) == 3 and is_equal_approx(float(asks[0].gold_mult), 1.0), "첫 전투: 레벨 · 보상 그대로")
	night._add_loot("gold", 20)  # 첫 전투에서 얻은 것
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	var label: String = night.pin_options()[0].label
	_check(label.begins_with("더 털기") and label.contains("적 Lv+1") and label.contains("보상 ×1.5") and label.contains("금고") and label.contains("지면") and not label.contains("정예"), "첫 털기 미리 보기: %s" % label)
	night.act("fight")
	_check(asks.size() == 2 and int(asks[1].enemy_level) == 4 and is_equal_approx(float(asks[1].gold_mult), 1.5) and is_equal_approx(float(asks[1].blood_mult), 1.5), "첫 털기: 적 +1레벨 · 보상 ×1.5")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(int(night.loot.gold) == 20 + night.rules.bandit_vault_gold and not night.pin_at("e_b0_1").is_empty(), "첫 털기를 이기면 금고, 한 번 더 털 수 있음")
	label = night.pin_options()[0].label
	_check(label.contains("적 Lv+2") and label.contains("정예 100%") and label.contains("보상 ×2.25") and night.pin_tooltip("e_b0_1").contains("더 털기:"), "두 번째 털기 미리 보기: %s" % label)
	var save: Dictionary = night.to_dict()
	night.act("fight")
	_check(asks.size() == 3 and int(asks[2].enemy_level) == 5 and is_equal_approx(float(asks[2].gold_mult), 2.25) and (asks[2].enemies as Array)[-1] == "bandit_raider", "두 번째 털기: 적 +2레벨 · 보상 ×2.25 · 정예가 섞임 (%s)" % [asks[2].enemies])
	var specials: int = night.specials.size()
	var kinds: int = night.loot.size()
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_at("e_b0_1").is_empty() and (night.specials.size() > specials or night.loot.size() > kinds), "끝까지 털면 좋은 보상 (확률 25%, 여기선 100%)")
	# 지면 다 잃음
	var lost: NightMapLogic = NightMapLogic.from_dict(save, night.rules)
	lost.rng.seed = 7
	lost.loot["wood"] = 5  # 다른 자리에서 얻은 것은 남음
	lost.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	lost.act("fight")
	lost.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(int(lost.loot.get("gold", 0)) == 0 and int(lost.loot.get("alch_oil", 0)) == 0 and int(lost.loot.get("wood", 0)) == 5, "털다가 지면 그 자리에서 얻은 것 (금화 · 금고)을 모두 잃음 (%s)" % [lost.loot])


## C-119 강한 몹: 경계 강적 · 문지기 · 핵심부가 밤마다 지도에. 문지기는 그 영지 흔적 3, 핵심부는 문지기 처치로 열림
func _test_strong() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.place_pins()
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
	_check(requests.is_empty() and night.site == "n_t17" and night.pin_options()[0].id == "locked" and not night.pin_options()[0].enabled and not night.can_move("n_t18"), "잠긴 문지기 자리: 전투 없음 · 여는 조건이 보임 · 안쪽은 못 감")
	night.act("pass")
	_check(not night.pin_at("n_t17").is_empty(), "물러나도 핀은 그대로")
	# 흔적: 살피기 · 지키는 적
	var c1: String = night.map.sites_by_role("clue1", "north")[0]
	var c2: String = night.map.sites_by_role("clue2", "north")[0]
	var c3: String = night.map.sites_by_role("clue3", "north")[0]
	_check(night.footprint_sites().has("n_t%d" % int(night.map.site(c1).near_k)) and night.footprint_sites().size() == 4, "발자국: 영지마다 다음 흔적 쪽 줄기 칸 (%s)" % [night.footprint_sites()])
	night.pins[c1].battles = []
	_stand(night, c1)
	var before: int = night.minutes
	_check(night.pin_options()[0].id == "search", "지키는 적이 없는 흔적: [살핀다]")
	night.act("search")
	_check(night.flags.has("clue:north:1") and night.clue_count("north") == 1 and night.minutes == before + night.rules.clue_search_minutes and night.rage_now("north") == night.rules.rage_clue and night.pin_at(c1).is_empty(), "살피면 흔적 1/3 (+10분 · 그 영지 분노 +5)")
	_check(night.footprint_sites().has("n_t%d" % int(night.map.site(c2).near_k)), "발자국이 다음 흔적 쪽으로 옮겨 감")
	night.pins[c2].battles = ["ore_beast"]
	_stand(night, night._road_neighbors(c2)[0])
	night.move_to(c2)
	_check(requests.size() == 1, "지키는 적이 있는 흔적: 도착하면 전투")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.clue_count("north") == 2 and night.pin_at(c2).is_empty(), "이기면 흔적 2/3")
	night.pins[c3].battles = []
	_stand(night, c3)
	var said: String = night.act("search")
	_check(night.clue_count("north") == 3 and said.contains("열렸다") and night.strong_state("n_t17") == "open", "흔적 3/3 → 문지기 자리가 열림 (%s)" % said)
	# 다음 밤: 흔적은 1막 동안 남고 문지기는 아무 밤에나
	var next: NightMapLogic = _night(7)
	next.night_length = 99999
	next.flags = night.flags.duplicate()
	next.place_pins()
	_check(next.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "clue").size() == 9 and next.strong_state("n_t17") == "open", "다음 밤: 찾은 흔적 자리는 보통 잔가지 끝 · 문지기는 열린 채")
	var asks: Array[Dictionary] = []
	next.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(next, "n_t16")
	next.move_to("n_t17")
	_check(asks.size() == 1 and (asks[0].enemies as Array).has("dwarf_commander") and int(asks[0].enemy_level) == 10 and asks[0].initiative == EncounterData.Initiative.PLAYER_FIRST, "열린 문지기: 도착하면 전투 (국경 사령관 Lv10)")
	next.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(next.flags.has("slain:n_t17") and next.gate_cleared("north") and next.strong_state("n_t17") == "slain" and next.strong_state("n_t23") == "locked" and next.rage_now("north") == next.rules.rage_gate_kill + next.rules.rage_battle, "문지기 처치: 다시 안 나옴 · 안쪽 길 · (북 핵심부는 1막 잠김, C-133) · 분노 +25 (+ 전투 +3)")
	var third: NightMapLogic = _night(8)
	third.flags = next.flags.duplicate()
	third.place_pins()
	_check(not third.pins.has("n_t17") or third.pins.n_t17.kind != "boss", "쓰러뜨린 강한 몹은 다음 밤에 없음")
	_check(third.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "clue" and third.site_realm(String(p.site)) == "north").is_empty() and not third.footprint_sites().any(func(s: String) -> bool: return s.begins_with("n_")), "문지기를 쓰러뜨린 영지엔 흔적 · 발자국이 더 없음")
	# 경계 강적
	var elite: NightMapLogic = _night(6)
	elite.night_length = 99999
	elite.place_pins()
	elite.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_stand(elite, "e_t4")
	elite.move_to("e_t5")
	elite.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(elite.flags.has("slain:e_t5") and elite.rage_now("east") == 0 and elite.specials.any(func(sp: Dictionary) -> bool: return sp.type == "trinket"), "경계 강적 (5칸) 처치: 장신구 (동은 분노 없음, C-134 — 넓히는 일로 셈)")
	# 튜토리얼 밤에도 강한 몹은 지도에
	var tut: NightMapLogic = _night(1, ["lord"], 22 * 60)
	tut.place_pins()
	_check(tut.pins.has("n_t17") and tut.pins.has("w_t23"), "1일 밤에도 강한 몹 · 핵심부가 지도에")


## C-119 영지 분노: 영지마다 0~100. 8칸부터의 전투 +3 · 털기 +5 · 흔적 +5 · 처치 +10 / +25 · 거점 마을 일 −10 · 안 간 밤 −15
func _test_realm_rage() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.pins = {"s_t7": _pin("beast", "s_t7", ["bandit"]), "s_t8": _pin("beast", "s_t8", ["bandit"])}
	_stand(night, "s_t6")
	night.move_to("s_t7")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.rage_now("south") == 0 and night.realms_visited == ["south"], "7칸까지의 전투는 분노 없음 · 발을 들인 영지 기록")
	night.move_to("s_t8")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.rage_now("south") == night.rules.rage_battle and night.rage_now("west") == 0, "8칸부터의 전투: 그 영지 분노 +3 (다른 영지는 그대로)")
	night.pins["s_t14"] = night._make_pin("base", "s_t14", [])
	_stand(night, "s_t14")
	night.rage_gains["south"] = 20
	night.loot = {"gold": 100}
	var deed: Array = night.pin_options().filter(func(o: Dictionary) -> bool: return String(o.id) in ["base_gift", "base_quest", "base_fight"])
	if not deed.is_empty() and String(deed[0].id) == "base_gift":
		night.act("base_gift")
		_check(night.rage_now("south") == 10, "거점 마을 선물: 그 영지 분노 −10")
	var tut: NightMapLogic = _night(2)
	tut.west_only = true
	tut._add_rage(10, "테스트", "south")
	_check(tut.rage_now("south") == 0, "서장 (송곳니 전, 서쪽만)엔 분노가 안 오름 (C-143)")
	# 30↑: 적 +1레벨 · 순찰대
	var calm: NightMapLogic = _night(6)
	var hot: NightMapLogic = _night(6)
	hot.rage = {"south": 35}
	hot.place_pins()
	var patrols: Array = hot.pins.values().filter(func(p: Dictionary) -> bool: return String(p.get("title", "")) == "성난 순찰대")
	_check(hot.site_level("s_t9") == calm.site_level("s_t9") + 1 and hot.site_level("e_t9") == calm.site_level("e_t9") and patrols.size() == 1 and hot.site_realm(String(patrols[0].site)) == "south", "분노 30↑: 그 영지 적 +1레벨 · 성난 순찰대 핀 하나")
	# 런: 안 간 밤 −15 · 60 포위 · 사신 · 100 반격 2일
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	run.night_index = 5
	run.realm_rage = {"west": 40, "south": 58, "east": 0, "north": 0}
	run.field_flags["base_open:s_t7"] = true
	run.field_flags["base_open:s_t14"] = true
	var n: NightMapLogic = run.make_night_map()
	_check(n.rage_now("south") == 58 and n.rage_now("west") == 40, "밤이 시작할 때 영지 분노 넷을 넘겨받음")
	n.realms_visited = ["south"]
	n.rage_gains = {"south": 6}
	var notes: Array[String] = []
	run._dwarf_dawn(n, notes)
	_check(int(run.realm_rage.south) == 64 and int(run.realm_rage.west) == 25 and int(run.realm_rage.east) == 0, "새벽: 간 영지는 오른 만큼 · 안 간 영지는 −15 (40 → 25) · 동은 분노 없음 (C-134)")
	_check(String(run.siege.get("site", "")) == "s_t14" and int(run.siege.day) == n.day + 1 and run.envoys == ["south"], "분노 60↑: 다음 밤 그 영지에서 가장 깊이 연 거점 포위 · 사신")
	_check(run.rage_text().contains("수도원령 64") and run.rage_text().contains("포위 예고"), "영지 분노 한 줄 (%s)" % run.rage_text())
	run.territory.gold = 500
	var paid: String = run.pay_envoy("south")
	_check(paid.contains("64 → 34") and int(run.realm_rage.south) == 34 and run.envoy_block("south") != "" and run.envoys_waiting().is_empty(), "사신 통행료: 분노 −30, 영지마다 한 번")
	run.realm_rage["west"] = 97
	var n2: NightMapLogic = run.make_night_map()
	n2.realms_visited = ["west"]
	n2.rage_gains = {"west": 3}
	notes.clear()
	run._dwarf_dawn(n2, notes)
	_check(int(run.realm_rage.west) == 100 and String(run.counter.get("realm", "")) == "west" and int(run.counter.day) == n2.day + 3 and not bool(run.counter.finale) and notes.any(func(l: String) -> bool: return l.contains("2일 뒤 밤")), "분노 100: 2일 뒤 밤 반격 방어전 예고")
	_check(run.counter_text().contains("은갈기 부족") and run.counter_text().contains("진격까지") and not run.counter_due(), "화면 위 「○○ 진격까지 n일」 (%s)" % run.counter_text())
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(copy.realm_rage.west) == 100 and String(copy.counter.realm) == "west" and copy.envoys.has("paid:south") and int(copy.siege.day) == int(run.siege.day), "저장: 영지 분노 · 반격 예고 · 사신 · 포위")
	# 반격의 밤
	run.night_index = int(run.counter.day) - 2
	_check(run.counter_due() and run.counter_tonight() and run.hunters_due() and run.counter_text().contains("오늘 밤"), "반격의 밤: 해 질 녘에 군대가 옴 (교단의 진격 화면)")
	run.start_hunters({})
	_check(String(run.hunters.get("counter", "")) == "west" and (run.hunters.waves as Array).size() == 3 and int(run.hunters.waves[0].level) == 10, "반격 3웨이브 = 그 영지 군대 (분노 100이면 레벨 −2)")
	run.hunters.held = 3
	var gold: int = run.territory.gold
	var won: Array[String] = run.finish_hunters()
	_check(int(run.realm_rage.west) == run.rage_floor() and run.counter.is_empty() and run.territory.gold > gold and run.act_over == "" and won[0].contains("물리쳤"), "반격을 다 막으면 분노가 바닥까지 (C-135: 바닥 %d) · 전리품" % run.rage_floor())
	run.field_flags["base_open:w_t7"] = true
	run.counter = {"day": run.next_night_day(), "realm": "west", "finale": false}
	run.hunters = {}
	run.skip_hunters()
	var lost: Array[String] = run._finish_counter(0, {})
	_check(int(run.field_flags.get("base_closed:w_t7", 0)) > 0 and int(run.realm_rage.west) == 50 and run.act_over == "" and lost.any(func(l: String) -> bool: return l.contains("포탈이")), "반격을 못 막으면 (분노 100): 피해 + 그 영지 포탈 2일 닫힘 — 게임 오버는 아님")
	# 의심 경고 70 · 90
	var warn: Array[String] = []
	run.territory.suspicion = 72
	run._suspicion_warnings(warn)
	run._suspicion_warnings(warn)
	_check(warn.size() == 1 and warn[0].contains("의심 72"), "의심 70: 세바스 경고 한 번")
	run.territory.suspicion = 91
	run._suspicion_warnings(warn)
	_check(warn.size() == 2 and warn[1].contains("교단이 움직입니다"), "의심 90: 「교단이 움직입니다」")


## C-119 핵심부 결전: 확인 → 연속 전투 3 (성벽 → 안뜰 → 영주) · 준비 효과 3 · 이기면 1막 끝 · 지면 그 영지 분노 100 → 2일 뒤 반격 → 그 밤도 지면 게임 오버
func _test_finale() -> void:
	# C-133: 서 · 남 · 북 핵심부는 문지기를 잡아도 1막 내내 잠김
	var lock: NightMapLogic = _night(12, ["lord", "blacksmith"])
	lock.night_length = 99999
	lock.flags["gate:north"] = true
	lock.flags["slain:n_t17"] = true
	lock.place_pins()
	_stand(lock, "n_t23")
	var lock_ids: Array = lock.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(lock_ids == ["locked", "pass"] and String(lock.pin_options()[0].label).contains("2막") and lock.strong_state("n_t23") == "locked" and lock.pin_tooltip("n_t23").contains("2막"),
		"C-133: 북 문지기를 잡아도 핵심부는 잠김 「아직 이 땅의 주인과 싸울 때가 아니다. (2막)」 · [물러난다]만")
	lock.act("finale")
	_check(not lock.finale_fighting(), "잠긴 핵심부는 결전을 못 시작")
	var night: NightMapLogic = _night(12, ["lord", "blacksmith"])
	night.night_length = 99999
	night.flags["gate:east"] = true
	night.flags["slain:e_t17"] = true
	night.rage = {"east": 0, "west": 50, "north": 50, "south": 50}
	night.baron = {"k": 6, "base": 8, "gone": true}
	night.place_pins()
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(night, "e_t22")
	night.move_to("e_t23")
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(asks.is_empty() and ids == ["finale", "surrender", "pass"] and not night.pin_options()[1].enabled and night.pin_tooltip("e_t23").contains("결전"), "케일 남작령 핵심부: 도착해도 바로 안 싸움 — [결전] · [항복 권고 (⚑가 6칸에 멈춰 꺼짐, C-134)] · [물러난다]")
	_check(night.finale_notes("east").size() == 3, "확인 창에 준비 효과 3줄 (%s)" % [night.finale_notes("east")])
	night.act("finale")
	_check(asks.size() == 1 and bool(asks[0].finale) and (asks[0].enemies as Array).size() == 4 and int(asks[0].enemy_level) == 12 and (asks[0].reserves as Array).is_empty() and night.finale_fighting(), "결전 시작: 성벽 (적 4 · Lv12) — 준비 효과 없음")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not night.can_move("e_t22") and night.go_home() == "" and night.use_blood_return() == "" and night.pin_options().size() == 1 and night.pin_options()[0].label.contains("안뜰"), "결전 중엔 돌아갈 수 없음 · 다음 전투만")
	night.act("fight")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	night.act("fight")
	_check(asks.size() == 3 and (asks[2].enemies as Array).has("baron"), "세 번째 전투 = 영주 (베르톨트 케일)")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.finale_result == "won" and night.finale_realm == "east" and String(night.flags.get("act_won", "")) == "east" and night.returned, "셋을 다 이기면 결전 승리 · 밤 끝")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	run.night_index = 11
	run.end_night_map(night)
	_check(run.act_over == "won:east" and run.is_finished() and not run.has_next_night(), "런: 결전 승리 = 1막 끝")
	var end_lines: PackedStringArray = EndingText.lines_for("won:east", 12)
	_check(end_lines.size() >= 7 and end_lines[0].contains("베르톨트 케일") and end_lines[1] == EndingText.CHOICE and "\n".join(end_lines).contains("나라를 지으시죠") and "\n".join(end_lines).contains("카시안"),
		"엔딩 글 (C-132): 인장 반지 · 남작 처리 고르기 · 카시안 · 「나라를 지으시죠」")
	_check(EndingText.lines_for("exposed", 9)[-1].contains("들킨 영주") and EndingText.lines_for("conquered:east", 9)[1].contains("케일 가문 깃발"), "진 판의 글: 들킨 영주 · 함락 (케일 가문 깃발)")
	# 준비 효과: 거점 마을 호감 60↑ · 잠잠한 영지 둘 · 항복 권고
	var prep: NightMapLogic = _night(12, ["lord", "blacksmith"])
	prep.night_length = 99999
	prep.flags["gate:east"] = true
	prep.flags["favor:goblin_market"] = 70
	prep.rage = {"east": 10, "west": 0, "south": 5, "north": 80}
	prep.place_pins()
	var reqs: Array[Dictionary] = []
	prep.battle_requested.connect(func(r: Dictionary) -> void: reqs.append(r))
	_stand(prep, "e_t23")
	_check(prep.realm_favor("east") == 70 and prep.pin_options()[1].enabled, "남작군 ⚑가 출발 칸 (또는 아직 없음)이면 항복 권고가 켜짐 (C-134)")
	prep.act("surrender")
	_check(reqs.size() == 1 and int(prep.pins.e_t23.index) == 1 and (prep.pins.e_t23.battles[0] as String).split("|").size() == 3 and (reqs[0].reserves as Array) == ["were_scout"], "항복 권고 → 안뜰부터 · 호감 60↑ → 성벽 적 −1 · 잠잠한 영지 둘 → 원군 1 (%s · %s)" % [reqs[0].reserves, prep.pins.e_t23.battles[0]])
	# 패배 → 분노 100 → 2일 뒤 반격 → 지면 게임 오버
	prep.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(prep.finale_result == "lost" and prep.returned and prep.site == "castle", "결전 패배: 성으로 끌려옴 (게임 오버 아님)")
	var run2 := RunState.new(load("res://data/run/stage1_field.tres"))
	run2.start()
	run2.opening.skip()
	run2.prologue = false
	run2.night_index = 11
	run2.end_night_map(prep)
	_check(run2.act_over == "" and int(run2.realm_rage.east) == 0 and int(run2.baron_flag.get("k", -1)) == 2 and bool(run2.baron_flag.forced) and bool(run2.counter.finale) and int(run2.counter.day) == 15 and run2.counter_text() == "남작군 — 성까지 2칸", "런: 남작군 ⚑ 성 앞 2칸 (C-134) · 2일 뒤 밤 반격 (%s)" % run2.counter_text())
	run2.night_index = 13
	run2.start_hunters({})
	_check((run2.hunters.waves[2].enemies as Array).has("baron") and int(run2.hunters.waves[0].level) == 12, "결전 패배 뒤의 반격: 영주가 직접 옴 (Lv12)")
	run2.hunters.held = 1
	run2.finish_hunters()
	_check(run2.act_over == "conquered:east" and run2.is_finished(), "그 반격도 못 막으면 게임 오버 (1막 처음부터)")
	var run3 := RunState.new(load("res://data/run/stage1_field.tres"))
	run3.start()
	run3.opening.skip()
	run3.prologue = false
	run3.night_index = 11
	run3.realm_rage["west"] = 100
	run3.counter = {"day": 12, "realm": "west", "finale": true}
	run3.start_hunters({})
	run3.hunters.held = 3
	run3.finish_hunters()
	_check(run3.act_over == "" and int(run3.realm_rage.west) == 0 and run3.counter.is_empty(), "반격을 막으면 분노 0 — 결전에 다시 도전할 수 있음")
	# 교단의 진격: 못 막으면 「들킨 영주」
	var run4 := RunState.new(load("res://data/run/stage1_field.tres"))
	run4.start()
	run4.opening.skip()
	run4.prologue = false
	run4.night_index = 9
	run4.territory.secret.hunters_tonight = true
	run4.start_hunters({})
	_check(int(run4.hunters.waves[0].level) == 14 and not run4.hunters.has("counter"), "교단의 진격: 적 레벨 14 (핵심부 +2)")
	run4.hunters.held = 2
	run4.finish_hunters()
	_check(run4.act_over == "exposed", "교단의 진격을 못 막으면 「들킨 영주」로 1막 끝")


## C-129 밤의 전리품: 금색 보장 = 강한 몹 처치 · 가장 깊은 거점 (20칸) 첫 밤 · 포위 방어 승리 · 7승 · 현상수배 / 1~3승 금색 절반 / 문지기 밤만 두 번 (최대 2) / 첫 문지기 → 칙령 6번째 칸
func _test_spoils_fit() -> void:
	var make := func(wins: int, flags: Dictionary, held: bool = false) -> RunState:
		var r := RunState.new(load("res://data/run/stage1_field.tres"))
		r.rng.seed = 4
		r.start()
		r.opening.skip()
		r.prologue = false
		r.night_index = 5
		var n: NightMapLogic = r.make_night_map()
		n.wins = wins
		for key: String in flags:
			n.flags[key] = flags[key]
		if held:
			n.siege_result = "held"
		r.end_night_map(n)
		return r
	var plain: RunState = make.call(6, {})
	_check(plain.picks_left == 1 and not plain.edict_gold_guaranteed() and not plain.spoils_gold_night, "6승 밤: 한 번 고르기 · 금색 보장 아님")
	var seven: RunState = make.call(7, {})
	_check(seven.edict_gold_guaranteed() and seven.plan.edict_gold_wins == 7 and seven.plan.edict_low_wins_max == 3, "7승 밤: 금색 보장")
	var elite: RunState = make.call(2, {"slain:e_t5": true})
	_check(elite.spoils_gold_night and elite.gatekeeper_tonight == "" and elite.picks_left == 1 and elite.edict_gold_guaranteed() and not elite.is_bonus_pick(), "경계 강적 처치 밤: 금색 보장 · 한 번")
	var gate: RunState = make.call(2, {"slain:n_t17": true, "gate:north": true})
	_check(gate.gatekeeper_tonight == "국경 사령관" and gate.picks_left == 2 and not gate.is_bonus_pick() and gate.edict_gold_guaranteed(), "문지기 처치 밤: 두 번 고르기 (첫 번째도 금색 보장)")
	gate.picks_left = 1
	_check(gate.is_bonus_pick(), "두 번째 고르기 = 보너스 (유니크 후보)")
	var both: RunState = make.call(3, {"slain:n_t17": true, "gate:north": true, "slain:w_t5": true, "slain:e_t17": true, "gate:east": true})
	_check(both.picks_left == 2, "강한 몹을 여럿 잡아도 최대 2번")
	var deep: RunState = make.call(2, {"base_open:w_t20": true})
	var shallow: RunState = make.call(2, {"base_open:w_t7": true})
	_check(deep.spoils_gold_night and not shallow.spoils_gold_night, "가장 깊은 거점 (20칸)을 처음 연 밤만 금색 보장 (7칸 거점은 아님)")
	var again := RunState.new(load("res://data/run/stage1_field.tres"))
	again.start()
	again.opening.skip()
	again.prologue = false
	again.night_index = 6
	again.field_flags["base_open:w_t20"] = true
	var n2: NightMapLogic = again.make_night_map()
	n2.wins = 2
	again.end_night_map(n2)
	_check(not again.spoils_gold_night, "이미 열려 있던 거점은 다시 세지 않음")
	_check(make.call(1, {}, true).spoils_gold_night, "포위 방어 승리 밤: 금색 보장")
	var bounty: RunState = make.call(1, {"wanted:black_powder": true})
	_check(bounty.bounty_tonight and bounty.edict_gold_guaranteed(), "현상수배 처치 밤: 금색 보장")
	# 1~3승 금색 절반
	var low: RunState = make.call(3, {})
	var mid: RunState = make.call(4, {})
	var share := func(r: RunState) -> float:
		var gold: int = 0
		for i in 2000:
			for card_id: String in r._draw_edicts(1):
				if RunState.load_edict(card_id).grade >= BattleTypes.Grade.RARE:
					gold += 1
		return gold / 2000.0
	var low_share: float = share.call(low)
	var mid_share: float = share.call(mid)
	_check(low_share < mid_share * 0.75, "3승 밤은 희귀 · 유니크 절반 (%.3f vs 4승 %.3f)" % [low_share, mid_share])
	# 칙령 6번째 칸: 처음 문지기를 잡으면
	var before: int = plain.edict_slots()
	_check(gate.edict_slots() == before + 1, "첫 문지기 처치 → 칙령 칸 +1 (%d → %d)" % [before, gate.edict_slots()])
	# 저장 · 순서
	var copy := RunState.from_dict(gate.plan, JSON.parse_string(JSON.stringify(gate.to_dict())))
	_check(copy.gatekeeper_tonight == "국경 사령관" and copy.spoils_gold_night, "저장: 문지기 이름 · 금색 보장 밤")
	_check(gate._pick_rank("lord") == 0, "레벨업 고르기는 영주가 먼저")


## C-133: 메인퀘스트 5단계 (튜토리얼 → 감찰 → 동 흔적 → 동 문지기 → 결전) · 동 문지기 처치 = 「금니의 장부」 글 장면 + 일기
func _test_main_quest() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	run.night_index = 0
	_check(run.main_quest_stage() == 1 and run.main_quest_line().begins_with("서장"), "서장 동안: ① 서장 · 잿빛 송곳니")
	run.opening.skip()
	run.night_index = 4
	_check(run.main_quest_stage() == 2 and run.main_quest_line().contains("7일 감찰"), "서장 뒤: ② 장부에 오르기 — 7일 감찰 통과")
	run.territory.audit.result = {"done": true, "grade": "C"}
	_check(run.main_quest_stage() == 3 and run.main_quest_line().contains("흔적 0/3"), "감찰이 끝나면 (등급 상관없이): ③ 남작군을 막아라 — 흔적 0/3")
	run.field_flags["clue:east:1"] = true
	_check(run.main_quest_line({"clue:east:2": true}).contains("흔적 2/3"), "밤 동안엔 이 밤에 찾은 흔적도 셈")
	run.field_flags["clue:east:2"] = true
	run.field_flags["clue:east:3"] = true
	_check(run.main_quest_stage() == 4 and run.main_quest_line().contains("금니 바르그"), "동 흔적 3: ④ 금니의 장부")
	run.field_flags["gate:west"] = true
	_check(run.main_quest_stage() == 4, "다른 영지 문지기는 단계를 안 넘김")
	run.field_flags["gate:east"] = true
	_check(run.main_quest_stage() == 5 and run.main_quest_line().contains("케일 남작 결전"), "동 문지기 처치: ⑤ 변경의 첫 불")
	run.act_over = "won:east"
	_check(run.main_quest_line() == "", "1막 끝: 줄 없음")
	# 동 문지기 처치 → 글 장면 · 일기
	var night: NightMapLogic = _night(9)
	night.night_length = 99999
	for i in range(1, 4):
		night.flags["clue:east:%d" % i] = true
	night.place_pins()
	_stand(night, "e_t16")
	night.move_to("e_t17")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.gate_cleared("east") and night.story_pending == NightMapLogic.VARG_LEDGER and ResourceLoader.exists(NightMapLogic.VARG_LEDGER) and night.notes[0].contains("그 등불이 남작이 되어 있었다"),
		"동 문지기 처치: 「금니의 장부」 글 장면 + 새벽 소식 맨 위 일기")
	var story: StoryScript = load(NightMapLogic.VARG_LEDGER)
	var all: String = JSON.stringify(story.pages)
	_check(all.contains("수령 베르톨트 케일") and all.contains("C.V.") and all.contains("끝까지 가셔야"), "장부 · 카시안 서신 · 세바스 한마디")
	var north: NightMapLogic = _night(9)
	north.night_length = 99999
	for i in range(1, 4):
		north.flags["clue:north:%d" % i] = true
	north.place_pins()
	_stand(north, "n_t16")
	north.move_to("n_t17")
	north.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(north.gate_cleared("north") and north.story_pending == "", "다른 영지 문지기는 장면 없음")


func _baron_run(grade: String = "") -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.prologue = false
	run.night_index = 7
	if grade != "":
		run.territory.audit.result = {"done": true, "grade": grade}
	return run


## ⚑는 살아 있는 검문소 대장 칸 (5칸)을 건너뜀: 대장이 사라져 길이 열리면 안 됨
func _test_baron_skips_boss() -> void:
	var run: RunState = _baron_run()
	var notes: Array[String] = []
	run.baron_flag = {"k": 6, "base": 8, "day": 8}
	run._baron_dawn(11, false, notes)
	_check(int(run.baron_flag.k) == 4 and notes[-1].contains("6칸 → 4칸") and notes[-1].contains("5칸을 건너뜀"), "⚑가 대장 칸을 건너뜀 (%s)" % notes[-1])
	var night: NightMapLogic = run.make_night_map()
	_check(String(night.pins.get("e_t5", {}).get("kind", "")) == "boss" and String(night.pins.get("e_t4", {}).get("kind", "")) == "baron", "대장 핀과 남작군 핀이 둘 다 있음")
	run.baron_step_back(1)
	_check(int(run.baron_flag.k) == 6, "뒤로 물러날 때도 대장 칸엔 안 섬")
	run.baron_flag.k = 5
	_check(String(run.make_night_map().pins.get("e_t5", {}).get("kind", "")) == "boss", "⚑가 5칸이어도 대장 핀은 안 덮음")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(copy.baron_flag.k) == 6, "옛 저장의 5칸 ⚑는 6칸으로")
	run.field_flags["slain:e_t5"] = true
	run.baron_flag.k = 6
	run._baron_dawn(12, false, notes)
	_check(int(run.baron_flag.k) == 5, "대장을 잡은 뒤엔 5칸에도 섬")


## C-134: 동 영지 분노 대신 남작군 ⚑ — 넓히지 않으면 한 칸씩 성으로
func _test_baron_march() -> void:
	_test_baron_skips_boss()
	var run: RunState = _baron_run()
	run.field_flags["slain:e_t5"] = true  # 검문소 대장을 잡은 뒤: 5칸에도 섬
	var notes: Array[String] = []
	run._baron_dawn(7, false, notes)
	_check(run.baron_flag.is_empty() and run.baron_text() == "", "7일 새벽엔 아직 없음")
	run._baron_dawn(8, false, notes)
	_check(int(run.baron_flag.k) == 8 and int(run.baron_flag.base) == 8 and notes[-1].contains("창을 보냈군요") and run.rage_text().begins_with("남작군 — 성까지 8칸"), "8일 06:00 동 8칸에 금빛 깃발 · 세바스 (%s)" % run.rage_text())
	var ra: RunState = _baron_run("A")
	ra._baron_dawn(8, false, notes)
	var late: bool = ra.baron_flag.is_empty()
	ra._baron_dawn(10, false, notes)
	var rc: RunState = _baron_run("C")
	rc._baron_dawn(8, false, notes)
	_check(late and int(ra.baron_flag.k) == 8 and int(rc.baron_flag.k) == 7 and int(rc.baron_flag.base) == 7, "감찰 S · A면 10일에 · C면 8일 7칸에")
	notes.clear()
	run._baron_dawn(9, false, notes)
	_check(int(run.baron_flag.k) == 7 and notes[0].contains("8칸 → 7칸"), "넓힌 일 없는 밤 뒤 새벽: 1칸 다가옴")
	run._baron_dawn(10, true, notes)
	_check(int(run.baron_flag.k) == 7, "넓힌 밤 뒤엔 그대로")
	run.territory.suspicion = 65
	run._baron_dawn(11, false, notes)
	run.territory.suspicion = 0
	_check(int(run.baron_flag.k) == 5, "의심 감시 (60↑) 새벽은 2칸")
	run.territory.book.add_new(maxi(51 - run.territory.book.people.size(), 0), "native")
	run._baron_dawn(12, true, notes)
	var grew: int = int(run.baron_flag.k)
	run._baron_dawn(13, true, notes)
	_check(grew == 4 and int(run.baron_flag.k) == 4, "영지민이 처음 50명을 넘은 새벽 +1칸 (한 번)")
	# 넓히는 일
	var probe: NightMapLogic = run.make_night_map()
	var plain: bool = run._night_expanded(probe)
	probe.flags["clue:south:1"] = true
	var by_clue: bool = run._night_expanded(probe)
	probe.flags.erase("clue:south:1")
	probe.flags["base_open:w_t7"] = true
	var by_base: bool = run._night_expanded(probe)
	probe.flags.erase("base_open:w_t7")
	probe.east_wins = 3
	_check(not plain and by_clue and by_base and run._night_expanded(probe), "넓히는 일: 흔적 (어느 영지든) · 새 거점 · 동 전투 3번")
	# 밀어내기 전투
	var night: NightMapLogic = run.make_night_map()
	night.night_length = 99999
	_check(night.baron_site() == "e_t4" and String(night.pins.get("e_t4", {}).get("kind", "")) == "baron" and (night.pins.e_t4.battles as Array).size() == 2, "⚑ 칸에 「남작군」 핀 (2웨이브)")
	_stand(night, "e_t3")
	night.move_to("e_t4")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.baron_pushed and int(night.loot.get("gold", 0)) >= night.rules.baron_gold, "이기면 금화 +%d" % night.rules.baron_gold)
	var people: int = run.territory.book.people.size()
	run.end_night_map(night)
	_check(int(run.baron_flag.k) == 8 and run.spoils_gold_night and (run.last_night.notes as Array).any(func(l: String) -> bool: return l.contains("8칸으로 물러갔")), "⚑ 출발 칸 (8칸)으로 · 전리품 금색")
	notes.clear()
	run._baron_dawn(15, false, notes)
	_check(run.territory.book.people.size() == people + 2 and notes[0].contains("거기보단 낫겠지요") and int(run.baron_flag.k) == 7, "다음 새벽 영지민 +2 (남작령 사람들)")
	# 포위: 열린 거점 칸에 닿으면
	run.field_flags["base_open:e_t7"] = true
	run.siege = {}
	run.baron_flag.k = 8
	run._baron_dawn(16, false, notes)
	_check(int(run.baron_flag.k) == 7 and String(run.siege.get("site", "")) == "e_t7" and bool(run.siege.get("baron", false)) and int(run.siege.day) == 16, "⚑가 열린 거점 칸에 닿으면 그 밤 포위")
	var sn: NightMapLogic = run.make_night_map()
	sn.day = 16
	sn.siege_result = "held"
	run._dwarf_dawn(sn, notes)
	run._baron_dawn(17, false, notes)
	_check(int(run.baron_flag.k) == 8 and run.siege.is_empty(), "포위를 막으면 ⚑ 출발 칸")
	run._baron_dawn(18, true, notes)
	run.baron_flag.k = 8
	run._baron_dawn(19, false, notes)
	var lost_night: NightMapLogic = run.make_night_map()
	lost_night.day = 19
	run._dwarf_dawn(lost_night, notes)
	run._baron_dawn(20, true, notes)
	_check(int(run.field_flags.get("base_closed:e_t7", 0)) > 0 and int(run.baron_flag.k) == 6, "포위를 못 막으면 포탈 닫힘 · 다음 새벽 넓혀도 1칸")
	# 성에 닿은 밤 반격 방어전
	run.baron_flag.k = 1
	run._baron_dawn(21, false, notes)
	_check(int(run.baron_flag.k) == 0 and String(run.counter.get("realm", "")) == "east" and int(run.counter.day) == 21 and not bool(run.counter.finale), "⚑가 성 (0칸)에 닿은 그 밤 반격 방어전")
	var won: Array[String] = run._finish_counter(3, {})
	run._baron_dawn(22, false, notes)
	_check(won[0].contains("깃발은 출발 칸으로") and int(run.baron_flag.k) == 8 and int(run.realm_rage.east) == 0, "막으면 ⚑ 출발 칸 (그 새벽엔 안 움직임) · 금화")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(int(copy.baron_flag.k) == 8 and int(copy.baron_flag.base) == 8, "저장: ⚑")
	# 동 문지기 처치 → 멈춤 (그 자리로 항복 권고)
	run.baron_flag.k = 5
	run.field_flags["gate:east"] = true
	run._baron_dawn(23, false, notes)
	var gone_night: NightMapLogic = run.make_night_map()
	_check(bool(run.baron_flag.gone) and run.baron_text() == "" and gone_night.baron_site() == "" and gone_night.surrender_block("east").contains("5칸"), "동 문지기 처치: ⚑ 사라짐 · 멈춘 칸이 출발 칸이 아니면 항복 권고 안 됨")
	_check(gone_night.surrender_block("west") == "" or gone_night.surrender_block("west").contains("분노"), "다른 영지는 분노로")
	var rage: NightMapLogic = _night(9)
	rage._add_rage(10, "테스트", "east")
	_check(rage.rage_now("east") == 0, "동 영지는 분노가 안 오름")


## C-135: 영향력 = 열린 거점 + 강한 몹 × 2 + 영지민 25명마다 1 → 서 · 남 · 북 분노 바닥 = × 3
func _test_influence_floor() -> void:
	var run: RunState = _baron_run()
	for at in ["w_t7", "w_t14", "s_t7", "n_t7", "e_t7"]:
		run.field_flags["base_open:" + at] = true
	run.field_flags["slain:w_t5"] = true
	run.field_flags["slain:s_t5"] = true
	var book: ResidentBook = run.territory.book
	if book.people.size() < 50:
		book.add_new(50 - book.people.size(), "native")
	while book.people.size() > 50:
		book.people.pop_back()
	_check(run.influence() == 11 and run.rage_floor() == 33 and run.influence_tip().contains("열린 포탈 거점 5"), "거점 5 · 강한 몹 2 · 영지민 50 → 영향력 11 → 바닥 33")
	run.realm_rage = {"west": 0, "east": 0, "south": 40, "north": 70}
	var n: NightMapLogic = run.make_night_map()
	_check(n.rage_floor == 33 and n.rage_now("west") == 33 and n.rage_now("east") == 0, "밤에도 바닥 (동은 없음)")
	n.realms_visited = ["north"]
	n.rage_gains = {}
	var notes: Array[String] = []
	run._dwarf_dawn(n, notes)
	_check(int(run.realm_rage.west) == 33 and int(run.realm_rage.south) == 33 and int(run.realm_rage.east) == 0, "안 간 밤 −15도 바닥까지만 (40 → 33) · 0이던 서쪽은 바닥까지 올라감")
	_check(notes.any(func(l: String) -> bool: return l.contains("숲 경계를 넘는다")) and notes.any(func(l: String) -> bool: return l.contains("수도원 종이")) and run.influence_warned, "바닥이 처음 30을 넘은 새벽: 영지마다 세바스 한 줄")
	_check(notes.any(func(l: String) -> bool: return l.contains("남의 전쟁이어야지")), "사신 대사는 영지마다 (북)")
	_check(run.rage_text().contains("은갈기 부족령 33 (바닥 33)"), "분노 줄에 바닥 (%s)" % run.rage_text())
	run.territory.gold = 500
	run.pay_envoy("north")
	_check(int(run.realm_rage.north) == 40, "통행료 −30 (70 → 40)")
	run.tribute_day = -1
	run.pay_tribute("gold")
	_check(int(run.realm_rage.north) == 33, "공물 −15도 바닥까지만 (40 → 33)")
	notes.clear()
	run._dwarf_dawn(n, notes)
	_check(not notes.any(func(l: String) -> bool: return l.contains("숲 경계를 넘는다")), "바닥 경고는 한 번")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.influence_warned and copy.rage_floor() == 33, "저장")


func _test_trap_box() -> void:
	var run: RunState = _baron_run()
	run.night_index = run.territory.rules.audit_trap_day - 1
	var night: NightMapLogic = run.make_night_map()
	var boxes: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "trap_box")
	_check(night.trap_night and boxes.size() == 1 and int(night.map.site(String(boxes[0].site)).get("near_k", 9)) <= 2, "6일 밤: 성 둘레 잔가지 끝에 「수상한 상자」 (%s)" % (boxes[0].site if not boxes.is_empty() else "없음"))
	if boxes.is_empty():
		return
	var at: String = String(boxes[0].site)
	night.night_length = 99999
	_stand(night, at)
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	night.act("inspect_box")
	_check(ids == ["inspect_box", "pass"] and night.trap_cleared, "살펴 치움 (전투 없음)")
	var notes_run: RunState = _baron_run()
	notes_run.night_index = run.night_index
	notes_run.end_night_map(night)
	_check(notes_run.territory.audit.trap == "cleared" and (notes_run.last_night.notes as Array).any(func(l: String) -> bool: return l.contains("케일 성읍 상점 표식")), "치우면 새벽 일지")
	var missed: RunState = _baron_run()
	missed.night_index = run.night_index
	var n2: NightMapLogic = missed.make_night_map()
	missed.end_night_map(n2)
	_check(missed.territory.audit.trap == "missed", "못 치우면 7일 감찰에서 걸림")
	var rested: RunState = _baron_run()
	rested.night_index = run.night_index
	rested.rest_night()
	_check(rested.territory.audit.trap == "missed", "6일 밤을 쉬어도 못 치운 것")
	var other: RunState = _baron_run()
	other.night_index = 3
	_check(not other.make_night_map().trap_night, "다른 밤엔 없음")


func _test_road_open() -> void:
	var run: RunState = _baron_run()
	run.night_index = 9
	run.baron_flag = {"k": 6, "base": 8, "day": 8}
	run.territory.reasons.blockade = "on"
	var night: NightMapLogic = run.make_night_map()
	night.checkpoint_slain = true
	run.end_night_map(night)
	_check(run.territory.reasons.baron_seen and run.territory.reasons.blockade == "open" and run.territory.reasons.temp_market_day == night.day + 1, "검문소 대장을 쓰러뜨림 → 다음 날 임시 장날")
	var near: RunState = _baron_run()
	near.night_index = 9
	near.baron_flag = {"k": 4, "base": 8, "day": 8}
	near.end_night_map(near.make_night_map())
	_check(int(near.baron_flag.k) > 3 or near.territory.reasons.defense_advice == "due", "⚑ 3칸 이하 새벽 → 방어 권유 (k=%d)" % int(near.baron_flag.k))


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
	_check(q.main_stage == 2 and q.main_line().begins_with("장부에 오르기 · 에버른 가 공부 0/3") and q.main_line().ends_with(QuestRewards.skulls(2)), "② 장부에 오르기 · 에버른 가 공부 0/3 💀💀 (%s)" % q.main_line())
	_check(q.active_ids().has("sq_west") and q.pinned_ids().has("sq_west") and lines.any(func(l: String) -> bool: return l.begins_with("✦ 새 이야기")), "서장 뒤: ♛ 울음숲의 주인이 저절로 고정 · 「✦ 새 이야기」")
	_check(q.side_line("sq_west").contains("흔적 0/3"), "서 영지 서브 줄: 흔적 0/3 (%s)" % q.side_line("sq_west"))
	# 하위 단계 건너뛰기: 공부를 안 했어도 감찰이 끝나면 단계 끝 · 하위 단계마다 금화 15 · 「찾아온 사람들」
	var gold: int = run.territory.gold
	run.territory.audit.result = {"done": true, "grade": "C"}
	run.night_index = 6
	run.territory.day = 7
	lines.clear()
	q.update(lines)
	_check(q.main_stage == 3 and lines.any(func(l: String) -> bool: return l.begins_with("★ 끝: 장부에 오르기")), "감찰 끝 → ② 끝 (%s)" % [lines])
	_check(run.territory.gold >= gold + QuestRewards.STEP_GOLD * 2 + QuestRewards.row(2).gold, "하위 단계 금화 15 × 2 + 💀2 기본 금화 (%d → %d)" % [gold, run.territory.gold])
	_check(q.recruits.size() == 1 and not (q.recruits[0].picks as Array).is_empty(), "② 끝 → 「찾아온 사람들」 후보 (%s)" % [q.recruits])
	var pick: String = String(q.recruits[0].picks[0])
	var said: String = q.take_recruit(pick)
	_check(said != "" and run.territory.quest_board.recruit_gone.has(pick) and q.recruits.is_empty(), "한 명을 고름 → 합류 (또는 손님방) · 쪽지에 다시 안 나옴 (%s)" % said)
	_check(q.main_line().contains("낙인 찍힌 말") == false and q.main_line().contains("검문소 대장"), "8일 전엔 ③ 하위 단계가 검문소 대장부터 (%s)" % q.main_line())
	run.night_index = 7
	_check(q.main_line().contains("낙인 찍힌 말"), "8일부터 ③ 낙인 찍힌 말 (%s)" % q.main_line())
	run.field_flags["slain:e_t5"] = true
	_check(q.main_line().contains("케일 남작령 흔적"), "낙인을 건너뛰고 검문소 대장을 잡으면 그다음 단계로 (%s)" % q.main_line())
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
	_check(not run.start_quest_spoil().is_empty() and run.edict_gold_guaranteed() and run.picks_left == 1, "퀘스트 전리품 💀4 → 금색 1장 보장")
	run.skip_edict()
	_check(run.quest_spoil_now.is_empty() and not run.quest_rewards_pending(), "고르면 끝")
	# 밤: ⚔ 조우 핀 · 지나침 깃발
	var night: NightMapLogic = _night(9)
	night.night_length = 99999
	night.side_state = {}
	var at: String = night._side_site(NightMapLogic.SIDE_MEET["sq_n_trapped_wolf"])
	_check(at != "" and String(night.map.site(at).realm) == "west", "늑대인간 사냥꾼 자리: 서 영지 가지 (%s)" % at)
	var meet: Dictionary = _pin("side", at, [], 1, "sq_n_trapped_wolf")
	meet.side = "sq_n_trapped_wolf"
	night.pins[at] = meet
	night.site = at
	var options: Array = night.pin_options()
	var pass_opt: String = ""
	for o: Dictionary in options:
		if String(o.label).begins_with("지나간다"):
			pass_opt = String(o.id)
	_check(pass_opt != "", "조우 글 창에 [지나간다] (%s)" % [options.map(func(o: Dictionary) -> String: return String(o.label))])
	night.act(pass_opt)
	_check(int(night.flags.get("side:sq_n_trapped_wolf:pass", 0)) == 1, "지나감 → pass 1")
	_check(NightMapLogic.GROUP_ICONS.rest == "⛺" and NightMapLogic.GROUP_ICONS.side == "✦", "쉼터 ⛺ · 서브 ✦")


## 영지 realm에서 kind (branch · twig) 자리 중 붙은 줄기 칸이 from ~ to인 첫 자리
func _side_site(night: NightMapLogic, realm: String, from: int, to: int) -> String:
	for s in night.map.sites:
		if String(s.get("realm", "")) == realm and String(s.get("kind", "")) in ["branch", "twig"] and int(s.get("near_k", 0)) >= from and int(s.get("near_k", 0)) <= to:
			return String(s.id)
	return ""


func _test_familiar_land() -> void:
	var night: NightMapLogic = _night(6)
	_check(night.band_of("castle") == 0 and night.band_of("w_t1") == 1 and night.band_of("w_t7") == 1 and night.band_of("w_t8") == 2 and night.band_of("w_t14") == 2 and night.band_of("w_t15") == 3 and night.band_of("w_t17") == 3 and night.band_of("w_t18") == 4 and night.band_of("w_t23") == 4 and night.band_of("p_sw") == 2,
		"띠 (C-175): 성 0 · 1 ~ 7칸 1 · 8 ~ 14칸 2 · 15 ~ 17칸 3 · 18 ~ 23칸 4 · 대각선 포탈 2")
	var all_sites: Array = night.map.sites.map(func(s: Dictionary) -> String: return String(s.id))
	_check(all_sites.filter(func(id: String) -> bool: return night.familiar(id)) == ["castle"], "새 게임: 성만 익숙")
	var side1: String = _side_site(night, "west", 1, 7)
	var side2: String = _side_site(night, "west", 8, 14)
	night.flags["slain:w_t5"] = true
	_check(night.familiar("w_t1") and night.familiar("w_t7") and night.familiar(side1) and not night.familiar("w_t8") and not night.familiar(side2) and not night.familiar("e_t1"),
		"서 경계 강적 처치 → 서 1 ~ 7칸 (가지 · 잔가지 %s 포함) 익숙 · 8칸 · 동 1칸은 아님" % side1)
	_check(night.familiar_key_text("e_t1").contains("검문소 대장을") and night.familiar_key_text("w_t8").contains("바깥 거점") and night.familiar_key_text("w_t15").contains("달의 늑대를") and night.familiar_key_text("w_t18") == NightMapLogic.AUTO_LOCK_HARD and night.familiar_key_text("w_t3") == "",
		"툴팁: 동 1칸 「검문소 대장을 넘으면…」 · 8칸 바깥 거점 · 15칸 문지기 이름 · 18칸 늘 수동 (%s)" % night.familiar_key_text("e_t1"))
	night._open_base("w_t7")
	_check(not night.familiar("w_t8") and night.familiar_pending == "", "7칸 거점은 띠 2 열쇠가 아님")
	night._open_base("w_t14")
	_check(night.familiar("w_t8") and night.familiar("w_t14") and night.familiar(side2) and not night.familiar("w_t15") and night.familiar_pending.contains("바깥"), "14칸 거점을 열면 8 ~ 14칸 익숙 · 알림 (%s)" % night.familiar_pending)
	_check(night.familiar("p_sw") and night.familiar("p_wn") and not night.familiar("p_ne"), "대각선 포탈: 이어진 영지 한쪽 (서)만 익숙해도 익숙 · 서와 안 닿은 곳은 아님")
	night.familiar_pending = ""
	night._clear_gate("west")
	_check(night.familiar("w_t15") and night.familiar("w_t17") and not night.familiar("w_t18") and not night.familiar("w_t23") and night.familiar_pending.contains("깊은 곳"), "문지기 처치 → 3띠 15 ~ 17칸 · 4띠 18칸부터는 끝까지 아님")
	# [자동] 잠금: 익숙한 땅 보통 전투만 켜짐 · 강한 몹 · 결전 · 서장 전투 · 낯선 땅은 잠김
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.night_length = 99999
	night.pins = {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"], 1), "e_t1": _pin("bandit", "e_t1", ["bandit"], 1)}
	_stand(night, "w_t1")
	night.move_to("w_t2")
	night.act("fight")
	_check(asks.size() == 1 and bool(asks[0].auto_ok) and String(asks[0].auto_lock_text) == "", "익숙한 서 2칸 전투: [자동] 켤 수 있음")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_stand(night, "castle")
	night.move_to("e_t1")
	night.act("fight")
	_check(asks.size() == 2 and not bool(asks[1].auto_ok) and String(asks[1].auto_lock_text).contains("검문소 대장"), "동 1칸 전투: [자동] 잠김 + 이유")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	var boss: Dictionary = night._make_pin("boss", "w_t17", [])
	_check(night.auto_lock_text(boss) == NightMapLogic.AUTO_LOCK_HARD and night.auto_lock_text(_pin("beast", "w_t2"), 1) == NightMapLogic.AUTO_LOCK_HARD, "강한 몹 · 서장 전투는 익숙한 땅이어도 잠김")
	var enc := EncounterData.new()
	_check(enc.auto_ok and enc.auto_lock_text == "", "다른 전투 (영지 사건 · 전투 선택 메뉴)는 기본 [자동] 켤 수 있음")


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
	_check(not night.can_instant(guest) and not night.can_instant(night._make_pin("boss", "w_t17", [])), "손님 · 강한 몹은 즉결 없음")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_stand(night, "w_t1")
	night.move_to("w_t2")
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(asks.is_empty() and night.instant_asking() and ids == ["fight", "instant"], "도착 → [싸운다] / [즉결] 작은 창 (%s)" % [ids])
	_check(not night.can_move("w_t1") and night.move_block_reason("w_t1") == NightMapLogic.INSTANT_ASK_LINE and night.go_home() == "", "고르는 동안 못 떠남 (도망 없음)")
	var minutes: int = night.minutes
	night.act("instant")
	_check(asks.size() == 1 and bool(asks[0].get("instant", false)) and not night.instant_asking(), "[즉결] → 요청에 instant")
	# 즉결 = 같은 시드의 [자동] 전투 (전투 화면과 같은 BattleLogic)
	var hp_before: Dictionary = run.hp.duplicate()
	var quick: DarkBattleLogic = run.instant_battle(run.night_encounter(asks[0]), 11)
	var auto: DarkBattleLogic = DarkBattleLogic.from_encounter(run.night_encounter(asks[0]), run)
	auto.rng.seed = 11
	auto.auto_lord = true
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
	night.instant_no_ask = true
	night.pins["w_t3"] = _pin("beast", "w_t3", ["wolf"], 1)
	night.move_to("w_t3")
	_check(asks.size() == 2 and bool(asks[1].get("instant", false)), "설정 켬: 도착하면 바로 즉결")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	# 털기: 정예 굴림 뒤 정예가 섞이면 보통 전투로
	night.rules = night.rules.duplicate() as FieldRules
	night.rules.loot_more_elite_chance = 1.0
	night.rules.loot_more_elite_from = 1
	night.rules.loot_more_elites = "bandit:sigil_wolf"  # 정예 등급으로 (테스트)
	var camp: Dictionary = night._make_pin("bandit", "w_t4", [])
	camp.level = 1
	camp.battles = ["bandit", "bandit", "bandit"]
	night.pins["w_t4"] = camp
	night.instant_no_ask = false
	night.move_to("w_t4")
	night.act("instant")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	var opts: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	night.act("instant")
	_check(opts.has("instant") and asks.size() == 4 and bool(asks[3].get("instant", false)) and night._tier(String((asks[3].enemies as Array)[-1])) != BattleTypes.Tier.NORMAL,
		"더 털기: 정예가 섞여도 해골 0이면 그대로 싸우지 않고 이김 (%s · %s · %d)" % [asks[-1].enemies, opts, asks.size()])
## C-161: 의심 10구간이 밤 지도에 거는 것
func _realm_site(night: NightMapLogic, realm: String) -> String:
	for sd: Dictionary in night.map.sites:
		if String(sd.get("realm", "")) == realm and String(sd.get("role", "")) == "" and int(sd.get("near_k", 0)) < night.rules.rage_from_k:
			return String(sd.id)
	return ""


func _test_suspicion_bands() -> void:
	# 종 (90↑): 교회 핀 + 순찰대 핀 하나 더
	var night := _night(10)
	night.suspicion_stage = 3
	night.sus.bell = true
	night.place_pins()
	var bells: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return bool(p.get("bell", false)))
	var churches: Array = night.pins.values().filter(func(p: Dictionary) -> bool: return String(p.kind) == "church")
	_check(bells.size() == 1 and bool(bells[0].patrol) and (bells[0].battles as Array).size() == 2, "90↑ 종: 순찰대 핀 +1 (교회 핀 모두 %d)" % churches.size())
	# 수도원 70↑: 남 영지 적 +1레벨 (핀 레벨 그대로, 전투 레벨 +1)
	var s2 := _night(10)
	var south: String = _realm_site(s2, "south")
	var pin: Dictionary = _pin("beast", south, ["wolf"], 4)
	_check(s2.pin_level(pin) == 4, "의심 낮음: 남 핀 레벨 그대로")
	s2.sus.south_level = 1
	_check(s2.pin_level(pin) == 5 and s2.pin_level(_pin("beast", _realm_site(s2, "east"), ["wolf"], 4)) == 4, "70↑: 남 영지만 +1레벨")
	# 끄나풀 · 현상금 사냥꾼: 그 영지 첫 전투에 섞임 → 이기면 잡은 셈
	var e := _night(10)
	e.sus.spy = true
	e.sus.bounty = true
	var east: String = _realm_site(e, "east")
	_stand(e, east)
	e.pins[east] = _pin("bandit_camp", east, ["bandit|bandit_archer", "bandit"], 3)
	var got: Array = []
	e.battle_requested.connect(func(req: Dictionary) -> void: got.append(req))
	e._request_pin_battle(e.pins[east])
	var first: Dictionary = got[0] if not got.is_empty() else {}
	_check((first.get("enemies", []) as Array).has("baron_spy") and (first.get("enemies", []) as Array).has("bounty_hunter"), "동 첫 전투: 끄나풀 + 현상금 사냥꾼 (%s)" % [first.get("enemies", [])])
	e.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(e.sus.spies_caught == 1 and e.sus.hunters_caught == 1, "이기면 잡은 셈 (끄나풀 1 · 사냥꾼 1)")
	if int(e.pins[east].index) < (e.pins[east].battles as Array).size():
		e._request_pin_battle(e.pins[east])
		_check(not (got[-1].enemies as Array).has("baron_spy"), "같은 영지 두 번째 전투: 안 섞임")
		e.resolve_battle(BattleOutcome.Result.VICTORY)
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
	w._request_pin_battle(w.pins[west])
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
		night.act("fight")
	_check(asks.size() == 1, "늑대 무리 전투 요청")
	run.territory.rule_scale = -60
	for stop: bool in [false, true]:
		var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(run.night_encounter(asks[0]), run)
		logic.turn_stop = stop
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


## C-169: 핀 창 마법 재료 (숫자 없이) · 연구 재료는 핀 창에 없음 · 재료 방향 글자
func _test_material_hints() -> void:
	var night := _night(10)
	var crypt: String = ""
	var ore: String = ""
	var dwarf: String = ""
	var early: String = ""
	for s: Dictionary in night.map.sites:
		var id: String = String(s.id)
		if crypt == "" and s.has("depth") and String(s.get("realm", "")) == "south":
			crypt = id
		if ore == "" and bool(s.get("ore", false)):
			ore = id
		if dwarf == "" and bool(s.get("dwarf", false)):
			dwarf = id
		if early == "" and String(s.get("realm", "")) == "north" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) <= 7 and not bool(s.get("dwarf", false)) and not bool(s.get("ore", false)):
			early = id
	night.pins[crypt] = _pin("ruin", crypt, ["wraith"])
	night.pins[ore] = _pin("gather", ore)
	night.pins[dwarf] = _pin("beast", dwarf, ["ore_beast"])
	night.pins[early] = _pin("beast", early, ["wolf"])
	_check(night.pin_magic(crypt) == ["soul_ash"] and night.pin_tooltip(crypt).contains("영혼 재"), "남 묘소 핀: 영혼 재 (%s)" % [night.pin_magic(crypt)])
	_check(night.pin_magic(ore).has("mana_ore"), "북 갱도 핀: 마석 원석")
	_check(night.pin_magic(dwarf).has("rune_stone"), "북 드워프 칸 전투: 룬 돌")
	_check(not night.pin_magic(early).has("rune_stone"), "북 들머리 전투엔 룬 돌 없음")
	var swarm: String = "w_t3"
	night.pins[swarm] = _pin("beast", swarm, ["spider|bat_swarm", "were_scout"])
	_check(night.pin_magic(swarm) == ["shadow_silk", "moon_fang"], "무리: 거미 · 박쥐 떼 = 그림자 비단 · 늑대인간 정찰병 = 달의 송곳니")
	night.pins[swarm] = _pin("caravan", swarm, ["bandit"])
	_check(night.pin_magic(swarm).has("alch_oil"), "상단 행렬: 연금 기름")
	for id: String in [crypt, ore, dwarf, early, swarm]:
		for mat: String in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			_check(not night.pin_magic(id).has(mat) and not night.pin_tooltip(id).contains(TerritoryLogic.resource_name(mat)), "핀 창에 연구 재료 %s 없음 (%s)" % [mat, id])
	var t := TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres"))
	_check(t.material_label("faded_scripture") == "빛바랜 경전 (남)" and t.material_label("rune_stone") == "룬 돌 (북)" and t.material_label("mana_stone") == "마석" and t.material_label("wood") == "나무", "방향 글자: 연구 · 마법 재료만, 가공품은 없음")


## C-172: 국경 사령관 잔불의 핵 · 바르그 금니 조각 · 브론 강철 수염 · 화약 도적 30% · 보물 20% 강화석 · 잊힌 대장간 잔불의 핵
func _test_missing_drops() -> void:
	var want: Dictionary = {"dwarf_commander": "ember_core", "gold_tooth_varg": "gold_tooth_shard", "bron": "steel_beard"}
	for enemy: String in want:
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy)
		var ids: Array = Array(data.reward_items).map(func(e: String) -> String: return ItemData.id_by_name(e.rsplit(" ", true, 1)[0]))
		_check(ids.has(want[enemy]), "%s 전리품에 %s (%s)" % [enemy, want[enemy], data.reward_items])
	var night := _night(10)
	_stand(night, "e_t3")
	night.rules.powder_drop_chance = 100
	night.add_magic_loot(["powder_bandit"])
	_check(int(night.loot.get("powder", 0)) == 1, "화약 도적: 확률 안이면 화약 1")
	night.rules.powder_drop_chance = 0
	night.add_magic_loot(["powder_bandit", "powder_bandit"])
	_check(int(night.loot.get("powder", 0)) == 1, "확률 밖이면 없음")
	night.rules.treasure_temper_chance = 100
	var said: String = night._open_treasure(1.0)
	_check(int(night.loot.get("temper_stone", 0)) == 1 and said.contains("강화석"), "보물 핀: 강화석 1 (%s)" % said)
	night.rules.treasure_temper_chance = 0
	night._open_treasure(1.0)
	_check(int(night.loot.get("temper_stone", 0)) == 1, "확률 밖이면 강화석 없음 (숫돌은 마르타 규칙 그대로)")
	_check(int(NightMapLogic.HIDDEN.forgotten_forge.loot.get("ember_core", 0)) == 1, "숨은 자리 잊힌 대장간: 잔불의 핵 +1")


func _test_abilities_off() -> void:
	NightMapLogic.abilities_override = null
	_check(not NightMapLogic.abilities_on() and not (load("res://data/field/rules.tres") as FieldRules).map_abilities_on, "기본값 (rules.tres): map_abilities_on = false")
	var night: NightMapLogic = _night(10, ["lord", "hunter", "cook", "tax_officer", "wolf_child", "alchemist"])
	night.night_length = 99999
	night.pins = {}
	for at: String in ["w_t1", "w_t2", "w_t3"]:
		night.pins[at] = _pin("beast", at, ["wolf"])
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_check(not night.map_on(), "밤 지도: 지도 능력 꺼짐")
	var blood: int = night.blood_left()
	_check(night.use_scout() == "" and night.use_shadow() == "" and night.use_scent() == "" and night.use_blood_return() == "", "영주 능력 넷: 눌러도 아무 일 없음")
	_check(night.blood_left() == blood and night.minutes == 0 and not night.shadow_ready and not night.returned and night.scout_left == night.rules.bat_scout_uses, "피 · 시간 · 횟수가 안 줄고, 그림자 걸음이 안 켜지고, 성으로 안 돌아감")
	night.move_to("w_t1")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(not night.chain_target("w_t2") and night.step_minutes("w_t2") == 30 and not night.pin_tooltip("w_t2").contains("사냥 연쇄"), "사냥 연쇄 없음: 이긴 뒤 옆 칸 전투 핀도 30분")
	var before: int = night.minutes
	night.move_to("w_t2")
	_check(night.minutes == before + 30 and night.chain == 0, "… 실제로 30분이 흐르고 연쇄 0 (피 보너스 없음)")
	_check(not night.has_map_skill(NightMapLogic.LIRA) and night.in_party(NightMapLogic.LIRA) and not night.pin_tooltip("w_t3").contains("멀리 보기"), "모험가 능력: 파티에 있어도 안 걸림 (멀리 보기 없음)")
	_check(not night.can_camp() and night.camp() == "", "야영 없음")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	night.loot["gold"] = 500
	_check(not night.can_bribe(_pin("convoy", "w_t3", ["bandit"])), "뇌물 없음")
	var wolf_off: int = night.danger(_pin("beast", "w_t3", ["wolf|wolf|wolf"], 12))
	var saved: Dictionary = night.to_dict()
	saved["shadow_ready"] = true
	saved["chain"] = 2
	saved["chain_hot"] = true
	var loaded: NightMapLogic = NightMapLogic.from_dict(saved, night.rules)
	_check(not loaded.shadow_ready and loaded.chain == 0 and not loaded.chain_hot, "옛 저장의 켠 상태 · 연쇄는 읽어도 무시 (안 죽음)")
	# 스위치를 켜면 예전 그대로
	NightMapLogic.abilities_override = true
	_check(night.map_on() and night.has_map_skill(NightMapLogic.LIRA) and night.can_camp(), "스위치를 켜면 모험가 능력이 돌아옴")
	var wolf_on: int = night.danger(_pin("beast", "w_t3", ["wolf|wolf|wolf"], 12))
	_check(wolf_off < 0 or wolf_off >= wolf_on, "늑대 길: 꺼진 동안은 해골 보정 없음 (%d → 켜면 %d)" % [wolf_off, wolf_on])
	_check(night.use_scout() != "" and night.scout_left == night.rules.bat_scout_uses - 1, "… 영주 능력도 (박쥐 정찰)")
	# 걸려 있던 칙령 · 건물: 꺼진 동안 후보 · 짓기 목록에서 빠짐
	NightMapLogic.abilities_override = null
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var pool: Array = run._edict_pool().map(func(c: CardData) -> String: return c.id)
	_check(not pool.has("blood_hound") and not pool.has("bat_swarm") and not pool.has("shadow_back") and not pool.has("night_march") and pool.has("sharp_fangs"), "밤의 전리품 후보에서 빠짐: 피 냄새 맡는 개 · 박쥐 떼 · 등 뒤의 그림자 · 밤의 행군 (다른 칙령은 그대로)")
	_check(TerritoryLogic.build_hidden("bat_nest") and not TerritoryLogic.buildable_list(3).any(func(b: BuildingData) -> bool: return b.id == "bat_nest") and TerritoryLogic.building_data("bat_nest") != null, "짓기 목록에서 빠짐: 박쥐 둥지 (데이터는 그대로)")
	NightMapLogic.abilities_override = true
	var pool_on: Array = run._edict_pool().map(func(c: CardData) -> String: return c.id)
	_check(pool_on.has("blood_hound") and pool_on.has("night_march") and not TerritoryLogic.build_hidden("bat_nest"), "스위치를 켜면 후보 · 목록에 돌아옴")
