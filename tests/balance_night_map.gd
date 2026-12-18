extends SceneTree
## 서장 1 · 2밤 (튜토리얼 밤, C-139) 밸런스 리포트 (C-098). 밤 지도 데이터(frontier.tres tutorial)의 실제 전투를
## 그 밤 실제 파티로 여러 번 돌린다. 목표: 밤마다 버틴 비율 60~75% (C-139, enemies.md 2-2).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/balance_night_map.gd
##
## 파티 (C-139): 1밤 영주 혼자 → 몰린 사냥꾼 전투는 + 브람 (손님 아군) · 2밤 영주 + 브람 (★2 궁수).
## 레벨은 아래 LEVELS.
## 전투 하나씩은 가득 찬 HP로, 「밤」 줄은 그 밤 전투를 HP를 이어서.

const RUNS: int = 150
const P := BattleUnit.Team.PLAYER
const PLAN: String = "res://data/run/stage1_field.tres"
## 밤마다 파티 레벨 (임시 추정: 1밤 1 · 2밤 1)
const LEVELS: Dictionary = {1: 1, 2: 1}  # 파티 레벨
## 밤마다 [전투 차례 → 그 전투에 있는 사람] ("bram_guest" = 손님 아군 브람, "bram" = 정식 동료 브람 ★2 궁수)
const PARTY: Dictionary = {
	1: [["lord"], ["lord"], ["lord", "bram_guest"]],
	2: [["lord", "bram"], ["lord", "bram"]],
}



func _init() -> void:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var rules: FieldRules = load("res://data/field/rules.tres")

	print("서장 1 · 2밤 전투 (각 %d판 · 목표 밤마다 버틴 비율 60~75%%)" % RUNS)
	print("  전투                                        Lv  파티  승률   시간    남은HP(파티)  영주HP  쓰러진 동료")
	for day: int in [1, 2]:
		var battles: Array = []  # [그룹, 레벨, 선제, 파티]
		for entry: Dictionary in map.tutorial[day]:
			if not entry.has("battles"):
				continue
			var first: Array = entry.get("enemy_first", [])
			for i in (entry.battles as Array).size():
				var group: String = String(entry.battles[i])
				var elite: bool = Array(group.split("|")).any(func(id: String) -> bool: return (load("res://data/enemies/%s.tres" % id) as UnitData).tier == BattleTypes.Tier.ELITE)
				var enemy_first: bool = elite or (i < first.size() and bool(first[i]))
				battles.append([group, int(entry.get("level", 1)), enemy_first, PARTY[day][mini(battles.size(), PARTY[day].size() - 1)], String(entry.site)])
		if day == 2 and map.strong.has("w_t5"):  # 2밤 끝: 잿빛 송곳니 (C-139)
			battles.append([String(map.strong.w_t5.group), int(map.strong.w_t5.level), false, PARTY[day][PARTY[day].size() - 1], "w_t5"])
		var night_wins: int = 0
		var night_hp: float = 0.0
		for b: Array in battles:
			var wins: int = 0
			var seconds: float = 0.0
			var party_hp: float = 0.0
			var lord_hp: float = 0.0
			var downs: int = 0
			for seed_value in RUNS:
				var logic: BattleLogic = _logic(day, b, rules, seed_value)
				_fight(logic)
				seconds += logic.time
				if logic.get_result() == BattleLogic.Result.VICTORY:
					wins += 1
				var stats: Array = _party_stats(logic)
				party_hp += stats[0]
				lord_hp += stats[1]
				downs += stats[2]
			print("  %d밤 %-12s %-26s %2d  %d명  %3d%%  %5.1f초     %4.0f%%       %4.0f%%     %.1f%s" % [day, b[4], String(b[0]).replace("|", "+"), b[1], (b[3] as Array).size(),
				wins * 100 / RUNS, seconds / RUNS, party_hp / RUNS * 100, lord_hp / RUNS * 100, float(downs) / RUNS, "  (적 선제)" if b[2] else ""])
		# 밤 전체: HP를 이어서
		for seed_value in RUNS:
			var hp: Dictionary = {}
			var alive: bool = true
			var last: BattleLogic = null
			for b: Array in battles:
				var logic: BattleLogic = _logic(day, b, rules, seed_value * 7 + 1)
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
				night_wins += 1
				night_hp += _party_stats(last)[0]
		print("  → %d밤 전체 (HP 이어서): 버틴 비율 %3d%%, 버텼을 때 남은 파티 HP %3.0f%%" % [day, night_wins * 100 / RUNS, night_hp / maxi(night_wins, 1) * 100])
	quit(0)


func _logic(day: int, b: Array, rules: FieldRules, seed_value: int) -> BattleLogic:
	var run := RunState.new(load(PLAN))
	run.start()
	run.night_index = day - 1
	var party: Array = []
	var guest: bool = false
	for unit_id: String in b[3]:
		if unit_id == "bram":  # 정식 동료 브람 (C-139): 길드 1레벨 · ★2 궁수
			var t: TerritoryLogic = run.territory
			t.buildings.append({"uid": t.next_uid, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
			t.next_uid += 1
			party.append(run.add_hunter(2, "archer", "브람", "h_bram"))
		elif unit_id == "bram_guest":  # 몰린 사냥꾼 전투 (C-139): 그 전투 안에서만 아군
			guest = true
			party.append(RunState.GUEST_ID)
		else:
			party.append(unit_id)
	for unit_id: String in party:
		run.levels[unit_id] = int(LEVELS[day])
	var encounter: EncounterData = run.make_field_encounter(String(b[0]).split("|"), int(b[1]), FieldLogic.Initiative.ENEMY_FIRST if b[2] else FieldLogic.Initiative.PLAYER_FIRST)
	if guest:
		run.add_guest_ally(encounter, "h_bram")
	# 파티를 이 전투의 동료로 (구출 전 · 후)
	var keep: Array[UnitData] = []
	var slots: PackedInt32Array = []
	var lv: PackedInt32Array = []
	for i in encounter.party.size():
		if party.has(encounter.party[i].id):
			keep.append(encounter.party[i])
			slots.append(encounter.party_slots[i])
			lv.append(encounter.party_levels[i])
	encounter.party = keep
	encounter.party_slots = slots
	encounter.party_levels = lv
	if day <= rules.back_bite_until_day:
		encounter.back_bite_chance = rules.back_bite_chance
		encounter.back_bite_enemies = rules.back_bite_enemies.split("|", false)
	var logic := BattleLogic.from_encounter(encounter)
	logic.rng.seed = seed_value
	return logic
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
