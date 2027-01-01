extends SceneTree
## 2막 시험판 「내던지기」 (docs/changes/act2-battle-trials.md): 당긴 반대쪽으로 날아감 · 부딪힘 · 강적 · 어둠 속 적 · 1막 올가미는 그대로 · 시험판 전투를 AI로 끝까지.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_throw.gd

const TRIAL: String = "res://data/encounters/dark/act2_throw.tres"

var _failures: int = 0


func _init() -> void:
	_test_throw()
	_test_fog()
	_test_act1_same()
	_test_trial()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _logic(hands: PackedStringArray) -> DarkBattleLogic:
	var encounter: EncounterData = (load(TRIAL) as EncounterData).duplicate()
	encounter.hands = hands
	var logic := DarkBattleLogic.from_encounter(encounter)
	logic.rng.seed = 7
	logic.start()
	logic.carried_blood = 10
	for id: String in logic.skill_cd:
		logic.skill_cd[id] = 0.0
	for unit in logic.stage_units:  # 동료의 공격이 피해 셈에 안 섞이게
		if unit.is_ally():
			unit.frozen = 60.0
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)


func _skill(logic: DarkBattleLogic) -> SkillData:
	return logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_tether")[0]


func _test_throw() -> void:
	print("[던지기]")
	var logic := _logic(PackedStringArray(["throw"]))
	var skill: SkillData = _skill(logic)
	var foes: Array = _foes(logic)
	for i in foes.size():  # 멀리 치워 두고, 셋만 한 줄에
		(foes[i] as DarkUnit).pos = Vector2(860, 120 + i * 60)
		(foes[i] as DarkUnit).frozen = 60.0
	var a: DarkUnit = foes[0]
	var b: DarkUnit = foes[1]
	a.pos = Vector2(420, 250)
	b.pos = Vector2(330, 260)
	a.frozen = 0.0
	b.frozen = 0.0
	_check(skill.display_name == "내던지기" and logic.skill_target_kind(skill) == "throw" and logic.needs_target(skill), "시험판에서는 이름도 손동작도 내던지기")
	_check(not logic.use_skill(skill, a, a.pos + Vector2(5, 0)) and logic.carried_blood == 10, "덜 당기면 안 던지고 피도 안 듦")
	var pull: Vector2 = a.pos + Vector2(100, 0)
	var view: Dictionary = logic.throw_preview(a, pull)
	_check((view.end as Vector2).is_equal_approx(Vector2(100, 250)) and view.hits == [b], "미리보기: 오른쪽으로 당기면 왼쪽 320 · 부딪힐 적 하나")
	_check(not logic.unit_lit(a) and logic.skill_block_reason(skill, a) == "", "어둠 속 적도 던질 수 있음")
	_check(logic.use_skill(skill, a, pull) and logic.carried_blood == 8, "던짐 · 지닌 피 −2")
	var a_hp: int = a.hp
	var b_hp: int = b.hp
	logic.run_for(0.6)
	print("  -- 부딪힘 피해 %d · 낚아채기 %d · 적 HP %s" % [logic.bump_damage(), logic.snatch_damage(), foes.map(func(u: DarkUnit) -> int: return u.data.max_hp)])
	_check(a_hp - a.hp == logic.bump_damage() and b_hp - b.hp == logic.bump_damage(), "부딪히면 둘 다 피해 (%d · %d)" % [a_hp - a.hp, b_hp - b.hp])
	_check(a.pos.distance_to(view.end) < 25.0 and a.fly == Vector2.ZERO, "미리 본 자리에 떨어짐 (%s)" % a.pos)
	_check(a.frozen > 0.0 and b.frozen > 0.0, "던져진 적과 부딪힌 적이 휘청")
	_check(logic.lord_exposed <= 0.0, "영주는 안 드러남")
	var boss: DarkUnit = foes[2]
	boss.role = DarkTypes.Role.BOSS
	boss.frozen = 0.0
	boss.pos = Vector2(500, 400)
	logic.skill_cd["dh_tether"] = 0.0
	_check(logic.use_skill(skill, boss, Vector2(600, 400)), "강적에게도 씀")
	logic.run_for(0.2)
	_check(boss.pos.distance_to(Vector2(500, 400)) < 12.0 and boss.frozen > 0.0, "강적은 안 날아가고 휘청이기만")
	_test_bumps()
	_test_all_in_path()
	var edge: DarkUnit = foes[3]
	edge.pos = Vector2(40, 250)
	logic.skill_cd["dh_tether"] = 0.0
	logic.use_skill(skill, edge, Vector2(140, 250))
	logic.run_for(0.6)
	_check(edge.pos.x >= logic.dark.margin_side - 0.1 and edge.fly == Vector2.ZERO, "무대 밖으로는 안 나감")


func _test_bumps() -> void:
	var logic := _logic(PackedStringArray(["throw"]))
	var foes: Array = _foes(logic)
	for i in foes.size():
		(foes[i] as DarkUnit).pos = Vector2(860, 120 + i * 60)
		(foes[i] as DarkUnit).frozen = 60.0
	var a: DarkUnit = foes[0]
	var b: DarkUnit = foes[1]
	var boss: DarkUnit = foes[2]
	a.pos = Vector2(420, 250)
	b.pos = Vector2(350, 255)
	boss.pos = Vector2(290, 245)
	boss.role = DarkTypes.Role.BOSS
	b.hp = 1
	var a_hp: int = a.hp
	var boss_hp: int = boss.hp
	var blood: int = logic.carried_blood
	logic.use_skill(_skill(logic), a, a.pos + Vector2(100, 0))
	logic.run_for(0.6)
	_check(not b.on_stage() and boss_hp - boss.hp == logic.bump_damage(), "부딪혀 쓰러뜨릴 수 있고, 강적도 다침")
	_check(a_hp - maxi(a.hp, 0) == mini(logic.bump_damage() * 2, a_hp), "둘에게 부딪히면 던져진 적은 두 번 치 피해")
	_check(logic.carried_blood == blood - 2, "부딪혀 쓰러뜨려도 지닌 피는 안 참")
	a.hp = 1  # 던져진 적이 떨어지며 쓰러지는 경우
	a.pos = Vector2(420, 250)
	boss.pos = Vector2(350, 250)
	logic.skill_cd["dh_tether"] = 0.0
	logic.use_skill(_skill(logic), a, a.pos + Vector2(100, 0))
	logic.run_for(0.6)
	_check(not a.on_stage() and a.fly == Vector2.ZERO, "던져진 적도 떨어지며 쓰러질 수 있음")


## 길에 있는 적은 가장 가까운 하나가 아니라 모두
func _test_all_in_path() -> void:
	var logic := _logic(PackedStringArray(["throw"]))
	var foes: Array = _foes(logic)
	var hp: Array = []
	for i in foes.size():
		(foes[i] as DarkUnit).frozen = 60.0
		(foes[i] as DarkUnit).pos = Vector2(420 - i * 32, 250 + (i % 2) * 20)
		hp.append((foes[i] as DarkUnit).hp)
	(foes[5] as DarkUnit).pos = Vector2(420, 400)  # 하나만 길 밖
	var counts: Array[int] = []
	logic.bumped.connect(func(_o: DarkUnit, _w: Vector2, count: int) -> void: counts.append(count))
	logic.use_skill(_skill(logic), foes[0], (foes[0] as DarkUnit).pos + Vector2(100, 0))
	logic.run_for(0.6)
	_check(counts == [1, 2, 3, 4], "길에 있는 넷 모두 부딪힘 (%s)" % [counts])
	_check(range(1, 5).all(func(i: int) -> bool: return hp[i] - foes[i].hp == logic.bump_damage()) and foes[5].hp == hp[5], "넷 모두 피해, 길 밖은 그대로")


func _test_fog() -> void:
	print("[피안개]")
	var logic := _logic(PackedStringArray(["throw", "fog"]))
	var foes: Array = _foes(logic)
	for i in foes.size():
		(foes[i] as DarkUnit).pos = Vector2(860, 120 + i * 60)
		(foes[i] as DarkUnit).frozen = 60.0
	var mist: SkillData = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_mist")[0]
	var ally: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	var fog := Vector2(300, 250)
	var a: DarkUnit = foes[0]
	var b: DarkUnit = foes[1]
	a.pos = Vector2(620, 250)
	b.pos = Vector2(320, 260)
	ally.pos = Vector2(260, 260)
	var ally_hp: int = ally.hp
	var b_hp: int = b.hp
	_check(mist.display_name == "피안개" and logic.use_skill(mist, null, fog) and logic.in_fog(fog) and not logic.unit_lit(b), "피안개를 깔면 그 자리는 어둠")
	logic.run_for(2.0)
	_check(b_hp - b.hp == logic.fog_damage() * 2 and ally.hp == ally_hp, "안의 적은 1초마다 피해 %d · 동료는 안 다침" % logic.fog_damage())
	_check(bool(logic.throw_preview(a, a.pos + Vector2(100, 0)).fog), "던지면 피안개에 떨어진다고 미리 보임")
	var a_hp: int = a.hp
	logic.use_skill(_skill(logic), a, a.pos + Vector2(100, 0))
	logic.run_for(2.7)
	_check(a_hp - a.hp == logic.bump_damage() + logic.fog_damage() * (1 + 2 * 2), "피안개로 던져 넣은 적: 부딪힘 + 날며 지날 때 1배 · 떨어진 뒤 2배씩 (%d)" % (a_hp - a.hp))
	b_hp = b.hp
	logic.run_for(1.0)
	_check(b_hp - b.hp == logic.fog_damage(), "부딪히기만 한 적은 그대로 1배")
	logic.run_for(3.0)
	b_hp = b.hp
	logic.run_for(2.0)
	_check(not logic.in_fog(fog) and b.hp == b_hp, "8초 뒤 걷힘")


func _test_act1_same() -> void:
	print("[1막 올가미는 그대로]")
	var logic := _logic(PackedStringArray())
	var skill: SkillData = _skill(logic)
	_check(skill.display_name == "그림자 올가미" and logic.skill_target_kind(skill) == "enemy", "표시가 없는 전투는 그림자 올가미")
	var a: DarkUnit = _foes(logic)[0]
	_check(not logic.fogs and logic.lord_skills.any(func(s: SkillData) -> bool: return s.display_name == "밤안개"), "밤안개도 그대로")
	a.pos = Vector2(100, 400)
	_check(not logic.unit_lit(a) and not logic.use_skill(skill, a), "어둠 속 적에게는 여전히 못 씀")


func _test_trial() -> void:
	print("[시험판 전투를 AI로]")
	var wins: int = 0
	var seconds: float = 0.0
	var hurt: int = 0
	for i in 12:
		var logic := DarkBattleLogic.from_encounter(load(TRIAL))
		logic.rng.seed = 100 + i
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		for n in 6000:
			logic.step()
			if logic.is_over():
				break
		wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
		seconds += logic.time / 12.0
		hurt += logic.get_injured_companions().size()
		if i == 0:
			_check(logic.is_over(), "끝까지 감")
	print("  -- AI 12판: 승 %d · 평균 %.0f초 · 쓰러진 동료 %d" % [wins, seconds, hurt])
	_check(wins >= 6, "AI로도 반은 이김")
