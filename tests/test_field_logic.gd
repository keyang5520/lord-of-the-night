extends SceneTree
## 화면 없이 필드 로직만 확인하는 테스트 (field.md, field-play.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_field_logic.gd

var _failures: int = 0


func _init() -> void:
	_run("검은 숲 지도", _test_map)
	_run("이동·시간", _test_move_and_time)
	_run("길 찾기", _test_path)
	_run("튜토리얼 밤: 쉬운 적·풀숲 안내", _test_tutorial_night)
	_run("조사: 채집·줍기·길 잃은 사람·귀환", _test_interact)
	_run("열리지 않은 구역", _test_locked_zone)
	_run("검은 숲 수풀 조우 구역", _test_forest_brush)
	_run("보스: 한 자리에 서 있음", _test_boss)
	_run("약한 적 즉시 처치", _test_instant_kill)
	_run("수풀 조우", _test_brush)
	_run("새벽·햇빛", _test_dawn)
	_run("필드 런: 전투 구성·기습·정산", _test_field_run)
	_run("영주 능력", _test_lord_abilities)
	_run("동료 능력·숨은 물건·박쥐 탑", _test_points)
	_run("C-013: 시체·흡혈·끌고 가기", _test_corpses)
	_run("C-016: 마녀의 집 · 상점 · 의뢰 · 친분", _test_witch)
	_run("C-016: 마녀의 부탁 · 연막탄 · 은 해독약", _test_witch_chain)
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


func _forest() -> FieldMapData:
	return load("res://data/field/black_forest.tres")


## 적 없는 빈 지도: 너비 w, 높이 h, 전부 길
func _empty_map(w: int, h: int) -> FieldMapData:
	var m := FieldMapData.new()
	var rows: PackedStringArray = []
	for y in h:
		rows.append(".".repeat(w))
	m.rows = rows
	m.start = Vector2i(w / 2, h - 1)
	return m


func _logic(m: FieldMapData, day: int = 1) -> FieldLogic:
	var rules: FieldRules = (load("res://data/field/rules.tres") as FieldRules).duplicate()
	rules.tutorial_night = 0  # 튜토리얼 밤 규칙은 _test_tutorial_night에서만
	var logic := FieldLogic.new(m, rules, day)
	logic.rng.seed = 1
	return logic


# ── 테스트 ────────────────────────────────────────────

func _test_map() -> void:
	var m := _forest()
	_check(m != null and m.size() == Vector2i(60, 60), "60 × 60칸")
	_check(m.tile(m.start) == ".", "시작 칸은 길")
	_check(m.zone_at(Vector2i(30, 40)).get("id") == "forest_road", "성 앞은 숲길 구역")
	var day3 := _logic(m, 3)
	_check(day3.find_path(Vector2i(11, 18)).is_empty(), "3일 밤: 묘지(4일)가 닫혀 있어 걸어서는 예배당에 못 감 → 박쥐 변신")
	var logic := _logic(m, 8)
	var walk: Array[Vector2i] = logic.find_path(Vector2i(11, 18))
	_check(not walk.is_empty(), "4일 밤부터: 묘지를 지나 옛 다리로 걸어서도 감 (%d분)" % (walk.size() * 3))
	var to_bat: Array[Vector2i] = logic.find_path(Vector2i(18, 23))
	logic.player = Vector2i(18, 23)
	logic.use_ability(2)
	_check(not to_bat.is_empty() and logic.player == Vector2i(18, 20), "박쥐 변신으로 개울을 건넘")
	var chapel: Array[Vector2i] = logic.find_path(Vector2i(11, 18))
	var den: Array[Vector2i] = logic.find_path(Vector2i(31, 6))
	var to_chapel: int = (to_bat.size() + chapel.size()) * 3 + 10
	_check(to_chapel >= 100 and to_chapel <= 180, "예배당까지 약 2시간 안팎 (%d분)" % to_chapel)
	_check(walk.size() * 3 > to_chapel, "박쥐 변신이 걸어가는 것보다 빠름 (%d분 < %d분)" % [to_chapel, walk.size() * 3])
	var to_den: int = (to_bat.size() + den.size()) * 3 + 10
	_check(not den.is_empty() and to_den >= 150, "늑대 굴: 예배당·박쥐 탑을 돌아서 2시간 30분 이상 (%d분)" % to_den)


func _test_move_and_time() -> void:
	var logic := _logic(_empty_map(5, 5))
	_check(logic.clock_text() == "18:00", "밤 시작 18:00")
	_check(logic.try_move(Vector2i(0, -1)) and logic.player == Vector2i(2, 3), "위로 한 칸")
	_check(logic.minutes == 0, "걷기만으로는 시간이 안 감 (걸음 수 시계 없앰, R-09)")
	logic.tick(2.5)
	_check(logic.minutes == 2 and logic.clock_text() == "18:02", "실시간: 2.5초 → 2분 (남은 0.5초는 다음에)")
	logic.tick(0.5)
	_check(logic.minutes == 3, "서 있어도 흐름: 0.5초 더 → 3분")
	_check(logic.try_move(Vector2i(1, -1)) and logic.player == Vector2i(3, 2), "대각선 이동")
	logic.player = Vector2i(4, 0)
	_check(not logic.try_move(Vector2i(1, 0)), "지도 밖으로는 못 감")
	_check(logic.facing == Vector2i(1, 0), "못 가도 그쪽을 바라봄")
	var m := _empty_map(3, 3)
	m.rows[1] = "T.T"
	m.rows[0] = ".T."
	var corner := _logic(m)
	corner.player = Vector2i(1, 1)
	_check(not corner.try_move(Vector2i(1, -1)), "양옆이 나무면 대각선으로 못 빠져나감")


func _test_path() -> void:
	var m := _empty_map(7, 5)
	m.rows[2] = "TTTTTT."
	var logic := _logic(m)
	logic.player = Vector2i(0, 4)
	var path: Array[Vector2i] = logic.find_path(Vector2i(0, 0))
	_check(not path.is_empty() and path[-1] == Vector2i(0, 0), "벽을 돌아가는 길")
	_check(path.has(Vector2i(6, 2)), "오른쪽 끝 틈으로 지나감")
	_check(logic.find_path(Vector2i(3, 2)).size() > 0, "막힌 칸을 고르면 그 옆까지")


func _test_interact() -> void:
	var m := _empty_map(5, 5)
	var points: Array[Dictionary] = [
		{"id": "wood", "kind": "gather", "pos": Vector2i(2, 3), "item": "wood", "amount": 4, "minutes": 10, "once": false},
		{"id": "drop", "kind": "drop", "pos": Vector2i(1, 4), "item": "potion_small", "amount": 1, "minutes": 0, "once": true},
		{"id": "lost", "kind": "lost", "pos": Vector2i(3, 4), "item": "residents", "amount": 2, "minutes": 10, "once": false},
		{"id": "exit", "kind": "exit", "pos": Vector2i(2, 4), "item": "", "amount": 0, "minutes": 0, "once": false},
	]
	m.points = points
	var logic := _logic(m)
	logic.player = Vector2i(2, 4)
	logic.facing = Vector2i(0, -1)
	_check(logic.interact().begins_with("채집") and logic.loot.wood == 4 and logic.minutes == 10, "앞 칸 채집: 나무 +4, 10분")
	_check(logic.interact() == "성으로 돌아왔다." or logic.loot.wood == 4, "같은 채집 지점은 이 밤에 다시 못 씀")
	logic.returned = false
	logic.facing = Vector2i(-1, 0)
	logic.interact()
	_check(logic.loot.get("potion_small") == 1 and logic.collected_once.has("drop"), "떨어진 물건 줍기 (1막에 한 번)")
	logic.facing = Vector2i(1, 0)
	logic.interact()
	_check(logic.loot.get("residents") == 2, "길 잃은 사람 → 내일 주민 +2")
	logic.facing = Vector2i(0, 1)
	logic.interact()
	_check(logic.returned, "성 입구에 서서 조사하면 귀환")
	var next_night := _logic(m)
	next_night.collected_once = {"drop": true}
	_check(next_night.point_at(Vector2i(1, 4)).is_empty() and not next_night.point_at(Vector2i(2, 3)).is_empty(),
		"다음 밤: 채집은 다시 생기고 주운 물건은 없음")


func _test_locked_zone() -> void:
	var day1 := _logic(_forest(), 1)
	_check(not day1.can_walk(Vector2i(44, 32)), "1일 밤: 도적 야영지는 아직 막힘")
	_check(day1.find_path(Vector2i(44, 32)).is_empty() or not day1.can_walk(Vector2i(44, 32)), "야영지로 가는 길 없음")
	_check(day1.enemies.is_empty(), "1일 밤: 보이는 적 없음 (순찰 없앰, 수풀 조우로만)")
	var day4 := _logic(_forest(), 4)
	_check(day4.can_walk(Vector2i(44, 32)) and day4.can_walk(Vector2i(10, 33)), "4일 밤: 야영지·묘지 열림")
	_check(not day4.can_walk(Vector2i(55, 31)), "들판 가는 길은 9일부터")


## 수풀만 있는 세로 지도 (구역 하나, 조우 목록 encounters)
func _brush_map(encounters: String, level: int = 6, height: int = 40) -> FieldMapData:
	var m := _empty_map(3, height)
	for y in height:
		m.rows[y] = "\"\"\""
	var zones: Array[Dictionary] = [{"id": "den", "name": "굴", "rect": Rect2i(0, 0, 3, height), "enemy_level": level, "unlock_day": 1,
		"encounters": encounters}]
	m.zones = zones
	return m


## 위로 걸으면서 첫 조우까지 (최대 n칸). 걸은 칸 수
func _walk_until_battle(logic: FieldLogic, requests: Array, n: int) -> int:
	var steps: int = 0
	while requests.is_empty() and steps < n and logic.try_move(Vector2i(0, -1)):
		steps += 1
	return steps


func _test_forest_brush() -> void:
	var m := _forest()
	# 예전 순찰 무리가 있던 구역마다 수풀이 있고 조우 목록이 있음 (2026-12-04)
	var brush_count: Dictionary = {}
	for y in m.rows.size():
		for x in m.rows[y].length():
			if m.rows[y][x] == "\"":
				var zone_id: String = m.zone_at(Vector2i(x, y)).get("id", "")
				brush_count[zone_id] = brush_count.get(zone_id, 0) + 1
	for zone in m.zones:
		if zone.id == "field_road" or zone.id == "witch_swamp":  # 마녀의 늪은 조우 없음 (C-016)
			continue
		_check(brush_count.get(zone.id, 0) > 0 and zone.encounters != "", "%s: 수풀 %d칸, 조우 %s" % [zone.name, brush_count.get(zone.id, 0), zone.encounters])
	_check(m.bosses.filter(func(b: Dictionary) -> bool: return not b.has("witch_step")).size() == 1 and m.bosses[0].id == "ash_fang", "보이는 적은 보스(잿빛 송곳니)만 (마녀의 부탁 무리는 그 단계에만)")
	var rules: FieldRules = load("res://data/field/rules.tres")
	_check(rules.brush_steps == 4 and is_equal_approx(rules.brush_chance, 0.3), "수풀: 4칸마다 30% (2026-12-04, 15%의 2배)")
	# 성에서 갈림길까지 걸으면 숲길 수풀을 지나감 (1일 밤에도 전투가 있게)
	var day1 := _logic(m, 1)
	var road: Array[Vector2i] = day1.find_path(Vector2i(30, 30))
	var in_brush: int = road.filter(func(p: Vector2i) -> bool: return day1.in_brush(p)).size()
	_check(in_brush >= 4, "성 → 갈림길 %d칸 중 수풀 %d칸" % [road.size(), in_brush])


func _test_boss() -> void:
	var m := _forest()
	_check(_logic(m, 7).enemies.is_empty(), "7일 밤: 보스 없음")
	var logic := _logic(m, 8)
	_check(logic.enemies.size() == 1 and logic.enemies[0].pos == Vector2i(31, 6), "8일 밤(보름달): 늑대 굴 안쪽 (31, 6)에 보스")
	var boss: FieldEnemy = logic.enemies[0]
	_check(boss.leader_id() == "ash_fang", "화면에는 잿빛 송곳니 모양")
	logic.tick(30.0)
	_check(boss.pos == Vector2i(31, 6) and logic.minutes == 30, "시간이 흘러도 움직이지 않음 (30초 = 30분)")
	logic.minutes = 0
	logic.player = Vector2i(31, 7)
	_check(not logic.try_move(Vector2i(0, -1)) and logic.player == Vector2i(31, 7), "보스 칸으로는 못 들어감")
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.player = Vector2i(31, 7)
	logic.facing = Vector2i(0, -1)
	var options: Array[Dictionary] = logic.interact_options()
	_check(options.size() == 1 and options[0].id == "fight", "보스 앞에서 조사: '%s'" % options[0].label)
	logic.interact()
	_check(requests.size() == 1 and requests[0].initiative == FieldLogic.Initiative.PLAYER_FIRST, "조사하면 전투, 아군 턴부터")
	_check(requests[0].enemies == ["wolf", "ash_fang", "wolf"] and requests[0].enemy_level == 4, "전투 구성: 늑대·잿빛 송곳니·늑대, 적 레벨 4")
	_check(logic.is_waiting_battle() and not logic.try_move(Vector2i(0, 1)), "전투로 넘어가는 동안 필드는 멈춤")
	logic.resolve_battle(BattleLogic.Result.FLED)
	_check(boss.alive and logic.minutes == 10, "도망: 보스는 그 자리에 남고 10분")
	logic.interact()
	logic.resolve_battle(BattleLogic.Result.VICTORY)
	_check(not boss.alive and logic.minutes == 40, "이기면 보스는 사라지고 30분")


func _test_instant_kill() -> void:
	var logic := _logic(_brush_map("wolf", 1))
	logic.party_level = 6.0
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	var steps: int = _walk_until_battle(logic, requests, 39)
	_check(requests.is_empty() and logic.loot.get("exp", 0) > 0, "파티 평균 6, 수풀 늑대 레벨 1 → 전투 없이 한 방에 처치")
	var kills: int = logic.loot.get("exp", 0) / 4
	_check(kills > 0 and logic.minutes == kills * 5 and logic.loot.get("blood") == kills * 3,
		"한 번에 5분, 경험치 절반(4), 피 그대로(3) × %d번" % kills)

	var elite := _logic(_brush_map("wolf|sigil_wolf", 1))
	elite.party_level = 6.0
	var elite_requests: Array = []
	elite.battle_requested.connect(func(r: Dictionary) -> void: elite_requests.append(r))
	_walk_until_battle(elite, elite_requests, 39)
	_check(elite_requests.size() == 1 and elite_requests[0].initiative == FieldLogic.Initiative.ENEMY_FIRST, "정예가 섞이면 즉시 처치 없음, 적 턴부터")


func _test_brush() -> void:
	var logic := _logic(_brush_map("wolf|wolf"))
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	var steps: int = _walk_until_battle(logic, requests, 39)
	_check(not requests.is_empty() and steps % 4 == 0, "수풀: 4칸마다 확률로 조우 (%d칸째)" % steps)
	_check(requests[0].enemies == ["wolf", "wolf"] and requests[0].enemy_level == 6, "구역의 조우 목록과 적 레벨")
	_check(requests[0].initiative == FieldLogic.Initiative.PLAYER_FIRST, "보통 무리는 아군 턴부터")

	# 평균: 수풀 몇 칸에 한 번 만나나 (30%면 4 / 0.3 ≈ 13칸)
	var battles: Array = []
	var avg := _logic(_brush_map("wolf", 6, 2001))
	avg.rng.seed = 7
	avg.battle_requested.connect(func(r: Dictionary) -> void: battles.append(r))
	for i in 2000:
		avg.try_move(Vector2i(0, -1))
		if avg.is_waiting_battle():
			avg.resolve_battle(BattleLogic.Result.VICTORY)
	var per: float = 2000.0 / maxi(battles.size(), 1)
	_check(per > 10.0 and per < 17.0, "평균 %.1f칸에 한 번 조우 (2000칸에 %d번)" % [per, battles.size()])


func _test_dawn() -> void:
	var logic := _logic(_empty_map(3, 3))
	var texts: Array[String] = []
	logic.message.connect(func(t: String) -> void: texts.append(t))
	logic._spend(10 * 60)
	_check(texts.any(func(t: String) -> bool: return t.contains("04:00")) and logic.clock_text() == "04:00", "04:00 경고")
	logic._spend(2 * 60)
	_check(logic.is_dawn() and logic.sun_hits == 1, "06:00: 햇빛 피해 1번")
	logic._spend(25)
	_check(logic.sun_hits == 3, "06:25: 10분마다 → 3번")


func _test_field_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	_check(run.is_field() and run.tonight_party().size() == 1 and run.inventory.get("potion_small") == 3, "1일 밤: 영주 혼자 (볼크는 숲길 끝에서 찾음), 포션 3")
	run.night_index = 3
	var party: Array[UnitData] = run.tonight_party()
	_check(party.size() == 5, "4일 밤: 5인 파티")
	var encounter: EncounterData = run.make_field_encounter(["wolf", "bandit_archer", "wolf"], 6, FieldLogic.Initiative.AMBUSH)
	var slots: Dictionary = {}
	for i in encounter.party.size():
		slots[encounter.party[i].id] = encounter.party_slots[i]
	_check(slots.lord == 1 and slots.blacksmith == 0 and slots.cook == 2 and slots.hunter == 3 and slots.tax_officer == 4, "파티 자리: 앞줄 볼크·영주·마르타, 뒷줄 리라·핀치")
	var enemy_slots: Array = Array(encounter.enemy_slots)
	_check(enemy_slots == [1, 3, 0] and encounter.enemy_level == 6 and encounter.ambush, "적: 늑대 앞줄, 궁수 뒷줄, 적 레벨 6, 기습")
	_check(encounter.items.size() == 2, "소지품이 전투 아이템으로")

	var logic := BattleLogic.from_encounter(encounter, run)
	logic.next_side()  # 아군 턴
	logic.next_side()  # 적 턴: 기습당해 행동 못 함
	var enemy_ap: int = 0
	for unit in logic.units:
		if unit.team == BattleUnit.Team.ENEMY:
			enemy_ap += unit.ap
	_check(enemy_ap == 0, "기습 성공: 적 첫 턴 행동력 0")
	logic.next_side()
	logic.next_side()
	_check(logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.ap > 0), "두 번째 적 턴부터는 행동")

	var field := _logic(_forest(), 4)
	field.loot = {"blood": 10, "gold": 20, "wood": 8, "potion_small": 1, "residents": 2}
	field.collected_once = {"drop_0": true}
	field.minutes = field.rules.night_length + 5
	var gained: Dictionary = run.end_field_night(field)
	_check(gained.blood == 7 and gained.gold == 14 and gained.wood == 6, "06:00 이후 귀환: 자원 30% 손실 (피 10→7, 금화 20→14)")
	_check(gained.residents == 2 and run.inventory.potion_small == 4 and run.territory.wood + run.territory.logistics.piled("wood") == run.territory.rules.start_wood + 6,
		"하인은 그대로, 포션은 소지품, 나무는 영지로 (성 지하 창고가 차면 포탈 앞 더미, C-009)")
	_check(run.collected_once.has("drop_0") and run.is_night_over() and run.picks_left == 1, "주운 물건 기록, 밤 끝 → 보상 1번")

	var sun := RunState.new(load("res://data/run/stage1_field.tres"))
	sun.start()
	_check(sun.apply_sun_damage(2, 10) and sun.hp.lord == 150 - 30, "햇빛 2번: 영주 HP -20% (150 → 120)")
	_check(not sun.apply_sun_damage(10, 10), "계속 맞으면 영주가 쓰러짐")


func _test_lord_abilities() -> void:
	var logic := _logic(_brush_map("wolf|wolf", 6, 120))
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.use_ability(1)
	_check(logic.lord_hp_cost_pct == 3 and logic.dark_walk_timer > 0.0, "어둠 걸음: 최대 HP 3%")
	var quiet: int = _walk_until_battle(logic, requests, 40)
	_check(requests.is_empty() and quiet == 40, "어둠 걸음 동안 수풀 40칸을 걸어도 조우 없음")
	_check(logic.use_ability(1).contains("초 뒤"), "재사용 대기 중엔 못 씀")
	logic.tick(5.1)
	_check(logic.dark_walk_timer == 0.0, "5초 뒤 끝남")
	_walk_until_battle(logic, requests, 79)
	_check(not requests.is_empty(), "끝나면 다시 수풀 조우")
	logic.resolve_battle(BattleLogic.Result.VICTORY)
	logic.tick(25.0)
	_check(logic.dark_walk_cooldown == 0.0, "30초 뒤 다시 쓸 수 있음")

	var m := _forest()
	var scent := _logic(m, 4)
	scent.player = Vector2i(10, 19)
	_check(scent.point_at(Vector2i(6, 14)).is_empty(), "숨은 물건(녹슨 금반지)은 그냥은 안 보임")
	var before: int = scent.minutes
	scent.use_ability(3)
	_check(not scent.point_at(Vector2i(6, 14)).is_empty() and scent.minutes == before + 5 and scent.scent_active(), "피 냄새: 반경 안 숨은 물건이 보임, +5분")
	scent.player = Vector2i(6, 15)
	scent.facing = Vector2i(0, -1)
	scent.interact()
	_check(scent.loot.get("gold_ring") == 1 and scent.collected_once.has("hidden_0"), "숨은 물건 줍기 (1막에 한 번)")
	_check(scent.use_ability(2).begins_with("박쥐 변신: 표시된"), "박쥐 변신은 표시된 지점에서만")


func _test_points() -> void:
	var m := _forest()
	var logic := _logic(m, 4)
	logic.party_ids = ["lord", "blacksmith"]
	logic.player = Vector2i(30, 17)
	logic.facing = Vector2i(0, -1)
	_check(not logic.can_walk(Vector2i(30, 16)), "금 간 바위: 막힘")
	var options: Array[Dictionary] = logic.interact_options()
	_check(options.size() == 1 and options[0].enabled and options[0].label.begins_with("대장장이"), "볼크가 파티에 있으면 '바위 부수기' (%s)" % options[0].label)
	logic.interact("ability")
	_check(logic.can_walk(Vector2i(30, 16)) and logic.flags.has("tile:30,16"), "바위가 부서져 지름길이 열림 (1막 동안)")
	var den: Array[Vector2i] = logic.find_path(Vector2i(31, 6))
	_check(not den.is_empty() and den.size() * 3 < 150, "지름길로 늑대 굴까지 2시간 안쪽 (%d분 + 지금까지)" % (den.size() * 3))

	var no_marta := _logic(m, 4)
	no_marta.party_ids = ["lord", "blacksmith"]
	no_marta.player = Vector2i(44, 31)
	no_marta.facing = Vector2i(0, -1)
	var safe: Array[Dictionary] = no_marta.interact_options()
	_check(safe.size() == 1 and not safe[0].enabled, "마르타가 없으면 금고는 못 엶 (%s)" % safe[0].reason)
	no_marta.party_ids = ["lord", "cook"]
	no_marta.interact("ability")
	_check(no_marta.loot.get("gold") == 50 and no_marta.loot.get("temper_stone") == 1, "마르타: 금화 50 + 강화석")

	var scout := _logic(m, 4)
	scout.party_ids = ["lord", "hunter"]
	scout.player = Vector2i(11, 13)
	scout.facing = Vector2i(0, -1)
	scout.interact("ability")
	_check(scout.scouted and scout.is_revealed("hidden_2"), "리라 멀리 보기: 숨은 물건이 모두 보이고 지도에 보스 표시")

	var tower := _logic(m, 4)
	tower.player = Vector2i(6, 5)
	tower.facing = Vector2i(0, -1)
	_check(tower.interact_options()[0].id == "activate", "박쥐 탑: 처음엔 활성화")
	tower.interact("activate")
	_check(tower.flags.has("tower:bat_tower") and tower.interact_options()[0].id == "tower_home", "활성화하면 성으로 순간 이동 가능")
	var home := _logic(m, 5)
	home.flags = tower.flags.duplicate()
	home.player = Vector2i(30, 51)
	var exit_options: Array = home.interact_options().map(func(o: Dictionary) -> String: return o.id)
	_check(exit_options == ["home", "to_tower"], "다음 밤: 성 입구에서 박쥐 탑으로 날아가기 (%s)" % ", ".join(exit_options))
	home.interact("to_tower")
	_check(home.player == Vector2i(6, 5) and home.minutes == 30, "탑으로 순간 이동 (+30분)")
	tower.interact("tower_home")
	_check(tower.returned and tower.minutes == 30, "탑에서 성으로 귀환 (+30분)")


func _test_tutorial_night() -> void:
	var m := _brush_map("wolf|wolf|wolf", 1)
	var logic := FieldLogic.new(m, load("res://data/field/rules.tres"), 1)
	logic.rng.seed = 3
	logic.party_ids = ["lord"]
	logic.party_level = 1.0
	var requests: Array = []
	var messages: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.message.connect(func(t: String) -> void: messages.append(t))
	_walk_until_battle(logic, requests, 39)
	_check(messages.any(func(t: String) -> bool: return t.contains("풀이 무성한 곳")), "1일 밤: 처음 수풀에 들어서면 세바스 안내")
	_check(requests.size() == 1 and requests[0].enemies == ["wolf"], "영주 혼자면 늑대 1마리만 (무리 3 → 1)")
	logic.resolve_battle(BattleLogic.Result.VICTORY)
	logic.party_ids = ["lord", "blacksmith"]
	requests.clear()
	logic.player = Vector2i(1, 39)  # 아래에서 다시 걸음
	_walk_until_battle(logic, requests, 39)
	_check(requests.size() == 1 and requests[0].enemies.size() == 2, "볼크와 함께면 2마리까지")
	var day2 := FieldLogic.new(m, load("res://data/field/rules.tres"), 2)
	day2.rng.seed = 3
	day2.party_ids = ["lord"]
	day2.party_level = 1.0
	requests.clear()
	day2.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	_walk_until_battle(day2, requests, 39)
	_check(requests.size() == 1 and requests[0].enemies.size() == 3, "2일 밤부터는 원래 무리")


## C-013: 이긴 자리에 시체 (그 밤 동안). 흡혈 1번 (영주 HP %) · 끌고 가기 (한 밤 3구, 1구 +10분) → 귀환 때 영지 지하 감옥
func _test_corpses() -> void:
	var logic := _logic(_forest(), 8)
	var boss: FieldEnemy = logic.enemies[0]
	logic.player = boss.pos + Vector2i(0, 1)
	logic.facing = Vector2i(0, -1)
	logic.interact()
	logic.resolve_battle(BattleLogic.Result.VICTORY)
	_check(logic.corpses.size() == 1 and logic.corpses[0].pos == boss.pos and logic.corpses[0].enemy == "wolf", "보스를 이긴 자리(보스 칸)에 시체 (무리 첫 적)")
	var options: Array[Dictionary] = logic.interact_options()
	_check(options.size() == 2 and options[0].id == "drain" and options[1].id == "drag", "시체 앞에서 조사: 흡혈 · 끌고 가기")
	var minutes: int = logic.minutes
	logic.interact("drain")
	_check(logic.lord_hp_heal_pct == logic.rules.corpse_drain_hp_pct and logic.corpses[0].drained, "흡혈: 영주 HP +%d%% (화면이 런에 적용)" % logic.rules.corpse_drain_hp_pct)
	_check(not logic.interact_options()[0].enabled, "한 시체는 한 번만 흡혈 (말라붙음)")
	logic.interact("drag")
	_check(logic.dragged == ["wolf"] and logic.minutes == minutes + logic.rules.corpse_drag_minutes and logic.corpses[0].taken,
		"끌고 가기: +%d분, 시체는 없어지고 핏자국만" % logic.rules.corpse_drag_minutes)
	_check(logic.interact_options().is_empty(), "끌고 간 자리는 더 조사할 게 없음")
	# 한 밤 3구까지
	for i in 3:
		logic._leave_corpse(Vector2i(10 + i, 50), "bandit")
	logic.facing = Vector2i(1, 0)
	logic.player = Vector2i(9, 50)
	logic.interact("drag")
	logic.player = Vector2i(10, 50)
	logic.interact("drag")
	logic.player = Vector2i(11, 50)
	var full: Array[Dictionary] = logic.interact_options()
	_check(logic.dragged.size() == 3 and not full[1].enabled, "한 밤 %d구까지 (파티 짐)" % logic.rules.corpse_drag_max)
	# 약한 적 즉시 처치도 시체
	var weak := _logic(_brush_map("wolf", 1))
	weak.party_level = 20.0
	weak.rng.seed = 3
	var steps: int = 0
	while weak.corpses.is_empty() and steps < 400:
		weak.try_move(Vector2i(1, 0) if steps % 2 == 0 else Vector2i(-1, 0))
		steps += 1
	_check(weak.corpses.size() == 1, "약한 적 즉시 처치도 그 자리에 시체")
	# 귀환: 영지 지하 감옥으로, 성 근처 하인 공포
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var castle: CastleLogic = run.territory.castle
	var fear_before: int = run.territory.book.people[0].fear
	var field := _logic(_forest(), 1)
	field.dragged = ["wolf", "bandit"] as Array[String]
	run.end_field_night(field)
	_check(castle.corpses.size() == 2 and castle.corpses[1].name == "도적", "귀환: 시체 2구가 지하 감옥으로 (늑대 · 도적)")
	_check(run.territory.book.people[0].fear == fear_before + run.territory.rules.corpse_fear * 2, "성 근처 하인 공포 +%d × 2구" % run.territory.rules.corpse_fear)
	# 흡혈 회복은 최대 HP를 넘지 않음
	run.spend_lord_hp_pct(50)
	var low: float = run.lord_hp_ratio()
	run.heal_lord_hp_pct(5)
	_check(run.lord_hp_ratio() > low and absf(run.lord_hp_ratio() - (low + 0.05)) < 0.02, "흡혈: 영주 HP +5%% (%.2f → %.2f)" % [low, run.lord_hp_ratio()])
	run.heal_lord_hp_pct(500)
	_check(is_equal_approx(run.lord_hp_ratio(), 1.0), "최대 HP를 넘지 않음")


## C-016: 마녀의 늪 (3일에 열림, 둘레 수풀 조우 없음) · 상점(금화/피) · 재료 팔기 · 의뢰 · 친분 · 저장
func _test_witch() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.night_index = 2  # 3일 밤
	var t: TerritoryLogic = run.territory
	t.gold = 200
	t.blood = 100
	var early := _logic(_forest(), 2)
	early.attach_witch(run.witch, t.stage)
	var hut: Vector2i = early.witch_point().pos
	_check(not early.can_walk(hut), "2일 밤: 늪은 아직 닫힘")
	var field := _logic(_forest(), 3)
	field.attach_witch(run.witch, t.stage)
	_check(field.can_walk(hut) and field.can_walk(Vector2i(6, 26)), "3일 밤: 늪 나무 다리 · 마녀의 집 문 앞으로 감")
	_check(field.near_witch(Vector2i(12, 31)) and not field.near_witch(Vector2i(12, 34)), "집 둘레 6칸은 수풀 조우 없음")
	# 근처 수풀(묘지 북쪽 줄)을 아무리 걸어도 조우 없음
	field.rules.brush_chance = 1.0
	field.rules.brush_steps = 1
	field.player = Vector2i(12, 31)
	field._check_brush()
	_check(not field.is_waiting_battle(), "마녀 집 근처 수풀: 조우 안 남")
	var visits: Array = []
	field.witch_visit.connect(func() -> void: visits.append(1))
	field.player = hut
	field.interact("witch")
	_check(visits.size() == 1, "문 앞에서 조사 → 마녀 창")
	# 상점
	run.witch_open(field)
	var shop: Array[Dictionary] = run.witch.visible_stock()
	_check(shop.size() == 4 and shop[0].item == "witch_heal" and shop[1].item == "witch_mana", "낯선 손님: 고정 2칸 + 무작위 2칸 (%s)" % ", ".join(shop.map(func(e: Dictionary) -> String: return e.item)))
	var text: String = run.witch_buy(0, false)
	_check(t.gold == 180 and run.inventory.get("witch_heal", 0) == 1, "치유 물약을 금화 20으로 (%s)" % text)
	run.witch_buy(0, true)
	_check(t.blood == 90 and run.inventory.witch_heal == 2 and run.witch_buy_block(shop[0], false) == "다 팔림", "피 10으로도 · 한 칸 2개면 다 팔림")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(Array(encounter.items).any(func(i: ItemData) -> bool: return i.id == "witch_heal"), "다음 전투 아이템에 치유 물약")
	# 재료 팔기 (정가 70%)
	field.loot["herb"] = 2
	t.items["herb"] = 1
	run.witch_sell(field, "herb")
	_check(t.gold == 180 + 3 * run.witch_sell_price("herb") and run.witch_holding(field, "herb") == 0, "약초 3개 팔기: 오늘 주운 것 + 창고")
	# 의뢰: 약초 5 모아 오기
	run.witch.offer = run.witch.rules.quests[0].duplicate(true)
	run.witch_accept()
	field.loot["herb"] = 3
	_check(run.witch_quest_text(field) == "마녀: 약초 5 3/5" and run.witch_turn_in_block(field) == "아직 모자람", "진행 한 줄: %s" % run.witch_quest_text(field))
	field.loot["herb"] = 5
	text = run.witch_turn_in(field, 1)
	_check(t.gold == 180 + 3 * run.witch_sell_price("herb") + 40 and run.witch.friendship == 10 and run.witch_holding(field, "herb") == 0, "약초 5 넘김 → 금화 40 + 친분 10 (%s)" % text)
	_check(run.witch.quest.is_empty() and run.witch._make_offer(3, field.rng).is_empty() and not run.witch._make_offer(4, field.rng).is_empty(), "새 의뢰는 다음 밤")
	# 사냥 의뢰: 늑대가 낀 전투 3번 (한 방 처치도 셈)
	run.witch.offer = run.witch.rules.quests[3].duplicate(true)
	run.witch.next_quest_day = 0
	run.witch_accept()
	run.witch.note_victory(["wolf", "wolf"])
	run.witch.note_victory(["bandit"])
	_check(run.witch.quest.have == 1, "늑대가 낀 전투만 1번으로")
	# 저장·불러오기
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.witch.friendship == 10 and copy.witch.quest.id == "hunt_wolves" and copy.witch.quest.have == 1 and copy.witch.stock_day == 3, "저장·불러오기: 친분 · 받은 의뢰 · 상점 그대로")
	# 기한: 사냥은 그 밤만 → 다음 밤 실패 (친분 −5)
	run.night_index = 3
	run.witch_open(field)
	_check(run.witch.quest.is_empty() and run.witch.friendship == 5, "기한이 지나면 실패: 친분 −5")
	# 단골 (30): 칸 +2, 보상 ×1.5
	run.witch.friendship = 30
	_check(run.witch.visible_stock().size() == 6 and run.witch.tier_name() == "단골", "단골: 흡혈 강화 약 · 희귀 재료 칸")
	run.witch.quest = {"id": "x", "kind": "gather", "item": "herb", "need": 1, "rewards": [{"gold": 40}], "text": "x"}
	_check(run.witch.reward_options()[0].gold == 60, "단골: 의뢰 보상 ×1.5")
	run.witch.quest = {}
	# 밤의 벗: 저주 장신구 칸은 보이지만 구현 전
	run.witch.friendship = 70
	var last: Dictionary = run.witch.visible_stock()[-1]
	_check(last.name == "저주 장신구" and run.witch_buy_block(last, false) == "구현 전", "밤의 벗: 저주 장신구 칸 (구현 전)")
	# 필드 물건: 늑대 미끼 · 안개 향 · 흡혈 강화 약
	run.inventory["wolf_bait"] = 1
	run.inventory["fog_incense"] = 1
	run.inventory["bloodlust_draught"] = 1
	_check(run.field_items().size() == 3, "필드에서 쓰는 소지품 3")
	var forest := _logic(_forest(), 3)
	forest.rules.brush_chance = 1.0
	forest.rules.brush_steps = 1
	run.use_field_item(forest, "wolf_bait")
	forest.player = Vector2i(40, 30)  # 도적 야영지 수풀
	var asked: Array = []
	forest.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	forest.party_level = 1.0
	forest._check_brush()
	_check(not asked.is_empty() and asked[0].enemies == ["wolf", "wolf"] and forest.bait_group == "", "늑대 미끼: 도적 수풀에서도 늑대 무리")
	var calm := _logic(_forest(), 3)
	calm.rules.brush_chance = 1.0
	calm.rules.brush_steps = 1
	run.use_field_item(calm, "fog_incense")
	calm.player = Vector2i(40, 30)
	calm._check_brush()
	_check(not calm.is_waiting_battle() and calm.fog_minutes == 30, "안개 향: 30분 조우 없음")
	calm._spend(30)
	calm._check_brush()
	_check(calm.is_waiting_battle(), "30분 뒤엔 다시 조우")
	run.use_field_item(calm, "bloodlust_draught")
	_check(run.night_bonuses().has("drain_plus_20") and not run.inventory.has("bloodlust_draught"), "흡혈 강화 약: 이 밤 흡혈 +20%")


## C-016: 마녀의 부탁 (친분 70) 책장 → 묘지 수도사 → 보름 가마솥 · 연막탄 · 은 해독약
func _test_witch_chain() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.night_index = 2
	var t: TerritoryLogic = run.territory
	t.blood = 200
	run.witch.friendship = 70
	var field := _logic(_forest(), 3)
	field.attach_witch(run.witch, 1)
	run.witch_open(field)
	_check(run.witch.offer.get("id", "") == "chain_1", "친분 70: 마녀의 부탁 1단계가 의뢰로")
	run.witch_accept()
	_check(field.point_at(Vector2i(5, 16)).is_empty(), "영지 1단계: 책장이 아직 안 보임")
	field.territory_stage = 2
	for pos: Vector2i in [Vector2i(5, 16), Vector2i(17, 16), Vector2i(8, 18)]:
		field.player = pos
		field.interact()
	_check(run.witch.chain_pages.size() == 3 and field.point_at(Vector2i(5, 16)).is_empty(), "책장 3장 주움")
	run.witch_turn_in(field)
	_check(run.witch.chain_step == 2 and run.witch.quest.id == "chain_2", "2단계: 묘지의 이름")
	var night := _logic(_forest(), 4)
	night.attach_witch(run.witch, 2)
	var hunters: Array = night.enemies.filter(func(e: FieldEnemy) -> bool: return e.id == "witch_hunters")
	_check(hunters.size() == 1 and _logic(_forest(), 4).enemies.all(func(e: FieldEnemy) -> bool: return e.id != "witch_hunters"), "2단계일 때만 묘지에 수도사 무리")
	night.player = hunters[0].pos + Vector2i(0, 1)
	night.facing = Vector2i(0, -1)
	night.interact()
	night.resolve_battle(BattleLogic.Result.VICTORY)
	_check(run.witch.chain_battle_won and run.witch.is_ready(0), "이기면 명부")
	run.witch_turn_in(night)
	_check(run.witch.chain_step == 3, "3단계: 보름의 가마솥")
	run.night_index = 4  # 5일: 보름 아님
	_check(run.witch_turn_in_block(night) == "보름 밤에만", "보름 밤에만")
	run.night_index = 7  # 8일 보름
	var text: String = run.witch_turn_in(night)
	_check(run.witch.chain_step == 4 and run.witch.friendship == 100 and t.blood == 150 and text.contains("마녀의 계약"), "가마솥에 피 50 → 친분 최대 + 카드 (%s)" % text)
	# 연막탄: 보스전이 아니면 바로 도망
	var smoke: ItemData = load("res://data/items/smoke_bomb.tres")
	var antidote: ItemData = load("res://data/items/silver_antidote.tres")
	var lord: UnitData = load("res://data/units/lord.tres")
	var monk: UnitData = load("res://data/enemies/silver_monk.tres")
	var a := BattleUnit.new(lord, BattleUnit.Team.PLAYER, 1)
	var e := BattleUnit.new(monk, BattleUnit.Team.ENEMY, 1)
	var logic := BattleLogic.new([a, e] as Array[BattleUnit])
	logic.add_item(smoke, 1)
	logic.add_item(antidote, 1)
	logic.use_item(a, antidote, a)
	_check(logic.silver_guard_pct == 30, "은 해독약: 교회에게 받는 피해 −30%")
	# 같은 주사위로 맞으면 은 해독약 쪽이 덜 아픔
	var plain_a := BattleUnit.new(lord, BattleUnit.Team.PLAYER, 1)
	var plain := BattleLogic.new([plain_a, BattleUnit.new(monk, BattleUnit.Team.ENEMY, 1)] as Array[BattleUnit])
	plain.rng.seed = 7
	logic.rng.seed = 7
	plain._hit(plain.units[1], monk.basic_attack, plain_a)
	logic._hit(e, monk.basic_attack, a)
	var lost_plain: int = plain_a.data.max_hp - plain_a.hp
	var lost_guard: int = a.data.max_hp - a.hp
	_check(lost_guard < lost_plain, "은도끼 수도사 한 대: %d → %d" % [lost_plain, lost_guard])
	a.ap = 3
	logic.use_item(a, smoke, a)
	_check(logic.fled, "연막탄: 바로 도망")
