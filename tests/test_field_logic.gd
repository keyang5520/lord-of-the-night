extends SceneTree
## 화면 없이 필드 로직만 확인하는 테스트 (field.md, field-play.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_field_logic.gd

var _failures: int = 0


func _init() -> void:
	_run("검은 숲 지도", _test_map)
	_run("이동·시간", _test_move_and_time)
	_run("길 찾기", _test_path)
	_run("조사: 채집·줍기·길 잃은 사람·귀환", _test_interact)
	_run("열리지 않은 구역", _test_locked_zone)
	_run("시야·추격·부딪힘", _test_sight_and_chase)
	_run("필드 공격·기습", _test_field_attack)
	_run("약한 적 즉시 처치", _test_instant_kill)
	_run("수풀 조우", _test_brush)
	_run("새벽·햇빛", _test_dawn)
	_run("필드 런: 전투 구성·기습·정산", _test_field_run)
	_run("영주 능력", _test_lord_abilities)
	_run("동료 능력·숨은 물건·박쥐 탑", _test_points)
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
	var logic := FieldLogic.new(m, load("res://data/field/rules.tres"), day)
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
	_check(logic.minutes == 3 and logic.clock_text() == "18:03", "한 칸에 3분")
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
		{"id": "wood", "kind": "gather", "pos": Vector2i(2, 3), "item": "material", "amount": 4, "minutes": 10, "once": false},
		{"id": "drop", "kind": "drop", "pos": Vector2i(1, 4), "item": "potion_small", "amount": 1, "minutes": 0, "once": true},
		{"id": "lost", "kind": "lost", "pos": Vector2i(3, 4), "item": "residents", "amount": 2, "minutes": 10, "once": false},
		{"id": "exit", "kind": "exit", "pos": Vector2i(2, 4), "item": "", "amount": 0, "minutes": 0, "once": false},
	]
	m.points = points
	var logic := _logic(m)
	logic.player = Vector2i(2, 4)
	logic.facing = Vector2i(0, -1)
	_check(logic.interact().begins_with("채집") and logic.loot.material == 4 and logic.minutes == 10, "앞 칸 채집: 자재 +4, 10분")
	_check(logic.interact() == "성으로 돌아왔다." or logic.loot.material == 4, "같은 채집 지점은 이 밤에 다시 못 씀")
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
	_check(day1.enemies.all(func(e: FieldEnemy) -> bool: return e.zone_id == "forest_road"), "1일 밤 순찰은 숲길 늑대만 (%d무리)" % day1.enemies.size())
	var day4 := _logic(_forest(), 4)
	_check(day4.can_walk(Vector2i(44, 32)) and day4.can_walk(Vector2i(10, 33)), "4일 밤: 야영지·묘지 열림")
	_check(not day4.can_walk(Vector2i(55, 31)), "들판 가는 길은 9일부터")


func _one_wolf(path: Array, start_facing: Vector2i) -> FieldLogic:
	var m := _empty_map(11, 11)
	var patrols: Array[Dictionary] = [{"id": "w", "group": "wolf", "path": path, "zone": "", "sight": 4}]
	m.patrols = patrols
	var logic := _logic(m)
	logic.enemies[0].facing = start_facing
	return logic


func _test_sight_and_chase() -> void:
	var logic := _one_wolf([Vector2i(5, 2)], Vector2i(0, 1))
	var wolf: FieldEnemy = logic.enemies[0]
	logic.player = Vector2i(5, 6)
	_check(logic.sees_player(wolf), "정면 4칸: 보임")
	logic.player = Vector2i(5, 7)
	_check(not logic.sees_player(wolf), "5칸: 안 보임")
	logic.player = Vector2i(5, 0)
	_check(not logic.sees_player(wolf), "등 뒤: 안 보임")
	logic.player = Vector2i(8, 4)
	_check(not logic.sees_player(wolf), "옆으로 비켜 있으면 (90° 밖) 안 보임")
	logic.map.rows[4] = "TTTTTTTTTTT"
	logic.player = Vector2i(5, 5)
	_check(not logic.sees_player(wolf), "나무에 가리면 안 보임")
	logic.map.rows[4] = "..........."
	logic.map.rows[5] = "....\"\"\"...."
	logic.player = Vector2i(5, 5)
	_check(not logic.sees_player(wolf), "수풀 안에 있으면 안 보임")
	logic.map.rows[5] = "..........."

	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.player = Vector2i(5, 6)
	for i in 30:
		logic.tick(0.1)
	_check(wolf.state == FieldEnemy.State.CHASE or not requests.is_empty(), "들키면 쫓아옴")
	_check(requests.size() == 1 and requests[0].initiative == FieldLogic.Initiative.ENEMY_FIRST, "부딪혀 오면 기습당함 (적 턴부터)")
	_check(logic.is_waiting_battle() and not logic.try_move(Vector2i(0, 1)), "전투로 넘어가는 동안 필드는 멈춤")
	logic.resolve_battle(BattleLogic.Result.VICTORY)
	_check(not wolf.alive and logic.minutes == 30, "이기면 그 무리는 사라지고 30분")


func _test_field_attack() -> void:
	var logic := _one_wolf([Vector2i(5, 5)], Vector2i(0, 1))
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.player = Vector2i(5, 4)  # 늑대 등 뒤 (늑대는 아래를 봄)
	logic.facing = Vector2i(0, 1)
	_check(logic.is_behind(logic.enemies[0]), "늑대 등 뒤")
	logic.field_attack()
	_check(requests.size() == 1 and requests[0].initiative == FieldLogic.Initiative.AMBUSH, "등 뒤 필드 공격 = 기습 성공")
	_check(requests[0].enemies == ["wolf"] and requests[0].enemy_level == 1, "전투 구성: 늑대 1, 적 레벨 1")

	var front := _one_wolf([Vector2i(5, 5)], Vector2i(0, 1))
	var front_requests: Array = []
	front.battle_requested.connect(func(r: Dictionary) -> void: front_requests.append(r))
	front.player = Vector2i(5, 6)
	front.facing = Vector2i(0, -1)
	front.field_attack()
	_check(front_requests.size() == 1 and front_requests[0].initiative == FieldLogic.Initiative.PLAYER_FIRST, "앞에서 공격 = 선제")
	front.resolve_battle(BattleLogic.Result.FLED)
	_check(front.enemies[0].alive and front.minutes == 10 and front.enemies[0].calm_timer > 0.0, "도망: 적은 남고 10분, 잠깐 안 덤빔")


func _test_instant_kill() -> void:
	var logic := _one_wolf([Vector2i(5, 5)], Vector2i(0, 1))
	logic.party_level = 6.0
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	logic.player = Vector2i(5, 6)
	logic.facing = Vector2i(0, -1)
	logic.field_attack()
	_check(requests.is_empty() and not logic.enemies[0].alive, "파티 평균 6, 늑대 레벨 1 → 한 방에 처치 (전투 없음)")
	_check(logic.minutes == 5 and logic.loot.get("exp") == 4 and logic.loot.get("blood") == 3, "5분, 경험치 절반(4), 피 그대로(3)")


func _test_brush() -> void:
	var m := _empty_map(3, 40)
	for y in 40:
		m.rows[y] = "\"\"\""
	var zones: Array[Dictionary] = [{"id": "den", "name": "굴", "rect": Rect2i(0, 0, 3, 40), "enemy_level": 6, "unlock_day": 1,
		"encounters": "wolf|wolf"}]
	m.zones = zones
	var logic := _logic(m)
	var requests: Array = []
	logic.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	var steps: int = 0
	while requests.is_empty() and steps < 39:
		logic.try_move(Vector2i(0, -1))
		steps += 1
	_check(not requests.is_empty() and steps % 4 == 0, "수풀: 4칸마다 확률로 조우 (%d칸째)" % steps)
	_check(requests[0].enemies == ["wolf", "wolf"] and requests[0].enemy_level == 6, "구역의 조우 목록과 적 레벨")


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
	_check(run.is_field() and run.tonight_party().size() == 2 and run.inventory.get("potion_small") == 3, "1일 밤: 영주 + 볼크, 포션 3")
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
	field.loot = {"blood": 10, "gold": 20, "material": 8, "potion_small": 1, "residents": 2}
	field.collected_once = {"drop_0": true}
	field.minutes = field.rules.night_length + 5
	var gained: Dictionary = run.end_field_night(field)
	_check(gained.blood == 7 and gained.gold == 14 and gained.material == 6, "06:00 이후 귀환: 자원 30% 손실 (피 10→7, 금화 20→14)")
	_check(gained.residents == 2 and run.inventory.potion_small == 4 and run.territory.material == run.territory.rules.start_material + 6, "주민은 그대로, 포션은 소지품, 자재는 영지로")
	_check(run.collected_once.has("drop_0") and run.is_night_over() and run.picks_left == 1, "주운 물건 기록, 밤 끝 → 보상 1번")

	var sun := RunState.new(load("res://data/run/stage1_field.tres"))
	sun.start()
	_check(sun.apply_sun_damage(2, 10) and sun.hp.lord == 150 - 30, "햇빛 2번: 영주 HP -20% (150 → 120)")
	_check(not sun.apply_sun_damage(10, 10), "계속 맞으면 영주가 쓰러짐")


func _test_lord_abilities() -> void:
	var logic := _one_wolf([Vector2i(5, 2)], Vector2i(0, 1))
	var wolf: FieldEnemy = logic.enemies[0]
	logic.player = Vector2i(5, 5)
	_check(logic.sees_player(wolf), "정면: 보임")
	logic.use_ability(1)
	_check(not logic.sees_player(wolf) and logic.lord_hp_cost_pct == 3, "어둠 걸음: 안 보임, 최대 HP 3%")
	_check(logic.use_ability(1).contains("초 뒤"), "재사용 대기 중엔 못 씀")
	logic.tick(5.1)
	_check(logic.sees_player(wolf) or wolf.state == FieldEnemy.State.CHASE, "5초 뒤 다시 보임")
	if logic.is_waiting_battle():
		logic.resolve_battle(BattleLogic.Result.FLED)  # 부딪혀 온 전투는 도망친 것으로
	logic.player = Vector2i(5, 0)  # 등 뒤로 비켜서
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
	_check(scout.scouted and scout.is_revealed("hidden_2"), "리라 멀리 보기: 숨은 물건이 모두 보이고 지도에 적 표시")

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
