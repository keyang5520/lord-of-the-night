extends SceneTree
## 새 전투 영주 AI 「조심스러운 손」 (C-203 2-11): 불빛 안을 안 건드리는지 · 목격자를 먼저 잡는지 · 스킬을 언제 쓰는지 +
## 시안 구성으로 40판 승률 (손 안 씀은 느리고 동료가 다침 · 조심스러운 손 75% 위) · 같은 씨앗 = 같은 결과.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_lord_ai.gd

const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)
const ENCOUNTER: String = "res://tests/fixtures/dark_east_camp.tres"
const GAMES: int = 40

var _failures: int = 0


func _init() -> void:
	_run("고르는 순서: 달아나는 목격자 → 어둠 속 HP가 가장 낮은 적 · 불빛 안은 안 건드림", _test_pick)
	_run("스킬: 어둠 속에 아무도 없으면 박쥐 장막 → 속삭임 · 동료 HP 합 40% 아래면 피의 가호", _test_skills)
	_run("다른 정책: 손 안 씀 · 낚아채기만 · 욕심", _test_policies)
	_run("시안 구성 40판 승률 · 같은 씨앗 = 같은 결과", _test_winrate)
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
	d.spawn_jitter = 0.0
	d.attack_start_jitter = 0.0
	d.deal_mult = 1.0  # 고르는 순서를 보는 시험: 배수 없이
	d.lord_hit_mult = 1.0
	d.lord_exposed_sec = 1.5
	d.ai_bless_one_ratio = 0.0
	d.ai_spare_blood = 0
	d.unnoticed_seconds = 0.0  # 적은 걸음이 거의 0이라 제자리 (AI는 적이 알아챈 뒤에만 박쥐 장막을 씀)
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


func _man(unit_name: String, hp: int, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"humanoid": true, "faction": "bandit", "speed": 0.001}
	base.merge(props, true)
	return _data(unit_name, hp, 10, base)


func _logic(enemies: Array, blood: int) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true}), _data("전사", 1000, 0, {"speed": 0.001}), _data("궁수", 1000, 0, {"speed": 0.001})]
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_whisper|dh_bless"])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = blood
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	for u in logic.stage_units:
		if u.team != E:
			u.pos = Vector2(40 + 40 * logic.stage_units.find(u), 470)
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[i]


func _test_pick() -> void:
	var logic := _logic([_man("센 도적", 300), _man("약한 도적", 100), _man("불 곁의 도적", 50), _man("목격자", 300)], 10)
	var strong: DarkUnit = _foe(logic, 0)
	var weak: DarkUnit = _foe(logic, 1)
	var lit: DarkUnit = _foe(logic, 2)
	var runner: DarkUnit = _foe(logic, 3)
	strong.pos = Vector2(200, 150)
	weak.pos = Vector2(200, 250)
	lit.pos = FIRE
	runner.pos = Vector2(300, 100)
	_check(DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and weak.hp == 60 and lit.hp == 50, "어둠 속 적 가운데 HP가 가장 낮은 것 (불빛 안의 더 약한 적은 안 건드림)")
	_check(not DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and logic.snatches == 1, "재사용 중엔 손을 안 씀")
	logic.snatch_cd = 0.0
	runner.fleeing = true
	_check(DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and runner.hp == 300 - 60, "어둠 속에 달아나는 목격자가 있으면 그것 먼저 (HP가 더 높아도)")
	logic.snatch_cd = 0.0
	runner.pos = FIRE + Vector2(0, 60)
	DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL)
	_check(runner.hp == 240 and weak.hp == 20, "목격자가 불빛 안에 있으면 안 건드리고 어둠 속 적을")
	_check(logic.lit_snatches == 0 and logic.carried_blood == 10, "불빛 안은 한 번도 안 낚아챔 · 지닌 피를 안 잃음")


func _test_skills() -> void:
	var logic := _logic([_man("도적", 300), _man("자경단", 200, {"light_role": "torch"}), _man("두목", 500, {"light_role": "boss"})], 10)
	var foe: DarkUnit = _foe(logic, 0)
	var torch: DarkUnit = _foe(logic, 1)
	var boss: DarkUnit = _foe(logic, 2)
	foe.pos = FIRE + Vector2(-40, 0)
	torch.pos = FIRE + Vector2(40, 40)
	boss.pos = FIRE + Vector2(60, -40)
	_check(DarkLordAi.dark_foes(logic).is_empty(), "어둠 속에 아무도 없음")
	_check(DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and not logic.is_lit(FIRE) and logic.carried_blood == 8 and logic.snatches == 0, "→ 박쥐 장막 (불빛 안을 낚아채지 않고)")
	_check(DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and logic.snatches == 1 and logic.lit_snatches == 0, "불이 꺼지면 낚아챔")
	# 박쥐 장막이 재사용 중이고 어둠 속에 아무도 없으면 속삭임
	logic.fires[0].off = false
	logic.snatch_cd = 0.0
	torch.torch_off = 0.0
	logic.carried_blood = 10
	_check(DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) and logic.carried_blood == 7 and torch.lured > 0.0 and foe.lured <= 0.0 and boss.lured <= 0.0, "박쥐 장막이 재사용 중이면 속삭임 (넘어가는 적 가운데 HP가 가장 낮은 자경단에게. 대장 아님)")
	_check(not DarkLordAi.act(logic, DarkTypes.Policy.CAREFUL) or logic.lit_snatches == 0, "둘 다 재사용 중이어도 불빛 안은 안 건드림")
	# 지닌 피가 모자라면 안 씀
	var poor := _logic([_man("도적", 300)], 1)
	_foe(poor, 0).pos = FIRE
	_check(not DarkLordAi.act(poor, DarkTypes.Policy.CAREFUL) and poor.carried_blood == 1, "지닌 피가 모자라면 아무것도 안 함 (불빛 안을 낚아채지도 않음)")
	# 피의 가호
	var hurt := _logic([_man("도적", 300)], 10)
	_foe(hurt, 0).pos = Vector2(200, 150)
	hurt.snatch_cd = 3.0
	for u in hurt.stage_units:
		if u.team != E:
			u.hp = 450
	_check(not DarkLordAi.act(hurt, DarkTypes.Policy.CAREFUL), "동료 HP 합 45%: 피의 가호를 안 씀")
	for u in hurt.stage_units:
		if u.team != E:
			u.hp = 390
	_check(DarkLordAi.act(hurt, DarkTypes.Policy.CAREFUL) and hurt.carried_blood == 7, "동료 HP 합 39%: 피의 가호")
	_check(hurt.stage_units.filter(func(u: DarkUnit) -> bool: return u.team != E).all(func(u: DarkUnit) -> bool: return u.hp == 390 + hurt.dark.bless_heal), "동료 전원 HP + (피의 가호 값)")


func _test_policies() -> void:
	var logic := _logic([_man("어둠 속 도적", 300), _man("불 곁의 도적", 100), _man("곁에서 본 도적", 300)], 10)
	_foe(logic, 0).pos = Vector2(200, 150)
	_foe(logic, 1).pos = FIRE
	_foe(logic, 2).pos = FIRE + Vector2(0, 60)
	_check(not DarkLordAi.act(logic, DarkTypes.Policy.NONE) and logic.snatches == 0, "손 안 씀: 아무것도 안 함")
	_check(DarkLordAi.act(logic, DarkTypes.Policy.SNATCH_ONLY) and _foe(logic, 0).hp == 260, "낚아채기만: 어둠 속 적만")
	logic.snatch_cd = 0.0
	_check(DarkLordAi.act(logic, DarkTypes.Policy.GREEDY) and _foe(logic, 1).hp == 20 and logic.lit_snatches == 1 and logic.lord_exposed > 0.0, "욕심: 불빛 안이어도 HP가 가장 낮은 적 (영주가 드러남)")
	logic.run_for(3.2)
	_check(_foe(logic, 1).fleeing and not _foe(logic, 2).fleeing, "→ 맞고 버틴 그 사람만 달아남 (곁의 사람은 아님)")


func _play(seed_value: int, policy: DarkTypes.Policy) -> DarkBattleLogic:
	var logic := DarkBattleLogic.from_encounter(load(ENCOUNTER))
	logic.rng.seed = seed_value
	logic.ai_policy = policy
	logic.run_to_end()
	return logic


func _signature(logic: DarkBattleLogic) -> String:
	var parts: PackedStringArray = ["%d" % logic.get_result(), "%.1f" % logic.time, "%d" % logic.carried_blood, "%d" % logic.snatches]
	for u in logic.stage_units:
		parts.append("%d" % u.hp)
	return ":".join(parts)


func _test_winrate() -> void:
	var names: Dictionary = {DarkTypes.Policy.NONE: "손 안 씀", DarkTypes.Policy.CAREFUL: "조심스러운 손", DarkTypes.Policy.SNATCH_ONLY: "낚아채기만", DarkTypes.Policy.GREEDY: "욕심"}
	var rates: Dictionary = {}
	var times: Dictionary = {}
	var falls: Dictionary = {}
	var careful_lit: int = 0
	var careful_sigs: PackedStringArray = []
	for policy: DarkTypes.Policy in names:
		var wins: int = 0
		var wipes: int = 0
		var dawns: int = 0
		var seconds: float = 0.0
		var escaped: int = 0
		var blood: int = 0
		var downed: int = 0
		var clean: int = 0
		for seed_value in range(1, GAMES + 1):
			var logic: DarkBattleLogic = _play(seed_value, policy)
			match logic.get_result():
				BattleOutcome.Result.VICTORY:
					wins += 1
				BattleOutcome.Result.DEFEAT:
					wipes += 1
				BattleOutcome.Result.RETREAT:
					dawns += 1
			seconds += logic.time
			escaped += logic.witness_escaped
			blood += logic.carried_blood
			downed += logic.get_injured_companions().size()
			clean += 1 if logic.is_clean() else 0
			if policy == DarkTypes.Policy.CAREFUL:
				careful_lit += logic.lit_snatches
				careful_sigs.append(_signature(logic))
		rates[policy] = 100.0 * wins / GAMES
		times[policy] = seconds / GAMES
		falls[policy] = float(downed) / GAMES
		print("       %s: 승 %d · 패 %d · 철수 %d (승률 %.1f%%) | 평균 %.1f초 · 달아남 %.2f명 · 남은 지닌 피 %.1f · 쓰러진 동료 %.2f명 · 뒤탈 없는 사냥 %d판"
				% [names[policy], wins, wipes, dawns, rates[policy], seconds / GAMES, float(escaped) / GAMES, float(blood) / GAMES, float(downed) / GAMES, clean])
	# 주는 피해 2배 (사용자가 정함) 뒤로는 손을 안 써도 이길 때가 많음. 대신 손을 쓰면 훨씬 빠르고 동료가 안 다침
	_check(times[DarkTypes.Policy.NONE] > times[DarkTypes.Policy.CAREFUL] * 1.5 and falls[DarkTypes.Policy.NONE] > falls[DarkTypes.Policy.CAREFUL] + 0.3, "손을 쓰면 빠르고 동료가 덜 쓰러짐 (%.0f초 → %.0f초 · %.2f명 → %.2f명)" % [times[DarkTypes.Policy.NONE], times[DarkTypes.Policy.CAREFUL], falls[DarkTypes.Policy.NONE], falls[DarkTypes.Policy.CAREFUL]])
	_check(rates[DarkTypes.Policy.CAREFUL] > 75.0, "조심스러운 손 승률 75%% 위 (%.1f%%)" % rates[DarkTypes.Policy.CAREFUL])
	_check(careful_lit < GAMES * 3, "조심스러운 손은 불빛 안을 거의 안 낚아챔 (40판에 %d번)" % careful_lit)
	var same: int = 0
	for seed_value in range(1, GAMES + 1):
		if _signature(_play(seed_value, DarkTypes.Policy.CAREFUL)) == careful_sigs[seed_value - 1]:
			same += 1
	_check(same == GAMES, "같은 씨앗 = 같은 결과 (%d / %d판)" % [same, GAMES])
