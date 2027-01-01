extends SceneTree
## 시험판 「도망 막기」 (docs/changes/act2-battle-trials.md): 그림자 목줄 · 검은 울타리의 규칙 · 1막 스킬은 그대로 · 시험판 전투를 AI로 끝까지.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_catch.gd

const TRIAL: String = "res://data/encounters/dark/act2_catch.tres"

var _failures: int = 0


func _init() -> void:
	_test_leash()
	_test_wall()
	_test_act1_same()
	_test_trial()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


## 모두 굳혀 두고 적은 구석에 치움
func _logic(hands: PackedStringArray = PackedStringArray(["leash", "wall"])) -> DarkBattleLogic:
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
		foes[i].pos = Vector2(120 + i * 50, 450)
	return logic


func _foes(logic: DarkBattleLogic) -> Array[DarkUnit]:
	var out: Array[DarkUnit] = []
	out.assign(logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY))
	return out


func _skill(logic: DarkBattleLogic, id: String) -> SkillData:
	return logic.lord_skills.filter(func(s: SkillData) -> bool: return s.id == id)[0]


func _run_away(unit: DarkUnit, at: Vector2) -> void:
	unit.pos = at
	unit.frozen = 0.0
	unit.noticed = true
	unit.fleeing = true


func _test_leash() -> void:
	print("[그림자 목줄]")
	var logic := _logic()
	var f: Array[DarkUnit] = _foes(logic)
	var skill: SkillData = _skill(logic, "a2_leash")
	_check(logic.lord_skills.map(func(s: SkillData) -> String: return s.display_name) == ["그림자 목줄", "검은 울타리", "한 획", "박쥐 장막"], "네 칸: 그림자 목줄 · 검은 울타리 · 한 획 · 박쥐 장막")
	var runner: DarkUnit = f[0]
	var chaser: DarkUnit = f[2]
	_run_away(runner, Vector2(700, 250))
	chaser.pos = Vector2(745, 255)
	var snaps: Array[Vector2] = []
	logic.leash_snapped.connect(func(u: DarkUnit) -> void: snaps.append(u.pos))
	_check(logic.use_skill(skill, runner) and logic.carried_blood == 8 and not logic.unit_lit(runner), "묶음 · 지닌 피 −2 · 묶인 자리는 어둠")
	_check(logic.skill_block_reason(skill, runner) != "", "묶인 적은 또 못 묶음")
	var hp: Array[int] = [runner.hp, chaser.hp]
	for i in 60:
		logic.step()
		if snaps.size() == 1 and runner.fly == Vector2.ZERO:
			break
	_check(snaps.size() == 1 and snaps[0].x > 795.0, "줄 길이만큼 달아나면 튕김 (%s)" % snaps)
	_check(runner.pos.distance_to(Vector2(700, 250)) < 25.0 and runner.frozen > 0.0, "묶인 자리로 돌아와 휘청임 (%s)" % runner.pos.round())
	_check(hp[0] - runner.hp == logic.bump_damage() and hp[1] - chaser.hp == logic.bump_damage(), "돌아오다 부딪히면 둘 다 피해 %d" % logic.bump_damage())
	logic.run_for(logic.dark.leash_seconds)
	_check(snaps.size() >= 2 and not runner.escaped, "풀릴 때까지 되풀이 (%d번)" % snaps.size())
	_check(runner.leash <= 0.0, "6초 뒤 풀림")
	var edge: DarkUnit = f[1]
	_run_away(edge, Vector2(860, 250))
	logic.skill_cd["a2_leash"] = 0.0
	logic.use_skill(skill, edge)
	logic.run_for(logic.dark.leash_seconds - 0.3)
	_check(not edge.escaped and edge.on_stage(), "무대 끝에서 묶어도 못 나감")
	f[3].role = DarkTypes.Role.BOSS
	logic.skill_cd["a2_leash"] = 0.0
	_check(not logic.use_skill(skill, f[3]), "강적은 안 묶임")


func _test_wall() -> void:
	print("[검은 울타리]")
	var logic := _logic()
	var f: Array[DarkUnit] = _foes(logic)
	var skill: SkillData = _skill(logic, "a2_wall")
	_check(not logic.use_skill(skill, null, Vector2(800, 200), Vector2(800, 220)) and logic.carried_blood == 10, "너무 짧으면 안 섬 (피 안 듦)")
	_check(logic.use_skill(skill, null, Vector2(800, 120), Vector2(800, 499)) and logic.carried_blood == 7, "선을 그으면 섬 · 지닌 피 −3")
	_check(is_equal_approx((logic.walls[0].b as Vector2).y, 380.0), "길이는 260까지")
	var runner: DarkUnit = f[0]
	_run_away(runner, Vector2(740, 250))
	var touched: Array[bool] = []
	logic.walled.connect(func(_u: DarkUnit, _way: Vector2, slam: bool) -> void: touched.append(slam))
	logic.run_for(4.0)
	_check(runner.pos.x < 800.0 and touched == [false] and not logic.unit_lit(runner), "달아나던 적이 막히고 한 번 휘청임 · 담 앞은 어둠 (%s)" % runner.pos.round())
	var ally: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	ally.pos = Vector2(780, 300)
	logic._hold_at_wall(ally, Vector2(810, 300))
	_check(ally.pos == Vector2(780, 300), "동료는 지나감")
	var thrown: DarkUnit = f[2]
	thrown.pos = Vector2(700, 180)
	var hp: int = thrown.hp
	touched.clear()
	logic._throw(thrown, Vector2(180, 0))
	logic.run_for(0.5)
	_check(touched == [true] and hp - thrown.hp == logic.bump_damage() and thrown.pos.x < 800.0, "날아와 부딪히면 담 앞에 멈추고 피해 %d (%s)" % [hp - thrown.hp, thrown.pos.round()])
	logic.run_for(1.5)
	_check(logic.walls.is_empty(), "5초 뒤 가라앉음")
	runner.frozen = 0.0
	logic.run_for(4.0)
	_check(runner.escaped, "울타리가 없으면 달아남")


func _test_act1_same() -> void:
	print("[1막 스킬은 그대로]")
	var logic := _logic(PackedStringArray())
	_check(logic.lord_skills.map(func(s: SkillData) -> String: return s.id) == ["dh_snuff", "dh_oath", "dh_stroke", "dh_veil"], "표시가 없는 전투는 불씨 삼키기 · 서약의 잔")


func _test_trial() -> void:
	print("[시험판 전투를 AI로]")
	for hands: PackedStringArray in [PackedStringArray(["leash", "wall"]), PackedStringArray()]:
		var wins: int = 0
		var seconds: float = 0.0
		var gone: int = 0
		var hurt: int = 0
		var used: Dictionary = {}
		for i in 12:
			var encounter: EncounterData = (load(TRIAL) as EncounterData).duplicate()
			encounter.hands = hands
			var logic := DarkBattleLogic.from_encounter(encounter)
			logic.rng.seed = 100 + i
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			logic.skill_used.connect(func(id: String) -> void: used[id] = int(used.get(id, 0)) + 1)
			for n in 6000:
				logic.step()
				if logic.is_over():
					break
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time / 12.0
			gone += logic.witness_escaped + logic.runners_escaped.size()
			hurt += logic.get_injured_companions().size()
		print("  -- %s · AI 12판: 승 %d · 평균 %.0f초 · 달아난 적 %d · 쓰러진 동료 %d · %s" % ["새 스킬" if not hands.is_empty() else "지금 1막", wins, seconds, gone, hurt, used])
		if not hands.is_empty():
			_check(wins >= 6, "AI로도 반은 이김")
