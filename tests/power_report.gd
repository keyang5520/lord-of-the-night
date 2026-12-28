extends SceneTree
## 전투력 리포트 (C-265 · C-266, 테스트가 아니라 숫자 보기용): 지도에 나오는 무리마다 파티 · 적 전투력 · 해골 · 어림 승률과, 실제로 돌린 승률.
## 영주의 손 = 「조심스러운 손」이 3초에 한 번 (-- hand=0.3처럼 바꿈). 파티 = 이름 있는 동료, 챙긴 피 5.
## 실행: Godot --headless --path . --script res://tests/power_report.gd -- runs=10 shard=0 of=4 (넷으로 나눠 동시에)
##   oath=1   새 이야기 규칙 (영주가 무대에 보이고 가까우면 맞음, C-306) · hidden=1  그 규칙만 끔 (견주기)
##   elite=1  early=1과 함께: 1 ~ 4칸에 정예 (적 레벨 +2)가 섞였을 때
##   early=1  성에서 1 ~ 7칸의 무리를 빠짐없이, 그때 있을 파티 (1 ~ 4칸 = 2레벨 영주 + 1레벨 하겐 · 5 ~ 7칸 = 동료 둘 · 셋)로
## 마지막 줄 = 해골 단계마다 조건 수 · 실제 승률 평균 · 기준에 든 조건 수

const COMPANIONS: Array[String] = ["h_bram", "h_brann", "h_kas", "h_sera", "h_elin"]
const PIN_KINDS: Dictionary = {"west": "beast", "east": "bandit", "south": "ruin", "north": "patrol"}
const REALMS: Dictionary = {"w": "west", "e": "east", "s": "south", "n": "north"}
var _args: Dictionary = {"runs": 10.0, "shard": 0.0, "of": 1.0, "hand": 3.0, "early": 0.0, "elite": 0.0, "oath": 0.0, "hidden": 0.0}
var _sums: Dictionary = {}
var _hp_left: float = 0.0
var _battles: int = 0


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = float(arg.get_slice("=", 1))
	DarkRules.kept().ai_interval = _args.hand
	if _args.hidden > 0.0:
		DarkRules.kept().lord_shown_kinds = PackedStringArray()
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	if _args.early > 0.0:
		_early(map)
		_finish()
		return
	var index: int = 0
	print("자리 | 적 | 적Lv | 파티Lv | 동료 | HP | 파티 전투력 | 적 전투력 | 비율 | 해골 | 어림 | 실제")
	for site_data: Dictionary in map.sites:
		var site: String = String(site_data.id)
		if not site.contains("_t") or int(site.get_slice("_t", 1)) > 20:
			continue
		var zone: Dictionary = map.zone(String(site_data.get("zone", "")))
		var level: int = int(site_data.get("enemy_level", zone.get("enemy_level", 1)))
		var strong: bool = map.strong.has(site)
		if strong:
			level = int(map.strong[site].level)
		var groups: PackedStringArray = [String(map.strong[site].group)] if strong else String(zone.get("encounters", "")).split(";")
		var realm: String = REALMS.get(site.left(1), "west")
		var group: String = groups[index % groups.size()] if not strong else groups[0]
		var count: int = 1 if level <= 2 else (3 if level <= 6 else 4)
		index += 1
		if index % int(_args.of) != int(_args.shard):
			continue
		for row: Array in [[0, 0, 1.0], [-1, 0, 1.0], [1, -1, 0.8]]:  # 레벨 차이 · 동료 수 차이 · 동료 HP
			if level + int(row[0]) < 1 or count + int(row[1]) < 1:
				continue
			_row(map, {"kind": "boss" if strong else PIN_KINDS[realm], "site": site, "battles": [group], "level": level, "index": 0}, realm, level + int(row[0]), count + int(row[1]), float(row[2]))
	_finish()


func _early(map: NightMapData) -> void:
	print("자리 | 적 | 적Lv | 파티Lv | 동료 | HP | 파티 전투력 | 적 전투력 | 비율 | 해골 | 어림 | 실제")
	var index: int = 0
	for site_data: Dictionary in map.sites:
		var site: String = String(site_data.id)
		var k: int = int(site_data.get("near_k", 0))
		if (not site.contains("_t") and _args.elite == 0.0) or site.contains("tw") or k < 1 or k > (4 if _args.elite > 0.0 else 7) or site == "w_t5":
			continue
		var strong: bool = map.strong.has(site)
		var groups: PackedStringArray = [String(map.strong[site].group)] if strong else String(map.zone(String(site_data.zone)).encounters).split(";")
		var parties: Array = [[2, 1, 1.0, 1]] if _args.elite > 0.0 else [[2, 1, 1.0, 1], [2, 1, 0.6, 1], [3, 2, 1.0]] if k <= 4 else [[3, 2, 1.0], [4, 3, 1.0], [5, 3, 0.8]]
		var seen: Dictionary = {}
		for group: String in groups:
			if seen.has(group):
				continue
			seen[group] = true
			for row: Array in parties:
				index += 1
				if index % int(_args.of) == int(_args.shard):
					var realm: String = REALMS.get(site.left(1), "west")
					_row(map, {"kind": "boss" if strong else "elite" if _args.elite > 0.0 else PIN_KINDS[realm], "site": site, "battles": [group], "level": int(map.strong[site].level) if strong else int(site_data.enemy_level) + (2 if _args.elite > 0.0 else 0), "index": 0}, realm, int(row[0]), int(row[1]), float(row[2]), int(row[3]) if row.size() > 3 else 0)


func _finish() -> void:
	print("영주 남은 HP 평균 %.0f%% (%d판)" % [100.0 * _hp_left / maxi(_battles, 1), _battles])
	for level: int in range(5):
		if _sums.has(level):
			print("합계 | 해골 %d | 조건 %d | 실제 승률 평균 %.1f%% | 기준에 든 조건 %d" % [level, _sums[level][0], 100.0 * _sums[level][1] / _sums[level][0], _sums[level][2]])
	quit(0)


func _row(map: NightMapData, pin: Dictionary, realm: String, level: int, count: int, hp: float, mate_level: int = 0) -> void:
	var night := NightMapLogic.new(map, load("res://data/field/rules.tres"), 9)
	var wins: int = 0
	for seed_value in range(1, int(_args.runs) + 1):
		var run: RunState = _party_run(seed_value, level, count, mate_level)
		for h: Dictionary in run.hunter_list:
			run.hp[String(h.id)] = roundi(run.unit_view(String(h.id)).max_hp * hp)
		night.party_power = run.party_power()
		night.party_ids = run.tonight_party_ids()
		var kind: String = night.dark_kind(pin)
		var request: Dictionary = {"enemies": night.fight.pin_enemies(pin), "enemy_level": pin.level, "initiative": EncounterData.Initiative.PLAYER_FIRST, "dark_kind": kind,
			"realm": realm, "pin_kind": pin.kind, "stage_seed": hash("stage|%s" % pin.site)}
		request["dark_mult"] = night.fight.foe_mult(pin)
		var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(request), seed_value * 13)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end()
		_hp_left += logic.get_lord().hp_ratio()
		_battles += 1
		wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
	var ratio: float = night.fight.power_ratio(pin)
	var level_now: int = night.fight.danger(pin)
	var real: float = wins / _args.runs
	var marks: Array = [1.01, 0.95, 0.8, 0.6, 0.4, -0.01]
	var sum: Array = _sums.get(level_now, [0, 0.0, 0])
	_sums[level_now] = [sum[0] + 1, sum[1] + real, sum[2] + (1 if real <= marks[level_now] and real >= marks[level_now + 1] else 0)]
	print("%s | %s | %d | %d | %d | %d%% | %d | %d | %.2f | %s | %d%% | %d%%" % [pin.site, pin.battles[0], pin.level, level, count, roundi(hp * 100.0), roundi(night.party_power), roundi(night.fight.foe_power(pin)), ratio,
			"☠%d" % night.fight.danger(pin), roundi(BattlePower.rules().win_chance(ratio) * 100.0), roundi(100.0 * wins / _args.runs)])


## 영주 + 1막 동료 count명이 level 레벨인 런 (mate_level = 동료만 다른 레벨. 갓 구한 하겐은 1레벨)
func _party_run(seed_value: int, level: int, count: int, mate_level: int = 0) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = seed_value
	run.start()
	run.opening.skip()
	run.prologue = false
	run.night_index = 9
	run.territory.day = 10
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	run.levels["lord"] = level
	for named in COMPANIONS.slice(0, count):
		var data: RescueData = RescueData.of(named)
		run.levels[run.add_hunter(2, data.job, data.display_name, named)] = mate_level if mate_level > 0 else level
	run.carried_blood = 5
	run.carried_tonight = true
	return run
