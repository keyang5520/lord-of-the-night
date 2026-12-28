extends SceneTree
## 새 전투 「어둠 속의 손」 밸런스 리포트 (C-203 단계 2 · C-204, 테스트가 아니라 숫자 보기용).
##   ① 전투 10개 × 정책 4 (손 안 씀 · 조심스러운 손 · 낚아채기만 · 욕심): 승률 · 한 판 시간 · 달아난 수 · 남은 지닌 피 · 영주가 맞아 쫓겨 돌아온 비율
##   ② 챙긴 피 0 · 5 · 10 (조심스러운 손): 승률 차이 (목표: 10이 0보다 +15%p 안팎)
##   ③ 1 ~ 3일 밤 자동 플레이 (밤 지도 핀을 실제로 놓고, 가까운 전투 핀부터 즉결로): 판 수 · 승률 · 쫓겨 돌아온 밤 · 피 (옛 식 대비)
## 목표: 한 판 60 ~ 90초 · 조심스러운 손 승률은 enemies.md 2-2 (서장 뒤 ~ 3일 밤 65 ~ 75%)
## -- only=curve: 지도에 실제로 나오는 무리 (구역마다) · 강한 몹 7을 적정 레벨 / 레벨 ±2 / 느린 손으로 (1막 난이도 곡선, C-004 207번의 목표와 견줌)
##    오래 걸리면 shard=0 of=4처럼 나눠 동시에 돌릴 수 있음
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/dark_report.gd

## 밤 자동 플레이에서 「돌아가자」 기준: 전투 뒤 동료 누구든 HP가 이 비율 아래
const GO_HOME_HP: float = 0.5
## 판 수 (-- runs=12 nights=6 처럼 줄일 수 있음). 규칙 값도 한 번만 바꿔 볼 수 있음: -- enemy_hp_mult=2.0 enemy_damage_mult=1.2 (파일은 안 바뀜)
var RUNS: int = 40
var NIGHT_RUNS: int = 20
var _only: String = ""
## 리포트의 영주 스킬 칸 (기본 3개. only=skills가 한 장씩 더해 봄)
var _cards: String = "dh_veil|dh_whisper|dh_bless"
## 밤 자동 플레이의 동료 ★ (-- star=3). ★1은 옛 규칙의 능력치 ×0.8이 걸림 (hunter_star_mult) — C-203 4-1 「★ = 재주, 레벨 = 능력치」와 어긋나 단계 3에서 정리할 것
var _star: int = 2
## 곡선 리포트를 나눠 돌리기: of개 가운데 shard번째만
var _shard: int = 0
var _of: int = 1
var _cell: int = 0
## 「느린 손」: 영주 AI가 손을 보는 간격 (초). 서툰 사람의 어림
const SLOW_HAND: float = 5.0
const POLICIES: Dictionary = {DarkTypes.Policy.NONE: "손 안 씀", DarkTypes.Policy.CAREFUL: "조심스러운 손", DarkTypes.Policy.SNATCH_ONLY: "낚아채기만", DarkTypes.Policy.GREEDY: "욕심"}
## 전투: [이름, 무대, 적, 적 레벨, 동료 (직업 틀), 파티 레벨]
const BATTLES: Array = [
	["서 · 늑대 2 (1일)", "west_wood_01", "wolf|wolf", 1, ["hunter"], 1],
	["서 · 늑대 3 (2일)", "west_wood_02", "wolf|wolf|wolf", 2, ["hunter", "blacksmith"], 2],
	["서 · 거미 2 + 늑대 (3일)", "west_wood_01", "spider|spider|wolf", 3, ["hunter", "blacksmith"], 3],
	["서 깊은 곳 · 늑대인간 정찰 + 늑대 2", "west_wood_02", "were_scout|wolf|wolf", 5, ["hunter", "blacksmith", "cook"], 5],
	["서 · 인장 늑대 + 늑대 2 (정예)", "west_wood_01", "sigil_wolf|wolf|wolf", 4, ["hunter", "blacksmith", "cook"], 4],
	["동 · 도적 2 (2일)", "east_camp_01", "bandit|bandit", 2, ["hunter", "blacksmith"], 2],
	["동 · 도적 2 + 궁수 (3일)", "east_camp_01", "bandit|bandit|bandit_archer", 3, ["hunter", "blacksmith"], 3],
	["동 · 도적 + 궁수 + 회계", "east_camp_02", "bandit|bandit_archer|bandit_accountant", 3, ["hunter", "blacksmith"], 3],
	["동 · 순찰병 2 + 석궁병 (길목)", "east_road_01", "road_patrol|road_patrol|crossbowman", 5, ["hunter", "blacksmith", "cook"], 5],
	["동 · 돌격대 2 + 화약 + 추적자", "east_camp_02", "bandit_raider|bandit_raider|powder_bandit|empire_scout", 6, ["hunter", "blacksmith", "cook", "alchemist"], 6],
]


func _init() -> void:
	var rules: DarkRules = DarkBattleLogic.load_rules()
	for arg in OS.get_cmdline_user_args():
		var key: String = arg.get_slice("=", 0)
		var value: String = arg.get_slice("=", 1)
		match key:
			"runs":
				RUNS = int(value)
			"nights":
				NIGHT_RUNS = int(value)
			"only":
				_only = value
			"shard":
				_shard = int(value)
			"of":
				_of = maxi(int(value), 1)
			"star":
				_star = int(value)
			_:
				if key in rules:
					rules.set(key, float(value) if rules.get(key) is float else int(value))
					print("(규칙 값 바꿔 봄: %s = %s)" % [key, value])
	if _only == "curve":
		_curve(rules)
		quit(0)
		return
	if _only == "nights":
		_nights()
		quit(0)
		return
	if _only == "defense":  # 성 앞 방어 (교단의 진격 · 반격) · 낮 사건 (단계 5)
		_defense()
		quit(0)
		return
	if _only == "realms":  # 영지 넷 × (보통 · 경계 강적 · 문지기) + 결전 (단계 4)
		_realms()
		_finale()
		quit(0)
		return
	if _only == "skills":  # 새 스킬 한 장씩 (3-가)
		_skills()
		quit(0)
		return
	if _only == "brief":  # 맞추는 중에 보는 짧은 판: 전투마다 한 줄
		_brief()
		quit(0)
		return
	print("① 전투별 × 정책 (각 %d판 · 지닌 피 5 · 가득 찬 HP)" % RUNS)
	print("  전투                                정책            승률   철수  쫓겨옴(동료/영주)  시간    달아남  남은피  영주HP  쓰러진동료")
	var careful_time: float = 0.0
	for b: Array in BATTLES:
		for policy: int in POLICIES:
			var row: Dictionary = _many(b, policy, 5)
			print("  %-34s %-14s %4.0f%%  %3.0f%%  %3.0f%% / %3.0f%%        %5.1f초  %4.2f   %4.1f   %3.0f%%   %4.2f" % [String(b[0]) if policy == DarkTypes.Policy.NONE else "", POLICIES[policy],
					row.win, row.retreat, row.wipe, row.lord, row.time, row.escaped, row.blood, row.lord_hp, row.downed])
			if policy == DarkTypes.Policy.CAREFUL:
				careful_time += float(row.time)
	print("  조심스러운 손 평균 한 판 %.1f초 (목표 60 ~ 90초)" % (careful_time / BATTLES.size()))
	if _only == "battles":
		quit(0)
		return
	print("")
	print("② 챙긴 피 0 · 5 · 10 (조심스러운 손, 각 %d판): 승률" % RUNS)
	var sums: Array = [0.0, 0.0, 0.0]
	for b: Array in BATTLES:
		var cells: PackedStringArray = []
		for i in 3:
			var win: float = float(_many(b, DarkTypes.Policy.CAREFUL, [0, 5, 10][i]).win)
			sums[i] += win
			cells.append("%3.0f%%" % win)
		print("  %-34s %s" % [String(b[0]), "  ".join(cells)])
	print("  평균                               %3.0f%%  %3.0f%%  %3.0f%%   (10 − 0 = %+.0f%%p, 목표 +15%%p 안팎)" % [sums[0] / BATTLES.size(), sums[1] / BATTLES.size(), sums[2] / BATTLES.size(), (sums[2] - sums[0]) / BATTLES.size()])
	print("")
	_nights()
	quit(0)


## 전투마다 한 줄: 손 안 씀 승률 · 조심스러운 손 (피 0 / 5 / 10) 승률 · 시간 · 욕심 승률 · 영주가 쫓겨 온 비율 · 목격자
func _brief() -> void:
	print("  전투                                손안씀  조심0  조심5  조심10  시간   욕심  영주쫓겨옴  욕심영주HP  달아남")
	var sum: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for b: Array in BATTLES:
		var none: Dictionary = _many(b, DarkTypes.Policy.NONE, 5)
		var c0: Dictionary = _many(b, DarkTypes.Policy.CAREFUL, 0)
		var c5: Dictionary = _many(b, DarkTypes.Policy.CAREFUL, 5)
		var c10: Dictionary = _many(b, DarkTypes.Policy.CAREFUL, 10)
		var greedy: Dictionary = _many(b, DarkTypes.Policy.GREEDY, 5)
		var vals: Array = [none.win, c0.win, c5.win, c10.win, c5.time, greedy.win, greedy.lord]
		for i in vals.size():
			sum[i] += float(vals[i])
		print("  %-34s %4.0f%%  %4.0f%%  %4.0f%%  %4.0f%%  %5.1f  %4.0f%%  %4.0f%%       %3.0f%%       %4.2f" % [String(b[0]), none.win, c0.win, c5.win, c10.win, c5.time, greedy.win, greedy.lord, greedy.lord_hp, greedy.escaped])
	var n: float = BATTLES.size()
	print("  평균                               %4.0f%%  %4.0f%%  %4.0f%%  %4.0f%%  %5.1f  %4.0f%%  %4.0f%%" % [sum[0] / n, sum[1] / n, sum[2] / n, sum[3] / n, sum[4] / n, sum[5] / n, sum[6] / n])


## 성 앞 방어 · 낮 사건 (C-203 단계 5, -- only=defense): 런으로 직접 — 영주 + 1막 동료 넷 (길드 3레벨), 조심스러운 손, 챙긴 피 5.
## 방어 시설 없음 / 다섯 다 (울타리 · 망루 · 성문 · 석궁 망대 · 빗물통 하나씩) 두 줄씩. 막은 웨이브 평균 · 셋 다 막은 비율
func _defense() -> void:
	print("⑦ 성 앞 방어 · 낮 사건 (조심스러운 손 · 챙긴 피 5 · 각 %d번)" % NIGHT_RUNS)
	print("  전투                                   셋 다 막음  막은 웨이브  문이 부서짐  영주 쓰러짐  걸린 시간")
	for row: Array in [["교단의 진격 · 파티 10레벨 · 시설 없음", "", 10, {}], ["교단의 진격 · 파티 10레벨 · 시설 다섯", "", 10, {"fence": 1, "tower": 1, "gate": 1, "crossbow": 1, "torch": 1}],
			["교단의 진격 · 파티 12레벨 · 시설 다섯 + 함정", "", 12, {"fence": 1, "tower": 1, "gate": 1, "crossbow": 1, "torch": 1, "trap": true}],
			["반격 방어전 (동) · 파티 10레벨 · 시설 없음", "east", 10, {}], ["반격 방어전 (동) · 파티 10레벨 · 시설 다섯", "east", 10, {"fence": 1, "tower": 1, "gate": 1, "crossbow": 1, "torch": 1}]]:
		var all: int = 0
		var held_sum: int = 0
		var doors: int = 0
		var lords: int = 0
		var seconds: float = 0.0
		for seed_value in range(1, NIGHT_RUNS + 1):
			var run: RunState = _party_run(seed_value, int(row[2]))
			run.territory.secret.hunters_tonight = true
			run.carry_pick = 5
			run.defense.start_hunters({})
			run.defense.hunters["defense"] = (row[3] as Dictionary).duplicate()
			if bool((row[3] as Dictionary).get("trap", false)):
				(run.defense.hunters["prep"] as Dictionary)["trap"] = true
			if int((row[3] as Dictionary).get("gate", 0)) > 0:
				(run.defense.hunters["prep"] as Dictionary)["gate"] = 1
				run.defense.hunters["waves"] = HuntersLogic.waves(run._territory_rules(), run.territory.stage, 1, run.defense.hunters["prep"])
			if String(row[1]) != "":
				run.defense.counter = {"realm": String(row[1])}
				run.defense.hunters["counter"] = String(row[1])
				run.defense.hunters["waves"] = run.defense._counter_waves()
			var logic: DarkBattleLogic = run.defense.dark_defense(run.defense.hunters_encounter(), seed_value * 7)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			logic.run_to_end(900.0)
			var held: int = logic.wave_index + (1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0)
			all += 1 if held >= 3 else 0
			held_sum += held
			doors += 1 if logic.door_broken else 0
			lords += 1 if logic.lord_down else 0
			seconds += logic.time
		print("  %-34s  %4.0f%%      %4.2f        %4.0f%%        %4.0f%%       %5.1f초" % [String(row[0]), 100.0 * all / NIGHT_RUNS, float(held_sum) / NIGHT_RUNS, 100.0 * doors / NIGHT_RUNS, 100.0 * lords / NIGHT_RUNS, seconds / NIGHT_RUNS])
	print("  낮 사건                                이김    영주 쓰러짐  한 판    남은 지닌 피")
	for row: Array in [["도적 2 (1레벨) · 영주 + 브람 2레벨", ["bandit", "bandit"], 1, 2, 1], ["도적 3 (5레벨) · 영주 + 동료 넷 6레벨", ["bandit", "bandit_raider", "bandit_archer"], 5, 6, 4]]:
		var wins: int = 0
		var lords: int = 0
		var seconds: float = 0.0
		var blood: float = 0.0
		for seed_value in range(1, NIGHT_RUNS + 1):
			var run: RunState = _party_run(seed_value, int(row[3]), int(row[4]))
			run.territory.blood = 20
			run.territory.battle_event = {"kind": "thief", "enemies": row[1], "level": int(row[2])}
			var enc: EncounterData = run.make_territory_encounter(run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id)))
			var logic: DarkBattleLogic = run.dark_battle(enc, seed_value * 5)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			logic.run_to_end(600.0)
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			lords += 1 if logic.lord_down else 0
			seconds += logic.time
			blood += logic.carried_blood
		print("  %-34s  %4.0f%%   %4.0f%%        %5.1f초   %4.1f" % [String(row[0]), 100.0 * wins / NIGHT_RUNS, 100.0 * lords / NIGHT_RUNS, seconds / NIGHT_RUNS, blood / NIGHT_RUNS])


## 영주 + 1막 동료 count명 (길드 3레벨)이 level 레벨인 런
func _party_run(seed_value: int, level: int, count: int = 4) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = seed_value
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 9
	run.territory.day = 10
	run.territory.blood = 50
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	run.levels["lord"] = level
	for named: String in (["h_bram", "h_brann", "h_sera", "h_elin"] as Array).slice(0, count):
		var data: RescueData = RescueLog.rescue_data(named)
		run.levels[run.add_hunter(2, data.job, data.display_name, named)] = level
	return run


## 영지 넷 × (보통 무리 · 경계 강적 · 문지기): 조심스러운 손 · 챙긴 피 5 (C-203 단계 4, -- only=realms). 적 · 레벨은 지도의 강한 몹 자리 그대로,
## 파티는 그 무렵의 어림 (보통 = 동료 3 · 6레벨, 경계 강적 = 동료 3 · 4레벨, 문지기 = 동료 4 · 10레벨)
const REALM_BATTLES: Array = [
	["서 · 보통 (늑대인간 정찰 + 늑대 2)", "west_wood_02", "were_scout|wolf|wolf", 5, ["hunter", "blacksmith", "cook"], 6],
	["서 · 경계 강적 잿빛 송곳니 (서장 뒤 다시)", "west_boss_01", "ash_fang", 1, ["hunter"], 2],
	["서 · 문지기 달의 늑대", "west_boss_01", "were_scout|moon_wolf|sigil_wolf", 10, ["hunter", "blacksmith", "cook", "alchemist"], 10],
	["동 · 보통 (돌격대 2 + 화약)", "east_camp_02", "bandit_raider|bandit_raider|powder_bandit", 6, ["hunter", "blacksmith", "cook"], 6],
	["동 · 경계 강적 검문소 대장", "east_boss_01", "road_patrol|checkpoint_captain|road_patrol", 4, ["hunter", "blacksmith", "cook"], 4],
	["동 · 문지기 금니 바르그", "east_boss_01", "powder_bandit|gold_tooth_varg|bandit_raider", 10, ["hunter", "blacksmith", "cook", "alchemist"], 10],
	["남 · 보통 (구울 2 + 사제)", "south_chapel_01", "ghoul|ghoul|priest", 6, ["hunter", "blacksmith", "cook"], 6],
	["남 · 보통 (망령 + 은 수도사 + 해골)", "south_chapel_01", "wraith|silver_monk|ruin_skeleton", 6, ["hunter", "blacksmith", "cook"], 6],
	["남 · 경계 강적 은도끼 수도사단", "south_boss_01", "silver_monk|axe_prior|silver_monk", 4, ["hunter", "blacksmith", "cook"], 4],
	["남 · 문지기 뼈 수도원장", "south_boss_01", "wraith|bone_abbot|ruin_golem", 10, ["hunter", "blacksmith", "cook", "alchemist"], 10],
	["북 · 보통 (방패 + 화승총 + 광석 짐승)", "north_forge_01", "dwarf_gunner|dwarf_shield|ore_beast", 6, ["hunter", "blacksmith", "cook"], 6],
	["북 · 보통 (방패 2 + 포탑)", "north_forge_01", "dwarf_gunner|dwarf_shield|dwarf_shield|turret", 6, ["hunter", "blacksmith", "cook"], 6],
	["북 · 경계 강적 광산 골렘", "north_boss_01", "mine_golem|ore_beast|ore_beast", 4, ["hunter", "blacksmith", "cook"], 4],
	["북 · 문지기 국경 사령관", "north_boss_01", "dwarf_commander|dwarf_gunner|dwarf_shield", 10, ["hunter", "blacksmith", "cook", "alchemist"], 10],
]


func _realms() -> void:
	print("⑤ 영지 넷 × (보통 · 경계 강적 · 문지기): 조심스러운 손 · 챙긴 피 5 (각 %d판)" % RUNS)
	print("  전투                                    승률   철수  영주쓰러짐  한 판    달아남  끝 영주HP  쓰러진동료")
	for b: Array in REALM_BATTLES:
		var r: Dictionary = _many(b, DarkTypes.Policy.CAREFUL, 5)
		print("  %-36s  %4.0f%%  %4.0f%%  %4.0f%%     %5.1f초  %4.2f    %3.0f%%      %4.2f" % [String(b[0]), r.win, r.retreat, r.lord, r.time, r.escaped, r.lord_hp, r.downed])


## 핵심부 결전 (연속 3판): 영지마다 런 하나로 — 지닌 피 · 동료 HP · 영주 HP가 판 사이에 이어짐. 파티 = 영주 + 1막 동료 넷 (10레벨, 길드 3레벨)
func _finale() -> void:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var stages: PackedStringArray = DarkBattleLogic.load_rules().finale_stages
	print("⑥ 핵심부 결전 (연속 3 · 조심스러운 손 · 챙긴 피 10 · 각 %d번)" % NIGHT_RUNS)
	print("  영지   1판 승   2판 승   3판 승 (= 결전 승리)   끝 영주HP   끝 지닌 피   걸린 시간")
	for realm: String in ["west", "east", "south", "north"]:
		var won: Array = [0, 0, 0]
		var lord_hp: float = 0.0
		var blood: float = 0.0
		var seconds: float = 0.0
		for seed_value in range(1, NIGHT_RUNS + 1):
			var run := RunState.new(load("res://data/run/stage1_field.tres"))
			run.rng.seed = seed_value
			run.start()
			run.opening.skip()
			run.prologue = false
			run.night_index = 10
			run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
			run.levels["lord"] = 10
			for named: String in ["h_bram", "h_brann", "h_sera", "h_elin"]:
				var data: RescueData = RescueLog.rescue_data(named)
				run.levels[run.add_hunter(2, data.job, data.display_name, named)] = 10
			run.carried_blood = 10
			run.carried_tonight = true
			var battles: Array = map.finale[realm].battles
			for i in battles.size():
				var request: Dictionary = {"enemies": Array(String(battles[i]).split("|")), "enemy_level": int(map.finale[realm].level), "initiative": EncounterData.Initiative.PLAYER_FIRST,
					"dark_kind": "finale", "dark_stage": stages[mini(i, stages.size() - 1)], "finale": true,
					"dark_mult": [DarkBattleLogic.load_rules().finale_hp_mult, DarkBattleLogic.load_rules().finale_atk_mult]}
				var enc: EncounterData = run.night_encounter(request)
				var logic: DarkBattleLogic = run.instant_battle(enc, seed_value * 13 + i) as DarkBattleLogic
				seconds += logic.time
				run.battle_done_lines(logic, enc)
				run.carried_blood = logic.carried_blood
				if logic.get_result() != BattleOutcome.Result.VICTORY:
					break
				won[i] += 1
			lord_hp += float(run.hp.get("lord", run.lord_view().max_hp)) / maxf(run.lord_view().max_hp, 1.0) * 100.0
			blood += run.carried_blood
		print("  %-5s  %4.0f%%    %4.0f%%    %4.0f%%                    %3.0f%%        %4.1f         %5.1f초" % [realm, 100.0 * won[0] / NIGHT_RUNS, 100.0 * won[1] / NIGHT_RUNS, 100.0 * won[2] / NIGHT_RUNS,
				lord_hp / NIGHT_RUNS, blood / NIGHT_RUNS, seconds / NIGHT_RUNS])


## 1막 난이도 곡선 (-- only=curve): 이름 있는 동료로 만든 런 · 가득 찬 HP · 챙긴 피 5 · 조심스러운 손.
## 보통 전투 = 지도 구역의 무리 목록 그대로 (파티 레벨 = 구역 적 레벨, 동료 1 · 3 · 4명), 강한 몹 = 지도의 강한 몹 자리 그대로 (잿빛 송곳니는 서장이라 뺌)
func _curve(rules: DarkRules) -> void:
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var usual: float = rules.ai_interval
	print("⑧ 난이도 곡선 (조심스러운 손 · 챙긴 피 5 · 각 %d판). 「새벽」 = 시간이 다 돼 물러남" % RUNS)
	print("  전투                                                  레벨 -2   적정 (새벽)   레벨 +2   느린 손   한 판")
	for zone: Dictionary in map.zones:
		var realm: String = String(zone.id).get_slice("_", 0)
		var level: int = int(zone.enemy_level)
		for group: String in String(zone.encounters).split(";"):
			_curve_row("%s Lv%d · %s" % [zone.name, level, group], level, 1 if level <= 2 else (3 if level <= 6 else 4), {"enemies": Array(group.split("|")), "enemy_level": level,
					"dark_kind": "night", "realm": realm, "pin_kind": {"west": "beast", "east": "bandit", "south": "ruin", "north": "patrol"}[realm]}, rules, usual)
	for site: String in map.strong:
		if site == "w_t5":
			continue
		var entry: Dictionary = map.strong[site]
		var level: int = int(entry.level)
		var gate: bool = String(map.site(site).get("role", "")) == "gate"
		_curve_row("%s %s Lv%d" % ["문지기" if gate else "경계 강적", entry.name, level], level, 4 if gate else 3, {"enemies": Array(String(entry.group).split("|")), "enemy_level": level,
				"dark_kind": "strong", "realm": {"w": "west", "e": "east", "s": "south", "n": "north"}[site.left(1)], "pin_kind": "boss",
				"dark_mult": rules.strong_site_mult.get(site, [rules.gate_hp_mult if gate else rules.strong_hp_mult, rules.gate_atk_mult if gate else rules.strong_atk_mult])}, rules, usual)


func _curve_row(title: String, level: int, count: int, request: Dictionary, rules: DarkRules, usual: float) -> void:
	_cell += 1
	if (_cell - 1) % _of != _shard:
		return
	var low: Dictionary = _curve_cell(level - 2, count, request) if level > 2 else {}
	var fit: Dictionary = _curve_cell(level, count, request)
	var high: Dictionary = _curve_cell(level + 2, count, request)
	rules.ai_interval = SLOW_HAND
	var slow: Dictionary = _curve_cell(level, count, request)
	rules.ai_interval = usual
	print("  %-50s  %5s    %4.0f%% (%3.0f%%)   %4.0f%%    %4.0f%%   %5.1f초" % [title, "-" if low.is_empty() else "%.0f%%" % low.win, fit.win, fit.dawn, high.win, slow.win, fit.time])


func _curve_cell(level: int, count: int, request: Dictionary) -> Dictionary:
	var out: Dictionary = {"win": 0.0, "dawn": 0.0, "time": 0.0}
	for seed_value in range(1, RUNS + 1):
		var run: RunState = _party_run(seed_value, level, count)
		run.carried_blood = 5
		run.carried_tonight = true
		request["initiative"] = EncounterData.Initiative.PLAYER_FIRST
		request["stage_seed"] = seed_value
		var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(request), seed_value * 13)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end()
		out.win += 100.0 / RUNS if logic.get_result() == BattleOutcome.Result.VICTORY else 0.0
		out.dawn += 100.0 / RUNS if logic.get_result() == BattleOutcome.Result.RETREAT else 0.0
		out.time += logic.time / RUNS
	return out


## 새 스킬 한 장씩 (C-203 3-가, -- only=skills): 기본 3개 + 그 스킬 하나를 끼고 「조심스러운 손」 (챙긴 피 5)으로 전투 10개 평균.
## 기본 리포트 (기본 3개만 든 런)는 그대로. AI는 DarkLordAi._extras의 단순한 손 — 사람 손보다 서툴러 「쓸모 있음」의 아래쪽 어림값
func _skills() -> void:
	print("④ 새 스킬 한 장씩 (기본 3 + 그 스킬 · 조심스러운 손 · 챙긴 피 5 · 전투 %d개 평균, 각 %d판)" % [BATTLES.size(), RUNS])
	print("  스킬              승률   시간    달아남  남은피  영주HP  쓰러진동료")
	var names: Array = ["(기본 3개)"]
	var loadouts: Array = ["dh_veil|dh_whisper|dh_bless"]
	for id: String in DarkBattleLogic.load_rules().lord_skill_ids:
		if not id in ["dh_veil", "dh_whisper", "dh_bless"]:
			names.append((load("res://data/skills/%s.tres" % id) as SkillData).display_name)
			loadouts.append("dh_veil|dh_whisper|dh_bless|" + id)
	for i in loadouts.size():
		_cards = String(loadouts[i])
		var sum: Dictionary = {"win": 0.0, "time": 0.0, "escaped": 0.0, "blood": 0.0, "lord_hp": 0.0, "downed": 0.0}
		for b: Array in BATTLES:
			var one: Dictionary = _many(b, DarkTypes.Policy.CAREFUL, 5)
			for key: String in sum:
				sum[key] = float(sum[key]) + float(one[key])
		var n: float = BATTLES.size()
		print("  %-14s  %4.0f%%  %5.1f초  %4.2f    %4.1f    %3.0f%%    %4.2f" % [String(names[i]), sum.win / n, sum.time / n, sum.escaped / n, sum.blood / n, sum.lord_hp / n, sum.downed / n])
	_cards = "dh_veil|dh_whisper|dh_bless"


func _encounter(b: Array, blood: int) -> EncounterData:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [load("res://data/units/lord.tres")]
	var levels: PackedInt32Array = [int(b[5])]
	for id: String in b[4]:
		party.append(load("res://data/units/%s.tres" % id))
		levels.append(int(b[5]))
	enc.party = party
	enc.party_levels = levels
	enc.party_cards = PackedStringArray([_cards])
	var foes: Array[UnitData] = []
	for id in String(b[2]).split("|"):
		foes.append(load("res://data/enemies/%s.tres" % id))
	enc.enemies = foes
	enc.enemy_level = int(b[3])
	enc.stage = String(b[1])
	enc.carried_blood = blood
	enc.rules = load("res://data/battle/rules.tres")
	var dark_rules: DarkRules = DarkBattleLogic.load_rules()
	enc.dark_kind = "night"  # 보통 전투의 적별 배율 (night_unit_mult)
	if String(b[0]).contains("경계 강적") or String(b[0]).contains("문지기"):  # 강한 몹 배율 (단계 4): 자리마다 따로 정한 값이 먼저
		var gate: bool = String(b[0]).contains("문지기")
		var mult: Array = [dark_rules.gate_hp_mult if gate else dark_rules.strong_hp_mult, dark_rules.gate_atk_mult if gate else dark_rules.strong_atk_mult]
		var strong: Dictionary = (load("res://data/field/maps/frontier.tres") as NightMapData).strong
		for site: String in strong:
			if String(b[0]).contains(String(strong[site].name)):
				mult = dark_rules.strong_site_mult.get(site, mult)
		enc.dark_kind = "strong"
		enc.enemy_hp_mult = float(mult[0])
		enc.enemy_atk_mult = float(mult[1])
	return enc


func _many(b: Array, policy: int, blood: int) -> Dictionary:
	var out: Dictionary = {"win": 0.0, "retreat": 0.0, "wipe": 0.0, "lord": 0.0, "time": 0.0, "escaped": 0.0, "blood": 0.0, "lord_hp": 0.0, "downed": 0.0}
	for seed_value in range(1, RUNS + 1):
		var logic := DarkBattleLogic.from_encounter(_encounter(b, blood))
		logic.rng.seed = seed_value
		logic.ai_policy = policy as DarkTypes.Policy
		logic.run_to_end()
		match logic.get_result():
			BattleOutcome.Result.VICTORY:
				out.win += 1
			BattleOutcome.Result.RETREAT:
				out.retreat += 1
			BattleOutcome.Result.DEFEAT:
				if logic.lord_down:
					out.lord += 1
				else:
					out.wipe += 1
		out.time += logic.time
		out.escaped += logic.witness_escaped + logic.runners_escaped.size()
		out.blood += logic.carried_blood
		out.lord_hp += logic.get_lord().hp_ratio() * 100.0
		out.downed += logic.get_injured_companions().size()
	for key: String in ["win", "retreat", "wipe", "lord"]:
		out[key] = float(out[key]) * 100.0 / RUNS
	for key: String in ["time", "escaped", "blood", "lord_hp", "downed"]:
		out[key] = float(out[key]) / RUNS
	return out


## 1 ~ 3일 밤 자동 플레이: 밤마다 새 런 (그 날의 추정 레벨 · 동료), 핀을 실제로 놓고 레벨이 낮은 보통 전투 핀부터 최대 6판을 즉결 (조심스러운 손).
## 이동 시간은 한 칸 30분으로 침 (지도 길 찾기는 안 함). 쫓겨 돌아오면 그 밤 끝
func _nights() -> void:
	print("③ 서장 뒤 2 ~ 4일 밤 자동 플레이 (각 %d밤 · 조심스러운 손 즉결 · 챙긴 피 5 · 밤마다 새 런)" % NIGHT_RUNS)
	print("  밤   동료            판수  승률   철수   쫓겨 돌아온 밤  한 판    영지로 간 피 (옛 식 대비)  남은 지닌 피  끝 영주HP  부상")
	for day in [2, 3, 4]:  # 1일 밤은 서장 밤 (스위치 prologue, 아직 옛 전투 — 단계 3)
		var fights: int = 0
		var wins: int = 0
		var retreats: int = 0
		var routs: int = 0
		var seconds: float = 0.0
		var blood: int = 0
		var old_blood: int = 0
		var carried: int = 0
		var lord_hp: float = 0.0
		var injured: int = 0
		var names: String = ""
		for seed_value in range(1, NIGHT_RUNS + 1):
			var run := RunState.new(load("res://data/run/stage1_field.tres"))
			run.rng.seed = seed_value * 31 + day
			run.start()
			run.opening.skip()
			run.prologue = false
			run.night_index = day - 1
			var hunters: Array = [run.add_hunter(_star, "archer", "브람", "h_bram")]
			if day >= 3:
				hunters.append(run.add_hunter(mini(_star, RescueLog.rescue_data("h_brann").join_star), "warrior", "브란", "h_brann"))  # 브란은 ★1로 합류 (C-203 4-1)
			names = "브람" if day < 3 else "브람 · 브란"
			for id: String in ["lord"] + hunters:
				run.levels[id] = day
			if run.territory != null:
				run.territory.blood = 30
			else:
				run.blood = 30
			run.carry_pick = 5
			run._take_carry()
			var night: NightMapLogic = run.make_night_map()
			night.rng.seed = seed_value * 17 + day
			night.no_fog = true
			var asks: Array[Dictionary] = []
			night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
			var pins: Array = []
			for at: String in night.pins:
				var pin: Dictionary = night.pins[at]
				if pin is Dictionary and String(pin.get("kind", "")) in ["beast", "bandit", "patrol", "ruin"] and int(pin.get("index", 0)) == 0 and not pin.has("guest") and not pin.has("intro"):
					pins.append([night.pin_level(pin), at])
			pins.sort()
			for entry: Array in pins.slice(0, 6):
				if night.returned or night.is_dawn():
					break
				night.site = String(entry[1])
				night._spend(30)
				asks.clear()
				night.act("fight")
				if asks.is_empty():
					continue
				var enc: EncounterData = run.night_encounter(asks[0])
				if enc.dark_kind == "":  # 옛 전투로 남은 종류는 건너뜀
					night.resolve_battle(BattleOutcome.Result.VICTORY)
					continue
				var party: Array[UnitData] = enc.party.duplicate()
				var levels: PackedInt32Array = enc.party_levels.duplicate()
				for id: String in hunters:
					if not party.any(func(u: UnitData) -> bool: return u.id == id) and not run.injured.has(id):
						party.append(Units.of(id))
						levels.append(day)
				enc.party = party
				enc.party_levels = levels
				var logic: DarkBattleLogic = run.instant_battle(enc, seed_value * 101 + fights) as DarkBattleLogic
				fights += 1
				seconds += logic.time
				wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
				retreats += 1 if logic.get_result() == BattleOutcome.Result.RETREAT else 0
				blood += logic.get_blood_to_storage()
				for u in logic.get_looted_enemies():
					old_blood += logic.blood_of(u.data)
				run.battle_done_lines(logic, enc)
				RunState.settle_night_battle(logic, night)
				# 조심스러운 밤: 동료 누구든 HP가 절반 아래로 떨어졌거나 다쳤으면 더 안 싸우고 돌아감 (사람도 그렇게 함)
				var hurt: bool = false
				for id: String in hunters:
					var max_hp: int = run.unit_view(id).max_hp
					if run.injured.has(id) or float(run.hp.get(id, max_hp)) / maxf(max_hp, 1.0) < GO_HOME_HP:
						hurt = true
				if hurt:
					break
			routs += 1 if night.routed else 0
			carried += run.carried_blood
			lord_hp += float(run.hp.get("lord", 0)) / maxf(run.lord_view().max_hp, 1.0) * 100.0 if run.hp.has("lord") else 100.0
			injured += run.injured.size()
		print("  %d일  %-14s  %4.1f  %4.0f%%  %4.0f%%  %4.0f%%           %5.1f초  %5.1f (옛 식 %5.1f · %+.0f%%)      %4.1f         %3.0f%%      %4.2f" % [day, names, float(fights) / NIGHT_RUNS,
				100.0 * wins / maxi(fights, 1), 100.0 * retreats / maxi(fights, 1), 100.0 * routs / NIGHT_RUNS, seconds / maxi(fights, 1),
				float(blood) / NIGHT_RUNS, float(old_blood) / NIGHT_RUNS, 100.0 * (float(blood) / maxf(old_blood, 1.0) - 1.0), float(carried) / NIGHT_RUNS, lord_hp / NIGHT_RUNS, float(injured) / NIGHT_RUNS])
	print("  「옛 식」 = 쓰러뜨린 적의 피 합 (누가 쓰러뜨렸든, C-050 표 그대로). 차이는 뒤탈 없는 사냥 +20%%에서만 생김")
