extends SceneTree
## 적의 고유 기술 (FoeArts): 모양마다 맞음 · 피함 · 끊김 · 피해 한도. 화면 없이 로직만.
## 실행: python tests/run_tests.py test_foe_arts

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY
var _failures: int = 0
## 마지막 전투에서 들린 신호: 예고 [기술, 모양] · 터진 조각 [area, 맞은 수] · 끊긴 기술
var _began: Array = []
var _bursts: Array = []
var _broken: Array = []


func _init() -> void:
	_run("데이터: 강적과 정예의 기술 · 기술마다 값이 있음", _test_data)
	_run("모양마다 맞음 · 피함 · 한 번만 · 한도", _test_shapes)
	_run("영주: 손을 쓴 자리를 노림 · 옮기면 피함 · 한도", _test_lord)
	_run("끊김: 기절 · 어둠 속 손 (정예) · 쓰러짐", _test_break)
	_run("보통 적: 조준 사격 한 사람만 · 치유 · 한 번에 하나", _test_small)
	_run("등을 빼앗긴 남작은 공통 큰 기술 · 시작 전투와 2막은 안 씀", _test_off)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _dark() -> DarkRules:
	var d: DarkRules = DarkRules.kept().duplicate()
	d.damage_variance = 0.0
	d.crit_chance = 0.0
	d.enemy_hp_mult = 1.0
	d.enemy_damage_mult = 1.0
	d.deal_mult = 1.0
	d.spawn_jitter = 0.0
	d.attack_start_jitter = 0.0
	d.unnoticed_seconds = 0.0
	d.talent_start_ratio = 1.0
	return d


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	for key: String in props:
		d.set(key, props[key])
	return d


func _foe_data(unit_name: String, role: String, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"light_role": role, "speed": 0.001, "faction": "church", "humanoid": false}
	base.merge(props, true)
	return _data(unit_name, 1000, 10, base)


func _logic(enemies: Array, stage: String = "", cards: String = "dh_veil|dh_eclipse|dh_snuff", allies: Array = []) -> DarkBattleLogic:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_data("영주", 150, 20, {"is_lord": true})]
	if allies.is_empty():
		allies = [_data("허수아비", 9999, 0, {"speed": 0.001})]
	for a: UnitData in allies:
		party.append(a)
	enc.party = party
	enc.party_cards = PackedStringArray([cards])
	var foes: Array[UnitData] = []
	for e: UnitData in enemies:
		foes.append(e)
	enc.enemies = foes
	enc.carried_blood = 10
	enc.stage = stage
	enc.no_enrage = true
	var logic := DarkBattleLogic.from_encounter(enc, null, _dark())
	logic.rng.seed = 1
	logic.start()
	for u in logic.stage_units:
		if u.is_ally():
			u.pos = Vector2(60, 470)
	return logic


func _foe(logic: DarkBattleLogic, i: int) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == E)[i]


func _ally(logic: DarkBattleLogic) -> DarkUnit:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == P)[0]


func _boss_data(art: String, props: Dictionary = {}) -> UnitData:
	var base: Dictionary = {"art": art, "is_boss": true, "attack": 40, "max_hp": 9000}
	base.merge(props, true)
	return _foe_data("강적", "boss", base)


func _listen(logic: DarkBattleLogic) -> void:
	_began = []
	_bursts = []
	_broken = []
	logic.art_started.connect(func(_u: DarkUnit, art: String, area: Dictionary, _s: float) -> void: _began.append([art, area]))
	logic.art_fired.connect(func(_u: DarkUnit, _art: String, area: Dictionary, hits: Array[DarkUnit]) -> void: _bursts.append([area, hits.size()]))
	logic.art_broken.connect(func(_u: DarkUnit, art: String) -> void: _broken.append(art))


## 강적 하나와 허수아비 하나: 예고가 막 시작된 전투
func _cast(art: String, foe_at: Vector2 = Vector2(520, 300), ally_at: Vector2 = Vector2(440, 300), ally_hp: int = 9999) -> DarkBattleLogic:
	var logic := _logic([_boss_data(art)], "", "dh_veil", [_data("허수아비", ally_hp, 0, {"speed": 0.001})])
	_listen(logic)
	var boss: DarkUnit = _foe(logic, 0)
	boss.pos = foe_at
	boss.noticed = true
	boss.attack_cd = 99.0
	boss.wind_cd = 0.05
	_ally(logic).pos = ally_at
	logic.run_for(0.2)
	return logic


func _test_data() -> void:
	var want: Dictionary = {"ash_fang": "moon_howl", "checkpoint_captain": "fire_rain", "gold_tooth_varg": "gold_burst", "baron": "lamp_sweep", "wolf_alpha": "pounce", "sigil_wolf": "pounce",
			"hunter_knight": "silver_cross", "ruin_golem": "quake", "crossbowman": "aimed_shot", "bandit_archer": "aimed_shot", "priest": "mend", "astra": "", "bron": "", "abbot": ""}
	_check(want.keys().all(func(id: String) -> bool: return (load("res://data/enemies/%s.tres" % id) as UnitData).art == String(want[id])), "enemies.csv art: 강적 넷 · 정예 · 보통 적, 2막 강적은 비어 있음")
	var d: DarkRules = DarkRules.kept()
	_check(FoeArts.ARTS.keys().all(func(art: String) -> bool: return d.foe_arts.has(art)), "기술마다 규칙 값이 있음")
	_check(d.foe_arts.values().all(func(r: Dictionary) -> bool: return float(r.get("power", 0.0)) < d.boss_cast_power and float(r.get("lord", 0.0)) < d.boss_cast_power), "배율은 모두 공통 큰 기술보다 낮음")


func _test_shapes() -> void:
	for art: String in ["moon_howl", "fire_rain", "gold_burst", "lamp_sweep"]:
		var power: float = float(DarkRules.kept().foe_arts[art].power)
		var logic := _cast(art)
		var ally: DarkUnit = _ally(logic)
		var hp0: int = ally.hp
		_check(_began.size() == 1 and String(_began[0][0]) == art, "%s: 예고 신호 하나" % art)
		logic.run_for(5.5)
		_check(hp0 - ally.hp == roundi(40 * power), "%s: 서 있으면 한 번만 맞음 (%d, 기대 %d)" % [art, hp0 - ally.hp, roundi(40 * power)])
		logic = _cast(art)
		ally = _ally(logic)
		hp0 = ally.hp
		ally.pos = Vector2(860, 130) if art == "lamp_sweep" else Vector2(300, 470 if art != "gold_burst" else 120)
		if art == "moon_howl":  # 늑대 셋의 길에서 가장 먼 자리
			var best: float = 0.0
			for y in range(100, 480, 10):
				var gap: float = INF
				for line: Array in (_began[0][1] as Dictionary).lines:
					gap = minf(gap, Vector2(300, y).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(300, y), line[0], line[1])))
				if gap > best:
					best = gap
					ally.pos = Vector2(300, y)
		logic.run_for(5.5)
		_check(ally.hp == hp0 and not _bursts.is_empty(), "%s: 자리를 벗어나면 안 맞음" % art)
		logic = _cast(art, Vector2(520, 300), Vector2(440, 300), 100)
		logic.run_for(5.5)
		_check(_ally(logic).hp == 65, "%s: 약한 동료도 최대 HP의 35%%까지만 (남은 HP %d)" % [art, _ally(logic).hp])
	var bright := _cast("fire_rain")
	bright.run_for(2.5)
	_check(bright.temp_lights.size() >= 1, "횃불 비: 꽂힌 자리가 잠깐 환함")
	var fog := _cast("lamp_sweep")
	var hid: int = _ally(fog).hp
	fog.add_dark_zone(Vector2(440, 300), 80.0, 20.0)
	fog.run_for(5.5)
	_check(_ally(fog).hp == hid, "꺼지지 않는 빛: 연기 속에는 안 닿음")
	_check(FoeArts.inside({"shape": "cross", "at": Vector2(400, 300), "size": 120.0, "width": 44.0}, Vector2(500, 310)) and not FoeArts.inside({"shape": "cross", "at": Vector2(400, 300), "size": 120.0, "width": 44.0}, Vector2(460, 360)), "십자: 팔 위만 맞음")


func _test_lord() -> void:
	for moves: bool in [false, true]:
		var logic := _cast("fire_rain", Vector2(700, 300), Vector2(640, 300))
		_check(not (_began[0][1] as Dictionary).spots.has(logic.lord_place()), "손을 안 쓴 영주는 안 노림")
		logic = _logic([_boss_data("fire_rain", {"attack": 4000})], "", "dh_veil", [_data("허수아비", 99999, 0, {"speed": 0.001})])
		_listen(logic)
		var boss: DarkUnit = _foe(logic, 0)
		boss.pos = Vector2(700, 300)
		boss.noticed = true
		boss.attack_cd = 99.0
		boss.wind_cd = 0.05
		_ally(logic).pos = Vector2(640, 300)
		logic.put_lord(Vector2(300, 200))
		logic.run_for(0.2)
		_check((_began[0][1] as Dictionary).spots.has(Vector2(300, 200)), "손을 쓴 자리를 노림")
		if moves:
			logic.put_lord(Vector2(120, 440))
		var lord: BattleUnit = logic.get_lord()
		var hp0: int = lord.hp
		logic.run_for(4.0)
		_check(lord.hp == hp0 if moves else hp0 - lord.hp == ceili(lord.data.max_hp * 0.25), "다른 곳에 손을 쓰면 피함" if moves else "영주는 최대 HP의 25%%까지만 (%d)" % (hp0 - lord.hp))


func _test_break() -> void:
	var logic := _cast("gold_burst")
	var hp0: int = _ally(logic).hp
	logic.add_status(_foe(logic, 0), BattleTypes.Status.STUN, 1.0)
	logic.run_for(4.0)
	_check(_broken == ["gold_burst"] and _bursts.is_empty() and _ally(logic).hp == hp0 and _foe(logic, 0).wind_cd > 4.0, "기절하면 끊기고 대기부터 다시")
	logic = _cast("lamp_sweep")
	logic.run_for(2.7)
	var seen: int = _bursts.size()
	logic.freeze(_foe(logic, 0), 3.0)
	logic.run_for(2.0)
	_check(seen > 0 and _bursts.size() == seen and _broken == ["lamp_sweep"], "쓸고 지나가는 중에도 굳으면 멈춤")
	logic = _cast("gold_burst")
	logic.knock_out(_foe(logic, 0))
	_check(_broken == ["gold_burst"], "쓰러지면 거둠")


func _small(art: String, role: String, more: Array = []) -> DarkBattleLogic:
	var list: Array = [_foe_data("적", role, {"art": art})]
	list.append_array(more)
	var logic := _logic(list, "", "dh_veil", [_data("앞", 9999, 0, {"speed": 0.001}), _data("뒤", 9999, 0, {"speed": 0.001})])
	logic.menace = null
	_listen(logic)
	for u in logic.stage_units:
		u.noticed = true
		u.attack_cd = 0.0 if u.data.art != "" else 99.0
		if u.data.art != "":
			u.wind_cd = 0.05
			u.pos = Vector2(600, 300)
			u.attack_range = 300.0
		elif u.is_ally():
			u.pos = Vector2(440 if u.data.display_name == "앞" else 400, 300)
	return logic


func _test_small() -> void:
	var logic := _small("aimed_shot", "")
	logic.run_for(1.9)
	_check(_bursts.size() == 1 and int(_bursts[0][1]) == 1, "조준 사격: 줄 위의 맨 앞 한 사람만")
	logic = _small("pounce", "")
	logic.fires.clear()
	logic.run_for(0.3)
	_check(_began.size() == 1, "달려들기: 예고")
	logic.snatch(_foe(logic, 0))
	_check(_broken == ["pounce"] and _foe(logic, 0).wind_left <= 0.0, "정예: 어둠 속 손에 끊김")
	logic = _small("pounce", "")
	logic.run_for(2.0)
	_check(_foe(logic, 0).pos.x < 440.0 and int(_bursts[0][1]) == 2, "달려들기: 줄 위를 지나 덮침")
	logic = _small("mend", "priest", [_foe_data("다친 적", "")])
	var hurt: DarkUnit = _foe(logic, 1)
	hurt.pos = Vector2(820, 130)
	hurt.hp = 300
	logic.run_for(2.4)
	_check(hurt.hp == 380, "치유: 가장 다친 적이 최대 HP의 8%% (%d)" % hurt.hp)
	logic = _small("aimed_shot", "", [_foe_data("둘째", "", {"art": "aimed_shot"})])
	logic.run_for(1.0)
	_check(_began.size() == 1, "한 번에 한 명만 기술을 씀")


func _test_off() -> void:
	var logic := _small("pounce", "")
	logic.act2 = true
	logic.run_for(1.0)
	_check(_began.is_empty(), "2막의 정예는 안 씀")
	logic = _small("pounce", "")
	logic.kind = "opening"
	logic.run_for(1.0)
	_check(_began.is_empty(), "시작 전투에서는 안 씀")
	logic = _logic([_boss_data("lamp_sweep")])
	var lamp := GimmickLamp.new()
	lamp.taken = true
	logic.gimmick = lamp
	_check(logic.arts.art_of(_foe(logic, 0)) == "", "등을 빼앗긴 남작은 공통 큰 기술")
	logic.gimmick = null
	_check(logic.arts.art_of(_foe(logic, 0)) == "lamp_sweep", "등이 있으면 빛기둥")
