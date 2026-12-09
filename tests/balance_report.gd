extends SceneTree
## 밸런스 리포트 (테스트가 아니라 숫자 보기용). 밤별 전투를 단순 AI로 여러 번 돌려 평균을 출력한다.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/balance_report.gd
##
## 반자동 (C-045): 영주는 [자동] 「갈증 유지」, 동료는 자동 AI(균형 성향), 적은 적 AI.
## 사람은 이보다 잘하므로, 이 AI가 "아슬아슬하게 이기는" 정도가 사람에게는 적당히 긴장되는 정도.
## 예상 시간(1배속) = 동료·적 행동 × 0.4초 + 영주 행동 × LORD_SECONDS (사람이 고르는 시간 어림)

const RUNS: int = 40
## 영주 행동 하나에 사람이 쓰는 시간 (어림, 초)
const LORD_SECONDS: float = 2.0
## _fight가 센 행동 수: [영주, 동료·적]
var _counts: Array[int] = [0, 0]
const P := BattleUnit.Team.PLAYER


func _init() -> void:
	print("전투별 (각 %d판, 가득 찬 HP로 시작)" % RUNS)
	print("  전투                                  승률   라운드  남은HP(파티)  영주HP  쓰러진 동료  예상 시간(1배)")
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
	var rounds: int = 0
	var party_hp: float = 0.0
	var lord_hp: float = 0.0
	var downs: int = 0
	var seconds: float = 0.0
	for seed_value in RUNS:
		var logic := BattleLogic.from_encounter(encounter)
		logic.rng.seed = seed_value
		_counts = [0, 0]
		_fight(logic)
		seconds += _counts[0] * LORD_SECONDS + _counts[1] * logic.rules.action_delay
		rounds += logic.round_number
		if logic.get_result() == BattleLogic.Result.VICTORY:
			wins += 1
		var stats: Array = _party_stats(logic)
		party_hp += stats[0]
		lord_hp += stats[1]
		downs += stats[2]
	print("  %-36s %3d%%   %4.1f    %5.0f%%       %4.0f%%     %.1f        %3.0f초" % [encounter.title.left(36), wins * 100 / RUNS, float(rounds) / RUNS,
		party_hp / RUNS * 100, lord_hp / RUNS * 100, float(downs) / RUNS, seconds / RUNS])


## 밤마다 전투를 이어서 (HP 이어짐), 몇 % 확률로 밤을 버티는가
func _report_nights() -> void:
	var plan: RunPlan = load("res://data/run/stage1_run.tres")
	for night in plan.night_count():
		var ids: PackedStringArray = plan.night_encounters[night].split("|", false)
		var survived: int = 0
		var end_hp: float = 0.0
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
				last = logic
				if logic.get_result() != BattleLogic.Result.VICTORY:
					alive = false
					break
				for unit in logic.units:
					if unit.team == P:
						hp[unit.data.id] = unit.hp
			if alive:
				survived += 1
				end_hp += _party_stats(last)[0]
		print("  %d일 밤 (전투 %s): 밤을 버틴 비율 %3d%%, 버텼을 때 남은 파티 HP %3.0f%%" % [plan.night_days[night], ",".join(ids),
			survived * 100 / RUNS, end_hp / maxi(survived, 1) * 100])


func _fight(logic: BattleLogic) -> void:
	var guard: int = 0
	while guard < 400 and logic.next_side():
		guard += 1
		if logic.side == P:
			# 반자동 (C-045): 영주는 [자동] 「갈증 유지」, 동료는 자동. 제압으로 자동이 멈추면 단순 AI로 마저
			var lord: BattleUnit = logic.get_lord()
			if lord != null and lord.is_active():
				while logic.lord_auto_step(lord):
					_counts[0] += 1
				if logic.auto_stop_reason != "":
					logic.auto_stop_reason = ""
					_auto_player_turn(logic, lord)
			logic.end_lord_turn()
			for unit in logic.get_companion_order():
				while unit.is_active() and logic.companion_step(unit):
					_counts[1] += 1
		else:
			for enemy in logic.get_enemy_turn_order():
				while logic.ai_step(enemy):
					_counts[1] += 1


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


func _auto_player_turn(logic: BattleLogic, actor: BattleUnit) -> void:
	# 예고에서 노림받고 HP 50% 미만이면 행동력 1을 남겨 방어
	var guard: bool = logic.get_threat_count(actor) > 0 and actor.hp_ratio() < 0.5
	while actor.ap > (1 if guard else 0) and not logic.is_over():
		var best: SkillData = null
		for skill in actor.get_skills() + [actor.data.basic_attack]:
			if skill.deals_damage() and skill.target != BattleTypes.Target.ALLY_ONE and logic.can_use_skill(actor, skill):
				if best == null or skill.power > best.power:
					best = skill
		if best == null:
			return
		var target: BattleUnit = null
		if best.target == BattleTypes.Target.ENEMY_ONE:
			# HP가 가장 낮은 적부터 끝낸다
			for unit in logic.get_skill_targets(actor, best):
				if target == null or unit.hp < target.hp:
					target = unit
		logic.use_skill(actor, best, target)
	if guard and logic.defend_block_reason(actor) == "":
		logic.defend(actor)
