extends SceneTree
## 강한 몹의 고유 장치 여덟 (C-260 4 · 5장): 경계 종 · 금화 던지기 · 성문 등 · 기도 · 돌 껍질 · 달빛 · 뼈 · 방패 줄. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_baron_battles.gd

var _failures: int = 0


func _init() -> void:
	_run("켜고 끄기", _test_switch)
	_run("경계 종 (검문소 대장)", _test_bell)
	_run("금화 던지기 (금니 바르그)", _test_coins)
	_run("성문 등 (남작)", _test_lamp)
	_run("성문 등: 하겐 하나만 있을 때 · 못 온 동료의 목소리", _test_lamp_alone)
	_run("남작의 호위가 더 몰려옴", _test_guards)
	_run("기도 · 돌 껍질", _test_pray_shell)
	_run("달빛 · 뼈 · 방패 줄", _test_far)
	_run("AI가 끝까지", _test_ai)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


## boss 하나 + 부하들, 동료 넷 (튼튼하게)
func _battle(foes: String, on: bool = true, mates: String = "h_bram|h_brann|h_kas|h_sera", props: Dictionary = {}) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_unit("영주", 9000, 30, true)]
	for id in mates.split("|", false):
		var mate: UnitData = _unit(String(Vows.NAMES[id]), 9000, 1)
		mate.id = id
		mate.talent = {"h_bram": "trap", "h_brann": "pull", "h_kas": "grab", "h_sera": "torch_shot"}.get(id, "aid")
		party.append(mate)
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_snuff"])
	var list: Array[UnitData] = []
	for id in foes.split("|", false):
		list.append(load("res://data/enemies/%s.tres" % id))
	enc.enemies = list
	enc.carried_blood = 9
	enc.stage = "finale_lamp" if foes.contains("baron") else "plain"
	enc.rules = load("res://data/battle/rules.tres")
	enc.gimmicks = on
	for key: String in props:
		enc.set(key, props[key])
	var d: DarkRules = DarkRules.kept().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.unnoticed_seconds = 0.0
	d.talent_start_ratio = 1.0
	var logic := DarkBattleLogic.from_encounter(enc, null, d)
	logic.rng.seed = 3
	logic.no_dawn = true
	logic.start()
	for unit in logic.stage_units:
		unit.noticed = true
	return logic


func _unit(unit_name: String, hp: int, atk: int, lord: bool = false) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	d.is_lord = lord
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	return d


func _hurt(logic: DarkBattleLogic, unit: DarkUnit, to: float) -> void:
	unit.hp = maxi(roundi(unit.data.max_hp * to), 1)
	logic.step()


func _grab(logic: DarkBattleLogic, unit: DarkUnit) -> bool:
	logic.snatch_cd = 0.0
	return logic.snatch(unit)


func _wait_until(logic: DarkBattleLogic, done: Callable, most: float = 40.0) -> bool:
	for i in int(most / logic.dark.tick):
		if done.call():
			return true
		logic.step()
	return false


func _test_switch() -> void:
	_check(_battle("road_patrol|checkpoint_captain", false).gimmick == null, "끄면 장치 없음 (옛 저장의 전투는 그대로)")
	_check(_battle("road_patrol").gimmick == null, "보통 무리에는 장치가 없음")
	var kinds: Dictionary = {}
	for file in DirAccess.get_files_at("res://data/enemies"):
		var unit: UnitData = load("res://data/enemies/" + file) as UnitData
		if unit != null and unit.gimmick != "":
			kinds[unit.gimmick] = unit.display_name
	_check(kinds.size() == 13, "강한 몹 여덟과 촛불지기 (C-324), 2막의 아스트라 · 오도 · 브론 · 이졸데에 장치 하나씩 %s" % str(kinds))


func _test_bell() -> void:
	var logic: DarkBattleLogic = _battle("road_patrol|checkpoint_captain")
	var g: GimmickBell = logic.gimmick
	_check(logic.lights_at(g.bell).is_empty(), "종은 어둠 속에 걸려 있음")
	var foes: int = g.foes().size()
	_check(_wait_until(logic, func() -> bool: return g.walking), "대장이 종으로 걸어감")
	_check(_grab(logic, g.boss) and not g.walking and g.foes().size() <= foes, "가는 동안 낚아채면 끊김")
	var all: int = logic.stage_units.size()
	_check(_wait_until(logic, func() -> bool: return g.rung == 1) and logic.stage_units.size() == all + 1, "종을 치면 순찰병 하나가 더 옴")
	_check((logic.stage_units.back() as DarkUnit).data.reward_exp == 0, "부른 순찰병은 보상이 없음")
	_hurt(logic, g.boss, 0.49)
	_check(g.broken and g.boss.hunting and g.boss.torch_radius > 0.0, "HP 절반: 종이 깨지고 대장이 횃불을 들고 영주를 찾음")


func _test_coins() -> void:
	var logic: DarkBattleLogic = _battle("bandit|gold_tooth_varg|bandit")
	var g: GimmickCoins = logic.gimmick
	_check(_wait_until(logic, func() -> bool: return g.marked != null), "동료 하나에게 금화를 뿌림")
	var foe: DarkUnit = g._helpers()[0]
	_check(g.target_for(foe, null) == g.marked and g.target_for(g.boss, null) == null, "부하는 모두 그 동료를, 바르그는 아님")
	_check(logic.call_ally(g.marked) == "" and g.marked == null, "이름을 부르면 풀림 (재주를 쓸 데가 없어도)")
	_check(_wait_until(logic, func() -> bool: return g.marked != null) and _grab(logic, g.boss) and g.marked == null, "바르그를 낚아채도 풀림")
	_hurt(logic, g.boss, 0.49)
	_check(g.broke and g._helpers().is_empty(), "HP 절반: 부하가 달아남")
	logic.run_for(12.0)
	_check(logic.get_suspicion() == 0, "돈 떨어진 부하는 목격자로 안 셈")


func _test_lamp() -> void:
	var logic: DarkBattleLogic = _battle("road_patrol|baron|crossbowman", true, "h_bram|h_brann|h_kas|h_sera", {"bond": "h_kas"})
	var g: GimmickLamp = logic.gimmick
	var baron: DarkUnit = g.boss
	var mate: Callable = func(id: String) -> DarkUnit: return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.data.id == id)[0]
	_check(logic.unit_lit(baron) and g.steps == 5, "등이 다섯 칸으로 비춤")
	logic.true_form_left = 9.0
	_check(logic.would_expose(baron), "본모습도 성문 등 안에서는 드러남")
	logic.true_form_left = 0.0
	var veil: SkillData = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_veil")[0]
	_check(logic.skill_block_reason(veil).contains("삼켜지지"), "장막으로 안 꺼짐: %s" % logic.skill_block_reason(veil))
	_check(logic.call_ally(mate.call("h_bram")) == "" and g.steps == 4, "이름을 부르면 한 칸 줄어듦")
	_check(logic.call_block_reason(mate.call("h_bram")) != "" and logic.call_block_reason(mate.call("h_brann")) != "", "동료마다 한 번씩 · 약속과 약속 사이는 잠깐 쉼")
	g._gap = 0.0
	_check(logic.call_block_reason(mate.call("h_brann")) == "", "틈이 지나면 다음 이름")
	_grab(logic, baron)
	_check(not g.taken, "흔들리기 전에는 낚아채도 등을 못 빼앗음")
	_check(logic.call_ally(mate.call("h_kas")) == "" and g.steps == 2 and g.shaking, "사연을 들어 준 동료는 두 칸 · 두 칸 남으면 흔들림")
	_check(g.soften(mate.call("h_kas"), 100, {}) == 35 and g.soften(mate.call("h_bram"), 100, {}) == 100, "그 동료는 받는 피해가 35%")
	_check(_grab(logic, baron) and g.taken and baron.frozen > 0.0, "흔들릴 때 낚아채면 등을 빼앗음")
	_check(not logic.lights().any(func(l: Dictionary) -> bool: return int(l.kind) == DarkTypes.Light.GATE), "성문 등이 꺼짐")
	var hp: int = baron.hp
	logic.damage(baron, 100, null, {})
	_check(hp - baron.hp == 150, "등을 잃은 남작은 피해 1.5배")


func _test_lamp_alone() -> void:
	var logic: DarkBattleLogic = _battle("baron", true, "h_bram", {"absent": PackedStringArray(["h_brann", "h_kas"])})
	var g: GimmickLamp = logic.gimmick
	_check(logic.call_ally(logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]) == "" and g.steps == 4, "하겐의 이름을 부름 (4칸)")
	_hurt(logic, g.boss, 0.74)
	_check(g.kept.has("h_brann") and g.steps == 3, "HP 75%: 못 온 브란의 목소리")
	_hurt(logic, g.boss, 0.49)
	_check(g.kept.has("h_kas") and g.shaking and g.walking, "HP 50%: 카스의 목소리 → 흔들림 · 남작이 걸어옴")
	_check(_grab(logic, g.boss) and g.taken, "하겐 하나로도 등을 빼앗을 수 있음")
	var bare: DarkBattleLogic = _battle("baron", true, "h_bram")
	_hurt(bare, bare.gimmick.boss, 0.24)
	_check((bare.gimmick as GimmickLamp).shaking, "약속이 하나뿐이어도 HP 25%면 흔들림 (막히지 않음)")


func _test_guards() -> void:
	var guards: Dictionary = {"squads": ["bandit|bandit_archer|bandit", "bandit|bandit"], "least": 2, "rest": 1.0}
	var logic: DarkBattleLogic = _battle("baron|bandit|bandit|road_patrol", true, "h_bram|h_brann", {"guards": guards})
	var baron: DarkUnit = logic.gimmick.boss
	var down: Callable = func(n: int) -> void:
		for unit: DarkUnit in logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u != baron and u.on_stage()).slice(0, n):
			logic.damage(unit, 99999, null, {})
	var came: Array = []
	logic.guards_came.connect(func(list: Array[DarkUnit], left: int) -> void: came.append([list.size(), left]))
	_wait_until(logic, func() -> bool: return logic.time > 3.0)
	_check(came.is_empty(), "호위 셋이 서 있으면 안 옴")
	down.call(1)
	_check(_wait_until(logic, func() -> bool: return not came.is_empty()) and came[0] == [3, 1], "둘로 줄면 셋이 더 들어옴 %s" % str(came))
	_check(logic.units.filter(func(u: BattleUnit) -> bool: return u.data.id == "bandit_archer").all(func(u: BattleUnit) -> bool: return u.data.reward_exp == 0 and u.data.reward_blood == 0), "불려 온 호위는 전리품 없음")
	down.call(9)
	_check(not logic.is_over(), "호위가 다 쓰러져도 남작이 서 있으면 안 끝남")
	_check(_wait_until(logic, func() -> bool: return came.size() == 2) and came[1] == [2, 0], "마지막 무리 %s" % str(came))
	logic.damage(baron, 99999, null, {})
	_check(logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage()).all(func(u: DarkUnit) -> bool: return u.fleeing and u.coward_run), "남작이 쓰러지면 남은 호위는 달아남")
	_wait_until(logic, func() -> bool: return logic.is_over())
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and logic.get_suspicion() == 0, "이김 · 달아난 호위는 의심을 안 올림")
	var early: DarkBattleLogic = _battle("baron|bandit|bandit|road_patrol", true, "h_bram|h_brann", {"guards": guards})
	early.damage(early.gimmick.boss, 99999, null, {})
	_wait_until(early, func() -> bool: return early.is_over())
	_check(early.is_over() and early.guard_squads.is_empty(), "남작을 먼저 쓰러뜨리면 더 안 옴")


func _test_pray_shell() -> void:
	var logic: DarkBattleLogic = _battle("silver_monk|axe_prior|silver_monk")
	var g: GimmickPrayer = logic.gimmick
	_check(_wait_until(logic, func() -> bool: return g.monk != null), "수도사가 기도함")
	var hp: int = g.boss.hp
	logic.damage(g.boss, 100, null, {})
	_check(g.boss.hp == hp, "기도하는 동안 단장은 안 다침")
	_check(_grab(logic, g.monk) and g.monk == null, "기도하는 수도사를 낚아채면 끊김")
	_hurt(logic, g.boss, 0.49)
	logic.run_for(3.0)
	_check(g.is_half and not logic.flares.is_empty(), "HP 절반: 빛나는 도끼가 꽂힘")
	logic = _battle("mine_golem")
	var s: GimmickShell = logic.gimmick
	hp = s.boss.hp
	logic.damage(s.boss, 100, null, {})
	_check(hp - s.boss.hp == 50, "돌 껍질: 피해 절반")
	_check(_wait_until(logic, func() -> bool: return s.open_left > 0.0, 60.0), "큰 기술 뒤 등이 열림")
	hp = s.boss.hp
	logic.damage(s.boss, 100, null, {})
	_check(hp - s.boss.hp == 200, "열린 동안 두 배")


func _test_far() -> void:
	var logic: DarkBattleLogic = _battle("moon_wolf")
	var m: GimmickMoonbeam = logic.gimmick
	_check(logic.is_lit(m.spot), "달빛 자리는 밝음")
	m.boss.pos = m.spot + Vector2(5, 0)
	m.boss.hp = m.boss.data.max_hp / 2 + 10
	var hp: int = m.boss.hp
	m.tick(1.0)
	_check(m.boss.hp > hp, "달빛 안에서 상처가 아묾")
	_check(_grab(logic, m.boss) and not m.in_beam(m.boss), "낚아채면 어둠으로 끌려 나옴")
	logic = _battle("skeleton_soldier|bone_abbot|skeleton_soldier" if ResourceLoader.exists("res://data/enemies/skeleton_soldier.tres") else "ghoul|bone_abbot|ghoul")
	var b: GimmickBones = logic.gimmick
	var foe: DarkUnit = b.foes().filter(func(u: DarkUnit) -> bool: return u != b.boss)[0]
	logic.damage(foe, 99999, null, {})
	_check(b.waiting.size() == 1 and _wait_until(logic, func() -> bool: return b.waiting.is_empty(), 8.0), "쓰러진 부하가 다시 일어남")
	var count: int = b.foes().size()
	foe = b.foes().filter(func(u: DarkUnit) -> bool: return u != b.boss)[0]
	foe.hp = 1
	_grab(logic, foe)
	_check(b.waiting.is_empty() and b.foes().size() == count - 1, "낚아채서 끝내면 안 일어남")
	_hurt(logic, b.boss, 0.4)
	logic.damage(b.boss, 99999, null, {})
	_check(b.risen and b.boss.hp > 0, "HP 절반 뒤: 수도원장도 한 번 일어남")
	logic.damage(b.boss, 99999, null, {})
	_check(b.boss.hp <= 0, "두 번은 없음")
	logic = _battle("dwarf_shield|dwarf_commander|dwarf_shield")
	var w: GimmickShieldWall = logic.gimmick
	for unit in w.foes():
		unit.pos = w.boss.pos + Vector2(20, 0) if unit != w.boss else unit.pos
	hp = w.boss.hp
	logic.damage(w.boss, 100, null, {})
	_check(hp - w.boss.hp == 25, "방패 줄: 곁에 부하가 있으면 피해 1/4")
	_hurt(logic, w.boss, 0.49)
	_check(not w.covered(), "HP 절반: 줄을 버림")


func _test_ai() -> void:
	for foes: String in ["road_patrol|checkpoint_captain|road_patrol", "powder_bandit|gold_tooth_varg|bandit_raider", "road_patrol|baron|crossbowman",
			"silver_monk|axe_prior|priest", "ore_beast|mine_golem|ore_beast", "wolf|moon_wolf|were_scout", "ghoul|bone_abbot|wraith", "dwarf_shield|dwarf_commander|dwarf_gunner"]:
		var logic: DarkBattleLogic = _battle(foes)
		for unit in logic.stage_units:
			if unit.is_ally():
				unit.data.attack = 40
		logic.get_lord().data.attack = 60
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end()
		_check(logic.get_result() == BattleOutcome.Result.VICTORY, "%s: AI가 이김 (%s)" % [logic.gimmick.boss.get_display_name(), logic.time_text()])
