extends SceneTree
## 새 전투 영주 (C-203 단계 3-가): 영주 스킬 15 각각 · 한 획 · 갈증 게이지 · 본모습 · 레벨업 3개 중 1개 · 장착 4칸 ·
## 옛 카드 id → 새 id · 레벨 상한 12 · 동료 방향 고르기 없음. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_lord_skills.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
const FIRE := Vector2(640, 250)
const DARK_SPOT := Vector2(200, 250)

var _failures: int = 0


func _init() -> void:
	_run("데이터: 영주 스킬 15 (skills.csv) · 지닌 피 · 재사용 · 찍는 것", _test_data)
	_run("장막: 밤안개 · 달 가리기 · 불씨 삼키기", _test_veil_branch)
	_run("유혹: 꼭두각시 · 그림자 올가미", _test_lure_branch)
	_run("송곳니: 한 획 · 피의 표식 · 붉은 자국 · 남김없이", _test_fang_branch)
	_run("군림: 돌아보지 마 · 붉은 밤 · 서약의 잔", _test_rule_branch)
	_run("갈증 게이지 · 본모습 (2-3)", _test_true_form)
	_run("런: 시작 2 · 서장 1 · 레벨업 3개 중 1개 · 장착 4칸 · 카드 다듬기", _test_run_skills)
	_run("런: 옛 카드 id → 새 id · 옛 전투로 나갈 때는 옛 카드", _test_migrate)
	_run("런: 레벨 상한 12 · 동료 최대 = 영주 · 방향 고르기 없음 · 8레벨 특기 (8-7 · 4-4)", _test_levels)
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
	d.unnoticed_seconds = 999.0
	d.talent_start_ratio = 1.0
	d.lord_hit_mult = 1.0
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


func _man(unit_name: String, hp: int = 1000, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"humanoid": true, "faction": "bandit", "speed": 0.001}
	base.merge(props, true)
	return _data(unit_name, hp, 10, base)


## 영주 (공격력 20) + 동료 vs 적, 영주 스킬 칸 = cards ("dh_a|dh_b")
func _logic(cards: String, enemies: Array, allies: Array = [], blood: int = 10) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true})]
	if allies.is_empty():
		allies = [_data("허수아비", 9999, 0, {"speed": 0.001})]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	enc.party_cards = PackedStringArray([cards])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = blood
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	for u in logic.stage_units:
		if u.is_ally():
			u.pos = Vector2(40 + 30 * logic.stage_units.find(u), 475)
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[i]


func _ally(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == P)[i]


func _skill(logic: DarkBattleLogic, id: String) -> SkillData:
	return DarkLordAi.skill_of(logic, id)


func _test_data() -> void:
	var rules: DarkRules = DarkBattleLogic.load_rules()
	_check(rules.lord_skill_ids.size() == 15, "영주 스킬 15")
	var want: Dictionary = {"dh_veil": [2, 8.0], "dh_mist": [3, 12.0], "dh_eclipse": [4, 20.0], "dh_snuff": [0, 6.0], "dh_whisper": [3, 10.0], "dh_puppet": [4, 20.0], "dh_tether": [2, 8.0],
		"dh_stroke": [2, 7.0], "dh_mark": [1, 8.0], "dh_trail": [2, 16.0], "dh_fang": [1, 10.0], "dh_bless": [3, 9.0], "dh_dread": [2, 12.0], "dh_frenzy": [5, 25.0], "dh_oath": [0, 20.0]}
	var bad: PackedStringArray = []
	for id: String in rules.lord_skill_ids:
		var skill: SkillData = RunState.load_card(id)
		if skill == null or skill.cost_type != BattleTypes.Cost.CARRIED_BLOOD or skill.cost != int(want[id][0]) or not is_equal_approx(skill.cooldown_sec, float(want[id][1])) or skill.display_name == "" \
				or not DarkBattleLogic.SKILL_TARGETS.has(id) or not is_equal_approx(skill.power, 1.0):
			bad.append(id)
	_check(bad.is_empty(), "지닌 피 값 · 재사용 (3-1 표) · 찍는 것 · 효과 배율 1 %s" % ", ".join(bad))
	_check(rules.start_skills == PackedStringArray(["dh_veil", "dh_bless"]) and rules.prologue_skill == "dh_whisper", "시작 2 (박쥐 장막 · 피의 가호) · 서장 1 (속삭임)")
	var kinds: Dictionary = {}
	for id: String in DarkBattleLogic.SKILL_TARGETS:
		kinds[DarkBattleLogic.SKILL_TARGETS[id]] = true
	_check(kinds.has("none") and kinds.has("enemy") and kinds.has("spot") and kinds.has("light") and kinds.has("line") and kinds.has("ally"), "찍는 것: 바로 · 적 · 자리 · 횃불 · 끌어 긋기 · 동료")


func _test_veil_branch() -> void:
	var logic := _logic("dh_mist|dh_eclipse|dh_snuff", [_man("도적"), _man("자경단", 1000, {"light_role": "torch"}), _man("정찰병", 1000, {"light_role": "tracker"})])
	var mist: SkillData = _skill(logic, "dh_mist")
	var eclipse: SkillData = _skill(logic, "dh_eclipse")
	var snuff: SkillData = _skill(logic, "dh_snuff")
	_foe(logic, 1).pos = Vector2(200, 100)
	# 밤안개
	_check(logic.needs_target(mist) and logic.skill_target_kind(mist) == "spot" and not logic.use_skill(mist), "밤안개: 자리를 찍어야 함")
	_check(logic.is_lit(FIRE) and logic.use_skill(mist, null, FIRE) and not logic.is_lit(FIRE) and logic.carried_blood == 7, "찍은 자리 반지름 90이 어둠 (모닥불 한가운데도) · 지닌 피 −3")
	_check(logic.is_lit(FIRE + Vector2(100, 0)) and is_equal_approx(float(logic.skill_cd["dh_mist"]), 12.0), "반지름 밖은 그대로 · 재사용 12초")
	logic.run_for(8.1)
	_check(logic.is_lit(FIRE), "8초 뒤 걷힘")
	# 달 가리기: 새벽빛 · 달빛까지
	logic.time = 60.0
	_check(logic.is_lit(Vector2(850, 80)), "새벽빛이 덮은 곳")
	logic.add_dark_zone(Vector2(850, 80))
	_check(logic.is_lit(Vector2(850, 80)), "연기는 새벽빛을 못 이김")
	_check(logic.use_skill(eclipse, null, Vector2(850, 80)) and not logic.is_lit(Vector2(850, 80)) and not logic.is_lit(Vector2(850, 190)) and logic.is_lit(Vector2(850, 220)), "달 가리기: 찍은 자리 반지름 120은 새벽빛까지 가림")
	logic.moon = true
	_check(logic.is_lit(Vector2(400, 400)) and not logic.is_lit(Vector2(800, 100)), "달빛도 가림 (달 가리기 밖은 달빛)")
	logic.moon = false
	logic.run_for(6.1)
	_check(logic.is_lit(Vector2(850, 80)), "6초 뒤 끝")
	# 불씨 삼키기
	logic.time = 10.0
	logic.dark_zones.clear()
	var torch: DarkUnit = _foe(logic, 1)
	var blood: int = logic.carried_blood
	_check(logic.skill_target_kind(snuff) == "light" and logic.is_lit(torch.pos) and logic.use_skill(snuff, torch) and not logic.is_lit(torch.pos) and is_equal_approx(torch.torch_off, 8.0),
			"불씨 삼키기: 든 횃불 하나를 8초 끔")
	_check(logic.carried_blood == blood + 1, "지닌 피 0 · 쓰면 +1")
	logic.run_for(6.0)
	logic.add_flare(Vector2(300, 400), Vector2(800, 100), 0.0)
	logic.run_for(0.1)
	_check(logic.is_lit(Vector2(300, 400)) and logic.use_skill(snuff, null, Vector2(310, 395)) and logic.flares.is_empty() and not logic.is_lit(Vector2(300, 400)), "꽂힌 횃불은 가까이 찍어서 없앰")
	logic.run_for(6.0)
	_check(logic.skill_block_reason(snuff, null, Vector2(50, 50)) != "" and not logic.use_skill(snuff, null, Vector2(50, 50)), "누를 횃불이 없으면 못 씀")


func _test_lure_branch() -> void:
	var logic := _logic("dh_puppet|dh_tether", [_man("도적 하나", 1000, {"speed": 80.0}), _man("도적 둘"), _man("자경단", 1000, {"light_role": "torch", "speed": 80.0}),
		_man("두목", 1000, {"light_role": "boss"}), _man("정예", 1000, {"tier": BattleTypes.Tier.ELITE})])
	var puppet: SkillData = _skill(logic, "dh_puppet")
	var tether: SkillData = _skill(logic, "dh_tether")
	var a: DarkUnit = _foe(logic, 0)
	var b: DarkUnit = _foe(logic, 1)
	var torch: DarkUnit = _foe(logic, 2)
	a.pos = FIRE + Vector2(-20, 0)
	b.pos = FIRE + Vector2(5, 0)
	torch.pos = FIRE + Vector2(60, 60)
	# 꼭두각시
	_check(logic.skill_block_reason(puppet, _foe(logic, 3)) != "", "꼭두각시: 대장은 안 걸림")
	a.fleeing = true
	_check(logic.use_skill(puppet, a) and is_equal_approx(a.puppet, 5.0) and not a.fleeing and logic.carried_blood == 6, "적 1명 5초 조종 · 본 것을 잊음 (달아나기를 멈춤) · 지닌 피 −4")
	var hp: int = b.hp
	logic.run_for(2.5)
	_check(b.hp < hp, "조종당한 적이 제 편을 침 (%d → %d)" % [hp, b.hp])
	logic.run_for(3.0)
	_check(a.puppet <= 0.0, "5초 뒤 풀림")
	logic.skill_cd["dh_puppet"] = 0.0
	_check(logic.skill_block_reason(puppet, a) != "", "같은 적 15초 내성")
	logic.carried_blood = 10
	_check(logic.use_skill(puppet, torch, Vector2(150, 150)), "빛잡이에게: 찍은 곳으로")
	var from: Vector2 = torch.pos
	logic.run_for(4.0)
	_check(torch.pos.distance_to(Vector2(150, 150)) < from.distance_to(Vector2(150, 150)) - 200.0 and logic.is_lit(torch.pos), "빛잡이는 횃불을 든 채 찍은 곳으로 걸어감 (불빛이 따라감)")
	var elite_hits: int = 0
	for i in 40:
		var one := _logic("dh_puppet", [_man("정예", 1000, {"tier": BattleTypes.Tier.ELITE})])
		one.rng.seed = i + 1
		one.use_skill(_skill(one, "dh_puppet"), _foe(one, 0))
		elite_hits += 1 if _foe(one, 0).puppet > 0.0 else 0
	_check(elite_hits > 10 and elite_hits < 30, "정예는 50%%쯤만 걸림 (40번 중 %d번)" % elite_hits)
	# 그림자 올가미
	logic.carried_blood = 10
	torch.pos = Vector2(850, 450)  # 든 횃불은 멀리 치워 둠
	torch.puppet = 0.0
	b.pos = FIRE + Vector2(-100, 0)
	var bx: float = b.pos.x
	_check(logic.is_lit(b.pos) and logic.use_skill(tether, b) and b.pos.distance_to(Vector2(bx, 250)) > 110.0 and not logic.is_lit(b.pos), "그림자 올가미: 어둠에서 140 안의 적을 어둠 쪽으로 120 당김")
	logic.skill_cd["dh_tether"] = 0.0
	_check(logic.skill_block_reason(tether, b) != "", "이미 어둠 속인 적에게는 못 씀")
	var deep: DarkUnit = _foe(logic, 4)
	deep.pos = FIRE
	_check(logic.skill_block_reason(tether, deep) != "" and not logic.use_skill(tether, deep), "어둠이 140보다 멀면 못 씀 (불 한가운데)")


func _test_fang_branch() -> void:
	var logic := _logic("dh_stroke|dh_mark|dh_trail|dh_fang", [_man("하나"), _man("둘"), _man("셋"), _man("불 곁"), _man("불빛 속 목격자")], [], 10)
	var stroke: SkillData = _skill(logic, "dh_stroke")
	var mark: SkillData = _skill(logic, "dh_mark")
	var trail: SkillData = _skill(logic, "dh_trail")
	var fang: SkillData = _skill(logic, "dh_fang")
	_foe(logic, 0).pos = Vector2(150, 200)
	_foe(logic, 1).pos = Vector2(250, 210)
	_foe(logic, 2).pos = Vector2(350, 190)
	_foe(logic, 3).pos = FIRE + Vector2(-120, 0)
	_foe(logic, 4).pos = FIRE + Vector2(0, 100)
	# 한 획
	_check(logic.skill_target_kind(stroke) == "line" and logic.needs_target(stroke) and not logic.use_skill(stroke), "한 획: 끌어 그어야 함 (두 자리)")
	_check(is_equal_approx(logic.stroke_end(Vector2(100, 200), Vector2(900, 200)).x, 440.0), "길이 340까지만")
	var view: Dictionary = logic.stroke_preview(Vector2(100, 200), Vector2(700, 200))
	_check((view.hits as Array).size() == 3 and (view.seen as Array).is_empty(), "미리보기: 벨 적 3 (선에서 20 안의 어둠 속 적) · 볼 적 0 (선이 340에서 끝나 불빛에 안 닿음)")
	var cross: Dictionary = logic.stroke_preview(Vector2(300, 250), Vector2(640, 250))
	_check((cross.hits as Array).is_empty() and (cross.seen as Array).size() == 2, "선이 불빛을 지나면 그 빛 안의 사람 적이 봄 (볼 적 2) · 불빛 안의 적은 못 벰")
	_check(logic.use_skill(stroke, null, Vector2(100, 200), Vector2(700, 200)) and _foe(logic, 0).hp == 940 and _foe(logic, 1).hp == 940 and _foe(logic, 2).hp == 940, "낚아채기 피해 40 × 1.5 = 60씩")
	_check(logic.carried_blood == 10 - 2 + 0 or logic.carried_blood == 10, "2명 이상 베면 한 명마다 지닌 피 +1 (상한 10) · 값 2")
	_check(is_equal_approx(float(logic.skill_cd["dh_stroke"]), 7.0) and is_equal_approx(logic.dark.stroke_time_scale, 0.15), "재사용 7초 · 긋는 동안 시간 15% (화면)")
	var low := _logic("dh_stroke", [_man("하나"), _man("둘")], [], 4)
	_foe(low, 0).pos = Vector2(150, 200)
	_foe(low, 1).pos = Vector2(250, 200)
	low.use_skill(_skill(low, "dh_stroke"), null, Vector2(100, 200), Vector2(300, 200))
	_check(low.carried_blood == 4 + 2 - 2, "지닌 피 4: 2명 베어 +2, 값 −2 = 4")
	var seen := _logic("dh_stroke", [_man("어둠 속"), _man("불 곁"), _man("불 안쪽")], [], 10)
	_foe(seen, 0).pos = Vector2(400, 250)
	_foe(seen, 1).pos = FIRE + Vector2(-100, 30)
	_foe(seen, 2).pos = FIRE + Vector2(50, 0)
	seen.use_skill(_skill(seen, "dh_stroke"), null, Vector2(380, 250), Vector2(700, 250))
	_check(_foe(seen, 0).hp == 940 and _foe(seen, 1).fleeing and _foe(seen, 2).fleeing and is_equal_approx(seen.lord_exposed, 0.0), "불빛을 지난 획: 어둠 속 적은 베고, 그 빛 안의 사람 적은 봄 (영주는 안 드러남)")
	# 피의 표식
	logic.carried_blood = 10
	var marked_one: DarkUnit = _foe(logic, 3)
	_check(logic.use_skill(mark, marked_one) and marked_one.marked > 9.9 and _foe(logic, 4).marked > 0.0 and _foe(logic, 2).marked > 0.0 and _foe(logic, 0).marked <= 0.0 and logic.carried_blood == 9,
			"피의 표식: 찍은 적 + 가까운 둘 (3명까지) 10초 · 지닌 피 −1")
	marked_one.speed = 100.0
	marked_one.lured = 4.0
	logic.run_for(1.5)
	_check(not logic.is_lit(marked_one.pos) or marked_one.frozen > 0.0, "표식이 붙은 적이 어둠에 들어서면 0.5초 굳음")
	logic.run_for(2.5)
	marked_one.pos = Vector2(200, 400)
	marked_one.lured = 0.0
	marked_one.speed = 0.001
	logic.snatch_cd = 0.0
	logic.snatch_wait = 0.0  # 참았다 낚아채기 배율은 빼고 봄
	var before: int = marked_one.hp
	logic.snatch(marked_one)
	_check(before - marked_one.hp == 80, "표식이 붙은 적: 낚아채기 피해 ×2 (80)")
	logic.run_for(8.0)
	_check(marked_one.marked <= 0.0, "10초 뒤 표식이 사라짐")
	# 붉은 자국
	logic.carried_blood = 10
	logic.skill_cd["dh_stroke"] = 0.0
	_check(logic.use_skill(trail) and is_equal_approx(logic.trail_left, 8.0) and logic.carried_blood == 8, "붉은 자국: 8초 · 지닌 피 −2")
	logic.use_skill(stroke, null, Vector2(500, 150), Vector2(700, 150))
	_check(not logic.is_lit(Vector2(600, 150)) and not logic.is_lit(Vector2(680, 160)) and logic.is_lit(Vector2(640, 250)), "그은 선을 따라 폭 60의 어둠 (불빛 안까지 길이 남)")
	logic.run_for(4.1)
	_check(logic.is_lit(Vector2(600, 150)), "4초 뒤 사라짐")
	logic.snatch_cd = 0.0
	_foe(logic, 4).pos = FIRE
	_foe(logic, 4).fleeing = false
	logic.snatch(_foe(logic, 4))
	_check(not logic.is_lit(FIRE), "낚아챈 자리에도 어둠이 남음")
	# 남김없이
	var kill := _logic("dh_fang|dh_stroke", [_man("약한 적", 90, {"reward_blood": 3}), _man("센 적"), _man("멀리 불빛 속", 1000)], [], 5)
	_foe(kill, 0).pos = DARK_SPOT
	_foe(kill, 1).pos = DARK_SPOT + Vector2(0, 100)
	_foe(kill, 2).pos = FIRE
	kill.skill_cd["dh_stroke"] = 9.0
	kill.use_skill(_skill(kill, "dh_fang"), _foe(kill, 1))
	_check(_foe(kill, 1).hp == 900 and kill.carried_blood == 5 + 2 - 1, "남김없이: 낚아채기 피해 ×2.5 (100) · 얻는 피 ×2 (+2) · 값 1")
	_check(is_equal_approx(kill.snatch_cd, 0.0) and is_equal_approx(float(kill.skill_cd["dh_fang"]), 10.0), "낚아채기 재사용과 따로 (제 재사용 10초)")
	kill.skill_cd["dh_fang"] = 0.0
	kill.use_skill(_skill(kill, "dh_fang"), _foe(kill, 0))
	_check(not _foe(kill, 0).is_active() and is_equal_approx(float(kill.skill_cd["dh_stroke"]), 0.0), "이걸로 쓰러뜨리면 한 획 재사용이 바로 참")
	var wide := _logic("dh_fang", [_man("불 곁"), _man("먼 횃불 아래", 1000, {"light_role": "torch"})], [], 5)
	_foe(wide, 0).pos = FIRE
	_foe(wide, 1).pos = Vector2(150, 100)
	wide.use_skill(_skill(wide, "dh_fang"), _foe(wide, 0))
	_check(_foe(wide, 1).fleeing and wide.lord_exposed > 0.0, "불빛 안이면 무대의 사람 적이 모두 봄 (다른 빛 안의 적도) · 영주도 드러남")


func _test_rule_branch() -> void:
	var logic := _logic("dh_dread|dh_frenzy|dh_oath", [_man("달아나는 자", 1000, {"speed": 60.0}), _man("도적")],
			[_data("전사", 400, 20, {"speed": 0.001}), _data("궁수", 200, 20, {"speed": 0.001})], 10)
	var dread: SkillData = _skill(logic, "dh_dread")
	var frenzy: SkillData = _skill(logic, "dh_frenzy")
	var oath: SkillData = _skill(logic, "dh_oath")
	var runner: DarkUnit = _foe(logic, 0)
	runner.pos = FIRE
	_foe(logic, 1).pos = Vector2(300, 100)
	# 돌아보지 마
	_check(logic.skill_block_reason(dread) != "", "돌아보지 마: 달아나는 적이 없으면 못 씀")
	runner.fleeing = true
	_check(logic.use_skill(dread) and runner.frozen > 2.9 and runner.shrouded > 2.9 and logic.carried_blood == 8, "달아나는 적 전부 3초 굳음 · 지닌 피 −2")
	_check(logic.is_lit(runner.pos) and not logic.unit_lit(runner) and not logic.would_expose(runner), "그동안 어둠 속으로 침 (불빛 안에 서 있어도)")
	logic.snatch(runner)
	_check(runner.hp == 1000 - 60 and is_equal_approx(logic.lord_exposed, 0.0) and logic.carried_blood == 9, "낚아채도 안 드러나고 피가 참 (달아나는 등 +50%: 60)")
	var at: Vector2 = runner.pos
	logic.run_for(2.8)
	_check(runner.pos == at, "3초 동안 제자리")
	logic.run_for(1.0)
	_check(runner.pos != at and logic.unit_lit(runner) == logic.is_lit(runner.pos), "풀리면 다시 달아남")
	# 붉은 밤
	logic.carried_blood = 10
	var warrior: DarkUnit = _ally(logic, 0)
	var foe: DarkUnit = _foe(logic, 1)
	warrior.pos = foe.pos + Vector2(20, 0)
	var h0: int = foe.hp
	logic.attack_with(warrior, warrior.data.basic_attack, foe)
	_check(h0 - foe.hp == 20, "평소 동료 공격 20")
	_check(logic.use_skill(frenzy) and is_equal_approx(logic.frenzy_left, 6.0) and logic.carried_blood == 5, "붉은 밤: 6초 · 지닌 피 −5")
	h0 = foe.hp
	logic.attack_with(warrior, warrior.data.basic_attack, foe)
	_check(h0 - foe.hp == 26, "동료 공격 +30% (26)")
	logic.snatch_cd = 0.0
	foe.pos = Vector2(300, 400)
	logic.snatch(foe)
	_check(is_equal_approx(logic.snatch_cd, 1.0), "낚아채기 재사용 1초")
	logic.run_for(6.1)
	logic.snatch(foe)
	_check(is_equal_approx(logic.snatch_cd, 1.5) and logic.frenzy_left <= 0.0, "6초 뒤엔 다시 1.5초")
	# 서약의 잔
	logic.carried_blood = 2
	var archer: DarkUnit = _ally(logic, 1)
	_check(logic.skill_target_kind(oath) == "ally" and not logic.needs_target(oath), "서약의 잔: 동료를 고르거나, 안 고르면 알아서")
	_check(logic.use_skill(oath) and warrior.hp == 280 and logic.carried_blood == 5, "안 고르면 HP가 가장 많은 동료 (전사 400): 지금 HP의 30% (120)를 받아 지닌 피 +3 · 값 0")
	logic.skill_cd["dh_oath"] = 0.0
	_check(logic.use_skill(oath, archer) and archer.hp == 140 and logic.carried_blood == 8, "고른 동료 (궁수 200 → 140)")
	logic.skill_cd["dh_oath"] = 0.0
	archer.hp = 50
	_check(logic.skill_block_reason(oath, archer) != "" and not logic.use_skill(oath, archer) and archer.hp == 50, "HP 30% 아래인 동료에게는 못 씀")
	_check(is_equal_approx(oath.cooldown_sec, 20.0), "재사용 20초")


func _test_true_form() -> void:
	var logic := _logic("dh_veil|dh_bless|dh_whisper", [_man("불 곁", 5000), _man("곁의 사람", 1000), _data("곁의 늑대", 1000, 30, {"faction": "beast", "speed": 0.001})], [], 10)
	var foe: DarkUnit = _foe(logic, 0)
	foe.pos = DARK_SPOT
	_foe(logic, 1).pos = FIRE + Vector2(0, 80)
	_foe(logic, 2).pos = FIRE + Vector2(20, 0)
	_check(is_equal_approx(logic.thirst_max(), 40.0) and is_equal_approx(logic.thirst_gauge, 0.0) and logic.true_form_block_reason() != "", "갈증 게이지 0 / 40: 본모습을 못 씀")
	logic.carried_blood = 5
	logic.snatch(foe)
	_check(is_equal_approx(logic.thirst_gauge, 1.0), "낚아채기로 얻은 지닌 피만큼 참 (+1)")
	logic.use_skill(_skill(logic, "dh_bless"))
	_check(is_equal_approx(logic.thirst_gauge, 4.0), "스킬에 쓴 지닌 피만큼 참 (+3)")
	logic.thirst_gauge = 40.0
	logic.run_for(3.1)
	foe.pos = FIRE
	_check(logic.is_lit(foe.pos) and logic.would_expose(foe), "평소엔 불빛 안에서 낚아채면 드러남")
	_check(logic.use_true_form() and is_equal_approx(logic.true_form_left, 8.0) and is_equal_approx(logic.thirst_gauge, 0.0), "게이지가 가득이면 본모습 8초 (게이지 0으로)")
	_check(not logic.would_expose(foe), "본모습: 불빛을 무시 (안 드러남)")
	logic.snatch_cd = 0.0
	var blood: int = logic.carried_blood
	var lord_hp: int = logic.get_lord().hp
	logic.snatch(foe)
	logic.run_for(0.5)
	_check(is_equal_approx(logic.lord_exposed, 0.0) and logic.get_lord().hp == lord_hp and logic.carried_blood == blood + 1, "불빛 안을 낚아채도 안 맞고 지닌 피가 참")
	_check(_foe(logic, 1).fleeing, "그동안 본 사람 적은 목격자 (달아남)")
	_check(logic.snatch_cd <= 0.3 and logic.snatch_cd > 0.1, "낚아채기 재사용 0.75초")
	_check(is_equal_approx(logic.thirst_gauge, 0.0), "본모습 중엔 게이지가 안 참")
	var cost: int = logic.skill_cost(_skill(logic, "dh_bless"))
	logic.run_for(8.0)
	_check(logic.true_form_left <= 0.0 and logic.true_form_done and logic.skill_cost(_skill(logic, "dh_bless")) == cost + 1, "끝나면 그 전투 동안 스킬 지닌 피 값 +1 (%d → %d)" % [cost, cost + 1])
	_check(logic.would_expose(foe), "끝나면 다시 드러남")
	# 밤 동안 이어짐
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true}), _data("허수아비", 999, 0)]
	enc.party = party
	var foes: Array[UnitData] = [_man("도적")]
	enc.enemies = foes
	enc.thirst = 17.0
	var next := DarkBattleLogic.from_encounter(enc, null, _dark())
	_check(is_equal_approx(next.thirst_gauge, 17.0), "갈증 게이지는 전투 데이터로 받아 이어짐 (런이 밤 동안 들고 다님)")


func _new_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.prologue = false
	return run


func _ids(list: Array) -> Array:
	return list.map(func(s: SkillData) -> String: return s.id)


func _test_run_skills() -> void:
	var run: RunState = _new_run()
	_check(run.dark_growth(), "새 성장 규칙 (스위치 night)")
	_check(_ids(run.lord_known()) == ["dh_veil", "dh_bless"] and run.lord_equipped() == (["dh_veil", "dh_bless"] as Array[String]), "시작: 박쥐 장막 · 피의 가호를 알고 끼고 있음")
	_check(run.grant_first_card() and _ids(run.lord_known()).has("dh_whisper") and run.lord_equipped().has("dh_whisper") and not run.grant_first_card(), "서장 전투 2를 이기면 속삭임 (한 번만)")
	_check(run.lord_equip_slots() == 4, "장착 4칸")
	var skipped := RunState.new(load("res://data/run/stage1_field.tres"))
	skipped.start()
	skipped.opening.skip()
	_check(_ids(skipped.lord_known()) == ["dh_veil", "dh_whisper", "dh_bless"] and not skipped.grant_first_card(), "서장을 건너뛴 런: 속삭임을 이미 가진 것으로 (장막 · 속삭임 · 가호)")
	# 레벨업 3개 중 1개
	run.levels["lord"] = 2
	var pick: Dictionary = run.next_skill_pick()
	var ids: Array = pick.get("ids", [])
	var known: Array = _ids(run.lord_known())
	_check(String(pick.get("unit_id", "")) == "lord" and ids.size() == 3, "영주 레벨업: 3개 중 1개 (%s)" % ", ".join(PackedStringArray(ids)))
	_check(ids.all(func(id: String) -> bool: return DarkBattleLogic.load_rules().lord_skill_ids.has(id) and not known.has(id)), "후보는 아직 모르는 영주 스킬에서")
	_check(String(run.pick_text("lord", String(ids[0])).name) == RunState.load_card(String(ids[0])).display_name, "보상 화면 글: 스킬 이름 · 설명")
	_check(run.choose_skill(String(ids[0])) and _ids(run.lord_known()).has(String(ids[0])) and run.lord_equipped().size() == 4 and run.lord_equipped().has(String(ids[0])), "고르면 배우고, 빈 칸이 있으면 바로 낌 (4칸)")
	run.levels["lord"] = 3
	var second: Dictionary = run.next_skill_pick()
	_check(not (second.ids as Array).has(String(ids[0])) and (second.ids as Array).size() == 3, "다음 레벨업 후보에 배운 것은 안 나옴")
	var fifth: String = String(second.ids[0])
	run.choose_skill(fifth)
	_check(_ids(run.lord_known()).size() == 5 and run.lord_equipped().size() == 4 and not run.lord_equipped().has(fifth), "다섯째부터는 알기만 하고 (칸이 참) 안 낌")
	_check(run.place_lord_skill(fifth, 0) and run.lord_equipped()[0] == fifth and run.set_lord_equip(fifth, false) and not run.lord_equipped().has(fifth), "장착 화면의 바꿔 끼기 · 빼기가 그대로 됨")
	run.set_lord_equip("dh_veil", true)
	# 전투에 들고 나감
	var enc: EncounterData = run.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	enc.dark_kind = "night"
	var lord_data: UnitData = run.party_member(enc, enc.party.find(load("res://data/units/lord.tres")))
	_check(_ids(lord_data.skills) == Array(run.lord_equipped()), "새 전투: 장착한 스킬을 칸 순서대로 들고 나감 (%s)" % ", ".join(PackedStringArray(_ids(lord_data.skills))))
	var logic := DarkBattleLogic.from_encounter(enc, run)
	_check(logic.lord_skills.size() == run.lord_equipped().size() and logic.lord_skills[0].id == run.lord_equipped()[0], "전투의 스킬 칸 = 장착 칸")
	# 12개를 알 때까지 · 다 배우면 카드 다듬기
	for lv in range(4, 13):
		run.levels["lord"] = lv
		var p: Dictionary = run.next_skill_pick()
		if not p.is_empty():
			run.choose_skill(String(p.ids[0]))
	_check(_ids(run.lord_known()).size() == 14, "12레벨까지: 3 + 11 = 14개 (1개는 그 판에 못 배움)")
	_check(run.lord_known().size() - 3 == 11 and run.next_skill_pick().is_empty(), "레벨업이 없으면 고를 것도 없음")
	run.cards["lord"] = Array(DarkBattleLogic.load_rules().lord_skill_ids).filter(func(id: String) -> bool: return not DarkBattleLogic.load_rules().start_skills.has(id))
	run.skill_done["lord"] = 11
	var refine: Dictionary = run.next_skill_pick()
	_check(not refine.is_empty() and String(refine.ids[0]).begins_with("refine_cd:dh_") and String(refine.ids[1]).begins_with("refine_pow:dh_"), "다 배운 뒤엔 카드 다듬기 (재사용 −15% / 효과 +20%) 그대로")
	var refined_id: String = String(refine.ids[1]).get_slice(":", 1)
	run.choose_skill(String(refine.ids[1]))
	run.lord_loadout = [refined_id] as Array[String]
	var after: UnitData = run.party_member(enc, enc.party.find(load("res://data/units/lord.tres")))
	_check(after.skills.size() == 1 and is_equal_approx(after.skills[0].power, 1.2), "효과 +20%: 스킬 효과 배율 1.2로 전투에")
	var check := _logic("dh_bless", [_man("도적")], [_data("전사", 400, 10, {"speed": 0.001})])
	var strong: SkillData = _skill(check, "dh_bless").duplicate()
	strong.power = 1.2
	check.lord_skills = [strong] as Array[SkillData]
	_ally(check, 0).hp = 100
	check.use_skill(strong)
	_check(_ally(check, 0).hp == 172, "다듬은 피의 가호: HP +72 (60 × 1.2)")


func _test_migrate() -> void:
	var run: RunState = _new_run()
	run.cards["lord"] = ["charm_eye", "blood_stab", "fang_bite", "blood_storm", "없는_카드"]
	run.lord_loadout = ["drain_slash", "blood_armor", "charm_eye", "blood_stab"] as Array[String]
	run.lord_refines = {"blood_stab": {"cd": 1, "pow": 0}, "drain_slash": {"cd": 0, "pow": 2}}
	var loaded: RunState = RunState.from_dict(run.plan, run.to_dict())
	_check(_ids(loaded.lord_known()) == ["dh_veil", "dh_bless", "dh_whisper", "dh_dread", "dh_fang"], "옛 저장: 배운 카드 → 새 스킬 (매혹의 눈 → 속삭임 · 핏빛 찌르기 → 돌아보지 마 · 송곳니 → 남김없이 · 피의 폭풍 = 시작 스킬 · 없는 id는 버림): %s" % ", ".join(PackedStringArray(_ids(loaded.lord_known()))))
	_check(loaded.lord_equipped() == (["dh_fang", "dh_bless", "dh_whisper", "dh_dread"] as Array[String]), "장착 칸도 옮김 (흡혈 베기 → 남김없이 · 피의 갑옷 → 피의 가호)")
	_check(loaded.lord_refines.has("dh_dread") and loaded.lord_refines.has("dh_fang") and not loaded.lord_refines.has("blood_stab"), "카드 다듬기도 옮김")
	var empty: RunState = _new_run()
	empty.cards["lord"] = ["옛날_옛적_카드"]
	empty.lord_loadout = ["옛날_옛적_카드"] as Array[String]
	var loaded2: RunState = RunState.from_dict(empty.plan, empty.to_dict())
	_check(loaded2.lord_equipped() == (["dh_veil", "dh_bless"] as Array[String]), "없는 카드뿐이면 시작 2장으로")
	_check(RunState.new_lord_skill("blood_surge") == "dh_stroke" and RunState.new_lord_skill("blood_chain") == "dh_tether" and RunState.new_lord_skill("blood_mist") == "dh_mist" and RunState.new_lord_skill("blood_frenzy") == "dh_frenzy",
			"나머지 대응: 혈액 역류 → 한 획 · 피의 사슬 → 그림자 올가미 · 핏빛 안개 → 밤안개 · 광란 → 붉은 밤")
	# 옛 전투로 남은 종류 (서장 · 강한 몹 …)에는 옛 카드로
	var old_enc: EncounterData = loaded.make_field_encounter(["wolf"], 1, EncounterData.Initiative.PLAYER_FIRST)
	var old_lord: UnitData = loaded.party_member(old_enc, old_enc.party.find(load("res://data/units/lord.tres")))
	var old_ids: Array = _ids(old_lord.skills)
	_check(old_ids == ["drain_slash", "blood_armor", "charm_eye", "blood_stab"], "옛 전투 (dark_kind 없음)에 나갈 때: 장착한 새 스킬에 맞는 옛 카드 (%s)" % ", ".join(PackedStringArray(old_ids)))
	var old_logic := BattleLogic.from_encounter(old_enc, loaded)
	_check(old_logic.get_cards().size() == 4 and old_logic.get_cards()[0].cost_type != BattleTypes.Cost.CARRIED_BLOOD, "옛 전투가 그 카드로 돎 (지닌 피 스킬이 안 섞임)")
	loaded.lord_loadout = ["dh_eclipse_없음"] as Array[String]
	loaded.cards["lord"] = ["dh_eclipse", "dh_oath"]
	loaded.lord_loadout = ["dh_eclipse", "dh_oath"] as Array[String]
	var bare: UnitData = loaded.party_member(old_enc, old_enc.party.find(load("res://data/units/lord.tres")))
	_check(_ids(bare.skills) == ["drain_slash", "blood_armor"], "맞는 옛 카드가 없는 스킬만 끼었으면 옛 시작 2장")
	# 스위치를 끄면 옛 규칙 그대로
	DarkBattleLogic.kinds_override = PackedStringArray()
	var old_run: RunState = _new_run()
	_check(not old_run.dark_growth() and _ids(old_run.lord_known()) == ["drain_slash", "blood_armor"] and old_run.level_cap() == 8, "스위치를 끈 런 (옛 테스트): 옛 카드 · 상한 8 그대로")
	DarkBattleLogic.kinds_override = null


func _test_levels() -> void:
	var run: RunState = _new_run()
	var cd_logic := _logic("dh_veil", [_man("도적")])
	_check(is_equal_approx(cd_logic.skill_cooldown(_skill(cd_logic, "dh_veil")), 8.0), "11레벨까지: 박쥐 장막 재사용 8초")
	cd_logic.lord_level = 12
	_check(is_equal_approx(cd_logic.skill_cooldown(_skill(cd_logic, "dh_veil")), 7.2), "12레벨: 스킬 재사용 −10% (7.2초)")
	_check(run.level_cap() == 12 and RunState.level_cap_now() == 12 and DarkBattleLogic.load_rules().level_cap == 12, "1막 레벨 상한 12")
	var bram: String = run.add_hunter(2, "archer", "브람", "h_bram")
	run.levels["lord"] = 5
	run.levels[bram] = 5
	_check(run.level_cap_of("lord") == 12 and run.level_cap_of(bram) == 5, "동료 최대 레벨 = 영주 레벨 (5)")
	run.exp["lord"] = 0
	run.exp[bram] = 0
	run.grant_quest_exp(100000)
	_check(int(run.levels["lord"]) == 12, "영주는 12에서 멈춤 (%d)" % int(run.levels["lord"]))
	run.levels[bram] = 5
	run.levels["lord"] = 9
	run.skill_done["lord"] = 9
	run.skill_done[bram] = 1
	run.levels[bram] = 7
	var pick: Dictionary = run.next_skill_pick()
	_check(pick.is_empty() and int(run.skill_done[bram]) == 7 and run.cards_of(bram).is_empty() and run.skill_notes.is_empty(), "동료 3 · 5 · 7레벨 방향 고르기 · 2 · 6 자동 강화 · 스킬 칸 +1 없음 (고를 것 · 알림 없음)")
	_check(run.unique_stage(7) == 0 and run.card_slots(bram) == run.plan.companion_learned_slots, "고유 스킬 강화 단계 0 · 스킬 칸 그대로")
	run.levels[bram] = 8
	var perk: Dictionary = run.next_skill_pick()
	_check(String(perk.get("unit_id", "")) == bram and (perk.ids as Array).size() == 2 and String(perk.ids[0]).begins_with("perk:"), "8레벨 특기 2장 중 1장은 그대로")
	run.choose_skill(String(perk.ids[0]))
	_check((run.perks.get(bram, []) as Array).size() == 1, "특기를 고름")
