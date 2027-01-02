extends SceneTree
## 새 전투 단계 5 (C-203 6-3 · 6-4): 성 앞 방어 (거꾸로 된 무대 · 3웨이브 · 문에 닿음 패배 · 바리케이드 · 함정 · 예비 칸) ·
## 낮 사건 전투 (햇빛과 그늘 · 박쥐 장막 안 통함 · 그 자리에서 챙기는 지닌 피 · 영주 HP 0 = 나쁜 결과). 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_defense.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
var _failures: int = 0


func _init() -> void:
	_run("데이터: 스위치 · 무대 둘 · 빗물통", _test_data)
	_run("거꾸로 된 무대 · 3웨이브 · 숨 고르기", _test_waves)
	_run("문에 닿음 = 패배 · 영주 HP 0 = 패배 · 막는 동료", _test_door)
	_run("바리케이드 · 함정 · 없앤 시설 넷", _test_facilities)
	_run("예비 칸", _test_reserves)
	_run("달아나지 않고 영주에게", _test_no_flight)
	_run("밤 지도의 웨이브 전투 · 덤 · 배율", _test_night_waves)
	_run("런: 교단의 진격을 새 전투로 (시작 → 웨이브 → 결과)", _test_run_crusade)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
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


func _dark() -> DarkRules:
	var d: DarkRules = DarkRules.kept().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
	d.deal_mult = 1.0
	d.spawn_jitter = 0.0
	d.attack_start_jitter = 0.0
	d.unnoticed_seconds = 0.0
	d.talent_start_ratio = 1.0
	return d


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	for key: String in props:
		d.set(key, props[key])
	return d


func _man(unit_name: String, hp: int = 300, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"humanoid": true, "faction": "church", "speed": 100.0}
	base.merge(props, true)
	return _data(unit_name, hp, 10, base)


## 성 앞 방어 전투: 첫 웨이브 enemies + 뒤 웨이브들
func _defense(allies: Array, enemies: Array, later: Array = [], defense: Dictionary = {}, reserves: Array[UnitData] = []) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true})]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_bless"])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = 5
	enc.stage = "crusade_yard"
	enc.dark_kind = "crusade"
	enc.rules = load("res://data/battle/rules.tres")
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.setup_defense(defense, later, reserves)
	logic.start()
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _test_data() -> void:
	var yard: DarkStageData = DarkStageData.find("crusade_yard")
	_check(yard != null and yard.light_spots.is_empty() and yard.ally_spots[0].x < 300.0 and yard.enemy_spots[0].x > 700.0, "무대 crusade_yard: 고정 빛 없음 · 동료는 왼쪽 (영주 집 앞) · 적은 오른쪽 끝")
	_check(TerritoryLogic.DEFENSE_IDS == {"castle_gate": "gate"} and ["fence", "watchtower", "torch_pillar", "crossbow_tower"].all(func(id: String) -> bool: return TerritoryLogic.building_data(id) == null), "방어 시설은 바리케이드뿐 (울타리 · 망루 · 빗물통 · 석궁 망대는 없앰)")


func _test_waves() -> void:
	var logic := _defense([_data("전사", 5000, 50, {"speed": 0.001})], [_man("자경단 하나"), _man("자경단 둘")], [[_man("사제"), _man("수도사")], [_man("심판관")]])
	_check(logic.defense_mode and logic.no_dawn and logic.waves_total() == 3 and _foes(logic).size() == 2, "3웨이브 · 첫 웨이브 2명 · 새벽빛 없음")
	_check(logic.door.x < 100.0 and absf(logic.door.y - 250.0) < 1.0, "영주 집 문 = 무대 왼쪽 끝 가운데")
	var foe: DarkUnit = _foes(logic)[0]
	var x0: float = foe.pos.x
	logic.run_for(2.0)
	_check(foe.pos.x < x0 - 150.0 and foe.noticed, "적은 오른쪽 끝에서 왼쪽 (문)으로 걸어 들어옴")
	var cleared: Array = []
	var started: Array = []
	logic.wave_cleared.connect(func(i: int) -> void: cleared.append(i))
	logic.wave_started.connect(func(i: int) -> void: started.append(i))
	for u: DarkUnit in _foes(logic):
		logic.damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(logic.get_result() == BattleOutcome.Result.ONGOING and cleared == [0] and logic.rest_left > 4.5, "1웨이브를 막음 → 안 끝나고 숨 고르기 5초")
	logic.run_for(3.0)
	_check(_foes(logic).is_empty() and started.is_empty(), "숨 고르기 동안은 적이 없음")
	logic.run_for(2.2)
	_check(started == [1] and logic.wave_index == 1 and _foes(logic).size() == 2 and (_foes(logic)[0] as DarkUnit).pos.x > 800.0, "5초 뒤 2웨이브가 오른쪽 끝에서 들어옴")
	for u: DarkUnit in _foes(logic):
		logic.damage(u, 99999, null, {})
	logic.run_for(5.4)
	_check(logic.wave_index == 2 and _foes(logic).size() == 1 and logic.later_waves.is_empty(), "3웨이브")
	for u: DarkUnit in _foes(logic):
		logic.damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and cleared == [0, 1], "마지막 웨이브까지 막으면 승리")


func _test_door() -> void:
	var open := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("하나"), _man("둘"), _man("셋"), _man("넷")])
	for u in open.stage_units:
		if u.is_ally():
			u.pos = Vector2(450, 470)
	var hits: Array = []
	open.door_reached.connect(func(u: DarkUnit) -> void: hits.append(u))
	open.run_for(12.0 + open.dark.door_seconds)
	_check(open.door_hits >= 3 and hits.size() >= 3 and open.door_broken and open.get_result() == BattleOutcome.Result.DEFEAT and open.result_title() == "문이 부서졌다", "막는 동료가 멀리 있으면 적이 문으로 감 → 셋이 닿으면 못 막음 (%s)" % open.time_text())
	_check(open.get_lord().hp > 0 and not open.lord_down, "영주 HP가 남아 있어도 문이 부서지면 패배")
	var block := _defense([_data("전사", 5000, 60, {"speed": 0.001})], [_man("하나", 100), _man("둘", 100)])
	for u in block.stage_units:
		if u.is_ally():
			u.pos = Vector2(300, 250)
	block.run_to_end(120.0)
	_check(block.get_result() == BattleOutcome.Result.VICTORY and block.door_hits == 0, "길목의 동료가 가까우면 (170 안) 문 대신 그 동료와 싸움 → 막음")
	var solo := _defense([], [_man("하나", 5000, {"speed": 200.0}), _man("둘", 5000, {"speed": 200.0}), _man("셋", 5000, {"speed": 200.0})])
	solo.run_for(8.0 + solo.dark.door_seconds)
	_check(solo.is_over() and solo.get_result() == BattleOutcome.Result.DEFEAT and solo.door_broken, "동료가 없으면 적은 영주가 아니라 문으로 감 → 셋이 닿아 패배 (%s)" % solo.result_title())
	var slip := _defense([], [_man("하나", 5000, {"speed": 200.0})])
	slip.run_for(8.0)
	_check(slip.door_hits == 0 and slip.stage_units.any(func(u: DarkUnit) -> bool: return u.door_left > 0.0), "문을 두드리는 동안은 막을 틈이 있음")
	slip.run_for(slip.dark.door_seconds)
	_check(slip.door_hits == 1 and slip.get_result() == BattleOutcome.Result.VICTORY, "문에 닿은 적은 사라짐: 셋이 안 되면 그 웨이브는 막은 것 (1명 닿음)")
	var down := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("하나", 5000, {"speed": 0.001})])
	down.get_lord().hp = 1
	down._hit_lord(_foes(down)[0], down.get_lord(), 1.0)
	down.run_for(0.2)
	_check(down.lord_down and down.get_result() == BattleOutcome.Result.DEFEAT and not down.door_broken and down.result_title() == "영주가 쓰러졌다", "영주 HP 0도 패배 (다른 전투와 같음)")


func _test_facilities() -> void:
	# 방어 도중에 저장한 옛 판: 없앤 시설 넷 · 경비가 적혀 있어도 효과 없이 이어짐
	var old: Dictionary = {"fence": 1, "tower": 1, "crossbow": 1, "torch": 1, "guard": 2}
	var foes: Array = [_man("횃불 하나", 1000, {"light_role": "torch"}), _man("둘", 1000)]
	var past := _defense([_data("전사", 5000, 0, {"speed": 0.001})], foes, [], old)
	var plain_fight := _defense([_data("전사", 5000, 0, {"speed": 0.001})], foes)
	for logic: DarkBattleLogic in [past, plain_fight]:
		logic.run_for(4.0)
	var where: Callable = func(logic: DarkBattleLogic) -> Array: return logic.stage_units.map(func(u: DarkUnit) -> Array: return [u.hp, u.pos, u.torch_off])
	_check(where.call(past) == where.call(plain_fight), "옛 저장에 없앤 시설 넷이 있어도 시설 없는 전투와 똑같음")
	# 성문: 웨이브의 적 −1 (런의 웨이브 구성, 그대로)
	var r: TerritoryRules = load("res://data/territory/rules.tres")
	var plain: Array[Dictionary] = HuntersLogic.waves(r, 1, 1, {})
	var gated: Array[Dictionary] = HuntersLogic.waves(r, 1, 1, {"gate": 1})
	_check((gated[0].enemies as Array).size() == (plain[0].enemies as Array).size() - 1 and (gated[1].enemies as Array).size() == (plain[1].enemies as Array).size(), "성문: 1웨이브 적 −1 (그대로 · 웨이브 구성에서)")
	# 함정 준비: 웨이브마다 덫 2개
	var trap := _defense([_data("전사", 5000, 0)], [_man("하나", 5000, {"speed": 0.001})], [[_man("둘", 5000, {"speed": 0.001})]], {"trap": true})
	_check(trap.traps.size() == 2, "준비 「함정」: 덫 2개가 깔린 채 시작")
	trap.traps.clear()
	for u: DarkUnit in _foes(trap):
		trap.damage(u, 99999, null, {})
	trap.run_for(5.4)
	_check(trap.traps.size() == 2 and trap.wave_index == 1, "다음 웨이브에도 2개")


func _test_reserves() -> void:
	var extra: Array[UnitData] = [_data("민병", 200, 5, {"speed": 0.001}), _data("관리인", 300, 5, {"speed": 0.001})]
	var logic := _defense([_data("전사", 100, 0, {"speed": 0.001})], [_man("하나", 5000, {"speed": 0.001})], [], {}, extra)
	var allies: Callable = func() -> Array: return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage())
	logic.run_for(3.0)
	_check((allies.call() as Array).size() == 1 and logic.reserves.size() == 2, "동료가 서 있는 동안 예비 칸은 기다림")
	logic.damage((allies.call() as Array)[0], 99999, null, {})
	logic.run_for(1.5)
	_check((allies.call() as Array).is_empty(), "쓰러진 직후엔 아직 (2초 뒤)")
	logic.run_for(0.8)
	var now: Array = allies.call()
	_check(now.size() == 1 and (now[0] as DarkUnit).data.display_name == "민병" and (now[0] as DarkUnit).pos.x < 150.0 and logic.reserves.size() == 1, "2초 뒤 다음 예비 칸 (민병)이 영주 집 쪽에서 들어옴")
	_check(not logic.lord_hunted(), "예비 칸이 들어오면 적이 다시 그 동료를 상대함 (영주에게 안 덤빔)")


func _crusade_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 6
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 8
	run.territory.day = 9
	run.territory.blood = 50
	run.territory.secret.hunters_tonight = true
	run.carry_pick = 4
	return run


## 성 앞 방어: 불빛 속에서 맞고 버틴 적은 겁먹지 않고 영주를 침 (의심도 안 오름)
func _test_no_flight() -> void:
	var logic := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("횃불 든 자", 3000, {"light_role": "torch"}), _man("자경단", 3000)])
	var foe: DarkUnit = _foes(logic)[0]
	foe.pos = Vector2(600, 250)
	logic.step()
	_check(logic.is_lit(foe.pos) and logic.snatch(foe), "불빛 속에서 낚아챔")
	logic.run_for(1.5)
	_check(_foes(logic).all(func(u: DarkUnit) -> bool: return not u.fleeing) and foe.hunting, "아무도 안 달아나고 맞은 적은 영주를 노림")
	var hp: int = logic.get_lord().hp
	logic.run_for(8.0)
	_check(logic.get_lord().hp < hp and logic.witness_escaped == 0 and logic.get_suspicion() == 0, "영주가 맞고 (%d → %d) 의심은 안 오름" % [hp, logic.get_lord().hp])


## 이어지던 전투 = 한 전투의 웨이브. 덤으로 나온 잔챙이는 피만. 주는 피해 2배 · 받는 피해 1.3배
func _test_night_waves() -> void:
	var enc := EncounterData.new()
	enc.party = [_data("영주", 150, 20, {"is_lord": true}), _data("전사", 1000, 50, {"speed": 0.001})] as Array[UnitData]
	enc.party_cards = PackedStringArray(["dh_veil|dh_bless"])
	var coin: Dictionary = {"reward_gold": 7, "reward_exp": 5}
	enc.enemies = [_man("도적", 300, coin), _man("도적", 300, coin)] as Array[UnitData]
	enc.extras = 1
	enc.waves = [{"ids": ["bandit", "bandit"], "level": 2, "mult": [1.0, 1.0]}]
	enc.stage = "west_wood_01"
	enc.dark_kind = "night"
	enc.rules = load("res://data/battle/rules.tres")
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.start()
	logic.run_for(0.2)
	_check(logic.waved and not logic.defense_mode and logic.waves_total() == 2, "밤 전투도 두 웨이브")
	_check(_foes(logic).map(func(u: DarkUnit) -> int: return u.data.reward_gold) == [7, 0], "덤은 금화를 안 줌")
	var mate: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	mate.hp = 500
	for u: DarkUnit in _foes(logic):
		logic.damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(not logic.is_over() and mate.hp == 620, "안 끝나고 숨을 돌림 (HP 500 → %d)" % mate.hp)
	logic.run_for(5.4)
	_check(_foes(logic).size() == 2 and logic.wave_index == 1, "다음 무리가 들어옴")
	for u: DarkUnit in _foes(logic):
		logic.damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY, "다 쓰러뜨리면 승리")
	var kept: DarkRules = DarkRules.kept()
	_check(is_equal_approx(kept.deal_mult, 2.0) and is_equal_approx(kept.enemy_damage_mult, 0.45 * 1.3), "주는 피해 ×2 · 받는 피해 ×1.3")


func _test_run_crusade() -> void:
	var run: RunState = _crusade_run()
	run.defense.start_hunters({})
	_check(bool(run.defense.hunters.get("active", false)) and run.carried_blood == 4 and run.carried_tonight, "교단의 진격 시작: 출발 준비에서 고른 지닌 피 4를 챙김")
	var enc: EncounterData = run.defense.hunters_encounter()
	var rules: DarkRules = DarkRules.kept()
	_check(enc.dark_kind == "crusade" and enc.stage == "crusade_yard" and enc.no_enrage and is_equal_approx(enc.enemy_hp_mult, rules.crusade_hp_mult) and enc.carried_blood == 4, "웨이브 전투 데이터: 새 전투 · 앞마당 무대 · 방어전 배율")
	var logic: DarkBattleLogic = run.defense.dark_defense(enc, 5)
	_check(logic.defense_mode and logic.waves_total() == 3 and logic.later_waves.size() == 2 and logic.kind == "crusade", "새 전투 3웨이브 (남은 2웨이브 대기)")
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.run_to_end(600.0)
	_check(logic.is_over(), "AI 「조심스러운 손」으로 끝까지 돎 (%s · %s · 문 %d)" % [logic.result_title(), logic.time_text(), logic.door_hits])
	var held: int = logic.wave_offset + logic.wave_index + (1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0)
	for i in held:
		run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
	run.carried_blood = logic.carried_blood
	var blood: int = run.territory.blood
	var lines: Array[String] = run.defense.finish_hunters()
	_check(run.night_done and not lines.is_empty() and run.carried_blood == 0 and run.territory.blood >= blood, "결과 적용 → 새벽 대기 · 남은 지닌 피는 창고로")
	_check((held == 3) == (run.act_over == ""), "셋 다 막아야 1막이 이어짐 (막은 웨이브 %d → %s)" % [held, "이어짐" if run.act_over == "" else "들킨 영주"])


