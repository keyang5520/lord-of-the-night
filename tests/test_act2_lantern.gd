extends SceneTree
## 2막 시험판 「서쪽 등 훔치기」 (docs/changes/act2-battle-trials.md): 떼기 · 들고 걷기 · 내려놓기 · 적이 주워 감 · 안개에 숨기 · 출구에서만 이김 · AI 두 가지로 끝까지.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_lantern.gd

const TRIAL: String = "res://data/encounters/dark/act2_lantern.tres"

var _failures: int = 0


func _init() -> void:
	_test_carry()
	_test_drop()
	_test_throw()
	_test_win()
	_test_ai()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _logic() -> DarkBattleLogic:
	var logic := DarkBattleLogic.from_encounter(load(TRIAL))
	logic.rng.seed = 7
	logic.start()
	logic.carried_blood = 10
	for id: String in logic.skill_cd:
		logic.skill_cd[id] = 0.0
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)


## 모두 멀리 굳혀 두고 하나씩만 시험
func _still(logic: DarkBattleLogic) -> void:
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 600.0
		unit.pos = Vector2(400, 440) if unit.is_ally() else Vector2(860, 60)


func _test_carry() -> void:
	print("[떼고 들고 걷기]")
	var logic := _logic()
	var lamp: GimmickLantern = logic.gimmick
	_still(logic)
	_check(logic.unit_lit(_foes(logic)[0]) or logic.is_lit(lamp.pos), "등 둘레는 밝음")
	lamp.grip(true)
	logic.run_for(1.5)
	lamp.grip(false)
	logic.run_for(0.2)
	_check(lamp.state == GimmickLantern.State.HOME and lamp.progress == 0.0, "덜 누르고 떼면 처음부터")
	lamp.grip(true)
	logic.run_for(2.1)
	_check(lamp.state == GimmickLantern.State.CARRIED, "2초 누르면 떼어 냄")
	var from: float = lamp.pos.x
	logic.run_for(2.0)
	_check(is_equal_approx(from - lamp.pos.x, 80.0) and logic.lord_place() == lamp.pos, "들고 초당 40으로 스스로 걸음")
	var lord: BattleUnit = logic.get_lord()
	var foe: DarkUnit = _foes(logic)[0]
	var hp: int = lord.hp
	foe.frozen = 0.0
	foe.pos = lamp.pos + Vector2(20, 0)
	logic.run_for(4.0)
	_check(lord.hp < hp, "등빛 속의 적이 영주를 침 (−%d)" % (hp - lord.hp))
	hp = lord.hp
	logic.clouds.append({"x": lamp.pos.x, "w": 1.0})
	var mist: SkillData = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_mist")[0]
	logic.use_skill(mist, null, lamp.pos)
	logic.run_for(1.5)
	_check(lord.hp == hp and lamp.state == GimmickLantern.State.CARRIED, "밤안개 속에서는 안 맞고 계속 걸음")
	logic.dark_zones.clear()
	logic.true_form_left = 3.0
	logic.run_for(1.5)
	_check(lord.hp == hp, "본모습 동안 안 맞음")


func _test_drop() -> void:
	print("[내려놓기 · 빼앗기기]")
	var logic := _logic()
	var lamp: GimmickLantern = logic.gimmick
	_still(logic)
	lamp.grip(true)
	logic.run_for(4.0)
	var foe: DarkUnit = _foes(logic)[0]
	foe.pos = Vector2(500, 420)
	var at: Vector2 = lamp.pos
	logic.snatch(foe)
	_check(lamp.state == GimmickLantern.State.DOWN and lamp.pos.is_equal_approx(at), "낚아채면 등을 그 자리에 내려놓음")
	lamp.grip(true)
	logic.run_for(0.6)
	_check(lamp.state == GimmickLantern.State.CARRIED, "바닥의 등은 0.5초에 다시 듦")
	logic.snatch_cd = 0.0
	logic.snatch(foe)
	foe.frozen = 0.0
	foe.fleeing = false
	foe.noticed = true
	logic.lord_exposed = 0.0
	for i in 90:
		logic.step()
		if lamp.state == GimmickLantern.State.STOLEN:
			break
	_check(lamp.state == GimmickLantern.State.STOLEN and lamp.carrier == foe, "오래 두면 적이 주워 듦")
	logic.snatch_cd = 0.0
	logic.snatch(foe)
	_check(lamp.state == GimmickLantern.State.DOWN, "그 적을 낚아채면 떨어뜨림")
	foe.fleeing = false
	foe.frozen = 0.0
	logic.lord_exposed = 0.0
	logic.run_for(16.0)
	_check(lamp.state == GimmickLantern.State.HOME and lamp.returned == 1, "내버려 두면 제자리로 돌아감")
	var wolf: DarkUnit = _foes(logic).filter(func(u: DarkUnit) -> bool: return not u.data.humanoid and u.data.faction != "werewolf")[0]
	_check(not lamp.can_carry(wolf), "손이 없는 짐승은 등을 못 듦")


func _test_throw() -> void:
	print("[내던지기 · 피안개와 함께]")
	var logic := _logic()
	var lamp: GimmickLantern = logic.gimmick
	_still(logic)
	var names: Array = logic.lord_skills.map(func(s: SkillData) -> String: return s.display_name)
	_check(names.has("내던지기") and names.has("피안개"), "내던지기와 피안개를 들고 있음")
	lamp.grip(true)
	logic.run_for(3.0)
	var toss: SkillData = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_tether")[0]
	var mist: SkillData = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_mist")[0]
	var foe: DarkUnit = _foes(logic)[0]
	foe.pos = lamp.pos + Vector2(30, 0)
	_check(logic.use_skill(toss, foe, foe.pos + Vector2(-100, 0)), "든 채로 던질 수 있음")
	logic.run_for(0.8)
	_check(lamp.state == GimmickLantern.State.CARRIED and foe.pos.distance_to(lamp.pos) > lamp.radius(), "던져도 등은 그대로 들고, 적은 등빛 밖으로")
	foe.pos = lamp.pos
	var hp: int = foe.hp
	_check(logic.use_skill(mist, null, lamp.pos) and not logic.is_lit(lamp.pos), "피안개도 등빛을 가림")
	logic.run_for(1.0)
	_check(foe.hp < hp and lamp.state == GimmickLantern.State.CARRIED, "안개 속 적은 닳고 등은 계속 듦")
	logic = _logic()
	lamp = logic.gimmick
	_still(logic)
	foe = _foes(logic)[0]
	foe.frozen = 0.0
	foe.noticed = true
	foe.pos = Vector2(400, 250)
	lamp.pos = Vector2(400, 250)
	lamp.carrier = foe
	lamp.state = GimmickLantern.State.STOLEN
	toss = logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == "dh_tether")[0]
	logic.use_skill(toss, foe, foe.pos + Vector2(60, 0))
	logic.run_for(0.2)
	_check(lamp.state == GimmickLantern.State.DOWN and lamp.pos.x > 300.0, "등을 든 적을 던지면 등을 떨어뜨림")


func _test_win() -> void:
	print("[이기는 조건]")
	var logic := _logic()
	var lamp: GimmickLantern = logic.gimmick
	_still(logic)
	for foe: DarkUnit in _foes(logic):
		foe.hp = 0
	logic.run_for(1.0)
	_check(not logic.is_over(), "다 쓰러뜨리기만 해서는 안 끝남")
	lamp.grip(true)
	logic.run_for(2.1)
	var before: float = logic.time
	for i in 300:
		logic.step()
		if logic.is_over():
			break
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and logic.result_title() == "등을 훔쳐 나왔다", "등을 들고 출구에 닿으면 이김")
	_check(logic.time - before < 7.0, "적이 없으면 빨리 걸음 (%.1f초)" % (logic.time - before))
	logic = _logic()
	_still(logic)
	(logic.gimmick as GimmickLantern).grip(true)
	logic.run_for(25.0)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and logic.foes_left() == 5, "적이 남아 있어도 나가면 이김")
	logic = _logic()
	_still(logic)
	(logic.gimmick as GimmickLantern).patrol_in = 0.1
	logic.run_for(0.3)
	_check(logic.foes_left() == 6, "등을 안 들고 미적대면 순찰이 하나 더 옴")


func _test_ai() -> void:
	print("[AI로 끝까지]")
	for rush: bool in [true, false]:
		var wins: int = 0
		var seconds: float = 0.0
		var hp: float = 0.0
		var left: float = 0.0
		var drops: int = 0
		var ends: Dictionary = {}
		for i in 12:
			var logic := DarkBattleLogic.from_encounter(load(TRIAL))
			logic.rng.seed = 100 + i
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			(logic.gimmick as GimmickLantern).ai_rush = rush
			for n in 6000:
				logic.step()
				if logic.is_over():
					break
			var title: String = logic.result_title()
			ends[title] = int(ends.get(title, 0)) + 1
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time / 12.0
			hp += maxf(logic.get_lord().hp_ratio(), 0.0) / 12.0
			left += logic.foes_left() / 12.0
			drops += (logic.gimmick as GimmickLantern).drops
		print("  -- %s: 승 %d/12 · %.0f초 · 영주 HP %d%% · 남은 적 %.1f · 내려놓음 %d · %s" % ["빨리 나가기" if rush else "다 잡고 나가기", wins, seconds, roundi(hp * 100.0), left, drops, ends])
		_check(wins >= 4, "%s로도 이길 수 있음" % ("빨리 나가기" if rush else "다 잡고 나가기"))
