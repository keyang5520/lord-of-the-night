extends SceneTree
## 동료 구출 「거미줄에 걸린 칼」 (C-259, 브란): 순서 (대사 → 거미 셋 → 풀려남 → 약속 → 끌어내기 → 한 획 → 거미 둘 → 끝) · 스킬은 한 번만 · 지는 길 · 다른 전투는 그대로.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_rescue_brann.gd

const BATTLE: String = "res://data/encounters/dark/rescue_brann.tres"
const E := BattleUnit.Team.ENEMY
var _failures: int = 0


func _init() -> void:
	_order()
	_first_stroke()
	_many()
	_lose()
	_same_skill()
	_pull_in_dark()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _battle(seed_value: int = 5) -> DarkBattleLogic:
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(load(BATTLE))
	logic.rng.seed = seed_value
	return logic


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E and u.on_stage())


func _kill_all(logic: DarkBattleLogic) -> void:
	for foe: DarkUnit in _foes(logic):
		foe.hp = 0
		logic._knock_out(foe)


## 화면처럼: 멈춘 줄은 직접 넘기며 진행
func _order() -> void:
	print("[순서]")
	var logic: DarkBattleLogic = _battle()
	var run: DarkRescueRunner = logic.beats
	var log: Array[String] = []
	run.beat.connect(func(id: String, row: Dictionary) -> void: log.append(id if id != "talk" else "talk:" + String(row.who)))
	logic.start()
	var bran: DarkUnit = run.find("브란")
	_check(run.held.get("do", "") == "talk" and run.held.who == "브란" and _foes(logic).is_empty(), "앞 대사부터, 거미는 아직 없음")
	_check(not bran.on_stage() and logic.lord_skills.size() == 4, "브란은 매달려 있음 · 스킬 네 칸")
	run.go_on()
	run.go_on()
	_check(run.held.is_empty() and _foes(logic).size() == 1, "대사가 끝나면 첫 거미")
	var spider: DarkUnit = _foes(logic)[0]
	_check(logic.in_web(spider.pos) and logic.snatch_block_reason(spider) != "", "거미줄 안에서는 손이 안 닿음")
	for i in 120:
		logic.step()
	var out: Array = _foes(logic).filter(func(u: DarkUnit) -> bool: return not logic.in_web(u.pos))
	_check(logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E).size() == 3 and not out.is_empty(), "거미 셋이 차례로, 거미줄 밖으로 내려옴")
	_kill_all(logic)
	_check(not logic._check_over(), "셋을 다 잡아도 아직 안 끝남")
	for i in 7:
		logic.step()
	_check(bran.on_stage() and run.held.get("do", "") == "talk", "고치에서 풀려나 말함")
	while run.held.get("do", "") == "talk":
		run.go_on()
	_check(run.held.get("do", "") == "oath" and logic.lord_skills.size() == 5 and logic.lord_skills[4].id == "dh_stroke", "약속 뒤에 한 획이 다섯째 칸으로")
	run.go_on()
	_check(_foes(logic).size() == 4 and _foes(logic).all(func(u: DarkUnit) -> bool: return logic.in_web(u.pos)), "거미 넷이 거미줄 안에")
	var guard: int = 0
	while run.held.is_empty() and guard < 200:
		logic.step()
		guard += 1
	_check(run.learning == "dh_stroke" and guard < 100, "끌어낸 뒤 한 획을 배움 (%.1f초)" % (guard * 0.1))
	_check(_foes(logic).filter(func(u: DarkUnit) -> bool: return not logic.in_web(u.pos)).size() >= 3, "그때 셋 이상이 거미줄 밖")
	_check(logic.skill_block_reason(logic.lord_skills[0]) != "" and logic.snatch_block_reason(_foes(logic)[0]) != "", "배우는 동안은 한 획만")
	_check(logic.skill_block_reason(logic.lord_skills[4]) == "", "한 획은 바로 쓸 수 있음")
	run.learning = ""
	run.go_on()
	_kill_all(logic)
	guard = 0
	while not logic.is_over() and guard < 600:
		logic.step()
		_kill_all(logic)
		guard += 1
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and run.ended, "마지막 대사까지 끝나면 이김")
	_check(log.count("oath") == 1 and log.count("free") == 1 and log.count("learn") == 1 and log.find("free") < log.find("oath") and log.find("oath") < log.find("learn"), "풀려남 → 약속 → 배우기, 한 번씩")


## 처음 한 획: 거저 쓰고 (피가 0이어도 됨) 안내대로 그으면 끌려 나온 거미가 쓰러짐
func _first_stroke() -> void:
	print("[첫 한 획]")
	for blood: int in [0, 8]:
		var logic: DarkBattleLogic = _battle(blood + 1)
		var run: DarkRescueRunner = logic.beats
		var guard: int = 0
		while run.learning == "" and guard < 3000:
			if run.held.is_empty():
				logic.step()
				if run.freed.is_empty():
					_kill_all(logic)
			elif run.held["do"] != "learn":
				run.go_on()
			if run.freed.size() > 0 and run.learning == "":
				logic.carried_blood = blood
			guard += 1
		logic.carried_blood = blood if blood > 0 else logic.carried_blood
		var before: int = _foes(logic).size()
		var spots: Array = _foes(logic).map(func(u: DarkUnit) -> Vector2: return u.pos)
		var best: int = 0
		var line: Array = []
		for a: Vector2 in spots:
			for b: Vector2 in spots:
				if a != b:
					var way: Vector2 = (b - a).normalized()
					var hits: int = (logic.stroke_preview(a - way * 60.0, b + way * 60.0).hits as Array).size()
					if hits > best:
						best = hits
						line = [a - way * 60.0, b + way * 60.0]
		var stroke: SkillData = logic.lord_skills[4]
		_check(best >= 2 and logic.use_skill(stroke, null, line[0], line[1]), "피 %d: 한 획을 그음 (선 하나에 %d)" % [blood, best])
		_check(_foes(logic).size() == before - best, "닿은 거미는 한 번에 쓰러짐 (%d → %d)" % [before, _foes(logic).size()])
		_check(logic.carried_blood >= blood and run.held.is_empty(), "처음 한 번은 피가 안 듦 (%d → %d)" % [blood, logic.carried_blood])


## 화면 없이 「조심스러운 손」으로 끝까지: 늘 끝나고, 이기면 약속 · 스킬이 꼭 한 번
func _many() -> void:
	print("[씨앗 12가지]")
	var wins: int = 0
	var times: Array[float] = []
	var odd: int = 0
	for s in 12:
		var logic: DarkBattleLogic = _battle(100 + s)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end(300.0)
		if not logic.is_over():
			odd += 1
		if logic.get_result() == BattleOutcome.Result.VICTORY:
			wins += 1
			times.append(logic.time)
			if logic.lord_skills.filter(func(k: SkillData) -> bool: return k.id == "dh_stroke").size() != 1:
				odd += 1
	times.sort()
	print("       이김 %d / 12 · 걸린 초 %s" % [wins, str(times.map(func(t: float) -> int: return roundi(t)))])
	_check(odd == 0, "모두 끝나고 스킬은 하나씩")
	_check(wins >= 10, "보통 솜씨로 거의 이김")


## 영주 HP가 0이면 이야기 도중이어도 짐
func _lose() -> void:
	print("[지는 길]")
	var logic: DarkBattleLogic = _battle()
	for i in 80:
		logic.step()
	logic.get_lord().hp = 0
	logic.lord_down = true
	logic.step()
	_check(logic.get_result() == BattleOutcome.Result.DEFEAT and logic.is_routed(), "쫓겨 돌아옴")


## 한 획을 이미 끼고 있으면 다섯째 칸이 안 생김
func _same_skill() -> void:
	print("[이미 있는 스킬]")
	var base: EncounterData = load(BATTLE).duplicate()
	base.party_cards = PackedStringArray(["dh_stroke|dh_whisper", "", ""])
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(base)
	var run: DarkRescueRunner = logic.beats
	var guard: int = 0
	while run.learning == "" and guard < 3000:
		if run.held.is_empty():
			logic.step()
			if run.freed.is_empty():
				_kill_all(logic)
		else:
			run.go_on()
		guard += 1
	_check(logic.lord_skills.size() == 2 and run.learning == "dh_stroke", "스킬 둘 그대로, 배우기는 함")


## 끌어내기 재주: 빛 없는 숲에서도 거미줄 안의 적을 끌어냄
func _pull_in_dark() -> void:
	print("[거미줄에서 끌어내기]")
	var base: EncounterData = load("res://data/encounters/dark/test_party5.tres").duplicate()
	base.stage = "story_brann_1"
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(base)
	logic.start()
	var bran: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.talent == "pull")[0]
	bran.pos = Vector2(440, 250)
	_check(logic.use_role(bran, true), "빛이 없어도 거미줄 안의 적을 끌어냄")
	for foe: DarkUnit in _foes(logic):
		foe.pos = Vector2(300, 100)
		foe.taunt_left = 0.0
		foe.torch_radius = 0.0
	bran.pulling = 0.0
	_check(not logic.use_role(bran, true), "거미줄 밖 어둠 속의 적은 안 끌어냄")
