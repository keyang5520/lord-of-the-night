extends SceneTree
## 화면 없이 밤 지도 로직만 확인하는 테스트 (C-049, field-play.md · field.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_night_map_logic.gd

const MAP: String = "res://data/field/maps/frontier.tres"

var _failures: int = 0


func _init() -> void:
	_run("밤의 땅 (C-085): 방사형 · 가지 4 · 고리 4 · 초소 4", _test_map)
	_run("시계: 행동할 때만 · 첫 밤 22:00 · 보름 · 그믐", _test_clock)
	_run("한 칸 이동 · 볼크 곁길 · 박쥐 지름길", _test_route)
	_run("튜토리얼 밤 1 (1일, 서): 도착하면 바로 전투 → [귀환]", _test_tutorial_day3)
	_run("튜토리얼 밤 2 (2일, 동): 도적 야영지 리라 구출 · 더 털기 · 성 지나기 · 채집", _test_tutorial_day4)
	_run("튜토리얼 밤 3 (3일, 남): 예배당 연속 전투 · 핀치 · 나그네 · 보물 바로", _test_tutorial_day5)
	_run("C-110 열린 칸 전부에 핀: 비율 · 줄 · 글 이벤트 한 번 · 나그네", _test_random_pins)
	_run("자리마다 자주 나오는 종류", _test_favored)
	_run("보름 보스 · 그믐 보물 · 리라 감독", _test_moon_pins)
	_run("C-110 빈 칸 작은 일 · [지나간다]", _test_small_events)
	_run("C-112 ②: 마법 재료를 밤에 얻는 곳", _test_magic_loot)
	_run("C-112 ③: 마구간 → 마차 두 칸", _test_wagon)
	_run("C-112 ④: 포탈 · 표석", _test_portal)
	_run("C-112 ⑤: 종족 마을 (적대 · 점령 · 공물)", _test_village)
	_run("C-112 ⑥: 마을 3곳 (늑대인간 · 고블린 · 망령)", _test_villages_more)
	_run("C-112 ⑦: 숨은 자리 6", _test_hidden)
	_run("위험도 · 해골 0도 전투", _test_danger)
	_run("글 이벤트 · 나그네", _test_events)
	_run("영주 지도 능력", _test_abilities)
	_run("새벽 · 햇빛 · 범위 🌅", _test_dawn_reach)
	_run("C-053: 안개 · 초소 장악 · 출전 위치", _test_outposts)
	_run("C-085: 안개는 1막 동안 · 그림자 군주", _test_fog_persists)
	_run("C-053: 특별 핀 · 드워프 침투 · 분노", _test_frontier_pins)
	_run("런: 지도 만들기 · 귀환 정산 · 의심 · 새벽 한 줄", _test_run)
	_run("중단 저장: to_dict → from_dict", _test_suspend)
	_run("C-064: 쉰 밤 뒤 튜토리얼 밤 밀림", _test_tutorial_slide)
	_run("글 이벤트 데이터 (CSV → tres)", _test_event_data)
	_run("C-097: 방향마다 다른 얼굴 (모양 · 이동 시간 · 짙은 숲 · 눈에 띔 · 아래로 · 경보)", _test_faces)
	_run("C-098: 늑대 뒷줄 노림 · 늑대 우두머리", _test_back_bite)
	_run("C-099: 드워프 호감 (선물 · 강철 사기 · 약탈 −30 · 분노 60↑ 멈춤 · 의뢰 · 60/100 보상)", _test_dwarf_favor)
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
	night.rules = night.rules.duplicate() as FieldRules  # 테스트마다 규칙을 바꿔도 다른 테스트에 안 번짐
	night.rules.small_chance = ""  # 빈 칸 작은 일은 _test_small_events에서만 (C-110)
	night.rng.seed = 42
	night.party_ids = party
	night.party_level = 1.0
	night.blood_pool = 100
	return night


## 튜토리얼 밤의 고정 핀만 남김 (C-110: 나머지 열린 칸은 채워짐 → 길을 정해 걷는 테스트용)
func _fixed_only(night: NightMapLogic) -> void:
	var step: int = night.tutorial_step if night.tutorial_step > 0 else night.day
	var fixed: Array = (night.map.tutorial.get(step, []) as Array).map(func(e: Dictionary) -> String: return String(e.site))
	for at: String in night.pins.keys():
		if not fixed.has(at):
			night.pins.erase(at)


## 열린 칸(성 · 초소 빼고)에 핀이 다 있나
func _all_filled(night: NightMapLogic) -> bool:
	for s in night.map.sites:
		if String(s.get("role", "")) == "" and night.site_open(String(s.id)) and not night.pins.has(String(s.id)):
			var fillable: bool = false  # 보스 · 드워프 장소처럼 채울 종류가 없는 칸은 비어도 됨 (빈 칸 작은 일)
			for cat: String in NightMapLogic.FILL_KINDS:
				for kind: String in NightMapLogic.FILL_KINDS[cat]:
					fillable = fillable or (night.map.pin_kinds(String(s.id)).has(kind) and not kind in ["event", "traveler"])
			if fillable:
				return false
	return true


func _test_map() -> void:
	var map: NightMapData = load(MAP)
	var rings: Array[int] = [0, 0, 0, 0, 0]
	var branches: Dictionary = {}
	for s in map.sites:
		if bool(s.get("hidden", false)):  # 숨은 자리 6은 따로 (C-112 ⑦)
			continue
		rings[int(s.ring)] += 1
		if String(s.branch) != "":
			branches[s.branch] = int(branches.get(s.branch, 0)) + 1
	_check(map.sites.size() == 60 and rings == [1, 9, 14, 18, 12], "자리 53 + 성 + 숨은 자리 6 (C-112 마을 3곳 더함, 고리 1 · 2 · 3 · 4 = 9 · 14 · 18 · 12) (%s)" % [rings])
	_check(branches == {"west": 16, "east": 13, "south": 11, "north": 13}, "가지 4개 (C-097): 서 16 · 동 13 · 남 11 · 북 8 + 4고리 5 (C-112 마을 3곳) (%s)" % branches)
	var castle: Dictionary = map.site_by_role("castle")
	_check(castle.id == "castle" and castle.pos == Vector2(0.5, 0.5), "성은 가운데")
	var fp: Vector2 = map.site("forest_path").pos
	var bc: Vector2 = map.site("signpost").pos
	var ch: Vector2 = map.site("chapel").pos
	var rp: Vector2 = map.site("rock_pass").pos
	_check(fp.x < 0.5 and bc.x > 0.5 and ch.y > 0.5 and rp.y < 0.5, "서 · 동 · 남 · 북 방향 (화면: 왼 · 오른 · 아래 · 위)")
	var outposts: Array = map.sites.filter(func(s: Dictionary) -> bool: return s.role == "outpost")
	_check(outposts.size() == 4 and map.site("bat_tower").role == "outpost" and map.site("bandit_fort").role == "outpost", "초소 4 (버려진 망루 · 도적 초소 · 초병 막사 · 국경 초소)")
	for road in map.roads:
		_check(not map.site(road.a).is_empty() and not map.site(road.b).is_empty(), "길 %s—%s: 양 끝 자리가 있음" % [road.a, road.b])
	_check(map.roads.filter(func(r: Dictionary) -> bool: return bool(r.get("bat", false))).size() == 3 and map.roads.filter(func(r: Dictionary) -> bool: return bool(r.get("side", false)) and not NightMapLogic.HIDDEN.has(String(r.b))).size() == 4, "박쥐 지름길 3 · 곁길 4 (볼크 2, 숨은 자리 길은 따로)")
	_check(map.pin_kinds("bandit_camp")[0] == "bandit" and map.pin_kinds("herb_grove")[0] == "gather", "자리마다 놓일 핀 (첫 번째 = 자주 나오는 종류)")
	_check(int(map.site("wild_edge").enemy_level) == 9 and int(map.site("forest_path").enemy_level) == 2 and int(map.site("herb_grove").enemy_level) == 3 and int(map.site("bandit_camp").enemy_level) == 2 and int(map.site("chapel").enemy_level) == 4 and not map.site("border_keep").has("unlock_day"), "적 레벨은 자리마다 · 열리는 날 없음 (C-112) (C-098: 서 1고리 Lv2 · 약초 숲 3 · 도적 야영지 2 · 예배당 4)")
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
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("forest_path")
	_check(night.minutes == 30 and night.clock_text() == "18:30", "성 → 숲길 30분")


## C-085: 한 칸씩 (길 이웃만) · 볼크 곁길 · 박쥐 지름길
func _test_route() -> void:
	var night: NightMapLogic = _night(6)
	night.flags["seen:forest_path"] = true
	_check(night.site_visible("herb_grove") and not night.can_move("herb_grove") and night.move_block_reason("herb_grove").begins_with("한 칸씩"), "이웃이 아닌 자리는 보여도 못 감 (%s)" % night.move_block_reason("herb_grove"))
	_check(night.movable_neighbors().size() == 4 and night.can_move("rock_pass"), "성 이웃 4곳 (6일: 숲길 · 이정표 · 예배당 · 바위 고개)")
	_check(not night.can_move("wolf_den") and night.move_block_reason("wolf_den").begins_with("박쥐"), "성 ↔ 늑대 굴은 박쥐 변신으로만")
	night.bat_next = true
	_check(night.can_move("wolf_den") and night.step_minutes("wolf_den") == 45, "박쥐: 성 → 늑대 굴 1시간 30분 → 45분")
	night.bat_next = false
	_check(night.route("castle", "wolf_den").minutes == 60, "가장 빠른 길 (귀환 · 범위용): 성 → 숲길 → 늑대 굴 1시간 (서는 30분씩)")
	var day10: NightMapLogic = _night(10)
	var volk: NightMapLogic = _night(10, ["lord", "blacksmith"])
	_check(day10.route("deep_mine", "bat_tower").minutes == 360 and volk.route("deep_mine", "bat_tower").minutes == 60, "볼크 곁길: 깊은 갱도 ↔ 버려진 망루 (6시간 → 1시간)")
	volk.site = "wolf_den"
	day10.site = "wolf_den"
	day10.flags["seen:wolf_den"] = true
	volk.flags["seen:wolf_den"] = true
	_check(not day10.can_move("graveyard") and day10.move_block_reason("graveyard").contains("볼크") and volk.can_move("graveyard"), "바위로 막힌 곁길: 볼크가 있어야 (늑대 굴 ↔ 묘지 야영지)")
	var early: NightMapLogic = _night(1)
	_check(early.can_move("signpost") and early.can_move("chapel") and early.can_move("rock_pass") and not early.site_visible("dwarf_village") and early.move_block_reason("dwarf_village").contains("안개"), "1일에도 네 방향 1고리로 감 (C-112 열리는 날 없음) · 먼 자리는 안개")
	_check(not early.can_move("castle"), "성에 있으면 성으로는 이동 없음")


func _test_tutorial_day3() -> void:
	var night: NightMapLogic = _night(1, ["lord", "blacksmith", "cook"], "", 22 * 60)
	night.place_pins()
	_check(_all_filled(night) and night.pins.size() > 2, "튜토리얼 1일도 나머지 열린 칸을 채움 (C-110, 핀 %d곳)" % night.pins.size())
	_fixed_only(night)
	_check(night.pins.size() == 2 and night.pins.forest_path.battles == ["wolf|wolf"] and night.pins.herb_grove.battles == ["wolf_alpha"] and String(night.pins.herb_grove.get("trinket", "")) == "wolf_tooth" and String(night.pins.herb_grove.get("title", "")).contains("우두머리"), "고정 핀 2개 (C-098): 숲길 늑대 2 · 약초 숲 늑대 우두머리 (이기면 늑대 이빨 목걸이)")
	_check(night.site_visible("forest_path") and not night.site_visible("herb_grove"), "처음엔 성과 성 바로 옆 칸만 보임 (약초 숲은 안 보임)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("forest_path")
	_check(requests.size() == 1 and requests[0].enemies == ["wolf", "wolf"] and int(requests[0].enemy_level) == 2 and is_equal_approx(float(requests[0].back_bite), 0.3) and requests[0].initiative == FieldLogic.Initiative.PLAYER_FIRST and requests[0].lesson == 1, "도착하면 바로 전투 (확인 창 없음): 늑대 2 (Lv2), 아군 선제, 튜토리얼 1, 1~3일 늑대 뒷줄 노림 30%")
	_check(night.is_waiting_battle() and not night.can_move("herb_grove"), "전투 중엔 이동 못 함")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("forest_path").is_empty() and night.minutes == 60, "이기면 핀이 사라지고 +30분 (이동 30 + 전투 30)")
	_check(night.site_visible("herb_grove") and night.can_move("herb_grove"), "숲길에 오면 약초 숲이 드러남")
	night.move_to("herb_grove")
	_check(requests.size() == 2 and requests[1].enemies == ["wolf_alpha"] and requests[1].initiative == FieldLogic.Initiative.ENEMY_FIRST, "약초 숲 도착 → 바로 늑대 우두머리 (정예라 적 선제)")
	night.resolve_battle(BattleLogic.Result.VICTORY, 10)
	_check(night.pin_at("herb_grove").is_empty() and night.minutes == 130, "장기전 「동이 터온다」 +10분도 밤 시간에 (60 + 이동 30 + 전투 30 + 10)")
	_check(night.specials.any(func(sp: Dictionary) -> bool: return sp.type == "trinket" and String(sp.get("id", "")) == "wolf_tooth"), "우두머리를 이기면 늑대 이빨 목걸이 (새벽에 받음)")
	_check(night.wins == 2 and NightMapLogic.from_dict(night.to_dict(), night.rules).wins == 2, "이긴 전투 수 2, 중단 저장에도")
	_check(night.home_minutes() == 60 and night.clock_text(night.minutes + night.home_minutes()) == "01:10", "성까지 1시간 → 01:10 도착")
	night.go_home()
	_check(night.returned and night.site == "castle" and not night.is_dawn() and night.minutes == 190, "[귀환] 한 번에 성 (가장 빠른 길), 밤 끝")


func _test_tutorial_day4() -> void:
	var night: NightMapLogic = _night(2, ["lord", "blacksmith", "cook"])
	night.recruit_points = {"bandit_camp": "hunter"}
	night.place_pins()
	_fixed_only(night)
	_check(night.pins.has("bandit_camp") and night.pins.herb_grove.kind == "gather" and night.pins.forest_path.event == "lost_person", "고정 핀: 도적 야영지 · 채집 · 길 잃은 사람")
	var joined: Array[String] = []
	night.recruited.connect(func(id: String) -> void: joined.append(id))
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("signpost")
	night.move_to("bandit_camp")
	_check(night.minutes == 90 and night.is_waiting_battle(), "이정표 (큰길 30분) → 도적 야영지 (갈래 1시간), 도착하면 바로 전투")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(joined == ["hunter"] and night.recruit_points.is_empty(), "구출 자리 첫 전투를 이기면 구함 신호 (C-099: 파티엔 런이 넣음)")
	night.party_ids.append("hunter")  # 궁수 (리라 틀)가 있으면
	var options: Array[Dictionary] = night.pin_options()
	_check(options.size() == 2 and options[0].id == "fight" and options[0].label.begins_with("더 털기") and options[1].id == "leave" and options[1].label == "떠나기", "더 털기 / 떠나기")
	_check(night.pin_title().contains("적:"), "리라가 있으면 적 구성이 보임 (멀리 보기)")
	night.act("fight")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("bandit_camp").is_empty() and night.loot.get("gold", 0) == night.rules.bandit_vault_gold, "더 털기를 이기면 금고 금화, 핀 끝")
	night.move_to("signpost")
	night.move_to("castle")
	_check(not night.returned and night.site == "castle", "성은 그냥 지나가는 자리 (밤은 [귀환]으로만 끝남)")
	night.move_to("forest_path")
	var ev: Array[Dictionary] = night.pin_options()
	_check(ev.size() == 2 and ev[0].id == "choice:0" and night.pin_title() != "" and not ev.any(func(o: Dictionary) -> bool: return o.id == "pass"), "도착하면 글 이벤트 선택지가 바로 (선택지에 「지나간다」가 있으면 [지나간다]를 또 붙이지 않음)")
	night.act("choice:0")
	var residents: int = int(night.loot.get("residents", 0))
	_check(residents >= 1 and residents <= 3 and night.pin_at("forest_path").is_empty(), "길 잃은 사람을 데려감: 내일 영지민 +1~3")
	night.move_to("herb_grove")
	_check(night.pin_options().any(func(o: Dictionary) -> bool: return o.id == "gather:wood"), "채집: 고르는 창이 바로")
	night.act("gather:wood")
	_check(night.loot.get("wood", 0) == 12, "채집: 나무를 많이 (하나만 고름)")


func _test_tutorial_day5() -> void:
	var night: NightMapLogic = _night(3, ["lord", "blacksmith", "cook", "hunter"])
	night.recruit_points = {"chapel": "tax_officer"}
	night.place_pins()
	_fixed_only(night)
	_check(night.pins.chapel.battles.size() == 2 and night.pins.chapel.enemy_first == [true, true], "예배당: 연속 전투 2번 (둘 다 매복, C-099 영주 + 사냥꾼 1명 기준)")
	_check(night.pins.herb_grove.kind == "treasure" and not night.pins.herb_grove.has("fog"), "약초 숲의 보물 (숨는 핀 없음)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("chapel")
	_check(night.minutes == 60 and requests.size() == 1, "예배당 (순례길 1시간) → 바로 전투")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.recruit_points.is_empty(), "첫 전투 뒤 구함 (구출 지점이 비워짐)")
	night.act("fight")
	_check(requests[1].initiative == FieldLogic.Initiative.ENEMY_FIRST, "두 번째 전투: 적 선제 (숲의 매복)")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	var gold: int = int(night.loot.get("gold", 0))
	_check(night.pin_at("chapel").is_empty() and gold > 0, "연속 전투를 마치면 보물상자")
	night.move_to("castle")
	night.move_to("forest_path")
	_check(night.pin_here().kind == "traveler" and night.pin_title().begins_with("나그네"), "나그네 첫 등장")
	night.act("choice:2")
	night.move_to("herb_grove")
	_check(night.pin_at("herb_grove").is_empty() and int(night.loot.get("gold", 0)) > gold, "보물은 도착하면 바로 받음")


func _test_random_pins() -> void:
	var cats: Dictionary = {}
	var long_runs: int = 0
	for seed in [1, 2, 3, 4, 5, 6, 7, 8]:
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		_check(_all_filled(night), "씨앗 %d: 열린 칸 전부에 핀 (C-110, %d곳)" % [seed, night.pins.size()])
		var used_events: Array[String] = []
		for at: String in night.pins.keys():
			var pin: Dictionary = night.pins[at]
			_check(not pin.has("fog"), "씨앗 %d: 숨는 핀 없음" % seed)
			_check(night.site_open(at) and (night.map.pin_kinds(at).has(pin.kind) or pin.kind in ["outpost", "black_cart", "wolfpack"]), "씨앗 %d: %s에 %s (놓일 수 있는 자리)" % [seed, at, pin.kind])
			var cat: String = night._pin_category(String(pin.kind))
			cats[cat] = int(cats.get(cat, 0)) + 1
			if pin.kind == "event":
				_check(not used_events.has(String(pin.event)), "씨앗 %d: 같은 글 이벤트는 한 밤에 한 번 (%s)" % [seed, pin.event])
				used_events.append(String(pin.event))
			if cat != "special":
				night.pins.erase(at)  # 자기를 빼고 다시 재면 = 이 칸을 놓을 때의 줄 길이
				if night._run_length(at, cat) > night.rules.pin_run_max and not _run_has_forced(night, at, cat):
					long_runs += 1
				night.pins[at] = pin
		_check(night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "traveler").size() <= 1, "씨앗 %d: 나그네는 밤에 한 명까지" % seed)
	var total: int = 0
	for n: int in cats.values():
		total += n
	_check(float(cats.get("battle", 0)) / total > 0.35 and float(cats.get("battle", 0)) / total < 0.6 and cats.get("gather", 0) > 0 and cats.get("event", 0) > 0 and cats.get("treasure", 0) > 0,
		"묶음 비율: 전투 %d · 글 이벤트 %d · 채집 %d · 보물 %d · 특별 %d (전투 40%% 목표, 자리가 받는 종류만)" % [cats.get("battle", 0), cats.get("event", 0), cats.get("gather", 0), cats.get("treasure", 0), cats.get("special", 0)])
	_check(long_runs <= 2, "같은 묶음이 길로 3칸 넘게 이어지지 않음 (어쩔 수 없는 칸이 낀 줄은 빼고, %d)" % long_runs)
	var travelers: int = 0
	for seed in range(40):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.place_pins()
		travelers += 1 if night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler") else 0
	_check(travelers > 10 and travelers < 40, "나그네: 글 이벤트 몫 안에서 가끔 (%d/40)" % travelers)
	var early: NightMapLogic = _night(3)
	early.place_pins()
	_check(not early.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler" and not early.map.tutorial.get(3, []).any(func(e: Dictionary) -> bool: return String(e.site) == String(p.site))), "나그네는 4일부터 (3일 밤엔 고정 핀의 나그네만)")


## 그 줄 (at에서 길로 이어진 같은 묶음 칸)에 어쩔 수 없는 칸이 끼었나: 채우기 전에 놓인 핀 (초소 · 현상수배 · 늑대 무리 …)이거나
## 글 이벤트를 빼면 고를 묶음이 하나뿐인 칸 (C-112: 모든 자리가 열려 글 이벤트가 모자람)
func _run_has_forced(night: NightMapLogic, at: String, cat: String) -> bool:
	var seen: Dictionary = {at: true}
	var frontier: Array[String] = [at]
	while not frontier.is_empty():
		var cur: String = frontier.pop_back()
		if cur != at:
			var kind: String = String(night.pins[cur].kind)
			if not (night.FILL_KINDS[cat] as Array).has(kind):
				return true
			var n: int = 0
			for c: String in ["battle", "gather", "treasure"]:
				if (night.FILL_KINDS[c] as Array).any(func(k: String) -> bool: return night.map.pin_kinds(cur).has(k)):
					n += 1
			if n <= 1:
				return true
		for other in night._road_neighbors(cur):
			if not seen.has(other) and night.pins.has(other) and night._pin_category(String(night.pins[other].kind)) == cat:
				seen[other] = true
				frontier.append(other)
	return false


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
				on_first += 1 if night.map.pin_kinds(at)[0] == "gather" else 0
	_check(on_first * 2 > total, "채집 핀은 대개 채집이 첫 종류인 자리에 (약초 숲 · 바위 고개 · 광산 입구) (%d/%d)" % [on_first, total])


func _test_moon_pins() -> void:
	var full: NightMapLogic = _night(10, ["lord"], "full")
	full.boss_night = true
	full.place_pins()
	_check(full.pins.has("wolf_den") and full.pins.wolf_den.kind == "boss" and full.pins.wolf_den.battles == ["wolf|ash_fang|wolf"], "보름: 늑대 굴에 보스")
	_check(_all_filled(full) and full.danger(full.pins.wolf_den) == 3, "보름: 보스 + 나머지 열린 칸 전부, 보스는 해골 3")
	_check(full.fill_ratio().battle < _night(10).fill_ratio().battle, "보름: 전투 비율 −10%%p (%d)" % full.fill_ratio().battle)
	var dark: NightMapLogic = _night(9, ["lord"], "new")
	dark.place_pins()
	var r: Dictionary = dark.fill_ratio()
	var base: Dictionary = _night(9).fill_ratio()
	_check(_all_filled(dark) and r.treasure == base.treasure + 15 and r.gather == base.gather + 15, "그믐: 열린 칸 전부, 보물 · 채집 비율 +15%%p")
	var lira: NightMapLogic = _night(9)
	lira.extra_battle_pins = 1
	_check(lira.fill_ratio().battle == base.battle + lira.rules.hunter_battle_bonus, "감독 리라: 다음 밤 전투 비율 +%d%%p" % lira.rules.hunter_battle_bonus)


## 빈 칸 작은 일 (C-110): 핀 없는 칸 · 끝낸 핀 칸에 들어올 때마다 하나. [지나간다]는 시간 안 들고 핀 끝
## C-112 ②: 마법 재료를 밤에 얻는 곳
func _test_magic_loot() -> void:
	var night: NightMapLogic = _night(6)
	night.site = "herb_grove"
	_check(night.gather_list().has("moon_herb:2") and not night.gather_list().has("mana_ore:2"), "서쪽 채집: 월광초 선택지")
	night.moon = "full"
	_check(night.gather_amount("moon_herb", 2) == 4, "보름 밤 월광초 ×2")
	night.moon = ""
	night.site = "deep_mine"
	_check(night.gather_list().has("mana_ore:2") and night.gather_amount("mana_ore", 2) == 4, "갱도 채집: 마석 원석 (갱도 ×2)")
	night.site = "crystal_cave"
	_check(night.gather_amount("mana_ore", 2) == 6, "수정 동굴: 마석 원석 ×3")
	night.site = "spider_nest"
	night.add_magic_loot(["spider", "spider", "wolf"])
	_check(int(night.loot.get("shadow_silk", 0)) == 2, "거미 2마리 → 그림자 비단 2")
	night.site = "crypt_3"
	night.add_magic_loot(["ghoul"])
	_check(int(night.loot.get("soul_ash", 0)) == 5, "지하 묘소 3층 전투 → 영혼 재 2 × 2.25 = 5 (%d)" % int(night.loot.get("soul_ash", 0)))
	night.site = "scout_ridge"
	night.add_magic_loot(["dwarf_shield"])
	_check(int(night.loot.get("rune_stone", 0)) == 1, "드워프 칸 전투 → 룬 돌 1")
	night.rules.small_chance = "gather:100"
	night.rules.small_magic_chance = 100
	night.site = "thicket"
	var before: int = int(night.loot.get("moon_herb", 0))
	night._small_gather()
	_check(int(night.loot.get("moon_herb", 0)) > before, "작은 채집에 그 방향 마법 재료가 섞임 (서 = 월광초)")


## C-112 ③: 마구간 → 마차 두 칸 (가운데 칸은 그냥 지나감 · 시간은 두 길 합 · 지하 묘소는 안 됨)
func _test_wagon() -> void:
	var night: NightMapLogic = _night(6, ["lord"], "", 22 * 60)
	night.place_pins()
	night.flags["seen:forest_path"] = true
	_check(not night.can_move("herb_grove") or night.step_minutes("herb_grove") >= 0, "마차가 없으면 두 칸은 못 감")
	_check(night.two_step_mid("thicket") == "", "마차가 없으면 가운데 칸도 없음")
	night.wagon = true
	_check(night.two_step_mid("thicket") == "forest_path" and night.two_step_minutes("thicket") == 60 and night.can_move("thicket"), "마차: 성 → (숲길) → 덤불길 1시간")
	_check(night.wagon_targets().has("thicket") and not night.wagon_targets().has("forest_path"), "두 칸 자리가 밝게 (이웃은 한 칸 그대로)")
	var middle: Dictionary = {"kind": "beast", "site": "forest_path", "battles": ["wolf|wolf"], "level": 2, "enemy_first": [], "index": 0, "event": "", "done": false}
	night.pins["forest_path"] = middle
	var asked: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.pins.erase("thicket")
	night.move_to("thicket")
	_check(night.site == "thicket" and night.minutes == 60 and asked.is_empty() and not bool(middle.done) and night.site_seen("forest_path"), "가운데 숲길 핀은 안 일어나고 덤불길 도착 (60분)")
	var d: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(d.wagon, "중단 저장에도 마차")
	var south: NightMapLogic = _night(10)
	south.wagon = true
	south.site = "chapel"
	south.flags["seen:chapel"] = true
	south.flags["seen:graveyard"] = true
	_check(south.two_step_mid("crypt") == "", "지하 묘소는 두 칸으로 못 감 (층 차례)")


func _test_small_events() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.pins.erase("forest_path")
	night.pins.erase("herb_grove")
	night.rules.small_chance = "gather:1"
	var before: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	night.move_to("forest_path")
	var gained: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0) - before
	_check(gained >= 1 and gained <= 2 and (night.loot.has("herb") or night.loot.has("wood")) and night.minutes == 30, "작은 채집: 서쪽 약초 · 나무 +1~2, 시간 안 듦 (이동 30분만)")
	night.rules.small_chance = "chatter:1"
	var said: Array[String] = []
	night.message.connect(func(t: String) -> void: said.append(t))
	night.move_to("castle")
	_check(night.pin_here().is_empty() and not said.any(func(t: String) -> bool: return t.contains("「")), "성(출전 위치)에선 작은 일 없음")
	night.move_to("forest_path")
	_check(said.any(func(t: String) -> bool: return t.begins_with(night._unit_name("blacksmith") + ": 「")), "혼잣말: 파티 동료 한 줄 (%s)" % [said.back() if not said.is_empty() else ""])
	night.rules.small_chance = "trace:1"
	var hidden: int = night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size()
	var text: String = night.small_event()
	_check(text.begins_with("흔적") and night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size() == hidden - 1, "흔적: 안 보이던 핀 칸 하나가 드러남 (%s)" % text)
	night.rules.small_chance = "ambush:1"
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.small_event()
	_check(requests.size() == 1 and requests[0].initiative == FieldLogic.Initiative.ENEMY_FIRST and (requests[0].enemies as Array).size() <= 2, "기습: 그 구역 약한 적 1~2마리, 적 선제")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_here().is_empty() and not night.is_waiting_battle(), "기습을 이기면 다시 빈 칸")
	var early: NightMapLogic = _night(3)
	early.rules.small_chance = "ambush:1"
	early.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	early.small_event()
	_check(requests.size() == 1, "1~3일엔 기습 없음")
	# [지나간다]: 글 이벤트 · 채집
	var gather: NightMapLogic = _night(6)
	gather.pins = {"forest_path": {"kind": "gather", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	gather.move_to("forest_path")
	_check(gather.pin_options().any(func(o: Dictionary) -> bool: return o.id == "pass" and o.label == "지나간다"), "채집 창에 [지나간다]")
	var m: int = gather.minutes
	gather.act("pass")
	_check(gather.minutes == m and gather.pin_here().is_empty(), "[지나간다]: 시간 안 듦 · 핀 끝")
	var ev: NightMapLogic = _night(6)
	ev.pins = {"forest_path": {"kind": "event", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "church_patrol", "done": false}}
	ev.move_to("forest_path")
	_check(ev.pin_options().back().id == "pass", "글 이벤트 창에 [지나간다] (선택지에 없을 때)")

## 위험도 해골 (C-051 10장) · 해골 0도 전투 화면 (C-085: 쓸어버리기 없음)
func _test_danger() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.party_level = 7.0
	night.pins = {"forest_path": {"kind": "beast", "site": "forest_path", "battles": ["wolf|wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	_check(night.danger(night.pins.forest_path) == 0, "파티 7레벨 vs 늑대 1레벨: 해골 0 (아주 쉬움)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.move_to("forest_path")
	_check(requests.size() == 1 and night.is_waiting_battle(), "해골 0 늑대도 도착하면 전투 화면")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.pin_at("forest_path").is_empty() and night.minutes == 60, "전투 시간 그대로 (+30분)")
	var hard: NightMapLogic = _night(6)
	var den: Dictionary = {"kind": "beast", "site": "wolf_den", "battles": ["wolf|sigil_wolf"], "level": 6, "index": 0}
	_check(hard.danger(den) == 3, "파티 1레벨 vs 굴 6레벨 + 정예: 해골 3")
	var pack: Dictionary = {"kind": "beast", "site": "forest_path", "battles": ["wolf|wolf|wolf"], "level": 3, "index": 0}
	var weak_party: NightMapLogic = _night(6, ["lord"])
	var strong_party: NightMapLogic = _night(6, ["lord", "blacksmith", "cook", "hunter"])
	strong_party.party_level = 5.0
	_check(weak_party.danger(pack) > strong_party.danger(pack), "영주 혼자면 늑대 셋이 더 위험 (해골 %d > %d)" % [weak_party.danger(pack), strong_party.danger(pack)])
	strong_party.party_power = 1.0
	_check(strong_party.danger(pack) == 3, "RunState가 넣은 파티 전투력을 씀 (아주 약하면 해골 3)")


func _test_events() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"forest_path": {"kind": "traveler", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("forest_path")
	var options: Array[Dictionary] = night.pin_options()
	_check(options.size() == 3, "나그네: 마신다 / 조금만 / 지나간다")
	night.act("choice:0")
	_check(night.loot.blood == 15 and night.suspicion == 8 and night.notes.size() == 1 and night.minutes == 40, "마신다: 피 +15 · 내일 의심 +8 · 새벽 세바스 한 줄 · +10분")
	var sip: NightMapLogic = _night(6)
	sip.pins = {"forest_path": {"kind": "traveler", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	sip.move_to("forest_path")
	sip.act("choice:1")
	_check(sip.loot.blood == 5 and sip.suspicion == 2 and sip.lord_hp_cost_pct == 5, "조금만: 피 +5 · 의심 +2 · 영주 HP −5%")
	var patrol: NightMapLogic = _night(6)
	patrol.pins = {"forest_path": {"kind": "event", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "church_patrol", "done": false}}
	var requests: Array[Dictionary] = []
	patrol.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	patrol.move_to("forest_path")
	_check(not patrol.pin_options()[2].enabled, "매혹으로 돌려보내기 (피 −5): 오늘 모은 피가 모자라면 못 고름")
	patrol.act("choice:1")
	_check(requests.size() == 1 and requests[0].enemies == ["silver_monk", "priest"] and requests[0].enemy_level == 2 and patrol.suspicion == 3, "싸운다: 교회 전투 (자리 레벨) + 의심 +3")
	patrol.resolve_battle(BattleLogic.Result.VICTORY)
	_check(patrol.pin_at("forest_path").is_empty() and patrol.suspicion == 3, "전투가 끝나면 이벤트 핀 끝 (의심은 한 번만)")
	var wagon_battles: Array[int] = [0]
	for seed in range(20):
		var w: NightMapLogic = _night(6)
		w.rng.seed = seed
		w.pins = {"forest_path": {"kind": "event", "site": "forest_path", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "abandoned_wagon", "done": false}}
		w.battle_requested.connect(func(_r: Dictionary) -> void: wagon_battles[0] += 1)
		w.move_to("forest_path")
		w.act("choice:0")
		_check(w.is_waiting_battle() != (w.loot.get("gold", 0) == 40), "씨앗 %d: 마차 — 금화 또는 매복 (둘 중 하나)" % seed)
	_check(wagon_battles[0] > 3 and wagon_battles[0] < 17, "마차 매복 약 50%% (%d/20)" % wagon_battles[0])


func _test_abilities() -> void:
	var night: NightMapLogic = _night(10)
	night.place_pins()
	night.use_dark()
	_check(night.dark_ready and night.dark_left == 1 and night.lord_hp_cost_pct == 0 and night.blood_spent == 5, "어둠 걸음: 다음 전투 기습 준비 · 영지 피 5 (HP 아님, C-053)")
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.pins["forest_path"] = {"kind": "beast", "site": "forest_path", "battles": ["wolf"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	night.move_to("forest_path")
	_check(requests[0].initiative == FieldLogic.Initiative.AMBUSH and not night.dark_ready, "다음 전투: 기습 (한 번 쓰면 꺼짐)")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(not night.site_visible("blood_spring") and not night.site_visible("bat_tower"), "피 냄새 전: 두 칸 너머 (피의 샘 · 망루)는 안 보임")
	var before: int = night.minutes
	night.use_scent()
	_check(night.site_visible("blood_spring") and night.site_visible("bat_tower") and night.flags.has("shown:blood_spring") and not night.site_visible("wild_edge"), "피 냄새: 지금 자리에서 두 칸 안의 열린 자리를 드러냄 (세 칸은 아님)")
	var near: Array = night.sites_within("forest_path", 2).filter(func(at: String) -> bool: return night.pins.has(at) and not night.pins[at].done)
	_check(near.all(func(at: String) -> bool: return bool(night.pins[at].get("scented", false))), "두 칸 안의 핀마다 피 양 (%d곳)" % near.size())
	_check(night.minutes == before + 10 and night.scent_left == 0 and night.blood_spent == 8, "+10분 · 밤에 1번 · 영지 피 3")
	_check(night.use_scent().contains("더 못"), "피 냄새 두 번째: 못 씀")
	night.use_bat()
	_check(night.bat_next and night.blood_spent == 13, "박쥐 변신: 켤 때 영지 피 5")
	night.use_bat()
	_check(not night.bat_next and night.bat_left == 2 and night.blood_spent == 8, "박쥐 변신을 다시 누르면 취소 (횟수 · 피 그대로)")
	var poor: NightMapLogic = _night(6)
	poor.blood_pool = 4
	_check(poor.use_bat().contains("모자란") and not poor.bat_next, "영지 피가 모자라면 못 씀")
	var bloody: Dictionary = {"kind": "beast", "site": "forest_path", "battles": ["wolf|wolf"], "level": 1, "index": 0, "scented": true}
	_check(night.pin_blood(bloody) > 0 and night.pin_tooltip("forest_path") != "", "피 양 = 남은 전투 적의 피 합 (%d)" % night.pin_blood(bloody))


func _test_dawn_reach() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.move_to("forest_path")
	night.move_to("wolf_den")
	_check(night.home_minutes() == 60, "늑대 굴에서 성까지 1시간")
	night.minutes = night.night_length - 20
	_check(night.home_late() and night.is_warning(), "05:40에 성까지 1시간 → 빨강 (06:00 넘김)")
	_check(night.site_visible("graveyard") and not night.can_move("graveyard") and night.move_block_reason("graveyard").begins_with("🌅"), "해 뜨기 전 돌아올 수 없는 이웃은 🌅 너무 멂 (%s)" % night.move_block_reason("graveyard"))
	night.go_home()
	_check(night.returned and night.is_dawn() and night.sun_hits == 5, "06:40 도착: 햇빛 5번 (06:00부터 10분마다) · 새벽 손실 (%d)" % night.sun_hits)
	var walk: NightMapLogic = _night(6)
	walk.move_to("forest_path")
	walk.minutes = walk.night_length - 5
	walk.go_home()
	_check(walk.sun_hits == 3, "06:00을 넘겨 30분 귀환: 햇빛 3번 (06:00 · 06:10 · 06:20) (%d)" % walk.sun_hits)


func _test_outposts() -> void:
	var night: NightMapLogic = _night(16, ["lord", "blacksmith"])
	_check(night.site_visible("forest_path") and night.site_visible("rock_pass") and not night.site_visible("wolf_den") and not night.site_visible("herb_grove"), "처음엔 성 옆 자리만 보임 (박쥐 지름길 끝은 안 보임)")
	night.move_to("forest_path")
	_check(night.site_visible("wolf_den") and night.site_visible("herb_grove") and not night.site_visible("bat_tower") and night.flags.has("seen:forest_path"), "한 칸 가면 그 자리의 이웃이 드러남, 두 칸 너머는 안 보임")
	night.place_pins()
	_check(night.pins.has("bat_tower") and night.pins.bat_tower.kind == "outpost" and night.pins.bat_tower.battles == ["wolf|wolf|wolf"] and int(night.pins.bat_tower.level) == 6, "장악 안 한 초소엔 지키는 무리 (Lv6)")
	night.flags["seen:wolf_den"] = true
	night.site = "wolf_den"
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("bat_tower")
	_check(night.is_waiting_battle(), "초소 도착 → 바로 전투 (확인 창 없음)")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.outpost_taken("bat_tower") and night.pin_at("bat_tower").is_empty() and int(night.loot.get("gold", 0)) == 20, "버려진 망루 장악: 금화 20 · 출전 위치가 됨")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.field_flags["outpost:bat_tower"] = true
	run.set_deploy("bat_tower")
	_check(run.deploy_options().size() == 2 and run.deploy_site == "bat_tower", "해 질 녘 출전 위치: 성 / 버려진 망루")
	var from: NightMapLogic = run.make_night_map()
	_check(from.site == "bat_tower" and from.home_site == "bat_tower" and from.home_minutes() == from.rules.outpost_home_minutes, "초소에서 출발 · 돌아오면 성으로 순간 이동 +30분")
	run.set_deploy("nowhere")
	_check(run.deploy_site == "castle", "장악 안 한 곳은 못 고름 → 성")


## C-085 안개: 한 번 드러난 자리는 1막 동안 (다음 밤에도) · C-112: 열리는 날 없음
func _test_fog_persists() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.recruit("blacksmith")
	run.recruit("cook")
	run.prologue = false
	var night: NightMapLogic = run.make_night_map()
	_check(night.day == 1 and not night.site_visible("herb_grove"), "1일 밤: 약초 숲은 아직 안 보임")
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("forest_path")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	night.go_home()
	run.end_night_map(night)
	run.finish_return()
	var next: NightMapLogic = run.make_night_map()
	_check(next.day == 2 and next.site_visible("herb_grove") and next.site_visible("bandit_camp"), "2일 밤: 어젯밤 드러난 약초 숲이 그대로 · 도적 야영지도 (성 옆)")
	_check(next.site_visible("wolf_den") and not next.site_visible("wild_edge"), "늑대 굴: 가 본 숲길 바로 옆이라 2일에도 보임 (C-112 열리는 날 없음) · 4고리는 안 보임")
	var shadow: NightMapLogic = _night(1)
	shadow.no_fog = true
	_check(shadow.site_visible("dwarf_depot") and shadow.site_visible("crypt") and shadow.site_visible("border_post"), "칙령 「그림자 군주」: 안개 없음 (1일에도 모든 자리가 보임)")


func _test_frontier_pins() -> void:
	var events: Array[NightEventData] = []
	var spring: NightMapLogic = _night(9, ["lord", "alchemist", "tax_officer"])
	spring.pins = {"forest_path": spring._make_pin("spring", "forest_path", events)}
	spring.move_to("forest_path")
	_check(spring.pin_options().map(func(o: Dictionary) -> String: return o.id) == ["spring", "leave"], "피의 샘: 도착하면 [마신다] / [떠나기] (값을 치르는 선택이라 버튼)")
	spring.act("spring")
	_check(spring.party_heal_pct == spring.rules.spring_heal_pct and spring.minutes == 30 + spring.rules.spring_minutes, "피의 샘: 파티 HP 40% · +1시간")
	_check(spring.can_camp() and spring.camp() != "" and not spring.can_camp() and spring.party_heal_pct == 40 + spring.rules.camp_heal_pct, "오스릭 야영: HP 25% · 밤에 1번")
	var convoy: NightMapLogic = _night(9, ["lord", "tax_officer"])
	convoy.pins = {"forest_path": convoy._make_pin("convoy", "forest_path", events)}
	convoy.loot["gold"] = 40
	convoy.move_to("forest_path", "bribe")
	_check(not convoy.is_waiting_battle() and convoy.pin_options().map(func(o: Dictionary) -> String: return o.id) == ["free", "drink"] and int(convoy.loot.gold) == 10, "핀치의 뇌물로 이동: 경비 통과 → 풀어 준다 / 피를 마신다")
	convoy.rules = convoy.rules.duplicate()
	convoy.rules.artisan_chance_high = 1.0
	convoy.act("free")
	_check(int(convoy.loot.get("residents", 0)) == convoy.rules.convoy_residents and convoy.pin_at("forest_path").is_empty(), "풀어 주면 내일 영지민 +2")
	_check(convoy.specials.any(func(sp: Dictionary) -> bool: return sp.type == "artisan" and sp.kind in ["builder", "nun"]), "호송대에서 장인 (건축가 · 수녀, C-054)")
	var poor: NightMapLogic = _night(9, ["lord", "tax_officer"])
	poor.pins = {"forest_path": poor._make_pin("convoy", "forest_path", events)}
	poor.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	poor.move_to("forest_path", "bribe")
	_check(poor.is_waiting_battle() and int(poor.loot.get("gold", 0)) == 0, "금화가 모자라면 뇌물 없이 바로 전투")
	var owned: NightMapLogic = _night(9)
	owned.rules = convoy.rules
	owned.artisans_owned = ["miller"]
	owned._maybe_artisan("miller", 1.0)
	_check(owned.specials.is_empty(), "이미 있는 종류의 장인은 안 나옴")
	# 현상수배 (C-085: 자리마다)
	var wanted: NightMapLogic = _night(9)
	_check(String(wanted._next_wanted().get("id", "")) == "bone_abbot" and wanted._pick_site("wanted", true) == "crypt_3", "현상수배: 9일엔 지하 묘소 3층의 뼈 수도원장 (C-097)")
	wanted.flags["wanted:bone_abbot"] = true
	wanted.day = 16
	_check(String(wanted._next_wanted().get("id", "")) == "black_powder" and wanted._pick_site("wanted", true) == "trade_road", "잡으면 다음: 상단 큰길의 검은 화약 (16일)")
	# 드워프 침투 (16일부터 북 3 · 4고리)
	var dw: NightMapLogic = _night(18, ["lord"])
	dw.dwarf_rage = 50
	for id in ["rock_pass", "mine_gate", "dwarf_barracks", "scout_ridge"]:
		dw.flags["seen:" + id] = true
	dw.place_pins()
	_check(dw.pins.has("scout_ridge") and dw.pins.scout_ridge.kind == "scout" and dw.pins.has("dwarf_depot") and dw.pins.dwarf_depot.kind == "depot", "북 3 · 4고리: 정찰 · 보급 창고 핀")
	_check(dw.rage_of(dw.pins.dwarf_depot) == 15 and dw.rage_of(dw.pins.border_post) == 30, "분노 미리 알림: 창고 +15 · 국경 초소 +30")
	dw.site = "dwarf_barracks"
	dw.night_length = 99999
	dw.rng.seed = 1
	_check(dw.pin_tooltip("dwarf_depot").contains("분노 50 → 65"), "살펴보기에 분노 50 → 65")
	dw.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	dw.move_to("dwarf_depot")
	_check(dw.is_waiting_battle() and dw.rage_gain == 15 and dw.flags.has("looted:dwarf_depot"), "도착하면 바로 전투 · 분노 +15 · 털린 날 기록")
	dw.resolve_battle(BattleLogic.Result.VICTORY)
	dw.act("fight")
	dw.resolve_battle(BattleLogic.Result.VICTORY)
	_check(int(dw.loot.get("plank", 0)) == dw.rules.depot_plank and dw.pin_at("dwarf_depot").is_empty(), "더 털기까지: 판자 · 철 · 고기")
	_check(not dw.dwarf_site_ready("dwarf_depot", "depot"), "보급 창고는 3일 뒤 다시")
	# 정찰: 가까운 안 보이는 자리 3곳
	var sc: NightMapLogic = _night(18, ["lord"])
	sc.rules = sc.rules.duplicate()
	sc.rules.scout_caught = 0.0
	sc.flags["seen:scout_ridge"] = true
	sc.site = "scout_ridge"
	sc.pins = {"scout_ridge": sc._make_pin("scout", "scout_ridge", events)}
	var hidden_before: int = sc.map.sites.filter(func(s: Dictionary) -> bool: return sc.site_open(String(s.id)) and not sc.site_visible(String(s.id))).size()
	sc.act("scout")
	var hidden_after: int = sc.map.sites.filter(func(s: Dictionary) -> bool: return sc.site_open(String(s.id)) and not sc.site_visible(String(s.id))).size()
	_check(hidden_before - hidden_after == 3, "드워프 국경 정찰: 안 보이는 자리 3곳 드러냄 (%d → %d)" % [hidden_before, hidden_after])
	# 런: 분노 60↑ → 장악한 드워프 초소 보복 예고
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.field_flags["outpost:dwarf_barracks"] = true
	run.dwarf_rage = 55
	var n: NightMapLogic = run.make_night_map()
	n.rage_gain = 20
	n.blood_spent = 5
	var blood_before: int = run.territory.blood
	run.end_night_map(n)
	_check(run.dwarf_rage == 70 and run.siege.get("site", "") == "dwarf_barracks" and int(run.siege.day) == n.day + 2, "분노 55 + 20 − 5 = 70 → 이틀 뒤 밤 드워프 초병 막사 포위 예고")
	_check(run.territory.blood == maxi(blood_before - 5, 0) and run.last_night.notes.any(func(l: String) -> bool: return l.contains("이틀 뒤")), "지도 능력에 쓴 영지 피를 뺌 · 새벽 보고 예고")


func _test_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.recruit("blacksmith")
	run.recruit("cook")
	run.prologue = false
	var night: NightMapLogic = run.make_night_map()
	_check(night.day == 1 and night.clock_text() == "18:00" and night.night_length == 720 and night.pins.forest_path.battles == ["wolf|wolf"] and night.pins.herb_grove.battles == ["wolf_alpha"], "1일 첫 밤: 18:00 (12시간), 고정 핀 2개 그대로 (C-064 · C-110)")
	_check(night.party_ids == ["lord"], "파티: 1일 밤은 영주 혼자 (C-099, 사냥 길드 없음)")
	_check(run.moon_phase(7) == "full" and run.moon_phase(6) == "" and run.moon_phase(14) == "full" and run.moon_phase(8) == "new" and run.moon_phase(28) == "full" and run.is_boss_night() == false, "달 7일 (C-058): 7 · 14 · 28일 보름 · 8일 그믐")
	var bn := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 14, "full")
	bn.boss_night = true
	bn.boss_override = run.plan.boss_groups[14]
	bn.place_pins()
	_check(bn.pins.has("bandit_fort") and String(bn.pins.bandit_fort.kind) == "boss" and bn.pins.bandit_fort.battles == ["powder_bandit|gold_tooth_varg|bandit_raider"] and run.plan.boss_nights == PackedInt32Array([7, 14, 21]) and run.plan.forced_hunter_days == PackedInt32Array([28]) and run.plan.night_count() == 28,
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
	_check(run.current_day() == 2, "2일 밤")
	var day2: NightMapLogic = run.make_night_map()
	_check(day2.recruit_points.is_empty() and day2.pins.has("bandit_camp"), "2일 밤 지도: 도적 야영지 (튜토리얼 밤 구출은 없음, C-099)")


func _test_suspend() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.place_pins()
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("forest_path")
	night.loot = {"blood": 7}
	night.suspicion = 2
	night.flags = {"outpost:bat_tower": true, "looted:dwarf_depot": 12}
	var text: String = JSON.stringify(night.to_dict())
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(text), load("res://data/field/rules.tres"))
	_check(back.site == "forest_path" and back.minutes == 30 and back.pins.size() == night.pins.size(), "자리 · 시계 · 핀 그대로")
	_check(back.loot.blood == 7 and back.suspicion == 2 and back.flags.has("outpost:bat_tower") and back.blood_pool == 100, "전리품 · 의심 · 초소 · 영지 피")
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
	_check(night.pins.has("forest_path") and night.pins.herb_grove.battles == ["wolf_alpha"], "2일 밤에 첫 밤 핀 (숲길 · 약초 숲 늑대)")
	run.night_index += 1
	_check(run.current_day() == 3 and run.tutorial_step() == 2 and run.recruit_points().is_empty(), "3일 밤 = 튜토리얼 밤 2 (구출 없음)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.rested_days == [1] and copy.tutorial_step() == 2, "저장: 쉰 밤")


## C-097: 서 미로 30분 · 짙은 숲 시야 1 · 늑대 무리가 다가옴 / 동 큰길 30분 · 의심 +1 · 금화 ×1.5 /
## 남 순례길 1시간 · 지하 1 → 2 → 3층 (적 +1 · 피 ×1.5) / 북 산길 1시간 30분 · 경보 3 → 남은 북쪽 +1 · 순찰대 · 갱도 철광석 ×2
func _test_faces() -> void:
	var map: NightMapData = load(MAP)
	var minutes_by: Dictionary = {}
	for road in map.roads:
		if bool(road.get("bat", false)) or bool(road.get("side", false)):
			continue
		var branch: String = String(map.site(road.b).branch) if String(road.a) == "castle" else String(map.site(road.a).branch)
		var both: bool = String(road.a) == "castle" or String(map.site(road.a).branch) == String(map.site(road.b).branch)
		if both:
			var list: Array = minutes_by.get(branch, [])
			list.append(int(road.minutes))
			minutes_by[branch] = list
	_check((minutes_by.west as Array).all(func(m: int) -> bool: return m == 30), "서: 길은 모두 30분 (미로)")
	_check(map.roads.filter(func(r: Dictionary) -> bool: return not bool(r.get("bat", false)) and (r.a in ["forest_path", "herb_grove", "wolf_den"] or r.b in ["forest_path", "herb_grove", "wolf_den"]) and String(map.site(r.a).branch) == "west" and String(map.site(r.b).branch) == "west").size() >= 8, "서: 갈림 · 되돌아오는 고리가 많음")
	_check(bool(map.site("signpost").get("road", false)) and bool(map.site("checkpoint").get("road", false)) and not map.site("bandit_camp").has("road") and int(map.site("crypt_3").depth) == 3 and bool(map.site("scout_ridge").get("dwarf", false)) and bool(map.site("deep_mine").get("ore", false)), "꼬리표: 큰길 · 지하 층 · 드워프 칸 · 갱도")
	var probe: NightMapLogic = _night(9)
	_check(probe.route("castle", "checkpoint").minutes == 90 and probe.route("castle", "bandit_camp").minutes == 90, "동: 큰길 30분씩 (성 → 검문소 1시간 30분) · 갈래 1시간")
	_check(probe.route("castle", "graveyard").minutes == 120 and probe.route("graveyard", "crypt_3").path == ["graveyard", "crypt", "crypt_2", "crypt_3"] and probe.route("graveyard", "crypt_3").minutes == 90, "남: 순례길 1시간 · 지하는 1 → 2 → 3층 차례로 30분씩")
	_check(probe.route("castle", "mine_gate").minutes == 180 and int(map.site("crypt").enemy_level) + 2 == int(map.site("crypt_3").enemy_level), "북: 산길 1시간 30분씩 · 지하 3층은 1층보다 적 +2레벨")
	# 짙은 숲 시야
	var fog: NightMapLogic = _night(9)
	_check(fog.site_visible("forest_path") and not fog.site_visible("herb_grove") and fog.site_visible("crossroads") and fog.site_visible("graveyard") and not fog.site_visible("checkpoint"), "안개: 서는 바로 옆 칸만, 다른 방향은 2칸 (갈림길 · 묘지 야영지 보임, 검문소는 3칸)")
	# 늑대 무리가 다가옴
	var wolves: NightMapLogic = _night(6)
	wolves.place_pins()
	var packs: Array = wolves.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "wolfpack" and bool(p.get("moving", false)))
	_check(packs.size() == 1 and wolves.site_branch(String(packs[0].site)) == "west", "4일부터 서쪽에 움직이는 늑대 무리 하나")
	var tut: NightMapLogic = _night(1, ["lord"], "", 22 * 60)
	tut.place_pins()
	_check(not tut.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "튜토리얼 밤 (1~3일)엔 늑대 무리 없음")
	var hunt: NightMapLogic = _night(9)
	var no_events: Array[NightEventData] = []
	var pack: Dictionary = hunt._make_pin("wolfpack", "bat_cave", no_events)
	pack.moving = true
	hunt.pins = {"bat_cave": pack}
	var requests: Array[Dictionary] = []
	hunt.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	hunt.move_to("forest_path")
	_check(hunt.pins.has("herb_grove") and hunt.pins.herb_grove.kind == "wolfpack" and requests.is_empty(), "영주가 서쪽에서 움직이면 늑대 무리가 한 칸 다가옴 (박쥐 동굴 → 약초 숲)")
	hunt.move_to("thicket")
	_check(requests.size() == 1 and requests[0].initiative == FieldLogic.Initiative.ENEMY_FIRST and hunt.pins.has("thicket") and hunt.pins.thicket.kind == "wolfpack", "영주 자리로 들어오면 덮침 (적 선제)")
	hunt.resolve_battle(BattleLogic.Result.VICTORY)
	var calm: NightMapLogic = _night(6)
	var pack2: Dictionary = calm._make_pin("wolfpack", "herb_grove", no_events)
	pack2.moving = true
	calm.pins = {"herb_grove": pack2}
	calm.move_to("signpost")
	_check(calm.pins.has("herb_grove"), "영주가 서쪽이 아니면 늑대 무리는 그 자리")
	# 동 · 눈에 띔
	var road: NightMapLogic = _night(6)
	road.pins = {"signpost": {"kind": "patrol", "site": "signpost", "battles": ["road_patrol|road_patrol"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false},
		"bandit_camp": {"kind": "beast", "site": "bandit_camp", "battles": ["bandit"], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}}
	var asks: Array[Dictionary] = []
	road.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	road.move_to("signpost")
	_check(asks.size() == 1 and is_equal_approx(float(asks[0].gold_mult), 1.5) and is_equal_approx(float(asks[0].blood_mult), 1.0), "큰길 전투: 금화 ×1.5")
	road.resolve_battle(BattleLogic.Result.VICTORY)
	_check(road.suspicion == 1, "큰길에서 싸우면 내일 의심 +1")
	road.move_to("bandit_camp")
	road.resolve_battle(BattleLogic.Result.VICTORY)
	_check(is_equal_approx(float(asks[1].gold_mult), 1.0) and road.suspicion == 1, "갈래 칸 (도적 야영지)은 의심 없음 · 금화 그대로")
	# 남 · 아래로
	var deep: NightMapLogic = _night(9)
	deep.site = "crypt_2"
	deep.flags["seen:crypt_2"] = true
	deep.pins = {"crypt_3": {"kind": "ruin", "site": "crypt_3", "battles": ["ghoul"], "level": 9, "enemy_first": [], "index": 0, "event": "", "done": false}}
	var down: Array[Dictionary] = []
	deep.battle_requested.connect(func(r: Dictionary) -> void: down.append(r))
	_check(not deep.can_move("graveyard") and deep.can_move("crypt_3") and deep.step_minutes("crypt_3") == 30, "지하는 한 층씩 (2층에서 묘지로 바로 못 감)")
	deep.move_to("crypt_3")
	_check(down.size() == 1 and is_equal_approx(float(down[0].blood_mult), 2.25) and int(down[0].enemy_level) == 9, "지하 3층: 피 ×2.25 · 적 Lv9")
	# 전투 보상 배율 (EncounterData → BattleLogic)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var enc: EncounterData = run.make_field_encounter(["bandit", "bandit"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var plain: BattleLogic = BattleLogic.from_encounter(enc, run)
	enc.gold_mult = 1.5
	enc.blood_mult = 2.25
	var rich: BattleLogic = BattleLogic.from_encounter(enc, run)
	for logic: BattleLogic in [plain, rich]:
		for unit in logic.units:
			if unit.team == BattleUnit.Team.ENEMY:
				unit.hp = 0
	_check(rich.get_reward_gold() == roundi(plain.get_reward_gold() * 1.5) and rich.get_reward_blood() == roundi(plain.get_reward_blood() * 2.25) and plain.get_reward_gold() > 0, "보상 배율: 금화 %d → %d · 피 %d → %d" % [plain.get_reward_gold(), rich.get_reward_gold(), plain.get_reward_blood(), rich.get_reward_blood()])
	# 북 · 경보
	var bell: NightMapLogic = _night(18)
	bell.night_length = 99999
	bell.site = "dwarf_barracks"
	bell.flags["seen:dwarf_barracks"] = true
	bell.pins = {"dwarf_depot": bell._make_pin("depot", "dwarf_depot", no_events), "dwarf_workshop": bell._make_pin("workshop", "dwarf_workshop", no_events),
		"quarry_cliff": bell._make_pin("beast", "quarry_cliff", no_events), "dwarf_barracks": bell._make_pin("outpost", "dwarf_barracks", no_events)}
	var workshop_level: int = int(bell.pins.dwarf_workshop.level)
	bell.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	bell.move_to("dwarf_depot")
	_check(bell.alarm == 1, "드워프 칸에서 싸우면 경보 +1")
	bell.resolve_battle(BattleLogic.Result.VICTORY)
	bell.act("fight")
	bell.resolve_battle(BattleLogic.Result.VICTORY)
	_check(bell.alarm == 2 and int(bell.pins.dwarf_workshop.level) == workshop_level, "더 털기도 한 번 (경보 2) · 아직 레벨 그대로")
	bell.move_to("dwarf_barracks")
	bell.resolve_battle(BattleLogic.Result.VICTORY)
	var patrols: Array = bell.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "patrol" and p.has("title"))
	_check(bell.alarm == 3 and int(bell.pins.dwarf_workshop.level) == workshop_level + 1 and patrols.size() == 1 and int(patrols[0].level) == bell.site_level(String(patrols[0].site)) + 1, "경보 3: 남은 북쪽 핀 적 +1레벨 · 드워프 순찰대 핀 (%s)" % (patrols[0].site if not patrols.is_empty() else "없음"))
	_check(bell.pin_tooltip("dwarf_workshop").contains("경보") and NightMapLogic.from_dict(bell.to_dict(), bell.rules).alarm == 3, "살펴보기에 경보 · 중단 저장에도")
	var ore: NightMapLogic = _night(6)
	ore.site = "quarry_cliff"
	ore.flags["seen:quarry_cliff"] = true
	ore.pins = {"quarry_cliff": ore._make_pin("gather", "quarry_cliff", no_events)}
	ore.act("gather:steel")
	_check(int(ore.loot.get("steel", 0)) == 8 and ore.alarm == 0, "갱도 채집: 철광석 4 × 2 · 경보 없음")
	for b: String in ["west", "east", "south", "north"]:
		_check(String(NightMapData.BRANCH_RULES.get(b, "")) != "", "%s 규칙 한 줄: %s" % [NightMapData.BRANCHES[b], NightMapData.BRANCH_RULES.get(b, "")])


## C-098: 1~3일 늑대는 대상을 고를 때 30% 확률로 앞줄을 뛰어넘어 뒷줄을 문다. 4일부터는 안 함
func _test_back_bite() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.night_index = 2
	_give_hunters(run, ["warrior", "assassin", "archer"])  # C-099: 뒷줄 궁수가 있는 파티
	var counts: Array[int] = []
	for chance: float in [0.0, 0.3]:
		var back: int = 0
		var all: int = 0
		for seed_value in 30:
			var enc: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
			enc.back_bite_chance = chance
			enc.back_bite_enemies = PackedStringArray(["wolf", "wolf_alpha"])
			var logic := BattleLogic.from_encounter(enc)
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
	var day3: NightMapLogic = _night(3, ["lord"], "", 22 * 60)
	var day4: NightMapLogic = _night(4)
	var asks: Array[Dictionary] = []
	for n: NightMapLogic in [day3, day4]:
		n.pins = {"forest_path": {"kind": "beast", "site": "forest_path", "battles": ["wolf|wolf"], "level": 2, "enemy_first": [], "index": 0, "event": "", "done": false}}
		n.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
		n.move_to("forest_path")
	_check(asks.size() == 2 and is_equal_approx(float(asks[0].back_bite), rules.back_bite_chance) and float(asks[1].back_bite) == 0.0, "3일까지만 (4일부터는 0)")
	var alpha: UnitData = load("res://data/enemies/wolf_alpha.tres")
	var wolf_data: UnitData = load("res://data/enemies/wolf.tres")
	_check(alpha.tier == BattleTypes.Tier.ELITE and alpha.skills.any(func(s: SkillData) -> bool: return s.id == "alpha_bite" and s.weight >= 2 and s.has_effect(BattleTypes.Effect.BLEED)) and alpha.max_hp > wolf_data.max_hp * 1.5, "늑대 우두머리: 정예 · 「물어뜯기」 무게 2 (예고 바) · 출혈 · HP 늑대 ×1.75")


## 사냥 길드 + 사냥꾼 (C-099): 밤 파티 = 영주 + 사냥꾼 (칸 = 길드 레벨). 새 사냥꾼 id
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
	night.pins["dwarf_village"] = night._make_pin("abduct", "dwarf_village", [])
	night.site = "dwarf_village"
	night.loot = {"gold": 60}
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	var v := VillageLogic.new(night, night.village_data("dwarf_village"))
	var elder: Array[Dictionary] = v.options("elder_hall")
	var steel_gift: Dictionary = elder.filter(func(o: Dictionary) -> bool: return o.id == "gift:steel")[0]
	_check(ids.has("enter_village") and ids.has("charm") and not ids.has("gift:gold") and not steel_gift.enabled and not v.is_open(v.data.building("market")), "드워프 마을 (C-112): 핀은 들어가기 · 빼 오기, 선물은 장로 회관 (강철이 없으면 잠김) · 호감 30 전엔 시장 닫힘")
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
	_check(not quest.pins.has("deep_mine") or quest.pins.deep_mine.kind != "dwarf_quest", "의뢰 핀은 저절로 안 생김 (C-112: 장로 회관에서 받음)")
	var qv := VillageLogic.new(quest, quest.village_data("dwarf_village"))
	qv.act("elder_hall", "quest")
	_check(quest.pins.has("deep_mine") and quest.pins.deep_mine.kind == "dwarf_quest" and quest.is_battle_pin(quest.pins.deep_mine) and quest.minutes == quest.rules.village_quest_minutes, "장로 회관 [의뢰를 받는다] (+10분) → 깊은 갱도에 드워프 의뢰 핀 (정예 광물 짐승)")
	# 런: 호감 60 → ★5 드워프 갱도장 (광산만)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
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


## C-112 ④: 포탈 건물 → 출전 위치 고르기 (표석 · 가 본 자리) · 표석 [표시] 3개까지 · 2단계 승급에 설계도
func _test_portal() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 3
	run.start()
	run.prologue = false
	_check(run.portal_level() == 0 and run.portal_options().size() == run.deploy_options().size(), "포탈이 없으면 성문 출전 위치 그대로")
	run.territory.buildings.append({"id": "portal", "uid": 99001, "days_left": 0, "level": 1, "pos": Vector2i(-50, -50)})
	run.territory.logistics.set_total("mana_stone", 5)
	var night: NightMapLogic = run.make_night_map()
	_check(night.portal_level == 1 and night.waystone_block() != "", "포탈 1레벨: 밤 지도 [표시] · 성에서는 못 세움")
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.pins.erase("forest_path")
	night.move_to("forest_path")
	var before: int = night.minutes
	night.mark_waystone()
	_check(night.waystones == ["forest_path"] and night.minutes == before + night.rules.waystone_minutes and night.mana_used == 1, "숲길에 표석: 마석 1 · 10분")
	_check(night.waystone_block() == "이미 표석이 있다", "같은 자리엔 한 번")
	night.waystones.assign(["thicket", "bandit_camp", "forest_path"])
	night.pins.erase("herb_grove")
	night.move_to("herb_grove")
	night.mark_waystone()
	_check(night.waystones == ["bandit_camp", "forest_path", "herb_grove"], "넷째 표석: 가장 오래된 것이 사라짐 (3개까지)")
	night.waystones.assign(["forest_path"])
	night.go_home()
	run.end_night_map(night)
	_check(run.waystones == ["forest_path"] and run.territory.logistics.stock("mana_stone") == 3, "귀환하면 표석이 남고 쓴 마석이 영지에서 빠짐")
	run.finish_return()
	var ids: Array = run.portal_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids.has("forest_path") and not ids.has("herb_grove"), "포탈 1레벨: 표석 자리만 (가 본 자리 전체는 아님)")
	run.set_portal_pick("herb_grove")
	_check(run.portal_pick == "", "후보가 아닌 자리는 못 고름")
	run.set_portal_pick("forest_path")
	var from: NightMapLogic = run.make_night_map()
	_check(from.home_site == "forest_path" and from.pin_at("forest_path").is_empty() and run.portal_pick == "", "포탈 출전: 숲길에서 시작 · 그 자리 핀은 비움 · 고른 자리는 그 밤만")
	_check(from.home_minutes() == from.rules.outpost_home_minutes and from.site in ["forest_path", "castle", "herb_grove", "thicket", "bandit_camp"] , "귀환은 출전 위치 + 30분 (빗나가면 옆 자리)")
	for b in run.territory.buildings:
		if b.id == "portal":
			b.level = 2
	ids = run.portal_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids.has("herb_grove"), "포탈 2레벨: 가 본 자리 어디든")
	var t: TerritoryLogic = run.territory
	t.stage = 1
	t.blueprints.clear()
	var got: String = t.grant_blueprint(t.rng)
	_check(got != "portal", "무작위 설계도에 포탈은 안 나옴")
	t.stage = 2
	_check(t.building_data("portal").blueprint and t.upgrade_cost({"id": "portal", "level": 1}).get("mana_stone", 0) == 10, "포탈: 설계도 건물 · 2레벨 업그레이드 마석 10")


## C-112 ⑤: 마을 빼 오기 → 적대 (가게 닫힘 · 습격 · 점령) → 점령 3전 → 내 마을 (값 ×1.5 · 다 열림 · 공물 · 포탈 출전)
func _test_village() -> void:
	var night: NightMapLogic = _night(16)
	night.dwarf_favor = 40
	night.pins["dwarf_village"] = night._make_pin("abduct", "dwarf_village", [])
	night.site = "dwarf_village"
	night.loot = {"gold": 100}
	var v := VillageLogic.new(night, night.village_data("dwarf_village"))
	_check(v.is_open(v.data.building("market")) and not v.is_open(v.data.building("smith")), "호감 40: 시장 열림 · 대장장이 (50) 닫힘")
	var opened: Array[String] = []
	night.village_opened.connect(func(at: String) -> void: opened.append(at))
	night.act("enter_village")
	_check(opened == ["dwarf_village"], "[마을로 들어간다] → 마을 화면")
	v.act("tavern", "rumor")
	_check(night.minutes == night.rules.village_rumor_minutes and not v.options("tavern")[0].enabled, "주점 소문 +10분 · 밤마다 하나")
	night.act("charm")
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(v.hostile() and ids.has("occupy") and ids.has("raid") and not ids.has("enter_village"), "빼 오기 → 적대: 핀은 습격 · 점령 · 지나간다")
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
		night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(asked.size() == 3 and v.occupied() and not v.hostile() and night.rage_gain - rage_before == night.rules.rage_occupy, "점령 전투 3번 이기면 내 마을 · 분노 +40 (전투 %d번)" % asked.size())
	_check(v.is_open(v.data.building("rune_room")) and night.pin_options().any(func(o: Dictionary) -> bool: return o.id == "enter_village"), "내 마을: 건물이 다 열림 · 다시 들어갈 수 있음")
	var steel: Array = v.options("market").filter(func(o: Dictionary) -> bool: return o.id == "buy:steel")
	_check(not steel.is_empty() and String(steel[0].label).contains("금화 12"), "내 마을 값 ×1.5 (강철 8 → 12)")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.field_flags["occupied:dwarf_village"] = true
	run.field_flags["seen:dwarf_village"] = true
	var steel_before: int = run.territory.available("steel")
	var notes: Array[String] = []
	run._village_tribute(notes)
	_check(run.territory.available("steel") == steel_before + 5 and notes.size() == 1, "새벽 공물: 강철 5 · 마석 원석 2 (%s)" % [notes])
	run.territory.buildings.append({"id": "portal", "uid": 99002, "days_left": 0, "level": 1, "pos": Vector2i(-50, -50)})
	_check(run.portal_options().any(func(o: Dictionary) -> bool: return o.id == "dwarf_village"), "점령한 마을 = 불안정한 포탈 출전 위치")


## C-112 ⑥: 늑대인간 부락 · 고블린 땅굴 시장 · 망령 수도원 — 지도 자리 · 호감 · 가게 · 의뢰 · 의식 · 도박 · 종 · 습격
func _test_villages_more() -> void:
	var night: NightMapLogic = _night(16)
	for id: String in ["wolf_village", "goblin_market", "wraith_abbey"]:
		var data: VillageData = night.village_data(id)
		_check(not night.map.site(id).is_empty() and data != null and data.buildings.size() >= 4 and data.occupy_battles.size() == 3, "%s: 자리 · 데이터 · 건물 · 점령 전투 3" % id)
		var ok_enemies: bool = true
		for group: String in data.occupy_battles + [data.raid_battle]:
			for e: String in group.split("|"):
				if not ResourceLoader.exists("res://data/enemies/%s.tres" % e):
					ok_enemies = false
		_check(ok_enemies, "%s: 전투 적이 다 있음" % id)
	night.site = "wolf_village"
	night.loot = {"meat": 3, "gold": 100}
	night.pins["wolf_village"] = night._make_pin("abduct", "wolf_village", [])
	var ids: Array = night.pin_options().map(func(o: Dictionary) -> String: return String(o.id))
	_check(ids.has("enter_village") and ids.has("force") and not ids.has("charm") and night.rage_of(night.pins.wolf_village) == 0, "늑대인간 부락 핀: 들어가기 · 습격 (매혹 없음 · 드워프 분노 없음)")
	var wolf := VillageLogic.new(night, night.village_data("wolf_village"))
	_check(wolf.favor() == 20 and not wolf.is_open(wolf.data.building("trade_fire")), "호감 20에서 시작 · 교역 모닥불 (30) 닫힘")
	wolf.act("chief_tent", "gift:meat")
	_check(wolf.favor() == 30 and wolf.is_open(wolf.data.building("trade_fire")) and int(night.loot.get("meat", 0)) == 0, "고기 3 선물 → 호감 30 · 모닥불 열림")
	wolf.act("shaman_hut", "rumor")
	_check(night.flags.has("heard:moon_gate"), "주술사 소문 → 달의 문 단서")
	var quest: Array = wolf.options("chief_tent").filter(func(o: Dictionary) -> bool: return o.id == "quest")
	_check(not quest.is_empty() and quest[0].enabled, "호감 30: 사냥 의뢰")
	wolf.act("chief_tent", "quest")
	_check(night.pins.has("wild_edge") and night.pins.wild_edge.has("village_quest") and night.is_battle_pin(night.pins.wild_edge), "의뢰 → 늑대인간 숲에 의뢰 핀")
	night.flags["favor:wolf_village"] = 70
	night.moon = "full"
	night.blood_pool = 50
	wolf.act("moon_rite", "moon_rite")
	_check(int(night.flags.get("wolf_peace_until", -1)) == 16 + night.rules.moon_rite_days, "보름 의식: 피 20 → 7일 동안 늑대 무리 없음")
	night.pins.erase("wolf_village")
	night._place_wolfpack([])
	_check(not night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "wolfpack"), "의식 뒤엔 늑대 무리가 안 나옴")

	var gob: NightMapLogic = _night(16)
	gob.site = "goblin_market"
	gob.loot = {"gold": 200, "moon_fang": 1}
	gob.flags["favor:goblin_market"] = 50
	var g := VillageLogic.new(gob, gob.village_data("goblin_market"))
	_check(g.junk.size() == 3 and g.options("junk_stall").size() == 3, "잡동사니 노점: 들어올 때마다 물건 3개")
	g.act("junk_stall", "junk:0")
	_check(not g.options("junk_stall")[0].enabled, "산 물건은 「팔렸다」")
	var fang: Array = g.options("fence").filter(func(o: Dictionary) -> bool: return o.id == "fence:moon_fang")
	_check(not fang.is_empty() and g.fence_price("moon_fang") > 0, "장물아비: 달의 송곳니를 상점보다 비싸게 (%d)" % g.fence_price("moon_fang"))
	var before: int = int(gob.loot.gold)
	g.act("gamble_den", "gamble")
	_check(absi(int(gob.loot.gold) - before) == gob.rules.gamble_bet, "도박: 금화 20을 따거나 잃음")
	g.act("map_seller", "buy_map")
	_check(gob.flags.has("map:goblin_den"), "지도 장수: 금화 100 → 고블린 비밀 굴 지도")

	var ab: NightMapLogic = _night(16)
	ab.site = "wraith_abbey"
	ab.flags["favor:wraith_abbey"] = 70
	var w := VillageLogic.new(ab, ab.village_data("wraith_abbey"))
	w.act("bell_tower", "bell")
	_check(ab.suspicion_cut == ab.rules.bell_suspicion and not w.options("bell_tower")[0].enabled, "망령의 종: 내일 의심 −3 · 하룻밤 1번")
	w.act("abbot_room", "abbot")
	_check(ab.specials.any(func(s: Dictionary) -> bool: return s.get("id", "") == "portal"), "수도원장실: 불안정한 포탈 설계도")
	ab._village_quest_done("wraith_abbey")
	_check(ab.flags.has("heard:saint_tomb") and ab.village_favor("wraith_abbey") == 90, "죽은 자의 소원을 마침 → 호감 +20 · 성자의 묘 단서")
	ab.site = "graveyard"
	ab._village_fight_favor({"kind": "church"})
	_check(ab.village_favor("wraith_abbey") == 92, "교회와 싸우면 망령 호감 +2")

	var raid: NightMapLogic = _night(16)
	raid.site = "goblin_market"
	raid.pins["goblin_market"] = raid._make_pin("abduct", "goblin_market", [])
	raid.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	raid.act("force")
	raid.resolve_battle(BattleLogic.Result.VICTORY)
	_check(raid.village_hostile("goblin_market") and int(raid.loot.get("gold", 0)) >= 60 and raid.specials.all(func(s: Dictionary) -> bool: return s.type != "dwarf_residents"), "고블린 시장 습격: 적대 · 금화 · 연금 기름 (드워프 영지민 아님)")


## C-112 ⑦: 숨은 자리 — 찾기 전엔 어떤 방법으로도 안 보임 · 찾는 법 6가지 · 지키는 무리를 이기면 보상 (한 번)
func _test_hidden() -> void:
	var night: NightMapLogic = _night(16)
	night.no_fog = true
	night.place_pins()
	var none: bool = true
	for id: String in NightMapLogic.HIDDEN:
		if night.site_visible(id) or night.pins.has(id) or night.can_move(id):
			none = false
	_check(none, "찾기 전: 그림자 군주 (안개 없음)로도 안 보이고 핀도 없음")
	night.flags["seen:heart_tree"] = true
	night.site = "heart_tree"
	night.check_hidden()
	_check(not night.hidden_open("fairy_ring"), "요정의 말이 없으면 늙은 나무의 심장에서도 못 찾음")
	night.flags["fairy_words"] = 2
	night.pins["mushroom_marsh"] = {"kind": "event", "site": "mushroom_marsh", "event": "", "done": false, "index": 0, "battles": []}
	night._fairy_word(night.pins.mushroom_marsh)
	night.check_hidden()
	_check(int(night.flags.fairy_words) == 3 and night.hidden_open("fairy_ring") and night.site_visible("fairy_ring") and night.can_move("fairy_ring"), "서쪽 글 이벤트로 요정의 말 3조각 → 늙은 나무의 심장에 새 길")
	_check(night.pins.has("fairy_ring") and night.pins.fairy_ring.has("hidden_reward") and night.is_battle_pin(night.pins.fairy_ring), "숨은 자리 안: 지키는 무리")
	night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	night.move_to("fairy_ring")
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(night.flags.has("cleared:fairy_ring") and int(night.loot.get("moon_herb", 0)) >= 8 and night.specials.any(func(s: Dictionary) -> bool: return s.type == "blueprint"), "이기면 월광초 · 그림자 비단 다량 + 설계도 (한 번)")
	night.place_pins()
	_check(not night.pins.has("fairy_ring") and night.site_visible("fairy_ring"), "다음 밤: 길은 남고 무리는 없음")

	var moon: NightMapLogic = _night(14)
	moon.flags["heard:moon_gate"] = true
	_check(not moon.hidden_open("moon_gate"), "달의 문: 보름이 아니면 닫힘")
	moon.moon = "full"
	_check(moon.hidden_open("moon_gate"), "주술사 소문 + 보름 밤 → 달의 문")

	var tomb: NightMapLogic = _night(16)
	tomb.site = "crypt_3"
	tomb.check_hidden()
	_check(not tomb.hidden_open("saint_tomb"), "등불 없이 3층: 못 찾음")
	tomb.has_lantern = true
	tomb.check_hidden()
	_check(tomb.hidden_open("saint_tomb"), "마석 등불 → 잠든 성자의 묘 (지하 4층)")

	var forge: NightMapLogic = _night(16)
	forge.site = "collapsed_mine"
	forge.flags["heard:forgotten_forge"] = true
	forge.check_hidden()
	_check(forge.hidden_open("forgotten_forge") and forge.minutes == forge.rules.forge_search_minutes, "드워프 주점 소문 → 무너진 갱도 살펴보기 (+30분) → 잊힌 대장간")

	var gob: NightMapLogic = _night(16)
	gob.flags["map:goblin_den"] = true
	gob.check_hidden()
	_check(gob.hidden_open("goblin_den"), "고블린 지도 → 고블린 비밀 굴")

	var keep: NightMapLogic = _night(16)
	keep.site = "beast_grave"
	keep.check_hidden()
	_check(not keep.hidden_open("vampire_keep"), "길잡이 없이: 옛 성터 못 찾음")
	keep.keep_guide = true
	keep.check_hidden()
	_check(keep.hidden_open("vampire_keep"), "그레이 (★4)가 파티에 있으면 → 옛 뱀파이어 성터")

	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.territory.buildings.append({"id": "alchemy_lab", "uid": 99003, "days_left": 0, "level": 1, "pos": Vector2i(-60, -60)})
	_check(run.territory.lantern_block() != "", "재료가 없으면 등불 못 만듦")
	run.territory.logistics.set_total("mana_stone", 1)
	run.territory.logistics.set_total("alch_oil", 1)
	_check(run.territory.craft_lantern() and int(run.territory.items.get("mana_lantern", 0)) == 1 and run.territory.available("mana_stone") == 0, "연금 공방: 마석 1 + 연금 기름 1 → 마석 등불")
	run.prologue = false
	_check(run.make_night_map().has_lantern, "등불이 있으면 밤에 가져감")
