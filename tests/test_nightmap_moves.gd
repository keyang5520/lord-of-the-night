extends "res://tests/support/nightmap_test.gd"
## 지도 · 시계 · 길 · 안개 · 저장


func _tests() -> void:
	_run("밤의 땅 (C-117 · C-175): 영지 4곳 · 줄기 · 가지 · 잔가지 · 띠 4 · 거점 16 · 닿는 곳 8", _test_map)
	_run("시계: 행동할 때만 · 첫 밤 22:00", _test_clock)
	_run("한 칸 이동 · 문지기가 막는 길 · 가장 빠른 길", _test_route)
	_run("C-138 큰길 열기 · 방어 권유 (새벽)", _test_road_open)
	_run("새벽 · 햇빛 · 범위 🌅", _test_dawn_reach)
	_run("안개: 처음부터 보이는 아이콘 · 1막 동안 · 그림자 군주", _test_fog)
	_run("런: 지도 만들기 · 귀환 정산 · 의심 · 새벽 한 줄", _test_run)
	_run("중단 저장: to_dict → from_dict · 옛 저장", _test_suspend)
	_run("C-320 곁가지 줄이기: 꼭 있어야 할 자리 · 없어진 자리의 옛 저장", _test_gone_sites)
	_run("C-112 ③: 마구간 → 마차 두 칸", _test_wagon)
	_run("C-147 자리 간격 0.014 · 길 안 엇갈림", _test_site_spacing)
	_run("C-097: 영지마다 다른 규칙 (짙은 숲 · 눈에 띔 · 아래로 · 경보)", _test_faces)
	_run("위험도 · 해골 0도 전투", _test_danger)
	_run("C-163 익숙해진 땅: 띠 · 열쇠 · [자동] 잠금", _test_familiar_land)
	_run("C-137 6일 밤 남작의 덫 「수상한 상자」", _test_trap_box)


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
	night.pins_maker.place_pins()
	_check(night.minutes == 0, "핀을 놓고 보는 동안 시계는 멈춤")
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("w_t1")
	_check(night.minutes == 30 and night.clock_text() == "18:30", "성 → 서 1칸 30분")


## 한 칸씩 (길 이웃만) · 문지기 (17칸)가 안쪽 길을 막음
func _test_route() -> void:
	var night: NightMapLogic = _night(6)
	night.flags["seen:w_t1"] = true
	_check(night.site_visible("w_t2") and not night.can_move("w_t2") and night.move_block_reason("w_t2").begins_with("먼 자리"), "이웃이 아닌 자리는 보여도 한 번에 못 감 → 길을 따라 자동 이동 (%s)" % night.move_block_reason("w_t2"))
	var way: Dictionary = night.first_way("e_t2")
	_check(night.site_visible("e_t2") and bool(night.auto_route("e_t2").fresh) and int(night.auto_route("e_t2").minutes) == 60 and String(way.get("next", "")) == "e_t1" and int(way.get("steps", 0)) == 2 and int(way.get("minutes", 0)) == 60, "가 본 길이 없는 먼 자리도 안 가 본 칸을 거쳐 감 = 처음 가는 길: 먼저 지날 옆 칸 · 칸 수 · 시간 (%s)" % str(way))
	_check("\n".join(night.hover_lines("e_t2")).contains("2칸 · ") and "\n".join(night.hover_lines("e_t2")).contains("처음 가는 길") and night.pin_tooltip("e_t2").contains("처음 가는 길"), "처음 가는 길은 마우스 글 · 살펴보기 글이 같은 말 (%s)" % "\n".join(night.hover_lines("e_t2")))
	_check(night.first_way("w_t2").is_empty() and night.first_way("e_t1").is_empty() and night.first_way("n_t14").is_empty(), "가 본 길이 있는 먼 자리 · 옆 칸 · 안개 너머는 처음 가는 길이 아님")
	var refused: Array = night.visible_sites().keys().filter(func(id: String) -> bool: return id != night.site and not night.can_move(id) and int(night.auto_route(id).minutes) < 0)
	_check(refused.is_empty(), "첫 자리에서 보이는 칸은 모두 한 번에 갈 수 있음 (거절 %s)" % [refused])
	_check(int(night.auto_route("n_t14").minutes) < 0 and not bool(night.auto_route("w_t2").fresh), "안개 너머는 그대로 못 감 · 가 본 길이 있으면 가 본 칸만 지남")
	_check(night.movable_neighbors().size() == 4 and night.can_move("n_t1") and night.can_move("e_t1") and night.can_move("s_t1"), "성 이웃 4곳 (네 방향 줄기 1칸)")
	_check(not night.can_move("castle"), "성에 있으면 성으로는 이동 없음")
	_check(night.route("castle", "w_t5").minutes == 150 and night.route("castle", "n_t7").minutes == 210, "가장 빠른 길: 성 → 서 5칸 2시간 30분 · 북 거점 ① 3시간 30분 (모두 30분씩)")
	_check(night.route("w_t2", "n_t2").minutes == 30 and night.route("w_t3", "n_t3").minutes == 90, "영지 사이 오솔길: 줄기 2칸끼리 한 칸")
	_check(not night.site_visible("n_t14") and night.move_block_reason("n_t14").contains("안개"), "먼 자리는 안개 (아이콘은 보여도 길은 모름)")
	_check(night.route("castle", "w_t18").minutes == -1 and not night.gate_cleared("west") and not night.road_open({"a": "w_t18", "b": "n_t18", "kind": "cross_link"}) and night.road_open({"a": "n_b1_2_br01", "b": "e_b0_2", "kind": "cross_link"}), "문지기를 쓰러뜨리기 전엔 17칸 너머로 가는 길이 없음 (다른 영지에서 4띠로 가는 길도 막힘)")
	_stand(night, "w_t17")
	night.night_length = 99999
	_check(not night.can_move("w_t18") and night.move_block_reason("w_t18").contains("문지기") and night.can_move("w_t16"), "문지기 자리에서 안쪽 (18칸)으로 못 감 · 되돌아가기는 됨 (%s)" % night.move_block_reason("w_t18"))
	night.clear_gate("west")
	_check(night.can_move("w_t18") and night.route("castle", "w_t23").minutes == 23 * 30 and night.route("castle", "e_t18").minutes == -1, "문지기를 쓰러뜨리면 그 영지 안쪽만 열림 (성 → 핵심부 11시간 30분)")
	var boss: NightMapLogic = _night(21)
	for i in range(1, 4):  # 흔적 3 → 문지기 열림 (C-119)
		boss.flags["clue:north:%d" % i] = true
	boss.pins_maker.place_pins()
	boss.night_length = 99999
	_stand(boss, "n_t16")
	boss.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	boss.move_to("n_t17")
	boss.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(boss.gate_cleared("north") and boss.can_move("n_t18") and boss.flags.has("slain:n_t17"), "문지기를 이기면 안쪽 길이 열림 (다시 안 나옴)")


func _test_road_open() -> void:
	var run: RunState = _baron_run()
	run.night_index = 9
	run.baron_front.baron_flag = {"k": 6, "base": 8, "day": 8}
	run.territory.reasons.blockade = "on"
	var night: NightMapLogic = run.make_night_map()
	night.checkpoint_slain = true
	run.end_night_map(night)
	_check(run.territory.reasons.baron_seen and run.territory.reasons.blockade == "open" and run.territory.reasons.temp_market_day == night.day + 1, "검문소 대장을 쓰러뜨림 → 다음 날 임시 장날")
	var near: RunState = _baron_run()
	near.night_index = 9
	near.baron_front.baron_flag = {"k": 4, "base": 8, "day": 8}
	near.end_night_map(near.make_night_map())
	_check(int(near.baron_front.baron_flag.k) > 3 or near.territory.reasons.defense_advice == "due", "⚑ 3칸 이하 새벽 → 방어 권유 (k=%d)" % int(near.baron_front.baron_flag.k))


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
	_check(is_equal_approx(night.dawn_loss(night.night_length - 1), 0.0) and is_equal_approx(night.dawn_loss(night.night_length + 10), 0.3) and is_equal_approx(night.dawn_loss(night.night_length + 55), 0.4) and is_equal_approx(night.dawn_loss(night.night_length + 600), 0.6), "늦을수록 더 잃음: 30 · 40 … 60%에서 멈춤 (C-306)")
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
	_check(night.role_note("n_t7").contains("꺼짐") and night.role_note("w_t17").contains("문지기") and night.role_note("e_t23").contains("핵심부") and night.pin_tooltip("n_t14").contains("포탈 거점"), "아이콘을 살펴보면 무엇인지 · 어떻게 열리는지")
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
	first.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	first.go_home()
	run.end_night_map(first)
	run.finish_return()
	var next: NightMapLogic = run.make_night_map()
	_check(next.day == 2 and next.site_visible("w_t2"), "2일 밤: 어젯밤 드러난 자리가 그대로 (1막 동안)")
	var shadow: NightMapLogic = _night(1)
	shadow.no_fog = true
	_check(shadow.site_visible("n_t23") and shadow.site_visible("s_tw8_3") and shadow.site_visible("p_sw") and not shadow.site_visible("h_moon_gate"), "칙령 「그림자 군주」: 안개 없음 (1일에도 모든 자리가 보임, 숨은 칸만 빼고)")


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
	bn.pins_maker.place_pins()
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
	_check(plain_notes.any(func(l: String) -> bool: return l.contains("여행자")), "새벽 소식: 나그네 한 줄 (%s)" % [plain_notes])
	_check(run.night_done and run.spoils.picks_left == 1 and run.spoils.night_wins == 2, "밤 끝 → 칙령 보상 1번 (이긴 전투 2)")
	run.finish_return()
	_check(run.current_day() == 2, "2일 밤")
	var day2: NightMapLogic = run.make_night_map()
	_check(day2.pins.has("e_t1") and day2.pins.has("w_t2"), "2일 밤 지도: 네 방향에 핀")
	# 구출 · 드워프 의뢰 데이터의 자리가 지도에 있음
	for file_name in DirAccess.get_files_at("res://data/rescues/"):
		var res: Resource = load("res://data/rescues/" + file_name.trim_suffix(".remap"))
		var at: String = String(res.get("site")) if res != null else ""
		if at != "" and day2.map.site(at).is_empty():
			_check(false, "구출 %s: 자리 %s가 지도에 없음" % [file_name, at])
	_check(not day2.map.site(day2.rules.favor_quest_site).is_empty() and day2.site_realm(day2.rules.favor_quest_site) == "north", "드워프 의뢰 자리가 북쪽에 있음")


func _test_suspend() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.pins_maker.place_pins()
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
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.field_flags = {"seen:w_t1": true, "base_open:n_t7": true}
	var fresh := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(fresh.field_flags.size() == 2, "새 지도의 저장은 그대로")


## C-320: 곁가지를 줄여도 있어야 할 자리 · 없어진 자리에 있던 밤 중단 저장
func _test_gone_sites() -> void:
	var night: NightMapLogic = _night(6)
	var map: NightMapData = night.map
	var need: Array[String] = [night.rules.favor_quest_site]
	for r: RescueData in RescueData.all():
		if r.site != "":
			need.append(r.site)
	need.append_array(NightMapLogic.SIDE_PATH.keys())
	var missing: Array = need.filter(func(id: String) -> bool: return map.site(id).is_empty())
	_check(missing.is_empty(), "구출 · 드워프 의뢰 · 2일 밤 옆길 자리 %d곳이 모두 있음 %s" % [need.size(), str(missing)])
	for kind: String in ["scout", "depot", "workshop", "altar"]:
		_check(map.sites.any(func(s: Dictionary) -> bool: return map.pin_kinds(String(s.id)).has(kind)), "%s 자리가 있음" % kind)
	_check(night.pins_maker._wanted_site("black_powder") == "e_b4_1" and night.pins_maker._wanted_site("iron_howl") == "w_b5_1", "현상수배 자리 2 (동 검은 화약 · 서 쇠울음)")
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


## C-112 ③: 마구간 → 마차 두 칸 (가운데 칸은 그냥 지나감 · 시간은 두 길 합 · 지하 묘소는 안 됨)
func _test_wagon() -> void:
	var night: NightMapLogic = _night(6, ["lord"], 22 * 60)
	night.pins_maker.place_pins()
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
	wolves.pins_maker.place_pins()
	var packs: Array = wolves.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "wolfpack" and bool(p.get("moving", false)))
	_check(packs.size() == 1 and wolves.site_realm(String(packs[0].site)) == "west" and int(map.site(String(packs[0].site)).near_k) >= 5, "4일부터 서쪽 (경계 5칸부터)에 움직이는 늑대 무리 하나")
	var tut: NightMapLogic = _night(1, ["lord"], 22 * 60)
	tut.pins_maker.place_pins()
	_check(not tut.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "튜토리얼 밤 (1~3일)엔 늑대 무리 없음")
	var hunt: NightMapLogic = _night(9)
	var pack: Dictionary = hunt.pins_maker.make_pin("wolfpack", "w_t4", no_events)
	pack.moving = true
	hunt.pins = {"w_t4": pack}
	var requests: Array[Dictionary] = []
	hunt.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	hunt.move_to("w_t1")
	_check(hunt.pins.has("w_t3") and hunt.pins.w_t3.kind == "wolfpack" and requests.is_empty(), "영주가 서쪽에서 움직이면 늑대 무리가 한 칸 다가옴 (4칸 → 3칸)")
	hunt.move_to("w_t2")
	_check(requests.size() == 1 and requests[0].initiative == EncounterData.Initiative.ENEMY_FIRST and hunt.pins.has("w_t2") and hunt.pins.w_t2.kind == "wolfpack", "영주 자리로 들어오면 덮침 (적 선제)")
	hunt.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var calm: NightMapLogic = _night(6)
	var pack2: Dictionary = calm.pins_maker.make_pin("wolfpack", "w_t4", no_events)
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
	_enter(road, "e_t3")
	_check(asks.size() == 1 and is_equal_approx(float(asks[0].gold_mult), 1.5) and is_equal_approx(float(asks[0].blood_mult), 1.0), "큰길 (동 줄기) 전투: 금화 ×1.5")
	road.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(road.suspicion == 1, "큰길에서 싸우면 내일 의심 +1")
	_enter(road, "e_b0_1")
	road.fight.resolve_battle(BattleOutcome.Result.VICTORY)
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
	var plain: DarkBattleLogic = run.battle_of(enc)
	enc.gold_mult = 1.5
	enc.blood_mult = 2.25
	var rich: DarkBattleLogic = run.battle_of(enc)
	for logic: DarkBattleLogic in [plain, rich]:
		for unit in logic.units:
			if unit.team == BattleUnit.Team.ENEMY:
				unit.hp = 0
	_check(rich.get_reward_blood() == roundi(plain.get_reward_blood() * 2.25), "보상 배율: 피 %d → %d" % [plain.get_reward_blood(), rich.get_reward_blood()])
	# 북 · 경보
	var bell: NightMapLogic = _night(18)
	bell.night_length = 99999
	_stand(bell, "n_t8")
	bell.pins = {"n_t9": _pin("patrol", "n_t9", ["dwarf_shield"]), "n_t10": _pin("patrol", "n_t10", ["dwarf_shield"]), "n_t11": _pin("patrol", "n_t11", ["dwarf_shield"]),
		"n_t12": bell.pins_maker.make_pin("beast", "n_t12", no_events), "n_t3": bell.pins_maker.make_pin("beast", "n_t3", no_events)}
	var far_level: int = int(bell.pins.n_t12.level)
	bell.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_enter(bell, "n_t9")
	_check(bell.alarm == 1, "드워프 칸에서 싸우면 경보 +1")
	bell.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_enter(bell, "n_t10")
	bell.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(bell.alarm == 2 and int(bell.pins.n_t12.level) == far_level, "경보 2 · 아직 레벨 그대로")
	_enter(bell, "n_t11")
	bell.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var patrols: Array = bell.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "patrol" and p.has("title"))
	_check(bell.alarm == 3 and int(bell.pins.n_t12.level) == far_level + 1 and patrols.size() == 1 and int(patrols[0].level) == bell.site_level(String(patrols[0].site)) + 1, "경보 3: 남은 북쪽 핀 적 +1레벨 · 드워프 순찰대 핀 (%s)" % (patrols[0].site if not patrols.is_empty() else "없음"))
	_check(bell.pin_tooltip("n_t12").contains("경보") and NightMapLogic.from_dict(bell.to_dict(), bell.rules).alarm == 3, "살펴보기에 경보 · 중단 저장에도")
	var ore: NightMapLogic = _night(6)
	_stand(ore, "n_tw8_1")
	ore.pins = {"n_tw8_1": ore.pins_maker.make_pin("gather", "n_tw8_1", no_events)}
	ore.site_work.act("gather:steel")
	_check(int(ore.loot.get("steel", 0)) == 4 and ore.alarm == 0 and ore.site_rule_note("n_tw8_1").contains("갱도"), "갱도 채집: 강철 2 × 2 · 경보 없음")


## 위험도 해골 (C-051 10장) · 해골 0도 전투 화면 (C-085: 쓸어버리기 없음)
func _test_danger() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.party_level = 7.0
	night.pins = {"w_t1": {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	_check(night.fight.danger(night.pins.w_t1) == 0, "파티 7레벨 vs 늑대 1레벨: 해골 0 (아주 쉬움)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("w_t1")
	_check(requests.is_empty() and night.instant_asking(), "해골 0 늑대: 도착하면 싸울지 · 싸우지 않고 이길지 고름 (C-266)")
	night.site_work.act("fight")
	_check(requests.size() == 1 and night.is_waiting_battle(), "[싸운다] → 전투 화면")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_at("w_t1").is_empty() and night.minutes == 60, "전투 시간 그대로 (+30분)")
	var hard: NightMapLogic = _night(6)
	var den: Dictionary = {"kind": "beast", "site": "w_t5", "battles": ["wolf|sigil_wolf"], "level": 6, "index": 0}
	_check(hard.fight.danger(den) >= 3, "파티 1레벨 vs 굴 6레벨 + 정예: 해골 3 이상")
	var pack: Dictionary = {"kind": "beast", "site": "w_t1", "battles": ["wolf|wolf|wolf"], "level": 3, "index": 0}
	var weak_party: NightMapLogic = _night(6, ["lord"])
	var strong_party: NightMapLogic = _night(6, ["lord", "blacksmith", "cook", "hunter"])
	strong_party.party_level = 5.0
	_check(weak_party.fight.danger(pack) > strong_party.fight.danger(pack), "영주 혼자면 늑대 셋이 더 위험 (해골 %d > %d)" % [weak_party.fight.danger(pack), strong_party.fight.danger(pack)])
	strong_party.party_power = 1.0
	_check(strong_party.fight.danger(pack) == NightMapLogic.DANGER_LEVEL, "RunState가 넣은 파티 전투력을 씀 (아주 약하면 위험)")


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
	night.open_base("w_t7")
	_check(not night.familiar("w_t8") and night.familiar_pending == "", "7칸 거점은 띠 2 열쇠가 아님")
	night.open_base("w_t14")
	_check(night.familiar("w_t8") and night.familiar("w_t14") and night.familiar(side2) and not night.familiar("w_t15") and night.familiar_pending.contains("바깥"), "14칸 거점을 열면 8 ~ 14칸 익숙 · 알림 (%s)" % night.familiar_pending)
	_check(night.familiar("p_sw") and night.familiar("p_wn") and not night.familiar("p_ne"), "대각선 포탈: 이어진 영지 한쪽 (서)만 익숙해도 익숙 · 서와 안 닿은 곳은 아님")
	night.familiar_pending = ""
	night.clear_gate("west")
	_check(night.familiar("w_t15") and night.familiar("w_t17") and not night.familiar("w_t18") and not night.familiar("w_t23") and night.familiar_pending.contains("깊은 곳"), "문지기 처치 → 3띠 15 ~ 17칸 · 4띠 18칸부터는 끝까지 아님")
	# [자동] 잠금: 익숙한 땅 보통 전투만 켜짐 · 강한 몹 · 결전 · 서장 전투 · 낯선 땅은 잠김
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.night_length = 99999
	night.pins = {"w_t2": _pin("beast", "w_t2", ["wolf|wolf"], 1), "e_t1": _pin("bandit", "e_t1", ["bandit"], 1)}
	_stand(night, "w_t1")
	night.move_to("w_t2")
	night.site_work.act("fight")
	_check(asks.size() == 1 and bool(asks[0].auto_ok) and String(asks[0].auto_lock_text) == "", "익숙한 서 2칸 전투: [자동] 켤 수 있음")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_stand(night, "castle")
	night.move_to("e_t1")
	night.site_work.act("fight")
	_check(asks.size() == 2 and not bool(asks[1].auto_ok) and String(asks[1].auto_lock_text).contains("검문소 대장"), "동 1칸 전투: [자동] 잠김 + 이유")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var boss: Dictionary = night.pins_maker.make_pin("boss", "w_t17", [])
	_check(night.auto_lock_text(boss) == NightMapLogic.AUTO_LOCK_HARD and night.auto_lock_text(_pin("beast", "w_t2"), 1) == NightMapLogic.AUTO_LOCK_HARD, "강한 몹 · 서장 전투는 익숙한 땅이어도 잠김")
	var enc := EncounterData.new()
	_check(enc.auto_ok and enc.auto_lock_text == "", "다른 전투 (영지 사건 · 전투 선택 메뉴)는 기본 [자동] 켤 수 있음")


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
	var ids: Array = night.site_work.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	night.site_work.act("inspect_box")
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
