extends SceneTree
## 목격자 리포트 (C-127): 「보통 파티로 6초 안에 막을 수 있나」. 동쪽 도적 무리 · 목격자 2명 · [자동] 영주 (제압 가능하면 제압).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/witness_report.gd

const RUNS: int = 60
const PLAN: String = "res://data/run/stage1_field.tres"
## [이름, 적 무리, 적 레벨, 파티 레벨, 동료 (★, 직업)]
const CASES: Array = [
	["4일 · 동 들머리 도적", "bandit|bandit_archer|bandit", 3, 3, [[2, "warrior"], [2, "archer"]]],
	["7일 · 동 경계 순찰", "road_patrol|bandit_archer|road_patrol", 5, 5, [[2, "warrior"], [3, "archer"], [2, "assassin"]]],
	["10일 · 남 수도사", "silver_monk|priest|silver_monk", 7, 6, [[3, "warrior"], [3, "archer"], [3, "healer"]]],
]


func _init() -> void:
	print("목격자 2명 · 각 %d판 ([자동] 영주, 제압할 수 있으면 제압)" % RUNS)
	print("  전투                       들킴   달아남   막음 (처치 · 제압 · 매혹)   놓침   승률")
	for c: Array in CASES:
		var exposed: int = 0
		var ran: int = 0
		var lost: int = 0
		var wins: int = 0
		for seed_value in RUNS:
			var logic: BattleLogic = _logic(c, seed_value)
			var fled_ids: Dictionary = {}
			logic.start()
			var guard: int = 0
			logic.auto_lord = true
			while not logic.is_over() and guard < 9000:
				guard += 1
				logic.step()
				for u in logic.units:
					if u.witness_flee:
						fled_ids[u] = true
				if not logic.auto_lord:
					logic.auto_stop_reason = ""
					for target in logic.get_subdue_targets():
						logic.subdue(target)
					logic.auto_lord = true
			if logic.exposed:
				exposed += 1
			ran += fled_ids.size()
			lost += logic.witness_escaped
			if logic.get_result() == BattleOutcome.Result.VICTORY:
				wins += 1
		print("  %-24s %4d%%   %4d명   %4d명 (%3d%%)               %4d명   %3d%%" % [c[0], exposed * 100 / RUNS, ran, ran - lost, (ran - lost) * 100 / maxi(ran, 1), lost, wins * 100 / RUNS])
	quit(0)


func _logic(c: Array, seed_value: int) -> BattleLogic:
	var run := RunState.new(load(PLAN))
	run.start()
	var t: TerritoryLogic = run.territory
	t.buildings.append({"uid": t.next_uid, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 3, "upgrading": false})
	t.next_uid += 1
	var party: Array[String] = ["lord"]
	for h: Array in c[4]:
		party.append(run.add_hunter(int(h[0]), String(h[1])))
	for id in party:
		run.levels[id] = int(c[3])
	var encounter: EncounterData = run.make_field_encounter(String(c[1]).split("|"), int(c[2]), EncounterData.Initiative.PLAYER_FIRST)
	encounter.witnesses = 2
	var logic := BattleLogic.from_encounter(encounter, run)
	logic.rng.seed = seed_value
	return logic
