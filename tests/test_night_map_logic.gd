extends SceneTree
## 화면 없이 밤 지도 로직만 확인하는 테스트 (C-049, field-play.md · field.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_night_map_logic.gd

const MAP: String = "res://data/field/maps/black_forest.tres"

var _failures: int = 0


func _init() -> void:
	_run("검은 숲 지도: 자리 11 · 길", _test_map)
	_run("시계: 행동할 때만 · 보름 · 그믐", _test_clock)
	_run("길 찾기 · 볼크 길 · 박쥐 지름길", _test_route)
	_run("튜토리얼 밤 1 (1일): 고정 핀 2개 → 전투 → 귀환", _test_tutorial_day3)
	_run("튜토리얼 밤 2 (2일): 도적 야영지 리라 구출 · 더 털기 · 채집", _test_tutorial_day4)
	_run("튜토리얼 밤 3 (3일): 예배당 연속 전투 · 핀치 · 나그네 · 안개", _test_tutorial_day5)
	_run("무작위 핀 (4일부터): 수 · 종류 · 안개 · 나그네", _test_random_pins)
	_run("자리마다 자주 나오는 종류", _test_favored)
	_run("보름 보스 · 그믐 보물", _test_moon_pins)
	_run("쓸어버리기 · 위험도", _test_sweep)
	_run("글 이벤트 · 나그네", _test_events)
	_run("영주 지도 능력", _test_abilities)
	_run("새벽 · 햇빛 · 박쥐 탑", _test_dawn_tower)
	_run("런: 지도 만들기 · 귀환 정산 · 의심 · 새벽 한 줄", _test_run)
	_run("중단 저장: to_dict → from_dict", _test_suspend)
	_run("C-064: 쉰 밤 뒤 튜토리얼 밤 밀림", _test_tutorial_slide)
	_run("글 이벤트 데이터 (CSV → tres)", _test_event_data)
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


func _night(day: int, party: Array[String] = ["lord"], moon: String = "", start: int = -1) -> NightMapLogic:
	var night := NightMapLogic.new(load(MAP), load("res://data/field/rules.tres"), day, moon, start)
	night.rng.seed = 42
	night.party_ids = party
	night.party_level = 1.0
	return night


func _test_map() -> void:
	var map: NightMapData = load(MAP)
	_check(map.sites.size() == 11, "자리 11개 (field-map-01.md 0장)")
	_check(map.site_by_role("castle").id == "castle" and map.site_by_role("tower").id == "bat_tower", "성 · 박쥐 탑")
	for road in map.roads:
		_check(not map.site(road.a).is_empty() and not map.site(road.b).is_empty(), "길 %s—%s: 양 끝 자리가 있음" % [road.a, road.b])
	_check(map.pin_kinds("bandit_camp")[0] == "bandit" and map.pin_kinds("herb_grove")[0] == "gather", "자리마다 놓일 핀 (첫 번째 = 자주 나오는 종류)")
	_check(map.tutorial.has(1) and map.tutorial.has(2) and map.tutorial.has(3), "튜토리얼 밤 1 · 2 · 3 고정 핀 (C-064)")


func _test_clock() -> void:
	var night: NightMapLogic = _night(6)
	_check(night.clock_text() == "18:00" and night.night_length == 720, "보통 밤 18:00 ~ 06:00 (12시간)")
	var first: NightMapLogic = _night(1, ["lord"], "", 22 * 60)
	_check(first.clock_text() == "22:00" and first.night_length == 480, "출발 시각을 따로 주면 (22:00) 8시간")
	var full: NightMapLogic = _night(8, ["lord"], "full")
	_check(full.clock_text() == "16:00" and full.night_length == 840, "보름 +2시간 (16:00부터)")
	var dark: NightMapLogic = _night(9, ["lord"], "new")
	_check(dark.clock_text() == "20:00" and dark.night_length == 600, "그믐 −2시간 (20:00부터)")
	night.place_pins()
	_check(night.minutes == 0, "핀을 놓고 보는 동안 시계는 멈춤")
	night.move_to("path_a")
	_check(night.minutes == 30 and night.clock_text() == "18:30", "숲길 A까지 30분")


func _test_route() -> void:
	var night: NightMapLogic = _night(6)
	_check(night.route("castle", "wolf_den").minutes == 270, "볼크 없이 늑대 굴: 성 → A → 갈림길 → 도적 → 묘지 → 굴 4시간 30분")
	var volk: NightMapLogic = _night(6, ["lord", "blacksmith"])
	_check(volk.route("castle", "wolf_den").minutes == 90, "볼크가 있으면 바위 길: 성 → B → 굴 1시간 30분")
	_check(night.route("castle", "chapel").minutes == 150 and night.route("castle", "chapel", true).minutes == 60, "박쥐: 성 ↔ 예배당 지름길 2시간 → 1시간")
	var early: NightMapLogic = _night(1)
	_check(not early.can_move("bandit_camp") and early.travel_minutes("bandit_camp") == -1, "1일엔 도적 야영지가 안 열림 (2일부터)")
	_check(early.can_move("path_a") and not early.can_move("castle"), "성에 있으면 성으로는 이동 없음")


func _test_tutorial_day3() -> void:
	var night: NightMapLogic = _night(1, ["lord", "blacksmith", "cook"], "", 22 * 60)
	night.place_pins()
	_check(night.pins.size() == 2 and night.pins.path_a.battles == ["wolf"] and night.pins.path_b.battles == ["wolf|wolf"], "고정 핀 2개: 숲길 늑대 1 · 늑대 2")
	_check(not night.pins.path_a.fog and not night.pins.path_b.fog, "첫 밤엔 안개 없음")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("path_a")
	var options: Array[Dictionary] = night.pin_options()
	_check(options.size() == 2 and options[0].id == "fight" and options[1].id == "leave", "도착: 싸운다 / 그냥 지나간다 (약한 무리라도 파티 레벨 1이면 쓸어버리기 없음)")
	night.act("fight")
	_check(requests.size() == 1 and requests[0].enemies == ["wolf"] and requests[0].initiative == FieldLogic.Initiative.PLAYER_FIRST, "전투 요청: 늑대 1, 아군 선제")
	_check(night.is_waiting_battle() and not night.can_move("path_b"), "전투 중엔 이동 못 함")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("path_a").is_empty() and night.minutes == 60, "이기면 핀이 사라지고 +30분 (이동 30 + 전투 30)")
	night.move_to("path_b")
	night.act("fight")
	night.resolve_battle(BattleLogic.Result.VICTORY, 10)
	_check(night.pin_at("path_b").is_empty() and night.minutes == 130, "장기전 「동이 터온다」 +10분도 밤 시간에 (이동 30 + 전투 30 + 10)")
	_check(night.wins == 2 and NightMapLogic.from_dict(night.to_dict(), night.rules).wins == 2, "이긴 전투 수 2, 중단 저장에도")
	_check(night.home_minutes() == 30 and night.clock_text(night.minutes + night.home_minutes()) == "00:40", "성까지 30분 → 00:40 도착")
	night.go_home()
	_check(night.returned and night.site == "castle" and not night.is_dawn(), "귀환: 성에 도착하면 밤 끝")


func _test_tutorial_day4() -> void:
	var night: NightMapLogic = _night(2, ["lord", "blacksmith", "cook"])
	night.recruit_points = {"bandit_camp": "hunter"}
	night.place_pins()
	_check(night.pins.has("bandit_camp") and night.pins.has("herb_grove") and night.pins.path_a.event == "lost_person", "고정 핀: 도적 야영지 · 채집 · 길 잃은 사람")
	var joined: Array[String] = []
	night.recruited.connect(func(id: String) -> void: joined.append(id))
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("path_a")
	night.move_to("crossroads")
	night.move_to("bandit_camp")
	_check(night.minutes == 120, "도적 야영지까지 2시간")
	night.act("fight")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(joined == ["hunter"] and night.party_ids.has("hunter"), "첫 전투를 이기면 리라 구출 (그 밤 파티에)")
	var options: Array[Dictionary] = night.pin_options()
	_check(options[0].id == "fight" and options[0].label.begins_with("더 털기") and options[1].id == "leave", "더 털기 / 떠나기")
	_check(night.pin_title().contains("적:"), "리라가 있으면 적 구성이 보임 (멀리 보기)")
	night.act("fight")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("bandit_camp").is_empty() and night.loot.get("gold", 0) == night.rules.bandit_vault_gold, "더 털기를 이기면 금고 금화, 핀 끝")
	night.move_to("crossroads")
	night.move_to("path_a")
	var ev: Array[Dictionary] = night.pin_options()
	_check(ev.size() == 2 and ev[0].id == "choice:0", "글 이벤트: 선택지 2개")
	night.act("choice:0")
	var residents: int = int(night.loot.get("residents", 0))
	_check(residents >= 1 and residents <= 3 and night.pin_at("path_a").is_empty(), "길 잃은 사람을 데려감: 내일 영지민 +1~3")
	night.move_to("path_b")
	night.move_to("herb_grove")
	night.act("gather:wood")
	_check(night.loot.get("wood", 0) == 12, "채집: 나무를 많이 (하나만 고름)")


func _test_tutorial_day5() -> void:
	var night: NightMapLogic = _night(3, ["lord", "blacksmith", "cook", "hunter"])
	night.recruit_points = {"chapel": "tax_officer"}
	night.place_pins()
	_check(night.pins.chapel.battles.size() == 2 and night.pins.chapel.enemy_first == [false, true], "예배당: 연속 전투 2번 (두 번째는 매복)")
	_check(night.pins.herb_grove.fog and night.pins.herb_grove.kind == "treasure", "안개 핀: 약초 숲의 보물")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.bat_next = true
	night.bat_left = 2
	night.move_to("chapel")
	_check(night.minutes == 60 and night.bat_left == 1, "박쥐로 예배당까지 1시간")
	night.act("fight")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.party_ids.has("tax_officer"), "첫 전투 뒤 핀치 합류")
	night.act("fight")
	_check(requests[1].initiative == FieldLogic.Initiative.ENEMY_FIRST, "두 번째 전투: 적 선제 (숲의 매복)")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("chapel").is_empty() and night.loot.get("gold", 0) > 0, "연속 전투를 마치면 보물상자")
	night.move_to("crossroads")
	night.move_to("path_a")
	night.move_to("path_b")
	_check(night.pin_here().kind == "traveler" and night.pin_title().begins_with("나그네"), "나그네 첫 등장")
	night.move_to("herb_grove")
	_check(not night.pins.herb_grove.fog, "옆 자리에 오면 안개가 걷힘")


func _test_random_pins() -> void:
	for seed in [1, 2, 3, 4, 5, 6, 7, 8]:
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		var kinds: Dictionary = {}
		var fog: int = 0
		var battles: int = 0
		for at: String in night.pins:
			var pin: Dictionary = night.pins[at]
			kinds[pin.kind] = int(kinds.get(pin.kind, 0)) + 1
			fog += 1 if pin.fog else 0
			battles += 1 if night.is_battle_pin(pin) else 0
			_check(night.site_open(at) and night.map.pin_kinds(at).has(pin.kind), "씨앗 %d: %s에 %s (놓일 수 있는 자리)" % [seed, at, pin.kind])
		_check(night.pins.size() >= 4 and night.pins.size() <= 6, "씨앗 %d: 핀 %d곳" % [seed, night.pins.size()])
		_check(battles >= 2 and battles <= 3 and kinds.get("event", 0) == 1 and kinds.get("gather", 0) == 1, "씨앗 %d: 전투 %d · 이벤트 1 · 채집 1" % [seed, battles])
		_check(fog >= 1 and fog <= 2, "씨앗 %d: 안개 %d" % [seed, fog])
		_check(kinds.values().all(func(n: int) -> bool: return n <= 2), "씨앗 %d: 같은 종류 최대 2" % seed)
	var travelers: int = 0
	for seed in range(40):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		travelers += 1 if night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler") else 0
	_check(travelers > 10 and travelers < 30, "나그네: 밤마다 약 50%% (%d/40)" % travelers)


func _test_favored() -> void:
	var on_first: int = 0
	var total: int = 0
	for seed in range(60):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		for at: String in night.pins:
			if night.pins[at].kind == "gather":
				total += 1
				on_first += 1 if at == "herb_grove" else 0
	_check(on_first * 2 > total, "채집 핀은 대개 약초 숲에 (%d/%d)" % [on_first, total])


func _test_moon_pins() -> void:
	var full: NightMapLogic = _night(10, ["lord"], "full")
	full.boss_night = true
	full.place_pins()
	_check(full.pins.has("wolf_den") and full.pins.wolf_den.kind == "boss" and full.pins.wolf_den.battles == ["wolf|ash_fang|wolf"], "보름: 늑대 굴에 보스")
	_check(full.pins.size() == 4 and not full.pins.wolf_den.fog and full.danger(full.pins.wolf_den) == 3, "보스 + 3곳, 보스는 안개 없음 · 해골 3")
	var dark: NightMapLogic = _night(9, ["lord"], "new")
	dark.place_pins()
	_check(dark.pins.size() == 3 and dark.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "treasure"), "그믐: 핀 3곳, 보물 있음")


func _test_sweep() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.party_level = 7.0
	night.pins = {"path_a": {"kind": "beast", "site": "path_a", "fog": false, "battles": ["wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	_check(night.can_sweep(night.pins.path_a) and night.danger(night.pins.path_a) == 0, "파티 7레벨 vs 늑대 1레벨: 위험도 0 → 쓸어버리기")
	night.move_to("path_a")
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return o.id)
	_check(ids.has("sweep"), "쓸어버리기 버튼")
	night.act("sweep")
	_check(night.pin_at("path_a").is_empty() and night.minutes == 40 and night.loot.get("exp", 0) > 0, "쓸어버리기: 전투 화면 없이 +10분, 경험치 절반")
	var boss: NightMapLogic = _night(10)
	boss.party_level = 20.0
	var pin: Dictionary = {"kind": "boss", "site": "wolf_den", "battles": ["wolf|ash_fang|wolf"], "level": 4, "index": 0}
	_check(not boss.can_sweep(pin), "보스는 쓸어버리기 없음")
	var hard: NightMapLogic = _night(6)
	var den: Dictionary = {"kind": "beast", "site": "wolf_den", "battles": ["wolf|sigil_wolf"], "level": 6, "index": 0}
	_check(hard.danger(den) == 3, "파티 1레벨 vs 굴 6레벨 + 정예: 해골 3")
	# 전투력 비교 (C-051 10장): 같은 무리도 파티가 세지면 해골이 줄어듦 · 튜토리얼 전투는 쓸어버리기 없음
	var tut: Dictionary = {"kind": "beast", "site": "path_a", "battles": ["wolf"], "level": 1, "index": 0, "lessons": [1]}
	night.party_level = 7.0
	_check(night.power_ratio(tut) < 0.3 and not night.can_sweep(tut) and night.danger(tut) == 1, "튜토리얼 전투: 약해도 쓸어버리기 없음 (해골 1)")
	var pack: Dictionary = {"kind": "beast", "site": "path_b", "battles": ["wolf|wolf|wolf"], "level": 3, "index": 0}
	var weak_party: NightMapLogic = _night(6, ["lord"])
	var strong_party: NightMapLogic = _night(6, ["lord", "blacksmith", "cook", "hunter"])
	strong_party.party_level = 5.0
	_check(weak_party.danger(pack) > strong_party.danger(pack), "영주 혼자면 늑대 셋이 더 위험 (해골 %d > %d)" % [weak_party.danger(pack), strong_party.danger(pack)])
	strong_party.party_power = 1.0
	_check(strong_party.danger(pack) == 3, "RunState가 넣은 파티 전투력을 씀 (아주 약하면 해골 3)")


func _test_events() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"path_a": {"kind": "traveler", "site": "path_a", "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("path_a")
	var options: Array[Dictionary] = night.pin_options()
	_check(options.size() == 3, "나그네: 마신다 / 조금만 / 지나간다")
	night.act("choice:0")
	_check(night.loot.blood == 15 and night.suspicion == 8 and night.notes.size() == 1 and night.minutes == 40, "마신다: 피 +15 · 내일 의심 +8 · 새벽 세바스 한 줄 · +10분")
	var sip: NightMapLogic = _night(6)
	sip.pins = {"path_a": {"kind": "traveler", "site": "path_a", "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	sip.move_to("path_a")
	sip.act("choice:1")
	_check(sip.loot.blood == 5 and sip.suspicion == 2 and sip.lord_hp_cost_pct == 5, "조금만: 피 +5 · 의심 +2 · 영주 HP −5%")
	var patrol: NightMapLogic = _night(6)
	patrol.pins = {"path_a": {"kind": "event", "site": "path_a", "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "church_patrol", "done": false}}
	var requests: Array[Dictionary] = []
	patrol.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	patrol.move_to("path_a")
	_check(not patrol.pin_options()[2].enabled, "매혹으로 돌려보내기 (피 −5): 오늘 모은 피가 모자라면 못 고름")
	patrol.act("choice:1")
	_check(requests.size() == 1 and requests[0].enemies == ["silver_monk", "priest"] and patrol.suspicion == 3, "싸운다: 교회 전투 + 의심 +3")
	patrol.resolve_battle(BattleLogic.Result.VICTORY)
	_check(patrol.pin_at("path_a").is_empty() and patrol.suspicion == 3, "전투가 끝나면 이벤트 핀 끝 (의심은 한 번만)")
	var wagon_battles: Array[int] = [0]
	for seed in range(20):
		var w: NightMapLogic = _night(6)
		w.rng.seed = seed
		w.pins = {"path_a": {"kind": "event", "site": "path_a", "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "abandoned_wagon", "done": false}}
		w.battle_requested.connect(func(_r: Dictionary) -> void: wagon_battles[0] += 1)
		w.move_to("path_a")
		w.act("choice:0")
		_check(w.is_waiting_battle() != (w.loot.get("gold", 0) == 40), "씨앗 %d: 마차 — 금화 또는 매복 (둘 중 하나)" % seed)
	_check(wagon_battles[0] > 3 and wagon_battles[0] < 17, "마차 매복 약 50%% (%d/20)" % wagon_battles[0])


func _test_abilities() -> void:
	var night: NightMapLogic = _night(6)
	night.place_pins()
	night.use_dark()
	_check(night.dark_ready and night.dark_left == 1 and night.lord_hp_cost_pct == 3, "어둠 걸음: 다음 전투 기습 준비 · 최대 HP 3%")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.pins["path_a"] = {"kind": "beast", "site": "path_a", "fog": false, "battles": ["wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	night.move_to("path_a")
	night.act("fight")
	_check(requests[0].initiative == FieldLogic.Initiative.AMBUSH and not night.dark_ready, "다음 전투: 기습 (한 번 쓰면 꺼짐)")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	var fogged: int = night.pins.values().filter(func(p: Dictionary) -> bool: return p.fog and not p.done).size()
	var before: int = night.minutes
	night.use_scent()
	_check(night.pins.values().all(func(p: Dictionary) -> bool: return not p.fog) and night.minutes == before + 10 and night.scent_left == 0, "피 냄새: 안개 %d곳 모두 드러남 · +10분 · 밤에 1번" % fogged)
	_check(night.use_scent().contains("더 못"), "피 냄새 두 번째: 못 씀")
	night.use_bat()
	night.use_bat()
	_check(not night.bat_next and night.bat_left == 2, "박쥐 변신을 다시 누르면 취소 (횟수 그대로)")


func _test_dawn_tower() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.move_to("path_b")
	night.move_to("wolf_den")
	night.move_to("bat_tower")
	_check(night.flags.has("tower:bat_tower"), "박쥐 탑에 처음 도착하면 켜짐")
	_check(night.home_minutes() == 30, "켜진 탑에 있으면 성까지 30분 (순간 이동)")
	night.minutes = night.night_length - 20
	_check(night.home_late() and night.is_warning(), "05:40에 성까지 30분 → 빨강 (06:00 넘김)")
	night.go_home()
	_check(night.returned and night.is_dawn() and night.sun_hits == 2, "06:10 도착: 햇빛 2번 (06:00 · 06:10) · 새벽 손실")
	var walk: NightMapLogic = _night(6)
	walk.minutes = walk.night_length - 5
	walk.move_to("path_a")
	_check(walk.sun_hits == 3, "06:00을 넘겨 25분 이동: 햇빛 3번 (06:00 · 06:10 · 06:20)")


func _test_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.recruit("blacksmith")
	run.recruit("cook")
	run.prologue = false
	var night: NightMapLogic = run.make_night_map()
	_check(night.day == 1 and night.clock_text() == "18:00" and night.night_length == 720 and night.pins.size() == 2, "1일 첫 밤: 18:00 (12시간), 고정 핀 2개 (C-064)")
	_check(night.party_ids == ["lord", "blacksmith", "cook"], "파티: 영주 + 볼크 + 마르타")
	_check(run.moon_phase(7) == "full" and run.moon_phase(6) == "" and run.moon_phase(14) == "full" and run.moon_phase(8) == "new" and run.moon_phase(28) == "full" and run.is_boss_night() == false, "달 7일 (C-058): 7 · 14 · 28일 보름 · 8일 그믐")
	var bn := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 14, "full")
	bn.boss_night = true
	bn.boss_override = run.plan.boss_groups[14]
	bn.place_pins()
	_check(bn.pins.has("bandit_camp") and String(bn.pins.bandit_camp.kind) == "boss" and run.plan.boss_nights == PackedInt32Array([7, 14, 21]) and run.plan.forced_hunter_days == PackedInt32Array([28]) and run.plan.night_count() == 28,
		"C-058: 보스 7 · 14 · 21 (14일은 그 날의 무리), 28일 강제 방어, 밤 1~28일 28번 (C-064)")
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
	_check(run.territory.suspicion == suspicion_before + 8, "다음 날 의심 +8")
	var notes: Array = run.last_night.get("notes", [])
	_check(notes.size() == 2 and String(notes[0]).contains("여행자"), "새벽 보고: 세바스 한 줄 + 수군거림")
	_check(run.night_done and run.picks_left == 1 and run.night_wins == 2, "밤 끝 → 칙령 보상 1번 (이긴 전투 2)")
	run.finish_return()
	_check(not run.has_joined("hunter") and run.current_day() == 2, "2일 밤: 리라는 아직 (도적 야영지에서 구출)")
	var day2: NightMapLogic = run.make_night_map()
	_check(day2.recruit_points.get("bandit_camp", "") == "hunter" and day2.pins.has("bandit_camp"), "2일 밤 지도: 도적 야영지에 리라")


func _test_suspend() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.move_to("path_a")
	night.loot = {"blood": 7}
	night.suspicion = 2
	night.flags = {"tower:bat_tower": true}
	var text: String = JSON.stringify(night.to_dict())
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(text), load("res://data/field/rules.tres"))
	_check(back.site == "path_a" and back.minutes == 30 and back.pins.size() == night.pins.size(), "자리 · 시계 · 핀 그대로")
	_check(back.loot.blood == 7 and back.suspicion == 2 and back.flags.has("tower:bat_tower"), "전리품 · 의심 · 박쥐 탑")
	_check(back.clock_text() == night.clock_text() and back.night_length == night.night_length, "시각 · 밤 길이")


func _test_event_data() -> void:
	var night: NightMapLogic = _night(6)
	var events: Array[NightEventData] = night.load_events()
	var normal: int = events.filter(func(e: NightEventData) -> bool: return e.stage == 1 and e.condition == "").size()
	_check(normal == 5, "1단계 글 이벤트 5개 (C-049 답: 먼저 5개)")
	_check(events.any(func(e: NightEventData) -> bool: return e.id == "traveler" and e.choices.size() == 3), "나그네 선택지 3개")
	for e in events:
		_check(not e.choices.is_empty() and e.text != "", "%s: 글 · 선택지" % e.id)


## C-064: 쉰 밤만큼 튜토리얼 밤이 다음에 나가는 밤으로 밀림 (리라 구출도 같이)
func _test_tutorial_slide() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.leave_territory()
	run.rest_night()  # 1일 밤 쉼
	_check(run.rested_days == [1] and run.last_night.joined.is_empty(), "1일 밤을 쉼 (새벽에 찾아오는 동료 없음)")
	run.finish_return()
	_check(run.current_day() == 2 and run.tutorial_step() == 1, "2일 밤 = 튜토리얼 밤 1")
	var night: NightMapLogic = run.make_night_map()
	_check(night.pins.size() == 2 and night.pins.has("path_a") and night.pins.has("path_b"), "2일 밤에 첫 밤 핀 (숲길 늑대 둘)")
	run.night_index += 1
	_check(run.current_day() == 3 and run.tutorial_step() == 2 and run.recruit_points().get("bandit_camp", "") == "hunter", "3일 밤 = 튜토리얼 밤 2 (도적 야영지 리라)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.rested_days == [1] and copy.tutorial_step() == 2, "저장: 쉰 밤")
