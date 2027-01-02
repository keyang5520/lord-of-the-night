extends SceneTree
## 동료 구출 (C-259) 하겐 · 카스 · 세라 · 엘린: 순서 · 되찾은 스킬 한 번 · 그 밤의 장치 (종 · 날아오는 횃불 · 마른 피) · 끝까지 돌리기.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_rescue_more.gd

const E := BattleUnit.Team.ENEMY
const SKILL: Dictionary = {"bram": "dh_stroke", "kas": "dh_veil", "sera": "dh_mist", "elin": "dh_tether"}
const NAMES: Dictionary = {"bram": "하겐", "kas": "카스", "sera": "세라", "elin": "엘린"}
var _failures: int = 0


func _init() -> void:
	for who: String in SKILL:
		_order(who)
		_many(who)
	_bell()
	_flare()
	_dry()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures += 1
	print("  ok   " if cond else "  FAIL ", label)


func _battle(who: String, seed_value: int = 5) -> DarkBattleLogic:
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(load("res://data/encounters/dark/rescue_%s.tres" % who))
	logic.rng.seed = seed_value
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _kill_all(logic: DarkBattleLogic) -> void:
	for foe: DarkUnit in _foes(logic):
		foe.hp = 0
		logic.knock_out(foe)


## 배우는 멈춤까지: 대사는 넘기고, kill이면 약속 전의 적을 바로 치움
func _to_learn(logic: DarkBattleLogic, kill: bool = true) -> void:
	var run: DarkRescueRunner = logic.beats
	logic.start()
	for i in 4000:
		if run.learning != "" or logic.is_over():
			return
		if run.held.is_empty():
			logic.step()
			if kill and run.freed.is_empty():
				_kill_all(logic)
		else:
			run.go_on()


func _order(who: String) -> void:
	print("[%s 순서]" % NAMES[who])
	var logic: DarkBattleLogic = _battle(who)
	var run: DarkRescueRunner = logic.beats
	var log: Array[String] = []
	run.beat.connect(func(id: String, _row: Dictionary) -> void: log.append(id))
	logic.start()
	_check(run.held.get("do", "") == "talk" and not run.find(NAMES[who]).on_stage() and _foes(logic).is_empty(), "대사부터, 동료는 아직 없음")
	_to_learn(logic)
	_check(run.learning == SKILL[who] and run.find(NAMES[who]).on_stage(), "풀려난 뒤 %s을 배움" % SKILL[who])
	_check(logic.lord_skills[-1].id == SKILL[who], "마지막 칸 (%d)" % logic.lord_skills.size())
	_check(logic.skill_block_reason(load("res://data/skills/dh_whisper.tres")) != "", "배우는 동안은 그 스킬만")
	var skill: SkillData = logic.lord_skills[-1]
	var target: DarkUnit = _foes(logic)[0] if who == "elin" else null
	var spot: Vector2 = _foes(logic)[1].pos if who == "sera" else (target.pos + Vector2(200, 0) if target != null else Vector2.INF)
	if who == "bram":
		var line: PackedVector2Array = logic.best_stroke()
		_check((logic.stroke_preview(line[0], line[1]).hits as Array).size() == 3 and logic.use_skill(skill, null, line[0], line[1]) and run.learning == "", "한 획에 늑대 셋")
	else:
		_check((logic.use_skill(skill, target, spot) if spot != Vector2.INF else logic.use_skill(skill, target)) and run.learning == "", "바로 써짐")
	for i in 900:
		if logic.is_over():
			break
		if run.held.is_empty():
			logic.step()
			_kill_all(logic)
		else:
			run.go_on()
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and run.ended, "마지막 대사까지 끝나면 이김")
	_check(log.count("oath") == 1 and log.count("free") == 1 and log.count("learn") == 1 and log.find("free") < log.find("oath"), "풀려남 → 약속 → 배우기, 한 번씩")


func _many(who: String) -> void:
	var wins: int = 0
	var odd: int = 0
	var times: Array[int] = []
	var hurt: int = 0
	for s in 12:
		var logic: DarkBattleLogic = _battle(who, 100 + s)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end(400.0)
		if not logic.is_over() or logic.lord_skills.filter(func(k: SkillData) -> bool: return k.id == SKILL[who]).size() != 1:
			odd += 1
		if logic.get_result() == BattleOutcome.Result.VICTORY:
			wins += 1
			times.append(roundi(logic.time))
			hurt += logic.get_injured_companions().size()
	times.sort()
	print("       이김 %d / 12 · 쓰러진 동료 %d · 걸린 초 %s" % [wins, hurt, str(times)])
	_check(odd == 0 and wins >= 10, "화면 없이도 끝나고 거의 이김")


## 카스: 불이 모두 꺼지고, 마지막 하나가 종으로 달아남. 안 막으면 종에 닿아 의심이 한 번만 오르고, 전투는 이긴 것
func _bell() -> void:
	print("[장막 · 종]")
	var logic: DarkBattleLogic = _battle("kas")
	var run: DarkRescueRunner = logic.beats
	_to_learn(logic)
	_check(_foes(logic).size() == 4 and _foes(logic).all(func(u: DarkUnit) -> bool: return logic.unit_lit(u)), "횃불 든 순찰병 넷이 불빛 속에")
	logic.use_skill(logic.lord_skills[-1])
	logic.step()
	_check(not _foes(logic).any(func(u: DarkUnit) -> bool: return logic.unit_lit(u)), "박쥐 장막: 불이 모두 꺼짐")
	_kill_all(logic)
	for i in 30:
		if _foes(logic).is_empty():
			logic.step()
	_check(_foes(logic).size() == 1 and _foes(logic)[0].fleeing, "마지막 하나가 종 쪽으로")
	for unit in logic.stage_units:
		if unit.is_ally():
			unit.frozen = 999.0
	for i in 200:
		if run.held.is_empty():
			logic.step()
	_check(run.rung and logic.witness_escaped == 1 and logic.get_suspicion() == 4, "종에 닿으면 의심 +4 한 번")
	while not logic.is_over():
		run.go_on()
		logic.step()
	_check(logic.get_result() == BattleOutcome.Result.VICTORY, "그래도 이긴 것")


## 세라: 추적자는 약속 전에 안 쓰러지고, 두 번째 횃불은 공중에서 떨어짐
func _flare() -> void:
	print("[횃불]")
	var logic: DarkBattleLogic = _battle("sera")
	var run: DarkRescueRunner = logic.beats
	logic.start()
	for i in 200:
		if not run.held.is_empty():
			run.go_on()
		logic.step()
		if _foes(logic).any(func(u: DarkUnit) -> bool: return u.role == DarkTypes.Role.TRACKER):
			break
	var tracker: DarkUnit = run.find("empire_scout")
	_check(tracker != null and absf(logic.time - 8.0) < 0.5, "8초에 추적자")
	logic.damage(tracker, 9999, null, {})
	_check(tracker.hp > 0, "약속 전에는 안 쓰러짐")
	logic._tracker_throw(Vector2(400, 200))
	logic.flare_cd = 0.0
	logic._tracker_throw(Vector2(420, 300))
	logic.step()
	_check(run.freed.has("세라") and logic.flares.is_empty(), "두 번째 횃불이 날아올 때 세라가 쏘아 떨굼")
	while run.held.get("do", "") != "learn":
		if run.held.is_empty():
			logic.step()
		else:
			run.go_on()
	logic.damage(tracker, 9999, null, {})
	_check(tracker.hp <= 0, "약속 뒤에는 쓰러짐")


## 엘린: 지닌 피가 3 이하면 구울이 남아 있어도 약속. 풀려나면 지닌 피를 채워 주고 내던지기를 배움
func _dry() -> void:
	print("[마른 피]")
	var logic: DarkBattleLogic = _battle("elin")
	var run: DarkRescueRunner = logic.beats
	logic.start()
	while not run.held.is_empty() or _foes(logic).is_empty():
		if run.held.is_empty():
			logic.step()
		else:
			run.go_on()
	logic.step()
	_check(run.freed.is_empty(), "피가 넉넉하면 아직")
	logic.carried_blood = 3
	logic.step()
	_check(run.freed.has("엘린") and _foes(logic).size() == 3, "피가 3이면 구울 앞에서 약속")
	_to_learn(logic, false)
	_check(logic.carried_blood >= 5, "엘린이 피를 채워 줌 (3 → %d)" % logic.carried_blood)
	var ghoul: DarkUnit = _foes(logic)[0]
	var hp: int = ghoul.hp
	_check(logic.use_skill(logic.lord_skills[-1], ghoul, ghoul.pos + Vector2(200, 0)), "줄지어 선 구울을 던짐")
	logic.run_for(1.0)
	_check(ghoul.hp < hp, "부딪히면 다침 (%d → %d)" % [hp, ghoul.hp])
