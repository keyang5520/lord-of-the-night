extends SceneTree
## 전투력 숫자 · 위험도 해골 (C-265 · C-266). 실행: Godot --headless --path . --script res://tests/test_battle_power.gd

var _failed: int = 0
var _count: int = 0


func _check(ok: bool, text: String) -> void:
	_count += 1
	if not ok:
		_failed += 1
	print("%s %s" % ["  ok  " if ok else "FAIL  ", text])


func _init() -> void:
	var power: BattlePower = BattlePower.rules()
	_check(ResourceLoader.exists(BattlePower.PATH) and power.foe_weight.size() > 20, "규칙 파일을 읽음")
	var at := func(chance: float) -> float: return pow((1.0 - chance) / chance, 1.0 / power.win_steep)  # 그 승률이 되는 비율
	_check(power.skulls(at.call(0.96)) == 0 and power.skulls(at.call(0.94)) == 1 and power.skulls(at.call(0.81)) == 1 and power.skulls(at.call(0.79)) == 2 and power.skulls(at.call(0.59)) == 3 and power.skulls(at.call(0.41)) == 3 and power.skulls(at.call(0.39)) == 4,
		"해골 기준: 승률 95% · 80% · 60% · 40%, 그 아래는 위험")
	_check(NightMapLogic.danger_text(0) == "" and NightMapLogic.danger_text(2) == "☠☠" and NightMapLogic.danger_text(4).contains("위험"), "해골 글")
	_check(is_equal_approx(power.win_chance(1.0), 0.5) and power.win_chance(0.7) > 0.95 and power.win_chance(1.3) < 0.05, "비율 1.0 = 승률 절반")
	var lord: UnitData = Units.of("lord")
	var hunter: UnitData = Units.of("hunter")
	var solo: Array[UnitData] = [lord]
	var two: Array[UnitData] = [lord, hunter]
	var up: Array[UnitData] = [lord.at_level(5), hunter.at_level(5)]
	_check(power.party(up) > power.party(two) and power.party(solo) > 0.0, "레벨이 오르면 전투력도 오름 (%d → %d) · 영주 혼자도 0이 아님" % [roundi(power.party(two)), roundi(power.party(up))])
	_check(power.party(two, {"hunter": 0.5}) < power.party(two), "다치면 줆")
	var wolves: Array[String] = ["wolf", "wolf"]
	_check(power.foes(wolves, 6) > power.foes(wolves, 2) and power.foes(wolves, 2, [2.0, 1.0]) > power.foes(wolves, 2), "적 레벨 · 적 배율이 들어감")
	# 해골과 전투가 같은 배율을 씀
	var map: NightMapData = load("res://data/field/maps/frontier.tres")
	var night := NightMapLogic.new(map, load("res://data/field/rules.tres"), 9)
	var dark: DarkRules = DarkRules.kept()
	for site: String in ["e_t5", "e_t17"]:
		var pin: Dictionary = {"kind": "boss", "site": site, "battles": [String(map.strong[site].group)], "level": int(map.strong[site].level), "index": 0}
		_check(night.fight.foe_mult(pin) == (BaronRules.kept().varg_mult if site == BaronRules.kept().varg_site else (BaronRules.kept().captain_mult if site == BaronRules.kept().captain_site else dark.strong_site_mult[site])), "강한 몹 %s: 자리마다의 적 배율" % site)
		night.party_power = 99999.0
		_check(night.fight.danger(pin) == 1, "강한 몹 %s: 아주 강해지면 해골 1 (0은 안 됨)" % site)
		night.party_power = night.fight.foe_power(pin) * 0.9
		_check(night.fight.danger(pin) == 4 and night.warns(pin), "강한 몹 %s: 파티가 더 약하면 위험 · 싸우기 전에 물음" % site)
		_check(night.fight.power_line(pin).begins_with("[개발용]"), "개발용 한 줄: %s" % night.fight.power_line(pin))
	var core: Dictionary = {"kind": "core", "site": "e_t23", "battles": ["bandit"], "level": 1, "index": 0}
	night.party_power = 99999.0
	_check(night.fight.danger(core) == 3, "핵심부 결전은 적어도 해골 3")
	# 초반 자리 (C-266): 사방으로 나가는 첫 밤 (3일, 영주 2레벨 + 브란 · 하겐)에 1 ~ 4칸의 보통 무리는 해골 2까지. 2일 밤은 서쪽 서장뿐
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	run.prologue = false
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 1, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})  # 길드가 있어야 동료가 출전
	run.levels["lord"] = 2
	var bram: String = run.add_hunter(2, RescueData.of("h_bram").job, "하겐", "h_bram", [RescueData.of("h_bram").trait_id])
	run.levels[bram] = 2
	run.levels[run.add_hunter(2, RescueData.of("h_brann").job, "브란", "h_brann", [RescueData.of("h_brann").trait_id])] = 2
	night.party_ids = run.tonight_party_ids()
	night.party_power = run.party_power()
	_check(night.party_ids.size() == 3, "영주 + 하겐 + 브란 (전투력 %d)" % roundi(night.party_power))
	var worst: int = 0
	var checked: int = 0
	for site_data: Dictionary in map.sites:
		var near_k: int = int(site_data.get("near_k", 0))
		if near_k < 1 or near_k > 4:
			continue
		for group: String in String(map.zone(String(site_data.zone)).encounters).split(";"):
			for kind: String in ["beast", "elite"]:
				var early: Dictionary = {"kind": kind, "site": String(site_data.id), "battles": [group], "level": int(site_data.enemy_level) + (2 if kind == "elite" else 0), "index": 0}
				if night.fight.danger(early) > (2 if int(early.level) <= 3 else 4):
					print("    ", early, " ", night.fight.power_line(early))
				worst = maxi(worst, night.fight.danger(early) if int(early.level) <= 3 else 0)
				checked += 1
	_check(checked > 100 and worst <= 2 and worst >= 1, "1 ~ 4칸 무리 %d가지: 적 3레벨까지는 해골 2 안 (%d). 4레벨 옆길 · 정예는 위험하다고 알림" % [checked, worst])
	var near: Dictionary = {"kind": "beast", "site": "w_t3", "battles": ["wolf|wolf|wolf"], "level": 2, "index": 0}
	var before: Array = night.fight.foe_mult(near)
	night.party_power = 99999.0
	_check(night.fight.foe_mult(near) == before and night.fight.danger(near) == 0 and night.can_instant(near), "적의 세기는 자리마다 고정 · 강해지면 해골 0 = 싸우지 않고 이기기")
	near.kind = "baron"
	_check(night.fight.foe_mult(near) != before, "나중에 오는 무리 (남작군)는 초반 자리의 낮춤을 안 받음 %s" % [night.fight.foe_mult(near)])
	print("전투력: %d개 중 %d개 실패" % [_count, _failed])
	quit(1 if _failed > 0 else 0)
