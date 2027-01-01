extends SceneTree
## 2막 시험판 「새 스킬 넷」 (docs/changes/act2-battle-trials.md): 사냥 순서 · 실 끌기의 규칙 · 1막 스킬은 그대로 · 시험판 전투를 AI로 끝까지.
## 내던지기와 피안개는 test_act2_throw.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_skills.gd

const TRIAL: String = "res://data/encounters/dark/act2_skills.tres"

var _failures: int = 0


func _init() -> void:
	_test_order()
	_test_string()
	_test_act1_same()
	_test_trial()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


## 모두 굳혀 두고 적은 왼쪽 어둠에 띄엄띄엄
func _logic(hands: PackedStringArray = PackedStringArray(["throw", "fog", "order", "string"])) -> DarkBattleLogic:
	var encounter: EncounterData = (load(TRIAL) as EncounterData).duplicate()
	encounter.hands = hands
	var logic := DarkBattleLogic.from_encounter(encounter)
	logic.rng.seed = 7
	logic.start()
	for unit in logic.stage_units:
		unit.frozen = 60.0
	var foes: Array[DarkUnit] = _foes(logic)
	for i in foes.size():
		foes[i].hp = 5000
		foes[i].pos = Vector2(400 + (i % 2) * 40, 90 + i * 60)
	return logic


func _foes(logic: DarkBattleLogic) -> Array[DarkUnit]:
	var out: Array[DarkUnit] = []
	out.assign(logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY))
	return out


func _skill(logic: DarkBattleLogic, id: String) -> SkillData:
	return logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == id)[0]


func _order(logic: DarkBattleLogic, picks: Array[DarkUnit]) -> bool:
	logic.skill_cd["dh_mark"] = 0.0
	logic.order_picks = picks.duplicate()
	return logic.use_skill(_skill(logic, "dh_mark"), picks[0])


func _test_order() -> void:
	print("[사냥 순서]")
	var logic := _logic()
	var f: Array[DarkUnit] = _foes(logic)
	for unit in f:
		unit.torch_radius = 0.0
	_check(logic.lord_skills.map(func(s: SkillData) -> String: return s.display_name) == ["내던지기", "피안개", "사냥 순서", "실 끌기"], "네 칸: 내던지기 · 피안개 · 사냥 순서 · 실 끌기")
	var cuts: Array[DarkUnit] = []
	var amounts: Array[float] = []
	var lasts: Array[bool] = []
	logic.snatched.connect(func(unit: DarkUnit, _lit: bool, _killed: bool) -> void:
		cuts.append(unit)
		lasts.append(logic.order_last))
	logic.hit.connect(func(_a: BattleUnit, _v: BattleUnit, amount: int, info: Dictionary) -> void:
		if bool(info.get("snatch", false)):
			amounts.append(snappedf(float(amount) / logic.snatch_damage(), 0.1)))
	_check(_order(logic, [f[2], f[0], f[1]]) and logic.order_queue == [f[2], f[0], f[1]] and logic.carried_blood == 9, "찍은 차례 그대로 걸림 · 지닌 피 −1")
	_check(logic.snatch_block_reason(f[4]) != "" and logic.skill_block_reason(_skill(logic, "dh_tether")) != "", "베는 동안은 다른 손을 못 씀")
	logic.run_for(1.2)
	_check(cuts == [f[2], f[0], f[1]] and lasts == [false, false, true], "손대지 않아도 찍은 차례로 셋을 이어서 벰")
	_check(amounts == [1.0, 1.5, 2.0], "피해 ×1 → ×1.5 → ×2 (%s)" % [amounts])
	_check(logic.carried_blood == 9 and logic.lord_exposed <= 0.0 and logic.order_queue.is_empty(), "안 쓰러뜨리면 피는 안 참 · 어둠 속이면 안 드러남")
	_check(logic.snatch_cd > 0.5, "다 벤 뒤에 손이 돌아오는 시간 (%.1f초)" % logic.snatch_cd)
	cuts.clear()
	amounts.clear()
	_order(logic, [f[0], f[1], f[2]])
	f[0].hp = 0
	f[2].hp = 1
	logic.run_for(1.2)
	_check(cuts == [f[1], f[2]] and amounts == [1.0, 1.5], "남이 먼저 쓰러뜨린 적은 빠지고 번호가 당겨짐")
	_check(not f[2].on_stage() and logic.carried_blood == 8 + logic.dark.snatch_kill_gain, "쓰러뜨리면 지닌 피가 참")
	f[3].pos = logic.fires[0].pos
	_order(logic, [f[1], f[3]])
	logic.run_for(0.8)
	_check(logic.lord_exposed > 0.0, "불빛 속의 적을 넣으면 드러남")


func _test_string() -> void:
	print("[실 끌기]")
	var logic := _logic()
	var f: Array[DarkUnit] = _foes(logic)
	var skill: SkillData = _skill(logic, "dh_puppet")
	var torch: DarkUnit = f[0]
	var left: DarkUnit = f[1]
	torch.pos = Vector2(400, 100)
	left.pos = Vector2(430, 110)
	_check(torch.torch_radius > 0.0 and logic.unit_lit(left), "횃불 든 적 곁의 적은 불빛 속")
	_check(logic.use_skill(skill, torch, torch.pos) and logic.string_unit == torch and logic.carried_blood == 6, "실에 걸림 · 지닌 피 −4")
	logic.string_hand = true
	logic.pull_string(Vector2(150, 100))
	logic.run_for(1.5)
	_check(torch.pos.distance_to(Vector2(150, 100)) < 12.0 and logic.unit_lit(torch) and not logic.unit_lit(left), "끌고 가면 빛도 따라가고 남은 적은 어둠에 (%s)" % torch.pos.round())
	_check(logic.snatch_block_reason(left) != "" and logic.skill_block_reason(_skill(logic, "dh_tether")) != "", "끄는 동안 낚아채기 · 다른 스킬은 못 씀")
	logic.let_string()
	_check(logic.string_unit == null and torch.puppet == 0.0 and logic.snatch_block_reason(left) == "", "놓으면 바로 낚아챌 수 있음")
	_check(logic.skill_block_reason(skill, torch) != "", "같은 적은 바로 다시 못 걺")
	logic.skill_cd["dh_puppet"] = 0.0
	logic.carried_blood = 10
	var puller: DarkUnit = f[3]
	var mate: DarkUnit = f[4]
	puller.pos = Vector2(400, 300)
	puller.frozen = 0.0
	mate.pos = Vector2(250, 300)
	var before: int = mate.hp
	logic.use_skill(skill, puller, puller.pos)
	logic.string_hand = true
	logic.pull_string(Vector2(275, 300))
	logic.run_for(2.0)
	_check(mate.hp < before, "횃불 없는 적은 끌고 간 자리의 제 편을 침 (−%d)" % (before - mate.hp))
	logic.run_for(1.3)
	_check(logic.string_unit == null, "3초가 지나면 저절로 끊김")
	logic.skill_cd["dh_puppet"] = 0.0
	logic.carried_blood = 10
	mate.role = DarkTypes.Role.BOSS
	_check(not logic.use_skill(skill, mate, mate.pos) and logic.carried_blood == 10, "강적은 안 걸리고 피도 안 듦")
	logic.use_skill(skill, left, left.pos)
	logic.string_hand = true
	left.hp = 0
	logic.run_for(0.2)
	_check(logic.string_unit == null and not logic.string_hand, "끌려가던 적이 쓰러지면 끊김")


func _test_act1_same() -> void:
	print("[1막 스킬은 그대로]")
	var logic := _logic(PackedStringArray())
	var mark: SkillData = _skill(logic, "dh_mark")
	var puppet: SkillData = _skill(logic, "dh_puppet")
	_check(mark.display_name == "피의 표식" and puppet.display_name == "꼭두각시" and logic.skill_target_kind(mark) == "enemy" and logic.skill_target_kind(puppet) == "enemy", "표시가 없는 전투는 피의 표식 · 꼭두각시")
	var f: Array[DarkUnit] = _foes(logic)
	logic.use_skill(mark, f[0])
	_check(f.filter(func(u: DarkUnit) -> bool: return u.marked > 0.0).size() == 3 and logic.order_queue.is_empty(), "피의 표식은 셋에게 표식")
	logic.use_skill(puppet, f[0])
	_check(logic.string_unit == null and f[0].puppet > 3.0, "꼭두각시는 5초 조종")


func _test_trial() -> void:
	print("[시험판 전투를 AI로]")
	var wins: int = 0
	var seconds: float = 0.0
	var hurt: int = 0
	var used: Dictionary = {}
	for i in 12:
		var logic := DarkBattleLogic.from_encounter(load(TRIAL))
		logic.rng.seed = 100 + i
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.skill_used.connect(func(id: String) -> void: used[id] = int(used.get(id, 0)) + 1)
		for n in 6000:
			logic.step()
			if logic.is_over():
				break
		wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
		seconds += logic.time / 12.0
		hurt += logic.get_injured_companions().size()
		if i == 0:
			_check(logic.is_over(), "끝까지 감")
	print("  -- AI 12판: 승 %d · 평균 %.0f초 · 쓰러진 동료 %d · 쓴 스킬 %s" % [wins, seconds, hurt, used])
	_check(wins >= 6, "AI로도 반은 이김")
