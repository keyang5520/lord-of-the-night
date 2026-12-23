extends SceneTree
## 새 전투 단계 5 (C-203 6-3 · 6-4): 성 앞 방어 (거꾸로 된 무대 · 3웨이브 · 문에 닿음 패배 · 방어 시설 다섯 · 함정 · 예비 칸 · 경비) ·
## 낮 사건 전투 (햇빛과 그늘 · 박쥐 장막 안 통함 · 그 자리에서 챙기는 지닌 피 · 영주 HP 0 = 나쁜 결과). 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_defense.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
var _failures: int = 0


func _init() -> void:
	_run("데이터: 스위치 · 무대 둘 · 빗물통", _test_data)
	_run("거꾸로 된 무대 · 3웨이브 · 숨 고르기", _test_waves)
	_run("문에 닿음 = 패배 · 영주 HP 0 = 패배 · 막는 동료", _test_door)
	_run("방어 시설 다섯 + 함정 + 경비", _test_facilities)
	_run("예비 칸", _test_reserves)
	_run("런: 교단의 진격을 새 전투로 (시작 → 웨이브 → 결과)", _test_run_crusade)
	_run("낮 사건 전투: 햇빛과 그늘 · 박쥐 장막 · 지닌 피 · 결과", _test_day)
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
	var d: DarkRules = DarkBattleLogic.load_rules().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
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
	_check(DarkBattleLogic.switched("crusade") and DarkBattleLogic.switched("counter") and DarkBattleLogic.switched("day_event"), "스위치에 crusade · counter · day_event")
	var yard: DarkStageData = DarkStageData.find("crusade_yard")
	var day: DarkStageData = DarkStageData.find("day_yard")
	_check(yard != null and yard.light_spots.is_empty() and yard.ally_spots[0].x < 300.0 and yard.enemy_spots[0].x > 700.0, "무대 crusade_yard: 고정 빛 없음 · 동료는 왼쪽 (영주 집 앞) · 적은 오른쪽 끝")
	_check(day != null and day.flags.has("sun") and day.shade_spots.size() == 3, "무대 day_yard: 햇빛 + 그늘 셋")
	var barrel: BuildingData = TerritoryLogic.building_data("torch_pillar")
	_check(barrel != null and barrel.display_name == "빗물통" and TerritoryLogic.DEFENSE_IDS.get("torch_pillar", "") == "torch", "횃불 기둥 → 「빗물통」 (건물 id · 방어 시설 열쇠는 그대로)")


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
		logic._damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(logic.get_result() == BattleOutcome.Result.ONGOING and cleared == [0] and logic.rest_left > 4.5, "1웨이브를 막음 → 안 끝나고 숨 고르기 5초")
	logic.run_for(3.0)
	_check(_foes(logic).is_empty() and started.is_empty(), "숨 고르기 동안은 적이 없음")
	logic.run_for(2.2)
	_check(started == [1] and logic.wave_index == 1 and _foes(logic).size() == 2 and (_foes(logic)[0] as DarkUnit).pos.x > 800.0, "5초 뒤 2웨이브가 오른쪽 끝에서 들어옴")
	for u: DarkUnit in _foes(logic):
		logic._damage(u, 99999, null, {})
	logic.run_for(5.4)
	_check(logic.wave_index == 2 and _foes(logic).size() == 1 and logic.later_waves.is_empty(), "3웨이브")
	for u: DarkUnit in _foes(logic):
		logic._damage(u, 99999, null, {})
	logic.run_for(0.2)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and cleared == [0, 1], "마지막 웨이브까지 막으면 승리")


func _test_door() -> void:
	var open := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("하나"), _man("둘"), _man("셋"), _man("넷")])
	for u in open.stage_units:
		if u.is_ally():
			u.pos = Vector2(450, 470)
	var hits: Array = []
	open.door_reached.connect(func(u: DarkUnit) -> void: hits.append(u))
	open.run_for(12.0)
	_check(open.door_hits >= 3 and hits.size() >= 3 and open.door_broken and open.get_result() == BattleOutcome.Result.DEFEAT and open.result_title() == "문이 부서졌다", "막는 동료가 멀리 있으면 적이 문으로 감 → 셋이 닿으면 못 막음 (%s)" % open.time_text())
	_check(open.get_lord().hp > 0 and not open.lord_down, "영주 HP가 남아 있어도 문이 부서지면 패배")
	var block := _defense([_data("전사", 5000, 60, {"speed": 0.001})], [_man("하나", 100), _man("둘", 100)])
	for u in block.stage_units:
		if u.is_ally():
			u.pos = Vector2(300, 250)
	block.run_to_end(120.0)
	_check(block.get_result() == BattleOutcome.Result.VICTORY and block.door_hits == 0, "길목의 동료가 가까우면 (170 안) 문 대신 그 동료와 싸움 → 막음")
	var solo := _defense([], [_man("하나", 5000, {"speed": 200.0}), _man("둘", 5000, {"speed": 200.0}), _man("셋", 5000, {"speed": 200.0})])
	solo.run_for(8.0)
	_check(solo.is_over() and solo.get_result() == BattleOutcome.Result.DEFEAT and solo.door_broken, "동료가 없으면 적은 영주가 아니라 문으로 감 → 셋이 닿아 패배 (%s)" % solo.result_title())
	var slip := _defense([], [_man("하나", 5000, {"speed": 200.0})])
	slip.run_for(8.0)
	_check(slip.door_hits == 1 and slip.get_result() == BattleOutcome.Result.VICTORY, "문에 닿은 적은 사라짐: 셋이 안 되면 그 웨이브는 막은 것 (1명 닿음)")
	var down := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("하나", 5000, {"speed": 0.001})])
	down.get_lord().hp = 1
	down._hit_lord(_foes(down)[0], down.get_lord(), 1.0)
	down.run_for(0.2)
	_check(down.lord_down and down.get_result() == BattleOutcome.Result.DEFEAT and not down.door_broken and down.result_title() == "영주가 쓰러졌다", "영주 HP 0도 패배 (다른 전투와 같음)")


func _test_facilities() -> void:
	var rules: BattleRules = load("res://data/battle/rules.tres")
	# 석궁 망대: 웨이브마다 전원 피해 (그대로)
	var bow := _defense([_data("전사", 5000, 0)], [_man("하나", 1000), _man("둘", 1000)], [], {"crossbow": 1})
	_check((_foes(bow)[0] as DarkUnit).hp == 1000 - roundi(1000 * rules.crossbow_damage_pct), "석궁 망대: 들어오는 적 전원 HP −%d%% (그대로)" % roundi(rules.crossbow_damage_pct * 100))
	var bow_guard := _defense([_data("전사", 5000, 0)], [_man("하나", 1000)], [], {"crossbow": 1, "guard": 2})
	_check((_foes(bow_guard)[0] as DarkUnit).hp == 1000 - roundi(1000 * rules.crossbow_damage_pct * (1.0 + 2 * rules.guard_defense)), "경비 2명: 방어 시설 효과 +%d%%씩 (석궁 피해 %d)" % [roundi(rules.guard_defense * 100), 1000 - (_foes(bow_guard)[0] as DarkUnit).hp])
	# 망루: 든 횃불을 쏴 떨어뜨림 (웨이브마다 2개)
	var tower := _defense([_data("전사", 5000, 0)], [_man("횃불 하나", 300, {"light_role": "torch"}), _man("횃불 둘", 300, {"light_role": "torch"}), _man("횃불 셋", 300, {"light_role": "torch"})], [], {"tower": 1})
	var off: int = 0
	for u: DarkUnit in _foes(tower):
		off += 1 if u.torch_off > 0.0 else 0
	_check(off == 2 and not tower.is_lit((_foes(tower)[0] as DarkUnit).pos) and tower.is_lit((_foes(tower)[2] as DarkUnit).pos), "망루: 웨이브마다 든 횃불 2개를 쏴 떨어뜨림 (셋 중 둘이 꺼짐)")
	# 나무 울타리: 행렬이 울타리 앞에서 6초 멈춤
	var fence := _defense([_data("전사", 5000, 0, {"speed": 0.001})], [_man("하나", 300)], [], {"fence": 1})
	for u in fence.stage_units:
		if u.is_ally():
			u.pos = Vector2(60, 480)
	var f: DarkUnit = _foes(fence)[0]
	var line_x: float = fence.dark.stage_width * fence.dark.fence_x
	fence.run_for(4.0)
	_check(f.pos.x <= line_x + 1.0 and f.pos.x > line_x - 20.0, "나무 울타리: 행렬이 울타리 자리 (무대 60%%)에서 멈춤 (x %.0f)" % f.pos.x)
	var at: float = f.pos.x
	fence.run_for(4.0)
	_check(absf(f.pos.x - at) < 1.0, "… 6초 동안 서 있음 (낚아챌 시간)")
	fence.run_for(4.0)
	_check(f.pos.x < at - 50.0 or not f.on_stage(), "그 뒤 다시 들어옴")
	# 성문: 웨이브의 적 −1 (런의 웨이브 구성, 그대로)
	var r: TerritoryRules = load("res://data/territory/rules.tres")
	var plain: Array[Dictionary] = HuntersLogic.waves(r, 1, 1, {})
	var gated: Array[Dictionary] = HuntersLogic.waves(r, 1, 1, {"gate": 1})
	_check((gated[0].enemies as Array).size() == (plain[0].enemies as Array).size() - 1 and (gated[1].enemies as Array).size() == (plain[1].enemies as Array).size(), "성문: 1웨이브 적 −1 (그대로 · 웨이브 구성에서)")
	# 빗물통: 꽂힌 횃불 · 성광탄을 4초 일찍 끔
	var barrel := _defense([_data("전사", 5000, 0)], [_man("하나", 5000, {"speed": 0.001})], [], {"torch": 1})
	barrel.add_flare(Vector2(400, 200), Vector2(800, 100), 0.0)
	barrel.temp_lights.append({"kind": DarkTypes.Light.HOLY, "pos": Vector2(300, 400), "radius": 120.0, "life": 6.0, "smoke": 0.0})
	barrel.run_for(0.1)
	_check(absf(float(barrel.flares[0].life) - (barrel.dark.flare_seconds - 4.0)) < 0.3 and float(barrel.temp_lights[0].life) < 2.1, "빗물통: 꽂힌 횃불 (%s초 → %.1f) · 성광탄 (6초 → %.1f)을 4초 일찍 끔" % [str(barrel.dark.flare_seconds), float(barrel.flares[0].life), float(barrel.temp_lights[0].life)])
	var none := _defense([_data("전사", 5000, 0)], [_man("하나", 5000, {"speed": 0.001})])
	none.add_flare(Vector2(400, 200), Vector2(800, 100), 0.0)
	none.run_for(0.1)
	_check(float(none.flares[0].life) > barrel.dark.flare_seconds - 0.3, "빗물통이 없으면 그대로")
	# 함정 준비: 웨이브마다 덫 2개
	var trap := _defense([_data("전사", 5000, 0)], [_man("하나", 5000, {"speed": 0.001})], [[_man("둘", 5000, {"speed": 0.001})]], {"trap": true})
	_check(trap.traps.size() == 2, "준비 「함정」: 덫 2개가 깔린 채 시작")
	trap.traps.clear()
	for u: DarkUnit in _foes(trap):
		trap._damage(u, 99999, null, {})
	trap.run_for(5.4)
	_check(trap.traps.size() == 2 and trap.wave_index == 1, "다음 웨이브에도 2개")


func _test_reserves() -> void:
	var extra: Array[UnitData] = [_data("민병", 200, 5, {"speed": 0.001}), _data("감독관", 300, 5, {"speed": 0.001})]
	var logic := _defense([_data("전사", 100, 0, {"speed": 0.001})], [_man("하나", 5000, {"speed": 0.001})], [], {}, extra)
	var allies: Callable = func() -> Array: return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage())
	logic.run_for(3.0)
	_check((allies.call() as Array).size() == 1 and logic.reserves.size() == 2, "동료가 서 있는 동안 예비 칸은 기다림")
	logic._damage((allies.call() as Array)[0], 99999, null, {})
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


func _test_run_crusade() -> void:
	var run: RunState = _crusade_run()
	run.start_hunters({})
	_check(bool(run.hunters.get("active", false)) and run.carried_blood == 4 and run.carried_tonight, "교단의 진격 시작: 출발 준비에서 고른 지닌 피 4를 챙김")
	var enc: EncounterData = run.hunters_encounter()
	var rules: DarkRules = DarkBattleLogic.load_rules()
	_check(enc.dark_kind == "crusade" and enc.stage == "crusade_yard" and enc.no_enrage and is_equal_approx(enc.enemy_hp_mult, rules.crusade_hp_mult) and enc.carried_blood == 4, "웨이브 전투 데이터: 새 전투 · 앞마당 무대 · 방어전 배율")
	var logic: DarkBattleLogic = run.dark_defense(enc, 5)
	_check(logic.defense_mode and logic.waves_total() == 3 and logic.later_waves.size() == 2 and logic.kind == "crusade", "새 전투 3웨이브 (남은 2웨이브 대기)")
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.run_to_end(600.0)
	_check(logic.is_over(), "AI 「조심스러운 손」으로 끝까지 돎 (%s · %s · 문 %d)" % [logic.result_title(), logic.time_text(), logic.door_hits])
	var held: int = logic.wave_offset + logic.wave_index + (1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0)
	for i in held:
		run.hunters_battle_done(BattleOutcome.Result.VICTORY)
	run.carried_blood = logic.carried_blood
	var blood: int = run.territory.blood
	var lines: Array[String] = run.finish_hunters()
	_check(run.night_done and not lines.is_empty() and run.carried_blood == 0 and run.territory.blood >= blood, "결과 적용 → 새벽 대기 · 남은 지닌 피는 창고로")
	_check((held == 3) == (run.act_over == ""), "셋 다 막아야 1막이 이어짐 (막은 웨이브 %d → %s)" % [held, "이어짐" if run.act_over == "" else "들킨 영주"])
	# 옛 규칙 (스위치를 끔)에서는 옛 전투 데이터
	DarkBattleLogic.kinds_override = PackedStringArray()
	var old: RunState = _crusade_run()
	old.start_hunters({})
	_check(old.hunters_encounter().dark_kind == "" and old.carried_blood == 0, "스위치를 끄면 옛 전투 그대로")
	DarkBattleLogic.kinds_override = null


func _test_day() -> void:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true}), _data("전사", 5000, 0, {"speed": 0.001})]
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_whisper"])
	var foes: Array[UnitData] = [_man("도둑", 1000, {"speed": 0.001, "faction": "bandit"}), _man("망보는 도둑", 1000, {"speed": 0.001, "faction": "bandit"})]
	enc.enemies = foes
	enc.carried_blood = 5
	enc.stage = "day_yard"
	enc.dark_kind = "day_event"
	enc.no_enrage = true
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	var shade: Vector2 = logic.stage.shade_spots[0]
	_check(logic.is_lit(Vector2(700, 250)) and logic.is_lit(Vector2(100, 450)) and not logic.is_lit(shade) and not logic.is_lit(logic.stage.shade_spots[1]), "낮: 온 무대가 햇빛 · 그늘 안만 어둠")
	var veil: SkillData = DarkLordAi.skill_of(logic, "dh_veil")
	_check(logic.skill_block_reason(veil) != "" and not logic.use_skill(veil) and logic.is_lit(Vector2(700, 250)), "박쥐 장막이 안 통함 (끌 불이 없음)")
	var a: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[0]
	var b: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[1]
	a.pos = Vector2(700, 250)
	b.pos = Vector2(730, 280)
	_check(logic.would_expose(a) and logic.witnesses_for(a).size() == 1, "햇빛 아래에서 낚아채면 드러남 · 같은 햇빛 아래의 사람 적이 봄")
	a.pos = shade
	_check(not logic.would_expose(a) and logic.witnesses_for(a).is_empty(), "그늘 안의 적은 안 드러나고 낚아챔")
	logic.snatch(a)
	_check(logic.carried_blood == 5 + 1 and is_equal_approx(logic.lord_exposed, 0.0), "그늘에서 낚아채면 지닌 피가 참")
	# 런: 그 자리에서 지닌 피를 챙기고, 끝나면 돌려줌. 영주가 쓰러지면 나쁜 결과 (게임 오버 아님)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 6
	run.start()
	run.opening.skip()
	run.prologue = false
	run.territory.blood = 8
	run.territory.battle_event = {"kind": "thief", "enemies": ["bandit"], "level": 1}
	var day_enc: EncounterData = run.make_territory_encounter([])
	_check(day_enc.dark_kind == "day_event" and day_enc.stage == "day_yard" and day_enc.no_enrage and day_enc.carried_blood == 5 and run.territory.blood == 3, "낮 사건 전투: 새 전투 · 낮 무대 · 창고에서 지닌 피 5를 챙김 (8 → 3)")
	var day_logic: DarkBattleLogic = run.dark_battle(day_enc, 3)
	day_logic.start()
	day_logic.carried_blood = 2
	day_logic.get_lord().hp = 0
	day_logic.lord_down = true
	day_logic._check_over()
	var lines: Array[String] = run.finish_day_battle(day_logic)
	_check(day_logic.get_result() == BattleOutcome.Result.DEFEAT and run.territory.blood == 5 and run.territory.battle_event.is_empty() and not lines.is_empty(), "영주 HP 0 = 사건의 나쁜 결과 (사건이 닫힘 · 남은 지닌 피 2는 창고로 · 게임 오버 아님)")
	run.territory.blood = 2
	run.territory.battle_event = {"kind": "thief", "enemies": ["bandit"], "level": 1}
	var poor: EncounterData = run.make_territory_encounter([])
	_check(poor.carried_blood == 2 and run.territory.blood == 0, "창고 피가 모자라면 있는 만큼만 (2)")
	var win: DarkBattleLogic = run.dark_battle(poor, 3)
	win.ai_policy = DarkTypes.Policy.CAREFUL
	win.start()
	for u in win.stage_units:
		if u.team == E:
			win._damage(u, 99999, null, {})
	win._check_over()
	var blood: int = run.territory.blood
	var won: Array[String] = run.finish_day_battle(win)
	_check(win.get_result() == BattleOutcome.Result.VICTORY and run.territory.battle_event.is_empty() and run.territory.blood >= blood + win.carried_blood, "이기면 사건 해결 · 전리품과 남은 지닌 피가 창고로 (%s)" % (won[0] if not won.is_empty() else ""))
