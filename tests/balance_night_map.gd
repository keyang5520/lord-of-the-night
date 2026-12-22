extends SceneTree
## 서장 1밤 (튜토리얼 밤, C-139 · C-143 · C-146) 전투 리포트. 밤 지도 데이터(frontier.tres tutorial)의 실제 전투를
## 그 밤 실제 파티로 여러 번 돌린다. 목표 (C-146): 전투 4개 모두 반드시 이김 — 「아무것도 안 함」 (매 영주 차례 기본 공격만, [자동] 끔 · 카드 · 아이템 · 표적 · 지휘 없음)과
## 「단순 AI」 ([자동] 켬) 둘 다 100%. 끝날 때 영주 HP 30~60% 정도 (임시, C-004). 서장 적 배율 tmult · 뒷줄 물기 없음 · 장기전 공격력 누적 없음.
## 카드를 쓴 보람 (C-150 · C-151): 「단순 AI」가 「아무것도 안 함」보다 끝 영주 HP 20%p↑ (전투 4개 평균, 걸린 시간은 보여 주기만) — 맨 끝 두 줄
## 100%가 아니면 끝 코드 1.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/balance_night_map.gd
##
## 파티 (C-143): 영주 혼자 → 몰린 사냥꾼 전투는 + 브람 (손님 아군) → 이기면 브람이 동료로 동행 (★2 궁수) → [숨 고르기] (HP 가득) → 송곳니.
## 전투 하나씩은 가득 찬 HP로, 「밤」 줄은 그 밤 전투를 HP를 이어서.

const RUNS: int = 100
const P := BattleUnit.Team.PLAYER
const PLAN: String = "res://data/run/stage1_field.tres"
## 1밤 파티 레벨 (임시 추정)
const LEVEL: int = 1
## 전투 차례 → 그 전투에 있는 사람 ("bram_guest" = 손님 아군 브람, "bram" = 동행 브람 ★2 궁수)
const PARTY: Array = [["lord"], ["lord"], ["lord", "bram_guest"], ["lord", "bram"]]


func _init() -> void:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var rules: FieldRules = load("res://data/field/rules.tres")

	var battles: Array = []  # [그룹, 레벨, 선제, 파티, 자리, 안내 번호, 적 배율 tmult]
	for entry: Dictionary in map.tutorial[1]:
		if not entry.has("battles"):
			continue
		var first: Array = entry.get("enemy_first", [])
		for i in (entry.battles as Array).size():
			var group: String = String(entry.battles[i])
			var elite: bool = Array(group.split("|")).any(func(id: String) -> bool: return (load("res://data/enemies/%s.tres" % id) as UnitData).tier == BattleTypes.Tier.ELITE)
			var enemy_first: bool = elite or (i < first.size() and bool(first[i]))
			battles.append([group, int(entry.get("level", 1)), enemy_first, PARTY[mini(battles.size(), PARTY.size() - 1)], String(entry.site), int((entry.get("lessons", [0]) as Array)[0]), entry.get("tmult", [1.0, 1.0])])
	if map.strong.has("w_t5"):  # 1밤 끝: 잿빛 송곳니 (C-143, 전투 4)
		battles.append([String(map.strong.w_t5.group), int(map.strong.w_t5.level), false, PARTY[PARTY.size() - 1], "w_t5", 4, map.strong.w_t5.get("tmult", [1.0, 1.0])])
	var ok: bool = true
	var avg: Dictionary = {}  # idle → [평균 시간, 평균 끝 영주 HP] (전투 4개 평균)
	for idle: bool in [true, false]:
		print("서장 1밤 전투 · %s (각 %d판 · 목표 100%%)" % ["아무것도 안 함" if idle else "단순 AI", RUNS])
		print("  전투                                        Lv  파티  승률   시간    남은HP(파티)  영주HP  쓰러진 동료")
		var sums: Array = [0.0, 0.0]
		ok = _report_each(battles, rules, idle, sums) and ok
		avg[idle] = [sums[0] / battles.size(), sums[1] / battles.size()]
		ok = _report_chain(battles, rules, idle) and ok
	# C-150 · C-151: 카드를 쓴 보람 — 「단순 AI」가 끝 영주 HP 20%p 이상 높게 (전투 4개 평균). 걸린 시간은 보여 주기만 (목표 없음)
	var cut: float = 1.0 - float(avg[false][0]) / maxf(float(avg[true][0]), 0.01)
	var gain: float = (float(avg[false][1]) - float(avg[true][1])) * 100.0
	print("카드를 쓴 보람 (전투 %d개 평균, 목표 끝 HP 20%%p↑)" % battles.size())
	print("  걸린 시간: 아무것도 안 함 %.1f초 → 단순 AI %.1f초 (%.0f%% 짧음)" % [avg[true][0], avg[false][0], cut * 100.0])
	print("  끝 영주 HP: 아무것도 안 함 %.0f%% → 단순 AI %.0f%% (%+.0f%%p)%s" % [float(avg[true][1]) * 100.0, float(avg[false][1]) * 100.0, gain, "" if gain >= 20.0 else "  ✗"])
	ok = ok and gain >= 20.0
	_report_stalk()
	print("결과: %s" % ("모두 이김 · 카드 보람 맞음" if ok else "진 판 있음 또는 카드 보람 모자람"))
	quit(0 if ok else 1)


## 사냥 접근 (C-165, 보여 주기만 · 서장 밤엔 접근 없음): 정책 「늘 다가가기 3 → 물기」의 들킴 비율.
## 목표 (임시): 목격자 없는 무리 10 ~ 20% · 목격자 있는 무리 돌 없이 50%쯤. 밤 승률 줄은 아직 없음 (C-004)
func _report_stalk() -> void:
	var r: BattleRules = load("res://data/battle/rules.tres")
	var none: Array[BattleUnit] = []
	print("사냥 접근 · 정책 「다가가기 3 → 물기」 들킴 비율 (각 1,000번, 보여 주기만)")
	for row: Array in [["보통 무리", 0, 0.0, false], ["보통 무리 · 돌 먼저", 0, 0.0, true], ["👁 목격자 무리", 1, 0.0, false], ["👁 목격자 무리 · 돌 먼저", 1, 0.0, true],
			["정예 섞임 (시작 %d%%)" % r.stalk_elite_start, 0, float(r.stalk_elite_start), false]]:
		var caught: int = 0
		for i in 1000:
			var s := StalkLogic.new(r, none, int(row[1]), float(row[2]), false, i)
			if bool(row[3]):
				s.stone()
			while not s.over and s.distance > 0:
				s.approach()
			caught += 1 if s.result == "exposed" else 0
		print("  %-24s 들킴 %.0f%%" % [String(row[0]), caught / 10.0])


## 전투 하나씩 (가득 찬 HP). 모두 이겼으면 true
func _report_each(battles: Array, rules: FieldRules, idle: bool, sums: Array) -> bool:
	var ok: bool = true
	for b: Array in battles:
		var wins: int = 0
		var seconds: float = 0.0
		var party_hp: float = 0.0
		var lord_hp: float = 0.0
		var downs: int = 0
		for seed_value in RUNS:
			var logic: BattleLogic = _logic(b, rules, seed_value)
			_fight(logic, idle)
			seconds += logic.time
			if logic.get_result() == BattleOutcome.Result.VICTORY:
				wins += 1
			var stats: Array = _party_stats(logic)
			party_hp += stats[0]
			lord_hp += stats[1]
			downs += stats[2]
		print("  1밤 %-12s %-26s %2d  %d명  %3d%%  %5.1f초     %4.0f%%       %4.0f%%     %.1f%s" % [b[4], String(b[0]).replace("|", "+"), b[1], (b[3] as Array).size(),
			wins * 100 / RUNS, seconds / RUNS, party_hp / RUNS * 100, lord_hp / RUNS * 100, float(downs) / RUNS, "  (적 선제)" if b[2] else ""])
		sums[0] = float(sums[0]) + seconds / RUNS
		sums[1] = float(sums[1]) + lord_hp / RUNS
		ok = ok and wins == RUNS
	return ok


## 서장 전투 설정 (C-146): 적 배율 · 뒷줄 물기 없음 · 장기전 공격력 누적 없음 (NightMapLogic이 서장 동안 넣는 것과 같게)
func _prologue(encounter: EncounterData, b: Array) -> void:
	var tmult: Array = b[6]
	encounter.enemy_hp_mult = float(tmult[0])
	encounter.enemy_atk_mult = float(tmult[1])
	encounter.no_enrage = true
	encounter.back_bite_chance = 0.0


func _logic(b: Array, rules: FieldRules, seed_value: int) -> BattleLogic:
	var run := RunState.new(load(PLAN))
	run.start()
	run.night_index = 0
	var party: Array = []
	var guest: bool = false
	for unit_id: String in b[3]:
		if unit_id == "bram":  # 동행 브람 (C-143): 서장 동안 길드 · 숙소와 상관없이
			party.append(run.add_hunter(2, "archer", "브람", "h_bram"))
		elif unit_id == "bram_guest":  # 몰린 사냥꾼 전투 (C-139): 그 전투 안에서만 아군
			guest = true
			party.append(RunState.GUEST_ID)
		else:
			party.append(unit_id)
	for unit_id: String in party:
		run.levels[unit_id] = LEVEL
	var encounter: EncounterData = run.make_field_encounter(String(b[0]).split("|"), int(b[1]), FieldLogic.Initiative.ENEMY_FIRST if b[2] else FieldLogic.Initiative.PLAYER_FIRST)
	if guest:
		run.add_guest_ally(encounter, "h_bram")
	_prologue(encounter, b)
	var logic := BattleLogic.from_encounter(encounter)
	logic.rng.seed = seed_value
	return logic


## 끝까지 돌린다. idle = 「아무것도 안 함」 = 영주 차례 멈춤 (C-164)에서 **매 차례 기본 공격** ([자동] 끔 · 카드 · 제압 없음, 동료 자동만).
## 아니면 [자동]이 제압 때문에 꺼지면 제압하고 다시 켠다. 영주가 쓴 카드 수를 돌려준다
func _fight(logic: BattleLogic, idle: bool = false) -> int:
	logic.auto_lord = not idle
	logic.turn_stop = idle
	var cards: int = 0
	var lord: BattleUnit = logic.get_lord()
	var guard: int = 0
	while not logic.is_over() and guard < 9000:
		guard += 1
		var before: Dictionary = lord.cooldowns.duplicate() if lord != null else {}
		logic.step()
		if logic.awaiting_lord:
			logic.lord_attack()
		if lord != null:
			for skill: SkillData in lord.cooldowns:
				if not before.has(skill) or lord.cooldowns[skill] > before[skill]:
					cards += 1
		if not logic.auto_lord and not idle:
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


## 실제 흐름으로 1밤 하나 (C-143): 같은 런에서 make_field_encounter → from_encounter(run) → record_battle.
## 이어지는 HP · 레벨업 HP 가득 · 첫 스킬 카드. 구출을 이기면 브람이 동료로 (가득 찬 HP) → 숨 고르기 (영주 · 브람 HP 가득) → 송곳니. 지면 그 밤 끝.
func _report_chain(battles: Array, rules: FieldRules, idle: bool) -> bool:
	var survived: int = 0
	var left_hp: float = 0.0
	var lord_level: float = 0.0
	var died_at: Dictionary = {}
	var lord_end: Dictionary = {}  # 자리 → 끝날 때 영주 HP 비율 합
	for seed_value in RUNS:
		var run := RunState.new(load(PLAN))
		run.start()
		run.night_index = 0
		run.hp.clear()
		run.thirst_gauge = 0.0
		var alive: bool = true
		var last: BattleLogic = null
		for b: Array in battles:
			if (b[3] as Array).has("bram") and run.opening.bram_id() == "":  # 구출 뒤: 브람 동행 + 숨 고르기
				run.add_hunter(2, "archer", "브람", "h_bram")
				run.heal_party_floor_pct(NightMapLogic.BREATH_PCT)
				lord_level += int(run.levels.get("lord", 1))
			var encounter: EncounterData = run.make_field_encounter(String(b[0]).split("|"), int(b[1]), FieldLogic.Initiative.ENEMY_FIRST if b[2] else FieldLogic.Initiative.PLAYER_FIRST)
			encounter.lesson = "tutorial_%d" % int(b[5])
			if (b[3] as Array).has("bram_guest"):
				run.add_guest_ally(encounter, "h_bram")
			_prologue(encounter, b)
			var logic := BattleLogic.from_encounter(encounter, run)
			logic.rng.seed = seed_value * 7 + 1
			_fight(logic, idle)
			lord_end[String(b[4])] = float(lord_end.get(String(b[4]), 0.0)) + _party_stats(logic)[1]
			run.record_battle(logic, encounter)
			last = logic
			if logic.get_result() != BattleOutcome.Result.VICTORY:
				alive = false
				var key: String = String(b[4])
				died_at[key] = int(died_at.get(key, 0)) + 1
				break
		if alive:
			survived += 1
			left_hp += _party_stats(last)[0]
	print("  [실제 흐름 · 레벨업 HP 가득 · 숨 고르기 HP 가득]")
	print("  → 1밤 전체: 버틴 비율 %3d%%, 버텼을 때 남은 파티 HP %3.0f%%" % [survived * 100 / RUNS, left_hp / maxi(survived, 1) * 100])
	print("  송곳니 앞 영주 레벨 평균 %.2f · 진 자리 %s" % [lord_level / maxi(RUNS, 1), str(died_at)])
	var ends: PackedStringArray = []
	for at: String in lord_end:
		ends.append("%s %.0f%%" % [at, float(lord_end[at]) / RUNS * 100])
	print("  이어진 HP로 끝날 때 영주 HP: %s" % " · ".join(ends))
	return survived == RUNS
