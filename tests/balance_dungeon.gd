extends SceneTree
## 던전 시험판 (C-324) 난이도: 영주 AI 「조심스러운 손」으로 방마다 (HP 가득 · 지닌 피 4) · 보스는 촛대 조합 여덟 · 네 전투를 HP 이어서 한 번에.
## 실행: Godot --headless --path . --script res://tests/balance_dungeon.gd -- runs=40 hand=2 part=rooms|boss|chain (boss는 only=0~7로 나눠 동시에)


func _init() -> void:
	var arg: Dictionary = {"runs": "40", "hand": "2", "part": "rooms", "only": "-1"}
	for one in OS.get_cmdline_user_args():
		arg[one.get_slice("=", 0)] = one.get_slice("=", 1)
	var runs: int = int(arg.runs)
	match String(arg.part):
		"rooms":
			for id: String in ["stairs", "ward", "relics"]:
				_line(id, runs, func() -> DungeonRun: return _at(id), arg)
		"boss":
			for mask in 8:
				if int(arg.only) >= 0 and mask != int(arg.only):
					continue
				_line("보스 초 %d%d%d" % [mask & 1, mask >> 1 & 1, mask >> 2 & 1], runs, func() -> DungeonRun:
					var d: DungeonRun = _at("keeper")
					for i in 3:
						d.candles[i + 1] = bool(mask >> i & 1)
					return d, arg)
		"chain":
			for rest: bool in [true, false]:
				var got: Array[int] = [0, 0, 0, 0]
				for i in runs:
					var d: DungeonRun = DungeonRun.begin()
					var n: int = 0
					for id: String in ["stairs", "ward", "relics", "keeper"]:
						d.at = id
						if id == "keeper" and rest:
							d.at = "well"
							d.rest()
							d.at = id
						var logic: DarkBattleLogic = _fight(d, i * 10 + n, float(arg.hand))
						if not d.settle(logic):
							break
						got[n] += 1
						n += 1
				print("한 밤에 이어서 (%s): 전투 1 ~ 4까지 이긴 비율 %s" % ["쉬기 1" if rest else "안 쉼", got.map(func(g: int) -> String: return "%d%%" % roundi(g * 100.0 / runs))])
	quit()


func _at(id: String) -> DungeonRun:
	var d: DungeonRun = DungeonRun.begin()
	d.at = id
	return d


func _fight(d: DungeonRun, s: int, hand: float) -> DarkBattleLogic:
	var made: EncounterData = d.encounter()
	var rules: DarkRules = DarkBattleLogic.load_rules().duplicate()
	rules.ai_interval = hand
	var logic := DarkBattleLogic.from_encounter(made, null, rules)
	d.carry_in(logic)
	logic.rng.seed = s + 1
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.run_to_end()
	return logic


func _line(text: String, runs: int, make: Callable, arg: Dictionary) -> void:
	var wins: int = 0
	var time: float = 0.0
	var lord: float = 0.0
	var hurt: int = 0
	var open: int = 0
	var lit: float = 0.0
	for i in runs:
		var logic: DarkBattleLogic = _fight(make.call(), i, float(arg.hand))
		wins += int(logic.get_result() == BattleOutcome.Result.VICTORY)
		open += int(not logic.is_over())
		time += logic.time
		lord += maxf(logic.get_lord().hp_ratio(), 0.0)
		hurt += logic.get_injured_companions().size()
		lit += logic.lit_snatches
	print("%s | 승 %d%% (안 끝남 %d) · %.0f초 · 영주 HP %d%% · 부상 %.1f · 드러난 낚아채기 %.1f" % [text, roundi(wins * 100.0 / runs), open, time / runs, roundi(lord * 100.0 / runs), float(hurt) / runs, lit / runs])
