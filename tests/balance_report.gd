extends SceneTree
## 밸런스 리포트 (테스트가 아니라 숫자 보기용). 실시간 전투(C-051)를 헤드리스로 여러 번 돌려 평균을 출력한다.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/balance_report.gd
##
## 영주는 [자동] 「갈증 유지」(제압으로 꺼지면 손으로 제압), 동료는 자동(균형), 적은 적 AI.
## 사람은 이보다 잘하므로, 이 AI가 "아슬아슬하게 이기는" 정도가 사람에게는 적당히 긴장되는 정도.
## 목표 (C-051 1장): 일반 전투 1배속 30~45초 · 보스 90~120초, 승률은 enemies.md 2-2

const RUNS: int = 40
const P := BattleUnit.Team.PLAYER


func _init() -> void:
	print("전투별 (각 %d판, 가득 찬 HP로 시작 · 시간은 1배속 초)" % RUNS)
	print("  전투                                  승률   시간(평균·최소~최대)  남은HP(파티)  영주HP  쓰러진 동료  카드")
	for encounter in _encounters():
		_report(encounter)
	print("")
	print("밤 단위 (HP를 이어서 연속 전투, 카드는 밤별 고정 구성)")
	_report_nights()
	quit(0)


func _encounters() -> Array[EncounterData]:
	var list: Array[EncounterData] = []
	for i in range(1, 11):
		list.append(load("res://data/encounters/stage1_%02d.tres" % i))
	return list


func _report(encounter: EncounterData) -> void:
	var wins: int = 0
	var party_hp: float = 0.0
	var lord_hp: float = 0.0
	var downs: int = 0
	var seconds: float = 0.0
	var shortest: float = 9999.0
	var longest: float = 0.0
	var cards: int = 0
	for seed_value in RUNS:
		var logic := BattleLogic.from_encounter(encounter)
		logic.rng.seed = seed_value
		cards += _fight(logic)
		seconds += logic.time
		shortest = minf(shortest, logic.time)
		longest = maxf(longest, logic.time)
		if logic.get_result() == BattleOutcome.Result.VICTORY:
			wins += 1
		var stats: Array = _party_stats(logic)
		party_hp += stats[0]
		lord_hp += stats[1]
		downs += stats[2]
	print("  %-36s %3d%%   %5.1f초 (%3.0f~%3.0f)     %5.0f%%       %4.0f%%     %.1f        %.1f" % [encounter.title.left(36), wins * 100 / RUNS,
		seconds / RUNS, shortest, longest, party_hp / RUNS * 100, lord_hp / RUNS * 100, float(downs) / RUNS, float(cards) / RUNS])


## 밤마다 전투를 이어서 (HP 이어짐), 몇 % 확률로 밤을 버티는가
func _report_nights() -> void:
	var plan: RunPlan = load("res://data/run/stage1_run.tres")
	for night in plan.night_count():
		var ids: PackedStringArray = plan.night_encounters[night].split("|", false)
		var survived: int = 0
		var end_hp: float = 0.0
		var total_time: float = 0.0
		for seed_value in RUNS:
			var hp: Dictionary = {}
			var alive: bool = true
			var last: BattleLogic = null
			for id in ids:
				var logic := BattleLogic.from_encounter(load(plan.encounter_path(id)))
				logic.rng.seed = seed_value * 31 + int(id)
				for unit in logic.units:
					if unit.team == P and hp.has(unit.data.id):
						unit.hp = hp[unit.data.id]
						if unit.hp <= 0:
							unit.leave_field()
				_fight(logic)
				total_time += logic.time
				last = logic
				if logic.get_result() != BattleOutcome.Result.VICTORY:
					alive = false
					break
				for unit in logic.units:
					if unit.team == P:
						hp[unit.data.id] = unit.hp
			if alive:
				survived += 1
				end_hp += _party_stats(last)[0]
		print("  %d일 밤 (전투 %s): 밤을 버틴 비율 %3d%%, 버텼을 때 남은 파티 HP %3.0f%%, 전투 시간 합 평균 %3.0f초" % [plan.night_days[night], ",".join(ids),
			survived * 100 / RUNS, end_hp / maxi(survived, 1) * 100, total_time / RUNS])


## 끝까지 돌린다. [자동]이 제압 때문에 꺼지면 제압하고 다시 켠다. 영주가 쓴 카드 수를 돌려준다
func _fight(logic: BattleLogic) -> int:
	logic.auto_lord = true
	var cards: int = 0
	var lord: BattleUnit = logic.get_lord()
	var guard: int = 0
	while not logic.is_over() and guard < 9000:
		guard += 1
		var before: Dictionary = lord.cooldowns.duplicate() if lord != null else {}
		logic.step()
		if lord != null:
			for skill: SkillData in lord.cooldowns:
				if not before.has(skill) or lord.cooldowns[skill] > before[skill]:
					cards += 1
		if not logic.auto_lord:
			logic.auto_stop_reason = ""
			for target in logic.get_subdue_targets():
				logic.subdue(target)
			logic.auto_lord = true
	return cards


## [파티 남은 HP 비율, 영주 HP 비율, 쓰러진 동료 수]
func _party_stats(logic: BattleLogic) -> Array:
	var hp: int = 0
	var max_hp: int = 0
	var lord: float = 0.0
	var downs: int = 0
	for unit in logic.units:
		if unit.team != P:
			continue
		hp += maxi(unit.hp, 0)
		max_hp += unit.data.max_hp
		if unit.data.is_lord:
			lord = float(maxi(unit.hp, 0)) / unit.data.max_hp
		elif unit.hp <= 0:
			downs += 1
	return [float(hp) / max_hp, lord, downs]
