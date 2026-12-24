extends SceneTree
## 5인 테스트 전투 8단계의 난이도 (밸런스 숫자): 영주 AI 「조심스러운 손」으로 여러 판씩. 뒤 단계일수록 이긴 비율이 내려가야 함.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/balance_party5.gd

const RUNS: int = 40


func _init() -> void:
	for path in DarkTestPlan.stage_paths():
		var line: String = path.get_file().get_basename()
		for policy: DarkTypes.Policy in [DarkTypes.Policy.CAREFUL]:
			var wins: int = 0
			var time: float = 0.0
			var lord_hp: float = 0.0
			var hits: int = 0
			var hurt: int = 0
			for i in RUNS:
				var logic := DarkBattleLogic.from_encounter(load(path))
				logic.rng.seed = i + 1
				logic.ai_policy = policy
				logic.run_to_end()
				wins += int(logic.get_result() == BattleOutcome.Result.VICTORY)
				time += logic.time
				lord_hp += maxf(logic.get_lord().hp_ratio(), 0.0)
				hits += logic.lord_hits
				hurt += logic.get_injured_companions().size()
			line += "  | %s 승 %d%% · %.0f초 · 영주 HP %d%% · 맞은 수 %.1f · 쓰러진 동료 %.1f" % ["AI" if policy == DarkTypes.Policy.CAREFUL else "손 없음",
					roundi(wins * 100.0 / RUNS), time / RUNS, roundi(lord_hp * 100.0 / RUNS), float(hits) / RUNS, float(hurt) / RUNS]
		print(line)
	quit()
